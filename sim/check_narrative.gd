extends SceneTree

var bad: PackedStringArray = []


func _initialize() -> void:
	_run.call_deferred()


func want(ok: bool, message: String) -> void:
	if not ok:
		bad.append(message)
		print("FAIL " + message)


func pick(game, choice_id := "") -> void:
	var ev: Dictionary = game.pending[0]
	var id := choice_id if choice_id != "" else str(ev.choices[0].id)
	want(game._apply_event({"event_id": ev.id, "choice_id": id}), "choice " + str(ev.id))


func _run() -> void:
	var cat := Catalog.new()
	want(cat.load_all(), "catalog " + cat.error)
	if cat.error != "":
		quit(1)
		return
	for ev in cat.narrative.events:
		# _event_pool draws for major rows before its eligibility filter.
		want(bool(ev.get("chain_only", false)) and not bool(ev.get("major", false)), "classic RNG isolation " + str(ev.id))
	var game := Game.new()
	game.setup(cat, 7, 40, true)
	want(not NarrativeDirector.enabled(game), "classic remains default simulation contract")
	var stock: Dictionary = game.stock.duplicate(true)
	var preview := game.choice_effects({"artifacts": {"papers": 1, "iron": 2}, "proof": 1, "ending": "open_door"})
	want(preview.papers == 1 and preview.artifacts.iron == 2 and preview.proof == 1 and preview.ending == "open_door", "story rewards and finality have separate receipts")
	want(game.stock == stock, "preview does not apply effects")
	var rng_state: int = game.rng.state
	NarrativeDirector.start(game)
	want(game.pending[0].id == "narrative_silence", "premise before relay")
	want(game.event_is_big(game.pending[0]), "opening is an immediate dawn card")
	want(game.stock == stock and game.rng.state == rng_state, "intro spends no resources or random draws")
	var saved := game.export_state()
	saved.schema = Game.SAVE_SCHEMA
	var loaded := Game.new()
	loaded.setup(cat, 19, 40)
	want(loaded.import_state(saved), "pending intro loads " + loaded.load_error)
	want(loaded.pending[0].id == "narrative_silence", "resume keeps opening order")
	pick(game)
	pick(loaded)
	want(game.pending[0].id == "narrative_neighbors", "neighbors before business")
	pick(game)
	pick(loaded)
	want(JSON.stringify(game.export_state()) == JSON.stringify(loaded.export_state()), "intro resume is deterministic")
	want(game.flags.has("narrative_factions"), "faction orientation completed")
	want(not NarrativeDirector.allowed(game, game._event_by_id("birth")), "naming waits for a real birth")
	want(not NarrativeDirector.allowed(game, game._event_by_id("graves")), "burial debate waits for actual loss")
	game.audience_due = {"depot": 3}
	game.week = 3
	want(not game.audience_eligible("depot"), "Bernie cannot demand an unknown paper")
	game.pending.clear()
	NarrativeDirector.on_dawn(game)
	want(game.pending[0].id == "st1_first_paper", "first paper is guaranteed in week 3")
	want(not game.audience_eligible("depot"), "presenting a card is not resolving it")
	pick(game, "burn")
	want(game.audience_eligible("depot"), "burning first paper still establishes context")
	var child := game._event_by_id("lamps_next")
	want(not game._present_event(child), "injected follow blocked before parent choice")
	game.flags["narrative_done_lamps"] = true
	want(NarrativeDirector.allowed(game, child), "follow opens after completed parent")
	game.week = 7
	NarrativeDirector.on_dawn(game)
	want(game.pending[0].id == "narrative_gate_call", "Act I climax is guaranteed")
	pick(game)
	want(game.flags.has("narrative_done_narrative_gate_call"), "climax resolves once")
	game.obs = MarksKit.empty()
	game.obs.ink_queue = ["open_door"]
	game.obs.offered = ["open_door"]
	game.week = 1
	MarksKit.prepare_dawn(game)
	want(not MarksKit.has_card(game), "tattoos wait through initial onboarding")
	game.week = 4
	MarksKit.prepare_dawn(game)
	want(MarksKit.has_card(game), "earned tattoos remain available later")
	want(ArtPack.resolve_event_banner({"id": "fun_open_w1_relay"}) == "tools", "relay never receives soup art")
	want(Voice.play({"recording_stale": true, "audio_en": "res://audio/vo/en/fun_dawn_relay.ogg"}, "") == 0.0, "stale recordings cannot speak")
	ArtPack.release_runtime_caches()
	for frame in 10:
		await process_frame
	await create_timer(0.12, true, false, true).timeout
	print("NARRATIVE CHECK OK" if bad.is_empty() else "NARRATIVE CHECK FAILED")
	quit(0 if bad.is_empty() else 1)
