class_name Lore
extends RefCounted

## Resident backstories from data/backstories.json. Read marks live in user://lore.cfg so they carry across saves.

const DATA := "res://data/backstories.json"
## Parts for newcomers (generated residents): role lines, general lines, trait lines.
const PARTS := "res://data/backstory_parts.json"
const ROLE_ORDER := ["labor", "tech", "care", "talk", "fight"]
const PROGRESS := "user://lore.cfg"
const SECTIONS := ["nostalgia", "regret", "pride", "other", "anecdote"]
const TITLES := {
	"nostalgia": "Nostalgia",
	"regret": "Regret",
	"pride": "Pride",
	"other": "Other",
	"anecdote": "Anecdote",
}

static var entries := {}
static var read := {}
static var loaded := false
## Shot runs read pages without touching the player's progress file.
static var dry := false
## Newcomer backstories built from PARTS, keyed "gen/<id>/<name>" so a new game's n3 is not the last game's n3.
## Display only: nothing is written to the game state or the save.
static var generated := {}
static var generated_combos := {}
static var parts := {}


static func load_all() -> void:
	if loaded:
		return
	loaded = true
	var f := FileAccess.open(DATA, FileAccess.READ)
	if f != null:
		var data = JSON.parse_string(f.get_as_text())
		if data is Dictionary and data.get("people", null) is Dictionary:
			entries = data.people
	var cfg := ConfigFile.new()
	if cfg.load(PROGRESS) == OK and cfg.has_section("read"):
		for key in cfg.get_section_keys("read"):
			read[key] = true


static func has(id: String) -> bool:
	load_all()
	return entries.has(id) or generated.has(id)


static func sections(id: String) -> Array:
	load_all()
	var out: Array = []
	var entry: Dictionary = _entry(id)
	for section in SECTIONS:
		if entry.has(section):
			out.append(section)
	return out


static func text(id: String, section: String) -> String:
	load_all()
	var pack = _entry(id).get(section, "")
	if pack is Dictionary:
		var lang := "ru" if Copy.ru() else "en"
		if str(pack.get(lang, "")) != "":
			return str(pack[lang])
		return str(pack.get("en", ""))
	return str(pack)


static func is_read(id: String, section: String) -> bool:
	load_all()
	return read.has(_key(id, section))


static func mark(id: String, section: String) -> void:
	load_all()
	if not _entry(id).has(section) or is_read(id, section):
		return
	read[_key(id, section)] = true
	if dry:
		return
	var cfg := ConfigFile.new()
	for key in read:
		cfg.set_value("read", str(key), true)
	cfg.save(PROGRESS)


static func read_count(id: String) -> int:
	var n := 0
	for section in sections(id):
		if is_read(id, section):
			n += 1
	return n


static func total() -> int:
	load_all()
	var n := 0
	for id in entries:
		n += sections(str(id)).size()
	return n


static func read_total() -> int:
	load_all()
	var n := 0
	for id in entries:
		n += read_count(str(id))
	return n


static func _key(id: String, section: String) -> String:
	return "%s/%s" % [id, section]


static func _entry(id: String) -> Dictionary:
	if entries.has(id):
		return entries[id]
	return generated.get(id, {})


## The backstory key for a person: their own authored entry (cast or core resident), else a generated one for an
## adult newcomer, else "" when they have none. Newcomers are built in id order, so two never share a set of lines.
static func key_for(game, person: Dictionary) -> String:
	load_all()
	var own := str(game.cast_id_of(person))
	if entries.has(own):
		return own
	if not _is_newcomer(person):
		return ""
	var key := _gen_key(person)
	if not generated.has(key):
		_generate_newcomers(game)
	return key if generated.has(key) else ""


static func _is_newcomer(person: Dictionary) -> bool:
	var id := str(person.get("id", ""))
	return id.begins_with("n") and id.substr(1).is_valid_int() and not bool(person.get("child", false))


static func _gen_key(person: Dictionary) -> String:
	return "gen/%s/%s" % [str(person.get("id", "")), str(person.get("name", ""))]


static func _generate_newcomers(game) -> void:
	if parts.is_empty():
		var f := FileAccess.open(PARTS, FileAccess.READ)
		if f == null:
			return
		var data = JSON.parse_string(f.get_as_text())
		if not data is Dictionary:
			return
		parts = data
	var rows: Array = []
	# Line use counts come from this game's newcomers only, so a reload rebuilds the same lines.
	var usage := {}
	for person in game.residents:
		if not _is_newcomer(person):
			continue
		var key := _gen_key(person)
		if generated.has(key):
			_count_use(usage, generated[key].get("_picks", {}))
		else:
			rows.append(person)
	rows.sort_custom(func(a, b): return int(str(a.id).substr(1)) < int(str(b.id).substr(1)))
	for person in rows:
		var entry := _build(person, str(game.sex_of(person)), usage)
		generated[_gen_key(person)] = entry
		_count_use(usage, entry.get("_picks", {}))


