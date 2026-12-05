extends RefCounted

## Test-only historical prose. Never loaded by the game. Copy only display fields,
## leaving all current effects, prerequisites, weights and numeric data intact.
static func apply_to(catalog: Catalog) -> void:
	var text: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://sim/fixtures/narrative_legacy_text.json"))
	for ev in catalog.events:
		var old: Dictionary = text.events.get(str(ev.id), {})
		if old.is_empty():
			continue
		for key in ["title", "text", "by", "ru_own"]:
			if old.has(key):
				ev[key] = old[key].duplicate(true) if old[key] is Dictionary else old[key]
			elif key == "ru_own":
				ev.erase(key)
		for choice in ev.get("choices", []):
			var words: Dictionary = old.choices.get(str(choice.id), {})
			for key in ["label", "ru_own"]:
				if words.has(key):
					choice[key] = words[key].duplicate(true) if words[key] is Dictionary else words[key]
				elif key == "ru_own":
					choice.erase(key)
	for person in catalog.coney.get("characters", []):
		var words: Dictionary = text.coney.get(str(person.id), {})
		for key in ["bio", "hook"]:
			if words.has(key):
				person[key] = words[key].duplicate(true)
	catalog.lines = text.lines.duplicate(true)
	# Chronicle templates can also be serialized onto wall plates.
	catalog.epilogues = text.epilogues.duplicate(true)
	catalog.endings = text.endings.duplicate(true)
	catalog.truth = text.truth.duplicate(true)
	for ev in catalog.check_events.get("events", []):
		var old: Dictionary = text.checks.get(str(ev.id), {})
		if old.is_empty():
			continue
		for key in ["title", "intro"]:
			ev[key] = old[key].duplicate(true)
		for option in ev.get("options", []):
			if old.options.has(str(option.id)):
				option.text = old.options[str(option.id)].text.duplicate(true)
