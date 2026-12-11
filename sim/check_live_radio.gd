extends SceneTree

## Live cable radio. With the radio room staffed, a short item every 60-90 s of the player's turn, with the radio icon,
## each item new to this game; nothing while the room is empty. An item due behind a card waits, and past 45 s (or at
## the end of the turn) it is missed: an important one is logged in the Journal as missed, any other goes back to the
## pool. Once the pool is used up, live falls back to one item a week. Settings: Off, Weekly only, Live; Live is the
## default, and older files map on to Live and off to Off.
##   godot --headless --path . -s res://sim/check_live_radio.gd

const SCRATCH := "user://check_live_radio"

var bad: PackedStringArray = []
var st


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_settings_modes()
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
	st = load("res://ui/station.tscn").instantiate()
	root.add_child(st)
	for i in 6:
		await process_frame
	st._begin_new_game(false)
	for i in 6:
		await process_frame
	var game = st.game
	game.pending.clear()
	st._close_card()
	game.flags["narrative_factions"] = true
	# _process must not run the clock behind the check's back: the check drives _tick_radio_live itself.
	Settings.radio_mode = "off"
	for room in game.rooms:
		if str(room.type) == "radio":
			room.staff.clear()

	# 1. No staffed radio room: silence.
	_run_clock(200.0)
	if _radio_rows().size() > 0 or _panel_up():
		bad.append("news played with no staffed radio room")

	# 2. Staff a radio room: the first item lands 60-90 s in, with the icon, and is logged.
	var free_id := ""
	for person in game.residents:
		if st._other_room_name(str(person.id), "") == "" and not bool(person.get("child", false)):
			free_id = str(person.id)
			break
	game.rooms.append({"uid": "radio-live", "type": "radio", "upgrade": 1, "offline": false, "staff": [free_id]})
	if not game._radio_ready():
		bad.append("test radio room does not count as staffed")
	st.radio_live_left = -1.0
	await _clear()
	if _blocked_why() != "":
		bad.append("screen still busy before the test: " + _blocked_why())
	var first_at := _run_until_panel(200.0)
	if first_at < 60.0 or first_at > 91.0:
		bad.append("first item after %.0f s, not 60-90" % first_at)
	if st.radio_panel == null or st.radio_panel.find_children("*", "", true, false).filter(func(c): return "kind" in c and str(c.kind) == "radio").is_empty():
		bad.append("radio popup has no radio icon")
	if _radio_rows().size() != 1:
		bad.append("first item not logged in the Journal (%d rows)" % _radio_rows().size())
	var voiced: bool = Voice.playing() and Voice.now_kind == "radio"
	print("first item at %.0f s, voiced: %s, text: %s" % [first_at, str(voiced), (st.radio_text.text.substr(0, 60) if st.radio_text != null else "-")])
	Voice.stop()
	st._hide_radio()

	# 3. Missed while a card is up: important goes to the Journal as missed, the rest back to the pool.
	st._show_journal()
	await process_frame
	var calm: Dictionary = {}
	var warn: Dictionary = {}
	for item in Voice.of_type("radio"):
		if st._radio_heard().has(str(item.id)):
			continue
		if Radio.important(item) and warn.is_empty():
			warn = item
		elif not Radio.important(item) and calm.is_empty():
			calm = item
	st.radio_live_due = calm
	st.radio_live_wait = 0.0
	_run_clock(50.0)
	if st._radio_heard().has(str(calm.id)):
		bad.append("a missed ordinary item was logged instead of going back to the pool")
	if _panel_up():
		bad.append("a popup showed over an open card")
	st.radio_live_due = warn
	st.radio_live_wait = 0.0
	_run_clock(50.0)
	var missed_rows := _radio_rows().filter(func(r): return bool(r.get("missed", false)))
	if missed_rows.size() != 1 or str(missed_rows[0].id) != str(warn.id):
		bad.append("a missed warning did not land in the Journal as missed")
	else:
		var line: String = st._journal_line(missed_rows[0])
		if not line.begins_with(Copy.t("Missed on air: %s").get_slice("%s", 0)):
			bad.append("Journal line for a missed warning: %s" % line)
	await _clear()
	# Turn ends with a warning waiting: missed, logged.
	var warn2: Dictionary = {}
	for item in Voice.of_type("radio"):
		if Radio.important(item) and not st._radio_heard().has(str(item.id)):
			warn2 = item
			break
	st.radio_live_due = warn2
	st._show_journal()
	await process_frame
	_run_clock(2.0)
	game.week += 1
	_run_clock(1.0)
	await _clear()
	if not st._radio_heard().has(str(warn2.id)):
		bad.append("a warning waiting at the end of the turn was lost")

	# 4. Gaps and no repeats until the pool runs out; then one a week.
	var ids: Array = []
	for row in _radio_rows():
		ids.append(str(row.id))
	var pool := Voice.of_type("radio").size()
	var gaps: Array = []
	var guard := 0
	while ids.size() < pool and guard < pool + 5:
		guard += 1
		var at := _run_until_panel(200.0)
		if at < 0.0:
			break
		gaps.append(at)
		ids.append(str(_radio_rows()[-1].id))
		Voice.stop()
		st._hide_radio()
	var unique := {}
	for id in ids:
		unique[id] = true
	if unique.size() != ids.size():
		bad.append("an item repeated before the pool ran out")
	if ids.size() < pool:
		bad.append("only %d of %d items reached the air" % [ids.size(), pool])
	for g in gaps:
		if g < 60.0 or g > 91.0:
			bad.append("gap of %.0f s between items" % g)
			break
	var before := _radio_rows().size()
	game.radio_week = game.week
	_run_clock(400.0)
	if _radio_rows().size() != before:
		bad.append("pool used up, but news kept coming in the same week")
	game.week += 1
	if _run_until_panel(200.0) < 0.0:
		bad.append("pool used up: no weekly item in the next week")
	Voice.stop()
	st._hide_radio()
	print("Live radio: pool %d, gaps %s s" % [pool, str(gaps.map(func(g): return int(g)))])

	# 5. Settings row.
	Settings.radio_mode = "live"
	st._open_settings(true)
	await process_frame
	var labels: Array = []
	for b in st.settings_body.find_children("*", "Button", true, false):
		labels.append(b.text)
	for word in ["Off", "Weekly only", "Live"]:
		if not labels.has(Copy.t(word)):
			bad.append("Settings has no radio button '%s'" % word)
	Settings.radio_mode = "off"
	if bad.is_empty():
		print("LIVE RADIO OK")
		await Sound.drain()
		quit(0)
		return
	for line in bad:
		print("FAIL " + line)
	print("LIVE RADIO FAILED")
	await Sound.drain()
	quit(1)


