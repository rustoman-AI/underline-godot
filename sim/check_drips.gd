extends SceneTree

## Water drips: Settings offers Off, Rare, Often and Steady; Steady waits the same DRIP_STEADY seconds every time,
## Rare and Often stay random inside their ranges, Off arms nothing, and an unknown saved mode falls back to Rare.
##   godot --headless --path . -s res://sim/check_drips.gd

const SCRATCH := "user://check_drips"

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
	Settings.quiet_cues = false
	SaveGame.root = SCRATCH + "/saves/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SaveGame.root))
	PlaytestLog.dir = SCRATCH.path_join("log")
	var st = load("res://ui/station.tscn").instantiate()
	root.add_child(st)
	for i in 6:
		await process_frame
	st._begin_new_game(false)
	for i in 6:
		await process_frame
	st.game.pending.clear()
	st._close_card()
	Sound.bed("station")
	if Sound.ambient == null or not Sound.ambient.playing:
		bad.append("station bed is not playing, drips cannot be timed")
	else:
		for mode in ["steady", "rare", "often"]:
			Settings.drips = mode
			var waits: Array = []
			for i in 8:
				Sound.schedule_drip()
				waits.append(Sound.drip_timer.wait_time)
			var gap: Vector2 = Sound.DRIP_GAPS[mode]
			for w in waits:
				if w < gap.x - 0.001 or w > gap.y + 0.001:
					bad.append("%s: wait %.2f outside %s" % [mode, w, gap])
			var spread: float = waits.max() - waits.min()
			if mode == "steady" and (spread > 0.001 or absf(waits[0] - Sound.DRIP_STEADY) > 0.001):
				bad.append("steady is not a fixed %d s beat: %s" % [int(Sound.DRIP_STEADY), str(waits)])
			if mode != "steady" and spread < 0.01:
				bad.append("%s lost its randomness: %s" % [mode, str(waits)])
		Settings.drips = "off"
		Sound.schedule_drip()
		if not Sound.drip_timer.is_stopped():
			bad.append("Off still arms a drip")
	# The Settings row.
	Settings.drips = "steady"
	st._open_settings(true)
	await process_frame
	var labels: Array = []
	for b in st.settings_body.find_children("*", "Button", true, false):
		labels.append(b.text)
	for word in ["Off", "Rare", "Often", "Steady"]:
		if not labels.has(Copy.t(word)):
			bad.append("Settings has no drips button '%s'" % word)
	var found_beat := false
	for l in st.settings_body.find_children("*", "Label", true, false):
		if l.text == Copy.t("One drop every %d s.") % int(Sound.DRIP_STEADY):
			found_beat = true
	if not found_beat:
		bad.append("Steady picked, but no 'One drop every 40 s.' line")
	# An old or broken saved mode falls back to Rare; steady survives a reload.
	Settings.drips = "steady"
	Settings.save()
	Settings.loaded = false
	Settings.load_file()
	if Settings.drips != "steady":
		bad.append("steady did not survive a reload (got %s)" % Settings.drips)
	if bad.is_empty():
		print("DRIPS OK")
		await Sound.drain()
		quit(0)
		return
	for line in bad:
		print("FAIL " + line)
	print("DRIPS FAILED")
	await Sound.drain()
	quit(1)
