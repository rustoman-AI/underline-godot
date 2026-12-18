class_name StoryFlowUI
extends RefCounted

## UI controller for "From One Room" mode picker, 4-scene fullscreen PrologueCinematic,
## phase-gated progressive tool unlocks, 1-major-modal-per-Dawn pacing cap, collapsible
## decision-ledger strips, compact End-Turn hover sizing, and visible yard phase visuals.

const INTRO_CHAIN_IDS := ["narrative_silence", "narrative_neighbors", "origin_p1_air"]

static var _dawn_major_week: Dictionary = {}
static var _ledger_open_by_week: Dictionary = {}


static func reset_session() -> void:
	_dawn_major_week.clear()
	_ledger_open_by_week.clear()


static func selected_origin(station, narrative: bool) -> String:
	if station != null and bool(station.shot_mode):
		return "classic"
	if not narrative or Settings.skip_prologue:
		return "classic"
	return "from_one"


static func setup_new_game(station, cat, narrative: bool) -> void:
	reset_session()
	var g = load("res://sim/game.gd").new()
	var origin := selected_origin(station, narrative)
	g.setup(cat, 1, 40, FunUI.default_fun_enabled(station), origin)
	if not bool(station.shot_mode) and narrative and origin != "from_one":
		NarrativeDirector.start(g, "classic")
	station.set("game", g)


static func launch_prologue(station) -> PrologueCinematic:
	if station == null or station.game == null:
		return null
	for ch in station.get_children():
		if ch is PrologueCinematic:
			station.remove_child(ch)
			ch.queue_free()
	station._close_card()
	if station.ahead != null:
		station.ahead.visible = false
	Sound.bed("hub")
	var cine := PrologueCinematic.new()
	station.add_child(cine)
	cine.attach(station)
	var st_ref: WeakRef = weakref(station)
	cine.finished.connect(func(choice_id: String, _skipped: bool) -> void:
		var st = st_ref.get_ref()
		if st == null or st.game == null:
			return
		st.hold_dawn = false
		OriginCampaign.complete_prologue(st.game, choice_id)
		Sound.bed("station")
		if not bool(st.shot_mode):
			st._autosave()
		st._refresh()
		# The prologue is still in the tree while it emits finished, so the goal strip stayed hidden until the
		# player's first action. Refresh again once it has gone.
		st._refresh.call_deferred()
	)
	return cine


## Two start choices under New game. Classic is stored as Settings.skip_prologue = true, so old settings files keep
## their pick. From One Room plays the prologue, which has its own Skip button (and Esc).
static func build_menu_mode_toggle(station) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.set_meta("menu_origin_toggle", true)
	var head: Label = station._label("Старт:" if Copy.ru() else "Start:", 14)
	head.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(head)
	var st_ref: WeakRef = weakref(station)
	var picks := [
		["from_one", "С одного отсека" if Copy.ru() else "From One Room",
			"Рекомендуем. Короткий пролог, потом десять выживших и один освещённый отсек. Пролог можно пропустить." if Copy.ru()
			else "Recommended. A short prologue, then ten survivors and one lit room. You can skip the prologue.", false],
		["classic", "Классический старт" if Copy.ru() else "Classic start",
			"С первой недели шесть отсеков и двадцать пять жителей. Без пролога." if Copy.ru()
			else "Six rooms and twenty-five residents from the first week. No prologue.", true],
	]
	for pick in picks:
		var classic: bool = pick[3]
		var btn: Button = station._pick_button(str(pick[1]), Settings.skip_prologue == classic, func() -> void:
			Settings.skip_prologue = classic
			Settings.save()
			var st_live = st_ref.get_ref()
			if st_live != null:
				st_live._fill_menu_root()
		, 170.0)
		btn.add_theme_font_size_override("font_size", 14)
		btn.custom_minimum_size = Vector2(170, 40)
		btn.tooltip_text = str(pick[2])
		btn.set_meta("menu_origin", str(pick[0]))
		row.add_child(btn)
	return row


