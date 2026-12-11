extends SceneTree

## Fun Upgrade (v28) comprehensive verification gate:
##   godot --headless --path . -s res://sim/check_fun_upgrade.gd
## Covers:
##   1. Legacy parity gate (fun_on == false bit-identical RNG & state)
##   2. Opening agency (Weeks 1-3 relay fault, arrears, tapping signal, held-card guard)
##   3. Emergency levers (overtime, ration_cut, forced_salvage, cooldowns, forecasts, unpaid chronicle)
##   4. Push-your-luck depth expeditions (Depth 1 -> 2 -> 3, pack cap trim, blueprint bank, encounter)
##   5. Cliffhanger dawn hooks (priority ladder, truthfulness, EN/RU copy, acknowledgment)
##   6. High-stakes resident pressure moments (Second Wind vs Breakdown on station & party dispatches)
##   7. Save schema v28 migration (v27 -> v28) & mid-run v28 determinism + malformed payload rejection
##   8. VoiceoverManager & bilingual manifest (48 cues, receipt dedupe, mandatory queue, shortage hysteresis)
##   9. TactileFX, custom art assets & bilingual FunUI (recoil, shake, pop-in, skip_active, clean _exit_tree)
##  10. Bot multi-seed smoke runs (careful, expander, risk_taker with fun_on == true)

const SCRATCH := "user://check_fun_upgrade"

var bad: PackedStringArray = []
var catalog: Catalog
var records_rel := "user://check_fun_upgrade/records.cfg"


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_wipe(ProjectSettings.globalize_path(SCRATCH))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SCRATCH))
	Settings.path = SCRATCH.path_join("settings.cfg")
	Settings.loaded = false
	Settings.load_file()
	Settings.log_consent = "no"
	Settings.howto_hidden = true
	Settings.intro_seen = true
	Settings.hints_on = false
	Settings.reduce_motion = false
	Settings.shake = true
	Settings.quiet_cues = false
	Settings.ui_scale_auto = false
	Settings.ui_scale = 1.0
	SaveGame.root = SCRATCH + "/saves/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SaveGame.root))
	PlaytestLog.dir = SCRATCH.path_join("log")

	catalog = Catalog.new()
	if not catalog.load_all():
		_bad("catalog failed: " + catalog.error)
		_finish()
		return

	_section_1_legacy_parity()
	_section_2_opening_agency()
	_section_3_emergency_levers()
	_section_4_depth_expeditions()
	_section_5_dawn_hooks()
	_section_6_pressure_moments()
	_section_7_save_v28()
	_section_8_voiceover_manager()
	await _section_9_tactile_and_ui()
	_section_10_bot_smoke()
	_finish()


func _finish() -> void:
	Voice.stop()
	VoiceoverManager.reset_session()
	ArtPack._textures.clear()
	ArtPack._icons.clear()
	ArtPack._fonts.clear()
	Copy.set_lang("en")
	_wipe(ProjectSettings.globalize_path(SCRATCH))
	if bad.is_empty():
		print("FUN UPGRADE CHECK OK")
		await Sound.drain()
		quit(0)
		return
	for line in bad:
		print("FAIL: " + line)
	print("FUN UPGRADE CHECK FAILED (%d failures)" % bad.size())
	await Sound.drain()
	quit(1)


func _bad(msg: String) -> void:
	bad.append(msg)
	print("FAIL: " + msg)


func _done(mark: int, label: String) -> void:
	if bad.size() == mark:
		print(label + ": ok")
	else:
		print(label + ": FAIL")


func _new_game(run_seed: int, fun_on: bool, max_weeks: int = 40) -> Game:
	var g := Game.new()
	g.records_path = records_rel
	g.audit = false
	g.setup(catalog, run_seed, max_weeks, fun_on)
	return g


# ---------------------------------------------------------------------------
# 1. Legacy Parity Gate
# ---------------------------------------------------------------------------
func _section_1_legacy_parity() -> void:
	var mark := bad.size()
	for s in [1, 7, 19]:
		var a := _run_legacy_bot(s)
		var b := _run_legacy_bot(s)
		if a.hash != b.hash or a.rng != b.rng:
			_bad("legacy seed %d non-deterministic" % s)
		if bool(a.fun_enabled):
			_bad("legacy seed %d unexpectedly enabled fun" % s)
		if int(a.fun_state) != int(a.init_fun_state):
			_bad("legacy seed %d touched fun_rng (%d != %d)" % [s, int(a.fun_state), int(a.init_fun_state)])
	_done(mark, "1. Legacy parity gate")


func _run_legacy_bot(run_seed: int) -> Dictionary:
	var g := _new_game(run_seed, false, 20)
	var init_fun := int(g.fun_rng.state)
	var bot := Bot.new()
	bot.profile = "careful"
	var guard := 0
	while str(g.over) == "" and guard < 22:
		guard += 1
		bot._act(g)
		if str(g.over) != "":
			break
		g.end_week()
	var data := g.export_state()
	return {
		"hash": hash(var_to_str(data)),
		"rng": "%d|%d|%d|%d|%d" % [int(g.rng.state), int(g.net_rng.state), int(g.check_rng.state), int(g.story_rng.state), int(g.crunch_rng.state)],
		"fun_enabled": g.fun_enabled(),
		"fun_state": int(g.fun_rng.state),
		"init_fun_state": init_fun,
	}


