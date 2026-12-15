class_name Radio
extends RefCounted

## Underground cable radio. Items are the "radio" lines in data/vo, drawn from a bag so none repeats until all
## have played. Under threat the draw leans toward anxious items, in calm weeks toward light and positive ones.

const NO_TRANSCRIPT := "A bulletin crackles down the cable."
const CALM_MOODS := ["light", "positive", "funny"]
## Moods that count as important: a missed popup of this kind still lands in the Journal.
const IMPORTANT_MOODS := ["anxious"]

static var bag: Array = []
static var rng := RandomNumberGenerator.new()
static var seeded := false


## `threat` runs 0 (calm) to 1 (station in trouble).
static func next(threat := 0.0) -> Dictionary:
	if not seeded:
		seeded = true
		rng.randomize()
	var items := Voice.of_type("radio")
	if items.is_empty():
		return {}
	if bag.is_empty():
		for item in items:
			bag.append(str(item.id))
	var weights: Array = []
	var total := 0.0
	for id in bag:
		var w := _weight(Voice.line(str(id)), clampf(threat, 0.0, 1.0))
		weights.append(w)
		total += w
	var roll := rng.randf() * total
	var pick := bag.size() - 1
	for i in bag.size():
		roll -= float(weights[i])
		if roll <= 0.0:
			pick = i
			break
	var id := str(bag[pick])
	bag.remove_at(pick)
	return Voice.line(id)


## Live radio: an item this game has not logged yet (the Journal is the record), leaning on threat like next().
## {} once every item has been heard.
static func next_unheard(threat: float, heard: Dictionary) -> Dictionary:
	if not seeded:
		seeded = true
		rng.randomize()
	var left: Array = []
	var total := 0.0
	for item in Voice.of_type("radio"):
		if heard.has(str(item.id)):
			continue
		left.append(item)
		total += _weight(item, clampf(threat, 0.0, 1.0))
	if left.is_empty():
		return {}
	var roll := rng.randf() * total
	for item in left:
		roll -= _weight(item, clampf(threat, 0.0, 1.0))
		if roll <= 0.0:
			return item
	return left[left.size() - 1]


## Weeks between news bulletins (data/vo/radio_news.json).
const NEWS_GAP := 3


## The bulletin due now, or {}: at most one every NEWS_GAP weeks, never one that the game's state contradicts,
## and none twice until all that fit have been heard. The Journal is the record.
static func news(game) -> Dictionary:
	var heard := {}
	for row in game.journal:
		if str(row.get("kind", "")) == "radio" and str(row.get("id", "")).begins_with("news_"):
			heard[str(row.id)] = true
			if game.week - int(row.get("week", 0)) < NEWS_GAP:
				return {}
	var fit: Array = Voice.of_type("radio_news").filter(func(item): return news_fits(game, item))
	var fresh: Array = fit.filter(func(item): return not heard.has(str(item.id)))
	if not fresh.is_empty():
		fit = fresh
	if fit.is_empty():
		return {}
	if not seeded:
		seeded = true
		rng.randomize()
	return fit[rng.randi_range(0, fit.size() - 1)]


static func news_fits(game, item: Dictionary) -> bool:
	if item.has("unless_station") and game.station_dealt(item.unless_station):
		return false
	return not (bool(item.get("unless_floor_met", false)) and game.floor_met)


static func important(item: Dictionary) -> bool:
	return IMPORTANT_MOODS.has(str(item.get("mood", "")))


static func _weight(item: Dictionary, threat: float) -> float:
	var mood := str(item.get("mood", "neutral"))
	if mood == "anxious":
		return 1.0 + 4.0 * threat
	if CALM_MOODS.has(mood):
		return 1.0 + 2.0 * (1.0 - threat)
	return 1.5


## Journal rows from before the data/vo move hold bare ids such as "flood_watch".
static func by_id(id: String) -> Dictionary:
	var item := Voice.line(id)
	if item.is_empty():
		item = Voice.line("radio_" + id)
	return item


static func text(item: Dictionary) -> String:
	var out := Voice.text(item)
	if out == "":
		return Copy.t(NO_TRANSCRIPT)
	return out
