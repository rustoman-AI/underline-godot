extends SceneTree

## First-time player walk: fresh settings (consent unanswered, how-to unseen, hints on), From One Room, prologue
## played, then ten weeks with the follower bot making the choices. Saves a screenshot each time a new screen shows
## (a notice, a card, a guide step, a hint, a panel) plus the yard at the end of each week, and writes a list of
## what was on screen to walk.txt.
## Needs a window for screenshots:
##   godot --rendering-driver opengl3 --path . -s res://sim/audit_first_time.gd -- --out=before [--weeks=10] [--lang=en]

const SCRATCH := "user://audit_first_time"

var st
var out_dir := ""
var shot_n := 0
var seen := {}
var log_lines: PackedStringArray = []
var bot := Bot.new()
var weeks := 10
var acted_week := -1


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var tag := "walk"
	var lang := "en"
	for arg in OS.get_cmdline_user_args():
		if str(arg).begins_with("--out="):
			tag = str(arg).trim_prefix("--out=")
		elif str(arg).begins_with("--weeks="):
			weeks = int(str(arg).trim_prefix("--weeks="))
		elif str(arg).begins_with("--lang="):
			lang = str(arg).trim_prefix("--lang=")
	out_dir = ProjectSettings.globalize_path("res://build/audit").path_join(tag)
	DirAccess.make_dir_recursive_absolute(out_dir)
	for f in DirAccess.get_files_at(out_dir):
		DirAccess.remove_absolute(out_dir.path_join(f))
	_wipe(ProjectSettings.globalize_path(SCRATCH))
	Settings.path = SCRATCH.path_join("settings.cfg")
	Settings.loaded = false
	Settings.load_file()
	Settings.reduce_motion = true
	Copy.set_lang(lang)
	SaveGame.root = SCRATCH + "/saves/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SaveGame.root))
	PlaytestLog.dir = SCRATCH.path_join("log")
	DisplayServer.window_set_size(Vector2i(1600, 900))
	root.size = Vector2i(1600, 900)
	bot.profile = "follower"
	st = load("res://ui/station.tscn").instantiate()
	root.add_child(st)
	await _frames(10)

	# The intro over the menu: a new player watches some of it, then clicks to skip.
	var teaser = _teaser()
	if teaser != null:
		await create_timer(6.0).timeout
		await _shot("intro_teaser")
		await create_timer(14.0).timeout
		await _shot("intro_teaser_20s")
		teaser._finish()
		await _frames(6)
	var guard := 0
	while guard < 900:
		guard += 1
		await _frames(3)
		await _note_screen()
		if st.game != null and (st.game.over != "" or (not st.at_menu and int(st.game.week) > weeks)):
			break
		if not await _advance():
			log_lines.append("STUCK at %s" % _signature())
			await _shot("stuck")
			break
	log_lines.append("END week %s over '%s'" % [str(st.game.week) if st.game != null else "-", str(st.game.over) if st.game != null else ""])
	var f := FileAccess.open(out_dir.path_join("walk.txt"), FileAccess.WRITE)
	f.store_string("\n".join(log_lines) + "\n")
	f.close()
	print("\n".join(log_lines))
	print("AUDIT WALK DONE %d shots in %s" % [shot_n, out_dir])
	_wipe(ProjectSettings.globalize_path(SCRATCH))
	quit(0)


func _teaser():
	for n in st.find_children("*", "Control", true, false):
		if n.get_script() != null and str(n.get_script().resource_path).ends_with("teaser.gd"):
			return n
	return null


## What is on screen, topmost first.
func _signature() -> String:
	var bits: PackedStringArray = []
	if _teaser() != null:
		bits.append("teaser")
	var cine = st.get_node_or_null("PrologueCinematic")
	if cine != null:
		bits.append("prologue:%d" % int(cine._scene_idx))
	if st.notice_layer != null:
		bits.append("notice:" + _first_text(st.notice_layer))
	if st.at_menu:
		bits.append("menu")
	if st.hub_begin != null and st.hub_begin.is_visible_in_tree():
		bits.append("begin")
	if st.guide_layer != null and st.guide_layer.visible:
		bits.append("guide:%d" % int(st.guide_step))
	if st.dim != null and st.dim.visible and st.card != null and st.card.is_visible_in_tree():
		var ev: Dictionary = st.game.front_event() if st.game != null else {}
		bits.append("card:" + (str(ev.get("id", "")) if not ev.is_empty() else _first_text(st.card)))
	if st.hint_box != null and is_instance_valid(st.hint_box) and st.hint_box.is_visible_in_tree():
		bits.append("hint:" + str(st.hint_id))
	return " | ".join(bits) if not bits.is_empty() else "yard"


func _first_text(under: Node) -> String:
	for l in under.find_children("*", "Label", true, false):
		if l.is_visible_in_tree() and str(l.text).strip_edges() != "":
			return str(l.text).strip_edges().left(48).replace("\n", " ")
	return "?"


