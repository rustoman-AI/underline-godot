extends SceneTree

## Renders all 4 fullscreen PrologueCinematic scenes in EN and RU plus the live 1-room station
## with End-Turn hover (ahead panel) active so every visual screen can be inspected directly.


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	DisplayServer.window_set_size(Vector2i(1440, 810))
	root.content_scale_size = Vector2i(1440, 810)
	Settings.path = "user://prologue_preview/settings.cfg"
	Settings.loaded = false
	Settings.load_file()
	Settings.log_consent = "no"
	Settings.intro_seen = true
	Settings.howto_hidden = true
	Settings.reduce_motion = false
	Settings.skip_prologue = false
	SaveGame.root = "user://prologue_preview/saves/"
	var out_dir := "user://prologue_preview"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SaveGame.root))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))

	var st = load("res://ui/station.tscn").instantiate()
	st.shot_mode = true
	root.add_child(st)
	for f in 4:
		await process_frame
	st._close_card()
	st.at_menu = false
	if st.menu_layer != null:
		st.menu_layer.visible = false
	st.shot_mode = false
	st._begin_new_game(true, true)
	for f in 6:
		await process_frame

	var cine = st.get_node_or_null("PrologueCinematic")
	if cine == null:
		print("FAIL PrologueCinematic did not launch")
		st.free()
		quit(1)
		return

	for lang in ["ru", "en"]:
		Copy.set_lang(lang)
		for idx in 4:
			cine.render_scene_for_test(idx)
			for f in 8:
				await process_frame
			var p := "%s/prologue_s%d_%s.png" % [out_dir, idx + 1, lang]
			root.get_texture().get_image().save_png(p)
			print("SHOT " + ProjectSettings.globalize_path(p))

	Copy.set_lang("ru")
	cine._chosen_haul = "haul_meds"
	cine._finish_prologue(true)
	for f in 8:
		await process_frame
	st._refresh()
	st._show_ahead(true)
	for f in 8:
		await process_frame
	var ahead_shot := "%s/station_phase1_ahead_ru.png" % out_dir
	root.get_texture().get_image().save_png(ahead_shot)
	print("SHOT " + ProjectSettings.globalize_path(ahead_shot))

	st._show_ahead(false)
	Copy.set_lang("en")
	st.free()
	ArtPack.release_runtime_caches()
	for f in 10:
		await process_frame
	await create_timer(0.12, true, false, true).timeout
	print("PROLOGUE PREVIEW OK")
	quit(0)
