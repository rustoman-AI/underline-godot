extends SceneTree


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	Settings.path = "user://narrative_preview/settings.cfg"
	Settings.loaded = false
	Settings.load_file()
	Settings.log_consent = "no"
	Settings.intro_seen = true
	Settings.howto_hidden = true
	Settings.reduce_motion = true
	SaveGame.root = "user://narrative_preview/saves/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SaveGame.root))
	var st = load("res://ui/station.tscn").instantiate()
	st.shot_mode = true
	root.add_child(st)
	await process_frame
	st._close_card()
	st.at_menu = false
	if st.menu_layer != null:
		st.menu_layer.visible = false
	# Exercise the real new-player entry path, including its first autosave.
	st.shot_mode = false
	st._begin_new_game(false)
	for lang in ["en", "ru"]:
		Copy.set_lang(lang)
		st._refresh()
		st._show_dawn()
		for frame in 12:
			await process_frame
		if st.game.front_event().id != "narrative_silence" or st.network_button.visible or not st.narrative_goal.visible:
			print("FAIL narrative UI ordering or progressive reveal")
			st.free()
			quit(1)
			return
		var path := "user://narrative_preview/opening_%s.png" % lang
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://narrative_preview"))
		root.get_texture().get_image().save_png(path)
		print("PREVIEW " + ProjectSettings.globalize_path(path))
	st._close_card()
	st._begin_new_game(false, false)
	if not st.network_button.visible or NarrativeDirector.enabled(st.game):
		print("FAIL classic UI did not restore after narrative run")
		st.free()
		quit(1)
		return
	st.free()
	for frame in 10:
		await process_frame
	await create_timer(0.12, true, false, true).timeout
	print("NARRATIVE PREVIEW OK")
	quit(0)