func _note_screen() -> void:
	var sig := _signature()
	var fresh := false
	for bit in sig.split(" | "):
		if not seen.has(bit):
			seen[bit] = true
			fresh = true
	if fresh:
		await _shot(sig)


func _shot(label: String) -> void:
	await RenderingServer.frame_post_draw
	shot_n += 1
	var name := "%03d_w%s_%s.png" % [shot_n, str(st.game.week) if st.game != null else "0", label.validate_filename().replace(" ", "").left(60)]
	root.get_texture().get_image().save_png(out_dir.path_join(name))
	var hud := ""
	if st.game != null and not st.at_menu and st.narrative_goal != null and st.narrative_goal.visible:
		hud = "  goal: " + str(st.narrative_goal.text).replace("\n", " / ")
	log_lines.append("%s  %s%s" % [name, label, hud])


## One step as a player would take it. False when nothing could be pressed.
func _advance() -> bool:
	var teaser = _teaser()
	if teaser != null:
		log_lines.append("    intro teaser again: skip")
		teaser._finish()
		await _frames(4)
		return true
	var cine = st.get_node_or_null("PrologueCinematic")
	if cine != null:
		if int(cine._scene_idx) == 2:
			var cards: Array = cine._action_box.find_children("*", "Button", true, false)
			if not cards.is_empty():
				await _press(cards[0])
				return true
		cine._advance_scene()
		await _frames(6)
		return true
	if st.notice_layer != null:
		var btn := _pick_notice_button()
		if btn == null:
			st._close_notice()
		else:
			log_lines.append("    press notice button '%s'" % btn.text)
			await _press(btn)
		return true
	if st.at_menu:
		var ng := _find_button(st.menu_root, Copy.t("New game"))
		if ng == null:
			return false
		await _press(ng)
		await _frames(6)
		return true
	if st.hub_begin != null and st.hub_begin.is_visible_in_tree():
		await _press(st.hub_begin)
		return true
	if st.guide_layer != null and st.guide_layer.visible and st.guide_next != null and st.guide_next.is_visible_in_tree():
		await _press(st.guide_next)
		return true
	if st.dim != null and st.dim.visible and st.card != null and st.card.is_visible_in_tree():
		var ev: Dictionary = st.game.front_event()
		if not ev.is_empty():
			var choice := _bot_choice(ev)
			if not choice.is_empty():
				log_lines.append("    card %s: pick '%s'" % [ev.get("id", ""), _label_of(choice)])
				st._pick_event(str(ev.id), str(choice.id))
				return true
		var close := _card_close_button()
		if close != null:
			log_lines.append("    card: press '%s'" % close.text)
			await _press(close)
		else:
			st._close_card()
		return true
	# The yard. The bot plays the week once, then End turn.
	if acted_week != int(st.game.week):
		acted_week = int(st.game.week)
		var before := _stocks()
		bot._act(st.game)
		st._refresh()
		await _frames(3)
		log_lines.append("    week %d bot: %s -> %s" % [st.game.week, before, _stocks()])
		await _shot("yard_week%d" % st.game.week)
		return true
	log_lines.append("    End turn (week %d)" % st.game.week)
	await _press(st.end_button)
	await _frames(8)
	return true


func _label_of(choice: Dictionary) -> String:
	var l = choice.get("label", choice.get("id", ""))
	if l is Dictionary:
		return str(l.get(Copy.lang, l.get("en", "")))
	return Copy.t(str(l))


func _stocks() -> String:
	var s: Dictionary = st.game.stock
	return "food %s air %s power %s mat %s hope %s disc %s pop %d" % [s.get("food", 0), s.get("air", 0), s.get("power", 0), s.get("materials", 0), s.get("hope", 0), s.get("discontent", 0), st.game.residents.size()]


func _bot_choice(ev: Dictionary) -> Dictionary:
	var forecasts: Array = st.game.forecasts()
	if Game.offers_ending(ev):
		return bot._decision_choice(st.game, ev)
	if bot._story_pick(ev):
		return bot._scene_choice(st.game, ev)
	return bot._visible_choice(st.game, ev, forecasts)


func _pick_notice_button() -> Button:
	var buttons: Array = []
	for b in st.notice_layer.find_children("*", "Button", true, false):
		if b.is_visible_in_tree() and not b.disabled:
			buttons.append(b)
	for want in ["No logging", "Close", "Continue", "OK", "Got it", "Begin"]:
		for b in buttons:
			if b.text == Copy.t(want):
				return b
	return buttons[0] if not buttons.is_empty() else null


func _card_close_button() -> Button:
	for b in st.card.find_children("*", "Button", true, false):
		if b.is_visible_in_tree() and not b.disabled:
			return b
	return null


func _press(btn: Button) -> void:
	await create_timer(0.4).timeout
	btn.pressed.emit()
	await _frames(3)


func _find_button(under: Node, text: String) -> Button:
	if under == null:
		return null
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
