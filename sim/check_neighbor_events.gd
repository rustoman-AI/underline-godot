extends SceneTree

## Neighbor station events (data/events_neighbors.json): two story beats for each of the five stations nearest
## Coney, shown once a run, only after contact with that station (needs.station), with fun on or off.
## Checks the pack, the copy (EN and RU, «ты», no dashes), the gates in both modes, and that bots meet them.
##   godot --headless --path . -s res://sim/check_neighbor_events.gd

const FILE := "res://data/events_neighbors.json"
const STATIONS := ["riverside", "brickworks", "library", "westfield", "eastwater"]
const StoryChecks = preload("res://sim/story_checks.gd")
const VIA := ["deal", "envoy", "outpost", "border"]
const RECORDS := "user://check_neighbor_events_records.cfg"
const DASHES := ["—", "–"]
const VY := ["вы", "вас", "вам", "ваш", "ваша", "ваше", "ваши", "вашу", "вашего", "вашей", "вашим", "вашими", "ваших", "вами"]

var bad: PackedStringArray = []


func _init() -> void:
	Copy.set_lang("en")
	var catalog := Catalog.new()
	if not catalog.load_all():
		print("NEIGHBOR EVENTS FAIL catalog ", catalog.error)
		quit(1)
		return
	var pack = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	if not (pack is Dictionary):
		print("NEIGHBOR EVENTS FAIL cannot read ", FILE)
		quit(1)
		return
	_check_nearest(catalog)
	_check_shape(catalog, pack)
	_check_copy(catalog, pack)
	_check_story(catalog)
	_check_gates(catalog, pack)
	_check_priority()
	_report_met(catalog, true)
	_report_met(catalog, false)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(RECORDS))
	if not bad.is_empty():
		for line in bad:
			print("  ", line)
		print("NEIGHBOR EVENTS FAIL %d" % bad.size())
		quit(1)
		return
	print("NEIGHBOR EVENTS OK")
	quit(0)


func _game(catalog: Catalog, run_seed: int, fun_on: bool) -> Game:
	var game := Game.new()
	game.records_path = RECORDS
	game.setup(catalog, run_seed, 40, fun_on)
	return game


func _pack_events(catalog: Catalog) -> Array:
	return catalog.events.filter(func(ev): return str(ev.get("id", "")).begins_with("nb_"))


## The five stations are the five nearest Coney by tunnel hops (ties broken by id), not counting Coney.
func _check_nearest(catalog: Catalog) -> void:
	var game := _game(catalog, 1, false)
	var rows: Array = []
	for sid in game.stations:
		if str(sid) == game.capital_id:
			continue
		var hops := int(game._hops(str(sid), game.capital_id))
		if hops >= 0:
			rows.append([hops, str(sid)])
	rows.sort_custom(func(a, b): return a[0] < b[0] or (a[0] == b[0] and a[1] < b[1]))
	var near: Array = rows.slice(0, 5).map(func(r): return r[1])
	var cut := int(rows[4][0]) if rows.size() >= 5 else -1
	for sid in STATIONS:
		var hops := int(game._hops(sid, game.capital_id))
		if hops < 0 or hops > cut:
			bad.append("nearest: %s is %d hops, the fifth nearest is %d" % [sid, hops, cut])
	print("Nearest: ", near, " cut ", cut, " hops")


