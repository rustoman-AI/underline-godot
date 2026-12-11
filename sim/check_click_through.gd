extends SceneTree

## Clicks reach what the player sees. Godot hands a click to the last control in the tree under the pointer,
## whatever its z_index, so a panel left open under the menu, the Begin splash or a notice card can take every click
## while drawn out of sight. For each panel, card and modal: open it mid-game, go to the main menu, start a new
## game, and hover the buttons the player must press next (New game, Begin, End turn). Each must be what the pointer
## hits. Also opens every notice card over the main menu and checks its buttons.
##   godot --headless --path . -s res://sim/check_click_through.gd

const SCRATCH := "user://check_click_through"

var bad: PackedStringArray = []
var st


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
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
	SaveGame.root = SCRATCH + "/saves/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SaveGame.root))
	PlaytestLog.dir = SCRATCH.path_join("log")
	root.size = Vector2i(1920, 1080)
	st = load("res://ui/station.tscn").instantiate()
	root.add_child(st)
	await _frames(8)
	await _expect(_menu_button("New game"), "launch: New game")

	# Notice cards over the main menu: their own buttons must take the click.
	for spec in [["consent", "_show_consent", "No logging"], ["crash offer", "_show_crash_offer", ""], ["how-to", "_show_howto", "Close"]]:
		if spec[1] == "_show_howto":
			st.call(spec[1], false)
		else:
			st.call(spec[1])
		await _frames(3)
		var btn := _notice_button(str(spec[2]))
		if st.notice_layer == null or btn == null:
			bad.append("%s: no card over the main menu" % spec[0])
		else:
			await _expect(btn, "%s card over the menu: %s" % [spec[0], btn.text])
		st._close_notice()
		await _frames(2)
	await _expect(_menu_button("New game"), "after notice cards: New game")

	# Panels opened mid-game, then Main menu, New game, Begin.
	var openers := [
		["People drawer", func(): st._toggle_drawer()],
		["Menu card", func(): st._show_menu()],
		["Journal", func(): st._show_journal()],
		["Wall", func(): st._show_wall()],
		["Night panel", func(): st.open_night_panel()],
		["Power", func(): st._show_power()],
		["Charges", func(): st._show_charges()],
		["Salvage", func(): st._show_salvage()],
		["Observer", func(): st._show_observer()],
		["Pending", func(): st._show_pending()],
		["Emergencies", func(): st._show_emergencies()],
		["Laws", func(): st._show_laws()],
		["Pump", func(): st._ask_pump()],
		["Quarantine", func(): st._ask_quarantine()],
		["Burn", func(): st._ask_burn()],
		["Network map", func(): st._toggle_network()],
		["Station view", func(): st._show_hub_view()],
		["How to play", func(): st._show_howto(false)],
		["Guide", func(): st._replay_guide()],
		["Person card", func(): st._show_person(str(st.game.people.keys()[0]))],
		["Room card", func(): st._show_room(str(st.game.rooms[0].uid))],
		["Settings from game", func(): st._open_settings(true)],
	]
	for opener in openers:
		await _new_game_through_begin("before " + opener[0])
		opener[1].call()
		await _frames(3)
		st._back_to_menu()
		await _frames(3)
		var label := "after %s, Main menu" % opener[0]
		var new_game := _menu_button("New game")
		if not await _expect(new_game, label + ": New game"):
			continue
		await _press(new_game)
		await _frames(4)
		if st.hub_begin == null or not st.hub_begin.is_visible_in_tree():
			bad.append(label + ": no Begin splash after New game")
			continue
		await _expect(st.hub_begin, label + ", New game: Begin")
		await _press(st.hub_begin)
		await _frames(3)
		await _clear_cards()
		await _expect(st.end_button, label + ", Begin: End turn")

	st._back_to_menu()
	await _frames(2)
	await Sound.drain()
	if is_instance_valid(st):
		st.free()
	_wipe(ProjectSettings.globalize_path(SCRATCH))
	print("Click through: %d notice cards, %d panels" % [3, openers.size()])
	if bad.is_empty():
		print("CLICK THROUGH OK")
		await Sound.drain()
		quit(0)
		return
	for line in bad:
		print("FAIL " + line)
	print("CLICK THROUGH FAILED")
	await Sound.drain()
	quit(1)


## Main menu, New game, Begin, and the dawn cards out of the way: a live week 1.
func _new_game_through_begin(label: String) -> void:
	if not st.at_menu:
		st._back_to_menu()
		await _frames(2)
	var new_game := _menu_button("New game")
	if new_game == null:
		bad.append(label + ": no New game button")
		return
	await _press(new_game)
	await _frames(4)
	if st.hub_begin != null and st.hub_begin.is_visible_in_tree():
		await _press(st.hub_begin)
		await _frames(3)
	await _clear_cards()


## Press as a player would: after the card double-click guard (350 ms) has run out.
func _press(btn: Button) -> void:
	await create_timer(0.4).timeout
	btn.pressed.emit()


func _clear_cards() -> void:
	for i in 12:
		if st.card == null or not st.card.is_visible_in_tree():
			if st.game.front_event().is_empty():
				return
		st.game.pending.clear()
		st._close_card()
		await _frames(2)


## Hover the middle of `target`, as the player would, and check the pointer lands on it (or inside it).
func _expect(target: Control, label: String) -> bool:
	if target == null or not is_instance_valid(target) or not target.is_visible_in_tree():
		bad.append(label + ": button not on screen")
		return false
	var at := target.get_global_rect().get_center()
	var move := InputEventMouseMotion.new()
	move.position = at
	move.global_position = at
	root.push_input(move, true)
	await _frames(1)
	var hit: Control = root.gui_get_hovered_control()
	if hit == target or (hit != null and target.is_ancestor_of(hit)):
		return true
	bad.append("%s: the click at %s goes to %s" % [label, at, _describe(hit)])
	return false


func _describe(c: Control) -> String:
	if c == null:
		return "nothing"
	var chain := PackedStringArray()
	var n: Node = c
	while n != null and n is Control and n != st:
		var bit := "%s(%s z%d" % [n.name, n.get_class(), n.z_index]
		if n is Button:
			bit += " '%s'" % n.text
		chain.append(bit + ")")
		n = n.get_parent()
	return " < ".join(chain)


func _menu_button(text: String) -> Button:
	if st.menu_root == null or not st.menu_root.is_visible_in_tree():
		return null
	return _find_button(st.menu_root, Copy.t(text))


func _notice_button(text: String) -> Button:
	if st.notice_layer == null:
		return null
	if text != "":
		return _find_button(st.notice_layer, Copy.t(text))
	for b in st.notice_layer.find_children("*", "Button", true, false):
		if b.is_visible_in_tree():
			return b
	return null


func _find_button(under: Node, text: String) -> Button:
	for b in under.find_children("*", "Button", true, false):
		if b.is_visible_in_tree() and b.text == text:
			return b
	return null


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _wipe(path: String) -> void:
	if not DirAccess.dir_exists_absolute(path):
		return
	for f in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(f))
	for d in DirAccess.get_directories_at(path):
		_wipe(path.path_join(d))
	DirAccess.remove_absolute(path)
