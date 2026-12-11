extends SceneTree

## Automated verification for "From One Room" campaign progression, 4-scene fullscreen
## PrologueCinematic, End-Turn hover bounds, story causality, bespoke event banners,
## 1-major-modal-per-Dawn cap, collapsible ledger strips, and zero empty modals.

var bad: PackedStringArray = []


func _initialize() -> void:
	_run.call_deferred()


func want(ok: bool, message: String) -> void:
	if not ok:
		bad.append(message)
		print("FAIL " + message)


func _pick_front(game: Game, preferred_choice := "") -> void:
	if game.pending.is_empty():
		return
	var ev: Dictionary = game.pending[0]
	var cid := preferred_choice
	if cid == "":
		for ch in ev.get("choices", []):
			var test_id := str(ch.get("id", ""))
			if game.choice_offered(ch) and not game.choice_locked(ch):
				cid = test_id
				break
		if cid == "" and not ev.get("choices", []).is_empty():
			cid = str(ev.choices[0].id)
	want(game.apply({"kind": "event", "event_id": str(ev.id), "choice_id": cid}), "resolve " + str(ev.id) + ":" + cid)


func _drain_pending(game: Game) -> void:
	var guard := 0
	while not game.pending.is_empty() and guard < 24:
		guard += 1
		var front_id := str(game.pending[0].get("id", ""))
		if front_id == "fun_open_w1_relay":
			_pick_front(game, "repair")
		elif front_id == "st1_first_paper":
			_pick_front(game, "keep")
		else:
			_pick_front(game)


func _assign_best_free(game: Game, room_type: String, count: int) -> int:
	var target_uid := ""
	var defin: Dictionary = game.catalog.rooms.get(room_type, {})
	var skill := str(defin.get("skill", "labor"))
	for room in game.rooms:
		if str(room.type) == room_type:
			target_uid = str(room.uid)
			break
	if target_uid == "":
		return 0
	var cands: Array = []
	for p in game.residents:
		if str(p.get("room", "")) == "" and game.can_work(p):
			cands.append(p)
	cands.sort_custom(func(a, b): return int(a.skills.get(skill, 0)) > int(b.skills.get(skill, 0)))
	var assigned := 0
	for p in cands:
		if assigned >= count:
			break
		if game.apply({"kind": "assign", "person": str(p.id), "room": target_uid}):
			assigned += 1
	return assigned


func _assert_save_roundtrip(cat: Catalog, game: Game, label: String) -> void:
	var saved := game.export_state()
	saved["schema"] = Game.SAVE_SCHEMA
	var clone := Game.new()
	clone.setup(cat, 99, 40)
	want(clone.import_state(saved), "save roundtrip import " + label + " (" + clone.load_error + ")")
	want(OriginCampaign.is_from_one(clone), "save roundtrip keeps from_one " + label)
	want(OriginCampaign.phase(clone) == OriginCampaign.phase(game), "save roundtrip keeps phase " + label)
	want(JSON.stringify(clone.export_state()) == JSON.stringify(game.export_state()), "save roundtrip exact state " + label)