func _clear() -> void:
	for i in 12:
		st.game.pending.clear()
		st._close_card()
		Voice.stop()
		for k in 2:
			await process_frame
		if _blocked_why() == "":
			return
	# A story event show the player would answer: put it away by hand.
	if st.dim != null:
		st.dim.visible = false
	Voice.stop()


func _blocked_why() -> String:
	if st.dim != null and st.dim.visible:
		return "card %s visible %s dim kids %s" % [str(st.deck.top_token()), str(st.card != null and st.card.is_visible_in_tree()), str(st.card.find_children("*", "Label", true, false).slice(0, 3).map(func(l): return l.text.substr(0, 50)))]
	if Voice.playing():
		return "voice " + Voice.now_id
	if st.hub_layer != null and st.hub_layer.visible:
		return "station view"
	return ""


func _run_clock(seconds: float) -> void:
	var t := 0.0
	while t < seconds:
		st._tick_radio_live(0.5)
		t += 0.5


## Seconds until a popup shows, or -1.
func _run_until_panel(limit: float) -> float:
	var t := 0.0
	while t < limit:
		st._tick_radio_live(0.5)
		t += 0.5
		if _panel_up():
			return t
	return -1.0


func _panel_up() -> bool:
	return st.radio_panel != null and st.radio_panel.visible


func _radio_rows() -> Array:
	return st.game.journal.filter(func(r): return str(r.get("kind", "")) == "radio")


func _settings_modes() -> void:
	var cases := [["", "live"], ["[radio]\non=false\n", "off"], ["[radio]\non=true\nevery_weeks=2\n", "live"], ["[radio]\nmode=\"weekly\"\n", "weekly"]]
	for c in cases:
		var p := SCRATCH.path_join("modes.cfg")
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SCRATCH))
		var f := FileAccess.open(p, FileAccess.WRITE)
		f.store_string(str(c[0]))
		f.close()
		Settings.path = p
		Settings.loaded = false
		Settings.radio_mode = "live"
		Settings.load_file()
		if Settings.radio_mode != str(c[1]):
			bad.append("settings file %s loads as %s, want %s" % [str(c[0]).replace("\n", " "), Settings.radio_mode, c[1]])