static func goal_text(game) -> String:
	if game == null or not NarrativeDirector.enabled(game):
		return ""
	var act := "act1" if int(game.week) < 9 else ("act2" if int(game.week) < 28 else "act3")
	if int(game.week) < 9 and not game.flags.has("narrative_done_st1_first_paper"):
		act = "opening"
	var goal: Dictionary = game.catalog.narrative.get("goals", {}).get(act, {})
	var base := str(goal.get("ru" if Copy.ru() else "en", ""))
	if OriginCampaign.is_from_one(game):
		var task := OriginCampaign.next_task_text(game, Copy.ru())
		if task != "":
			return "%s  ·  %s" % [base, task] if base != "" else task
	return base


## Compact 1-line summary for the End Turn hover panel so it never overflows onto End Turn.
static func ahead_phase_line(game) -> String:
	if game == null or not NarrativeDirector.enabled(game):
		return ""
	var ru := Copy.ru()
	if OriginCampaign.is_from_one(game):
		var p := OriginCampaign.phase(game)
		match p:
			1:
				return "Этап 1/4 · Воздушный фильтр" if ru else "Phase 1/4 · Air Filter"
			2:
				return "Этап 2/4 · Ферма и койки" if ru else "Phase 2/4 · Food & Bunks"
			3:
				return "Этап 3/4 · Мастерская" if ru else "Phase 3/4 · Workshop"
			4:
				return "Этап 4/4 · Радиорубка" if ru else "Phase 4/4 · Radio Room"
			_:
				return "Станция открыта" if ru else "Station Online"
	if int(game.week) < 9:
		return "Акт I · Держать убежище" if ru else "Act I · Hold the Shelter"
	if int(game.week) < 28:
		return "Акт II · Соседи по линиям" if ru else "Act II · Tunnel Neighbors"
	return "Акт III · Выбор пути" if ru else "Act III · Final Choice"


static func external_unlocked(game) -> bool:
	if game == null:
		return true
	if not NarrativeDirector.enabled(game):
		return true
	if OriginCampaign.is_from_one(game):
		var p := OriginCampaign.phase(game)
		return p >= 5 or (p >= 4 and int(game.room_count("radio")) >= 1)
	return int(game.week) >= 4


static func sync_tools(station) -> void:
	var game = station.game
	if game == null:
		return
	var teaching := NarrativeDirector.enabled(game)
	if not teaching and not bool(station.narrative_tools_active):
		return
	station.narrative_tools_active = teaching
	var from_one := OriginCampaign.is_from_one(game)
	var p := OriginCampaign.phase(game)
	var ext_open := external_unlocked(game)
	var classic_stages := {
		"Pump": 2,
		"Quarantine": 2,
		"Burn": 3,
		"fun.lever.button": 2,
		"charge.active": 5,
		"salvage.title": 3,
		"obs.open": 4,
	}
	var fresh: PackedStringArray = []
	if station.tray != null:
		for button in station.tray.get_children():
			var key := str(button.get_meta("caption_key", ""))
			if not classic_stages.has(key):
				continue
			var open := true
			if teaching:
				if from_one:
					match key:
						"Pump", "Quarantine", "fun.lever.button":
							open = p >= 2
						"Burn", "salvage.title":
							open = p >= 3
						"obs.open":
							open = ext_open
						"charge.active":
							open = p >= 5
						_:
							open = true
				else:
					open = int(game.week) >= int(classic_stages[key])
			if key == "fun.lever.button":
				open = open and game.fun_enabled()
			# A tool seen locked earlier in this session gets one line saying what it is for when it opens.
			if teaching and not open:
				button.set_meta("seen_locked", true)
			elif teaching and open and bool(button.get_meta("seen_locked", false)) and not bool(button.get_meta("introduced", false)):
				button.set_meta("introduced", true)
				fresh.append(tool_intro(key))
			button.visible = open
	if not fresh.is_empty() and station.has_method("_toast_chain"):
		station._toast_chain(fresh)
	for button in [station.network_button, station.night_button, station.wall_button]:
		if button != null:
			button.visible = (not teaching) or ext_open
	if station.wall_button != null:
		station.wall_button.visible = station.wall_button.visible and not bool(station.showing_network)


