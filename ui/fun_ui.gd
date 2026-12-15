class_name FunUI
extends RefCounted

## UI + VoiceoverManager glue for Fun Upgrade features:
## - Emergency Levers sheet & room-push decorator
## - Cliffhanger Dawn Hook row & Pressure Moment badges
## - Push-your-luck Depth Expedition risk bars
## - VoiceoverManager routing across Dawn, Raids, Breach, Shortages, Emergencies, Expeditions, Endings

const ModalDeck = preload("res://ui/modals.gd")

const HOOK_BG := Color(0.16, 0.13, 0.09, 0.92)
const HOOK_BORDER := Color("c9a050")
const WIND_BORDER := Color("e8b04a")
const BREAK_BORDER := Color("c4544a")


static func default_fun_enabled(station) -> bool:
	if station != null and bool(station.shot_mode):
		return false
	var args := OS.get_cmdline_user_args()
	if args.has("--feel-test") or args.has("--legacy-sim"):
		return false
	return Settings.fun_mode


static func show_emergencies(st) -> void:
	if st == null or st.game == null or not st.game.fun_enabled():
		return
	if not st._claim(ModalDeck.AMBIENT, "emergencies", show_emergencies.bind(st)):
		return
	st._open_card(Copy.t("fun.lever.panel_title"), true)
	var sub: Label = st._label(Copy.t("fun.lever.panel_sub"), 15)
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sub.add_theme_color_override("font_color", st.PAPER_MUTED)
	st.card_body.add_child(sub)
	## When to accept and when to decline, from the same rule the careful bot plays by. On-screen text only.
	var advice := FunEmergencies.advice(st.game)
	var hint: Label = st._label(Copy.t("fun.lever.advice_" + (advice if advice != "" else "none")), 15)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint.add_theme_color_override("font_color", Color("ff9b8a") if advice == "hold" else Color("e8c77a"))
	hint.set_meta("lever_advice", advice)
	st.card_body.add_child(hint)
	st._show_voice("lever", advice if advice != "" else "none", "body", hint.text)

	var debts := FunEmergencies.unresolved_debts(st.game)
	if not debts.is_empty():
		var debt_box := HBoxContainer.new()
		debt_box.add_theme_constant_override("separation", 6)
		for row in debts:
			var lid := str(row.get("lever", row.get("kind", "")))
			var ldef := FunEmergencies.lever_def(st.game, lid)
			var ltitle := str(ldef.get("title", {}).get("ru" if Copy.ru() else "en", lid))
			var chip_txt := Copy.fill("fun.lever.debt_ticker", {"w": int(row.get("due_week", 0)), "title": ltitle})
			debt_box.add_child(_pill_badge(st, chip_txt, BREAK_BORDER, ""))
		st.card_body.add_child(debt_box)

	for lever_id in FunEmergencies.LEVERS:
		st.card_body.add_child(_build_lever_card(st, lever_id))
	st._fit_card.call_deferred()


static func _build_lever_card(st, lever_id: String) -> Control:
	var prev := FunEmergencies.preview(st.game, lever_id)
	var ok := bool(prev.get("ok", false))
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.14, 0.11, 0.08, 0.94)
	style.border_color = HOOK_BORDER if ok else Color("554533")
	style.set_border_width_all(1)
	style.set_corner_radius_all(5)
	style.set_content_margin_all(10)
	panel.add_theme_stylebox_override("panel", style)

	var outer := HBoxContainer.new()
	outer.add_theme_constant_override("separation", 10)
	outer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_child(outer)

	var icon_key := "lever_overtime"
	if lever_id == "ration_cut":
		icon_key = "lever_rations"
	elif lever_id == "forced_salvage":
		icon_key = "lever_salvage"
	var tex := ArtPack.icon_texture(icon_key, 64.0)
	if tex != null:
		var icon := TextureRect.new()
		icon.texture = tex
		icon.custom_minimum_size = Vector2(44, 44)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		outer.add_child(icon)

	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 4)
	outer.add_child(col)

	var title: Label = st._label(str(prev.get("title", lever_id)), 18, true)
	col.add_child(title)

	var relief: Label = st._label(str(prev.get("relief_text", "")), 15)
	relief.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	relief.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(relief)

	if lever_id == "overtime" and ok and st.tactile != null:
		col.add_child(st.tactile.build_risk_bar(int(prev.get("push_pct", 0)), false, 6.0))

	var bill_str := str(prev.get("bill_text", ""))
	if bill_str == "" and not ok:
		bill_str = str(prev.get("reason", ""))
	if bill_str != "":
		var bill: Label = st._label(bill_str, 14)
		bill.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		bill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bill.add_theme_color_override("font_color", Color("ff9b8a") if ok else st.PAPER_MUTED)
		col.add_child(bill)

	var target_id := str(prev.get("target_id", ""))
	var btn: Button
	if ok and st.game.over == "":
		btn = st._button("fun.lever.confirm", _ask_lever.bind(st, lever_id, target_id))
		st._style_primary(btn)
	else:
		btn = st._lock_button("fun.lever.confirm")
		var why := str(prev.get("reason", ""))
		if why != "":
			st._catch_toast(btn, why)
	btn.custom_minimum_size = Vector2(136, 44)
	btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	btn.alignment = HORIZONTAL_ALIGNMENT_CENTER
	outer.add_child(btn)
	return panel


