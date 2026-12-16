extends SceneTree
## Resident barks: 5 states x 6 lines x 4 voices, each 2 to 5 words in both languages, each with audio; none is a banned cliché.

const STATES := ["working", "idle", "hungry", "sick", "angry"]
const BANNED := ["too quiet", "you heard me", "easy for you", "where do you want me", "i have a bad feeling"]


func _initialize() -> void:
	var bad: PackedStringArray = []
	Voice.load_all()
	for state in STATES:
		for n in range(1, 7):
			var texts := {}
			for who in ["m", "f", "y", "o"]:
				var row := Voice.line("bark_%s_%d_%s" % [state, n, who])
				if row.is_empty():
					bad.append("missing bark_%s_%d_%s" % [state, n, who])
					continue
				for lang in ["en", "ru"]:
					var words := str(row.get(lang, "")).strip_edges().split(" ", false).size()
					if words < 2 or words > 5:
						bad.append("%s %s has %d words" % [row.id, lang, words])
					if not ResourceLoader.exists(str(row.get("audio_" + lang, ""))):
						bad.append("no audio for %s %s" % [row.id, lang])
					texts[lang] = str(row.get(lang, ""))
					for stock in BANNED:
						if stock in str(row.get(lang, "")).to_lower():
							bad.append("stock phrase in " + str(row.id))
			if texts.is_empty():
				continue
	for state in STATES:
		var seen := {}
		for n in range(1, 7):
			seen[str(Voice.line("bark_%s_%d_m" % [state, n]).get("en", ""))] = true
		if seen.size() != 6:
			bad.append("%s lines repeat" % state)
	if Voice.of_type("bark").size() != 120:
		bad.append("expected 120 bark rows, got %d" % Voice.of_type("bark").size())
	if bad.is_empty():
		print("BARKS CHECK OK")
		quit(0)
	else:
		for line in bad:
			print("  FAIL " + line)
		print("BARKS CHECK FAIL")
		quit(1)
