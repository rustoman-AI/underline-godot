extends SceneTree

## Backstories: every authored entry has all five sections in EN and RU, with no em or en dashes; every core
## resident and cast member has one. Generated newcomers: 60 of them read differently from each other, RU forms
## are resolved (no "[m|f]" left), adults only, and the same person gets the same lines again.
##   godot --headless --path . -s res://sim/check_backstories.gd   (add -- --examples=3 to print samples)

var bad: PackedStringArray = []


class FakeGame:
	var residents: Array = []

	func cast_id_of(person: Dictionary) -> String:
		return str(person.get("id", ""))

	func sex_of(person: Dictionary) -> String:
		return str(person.get("sex", "m"))


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var examples := 0
	for arg in OS.get_cmdline_user_args():
		if str(arg).begins_with("--examples="):
			examples = int(str(arg).trim_prefix("--examples="))
	Lore.dry = true
	Lore.load_all()
	var dash := RegEx.new()
	dash.compile("[–—]")
	for id in Lore.entries:
		for section in Lore.SECTIONS:
			var pack = Lore.entries[id].get(section, null)
			if not pack is Dictionary or str(pack.get("en", "")) == "" or str(pack.get("ru", "")) == "":
				bad.append("%s: %s missing EN or RU" % [id, section])
				continue
			for lang in ["en", "ru"]:
				if dash.search(str(pack[lang])) != null:
					bad.append("%s %s %s: em or en dash" % [id, section, lang])
	var residents: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/residents.json"))
	for row in residents:
		if not Lore.entries.has(str(row.id)):
			bad.append("resident %s has no backstory" % row.id)
	var parts_text := FileAccess.get_file_as_string(Lore.PARTS)
	if dash.search(parts_text) != null:
		bad.append("backstory_parts.json: em or en dash")

	var game := FakeGame.new()
	var traits := ["Claustrophobic", "Devout", "Black marketeer", "Veteran", "Insomniac", "Ex-driver"]
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 60:
		var person := {
			"id": "n%d" % (i + 1),
			"name": "Person %d" % (i + 1),
			"sex": "f" if i % 2 == 1 else "m",
			"skills": {"labor": rng.randi_range(1, 4), "tech": rng.randi_range(1, 4), "care": rng.randi_range(1, 3), "talk": rng.randi_range(1, 3), "fight": rng.randi_range(1, 3)},
			"traits": [traits[rng.randi() % traits.size()]] if rng.randf() < 0.65 else [],
		}
		game.residents.append(person)
	game.residents.append({"id": "n61", "name": "Small One", "child": true, "skills": {}, "traits": []})
	var seen := {}
	var first_pass := {}
	for person in game.residents:
		var key := Lore.key_for(game, person)
		if bool(person.get("child", false)):
			if key != "":
				bad.append("child %s got a backstory" % person.id)
			continue
		if key == "":
			bad.append("newcomer %s has no backstory" % person.id)
			continue
		var whole := ""
		for section in Lore.SECTIONS:
			var pack: Dictionary = Lore._entry(key).get(section, {})
			if str(pack.get("en", "")) == "" or str(pack.get("ru", "")) == "":
				bad.append("%s: %s empty" % [key, section])
			if str(pack.get("ru", "")).contains("[") or str(pack.get("ru", "")).contains("|"):
				bad.append("%s: %s RU form left unresolved: %s" % [key, section, pack.get("ru", "")])
			whole += str(pack.get("en", "")) + "\n"
		if seen.has(whole):
			bad.append("%s reads the same as %s" % [key, seen[whole]])
		seen[whole] = key
		first_pass[key] = whole
	# The same person gets the same lines again after a fresh start.
	Lore.generated = {}
	Lore.generated_combos = {}
	for person in game.residents:
		var key := Lore.key_for(game, person)
		if first_pass.has(key):
			var again := ""
			for section in Lore.SECTIONS:
				again += str(Lore._entry(key).get(section, {}).get("en", "")) + "\n"
			if again != first_pass[key]:
				bad.append("%s changed between runs" % key)
	for i in examples:
		var person: Dictionary = game.residents[[2, 5, 11][i % 3]]
		var key := Lore.key_for(game, person)
		print("EXAMPLE %s (%s, best %s, traits %s)" % [person.name, "woman" if person.sex == "f" else "man", Lore._role(person), str(person.traits)])
		for section in Lore.SECTIONS:
			var pack: Dictionary = Lore._entry(key)[section]
			print("  %s EN: %s" % [section, pack.en])
			print("  %s RU: %s" % [section, pack.ru])
	print("Backstories: %d authored, %d newcomers all different" % [Lore.entries.size(), seen.size()])
	if bad.is_empty():
		print("BACKSTORIES OK")
		quit(0)
		return
	for line in bad:
		print("FAIL " + line)
	print("BACKSTORIES FAILED")
	quit(1)
