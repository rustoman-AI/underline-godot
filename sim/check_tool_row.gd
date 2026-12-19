extends SceneTree

## No bottom-row button may overlap another or leave the screen, with every tool shown, at the common viewports.
##   godot --headless --path . -s res://sim/check_tool_row.gd

const SIZES := [Vector2(1280, 720), Vector2(1366, 768), Vector2(1600, 900), Vector2(1920, 1080)]

var failed := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var st = load("res://ui/station.tscn").instantiate()
	st.shot_mode = true
	st.hold_dawn = true
	root.add_child(st)
	for _i in 4:
		await process_frame
	st._close_card()
	for lang in ["en", "ru"]:
		Copy.set_lang(lang)
		st._sync_lang_chrome()
		for size in SIZES:
			for on_map in [false, true]:
				st.set_anchors_preset(Control.PRESET_TOP_LEFT)
				st.size = size
				st.showing_network = on_map
				for child in st.tray.get_children():
					child.visible = true
				st.hub_button.visible = true
				st.night_button.visible = true
				st.end_button.visible = true
				st.network_button.visible = true
				st._place_chrome()
				for _i in 3:
					await process_frame
				_check(st, "%s %dx%d%s" % [lang, size.x, size.y, " map" if on_map else ""], size)
				if not on_map:
					## The room grid ends before the collapsed People rail.
					st.yard.fit()
					var right: float = st.yard.pan.x + st.yard._station_rect().end.x * st.yard.zoom
					if right > size.x - 60.0 + 0.5:
						_fail("%s %dx%d: the grid runs under the People rail, ends at %.0f" % [lang, size.x, size.y, right])
	st.free()
	if failed == 0:
		print("TOOL ROW CHECK OK")
	await create_timer(0.2).timeout
	quit(1 if failed > 0 else 0)


func _check(st, tag: String, size: Vector2) -> void:
	var parts: Array = []
	for child in st.tray.get_children():
		if child.visible:
			parts.append([str(child.caption), child.get_global_rect()])
	for pair in [["station view", st.hub_button], ["wall", st.wall_button], ["network", st.network_button],
			["end turn", st.end_button], ["night runs", st.night_button]]:
		var node: Control = pair[1]
		if node != null and node.visible:
			parts.append([pair[0], node.get_global_rect()])
	for i in parts.size():
		var a: Rect2 = parts[i][1]
		if a.position.x < -0.5 or a.end.x > size.x + 0.5 or a.end.y > size.y + 0.5:
			_fail("%s: %s leaves the screen %s" % [tag, parts[i][0], a])
		for j in range(i + 1, parts.size()):
			var b: Rect2 = parts[j][1]
			if a.grow(-0.5).intersects(b.grow(-0.5)):
				_fail("%s: %s overlaps %s %s %s" % [tag, parts[i][0], parts[j][0], a, b])


func _fail(line: String) -> void:
	failed += 1
	printerr("TOOL ROW: " + line)