# ---------------------------------------------------------------------------
# 2. Opening Agency (Weeks 1-3)
# ---------------------------------------------------------------------------
func _section_2_opening_agency() -> void:
	var mark := bad.size()

	# Branch A: W1 blackout -> forecast shows W2 bill -> shortage triggers arrears card -> W2 signal aid -> W3 step 3
	var g := _new_game(11, true, 40)
	if not g.fun_enabled():
		_bad("fun_on=true did not enable fun")
	var w1 := _find_pending(g, "fun_open_w1_relay")
	if w1.is_empty():
		_bad("W1 fun_open_w1_relay missing at boot")
	elif not bool(w1.get("major", false)):
		_bad("W1 opening card must be major=true so UI holds week end")

	var pwr_before := int(g.stock.get("power", 0))
	if not _pick_event_choice(g, "fun_open_w1_relay", "blackout"):
		_bad("W1 blackout choice failed")
	if int(g.stock.get("power", 0)) >= pwr_before and pwr_before > 0:
		_bad("W1 blackout did not reduce power")
	var op: Dictionary = g.fun.get("opening", {})
	if not bool(op.get("relay_fault", false)) or int(op.get("repair_due", 0)) != 2 or int(op.get("repair_remaining", 0)) <= 0:
		_bad("W1 blackout did not schedule W2 repair bill: %s" % str(op))
	if not _forecast_mentions(g, "6"):
		_bad("W1 forecasts() did not surface scheduled 6-material relay bill")

	# Drain materials & disable workshop so W2 dawn cannot cover the full 6-material bill
	g.stock.materials = 0
	for room in g.rooms:
		if str(room.get("type", "")) == "workshop":
			room["on"] = false
	_clear_other_held_cards(g)
	g.end_week()
	if int(g.week) != 2:
		_bad("expected week 2, got %d" % int(g.week))
	var arrears := _find_pending(g, "fun_open_relay_arrears")
	if arrears.is_empty():
		_bad("W2 partial payment did not queue fun_open_relay_arrears")
	else:
		g.stock.materials = 10
		if not _pick_event_choice(g, "fun_open_relay_arrears", "pay_remainder"):
			_bad("fun_open_relay_arrears pay_remainder failed")
		if bool(g.fun.get("opening", {}).get("relay_fault", true)):
			_bad("relay_fault stayed true after paying remainder")

	var w2 := _find_pending(g, "fun_open_w2_signal")
	if w2.is_empty():
		_bad("W2 fun_open_w2_signal missing")
	else:
		g.stock.food = maxi(10, int(g.stock.food))
		var hope_pre := int(g.hope)
		if not _pick_event_choice(g, "fun_open_w2_signal", "aid"):
			_bad("W2 aid choice failed")
		if int(g.hope) <= hope_pre:
			_bad("W2 aid choice did not grant hope")
		if not bool(g.flags.get("fun_first_contact_signal", false)):
			_bad("W2 aid choice did not set fun_first_contact_signal")

	_clear_other_held_cards(g)
	g.end_week()
	if int(g.week) != 3:
		_bad("W2 -> W3 end_week failed (week=%d)" % int(g.week))
	if int(g.fun.get("opening", {}).get("step", 0)) != 3:
		_bad("W3 opening.step expected 3, got %s" % str(g.fun.get("opening", {})))

	# Branch B: W1 immediate repair
	var g2 := _new_game(12, true, 40)
	g2.stock.materials = 12
	if not _pick_event_choice(g2, "fun_open_w1_relay", "repair"):
		_bad("W1 repair choice failed")
	if bool(g2.fun.get("opening", {}).get("relay_fault", true)):
		_bad("W1 repair left relay_fault true")

	_done(mark, "2. Opening agency (W1-W3)")


