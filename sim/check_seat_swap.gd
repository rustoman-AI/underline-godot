extends SceneTree

## Swap on a filled seat: the same picker opens, a pick takes that seat in one step (the room keeps its head count,
## the old worker is free), it works in a full room, Back leaves things as they were, and a refused pick puts the
## old worker straight back.
##   godot --headless --path . -s res://sim/check_seat_swap.gd

const SCRATCH := "user://check_seat_swap"

var bad: PackedStringArray = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	Settings.path = SCRATCH.path_join("settings.cfg")
	Settings.loaded = false
	Settings.load_file()
	Settings.log_consent = "no"
	Settings.howto_hidden = true
	Settings.intro_seen = true
	Settings.hints_on = false
	Settings.skip_prologue = true
	SaveGame.root = SCRATCH + "/saves/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SaveGame.root))
	PlaytestLog.dir = SCRATCH.path_join("log")
	var st = load("res://ui/station.tscn").instantiate()
	st.shot_mode = true
	root.add_child(st)
	for i in 6:
		await process_frame
	st._close_card()
	st.at_menu = false
	if st.menu_layer != null:
		st.menu_layer.visible = false
	var game = st.game
	game.pending.clear()
	# A staffed room and someone free to swap in.
	var room = null
	for r in game.rooms:
		if r.staff.size() > 0 and int(game.catalog.rooms[str(r.type)].get("staff_max", 0)) > 0 and not bool(r.offline):
			room = r
			break
	if room == null:
		_finish(["no staffed room in a new game"])
		return
	var uid := str(room.uid)
	var out_id := str(room.staff[0])
	var before: int = room.staff.size()
	# Fill the room so the full-room case is covered.
	var cap := int(game.catalog.rooms[str(room.type)].staff_max)
	for person in game.residents:
		if room.staff.size() >= cap:
			break
		if bool(game.assign_preview(str(person.id), uid).ok) and st._other_room_name(str(person.id), uid) == "" and not room.staff.has(person.id):
			game.apply({"kind": "assign", "person": str(person.id), "room": uid})
	before = room.staff.size()
	st._show_room(uid)
	await process_frame
	var swap_btn: Button = null
	for b in st.card_body.find_children("*", "Button", true, false):
		if str(b.get_meta("seat_swap", "")) == out_id:
			swap_btn = b
	if swap_btn == null:
		bad.append("no Swap button on %s's seat" % out_id)
	else:
		swap_btn.pressed.emit()
		await process_frame
	var rows: Array = []
	for b in st.card_body.find_children("*", "Button", true, false):
		if b.has_meta("pick_id"):
			rows.append(b)
	if rows.is_empty():
		# Busy people sit behind the fold: open it.
		st._toggle_picker_busy(uid)
		await process_frame
		for b in st.card_body.find_children("*", "Button", true, false):
			if b.has_meta("pick_id"):
				rows.append(b)
	if rows.is_empty():
		bad.append("Swap picker lists nobody (room full: %s)" % str(room.staff.size() >= cap))
	else:
		var in_id := str(rows[0].get_meta("pick_id"))
		if in_id == out_id or room.staff.has(in_id):
			bad.append("Swap picker offers someone already in the room")
		await create_timer(0.4).timeout
		rows[0].pressed.emit()
		await process_frame
		room = game._room(uid)
		if not room.staff.has(in_id):
			bad.append("%s did not take the seat" % in_id)
		if room.staff.has(out_id):
			bad.append("%s still holds the seat" % out_id)
		if room.staff.size() != before:
			bad.append("head count moved %d -> %d" % [before, room.staff.size()])
		if st._other_room_name(out_id, "") != "":
			bad.append("%s is not free after the swap" % out_id)
		if st.picker_swap_out != "":
			bad.append("swap mode left on after the pick")
		# Back from a Swap picker changes nothing.
		var seated: Array = room.staff.duplicate()
		st._open_swap(uid, in_id)
		await process_frame
		st._picker_back(uid)
		await process_frame
		if game._room(uid).staff != seated or st.picker_swap_out != "":
			bad.append("Back from Swap changed the room or left swap mode on")
		# A refused pick: the old worker goes straight back.
		var sick_id := out_id
		game.people[sick_id].sick = 2
		st._swap_person(in_id, sick_id, uid)
		await process_frame
		if not game._room(uid).staff.has(in_id) or game._room(uid).staff.has(sick_id):
			bad.append("refused swap did not put %s back" % in_id)
		game.people[sick_id].sick = 0
	_finish(bad)


func _finish(lines) -> void:
	if lines.is_empty():
		print("SEAT SWAP OK")
		await Sound.drain()
		quit(0)
		return
	for line in lines:
		print("FAIL " + line)
	print("SEAT SWAP FAILED")
	await Sound.drain()
	quit(1)
