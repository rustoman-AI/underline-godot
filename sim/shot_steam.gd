extends SceneTree

## Steam store screenshots (docs/steam/screenshots.md), 1920x1080, one language per run. Not a gate.
##   godot --rendering-driver opengl3 --path . -s res://sim/shot_steam.gd -- --lang=en [--out=docs/steam/screenshots] [--scene=2]
## A bot plays seed 1 and the script stops at the store moments. Settings, saves, lore marks and logs go to
## user://shot_steam, so the player's profile is never touched. Saves <out>/<lang>/NN_<name>.png.

const SCRATCH := "user://shot_steam"
const SIZE := Vector2i(1920, 1080)

var st
var bot: Bot
var out_dir := ""
var made := 0
var prologue_scene := 2


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var lang := "en"
	var out := "res://docs/steam/screenshots"
	for arg in OS.get_cmdline_user_args():
		var a := str(arg)
		if a.begins_with("--lang="):
			lang = a.trim_prefix("--lang=")
		elif a.begins_with("--out="):
			out = "res://" + a.trim_prefix("--out=")
		elif a.begins_with("--scene="):
			prologue_scene = int(a.trim_prefix("--scene="))
	out_dir = ProjectSettings.globalize_path(out).path_join(lang)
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
	Settings.radio_mode = "off"
	SaveGame.root = SCRATCH + "/saves/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SaveGame.root))
	PlaytestLog.dir = SCRATCH.path_join("log")
	Lore.dry = true
	Radio.seeded = true
	Radio.rng.seed = 7
	Radio.bag.clear()
	Copy.set_lang(lang)
	st = load("res://ui/station.tscn").instantiate()
	st.shot_mode = true
	st.hints_in_shots = false
	root.add_child(st)
	await _frames(2)
	await st._settle(SIZE)
	for _i in 4:
		await process_frame
	st._layout()
	st._begin_new_game(false)
	_clean()
	bot = Bot.new()
	bot.profile = "expander"

	# 06: the prologue, a still of one of its painted scenes.
	var cine = StoryFlowUI.launch_prologue(st)
	if cine != null:
		await _frames(6)
		cine.render_scene_for_test(prologue_scene)
		await _shot("06_prologue", true, true)
		st.remove_child(cine)
		cine.free()
		st.hold_dawn = false
		Sound.bed("station")
	_clean()

	# 01: the station in cross section, mid game.
	# 08: a crisis in the flood season with the revolt warning in the ticker.
	await _play_to(12)
	var calm := int(st.game.discontent)
	_crisis()
	await _shot("08_crisis_revolt", false, false, true)
	print("CRISIS week %d season %s warning %s" % [st.game.week, str(st.game.active_season.get("id", "")), str(st.game.revolt_warning().get("text", ""))])
	st.game.discontent = calm
	_clean()

	# 01: the station in cross section, mid game.
	await _play_to(14)
	await _shot("01_station")

	# 02: an event card with a skill check.
	var mode = st.event_mode
	st.event_mode = "one"
	st._offer_shot("queens_expedition")
	await _shot("02_check_event", true)
	st.event_mode = mode
	_clean()

	# 04: the cable radio plate over the station.
	var item: Dictionary = Radio.next(0.4)
	if not item.is_empty():
		st._show_radio(Radio.text(item), 120.0)
		await _shot("04_radio", false, true)
		print("RADIO %s" % str(item.get("id", "")))
	_clean()

	# 05: a resident's dossier open on a backstory page.
	var pick := _story_pick()
	if not pick.is_empty():
		st.dossier_tab = str(pick.tab)
		st._show_dossier(str(pick.id))
		await _shot("05_backstory", true)
		print("BACKSTORY %s %s" % [pick.id, pick.tab])
		st.dossier_tab = "profile"
	_clean()

	# 03: the overseer's desk map with held stations.
	while st.game.week < 24 and st.game.over == "" and st.game.owned_count() < 3:
		bot._act(st.game)
		st.game.end_week()
	_clean()
	await st._frame()
	st._toggle_network()
	await st._frame()
	st.network_view._fit()
	st._place_chrome()
	await _shot("03_desk_map")
	print("MAP week %d held %d" % [st.game.week, st.game.owned_count()])

	# 07: a station visit.
	var sid := _visit_station()
	if sid != "":
		st.network_view.open_visit(sid)
		await _shot("07_station_visit", true)
		print("VISIT %s" % sid)
		st.network_view.close_visit()
	st._toggle_network()
	_clean()

	Lore.dry = false
	st.free()
	_wipe(ProjectSettings.globalize_path(SCRATCH))
	print("SHOT STEAM DONE %d" % made)
	quit(0 if made == 8 else 1)