static func _count_use(usage: Dictionary, picks: Dictionary) -> void:
	for slot in picks:
		usage[str(picks[slot])] = int(usage.get(str(picks[slot]), 0)) + 1


## One line per section (nostalgia and pride from the role's lines, the rest from role and shared lines). Each slot takes
## the line this game's newcomers have used least, ties broken by a hash of id and name, so lines spread out before any
## repeats; then the set is stepped until no earlier newcomer has the same one. A trait adds one of its lines to Other.
## "_picks" records the chosen line ids for the use counts; it is not shown.
static func _build(person: Dictionary, sex: String, usage: Dictionary = {}) -> Dictionary:
	var role := _role(person)
	var pools := {}
	var ids := {}
	var sizes: Array = []
	for section in SECTIONS:
		var pool: Array = []
		var pool_ids: Array = []
		var own: Array = parts.get("roles", {}).get(role, {}).get(section, [])
		pool.append_array(own)
		for i in own.size():
			pool_ids.append("%s/%s/%d" % [role, section, i])
		# Nostalgia and pride always speak from the role; the rest also draw on the shared lines.
		if pool.is_empty() or not section in ["nostalgia", "pride"]:
			var shared: Array = parts.get("general", {}).get(section, [])
			pool.append_array(shared)
			for i in shared.size():
				pool_ids.append("general/%s/%d" % [section, i])
		pools[section] = pool
		ids[section] = pool_ids
		sizes.append(maxi(pool.size(), 1))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(_gen_key(person))
	var pick: Array = []
	for k in SECTIONS.size():
		pick.append(_least_used(ids[SECTIONS[k]], usage, rng))
	var combo := role + ":" + ",".join(pick.map(func(v): return str(v)))
	var guard := 0
	while generated_combos.has(combo) and guard < 5000:
		guard += 1
		var i := guard % pick.size()
		pick[i] = (int(pick[i]) + 1) % int(sizes[i])
		combo = role + ":" + ",".join(pick.map(func(v): return str(v)))
	generated_combos[combo] = true
	var entry := {}
	var picks := {}
	for k in SECTIONS.size():
		var section: String = SECTIONS[k]
		var pool: Array = pools[section]
		if pool.is_empty():
			continue
		var line: Dictionary = (pool[int(pick[k])] as Dictionary).duplicate()
		picks[section] = ids[section][int(pick[k])]
		if section == "other":
			for t in person.get("traits", []):
				var extra = parts.get("traits", {}).get(str(t), null)
				# Old files hold one line per trait, new ones a list.
				var choices: Array = extra if extra is Array else ([extra] if extra is Dictionary else [])
				if choices.is_empty():
					continue
				var trait_ids: Array = []
				for i in choices.size():
					trait_ids.append("trait/%s/%d" % [str(t), i])
				var ti := _least_used(trait_ids, usage, rng)
				var add: Dictionary = choices[ti]
				picks["trait"] = trait_ids[ti]
				line = {"en": str(line.get("en", "")) + " " + str(add.get("en", "")), "ru": str(line.get("ru", "")) + " " + str(add.get("ru", ""))}
				break
		line["ru"] = _sexed(str(line.get("ru", "")), sex)
		entry[section] = line
	entry["_picks"] = picks
	return entry


## Index of the least-used id; ties go to a random one from the person's own rng.
static func _least_used(pool_ids: Array, usage: Dictionary, rng: RandomNumberGenerator) -> int:
	if pool_ids.is_empty():
		return 0
	var low := 1 << 30
	var best: Array = []
	for i in pool_ids.size():
		# Shared lines count as half a use more, so a role line goes first and the shared ones are kept for crowded roles.
		var n := int(usage.get(str(pool_ids[i]), 0)) * 2 + (1 if str(pool_ids[i]).begins_with("general/") and not _all_shared(pool_ids) else 0)
		if n < low:
			low = n
			best = [i]
		elif n == low:
			best.append(i)
	return int(best[rng.randi() % best.size()])


static func _all_shared(pool_ids: Array) -> bool:
	for id in pool_ids:
		if not str(id).begins_with("general/"):
			return false
	return true


## The person's best skill. Newcomers roll labour and tech higher than the rest, so ties are common; a tie is broken
## by a hash of id and name rather than always going to labour, which spreads backstories over more role pools.
static func _role(person: Dictionary) -> String:
	var skills: Dictionary = person.get("skills", {})
	var top := -1
	var best: Array = []
	for role in ROLE_ORDER:
		var v := int(skills.get(role, 0))
		if v > top:
			top = v
			best = [role]
		elif v == top:
			best.append(role)
	if best.is_empty():
		return "labor"
	return str(best[absi(hash(_gen_key(person))) % best.size()])


## "[m|f]" in RU text: the first form for a man, the second for a woman.
static func _sexed(text: String, sex: String) -> String:
	var re := RegEx.new()
	re.compile("\\[([^\\]|]*)\\|([^\\]]*)\\]")
	var out := text
	for m in re.search_all(text):
		out = out.replace(m.get_string(0), m.get_string(2) if sex == "f" else m.get_string(1))
	return out