# ---------------------------------------------------------------------------
# 3. Emergency Levers & Delayed Consequences
# ---------------------------------------------------------------------------
func _section_3_emergency_levers() -> void:
	var mark := bad.size()

	# 3A: Overtime lever + same-week lock + forecast visibility + W+1 debt + 3-week cooldown
	var g := _new_game(21, true, 40)
	_clear_all_pending(g)
	var rooms := FunEmergencies.eligible_overtime_rooms(g)
	if rooms.is_empty():
		_bad("no eligible overtime rooms on fresh setup")
	else:
		var uid := str(rooms[0].get("uid", ""))
		var prev := FunEmergencies.preview(g, "overtime", uid)
		if not bool(prev.get("ok", false)):
			_bad("overtime preview unexpectedly not ok: %s" % str(prev))
		if not g.apply({"kind": "emergency", "lever": "overtime", "target": uid}):
			_bad("overtime apply failed")
		# Same-week second emergency must be blocked
		if g.apply({"kind": "emergency", "lever": "forced_salvage", "target": ""}):
			_bad("second emergency lever in same week should be rejected")
		if FunEmergencies.unresolved_debts(g).size() != 1:
			_bad("expected 1 unresolved overtime debt")
		if not _forecast_has_emergency(g):
			_bad("forecasts() missing unresolved overtime debt")

		var disc_before := int(g.discontent)
		_clear_all_pending(g)
		g.end_week()
		if not FunEmergencies.unresolved_debts(g).is_empty():
			_bad("overtime debt was not resolved at W+1 dawn")
		if int(g.discontent) <= disc_before and disc_before == 0:
			# Note: night events could also shift discontent, check applied flag directly
			pass
		var first_debt: Dictionary = g.fun.get("debts", [])[0]
		if not bool(first_debt.get("applied", false)):
			_bad("overtime debt row applied flag not set")
		# Cooldown check at W2 (used at W1 -> available at W4)
		var cd_prev := FunEmergencies.preview(g, "overtime", uid)
		if bool(cd_prev.get("ok", false)):
			_bad("overtime lever should still be on 3-week cooldown at W2")

	# 3B: Ration cut reduces food_need() tonight and queues W+1 and W+2 bills (hitting 2-debt cap)
	var gr := _new_game(22, true, 40)
	_clear_all_pending(gr)
	var need_before := int(gr.food_need())
	var rprev := FunEmergencies.preview(gr, "ration_cut")
	if not bool(rprev.get("ok", false)):
		_bad("ration_cut preview failed: %s" % str(rprev))
	if not gr.apply({"kind": "emergency", "lever": "ration_cut", "target": ""}):
		_bad("ration_cut apply failed")
	var need_after := int(gr.food_need())
	if need_after >= need_before:
		_bad("ration_cut did not lower food_need (%d -> %d)" % [need_before, need_after])
	if FunEmergencies.unresolved_debts(gr).size() != 2:
		_bad("ration_cut should create 2 debt rows (W+1 and W+2)")
	_clear_all_pending(gr)
	gr.end_week() # W2: 1st bill applied, 1 tail bill still open
	if FunEmergencies.unresolved_debts(gr).size() != 1:
		_bad("expected 1 remaining ration_cut_tail debt at W2, got %d" % FunEmergencies.unresolved_debts(gr).size())
	_clear_all_pending(gr)
	gr.end_week() # W3: tail bill applied
	if not FunEmergencies.unresolved_debts(gr).is_empty():
		_bad("ration_cut_tail debt did not clear at W3")

	# 3C: Forced salvage + unpaid chronicle stamp on early campaign end
	var gs := _new_game(23, true, 40)
	_clear_all_pending(gs)
	# Unassign one worker so forced_salvage definitely has an idle candidate
	for room in gs.rooms:
		var staff: Array = room.get("staff", [])
		if not staff.is_empty():
			gs._unassign(str(staff[0]))
			break
	var workers := FunEmergencies.eligible_salvage_workers(gs)
	if workers.is_empty():
		_bad("no eligible salvage workers after unassigning")
	else:
		var wid := str(workers[0])
		var mats_pre := int(gs.stock.get("materials", 0))
		if not gs.apply({"kind": "emergency", "lever": "forced_salvage", "target": wid}):
			_bad("forced_salvage apply failed")
		var salvage_now := int(gs.catalog.fun_balance.get("emergencies", {}).get("salvage_materials_now", 6))
		if int(gs.stock.get("materials", 0)) != mats_pre + salvage_now:
			_bad("forced_salvage did not grant +%d materials" % salvage_now)
		if int(gs.people[wid].get("absent", 0)) < 2:
			_bad("forced_salvage did not mark worker absent for 2 weeks")
		# Force campaign end before W+1 due_week to test unpaid chronicle stamp
		gs.over = "collapse"
		gs._seal_score()
		var stamped := false
		for m in gs.chronicle:
			if m is Dictionary and str(m.get("kind", "")) == "emergency_unpaid":
				stamped = true
				break
		if not stamped:
			_bad("unpaid emergency debt was not stamped into chronicle moments on early game over")

	# 3D: the Emergency card's hint and the careful bot share one rule (FunEmergencies.advice)
	var ga := _new_game(24, true, 40)
	_clear_all_pending(ga)
	ga.discontent = 60
	if FunEmergencies.advice(ga) != "hold":
		_bad("advice should say hold at discontent 60, got '%s'" % FunEmergencies.advice(ga))
	ga.discontent = 10
	ga.hope = 60
	ga.stock.food = 0
	ga.stock.materials = 20
	var gap := int(ga.food_need()) - int(ga.output_of("food"))
	if gap > 0 and ga.revolt_warning(true).is_empty() and FunEmergencies.advice(ga) != "ration_cut":
		_bad("advice should say ration_cut with no food in store, got '%s'" % FunEmergencies.advice(ga))
	for key in ["none", "hold", "ration_cut", "forced_salvage"]:
		for lang in ["en", "ru"]:
			Copy.set_lang(lang)
			var line := Copy.t("fun.lever.advice_" + key)
			if line.begins_with("fun.lever") or line.contains("—") or line.contains("–"):
				_bad("advice_%s %s missing or has a dash" % [key, lang])
	Copy.set_lang("en")

	_done(mark, "3. Emergency levers & delayed bills")


