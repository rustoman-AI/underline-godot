extends SceneTree

## Stills of two neighbor station event cards (data/events_neighbors.json), one language per run. Not a gate.
##   godot --rendering-driver opengl3 --path . -s res://sim/shot_neighbor_events.gd -- --lang=en [--out=docs/review/neighbor_events]
## Settings, saves, lore marks and logs go to user://shot_neighbor_events, so the player's profile is never touched.

const SCRATCH := "user://shot_neighbor_events"
const SIZE := Vector2i(1600, 900)
const EVENTS := ["nb_garden_cuttings", "nb_aqueduct_wire"]

var st
var out_dir := ""
var lang := "en"
var made := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := "res://docs/review/neighbor_events"
	for arg in OS.get_cmdline_user_args():
		var a := str(arg)
		if a.begins_with("--lang="):
			lang = a.trim_prefix("--lang=")
		elif a.begins_with("--out="):
			out = "res://" + a.trim_prefix("--out=")
	out_dir = ProjectSettings.globalize_path(out)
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
	Achievements.dry = true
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
	for id in EVENTS:
		_clean()
		var mode = st.event_mode
		st.event_mode = "one"
		st._offer_shot(id)
		await _shot("%s_%s" % [id, lang])
		st.event_mode = mode
	_wipe(ProjectSettings.globalize_path(SCRATCH))
	print("SHOT NEIGHBOR EVENTS DONE %d" % made)
	quit(0 if made == EVENTS.size() else 1)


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


func _quiet() -> void:
	st.ticker_dismissed = true
	if st.ticker != null:
		st.ticker.visible = false
	st._hide_radio()
	st._hide_undo_toast()
	Voice.stop()
	if st.vo_pill != null:
		st.vo_pill.visible = false
	if st.toast_plate != null:
		st.toast_plate.visible = false
	if st.away_badge != null:
		st.away_badge.visible = false
	for row in st._yard_notice_rows():
		st._end_yard_notice(row[0])


func _shot(name: String) -> void:
	for _i in 40:
		await process_frame
	await st._frame()
	_quiet()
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
