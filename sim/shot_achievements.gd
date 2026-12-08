extends SceneTree

## Stills of the Achievements sheet and the unlock toast, EN and RU, on a scratch profile with a few unlocks. Not a gate.
##   godot --rendering-driver opengl3 --path . -s res://sim/shot_achievements.gd -- [--out=docs/review/achievements]

const SCRATCH := "user://shot_achievements"
const SIZE := Vector2i(1600, 900)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := "res://docs/review/achievements"
	for arg in OS.get_cmdline_user_args():
		if str(arg).begins_with("--out="):
			out = "res://" + str(arg).trim_prefix("--out=")
	var out_dir := ProjectSettings.globalize_path(out)
	DirAccess.make_dir_recursive_absolute(out_dir)
	_wipe(ProjectSettings.globalize_path(SCRATCH))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SCRATCH))
	Settings.path = SCRATCH.path_join("settings.cfg")
	Settings.loaded = false
	Settings.load_file()
	Settings.log_consent = "no"
	Settings.howto_hidden = true
	Settings.intro_seen = true
	Settings.hints_on = false
	Settings.reduce_motion = true
	Settings.skip_prologue = true
	SaveGame.root = SCRATCH + "/saves/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SaveGame.root))
	PlaytestLog.dir = SCRATCH.path_join("log")
	Achievements.path = ""
	Achievements.refresh_profile()
	for id in ["first_room", "first_outpost", "survive_flood", "first_check", "first_page", "win_winter"]:
		Achievements.unlock(id)
	for i in 17:
		Achievements.note_radio("radio_shot_%02d" % i)
	DisplayServer.window_set_size(SIZE)
	root.size = SIZE
	var st = load("res://ui/station.tscn").instantiate()
	root.add_child(st)
	for _i in 8:
		await process_frame
	var made := 0
	for lang in ["en", "ru"]:
		Copy.set_lang(lang)
		st._show_main_menu()
		await _frames(3)
		st._open_achievements()
		await _frames(6)
		if _save(out_dir.path_join("achievements_sheet_%s.png" % lang)):
			made += 1
		st._menu_back()
		await _frames(2)
		st.menu_layer.visible = false
		st.at_menu = false
		st.set_meta("ach_queue", [])
		AchievementsUI.toast(st, "survive_cough")
		await _frames(6)
		var plate: Control = st.get_node_or_null("AchievementToast")
		var crop := plate.get_global_rect().grow(16.0) if plate != null else Rect2()
		if _save(out_dir.path_join("achievement_toast_%s.png" % lang), crop):
			made += 1
		if plate != null:
			plate.visible = false
	Copy.set_lang("en")
	st.free()
	_wipe(ProjectSettings.globalize_path(SCRATCH))
	print("SHOT ACHIEVEMENTS DONE %d" % made)
	quit(0 if made == 4 else 1)


func _save(path: String, crop := Rect2()) -> bool:
	RenderingServer.force_draw()
	var img: Image = root.get_texture().get_image()
	if img == null or img.get_width() < 2:
		return false
	if crop.size.x > 2.0:
		var view: Vector2 = root.get_visible_rect().size
		var k := Vector2(img.get_width() / maxf(view.x, 1.0), img.get_height() / maxf(view.y, 1.0))
		var r := Rect2i(Vector2i((crop.position * k).floor()), Vector2i((crop.size * k).ceil())).intersection(Rect2i(Vector2i.ZERO, img.get_size()))
		img = img.get_region(r)
	var err := img.save_png(path)
	print("SHOT %s %dx%d err %s" % [path, img.get_width(), img.get_height(), err])
	return err == OK


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _wipe(path: String) -> void:
	if not DirAccess.dir_exists_absolute(path):
		return
	for f in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(f))
	for d in DirAccess.get_directories_at(path):
		_wipe(path.path_join(d))
	DirAccess.remove_absolute(path)