## The Address button spends influence on hope. From One Room keeps it back until the station is online, when
## influence and the council come into play; the first time it shows, one line says what it does.
static func address_open(station) -> bool:
	var game = station.game
	if game == null or not NarrativeDirector.enabled(game) or not OriginCampaign.is_from_one(game):
		return true
	var open := OriginCampaign.phase(game) >= 5
	var button = station.address_button
	if button != null:
		if not open:
			button.set_meta("seen_locked", true)
		elif bool(button.get_meta("seen_locked", false)) and not bool(button.get_meta("introduced", false)):
			button.set_meta("introduced", true)
			station._toast(Copy.t("New: Address, by the meters. Once a week a councillor speaks to everyone: influence for hope."), 4.0)
	return open


## One line for a tool that has just opened: its name and what it is for.
static func tool_intro(key: String) -> String:
	match key:
		"Pump":
			return Copy.t("New tool, Pump: drains flooded bays. It costs materials and power.")
		"Quarantine":
			return Copy.t("New tool, Quarantine: keeps the sick apart. Hope drops a little each week it is on.")
		"fun.lever.button":
			return Copy.t("New tool, Emergency: help tonight, and a set bill in the weeks after.")
		"Burn":
			return Copy.t("New tool, Burn: turns materials into power, at a cost in hope.")
	return Copy.t("New tool: %s.") % Copy.t(key)


static func is_tool_locked(station, until_week: int) -> bool:
	var game = station.game
	if game == null or not NarrativeDirector.enabled(game):
		return false
	if OriginCampaign.is_from_one(game):
		var p := OriginCampaign.phase(game)
		var open := true
		if until_week <= 2:
			open = p >= 2
		elif until_week == 3:
			open = p >= 3
		elif until_week == 4:
			open = external_unlocked(game)
		else:
			open = p >= 5
		if open:
			return false
		var task := OriginCampaign.next_task_text(game, Copy.ru())
		var fallback: String = game.text_pack(game.catalog.narrative.get("messages", {}).get("tools_locked", {}))
		station._toast(task if task != "" else fallback)
		return true
	if int(game.week) >= until_week:
		return false
	station._toast(game.text_pack(game.catalog.narrative.get("messages", {}).get("tools_locked", {})))
	return true


static func is_critical_or_intro_card(ev: Dictionary) -> bool:
	if ev.is_empty():
		return false
	var id := str(ev.get("id", ""))
	if INTRO_CHAIN_IDS.has(id):
		return true
	if str(ev.get("burial_id", "")) != "":
		return true
	if bool(ev.get("night_run", false)):
		return true
	var cm := str(ev.get("cm", ""))
	if cm == "promise" or cm == "mandate":
		return true
	return false


static func on_event_resolved(station, ev: Dictionary) -> void:
	if station == null or station.game == null or bool(station.shot_mode):
		return
	if not NarrativeDirector.enabled(station.game):
		return
	if str(station.event_mode) != "dawn":
		return
	if is_critical_or_intro_card(ev):
		return
	_dawn_major_week[int(station.game.get_instance_id())] = int(station.game.week)


static func note_audience_shown(station, fid: String, first_contact: bool) -> void:
	if station == null or station.game == null:
		return
	if not bool(station.shot_mode) and NarrativeDirector.enabled(station.game):
		_dawn_major_week[int(station.game.get_instance_id())] = int(station.game.week)
	if first_contact and not Voice.playing():
		var trig_fid := "lamplighters" if fid == "lamp" or fid == "black_flag" else fid
		var trig := "faction.%s.intro" % trig_fid
		if VoiceoverManager.has_trigger(trig):
			VoiceoverManager.emit(station.game, trig, "intro:" + trig_fid, "", true)


