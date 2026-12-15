extends SceneTree
## Crowd murmur levels and the event stinger map: every mapped cue has a file, and unlisted events stay generic.


func _initialize() -> void:
	var bad: PackedStringArray = []
	var levels := [["meeting_hall", 0, 0], ["meeting_hall", 1, 1], ["meeting_hall", 2, 2], ["meeting_hall", 5, 3],
		["platform", 0, 0], ["platform", 3, 1], ["platform", 4, 2], ["platform", 9, 3], ["workshop", 3, 0]]
	for row in levels:
		var got := Sound.walla_level(row[0], row[1])
		if got != int(row[2]):
			bad.append("walla %s %d gave %d" % [row[0], row[1], got])
	for place in Sound.WALLA_STEPS:
		for level in [1, 2, 3]:
			var path := "%s/%s_%d.ogg" % [Sound.WALLA_DIR, place, level]
			if not ResourceLoader.exists(path):
				bad.append("missing " + path)
	var cues := {"nb_jay_clock": "event_neighbor", "toll_next": "event_politics", "cough": "event_danger",
		"birth": "event_good", "lamps_next": "event_open", "knock_last": "event_danger", "tools": "event_open"}
	for id in cues:
		if Sound.event_cue(id) != cues[id]:
			bad.append("%s gave %s" % [id, Sound.event_cue(id)])
	for cue in Sound.EVENT_CUES:
		for path in Sound.cue_files(cue):
			if not ResourceLoader.exists(path):
				bad.append("missing " + path)
	for line in bad:
		print(line)
	print("CROWD AND CUES CHECK " + ("OK" if bad.is_empty() else "FAIL"))
	quit(0 if bad.is_empty() else 1)
