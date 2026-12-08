class_name Achievements
extends RefCounted

## Achievements from data/achievements.json, saved per player profile in achievements.cfg beside the settings
## file (user://, the same per-user folder as lore.cfg and records.cfg). The module only reads the game: earned() never changes a run,
## its RNG or its saved state, so the state hashes do not move.
##
## Steamworks later is one adapter: set `backend` to an object with `unlock(api_name: String)` (and optionally
## `set_stat(api_name: String, value: int)`). Every unlock here calls it, and sync_backend() replays the ones
## already earned on this profile, so a player who unlocked them before Steam keeps them.

const DATA := "res://data/achievements.json"
const SECTION := "unlocked"
const PROGRESS := "progress"

## Empty: achievements.cfg beside the settings file, so a run that points Settings at its own folder keeps its
## unlocks there too. Tests may set a file of their own.
static var path := ""
## Shot runs and previews: evaluate and show, write nothing.
static var dry := false
## Store adapter (Steamworks). null keeps everything local.
static var backend: Object = null
## The UI's toast. Called with the id of each new unlock.
static var on_unlock: Callable

static var _defs: Array = []
static var _ui := {}
static var _loaded_path := ""
static var _unlocked := {}
static var _radio := {}
static var _visited := false
static var _dirty := false


static func defs() -> Array:
	_load_defs()
	return _defs


static func def(id: String) -> Dictionary:
	for row in defs():
		if str(row.id) == id:
			return row
	return {}


static func ids() -> PackedStringArray:
	var out: PackedStringArray = []
	for row in defs():
		out.append(str(row.id))
	return out


## A chrome string ("menu", "title", "count", ...) in the current language.
static func ui(key: String) -> String:
	_load_defs()
	return _pick(_ui.get(key, {}), key)


static func title(id: String) -> String:
	return _pick(def(id).get("title", {}), id)


static func text(id: String) -> String:
	return _pick(def(id).get("text", {}), "")


static func is_hidden(id: String) -> bool:
	return bool(def(id).get("hidden", false))


static func steam_name(id: String) -> String:
	return str(def(id).get("steam_api", "ACH_" + id.to_upper()))


static func is_unlocked(id: String) -> bool:
	_load_profile()
	return _unlocked.has(id)


## Unix time of the unlock, 0 when locked.
static func unlocked_at(id: String) -> int:
	_load_profile()
	return int(_unlocked.get(id, 0))


static func unlocked_count() -> int:
	_load_profile()
	var n := 0
	for id in ids():
		if _unlocked.has(id):
			n += 1
	return n


## [have, goal] for achievements with a counter, [] for the rest.
static func progress(id: String, game = null) -> Array:
	_load_profile()
	match id:
		"radio_30":
			return [mini(_radio.size(), 30), 30]
		"all_backstories":
			return [Lore.read_total(), Lore.total()]
		"five_stations":
			return [mini(game.owned_count(), 5), 5] if game != null else []
		"pop_40":
			return [mini(game.residents.size(), 40), 40] if game != null else []
	return []


## Every achievement the game and this profile satisfy right now. Pure: reads only.
static func earned(game) -> PackedStringArray:
	_load_profile()
	var out: PackedStringArray = []
	if Lore.read_total() >= 1:
		out.append("first_page")
	if Lore.total() > 0 and Lore.read_total() >= Lore.total():
		out.append("all_backstories")
	if _radio.size() >= 30:
		out.append("radio_30")
	if _visited:
		out.append("first_visit")
	if game == null:
		return out
	for row in game.journal:
		if str(row.get("kind", "")) == "built":
			out.append("first_room")
			break
	var held := int(game.owned_count())
	if held >= 2:
		out.append("first_outpost")
	if held >= 5:
		out.append("five_stations")
	var alive := str(game.over) == "" or str(game.over) == "time" or Game.STORY_ENDINGS.has(str(game.over))
	if alive:
		for season in game.seasons:
			var sid := str(season.get("id", ""))
			if ["flood", "cold", "cough"].has(sid) and int(game.week) >= int(season.week) + int(season.weeks):
				out.append("survive_" + sid)
	var ending := str(game.ending_id())
	if ending == "winter":
		out.append("win_winter")
		if int(game.stats.get("dis_max", 100)) <= 50:
			out.append("steady_hands")
	for story in ["open_door", "exodus", "order"]:
		if ending == story:
			out.append("win_" + story)
	var passed := int(game.stats.get("check_white_success", 0)) + int(game.stats.get("check_red_success", 0))
	if passed >= 1:
		out.append("first_check")
	if int(game.stats.get("check_red_success", 0)) >= 1:
		out.append("long_odds")
	if not game.audience_deals.is_empty():
		out.append("first_deal")
	var own_law := ""
	if game.catalog != null and game.catalog.factions.has(game.player):
		own_law = str(game.catalog.factions[game.player].get("law", ""))
	for law in game.laws_on:
		if bool(game.laws_on[law]) and str(law) != own_law and str(law) != "":
			out.append("first_law")
			break
	if game.residents.size() >= 40:
		out.append("pop_40")
	return out


