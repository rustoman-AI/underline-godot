extends SceneTree

## Backstories: every authored entry has all five sections in EN and RU, with no em or en dashes; every core
## resident and cast member has one. Generated newcomers: 60 of them read differently from each other, RU forms
## are resolved (no "[m|f]" left), adults only, and the same person gets the same lines again.
##   godot --headless --path . -s res://sim/check_backstories.gd   (-- --examples=3 prints samples, -- --newcomers=N sets the count)

var bad: PackedStringArray = []
## Share of newcomer lines (slot by slot) that an earlier newcomer already said, and the lowest share the pool sizes allow.
var repeat_rate := 0.0
var floor_rate := 0.0


class FakeGame:
	var residents: Array = []

	func cast_id_of(person: Dictionary) -> String:
		return str(person.get("id", ""))

	func sex_of(person: Dictionary) -> String:
		return str(person.get("sex", "m"))


func _lines_of(text: String) -> Array:
	var out: Array = []
	for bit in text.split(". ", false):
		var s := bit.strip_edges().trim_suffix(".")
		if s != "":
			out.append(s)
	return out


## Repeats across people, per slot: picks, distinct lines, repeats, and the floor, the fewest repeats possible given
## how many newcomers share each role and trait (a pool of n lines can serve n people before one must repeat).
func _repeat_report(game) -> void:
	var picks_by_slot := {}
	var roles := {}
	var traits := {}
	var adults := 0
	for person in game.residents:
		if bool(person.get("child", false)):
			continue
		adults += 1
		var role := Lore._role(person)
		roles[role] = int(roles.get(role, 0)) + 1
		var picks: Dictionary = Lore._entry(Lore.key_for(game, person)).get("_picks", {})
		for slot in picks:
			picks_by_slot[slot] = picks_by_slot.get(slot, []) + [str(picks[slot])]
		if picks.has("trait"):
			var t := str(picks.trait).split("/")[1]
			traits[t] = int(traits.get(t, 0)) + 1
	var floors := {}
	for slot in ["nostalgia", "pride", "regret"]:
		var excess := 0
		for role in roles:
			excess += maxi(0, int(roles[role]) - (Lore.parts.roles[role][slot] as Array).size())
		if slot == "regret":
			excess = maxi(0, excess - (Lore.parts.general.regret as Array).size())
		floors[slot] = excess
	for slot in ["other", "anecdote"]:
		floors[slot] = maxi(0, adults - (Lore.parts.general[slot] as Array).size())
	var tf := 0
	for t in traits:
		tf += maxi(0, int(traits[t]) - (Lore.parts.traits[t] as Array).size())
	floors["trait"] = tf
	var total := 0
	var repeats := 0
	var floor_repeats := 0
	for slot in ["nostalgia", "regret", "pride", "other", "anecdote", "trait"]:
		var ids: Array = picks_by_slot.get(slot, [])
		var distinct := {}
		for id in ids:
			distinct[id] = true
		var rep := ids.size() - distinct.size()
		total += ids.size()
		repeats += rep
		floor_repeats += int(floors[slot])
		print("  %-9s %3d lines, %3d distinct, repeats %5.1f%% (floor %5.1f%%)" % [slot, ids.size(), distinct.size(), 100.0 * rep / maxf(ids.size(), 1), 100.0 * int(floors[slot]) / maxf(ids.size(), 1)])
	print("  roles %s" % str(roles))
	repeat_rate = float(repeats) / maxf(total, 1)
	floor_rate = float(floor_repeats) / maxf(total, 1)
	print("REPEAT RATE %.1f%% across %d newcomer lines (lowest the pools allow: %.1f%%)" % [repeat_rate * 100.0, total, floor_rate * 100.0])


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var examples := 0
	var count := 60
	for arg in OS.get_cmdline_user_args():
		if str(arg).begins_with("--examples="):
			examples = int(str(arg).trim_prefix("--examples="))
		if str(arg).begins_with("--newcomers="):
			count = int(str(arg).trim_prefix("--newcomers="))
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
	for i in count:
		var person := {
			"id": "n%d" % (i + 1),
			"name": "Person %d" % (i + 1),
			"sex": "f" if i % 2 == 1 else "m",
			"skills": {"labor": rng.randi_range(1, 4), "tech": rng.randi_range(1, 4), "care": rng.randi_range(1, 3), "talk": rng.randi_range(1, 3), "fight": rng.randi_range(1, 3)},
			"traits": [traits[rng.randi() % traits.size()]] if rng.randf() < 0.65 else [],
		}
		game.residents.append(person)
	game.residents.append({"id": "n%d" % (count + 1), "name": "Small One", "child": true, "skills": {}, "traits": []})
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
		# No line twice inside one person (a trait line counts as its own line).
		var own := {}
		for section in Lore.SECTIONS:
			for sentence in _lines_of(str(Lore._entry(key).get(section, {}).get("en", ""))):
				if own.has(sentence):
					bad.append("%s repeats a line inside one backstory: %s" % [key, sentence])
				own[sentence] = true
	_repeat_report(game)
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
	if repeat_rate > floor_rate + 0.02:
		bad.append("repeat rate %.1f%% is above the %.1f%% the pool sizes allow: lines are not spread evenly" % [repeat_rate * 100.0, floor_rate * 100.0])
	if bad.is_empty():
		print("BACKSTORIES OK")
		quit(0)
		return
	for line in bad:
		print("FAIL " + line)
	print("BACKSTORIES FAILED")
	quit(1)