func _test_origin_progression_seed(cat: Catalog, run_seed: int) -> void:
	var g := Game.new()
	g.setup(cat, run_seed, 40, true, "from_one")
	want(g.errors.is_empty(), "seed %d setup errors: %s" % [run_seed, ", ".join(g.errors)])
	want(OriginCampaign.is_from_one(g) and OriginCampaign.phase(g) == 1, "seed %d starts in Phase 1" % run_seed)
	want(g.residents.size() == 10 and g.people.size() == 10, "seed %d starts with 10 named survivors" % run_seed)
	want(g.rooms.size() == 1 and str(g.rooms[0].type) == "generator", "seed %d starts with 1 lit generator room" % run_seed)
	want(int(g.rooms[0].level) == 1 and int(g.rooms[0].cell) == 2, "seed %d generator at L1 C2" % run_seed)
	want(g.soldier_count() == 0, "seed %d no starting guard mustered" % run_seed)
	want(g.real_housing() == 0 and g.housing() == 10, "seed %d temporary floor bunks cover 10" % run_seed)
	want(g.storage_cap("food") == 24 and g.storage_cap("air") == 18 and g.storage_cap("materials") == 40, "seed %d temporary crate caps" % run_seed)
	want(int(g.stock.food) == 18 and int(g.stock.air) == 12 and int(g.stock.materials) == 24, "seed %d starting stock targets" % run_seed)

	var src := WeekForecast.capacity_sources(g)
	want(int(src.get("temp_beds", 0)) == 10 and int(src.get("stores", {}).get("materials", {}).get("temp_bonus", 0)) == 36, "seed %d forecast capacity sources" % run_seed)

	# Opening sequence: narrative_silence -> narrative_neighbors -> origin_p1_air
	want(str(g.pending[0].id) == "narrative_silence", "seed %d premise card first" % run_seed)
	_pick_front(g)
	want(str(g.pending[0].id) == "narrative_neighbors", "seed %d neighbors card second" % run_seed)
	_pick_front(g)
	want(str(g.pending[0].id) == "origin_p1_air", "seed %d Phase 1 briefing third" % run_seed)
	_pick_front(g)
	want(OriginCampaign.phase(g) == 1, "seed %d card acknowledgment alone does not finish Phase 1" % run_seed)
	_assert_save_roundtrip(cat, g, "seed_%d_p1" % run_seed)

	# Slow-player causality check: even if a week passes without building Air Filter, Phase stays 1 and Workshop/Paper never fire
	if run_seed == 1:
		var slow := Game.new()
		slow.setup(cat, 1, 40, true)
		want(slow.import_state(cp_state(g)), "slow clone import")
		_drain_pending(slow)
		slow.end_week()
		_drain_pending(slow)
		slow.end_week()
		want(OriginCampaign.phase(slow) == 1, "slow player stays in Phase 1 until Air Filter built")
		for pev in slow.pending:
			want(str(pev.get("id", "")) != "st1_first_paper", "slow player never gets st1_first_paper before Workshop")

	# Phase 1: build Air Filter at (1, 3) and staff it
	_drain_pending(g)
	want(g.apply({"kind": "build", "type": "air_filter", "level": 1, "cell": 3}), "seed %d build air_filter" % run_seed)
	g.end_week()
	want(g.room_count("air_filter") == 1, "seed %d air_filter completed" % run_seed)
	want(OriginCampaign.phase(g) == 1, "seed %d unstaffed air_filter still waits for worker" % run_seed)
	want(_assign_best_free(g, "air_filter", 1) == 1, "seed %d staff air_filter" % run_seed)
	want(OriginCampaign.phase(g) == 2, "seed %d staffed air_filter advances to Phase 2" % run_seed)
	want(bool(g.flags.get("origin_cart_mat", false)), "seed %d Phase 2 maintenance cart +12m granted" % run_seed)

	# Phase 2: test paired restoration preview, escrow, cancellation refund, and completion
	_drain_pending(g)
	var bprev := g.build_preview("hydroponics", 1, 1)
	want(bprev.has("paired") and str(bprev.paired.get("companion", "")) == "quarters" and int(bprev.paired.get("total_materials", 0)) == 18, "seed %d paired preview 18m" % run_seed)
	var mats_before := int(g.stock.materials)
	want(g.apply({"kind": "build", "type": "hydroponics", "level": 1, "cell": 1}), "seed %d start paired hydroponics+quarters" % run_seed)
	want(g.flags.has("origin_project") and int(g.stock.materials) == mats_before - 18, "seed %d paired escrow deducted" % run_seed)
	_assert_save_roundtrip(cat, g, "seed_%d_p2_escrow" % run_seed)
	want(g.apply({"kind": "cancel_build"}), "seed %d cancel paired build" % run_seed)
	want(not g.flags.has("origin_project") and int(g.stock.materials) == mats_before, "seed %d cancel refunds room + escrow" % run_seed)
	want(g.apply({"kind": "build", "type": "hydroponics", "level": 1, "cell": 1}), "seed %d restart paired hydroponics+quarters" % run_seed)
	g.end_week()
	want(g.room_count("hydroponics") == 1 and g.room_count("quarters") == 1, "seed %d paired rooms both finished" % run_seed)
	want(_assign_best_free(g, "hydroponics", 2) >= 1, "seed %d staff hydroponics" % run_seed)
	want(OriginCampaign.phase(g) == 3, "seed %d staffed hydroponics + quarters advances to Phase 3" % run_seed)
	want(bool(g.flags.get("origin_locker_mat", false)), "seed %d Phase 3 traction locker +12m granted" % run_seed)
	_assert_save_roundtrip(cat, g, "seed_%d_p3" % run_seed)

	# Phase 3: build Workshop, then resolve st1_first_paper
	_drain_pending(g)
	want(g.apply({"kind": "build", "type": "workshop", "level": 0, "cell": 1}), "seed %d build workshop" % run_seed)
	g.end_week()
	want(g.room_count("workshop") == 1, "seed %d workshop completed" % run_seed)
	_assign_best_free(g, "workshop", 2)
	want(OriginCampaign.phase(g) == 3, "seed %d Phase 3 waits for st1_first_paper decision" % run_seed)
	_drain_pending(g)
	want(g.flags.has("narrative_done_st1_first_paper"), "seed %d st1_first_paper resolved" % run_seed)
	want(OriginCampaign.phase(g) == 4, "seed %d advances to Phase 4" % run_seed)
	want(g.room_count("platform") == 1 and bool(g.flags.get("origin_gate_mat", false)), "seed %d platform restored and gate +6m granted" % run_seed)
	_assert_save_roundtrip(cat, g, "seed_%d_p4" % run_seed)

	# Phase 4: build Radio Room and staff operator -> Phase 5 full station unlock
	_drain_pending(g)
	want(g.apply({"kind": "build", "type": "radio"}), "seed %d build radio" % run_seed)
	g.end_week()
	want(g.room_count("radio") == 1, "seed %d radio completed" % run_seed)
	want(_assign_best_free(g, "radio", 1) == 1, "seed %d staff radio operator" % run_seed)
	want(OriginCampaign.phase(g) == 5, "seed %d Phase 5 reconstruction complete" % run_seed)
	want(not OriginCampaign.temp_housing_active(g) and not OriginCampaign.temp_storage_active(g), "seed %d temporary supplements retired" % run_seed)
	want(g.real_housing() >= 20 and g.housing() == g.real_housing(), "seed %d permanent bunks cover survivors without supplement" % run_seed)
	want(g.over == "", "seed %d shelter healthy after prologue" % run_seed)