func _play_to(week: int) -> void:
	while st.game.week < week and st.game.over == "":
		bot._act(st.game)
		st.game.end_week()
	_clean()
	await st._frame()


## Discontent is lifted into the warning band; the season and the water are the bot's real run.
func _crisis() -> void:
	var gate := int(st.game.bal.get("revolt_risk", 55))
	st.game.discontent = maxi(int(st.game.discontent), gate + 12)
	var need := int(st.game.food_need())
	st.game.stock.food = maxi(0, mini(int(st.game.stock.food), need - 3))
	_clean()
	st.ticker_dismissed = false
	st._refresh()


## A Coney resident with a written backstory, on a page that reads well alone.
func _story_pick() -> Dictionary:
	for tab in ["anecdote", "nostalgia", "pride"]:
		for person in st.game.residents:
			if bool(person.get("soldier", false)):
				continue
			var lore_id := Lore.key_for(st.game, person)
			if lore_id == "" or not Lore.has(lore_id) or lore_id.begins_with("gen/"):
				continue
			if Lore.sections(lore_id).has(tab):
				return {"id": str(person.id), "tab": tab}
	return {}


func _visit_station() -> String:
	var held := ""
	var near := ""
	for sid in st.game.stations:
		var s := str(sid)
		if s == str(st.game.capital_id) or not bool(st.game.stations[s].get("known", false)):
			continue
		if str(st.game.stations[s].owner) == str(st.game.player):
			if held == "":
				held = s
		elif near == "" and st.game.borders_player(s):
			near = s
	if held != "":
		return held
	if near != "":
		return near
	return str(st.network_view.first_known_neighbor())


## No open card, no pending event, no guide, the station framed.
func _clean() -> void:
	st.game.audience = {}
	var kit: Dictionary = MarksKit.boot(st.game)
	kit.ink_queue.clear()
	kit.gift_queue.clear()
	kit.dawn_card = {}
	st.game.pending.clear()
	st.game.order_reports.clear()
	st._close_card()
	if st.guide_layer != null:
		st.guide_layer.visible = false
	st.guide_step = -1
	st.net_guide = false
	st._refresh()
	if st.yard != null:
		st.yard.fit()
	_quiet(false, false)


func _quiet(keep_radio: bool, keep_ticker: bool) -> void:
	if not keep_ticker:
		st.ticker_dismissed = true
		if st.ticker != null:
			st.ticker.visible = false
	if not keep_radio:
		st._hide_radio()
	st._hide_undo_toast()
	if not keep_radio:
		Voice.stop()
	st.vo_text_until = 0
	st.vo_queue.clear()
	if st.game != null:
		st.game.vo_cues.clear()
	if st.vo_pill != null:
		st.vo_pill.visible = false
	if st.toast_label != null:
		st.toast_label.visible = false
	if st.toast_plate != null:
		st.toast_plate.visible = false
	for row in st._yard_notice_rows():
		st._end_yard_notice(row[0])
	if st.vo_pill != null:
		st.vo_pill.modulate = Color(1, 1, 1, 0)
	if st.away_badge != null:
		st.away_badge.visible = false
	_hide_floats(st)
	if st.network_view != null:
		_hide_floats(st.network_view)


## First-time notice plates ("*_float" members) are once-per-run teaching lines; a store frame shows the play under them.
func _hide_floats(node: Object) -> void:
	for prop in node.get_property_list():
		var key := str(prop.name)
		if not key.ends_with("_float") or key == "away_float":
			continue
		var item = node.get(key)
		if item is CanvasItem and is_instance_valid(item):
			(item as CanvasItem).visible = false
			var plate = (item as Node).get_parent()
			if plate is PanelContainer and plate != node:
				(plate as CanvasItem).visible = false


func _shot(name: String, card := false, keep_radio := false, keep_ticker := false) -> void:
	for _i in (40 if card else 30):
		await process_frame
	await st._frame()
	_quiet(keep_radio, keep_ticker)
	await st._frame()
	var img: Image = root.get_texture().get_image()
	if img == null or img.get_width() < 2:
		print("SHOT MISS %s" % name)
		return
	if img.get_size() != SIZE:
		img.resize(SIZE.x, SIZE.y, Image.INTERPOLATE_LANCZOS)
	var path := out_dir.path_join(name + ".png")
	var err := img.save_png(path)
	print("SHOT %s %dx%d err %s" % [path, img.get_width(), img.get_height(), err])
	if err == OK:
		made += 1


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