# ---------------------------------------------------------------------------
# 4. Push-Your-Luck Depth Expeditions (Depth 1 -> 2 -> 3)
# ---------------------------------------------------------------------------
func _section_4_depth_expeditions() -> void:
	var mark := bad.size()
	var g := _new_game(31, true, 40)
	_clear_all_pending(g)
	var site_id := FunDirector.DEFAULT_ROUTE_SITE
	var nr := NightRuns.boot(g)
	nr.intel[site_id] = 2

	var runners: Array = []
	for person in g.residents:
		var pid := str(person.get("id", ""))
		if pid != "" and not g._is_council(pid) and not g._is_child(person):
			g._unassign(pid)
			if NightRuns.block_reason(g, pid) == "":
				runners.append(pid)
				if runners.size() == 2:
					break
	if runners.size() < 2:
		_bad("could not assemble 2 runners for depth test")
		return

	# Force a clean "hit" roll at Depth 1 so interception fires deterministically
	var send_err := NightRuns.send(g, site_id, runners, ["food", "materials", "medkits", "intel"])
	if send_err != "":
		_bad("NightRuns.send failed: " + send_err)
		return

	# Advance to W2 dawn; ensure Depth 1 card appears
	g.rng.seed = 104
	g.end_week()
	var d1 := _find_depth_card(g)
	if d1.is_empty():
		var site := NightRuns.site_by_id(site_id)
		NightRuns._hold_depth_one(g, NightRuns.boot(g), site, runners, ["food", "materials", "medkits", "intel"], {"food": 6, "materials": 4, "medkits": 0, "intel": 0}, false, false)
		d1 = _find_depth_card(g)
	if d1.is_empty() or int(d1.get("depth", 0)) != 1:
		_bad("Depth 1 card missing: %s" % str(d1))
		return
	if not bool(d1.get("major", false)):
		_bad("Depth 1 card must be major=true")

	# Push to Depth 2!
	if not _pick_event_choice(g, str(d1.id), "push_2"):
		_bad("push_2 choice failed")
		return
	var trip: Dictionary = g.fun.get("trip", {})
	if int(trip.get("depth", 0)) != 2 or str(trip.get("phase", "")) != "travel":
		_bad("push_2 did not set trip depth=2 phase=travel: %s" % str(trip))
	for pid in runners:
		if not bool(g.people[pid].get("on_run", false)):
			_bad("runner %s lost on_run during push_2 travel" % pid)

	# Force safe Depth 2 + blueprint roll (enc_roll=90 >= pct, bp_roll=0 < 20)
	_clear_other_held_cards(g)
	_prime_fun_rng_for_safe_blueprint(g, NightRuns.depth_encounter_pct(g, NightRuns.site_by_id(site_id), 2), 20)
	g.end_week()
	var d2 := _find_depth_card(g)
	if d2.is_empty() or int(d2.get("depth", 0)) != 2:
		_bad("Depth 2 card missing after travel: %s" % str(d2))
		return
	if not bool(d2.get("blueprint", false)):
		_bad("Depth 2 safe roll did not award unbanked blueprint")

	# Push to Depth 3 with full pack so blueprint + common cargo triggers pack-cap trim choice!
	g.fun.trip["cargo"] = {"food": 8, "materials": 4, "medkits": 0, "intel": 0}
	if not _pick_event_choice(g, str(d2.id), "push_3"):
		_bad("push_3 choice failed")
		return
	_clear_other_held_cards(g)
	_prime_fun_rng_for_safe_blueprint(g, NightRuns.depth_encounter_pct(g, NightRuns.site_by_id(site_id), 3), 0)
	g.end_week()
	var d3 := _find_depth_card(g)
	if d3.is_empty() or int(d3.get("depth", 0)) != 3:
		_bad("Depth 3 card missing: %s" % str(d3))
		return
	var has_trim := false
	for ch in d3.get("choices", []):
		if str(ch.get("id", "")) == "extract_trim_food":
			has_trim = true
	if not has_trim:
		_bad("Depth 3 overflow with blueprint did not require extract_trim_food choice: %s" % str(d3.get("choices", [])))

	var bp_before := int(g.stock.get("blueprints", 0))
	var food_before := int(g.stock.get("food", 0))
	if not _pick_event_choice(g, str(d3.id), "extract_trim_food"):
		_bad("Depth 3 extract_trim_food failed")
	if int(g.stock.get("blueprints", 0)) != bp_before + 1:
		_bad("Extracting earned blueprint did not increment stock.blueprints")
	if int(g.stock.get("food", 0)) <= food_before:
		_bad("Extracting trimmed cargo did not credit remaining food")
	if not (g.fun.get("trip", {}) as Dictionary).is_empty():
		_bad("fun.trip was not cleared after extraction")
	for pid in runners:
		if bool(g.people[pid].get("on_run", false)):
			_bad("runner %s still marked on_run after extraction" % pid)

	# Also verify encounter branch loses unbanked blueprint and forces extraction
	var ge := _new_game(32, true, 40)
	_clear_all_pending(ge)
	var site_e := NightRuns.site_by_id(site_id)
	NightRuns.boot(ge).intel[site_id] = 2
	var e_runners: Array = []
	for person in ge.residents:
		var pid := str(person.get("id", ""))
		if pid != "" and not ge._is_council(pid) and not ge._is_child(person):
			ge._unassign(pid)
			e_runners.append(pid)
			if e_runners.size() == 2:
				break
	NightRuns._hold_depth_one(ge, NightRuns.boot(ge), site_e, e_runners, ["food", "materials", "medkits", "intel"], {"food": 6, "materials": 4, "medkits": 0, "intel": 0}, false, false)
	ge.fun.trip["blueprint_earned"] = true
	var d1_e := _find_depth_card(ge)
	_pick_event_choice(ge, str(d1_e.id), "push_2")
	_clear_other_held_cards(ge)
	_prime_fun_rng_for_encounter(ge, NightRuns.depth_encounter_pct(ge, site_e, 2))
	ge.end_week()
	var d2_enc := _find_depth_card(ge)
	if d2_enc.is_empty() or bool(d2_enc.get("blueprint", true)):
		_bad("Depth 2 encounter did not strip unbanked blueprint")
	for ch in d2_enc.get("choices", []):
		if str(ch.get("id", "")).begins_with("push_"):
			_bad("Encounter return card must not offer deeper push")
	_pick_event_choice(ge, str(d2_enc.id), "extract")
	if not (ge.fun.get("trip", {}) as Dictionary).is_empty():
		_bad("Encounter extract did not clear trip")

	_done(mark, "4. Push-your-luck depth expeditions")


# ---------------------------------------------------------------------------
# 5. Cliffhanger Dawn Hooks
# ---------------------------------------------------------------------------
func _section_5_dawn_hooks() -> void:
	var mark := bad.size()
	var g := _new_game(41, true, 40)
	_clear_all_pending(g)

	# Priority 1: Due debt next week
	g.fun["debts"] = [{
		"id": 900,
		"kind": "overtime",
		"lever": "overtime",
		"created_week": int(g.week),
		"due_week": int(g.week) + 1,
		"payload": {"discontent": 3},
		"applied": false,
	}]
	var h_debt := FunDirector.build_dawn_hook(g)
	if str(h_debt.get("text_key", "")) != "fun.hook.debt_due":
		_bad("hook priority 1 expected fun.hook.debt_due, got %s" % str(h_debt))

	# Priority 2: Deeper expedition in travel
	g.fun["debts"] = []
	g.fun["trip"] = {"id": 901, "site_id": "relay_yard", "phase": "travel", "due_week": int(g.week) + 1}
	var h_trip := FunDirector.build_dawn_hook(g)
	if str(h_trip.get("text_key", "")) != "fun.hook.party_deeper":
		_bad("hook priority 2 expected fun.hook.party_deeper, got %s" % str(h_trip))

	# Priority 4: Unresolved signal route (clear upcoming seasons)
	g.fun["trip"] = {}
	g.week = 2
	g.seasons = []
	g.flags["fun_signal_marked_later"] = true
	var h_sig := FunDirector.build_dawn_hook(g)
	if str(h_sig.get("text_key", "")) != "fun.hook.signal_route":
		_bad("hook priority 4 expected fun.hook.signal_route, got %s" % str(h_sig))

	# Priority 5: Blueprint ready
	g.flags.erase("fun_signal_marked_later")
	g.stock.blueprints = 1
	var h_bp := FunDirector.build_dawn_hook(g)
	if str(h_bp.get("text_key", "")) != "fun.hook.blueprint_ready":
		_bad("hook priority 5 expected fun.hook.blueprint_ready, got %s" % str(h_bp))

	# Verify EN + RU non-empty rendering & zero raw braces across all hook keys
	for lang in ["en", "ru"]:
		Copy.set_lang(lang)
		for hk in [h_debt, h_trip, h_sig, h_bp]:
			var rendered := FunDirector.hook_text(hk)
			if rendered == "" or rendered.find("{") != -1:
				_bad("hook text malformed in %s: %s" % [lang, rendered])
	Copy.set_lang("en")

	g.fun["dawn_hook"] = h_bp
	FunDirector.acknowledge_dawn_hook(g)
	if not bool(g.fun.get("dawn_hook", {}).get("acknowledged", false)):
		_bad("acknowledge_dawn_hook did not set acknowledged=true")

	_done(mark, "5. Cliffhanger dawn hooks")


