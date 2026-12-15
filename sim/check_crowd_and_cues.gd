extends SceneTree
## Crowd murmur levels and the event stinger map: every event has a category, and every stinger has a file.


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
	var catalog := Catalog.new()
	if not catalog.load_all():
		bad.append("catalog did not load")
	var seen := {}
	for ev in catalog.events:
		var cat := str(ev.get("category", ""))
		if not ["danger", "politics", "neighbor", "good", "general"].has(cat):
			bad.append("%s has category '%s'" % [ev.get("id", "?"), cat])
		seen[Sound.event_cue(ev)] = true
	for cue in ["event_danger", "event_politics", "event_neighbor", "event_good", "event_open"]:
		if not seen.has(cue):
			bad.append("no event uses " + cue)
		for path in Sound.cue_files(cue):
			if not ResourceLoader.exists(path):
				bad.append("missing " + path)
	for line in bad:
		print(line)
	print("CROWD AND CUES CHECK " + ("OK" if bad.is_empty() else "FAIL"))
	quit(0 if bad.is_empty() else 1)