static func _ask_lever(st, lever_id: String, target_id: String) -> void:
	var prev := FunEmergencies.preview(st.game, lever_id, target_id)
	var lines := PackedStringArray([
		str(prev.get("relief_text", "")),
		str(prev.get("bill_text", "")),
	])
	var why := str(prev.get("reason", ""))
	if why != "":
		lines.append(why)
	st._confirm(
		str(prev.get("title", Copy.t("fun.lever.panel_title"))),
		lines,
		bool(prev.get("ok", false)),
		{"kind": "emergency", "lever": lever_id, "target": target_id},
		"fun.lever.confirm",
		why
	)


## Decorates the room card's Push row with an animated risk bar and optional Overtime Lever shortcut.
static func decorate_room_push(st, uid: String) -> void:
	if st == null or st.game == null or st.card_body == null:
		return
	var info: Dictionary = st.game.push_preview(uid)
	if bool(info.get("ok", false)) and st.tactile != null:
		st.card_body.add_child(st.tactile.build_risk_bar(int(info.get("pct", 0)), false, 6.0))
	if not st.game.fun_enabled():
		return
	var prev := FunEmergencies.preview(st.game, "overtime", uid)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var note_txt := str(prev.get("bill_text", "")) if bool(prev.get("ok", false)) else str(prev.get("reason", ""))
	var lab: Label = st._label(str(prev.get("title", Copy.t("fun.lever.button"))) + " · " + note_txt, 14)
	lab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lab.add_theme_color_override("font_color", st.PAPER_MUTED)
	row.add_child(lab)
	var ok: bool = bool(prev.get("ok", false)) and str(st.game.over) == ""
	var btn: Button = st._button("fun.lever.confirm", _ask_lever.bind(st, "overtime", uid)) if ok else st._lock_button("fun.lever.confirm")
	if not ok and str(prev.get("reason", "")) != "":
		st._catch_toast(btn, str(prev.reason))
	btn.custom_minimum_size = Vector2(140, 40)
	btn.alignment = HORIZONTAL_ALIGNMENT_CENTER
	row.add_child(btn)
	st.card_body.add_child(row)


## Appends Pressure badge + Cliffhanger Dawn Hook row on the weekly Dawn report card.
static func append_dawn_report_rows(st) -> void:
	if st == null or st.game == null:
		return
	if st.tactile != null:
		st.tactile.stagger_rows(st.card_body)
	var short_trig := VoiceoverManager.poll_shortage_trigger(st.game)
	if not st.game.fun_enabled():
		if short_trig != "":
			_play_or_sub(st, VoiceoverManager.emit(st.game, short_trig, "short:%d:%s" % [int(st.game.week), short_trig], "", true))
		return

	# Check if any emergency debt was applied this dawn
	for debt in st.game.fun.get("debts", []):
		if debt is Dictionary and bool(debt.get("applied", false)) and int(debt.get("due_week", 0)) == int(st.game.week):
			var dkey := "debt:%d" % int(debt.get("id", 0))
			_play_or_sub(st, VoiceoverManager.emit(st.game, "emergency.debt.applied", dkey, "", true))
			break

	# Station pressure outcome badge if resolved this night
	var pres: Dictionary = st.game.fun.get("pressure_result", {})
	if not pres.is_empty() and (int(pres.get("week", -1)) == int(st.game.week) - 1 or int(pres.get("week", -1)) == int(st.game.week)):
		var kind := str(pres.get("kind", ""))
		if kind == "second_wind" or kind == "breakdown":
			var badge_icon := "badge_second_wind" if kind == "second_wind" else "badge_breakdown"
			var col := WIND_BORDER if kind == "second_wind" else BREAK_BORDER
			var p_trig := str(pres.get("vo_trigger", ""))
			var p_sub := VoiceoverManager.subtitle_for_trigger(p_trig) if p_trig != "" else Copy.t("Station")
			st.card_body.add_child(_pill_badge(st, p_sub, col, badge_icon))
			if p_trig != "":
				_play_or_sub(st, VoiceoverManager.emit(st.game, p_trig, "pressure:%d" % int(pres.get("id", 0)), "", true))

	# Cliffhanger Dawn Hook row (one compact, truthful forward-looking line)
	var hook: Dictionary = st.game.fun.get("dawn_hook", {})
	if not hook.is_empty() and int(hook.get("week", 0)) == int(st.game.week):
		var htext := FunDirector.hook_text(hook)
		if htext != "":
			var box := PanelContainer.new()
			box.name = "FunDawnHook"
			box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var hstyle := StyleBoxFlat.new()
			hstyle.bg_color = HOOK_BG
			hstyle.border_color = HOOK_BORDER
			hstyle.border_width_left = 3
			hstyle.border_width_top = 1
			hstyle.border_width_right = 1
			hstyle.border_width_bottom = 1
			hstyle.set_corner_radius_all(4)
			hstyle.set_content_margin_all(10)
			box.add_theme_stylebox_override("panel", hstyle)
			var v := VBoxContainer.new()
			v.add_theme_constant_override("separation", 2)
			var kicker: Label = st._label(Copy.t("fun.hook.label"), 13, true)
			kicker.add_theme_color_override("font_color", HOOK_BORDER)
			var line: Label = st._label(htext, 16)
			line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			v.add_child(kicker)
			v.add_child(line)
			box.add_child(v)
			st.card_body.add_child(box)
			# Keep "To the platform" and week strip at bottom if already added
			var htrig := str(hook.get("vo_trigger", ""))
			if htrig != "":
				_play_or_sub(st, VoiceoverManager.emit(st.game, htrig, "hook:%d" % int(hook.get("id", 0)), "", true))
			FunDirector.acknowledge_dawn_hook(st.game)

	if short_trig != "" and not Voice.playing():
		_play_or_sub(st, VoiceoverManager.emit(st.game, short_trig, "short:%d:%s" % [int(st.game.week), short_trig], "", true))