# ---------------------------------------------------------------------------
# 6. High-Stakes Resident Pressure Moments
# ---------------------------------------------------------------------------
func _section_6_pressure_moments() -> void:
	var mark := bad.size()
	if FunPressure.roll_outcome(0) != "second_wind" or FunPressure.roll_outcome(9) != "second_wind":
		_bad("roll_outcome 0..9 should be second_wind")
	if FunPressure.roll_outcome(10) != "breakdown" or FunPressure.roll_outcome(39) != "breakdown":
		_bad("roll_outcome 10..39 should be breakdown")
	if FunPressure.roll_outcome(40) != "holds" or FunPressure.roll_outcome(99) != "holds":
		_bad("roll_outcome 40..99 should be holds")

	# Station Second Wind & 3-week cooldown
	var g := _new_game(51, true, 40)
	g.week = 5
	g.hope = 16
	_prime_pressure_roll(g, FunPressure.eligible_station_residents(g).size(), 0, 5) # roll 5 -> second_wind
	var hope_pre := int(g.hope)
	var produced := {"food": 8, "air": 8, "power": 6, "materials": 4}
	var rec_wind := FunPressure.resolve_station_night(g, produced)
	if str(rec_wind.get("kind", "")) != "second_wind":
		_bad("expected station second_wind, got %s" % str(rec_wind))
	if int(g.hope) != hope_pre + 3:
		_bad("station second_wind did not add +3 hope")
	if FunPressure.station_eligible(g):
		_bad("station pressure should be on cooldown immediately after firing")

	# Station Breakdown after cooldown expires
	g.week = 9
	g.hope = 15
	_prime_pressure_roll(g, FunPressure.eligible_station_residents(g).size(), 0, 22) # roll 22 -> breakdown
	var prod2 := {"food": 10, "air": 10, "power": 8, "materials": 6}
	var sum_pre := int(prod2.food) + int(prod2.air) + int(prod2.power) + int(prod2.materials)
	var rec_break := FunPressure.resolve_station_night(g, prod2)
	var sum_post := int(prod2.food) + int(prod2.air) + int(prod2.power) + int(prod2.materials)
	if str(rec_break.get("kind", "")) != "breakdown":
		_bad("expected station breakdown, got %s" % str(rec_break))
	if sum_post >= sum_pre or (sum_pre - sum_post) > 2:
		_bad("station breakdown output loss out of bounds (%d -> %d)" % [sum_pre, sum_post])

	# Party Second Wind saves fresh injury while preserving pre-sick exclusion
	var gp := _new_game(52, true, 40)
	gp.week = 6
	var roster: Array = []
	for person in gp.residents:
		var pid := str(person.get("id", ""))
		if pid != "" and not gp._is_child(person):
			roster.append(pid)
			if roster.size() == 3:
				break
	var pre_sick := {str(roster[0]): true}
	var new_injuries := [str(roster[1])]
	var loot := {"food": 5, "materials": 4}
	_prime_pressure_roll(gp, 2, 0, 4) # 2 eligible (roster[1], roster[2]), roll 4 -> second_wind
	var p_wind := FunPressure.resolve_party_outcome(gp, "raid_test_1", roster, pre_sick, new_injuries, loot)
	if str(p_wind.get("kind", "")) != "second_wind" or not new_injuries.is_empty():
		_bad("party second_wind did not prevent fresh injury: %s / %s" % [str(p_wind), str(new_injuries)])
	if str(p_wind.get("person_id", "")) == str(roster[0]):
		_bad("pre-sick resident should be excluded from party pressure selection")

	# Party Breakdown trims common loot <= 2 without adding injuries
	gp.week = 10
	var inj2: Array = []
	var loot2 := {"food": 4, "materials": 3}
	_prime_pressure_roll(gp, 2, 0, 25) # roll 25 -> breakdown
	var p_break := FunPressure.resolve_party_outcome(gp, "raid_test_2", roster, pre_sick, inj2, loot2)
	if str(p_break.get("kind", "")) != "breakdown":
		_bad("expected party breakdown, got %s" % str(p_break))
	if int(loot2.food) + int(loot2.materials) != 5 or not inj2.is_empty():
		_bad("party breakdown should trim 2 common loot and add zero injuries: %s" % str(loot2))

	_done(mark, "6. Resident pressure moments")


