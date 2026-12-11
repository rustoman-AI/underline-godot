extends SceneTree

## Exercise failed writes through the actual UI without touching player saves.
var failed := false


func _initialize() -> void:
	_run.call_deferred()


func _expect(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	failed = failed or not ok


func _run() -> void:
	var scratch := "res://build/check_save_ui_%d" % OS.get_process_id()
	DirAccess.make_dir_recursive_absolute(scratch)
	Settings.path = scratch.path_join("settings.cfg")
	Settings.loaded = false
	Settings.load_file()
	Settings.intro_seen = true
	Settings.log_consent = "no"
	Settings.howto_hidden = true
	Settings.hints_on = false
	SaveGame.root = scratch
	Copy.set_lang("en")
	var st = load("res://ui/station.tscn").instantiate()
	st.shot_mode = true
	root.add_child(st)
	await process_frame
	st._close_card()
	st.at_menu = false
	st.shot_mode = false
	var before := var_to_bytes(st.game.export_state())
	var language := Settings.language
	Settings.resume = false
	Settings.reopen = ""
	# A directory at the temporary file path reliably denies the write.
	var blocked := SaveGame.auto_path() + ".tmp"
	DirAccess.make_dir_recursive_absolute(blocked)
	st._pick_lang("ru")
	_expect(Copy.lang == "en" and Settings.language == language, "failed language switch keeps language")
	_expect(not Settings.resume and Settings.reopen == "", "failed language switch does not request reload")
	_expect(var_to_bytes(st.game.export_state()) == before, "failed language switch preserves run")
	_expect(st.toast_label != null and st.toast_label.visible and st.toast_label.text.contains("Could not save"), "save error is visible")
	st._back_to_menu()
	_expect(not st.at_menu, "failed menu save keeps run open")
	DirAccess.remove_absolute(blocked)
	_expect(st._autosave(), "autosave can be retried")
	var resumed := Game.new()
	resumed.setup(st.game.catalog, 2, 40)
	_expect(SaveGame.load_latest(resumed) and var_to_bytes(resumed.export_state()) == before, "retry preserves exact state on disk")
	st._back_to_menu()
	_expect(st.at_menu, "successful menu save opens menu")
	st.at_menu = false
	st.game = Game.new()
	st.game.setup(resumed.catalog, 1, 1)
	st.game.records_path = scratch.path_join("records.cfg")
	Bot.new()._act(st.game)
	st._end_turn()
	_expect(st.game.over != "", "final turn reaches an ending")
	_expect(SaveGame.load_latest(resumed) and resumed.over == st.game.over and resumed.week == st.game.week,
		"final turn autosaves the ending before leaving the game")
	st._close_card()
	st.free()
	ArtPack.release_runtime_caches()
	for _frame in 10:
		await process_frame
	await create_timer(0.12, true, false, true).timeout
	for file in DirAccess.get_files_at(scratch):
		DirAccess.remove_absolute(scratch.path_join(file))
	DirAccess.remove_absolute(scratch)
	print("SAVE UI FAILED" if failed else "SAVE UI OK")
	await Sound.drain()
	quit(1 if failed else 0)