func cp_state(g: Game) -> Dictionary:
	var s := g.export_state()
	s["schema"] = Game.SAVE_SCHEMA
	return s


func _test_causality_and_banners(cat: Catalog) -> void:
	want(ArtPack.resolve_event_banner({"id": "fun_open_w1_relay"}) == "tools", "bare fun_open_w1_relay keeps tools fallback")
	var live_relay: Dictionary = cat.fun_opening.get("events", [])[0]
	want(ArtPack.resolve_event_banner(live_relay) == "fun_relay_fault", "live fun_open_w1_relay resolves bespoke fun_relay_fault.webp")
	var silence_ev := Game.new()
	silence_ev.setup(cat, 3, 40, true, "from_one")
	want(ArtPack.resolve_event_banner(silence_ev._event_by_id("narrative_silence")) == "origin_intro_silence", "narrative_silence resolves origin_intro_silence.webp")
	want(ArtPack.resolve_event_banner(silence_ev._event_by_id("st1_first_paper")) == "first_paper", "st1_first_paper resolves first_paper.webp")
	want(ArtPack.resolve_event_banner(silence_ev._event_by_id("st2_scrap_iron")) == "peddler_sled", "st2_scrap_iron resolves peddler_sled.webp")
	for sc_path in [
		"res://assets/prologue/prologue_s1_surface.webp",
		"res://assets/prologue/prologue_s2_stillwell.webp",
		"res://assets/prologue/prologue_s3_survivors.webp",
		"res://assets/prologue/prologue_s4_generator.webp",
	]:
		want(ArtPack.load_texture(sc_path) != null, "prologue widescreen plate registered: " + sc_path)

	# Verify all 3 Scene 3 prologue rescue choices apply deterministically and validate on reload
	for choice_id in OriginCampaign.PROLOGUE_CHOICES:
		var cg := Game.new()
		cg.setup(cat, 11, 40, true, "from_one")
		OriginCampaign.complete_prologue(cg, choice_id)
		want(cg.pending.is_empty(), "complete_prologue clears duplicate intro popups for " + choice_id)
		want(str(cg.flags.get("prologue_choice", "")) == choice_id, "prologue_choice stored for " + choice_id)
		_assert_save_roundtrip(cat, cg, "prologue_" + choice_id)

	silence_ev.audience_due = {"depot": 1, "synod": 1}
	want(not silence_ev.audience_eligible("depot") and not silence_ev.audience_eligible("synod"), "closed gate blocks envoys in Phase 1")
	for blocked_id in ["desertion", "toll", "loan", "refugees", "smuggler"]:
		var bev := silence_ev._event_by_id(blocked_id)
		if not bev.is_empty():
			want(not NarrativeDirector.allowed(silence_ev, bev), "closed gate blocks premature external event " + blocked_id)

	var bad_state := cp_state(silence_ev)
	bad_state["flags"]["origin_phase"] = 99
	var probe := Game.new()
	probe.setup(cat, 5, 40)
	want(not probe.import_state(bad_state), "atomic save validator rejects out-of-range origin_phase")