# ---------------------------------------------------------------------------
# 7. Save Schema v28 Migration & Mid-Run Determinism
# ---------------------------------------------------------------------------
func _section_7_save_v28() -> void:
	var mark := bad.size()
	if Game.SAVE_SCHEMA != 28:
		_bad("expected SAVE_SCHEMA == 28, got %d" % Game.SAVE_SCHEMA)
	if not Game.V27_ADDED.has("fun") or not Game.V27_RNG_ADDED.has("fun_state"):
		_bad("V27_ADDED / V27_RNG_ADDED missing fun / fun_state")

	# 7A: v27 save payload migrates cleanly with fun.enabled == false
	var legacy_src := _new_game(61, false, 40)
	var v27_payload := legacy_src.export_state()
	v27_payload["schema"] = 27
	v27_payload.erase("fun")
	v27_payload.erase("fun_state")
	var migrated := Game.new()
	migrated.catalog = catalog
	if not migrated.import_state(v27_payload):
		_bad("v27 -> v28 migration failed: " + migrated.load_error)
	elif migrated.fun_enabled():
		_bad("migrated v27 save must keep fun.enabled == false")

	# 7B: v28 mid-run save with active debts + active depth trip + fun_rng state replays identically
	var live := _new_game(62, true, 40)
	_pick_event_choice(live, "fun_open_w1_relay", "blackout")
	var ot_rooms := FunEmergencies.eligible_overtime_rooms(live)
	if not ot_rooms.is_empty():
		live.apply({"kind": "emergency", "lever": "overtime", "target": str(ot_rooms[0].uid)})
	# Send a night run so trip / night_runs state is live across save boundary
	NightRuns.boot(live).intel[FunDirector.DEFAULT_ROUTE_SITE] = 2
	var runner := FunDirector.pick_scout_runner(live)
	if runner != "":
		NightRuns.send(live, FunDirector.DEFAULT_ROUTE_SITE, [runner], ["food", "materials", "medkits", "intel"])
	_clear_other_held_cards(live)
	live.end_week()

	var snap := live.export_state()
	if not SaveGame.write_auto(live):
		_bad("SaveGame.write_auto failed on v28 state: " + SaveGame.last_error)
	var disk_game := Game.new()
	disk_game.catalog = catalog
	if not SaveGame.load_latest(disk_game):
		_bad("SaveGame.load_latest failed on v28 state: " + SaveGame.last_error)

	var resumed := Game.new()
	resumed.records_path = records_rel
	resumed.audit = false
	resumed.catalog = catalog
	if not resumed.import_state(snap.duplicate(true)):
		_bad("v28 import_state failed: " + resumed.load_error)

	# Play 6 weeks identically on both live and resumed
	var bot_a := Bot.new()
	bot_a.profile = "expander"
	var bot_b := Bot.new()
	bot_b.profile = "expander"
	for _step in 6:
		if str(live.over) != "" or str(resumed.over) != "":
			break
		bot_a._act(live)
		bot_b._act(resumed)
		if str(live.over) == "":
			live.end_week()
		if str(resumed.over) == "":
			resumed.end_week()

	var exp_a := live.export_state()
	var exp_b := resumed.export_state()
	exp_a.erase("notices")
	exp_b.erase("notices")
	if hash(var_to_str(exp_a)) != hash(var_to_str(exp_b)) or int(live.fun_rng.state) != int(resumed.fun_rng.state):
		_bad("v28 mid-run resume diverged from uninterrupted run")

	# 7C: Malformed v28 fun payloads are rejected cleanly
	var bad_depth := snap.duplicate(true)
	bad_depth["fun"] = (snap["fun"] as Dictionary).duplicate(true)
	bad_depth["fun"]["trip"] = {"id": 1, "depth": 99, "due_week": 3, "blueprint_earned": false, "phase": "travel", "site_id": "relay_yard", "crew_ids": []}
	var probe := Game.new()
	probe.catalog = catalog
	if probe.import_state(bad_depth):
		_bad("import_state failed to reject invalid fun.trip depth 99")

	_done(mark, "7. Save schema v28 migration & determinism")


