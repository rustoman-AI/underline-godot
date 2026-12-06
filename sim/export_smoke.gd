extends SceneTree

## Mount the exported PCK with the engine's --main-pack option to test shipped resources.
## The release template ignores -s; verify its normal launch separately.
func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var bad: PackedStringArray = []
	if Game.SAVE_SCHEMA != 28:
		bad.append("save schema is not 28")
	var data = JSON.parse_string(FileAccess.get_file_as_string("res://data/vo/fun_upgrade.json"))
	var count := 0
	if not data is Dictionary or not data.get("lines", null) is Array:
		bad.append("runtime VO registry missing")
	else:
		for row in data.lines:
			for lang in ["en", "ru"]:
				var path := str(row.get("audio_" + lang, ""))
				var stream = load(path) if path != "" and ResourceLoader.exists(path) else null
				if not stream is AudioStreamOggVorbis or stream.get_length() <= 0.0:
					bad.append("unplayable VO " + str(row.get("id", "")) + " " + lang)
				else:
					count += 1
	if count != 96:
		bad.append("expected 96 playable VO resources, got %d" % count)
	for path in ["res://assets/icons/actions/lever_overtime.png", "res://assets/icons/actions/lever_rations.png",
		"res://assets/icons/actions/lever_salvage.png", "res://assets/icons/status/badge_second_wind.png",
		"res://assets/icons/status/badge_breakdown.png"]:
		if not _texture_ok(path):
			bad.append("custom UI art missing " + path)
	Settings.path = "user://export_smoke/settings.cfg"
	Settings.loaded = false
	Settings.load_file()
	Settings.log_consent = "no"
	Settings.intro_seen = true
	Settings.howto_hidden = true
	Settings.hints_on = false
	SaveGame.root = "user://export_smoke/saves"
	var station = load("res://ui/station.tscn").instantiate()
	station.shot_mode = true
	root.add_child(station)
	await process_frame
	station._close_card()
	station.at_menu = false
	var catalog: Catalog = station.game.catalog
	station.game = Game.new()
	station.game.setup(catalog, 1, 40, true)
	station._refresh()
	if not station.game.fun_enabled() or not SaveGame.write_auto(station.game):
		bad.append("new schema-28 run could not be saved: " + SaveGame.last_error)
	var resumed := Game.new()
	resumed.catalog = station.game.catalog
	if not SaveGame.load_latest(resumed) or var_to_bytes(resumed.export_state()) != var_to_bytes(station.game.export_state()):
		bad.append("packed-game save round trip differs: " + SaveGame.last_error)
	if DisplayServer.get_name() != "headless":
		for lang in ["en", "ru"]:
			Copy.set_lang(lang)
			station._refresh()
			station._show_dawn()
			for frame in 4:
				await process_frame
			RenderingServer.force_draw()
			var output := "user://export_smoke/packed_%s.png" % lang
			station.get_viewport().get_texture().get_image().save_png(output)
			station._close_card()
	station.queue_free()
	for frame in 10:
		await process_frame
	for line in bad:
		print("FAIL " + line)
	print("EXPORTED GAME OK: schema 28, 96 playable Ogg streams, custom UI art, save round trip" if bad.is_empty() else "EXPORTED GAME FAILED")
	quit(0 if bad.is_empty() else 1)


func _texture_ok(path: String) -> bool:
	if not ResourceLoader.exists(path):
		return false
	var texture = load(path)
	return texture is Texture2D