static func should_defer_dawn_event(station, ev: Dictionary) -> bool:
	if station == null or station.game == null or bool(station.shot_mode):
		return false
	if not NarrativeDirector.enabled(station.game):
		return false
	if str(station.event_mode) != "dawn":
		return false
	if is_critical_or_intro_card(ev):
		return false
	var gid := int(station.game.get_instance_id())
	return int(_dawn_major_week.get(gid, -99)) == int(station.game.week)


static func route_secondary_to_tray(station) -> void:
	if station == null or station.game == null or station.game.pending.is_empty():
		return
	var next_ev: Dictionary = station.game.front_event()
	var title: String = Copy.t(station.game.line_of(next_ev, "title"))
	var n_wait: int = station.game.pending.size()
	station.shelved_event = str(next_ev.get("id", ""))
	station.event_mode = "dawn"
	station._close_card()
	station.shelved_event = str(next_ev.get("id", ""))
	if station.pending_button != null:
		station.pending_button.visible = true
	station._sync_waiting()
	var msg := ""
	if Copy.ru():
		msg = "Отложено в Ожидающие (%d): %s" % [n_wait, title]
	else:
		msg = "Queued in Pending (%d): %s" % [n_wait, title]
	station._toast(msg)


static func on_event_card_shown(station, ev: Dictionary) -> void:
	if station == null or station.game == null or ev.is_empty():
		return
	var eid := str(ev.get("id", ""))
	match eid:
		"narrative_silence":
			# The premise line says "ten lives", so it plays only when the run began with the ten.
			if NarrativeDirector.start_count(station.game) == OriginCampaign.ORIGIN_ROSTER.size():
				VoiceoverManager.emit(station.game, "opening.premise", "intro:world", Copy.t("Station"))
		"narrative_neighbors":
			VoiceoverManager.emit(station.game, "opening.purpose", "intro:purpose", Copy.t("Station"))
		"narrative_gate_call":
			VoiceoverManager.emit(station.game, "story.gate_call", "intro:gate_call", Copy.t("Watch"))
		"origin_p1_air":
			VoiceoverManager.emit(station.game, "prologue.scene4", "origin:p1", "Мара Куилл" if Copy.ru() else "Mara Quill")
		"origin_p2_food_bunks":
			VoiceoverManager.emit(station.game, "origin.phase2", "origin:p2", "Мара Куилл" if Copy.ru() else "Mara Quill")
		"origin_p3_workshop":
			VoiceoverManager.emit(station.game, "origin.phase3", "origin:p3", "Джона Пек" if Copy.ru() else "Jonah Peck")
		"origin_p4_gate_radio":
			VoiceoverManager.emit(station.game, "origin.phase4", "origin:p4", "Инес Кальдер" if Copy.ru() else "Inez Calder")
		"st1_first_paper":
			VoiceoverManager.emit(station.game, "story.first_paper", "story:first_paper", "Джона Пек" if Copy.ru() else "Jonah Peck")


