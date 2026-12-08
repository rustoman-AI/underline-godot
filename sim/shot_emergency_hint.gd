extends SceneTree

## Stills of the Emergency card with its accept/decline hint line, EN and RU, one per advice state. Not a gate.
##   godot --rendering-driver opengl3 --path . -s res://sim/shot_emergency_hint.gd -- [--out=docs/review/emergency_hint]

const SCRATCH := "user://shot_emergency_hint"

var st


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := "res://docs/review/emergency_hint"
	for arg in OS.get_cmdline_user_args():
		if str(arg).begins_with("--out="):
			out = "res://" + str(arg).trim_prefix("--out=")
	var out_dir := ProjectSettings.globalize_path(out)
	DirAccess.make_dir_recursive_absolute(out_dir)
	_wipe(ProjectSettings.globalize_path(SCRATCH))
	Settings.path = SCRATCH.path_join("settings.cfg")
	Settings.loaded = false
	Settings.load_file()
	Settings.log_consent = "no"
	Settings.howto_hidden = true
	Settings.intro_seen = true
	Settings.hints_on = false
	Settings.reduce_motion = true
	Settings.skip_prologue = true
	Settings.fun_mode = true
	SaveGame.root = SCRATCH + "/saves/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SaveGame.root))
	PlaytestLog.dir = SCRATCH.path_join("log")
	DisplayServer.window_set_size(Vector2i(1600, 900))
	root.size = Vector2i(1600, 900)
	st = load("res://ui/station.tscn").instantiate()
	root.add_child(st)
	await _frames(8)
	var new_game: Button = _menu_button("New game")
	if new_game == null:
		print("SHOT EMERGENCY HINT FAILED no New game")
		quit(1)
		return
	await create_timer(0.4).timeout
	new_game.pressed.emit()
	await _frames(4)
	if st.hub_begin != null and st.hub_begin.is_visible_in_tree():
		await create_timer(0.4).timeout
		st.hub_begin.pressed.emit()
		await _frames(3)
	await _clear_cards()
	var game = st.game
	game.set_fun_enabled(true)
	var base := {"food": int(game.stock.get("food", 0)), "materials": int(game.stock.get("materials", 0)), "discontent": int(game.discontent), "hope": int(game.hope)}
	var states := [
		["none", {}],
		["hold", {"discontent": 60}],
		["ration_cut", {"food": 0, "hope": 50}],
		["forced_salvage", {"materials": 0, "food": int(game.food_need()) * 3 + 10}],
	]
	var made := 0
	for lang in ["en", "ru"]:
		Copy.set_lang(lang)
		for spec in states:
			var want: String = spec[0]
			var set: Dictionary = base.duplicate()
			set.merge(spec[1], true)
			game.stock["food"] = int(set.food)
			game.stock["materials"] = int(set.materials)
			game.discontent = int(set.discontent)
			game.hope = int(set.hope)
			var got := FunEmergencies.advice(game)
			if got != ("" if want == "none" else want):
				print("SHOT EMERGENCY HINT state %s gave advice '%s'" % [want, got])
			st._close_card()
			await _frames(2)
			st._show_emergencies()
			await _frames(4)
			RenderingServer.force_draw()
			await _frames(1)
			var crop: Rect2 = st.card.get_global_rect().grow(12.0) if st.card != null and st.card.is_visible_in_tree() else Rect2()
			if _save(out_dir.path_join("emergency_hint_%s_%s.png" % [lang, want]), crop):
				made += 1
	st._close_card()
	Copy.set_lang("en")
	st.free()
	_wipe(ProjectSettings.globalize_path(SCRATCH))
	print("SHOT EMERGENCY HINT DONE %d" % made)
	quit(0 if made == 8 else 1)


func _save(path: String, crop: Rect2) -> bool:
	var img: Image = root.get_texture().get_image()
	if img == null or img.get_width() < 2:
		print("SHOT MISS %s" % path)
		return false
	var view: Vector2 = root.get_visible_rect().size
	if crop.size.x > 2.0 and crop.size.y > 2.0:
		var sx := float(img.get_width()) / maxf(view.x, 1.0)
		var sy := float(img.get_height()) / maxf(view.y, 1.0)
		var origin := Vector2i(maxi(0, int(floor(crop.position.x * sx))), maxi(0, int(floor(crop.position.y * sy))))
		var extent := Vector2i(mini(img.get_width() - origin.x, int(ceil(crop.size.x * sx))), mini(img.get_height() - origin.y, int(ceil(crop.size.y * sy))))
		if extent.x > 2 and extent.y > 2:
			img = img.get_region(Rect2i(origin, extent))
	var err := img.save_png(path)
	print("SHOT %s %dx%d err %s" % [path, img.get_width(), img.get_height(), err])
	return err == OK


func _clear_cards() -> void:
	for i in 12:
		if st.card == null or not st.card.is_visible_in_tree():
			if st.game.front_event().is_empty():
				return
		st.game.pending.clear()
		st._close_card()
		await _frames(2)


func _menu_button(text: String) -> Button:
	return _find_button(st, text)


func _find_button(node: Node, text: String) -> Button:
	if node is Button and (node as Button).is_visible_in_tree() and Copy.t(text) == (node as Button).text:
		return node
	for child in node.get_children():
		var hit := _find_button(child, text)
		if hit != null:
			return hit
	return null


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