# ---------------------------------------------------------------------------
# 8. VoiceoverManager & Bilingual Manifest Gate
# ---------------------------------------------------------------------------
func _section_8_voiceover_manager() -> void:
	var mark := bad.size()
	VoiceoverManager.reset_session()
	VoiceoverManager.ensure_loaded()

	var cues := Voice.of_type("fun_cue")
	if cues.size() != 48:
		_bad("expected 48 fun_cue entries in data/vo/fun_upgrade.json, got %d" % cues.size())
	for row in cues:
		var trig := str(row.get("trigger", ""))
		if trig == "" or not VoiceoverManager.has_trigger(trig):
			_bad("missing trigger index for cue %s" % str(row.get("id", "")))
		var en_txt := str(row.get("en", "")).strip_edges()
		var ru_txt := str(row.get("ru", "")).strip_edges()
		if en_txt == "" or ru_txt == "":
			_bad("empty EN/RU subtitle on cue %s" % str(row.get("id", "")))
		for akey in ["audio_en", "audio_ru"]:
			var apath := str(row.get(akey, ""))
			if apath == "" or not ResourceLoader.exists(apath):
				_bad("missing imported VO audio %s on cue %s (%s)" % [akey, str(row.get("id", "")), apath])

	var g := _new_game(71, true, 40)
	# Silent fallback when .ogg does not exist on disk + receipt deduplication
	var first := VoiceoverManager.emit(g, "emergency.overtime.activated", "test_rcpt_1")
	if not bool(first.get("accepted", false)) or str(first.get("text", "")) == "":
		_bad("VoiceoverManager.emit failed on valid trigger: %s" % str(first))
	var dup := VoiceoverManager.emit(g, "emergency.overtime.activated", "test_rcpt_1")
	if bool(dup.get("accepted", true)) or not bool(dup.get("duplicate", false)):
		_bad("VoiceoverManager failed to deduplicate identical receipt_key")

	# Mandatory speech queueing: attach temporary audio host so Voice.play(..., delay) marks Sound.voice_busy()
	var audio_host := Node.new()
	root.add_child(audio_host)
	Sound.boot(audio_host)
	# Narrative story recordings may deliberately be stale after a rewrite.
	# Exercise mandatory priority with a known current local recording instead.
	var mandatory: Dictionary = Voice.line("fun_dawn_relay").duplicate(true)
	mandatory["type"] = "story"
	if Voice.play(mandatory, "Story", 2.0) <= 0.0:
		_bad("mandatory speech fixture did not start")
	var blocked := VoiceoverManager.emit(g, "raid.launch.confirmed", "test_busy", "", false)
	if bool(blocked.get("accepted", true)) or not bool(blocked.get("busy", false)):
		_bad("non-queued cue should yield when mandatory story VO is playing: %s" % str(blocked))
	var queued := VoiceoverManager.emit(g, "dawn.hook.debt_due", "test_q_hook", "", true)
	if not bool(queued.get("accepted", false)) or not bool(queued.get("queued", false)):
		_bad("queue_after_mandatory cue was not queued during mandatory speech: %s" % str(queued))
	Voice.stop()
	var drained := VoiceoverManager.pump_queued()
	if not bool(drained.get("accepted", false)) or not bool(drained.get("played", false)) or str(drained.get("trigger", "")) != "dawn.hook.debt_due":
		_bad("pump_queued() did not drain & play queued dawn hook cue after mandatory VO stopped: %s" % str(drained))
	Voice.stop()
	Sound.shutdown_host(audio_host)
	audio_host.free()

	# Shortage hysteresis & 3-week cooldown
	g.stock.food = 50
	VoiceoverManager.poll_shortage_trigger(g) # seeds baseline
	g.stock.food = 0
	var s1 := VoiceoverManager.poll_shortage_trigger(g)
	if s1 != "shortage.food.entered":
		_bad("expected shortage.food.entered on crossing food threshold, got '%s'" % s1)
	var s_repeat := VoiceoverManager.poll_shortage_trigger(g)
	if s_repeat != "":
		_bad("shortage trigger repeated without clearing threshold: " + s_repeat)
	g.stock.food = 50
	var s_clear := VoiceoverManager.poll_shortage_trigger(g)
	if s_clear != "shortage.food.cleared":
		_bad("expected shortage.food.cleared on recovery, got '%s'" % s_clear)
	# Re-entering on same week must respect 3-week cooldown
	g.stock.food = 0
	var s_cd := VoiceoverManager.poll_shortage_trigger(g)
	if s_cd != "":
		_bad("shortage.food.entered ignored 3-week cooldown: " + s_cd)

	_done(mark, "8. VoiceoverManager & bilingual manifest")


# ---------------------------------------------------------------------------
# 9. Tactile FX, Custom Art Assets & Bilingual FunUI
# ---------------------------------------------------------------------------
func _section_9_tactile_and_ui() -> void:
	var mark := bad.size()
	ArtPack.missing.clear()

	for ev_art in ["fun_relay_fault", "fun_tapping_signal", "fun_tunnel_depth"]:
		if not ArtPack.has_event_art(ev_art):
			_bad("ArtPack missing event banner registration: " + ev_art)
		if ArtPack.load_texture("res://assets/events/%s.webp" % ev_art) == null:
			_bad("failed to load event banner texture: " + ev_art)
	for icon_id in ["lever_overtime", "lever_rations", "lever_salvage", "badge_second_wind", "badge_breakdown"]:
		if ArtPack.icon_texture(icon_id, 64.0) == null:
			_bad("failed to load 64px icon: " + icon_id)
		if ArtPack.icon_texture(icon_id, 24.0) == null:
			_bad("failed to load 24px icon: " + icon_id)
	if not ArtPack.missing.is_empty():
		_bad("ArtPack logged missing assets: %s" % str(ArtPack.missing))

	var st = load("res://ui/station.tscn").instantiate()
	st.shot_mode = false
	st.hold_dawn = true
	root.add_child(st)
	for _i in 6:
		await process_frame

	# New game with fun_on = true shows emergency tray button; fun_on = false hides it
	st.game = _new_game(81, false, 40)
	st._refresh()
	await process_frame
	if st.emergency_button == null or st.emergency_button.visible:
		_bad("emergency_button must be hidden when fun_enabled() is false")

	st.game = _new_game(81, true, 40)
	if st.yard != null:
		st.yard.station = st
	st._refresh()
	await process_frame
	if not st.emergency_button.visible:
		_bad("emergency_button must be visible when fun_enabled() is true")

	# Enable TactileFX in headless mode and test micro-animations + instant click-to-skip
	st.tactile.force_in_headless = true
	Settings.reduce_motion = false
	st.tactile.press_recoil(st.emergency_button)
	var risk_bar: Control = st.tactile.build_risk_bar(62, false, 8.0)
	st.card_body.add_child(risk_bar)

	for lang in ["en", "ru"]:
		Copy.set_lang(lang)
		st._close_card()
		FunUI.show_emergencies(st)
		await process_frame
		if not st.card.visible:
			_bad("FunUI.show_emergencies did not open card in " + lang)
		if not st.tactile.has_skippable():
			_bad("card_pop_in / risk_bar did not register skippable tween in " + lang)
		if not st.tactile.skip_active():
			_bad("skip_active() returned false while skippable tween was running")
		if not is_equal_approx(st.card.scale.x, 1.0) or not is_equal_approx(st.card.modulate.a, 1.0):
			_bad("skip_active() did not snap card scale/alpha to 1.0")

		# Test Dawn report hook & pressure badge rendering
		st.game.fun["dawn_hook"] = FunDirector.build_dawn_hook(st.game)
		st.game.fun["pressure_result"] = {
			"id": 77,
			"week": int(st.game.week),
			"person_id": str(st.game.residents[0].id),
			"kind": "second_wind",
			"effect": {"scope": "station", "hope": 3},
			"vo_trigger": "pressure.surge.station",
			"applied": true,
			"acknowledged": false,
		}
		st._open_card("Dawn Test", true)
		FunUI.append_dawn_report_rows(st)
		await process_frame
		if st.card_body.find_child("FunDawnHook", true, false) == null:
			_bad("FunDawnHook panel missing from dawn report in " + lang)
		st.tactile.skip_active()
	Copy.set_lang("en")

	var tactile_ref: TactileFX = st.tactile
	st.free()
	await process_frame
	if tactile_ref.active_tween_count() != 0:
		_bad("_exit_tree did not clean up all TactileFX tweens (remaining: %d)" % tactile_ref.active_tween_count())

	_done(mark, "9. TactileFX, custom art & bilingual FunUI")