## Draws subtle, readable environmental evolution on unbuilt station bays across Origin Phases 1..4:
## - Phase 1: smoky soot haze in unbuilt bays + rolled canvas bedrolls & crates in bay (1,1) + welded bulkhead bars on (1,0)
## - Phase 2: soot haze clears as Air Filter hums; warm string bulbs light Level 1 ceiling; bedrolls stay until Quarters built
## - Phase 3: floor bedrolls cleared into real Quarters bunks; welded gate bars remain on (1,0)
## - Phase 4+: welded gate bars cleared as Platform lights up.
static func draw_origin_yard_overlay(yard: Control, spot: Dictionary, rect: Rect2, kind: String, level: int, cell: int) -> void:
	if yard == null or yard.get("station") == null:
		return
	var st = yard.station
	if st == null or st.game == null or not OriginCampaign.is_from_one(st.game):
		return
	var p := OriginCampaign.phase(st.game)
	if p >= 5:
		return
	if kind != "dug":
		return
	if str(spot.get("pile", "")) != "":
		return

	# Phase 1: lingering diesel & surface soot haze in unventilated bays
	if p == 1:
		yard.draw_rect(rect, Color(0.05, 0.06, 0.08, 0.36))
		var wash := ArtPack.load_texture("res://assets/overlays/room_offline_256.webp")
		if wash != null:
			yard.draw_texture_rect(wash, rect, false, Color(0.55, 0.62, 0.72, 0.24))
		# Step 1 asks for an Air Filter "in an open bay": mark the bays it can go in until one is started.
		if st.game.build.is_empty() and OriginCampaign._built(st.game, "air_filter") == 0:
			yard.draw_rect(rect.grow(-4.0), Color(0.93, 0.78, 0.45, 0.85), false, 3.0)
	elif level == 1:
		# Phase 2+: clean air & warm overhead string bulbs along Level 1 corridor
		var wire_y := rect.position.y + rect.size.y * 0.11
		yard.draw_line(Vector2(rect.position.x + 6.0, wire_y), Vector2(rect.end.x - 6.0, wire_y), Color(0.20, 0.17, 0.14, 0.80), 1.5)
		for b in 3:
			var bx := rect.position.x + rect.size.x * (0.22 + 0.28 * float(b))
			yard.draw_circle(Vector2(bx, wire_y + 2.5), 7.0, Color(1.0, 0.78, 0.38, 0.14))
			yard.draw_circle(Vector2(bx, wire_y + 2.5), 2.2, Color(0.99, 0.88, 0.58, 0.92))

	# Phases 1-2: salvaged supply pile beside the Generator in bay (1, 1) until Quarters & Hydroponics are built
	if p <= 2 and level == 1 and cell == 1 and int(st.game.room_count("quarters")) == 0:
		var floor_y := rect.end.y - 2.0
		var scrap_tex := ArtPack.pile_texture("scrap")
		if scrap_tex != null:
			var pw := rect.size.x * 0.52
			var ph := pw * float(scrap_tex.get_height()) / maxf(float(scrap_tex.get_width()), 1.0)
			yard.draw_texture_rect(scrap_tex, Rect2(rect.position.x + rect.size.x * 0.24, floor_y - ph, pw, ph), false, Color(0.94, 0.90, 0.84, 0.92))

	# Phases 1-3: hand-painted collapsed gate rubble in bay (1, 0) until Platform gate is cleared in Phase 4
	if p <= 3 and level == 1 and cell == 0 and int(st.game.room_count("platform")) == 0:
		var r_floor := rect.end.y - 2.0
		var rub_tex := ArtPack.pile_texture("rubble")
		if rub_tex != null:
			var rw := rect.size.x * 0.62
			var rh := rw * float(rub_tex.get_height()) / maxf(float(rub_tex.get_width()), 1.0)
			yard.draw_texture_rect(rub_tex, Rect2(rect.position.x + 4.0, r_floor - rh, rw, rh), false, Color(0.86, 0.84, 0.82, 0.94))

	# The "Open bay" tag goes last, so the scrap and rubble art above never covers it.
	if p == 1 and st.game.build.is_empty() and OriginCampaign._built(st.game, "air_filter") == 0 and yard.has_method("_note_bar"):
		yard.call("_note_bar", rect, Copy.t("Open bay"), Color(0.10, 0.08, 0.05, 0.86), Color(0.93, 0.78, 0.45))