func _check_shape(catalog: Catalog, pack: Dictionary) -> void:
	var rows: Array = pack.get("events", [])
	if rows.size() != 10:
		bad.append("shape: %d events, want 10" % rows.size())
	var per := {}
	for raw in rows:
		var id := str(raw.get("id", ""))
		if not id.begins_with("nb_"):
			bad.append("shape: %s does not start with nb_" % id)
		var hits: Array = catalog.events.filter(func(ev): return str(ev.get("id", "")) == id)
		if hits.size() != 1:
			bad.append("shape: %s is in the catalog %d times" % [id, hits.size()])
			continue
		var ev: Dictionary = hits[0]
		var needs: Dictionary = ev.get("needs", {})
		if needs.has("fun"):
			bad.append("shape: %s is gated on fun mode" % id)
		var spec: Dictionary = needs.get("station", {})
		var sid := str(spec.get("id", ""))
		if not STATIONS.has(sid):
			bad.append("shape: %s station %s" % [id, sid])
		per[sid] = int(per.get(sid, 0)) + 1
		for via in spec.get("via", []):
			if not VIA.has(str(via)):
				bad.append("shape: %s via %s" % [id, via])
		if ev.get("story_filler", null) != true:
			bad.append("shape: %s is not a story_filler" % id)
		if not Game.story_beat(ev) or Game.needs_forced(ev) or bool(ev.get("major", false)):
			bad.append("shape: %s is not a plain story beat" % id)
		if ev.get("choices", []).size() < 2:
			bad.append("shape: %s has under 2 choices" % id)
		var free: bool = ev.get("choices", []).any(func(c): return (c.get("cost", {}) as Dictionary).is_empty())
		if not free:
			bad.append("shape: %s has no free choice" % id)
		var banner := str(ev.get("banner", ""))
		if banner == "" or not ResourceLoader.exists("res://assets/events/%s.webp" % banner):
			bad.append("shape: %s banner %s missing" % [id, banner])
	for sid in STATIONS:
		if int(per.get(sid, 0)) != 2:
			bad.append("shape: %s has %d events" % [sid, int(per.get(sid, 0))])
	print("Shape: %d events, per station %s" % [rows.size(), per])


func _check_copy(catalog: Catalog, pack: Dictionary) -> void:
	var ru: Dictionary = pack.get("ru", {})
	var game := _game(catalog, 1, true)
	var lines := 0
	for ev in _pack_events(catalog):
		var nodes: Array = [[ev, "title"], [ev, "text"]]
		for choice in ev.get("choices", []):
			nodes.append([choice, "label"])
		for pair in nodes:
			var en := str(pair[0].get(pair[1], ""))
			var want_ru := str(ru.get(en, ""))
			if en == "" or want_ru == "":
				bad.append("copy: %s %s has no EN or RU" % [ev.id, pair[1]])
				continue
			Copy.set_lang("ru")
			var shown_ru := Copy.t(game.line_of(pair[0], pair[1]))
			Copy.set_lang("en")
			var shown_en := game.line_of(pair[0], pair[1])
			if shown_ru != want_ru:
				bad.append("copy: %s %s shows other RU" % [ev.id, pair[1]])
			if shown_en != en:
				bad.append("copy: %s %s shows other EN" % [ev.id, pair[1]])
			for dash in DASHES:
				if en.contains(dash) or want_ru.contains(dash):
					bad.append("copy: %s %s has a dash" % [ev.id, pair[1]])
			for word in _words(want_ru):
				if VY.has(word):
					bad.append("copy: %s %s says %s (cards use ты)" % [ev.id, pair[1], word])
			if want_ru == en:
				bad.append("copy: %s %s RU equals EN" % [ev.id, pair[1]])
			lines += 1
	Copy.set_lang("en")
	print("Copy: %d lines checked in EN and RU" % lines)


func _words(text: String) -> Array:
	var out: Array = []
	var cur := ""
	for ch in text.to_lower():
		if ch.unicode_at(0) >= 0x0430 and ch.unicode_at(0) <= 0x044F or ch == "ё":
			cur += ch
		else:
			if cur != "":
				out.append(cur)
			cur = ""
	if cur != "":
		out.append(cur)
	return out


func _check_story(catalog: Catalog) -> void:
	var checks := StoryChecks.new()
	checks.catalog = catalog
	for ev in _pack_events(catalog):
		bad.append_array(checks.needs_problems(str(ev.id), ev))
		for choice in ev.get("choices", []):
			bad.append_array(checks.effect_problems("%s/%s" % [ev.id, choice.get("id", "")], choice))
	var game := _game(catalog, 1, true)
	for ev in _pack_events(catalog):
		if game._event_ok(ev):
			bad.append("story: %s can enter the random pool" % ev.id)
	print("Story: needs and effects validated")