## Unlocks what earned() finds and has not been unlocked yet. Returns the new ids, in data order.
static func observe(game) -> PackedStringArray:
	if game != null:
		for row in game.journal:
			if str(row.get("kind", "")) == "radio":
				_note_radio_id(str(row.get("id", "")), false)
	var got := earned(game)
	var fresh: PackedStringArray = []
	for id in ids():
		if got.has(id) and not is_unlocked(id):
			fresh.append(id)
	for id in fresh:
		_unlock_one(id)
	if not fresh.is_empty() or _dirty:
		_save()
	for id in fresh:
		_tell(id)
	return fresh


## A radio item played. Counted per profile, across runs.
static func note_radio(id: String) -> void:
	_note_radio_id(id, true)


## The player opened a visit to a station on the map.
static func note_visit() -> void:
	_load_profile()
	if _visited:
		return
	_visited = true
	_dirty = true
	if not is_unlocked("first_visit"):
		_unlock_one("first_visit")
		_save()
		_tell("first_visit")
	else:
		_save()


## Direct unlock for an id. False when unknown or already open.
static func unlock(id: String) -> bool:
	if def(id).is_empty() or is_unlocked(id):
		return false
	_unlock_one(id)
	_save()
	_tell(id)
	return true


## Replays every unlock on this profile to the backend (call once after the store adapter starts).
static func sync_backend() -> void:
	if backend == null:
		return
	for id in ids():
		if is_unlocked(id) and backend.has_method("unlock"):
			backend.unlock(steam_name(id))
	if backend.has_method("set_stat"):
		backend.set_stat("STAT_RADIO_HEARD", _radio.size())


## Forget the cached profile (after `path` changes, or in tests).
static func refresh_profile() -> void:
	_loaded_path = ""
	_load_profile()


static func _note_radio_id(id: String, save_now: bool) -> void:
	if id == "":
		return
	_load_profile()
	if _radio.has(id):
		return
	_radio[id] = true
	_dirty = true
	if backend != null and backend.has_method("set_stat"):
		backend.set_stat("STAT_RADIO_HEARD", _radio.size())
	if save_now:
		if _radio.size() >= 30 and not is_unlocked("radio_30"):
			_unlock_one("radio_30")
			_save()
			_tell("radio_30")
		else:
			_save()


static func _unlock_one(id: String) -> void:
	_load_profile()
	_unlocked[id] = int(Time.get_unix_time_from_system())
	_dirty = true
	if backend != null and backend.has_method("unlock"):
		backend.unlock(steam_name(id))


static func _tell(id: String) -> void:
	if on_unlock.is_valid():
		on_unlock.call(id)


static func _load_defs() -> void:
	if not _defs.is_empty():
		return
	var f := FileAccess.open(DATA, FileAccess.READ)
	if f == null:
		return
	var data = JSON.parse_string(f.get_as_text())
	if not data is Dictionary:
		return
	_defs = data.get("achievements", [])
	_ui = data.get("ui", {})


static func _pick(pack, fallback: String) -> String:
	if pack is Dictionary:
		var lang := "ru" if Copy.ru() else "en"
		if str(pack.get(lang, "")) != "":
			return str(pack[lang])
		return str(pack.get("en", fallback))
	return fallback


static func file() -> String:
	if path != "":
		return path
	return Settings.path.get_base_dir().path_join("achievements.cfg")


static func _load_profile() -> void:
	if _loaded_path == file():
		return
	_loaded_path = file()
	_unlocked = {}
	_radio = {}
	_visited = false
	_dirty = false
	var cfg := ConfigFile.new()
	if cfg.load(_loaded_path) != OK:
		return
	if cfg.has_section(SECTION):
		for key in cfg.get_section_keys(SECTION):
			_unlocked[str(key)] = int(cfg.get_value(SECTION, key, 0))
	for id in cfg.get_value(PROGRESS, "radio", PackedStringArray()):
		_radio[str(id)] = true
	_visited = bool(cfg.get_value(PROGRESS, "visited", false))


static func _save() -> void:
	_dirty = false
	if dry:
		return
	var cfg := ConfigFile.new()
	for id in _unlocked:
		cfg.set_value(SECTION, str(id), int(_unlocked[id]))
	var heard: PackedStringArray = []
	for id in _radio:
		heard.append(str(id))
	heard.sort()
	cfg.set_value(PROGRESS, "radio", heard)
	cfg.set_value(PROGRESS, "visited", _visited)
	var target := file()
	var dir := target.get_base_dir()
	if dir != "" and not DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(dir)):
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	cfg.save(target)