static func append_ledger_strip(station, expanded_default: bool) -> void:
	var game = station.game
	if game == null:
		return
	var rows: Array = []
	for row in game.choice_results:
		if int(row.get("week", 0)) == int(game.week):
			return
		if int(row.get("week", 0)) == int(game.week) - 1:
			rows.append(row)
	if rows.is_empty():
		return
	var lines: PackedStringArray = []
	for row in rows:
		var label := Copy.t(str(row.get("label", ""))).trim_suffix(".")
		var moved: Dictionary = row.get("changes", {})
		var said: String = station._change_text(moved)
		var regard: String = station._regard_text(row.get("regard", {}))
		if regard != "":
			said = regard if moved.is_empty() else "%s, %s" % [said, regard]
		lines.append("• %s : %s (%s)" % [Copy.t(str(row.get("title", ""))), label, said])

	var wkey := "%d:%d" % [int(game.get_instance_id()), int(game.week)]
	var is_open: bool = bool(_ledger_open_by_week.get(wkey, expanded_default))

	var box := PanelContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.set_meta("decision_ledger_strip", true)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.10, 0.08, 0.06, 0.68)
	style.border_color = Color(0.72, 0.60, 0.42, 0.42)
	style.set_border_width_all(1)
	style.set_corner_radius_all(4)
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 6
	style.content_margin_bottom = 6
	box.add_theme_stylebox_override("panel", style)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 4)
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(vbox)

	var detail := Label.new()
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail.add_theme_font_size_override("font_size", 14)
	detail.add_theme_color_override("font_color", Color("d9cbb4"))
	if station.body_font != null:
		detail.add_theme_font_override("font", station.body_font)
	detail.text = "\n".join(lines)
	detail.visible = is_open

	var title_word := Copy.t("Decision results")
	var toggle := Button.new()
	toggle.flat = true
	toggle.alignment = HORIZONTAL_ALIGNMENT_LEFT
	toggle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	toggle.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	toggle.add_theme_font_size_override("font_size", 14)
	if station.display_font != null:
		toggle.add_theme_font_override("font", station.display_font)
	for cname in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		toggle.add_theme_color_override(cname, Color("e2a63a") if cname == "font_hover_color" else Color("d9cbb4"))
	toggle.text = "%s %s (%d)" % ["−" if is_open else "+", title_word, lines.size()]
	var st_ref: WeakRef = weakref(station)
	var detail_ref: WeakRef = weakref(detail)
	var toggle_ref: WeakRef = weakref(toggle)
	toggle.pressed.connect(func() -> void:
		var det = detail_ref.get_ref()
		var tog = toggle_ref.get_ref()
		var st_live = st_ref.get_ref()
		if det == null or tog == null:
			return
		det.visible = not det.visible
		_ledger_open_by_week[wkey] = det.visible
		tog.text = "%s %s (%d)" % ["−" if det.visible else "+", title_word, lines.size()]
		if st_live != null:
			st_live._fit_card.call_deferred()
	)
	vbox.add_child(toggle)
	vbox.add_child(detail)
	station.card_body.add_child(box)


static func append_origin_capacity_note(station, parent_box: Control) -> void:
	if station == null or station.game == null or parent_box == null:
		return
	var game = station.game
	if not OriginCampaign.temp_storage_active(game):
		return
	var src := WeekForecast.capacity_sources(game)
	var temp_beds := int(src.get("temp_beds", 0))
	var stores: Dictionary = src.get("stores", {})
	var tf := int(stores.get("food", {}).get("temp_bonus", 0))
	var ta := int(stores.get("air", {}).get("temp_bonus", 0))
	var tm := int(stores.get("materials", {}).get("temp_bonus", 0))
	if temp_beds <= 0 and tf <= 0 and ta <= 0 and tm <= 0:
		return
	var line := ""
	if Copy.ru():
		line = "Временный резерв пролога: настилы +%d мест, ящики (еда +%d, воздух +%d, материалы +%d)." % [temp_beds, tf, ta, tm]
	else:
		line = "Temporary prologue capacity: floor bedrolls +%d, crates (food +%d, air +%d, materials +%d)." % [temp_beds, tf, ta, tm]
	var lab: Label = station._label(line, 13, false, false)
	lab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lab.add_theme_color_override("font_color", Color("d9cbb4"))
	parent_box.add_child(lab)


static func guard_against_empty_modal(station) -> bool:
	if station == null or station.dim == null or not station.dim.visible:
		return false
	if station.card_body != null and station.card_body.get_child_count() > 0:
		return false
	station.on_paper = false
	station._hide_modal()
	station._sync_waiting()
	return true