## Closed before contact, open after the listed contact and only that, the same with fun on and off, once a run.
func _check_gates(catalog: Catalog, pack: Dictionary) -> void:
	var opened := 0
	for ev in _pack_events(catalog):
		var spec: Dictionary = ev.needs.station
		var sid := str(spec.id)
		for via in VIA:
			var game := _game(catalog, 3, true)
			var off := _game(catalog, 3, false)
			if game.needs_window(ev) >= 0:
				bad.append("gate: %s open before any contact" % ev.id)
				break
			if not _touch(game, sid, via) or not _touch(off, sid, via):
				bad.append("gate: cannot set %s %s" % [sid, via])
				continue
			var listed: bool = (spec.via as Array).has(via)
			var open := game.needs_window(ev) >= 0
			if open != listed:
				bad.append("gate: %s after %s is %s" % [ev.id, via, "open" if open else "closed"])
			if (off.needs_window(ev) >= 0) != open:
				bad.append("gate: %s after %s differs with fun off" % [ev.id, via])
			if open:
				opened += 1
				game.events_seen[str(ev.id)] = true
				if game.needs_window(ev) >= 0:
					bad.append("gate: %s open again after it was seen" % ev.id)
	print("Gates: %d contact routes open their event, none before contact, same with fun off" % opened)


## A main story beat open in the same week wins the slot; the neighbor event fills the next free week.
func _check_priority() -> void:
	var cat := Catalog.new()
	cat.load_all()
	var game := _game(cat, 5, false)
	var filler: Dictionary = {}
	for ev in cat.events:
		if str(ev.get("id", "")) == "nb_garden_cuttings":
			filler = ev
	var main := {"id": "tmp_main_beat", "title": "Main", "text": "Main", "major": false, "weight": 1, "cooldown": 99,
		"needs": {"week": [1, 40]}, "choices": [{"id": "a", "label": "A"}, {"id": "b", "label": "B"}]}
	cat.events = [filler, main]
	_touch(game, "riverside", "deal")
	var drawn: Array = []
	for _round in 2:
		game.pending.clear()
		game.week_event_ids = {}
		game._offer_story_event()
		var ids: Array = game.pending.map(func(e): return str(e.get("id", "")))
		drawn.append(",".join(ids))
		for id in ids:
			game.events_seen[id] = true
	if drawn != ["tmp_main_beat", "nb_garden_cuttings"]:
		bad.append("priority: drew %s, want the main beat first, then the neighbor event" % str(drawn))
	print("Priority: ", drawn)


## Puts the run in the given contact with a station: a deal, raised sympathy, the station held, or the
## station left neutral with a held neighbor.
func _touch(game: Game, sid: String, via: String) -> bool:
	var row: Dictionary = game.stations[sid]
	match via:
		"deal":
			row["deals"] = 1
		"envoy":
			row["sympathy"] = 6
		"outpost":
			row["owner"] = game.player
		"border":
			if str(row.owner) == game.player:
				row["owner"] = "neutral"
			var next: Array = game._neighbors(sid).filter(func(n): return str(n) != sid)
			if next.is_empty():
				return false
			game.stations[str(next[0])]["owner"] = game.player
	return true


func _run(catalog: Catalog, run_seed: int, profile: String, fun_on: bool) -> Game:
	var bot := Bot.new()
	bot.profile = profile
	var game := _game(catalog, run_seed, fun_on)
	game.audit = profile == "expander"
	game.raid_share_profile = profile
	var guard := 0
	while game.over == "" and guard < 42:
		guard += 1
		bot._act(game)
		game.end_week()
	return game


## Which neighbor events the bots meet in one mode. Informational; a pack nobody meets is a failure.
func _report_met(catalog: Catalog, fun_on: bool) -> void:
	var seen := {}
	for profile in ["careful", "expander", "follower"]:
		for run_seed in [1, 2, 3, 4, 5, 6]:
			var game := _run(catalog, run_seed, profile, fun_on)
			for id in game.events_seen:
				if str(id).begins_with("nb_"):
					seen[str(id)] = int(seen.get(str(id), 0)) + 1
	var keys := seen.keys()
	keys.sort()
	var mode := "on" if fun_on else "off"
	print("Fun %s, 18 bot runs: " % mode, ", ".join(keys.map(func(k): return "%s x%d" % [k, seen[k]])))
	if seen.is_empty():
		bad.append("fun %s: no bot run met any neighbor event" % mode)
