extends SceneTree

## Every room built and staffed, art A/B capture. Usage:
##   godot --path . -s res://sim/shot_rooms_test.gd -- --tag=orig --out=DIR
## Writes <tag>_<WxH>.png (station), and per room <tag>_<WxH>_<type>_room.png / _bare_room.png / _crop.png.

var tag := "orig"
var out := ""
const EXTRA := [["infirmary", 0, 2], ["meeting_hall", 0, 3], ["radio", 2, 0], ["listening_post", 2, 1]]


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if str(arg).begins_with("--tag="):
			tag = str(arg).trim_prefix("--tag=")
		elif str(arg).begins_with("--out="):
			out = str(arg).trim_prefix("--out=")
	_run.call_deferred()


func _run() -> void:
	var st = load("res://ui/station.tscn").instantiate()
	st.shot_mode = true
	st.hold_dawn = true
	st.motion_in_shots = false
	root.add_child(st)
	for _i in 8:
		await process_frame
	st._close_card()
	if st.dim != null:
		st.dim.visible = false
	if st.menu_layer != null:
		st.menu_layer.visible = false
	st.at_menu = false
	st.showing_network = false
	while st.deck != null and st.deck.top_priority() > 0:
		st.deck.pop()
	Copy.set_lang("en")
	var game = st.game
	for e in EXTRA:
		var key := "%d:%d" % [e[1], e[2]]
		var uid := "room_shot_" + str(e[0])
		game.rooms.append({
			"uid": uid, "type": e[0], "level": e[1], "cell": e[2],
			"upgrade": 0, "efficiency": 1.0, "staff": [], "offline": false, "browned": false,
			"disabled": 0, "switched_off": false, "push_weeks": [], "push_tint_until": 0,
		})
		game.cells[key].room = uid
		game.cells[key].dug = true
	var base: Dictionary = game.residents[0]
	while game.residents.size() < 40:
		var copy: Dictionary = base.duplicate(true)
		copy["id"] = "pad_%d" % game.residents.size()
		copy["name"] = "Pad%d" % game.residents.size()
		copy["sick"] = 0
		copy["absent"] = 0
		game.people[str(copy.id)] = copy
		game.residents.append(copy)
	for room in game.rooms:
		for sid in room.staff.duplicate():
			game.apply({"kind": "unassign", "person": sid})
	var order: Array = []
	for r in game.residents:
		order.append(str(r.id))
	var plan := {}
	var i := 0
	for room in game.rooms:
		plan[str(room.uid)] = []
		for _k in 3:
			if i < order.size():
				plan[str(room.uid)].append(order[i])
				i += 1
	_staff(game, plan)
	## --alt: the listening post's second plate, the eleventh room image.
	if OS.get_cmdline_user_args().has("--alt"):
		st.yard.art["listening_post"] = st.yard.art["listening_post_alt"]
	## One plate per run, so the staffed and the empty frame share their wall.
	st.yard.art.erase("listening_post_alt")
	for room in game.rooms:
		print(room.type, " staff=", room.staff)
	st._refresh()
	for size in [Vector2i(1920, 1080), Vector2i(1280, 720)]:
		var win: Window = st.get_window()
		Settings.ui_scale_auto = false
		Settings.ui_scale = 1.0
		win.mode = Window.MODE_WINDOWED
		win.size = size
		root.size = size
		win.content_scale_factor = 1.0
		win.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
		win.content_scale_size = size
		for _i in 6:
			await process_frame
		st._layout()
		st._refresh()
		for _i in 10:
			await process_frame
		RenderingServer.force_draw()
		var shot: Image = st.get_viewport().get_texture().get_image()
		var base_name := "%s_%dx%d" % [tag, size.x, size.y]
		shot.save_png(out.path_join(base_name + ".png"))
		var regions := {}
		for room in game.rooms:
			var world: Rect2 = st.yard._rect(st.yard._geo(), int(room.level), int(room.cell))
			var scr := Rect2(st.yard.pan + world.position * st.yard.zoom, world.size * st.yard.zoom)
			regions[str(room.type)] = Rect2i(int(scr.position.x), int(scr.position.y), int(scr.size.x), int(scr.size.y)).intersection(Rect2i(Vector2i.ZERO, shot.get_size()))
		for t in regions:
			var region: Rect2i = regions[t]
			shot.get_region(region).save_png(out.path_join("%s_%s_room.png" % [base_name, t]))
			var crop := shot.get_region(region)
			crop.resize(crop.get_width() * 2, crop.get_height() * 2, Image.INTERPOLATE_LANCZOS)
			crop.save_png(out.path_join("%s_%s_crop.png" % [base_name, t]))
		for room in game.rooms:
			for sid in room.staff.duplicate():
				game.apply({"kind": "unassign", "person": sid})
		# Idle residents fill quarters and the platform: send everyone away for the bare frame.
		for r in game.residents:
			r["absent"] = 1
		st._refresh()
		for _i in 10:
			await process_frame
		RenderingServer.force_draw()
		var bare: Image = st.get_viewport().get_texture().get_image()
		bare.save_png(out.path_join(base_name + "_bare.png"))
		for t in regions:
			bare.get_region(regions[t]).save_png(out.path_join("%s_%s_bare_room.png" % [base_name, t]))
		for r in game.residents:
			r["absent"] = 0
		_staff(game, plan)
		st._refresh()
		print(base_name, " ok ", regions)
	st.free()
	await create_timer(0.2).timeout
	quit(0)


func _staff(game, plan: Dictionary) -> void:
	for uid in plan:
		for sid in plan[uid]:
			game.apply({"kind": "assign", "person": sid, "room": uid})