func _test_ui_modals_and_pacing() -> void:
	Settings.path = "user://story_flow_check/settings.cfg"
	Settings.loaded = false
	Settings.load_file()
	Settings.log_consent = "no"
	Settings.intro_seen = true
	Settings.howto_hidden = true
	Settings.reduce_motion = true
	Settings.skip_prologue = false
	SaveGame.root = "user://story_flow_check/saves/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SaveGame.root))

	var st = load("res://ui/station.tscn").instantiate()
	st.shot_mode = true
	root.add_child(st)
	await process_frame
	st._close_card()
	st.at_menu = false
	if st.menu_layer != null:
		st.menu_layer.visible = false

	# A1. Real New Game (intro == true) launches fullscreen 4-Scene PrologueCinematic BEFORE station modals
	st.shot_mode = false
	st._begin_new_game(true, true)
	await process_frame
	var cine = st.get_node_or_null("PrologueCinematic")
	want(cine != null and cine is PrologueCinematic, "New Game (intro=true) launches fullscreen PrologueCinematic")
	want(not st.dim.visible, "No background station modal open behind PrologueCinematic")
	if cine != null:
		for lang in ["en", "ru"]:
			Copy.set_lang(lang)
			for s_idx in 4:
				cine.render_scene_for_test(s_idx)
				await process_frame
				want(cine._title_lbl.text != "" and cine._body_lbl.text != "", "Prologue scene %d (%s) populated" % [s_idx + 1, lang])
				if s_idx == 2:
					want(cine._action_box.get_child(0).get_child_count() == 3, "Scene 3 (%s) renders 3 interactive choice cards" % lang)
		Copy.set_lang("en")
		var mats_pre := int(st.game.stock.materials)
		cine._chosen_haul = "haul_tools"
		cine._finish_prologue(false)
		await process_frame
		await process_frame
		want(st.get_node_or_null("PrologueCinematic") == null, "PrologueCinematic frees cleanly on finish")
		want(int(st.game.stock.materials) == mats_pre + 4, "Scene 3 haul_tools bonus applied on finish")
		want(st.game.pending.is_empty() and not st.dim.visible, "Station opens directly with zero duplicate Dawn popups after prologue")

	# A2. Verify End-Turn hover (ahead panel) never overflows onto End Turn or off bottom of screen
	st._show_ahead(true)
	await process_frame
	want(st.ahead != null and st.ahead.visible, "End-Turn hover panel opens when pending is empty")
	want(st.ahead.mouse_filter == Control.MOUSE_FILTER_IGNORE, "End-Turn hover panel never steals mouse focus")
	want(st.ahead.offset_bottom <= st.size.y - st.chrome_bottom, "End-Turn hover panel stays above bottom chrome")
	want(st.ahead.get_rect().end.y <= st.end_button.get_rect().position.y + 1.0, "End-Turn hover panel never covers End Turn button")
	st._show_ahead(false)

	# A3. Direct non-intro entry (intro == false) keeps 3-card chain for narrative_preview compatibility
	st._begin_new_game(false, true)
	await process_frame
	want(OriginCampaign.is_from_one(st.game), "UI New Game defaults to From One Room")
	want(st.game.rooms.size() == 1, "UI From One Room starts with 1 lit room")
	want(not st.network_button.visible and not st.night_button.visible, "Network and Night Runs hidden in Phase 1")
	want(not st.pump_button.visible and not st.burn_button.visible and not st.observer_button.visible, "Advanced tray tools hidden in Phase 1")
	want(st.people_button.visible and st.power_button.visible, "Core People and Power tools visible in Phase 1")
	want(st.narrative_goal != null and st.narrative_goal.visible and st.narrative_goal.text.find("1") >= 0, "HUD objective + Step 1 task visible")

	want(st.dim.visible and st.card_body.get_child_count() > 0, "Intro card 1 visible and non-empty")
	st._pick_event("narrative_silence", "take_shift")
	want(st.dim.visible and str(st.game.front_event().get("id", "")) == "narrative_neighbors", "Intro card 2 follows seamlessly")
	st._pick_event("narrative_neighbors", "read_terms")
	want(st.dim.visible and str(st.game.front_event().get("id", "")) == "origin_p1_air", "Phase 1 briefing follows seamlessly")
	st._pick_event("origin_p1_air", "open_locker")
	want(not st.dim.visible, "Station yard opens cleanly after Phase 1 briefing")

	# B. Test 1-Major-Modal-Per-Dawn cap + Collapsible Ledger Strip on Week 2
	st.game.week = 2
	st.game.choice_results = [{"week": 1, "title": "Relay", "label": "Repair", "changes": {"materials": -4, "hope": 1}}]
	var ev_a: Dictionary = st.game._event_by_id("origin_p2_food_bunks").duplicate(true)
	var ev_b: Dictionary = st.game._event_by_id("origin_p3_workshop").duplicate(true)
	st.game.pending = [ev_a, ev_b]
	st.event_mode = "dawn"
	st._show_dawn()
	await process_frame
	want(st.dim.visible and st.card_body.get_child_count() > 0, "First major Dawn card opens")
	var found_ledger := false
	for child in st.card_body.get_children():
		if child.has_meta("decision_ledger_strip"):
			found_ledger = true
	want(found_ledger, "Previous-week Decision results rendered in collapsible ledger strip")
	st._pick_event("origin_p2_food_bunks", "plan_bays")
	await process_frame
	want(not st.dim.visible, "Second Dawn card deferred to Pending tray instead of back-to-back modal spam")
	want(st.game.pending.size() == 1 and st.pending_button.visible, "Deferred Dawn card accessible via Pending tray button")

	# C. Test Week 6/7 Empty Brown Modal regression (Observer + Network + Narrative card close)
	st.game.flags["origin_phase"] = 5
	st._sync_narrative_tools()
	want(st.network_button.visible and st.observer_button.visible, "Phase 5 unlocks Network and Observer buttons")
	st._show_observer()
	await process_frame
	st._open_card("People at the gate", true, "Event")
	st.deck.push(2, "dawn")
	st._toggle_network()
	await process_frame
	st._close_card()
	await process_frame
	var empty_modal: bool = st.dim.visible and st.card_body.get_child_count() == 0
	want(not empty_modal and not st.dim.visible, "Closing narrative card over Network with Observer never leaves an empty brown modal")

	# D. Test Skip Prologue toggle starts Classic 6-room station
	Settings.skip_prologue = true
	st._begin_new_game(false, true)
	await process_frame
	want(not OriginCampaign.is_from_one(st.game) and NarrativeDirector.enabled(st.game), "Skip Prologue starts classic narrative station")
	want(st.game.rooms.size() == 6 and st.game.residents.size() == 25, "Skip Prologue gives 6 classic rooms and 25 residents")
	Settings.skip_prologue = false
	Settings.save()

	st._close_card()
	st.free()
	ArtPack.release_runtime_caches()
	for frame in 10:
		await process_frame


func _run() -> void:
	var cat := Catalog.new()
	want(cat.load_all(), "catalog " + cat.error)
	if cat.error != "":
		await Sound.drain()
		quit(1)
		return
	for run_seed in [1, 7, 19]:
		_test_origin_progression_seed(cat, run_seed)
	_test_causality_and_banners(cat)
	await _test_ui_modals_and_pacing()
	ArtPack.release_runtime_caches()
	for frame in 10:
		await process_frame
	await create_timer(0.12, true, false, true).timeout
	print("STORY FLOW CHECK OK" if bad.is_empty() else "STORY FLOW CHECK FAILED")
	await Sound.drain()
	quit(0 if bad.is_empty() else 1)