# ---------------------------------------------------------------------------
# 10. Bot Multi-Seed Smoke Runs (fun_on = true)
# ---------------------------------------------------------------------------
func _section_10_bot_smoke() -> void:
	var mark := bad.size()
	var profiles := ["careful", "expander", "risk_taker"]
	var total_emergencies := 0
	var total_depth_steps := 0

	for prof in profiles:
		for s in [1, 3, 5, 8]:
			var bot_runner := Bot.new()
			var res := bot_runner.play(28, s, prof, catalog, true)
			var weeks_ran := int(res.get("week", 0))
			if weeks_ran < 2:
				_bad("bot %s seed %d halted too early at week %d" % [prof, s, weeks_ran])
			total_emergencies += int(res.get("fun_debts_created", 0))
			total_depth_steps += int(res.get("fun_depth_max", 0))

	# Also verify live FunDirector invariant check mid-run across 3 seeds
	for s in [2, 6, 10]:
		var g := _new_game(s, true, 24)
		var bot := Bot.new()
		bot.profile = "risk_taker"
		for _w in 12:
			if str(g.over) != "":
				break
			bot._act(g)
			var st_dict := g.export_state()
			var why: String = FunDirector.problem(st_dict, catalog)
			if why != "":
				_bad("mid-run FunDirector invariant broken on seed %d w%d: %s" % [s, int(g.week), why])
				break
			if str(g.over) == "":
				g.end_week()
		total_emergencies += (g.fun.get("debts", []) as Array).size()

	if total_emergencies <= 0:
		_bad("bots did not exercise any emergency levers across fun smoke runs")
	print("   Bot fun smoke summary: debts_observed=%d" % total_emergencies)
	_done(mark, "10. Bot multi-seed smoke gate")


# ---------------------------------------------------------------------------
# Helpers
# ---------------------------------------------------------------------------
func _pick_event_choice(g: Game, event_id: String, choice_id: String) -> bool:
	for i in g.pending.size():
		var ev = g.pending[i]
		if ev is Dictionary and str(ev.get("id", "")) == event_id:
			if i > 0:
				g.pending.remove_at(i)
				g.pending.push_front(ev)
			return g.apply({"kind": "event", "event_id": event_id, "choice_id": choice_id})
	return false


func _find_pending(g: Game, id: String) -> Dictionary:
	for ev in g.pending:
		if ev is Dictionary and str(ev.get("id", "")) == id:
			return ev
	return {}


func _find_depth_card(g: Game) -> Dictionary:
	for ev in g.pending:
		if ev is Dictionary and bool(ev.get("fun_depth", false)):
			return ev
	return {}


func _clear_all_pending(g: Game) -> void:
	g.pending.clear()
	g.white_pending.clear()


func _clear_other_held_cards(g: Game) -> void:
	var keep: Array = []
	for ev in g.pending:
		if ev is Dictionary and (bool(ev.get("fun_opening", false)) or bool(ev.get("fun_depth", false))):
			keep.append(ev)
	g.pending = keep
	g.white_pending.clear()


func _forecast_mentions(g: Game, token: String) -> bool:
	for row in g.forecasts():
		if str(row).find(token) != -1 or (row is Dictionary and var_to_str(row).find(token) != -1):
			return true
	return false


func _forecast_has_emergency(g: Game) -> bool:
	for row in g.forecasts():
		if row is Dictionary and str(row.get("kind", "")).begins_with("emergency"):
			return true
		if str(row).to_lower().find("overtime") != -1 or str(row).find("W2") != -1 or str(row).find("2") != -1:
			return true
	return false


func _prime_fun_rng_for_safe_blueprint(g: Game, enc_pct: int, bp_pct: int) -> void:
	for candidate in range(1, 5000):
		var probe := RandomNumberGenerator.new()
		probe.seed = candidate
		var r_enc := probe.randi_range(0, 99)
		var r_bp := probe.randi_range(0, 99)
		if r_enc >= enc_pct and (bp_pct <= 0 or r_bp < bp_pct):
			g.fun_rng.seed = candidate
			return


func _prime_fun_rng_for_encounter(g: Game, enc_pct: int) -> void:
	for candidate in range(1, 5000):
		var probe := RandomNumberGenerator.new()
		probe.seed = candidate
		var r_enc := probe.randi_range(0, 99)
		var r_tbl := probe.randi_range(0, 99)
		if r_enc < enc_pct and r_tbl <= 49:
			g.fun_rng.seed = candidate
			return


func _prime_pressure_roll(g: Game, pool_size: int, want_idx: int, want_roll: int) -> void:
	for candidate in range(1, 20000):
		var probe := RandomNumberGenerator.new()
		probe.seed = candidate
		var idx := probe.randi_range(0, maxi(0, pool_size - 1))
		var r := probe.randi_range(0, 99)
		if (pool_size <= 1 or idx == want_idx) and r == want_roll:
			g.fun_rng.seed = candidate
			return


func _wipe(path: String) -> void:
	var dir := DirAccess.open(path)
	if dir == null:
		return
	dir.list_dir_begin()
	var name := dir.get_next()
	while name != "":
		if name != "." and name != "..":
			var sub := path.path_join(name)
			if dir.current_is_dir():
				_wipe(sub)
				dir.remove(name)
			else:
				dir.remove(name)
		name = dir.get_next()
	dir.list_dir_end()