static func on_event_shown(st, ev: Dictionary) -> void:
	if st == null or st.game == null:
		return
	var trig := str(ev.get("vo_trigger", ""))
	if trig != "":
		_play_or_sub(st, VoiceoverManager.emit(st.game, trig, "card:%s" % str(ev.get("id", ""))))


static func decorate_night_resolve(st, ev: Dictionary) -> void:
	if st == null or st.game == null or not bool(ev.get("fun_depth", false)):
		return
	var trig := str(ev.get("vo_trigger", ""))
	if trig != "":
		_play_or_sub(st, VoiceoverManager.emit(st.game, trig, "depth_card:%s" % str(ev.get("id", ""))))
	if st.tactile == null:
		return
	for choice in ev.get("choices", []):
		if choice is Dictionary and choice.has("encounter_pct"):
			st.card_body.add_child(st.tactile.build_risk_bar(int(choice.get("encounter_pct", 25)), false, 7.0))
			break


static func on_event_choice_applied(st, ev: Dictionary, choice_id: String) -> void:
	if st == null or st.game == null or not bool(ev.get("fun_depth", false)):
		return
	var eid := str(ev.get("id", ""))
	if choice_id == "push_2" or choice_id == "push_3":
		_play_or_sub(st, VoiceoverManager.emit(st.game, "expedition.depth.push_confirmed", "depth_act:%s:%s" % [eid, choice_id]))
	elif choice_id.begins_with("extract"):
		var trig := "expedition.depth.blueprint_banked" if bool(ev.get("blueprint", false)) else "expedition.depth.extracted"
		_play_or_sub(st, VoiceoverManager.emit(st.game, trig, "depth_act:%s:%s" % [eid, choice_id]))


static func on_action_confirmed(st, action: Dictionary) -> void:
	if st == null or st.game == null:
		return
	var kind := str(action.get("kind", ""))
	if kind == "emergency":
		Sound.play("emergency")
		var lev := str(action.get("lever", ""))
		var trig := ""
		match lev:
			"overtime":
				trig = "emergency.overtime.activated"
			"ration_cut":
				trig = "emergency.rations.activated"
			"forced_salvage":
				trig = "emergency.salvage.activated"
		if trig != "":
			_play_or_sub(st, VoiceoverManager.emit(st.game, trig, "emerg:%d:%s" % [int(st.game.week), lev]))
	elif kind == "order" and str(action.get("order", "")) == "breach":
		_play_or_sub(st, VoiceoverManager.emit(st.game, "breach.craft.completed", "breach_craft:%d" % int(st.game.week)))


static func on_combat_sent(st, kind: String, sid: String, preview: Dictionary) -> void:
	if st == null or st.game == null:
		return
	if kind == "raid":
		var site_intel := int(st.game.stations.get(sid, {}).get("intel", 0))
		var trig := VoiceoverManager.raid_launch_trigger(preview, site_intel)
		_play_or_sub(st, VoiceoverManager.emit(st.game, trig, "raid_send:%d:%s" % [int(st.game.week), sid]))
	elif kind == "assault":
		if int(st.game.artifacts.get("breach", 0)) > 0 or st.game._breach_will_spend(sid):
			_play_or_sub(st, VoiceoverManager.emit(st.game, "breach.assault.confirmed", "breach_send:%d:%s" % [int(st.game.week), sid]))


static func decorate_battle_report(st, row: Dictionary) -> void:
	if st == null or st.game == null:
		return
	if st.tactile != null:
		st.tactile.stagger_rows(st.card_body)
	if st.game.fun_enabled():
		var pres: Dictionary = st.game.fun.get("pressure_result", {})
		var eff: Dictionary = pres.get("effect", {})
		if str(eff.get("scope", "")) == "party" and int(pres.get("week", -1)) == int(st.game.week):
			var pkind := str(pres.get("kind", ""))
			if pkind == "second_wind" or pkind == "breakdown":
				var icon_id := "badge_second_wind" if pkind == "second_wind" else "badge_breakdown"
				var col := WIND_BORDER if pkind == "second_wind" else BREAK_BORDER
				var ptrig := str(pres.get("vo_trigger", ""))
				var label_txt := VoiceoverManager.subtitle_for_trigger(ptrig) if ptrig != "" else pkind
				st.card_body.add_child(_pill_badge(st, label_txt, col, icon_id))
				if ptrig != "":
					_play_or_sub(st, VoiceoverManager.emit(st.game, ptrig, "pressure:%d" % int(pres.get("id", 0))))
					return
	var kind := str(row.get("kind", "raid"))
	var place := str(row.get("place", ""))
	if kind == "raid":
		var rtrig := VoiceoverManager.raid_return_trigger(row)
		_play_or_sub(st, VoiceoverManager.emit(st.game, rtrig, "raid_ret:%d:%s" % [int(st.game.week), place]))
	elif kind == "assault":
		if bool(row.get("win", false)):
			_play_or_sub(st, VoiceoverManager.emit(st.game, "breach.assault.opened", "assault_ret:%d:%s" % [int(st.game.week), place]))
		else:
			_play_or_sub(st, VoiceoverManager.emit(st.game, "breach.charge.consumed", "assault_ret:%d:%s" % [int(st.game.week), place]))


static func on_raid_share_shown(st) -> void:
	if st == null or st.game == null:
		return
	if st.tactile != null:
		st.tactile.stagger_rows(st.card_body)
	_play_or_sub(st, VoiceoverManager.emit(st.game, "raid.share.open", "raid_share:%d" % int(st.game.week)))


static func on_ending_shown(st) -> void:
	if st == null or st.game == null:
		return
	var trig := VoiceoverManager.ending_trigger(st.game)
	if trig != "":
		_play_or_sub(st, VoiceoverManager.emit(st.game, trig, "ending:%s" % str(st.game.over), "", true))


static func tick_voice(st) -> void:
	var drained := VoiceoverManager.pump_queued()
	if not drained.is_empty():
		_play_or_sub(st, drained)


static func _play_or_sub(st, res: Dictionary) -> void:
	if st == null or not bool(res.get("accepted", false)) or bool(res.get("queued", false)):
		return
	if bool(res.get("played", false)):
		st.vo_text_until = 0
		return
	if Settings.quiet_cues:
		return
	var txt := str(res.get("text", ""))
	if txt == "":
		return
	st.vo_text = txt
	st.vo_text_caption = str(res.get("caption", Copy.t("Station")))
	st.vo_text_until = Time.get_ticks_msec() + int(clampf(txt.length() * 60.0, 4500.0, 12000.0))


static func _pill_badge(st, text: String, border_col: Color, icon_id: String) -> Control:
	var p := PanelContainer.new()
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.12, 0.10, 0.08, 0.94)
	s.border_color = border_col
	s.set_border_width_all(1)
	s.set_corner_radius_all(4)
	s.content_margin_left = 8
	s.content_margin_right = 10
	s.content_margin_top = 4
	s.content_margin_bottom = 4
	p.add_theme_stylebox_override("panel", s)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	if icon_id != "":
		var tex := ArtPack.icon_texture(icon_id, 24.0)
		if tex != null:
			var ic := TextureRect.new()
			ic.texture = tex
			ic.custom_minimum_size = Vector2(20, 20)
			ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			h.add_child(ic)
	var lab: Label = st._label(text, 14)
	lab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lab.add_theme_color_override("font_color", border_col.lightened(0.25))
	h.add_child(lab)
	p.add_child(h)
	return p
