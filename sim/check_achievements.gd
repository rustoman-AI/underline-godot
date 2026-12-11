extends SceneTree

## Achievements module (sim/achievements.gd, ui/achievements_ui.gd, data/achievements.json):
##   Data     about 20 entries, unique ids and Steam API names, EN and RU title and text, no em or en dashes,
##            RU in the «ты» voice, every id reachable from earned().
##   Pure     earned() and observe() leave the run's exported state byte for byte as it was.
##   Runs     a bot run to week 40 earns the season, winter and first-room ones; each other id is earned by
##            the one field it reads, and not before.
##   Profile  unlocks and the radio count save beside Settings.path, reload from disk, never unlock twice; dry
##            writes nothing; the Steam adapter gets every unlock and sync_backend() replays them.
##   UI       the main menu has the Achievements button, the sheet lists every id (hidden ones covered until
##            unlocked), and an unlock raises the toast.
## Settings, saves and the achievements file go to user://check_achievements, never to the player's own files.
##   godot --headless --path . -s res://sim/check_achievements.gd

const SCRATCH := "user://check_achievements"

var failed := false
var catalog: Catalog


class FakeSteam:
	var unlocked: PackedStringArray = []
	var stats := {}

	func unlock(api_name: String) -> void:
		unlocked.append(api_name)

	func set_stat(api_name: String, value: int) -> void:
		stats[api_name] = value


func _initialize() -> void:
	_run.call_deferred()


func _expect(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	failed = failed or not ok


func _run() -> void:
	_wipe(ProjectSettings.globalize_path(SCRATCH))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SCRATCH))
	Settings.path = SCRATCH.path_join("settings.cfg")
	Settings.loaded = false
	Settings.load_file()
	Settings.intro_seen = true
	Settings.log_consent = "no"
	Settings.howto_hidden = true
	Settings.hints_on = false
	Settings.skip_prologue = true
	SaveGame.root = SCRATCH + "/saves/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SaveGame.root))
	PlaytestLog.dir = SCRATCH.path_join("log")
	Copy.set_lang("en")
	Lore.dry = true
	catalog = Catalog.new()
	_expect(catalog.load_all(), "catalog loads")
	Achievements.path = ""
	Achievements.refresh_profile()
	_expect(Achievements.file() == SCRATCH.path_join("achievements.cfg"), "achievements file sits beside Settings.path")
	_check_data()
	_check_pure()
	_check_run()
	_check_fields()
	_check_profile()
	await _check_ui()
	Achievements.backend = null
	Achievements.on_unlock = Callable()
	Achievements.dry = false
	Lore.dry = false
	_wipe(ProjectSettings.globalize_path(SCRATCH))
	print("ACHIEVEMENTS FAILED" if failed else "ACHIEVEMENTS OK")
	await Sound.drain()
	quit(1 if failed else 0)


func _check_data() -> void:
	var rows := Achievements.defs()
	_expect(rows.size() >= 18 and rows.size() <= 24, "about 20 achievements (%d)" % rows.size())
	var seen := {}
	var api := {}
	var ok_text := true
	var ok_voice := true
	var dash := false
	for row in rows:
		var id := str(row.get("id", ""))
		seen[id] = int(seen.get(id, 0)) + 1
		api[str(row.get("steam_api", ""))] = true
		for key in ["title", "text"]:
			var pack: Dictionary = row.get(key, {})
			if str(pack.get("en", "")) == "" or str(pack.get("ru", "")) == "":
				ok_text = false
				print("  missing %s %s" % [id, key])
			for lang in ["en", "ru"]:
				var line := str(pack.get(lang, ""))
				if line.contains("—") or line.contains("–"):
					dash = true
					print("  dash %s %s %s" % [id, key, lang])
			if _uses_vy(str(pack.get("ru", ""))):
				ok_voice = false
				print("  vy %s %s" % [id, key])
	for key in ["menu", "title", "unlocked_toast", "count", "hidden_title", "hidden_text", "locked", "unlocked_on", "progress"]:
		Copy.set_lang("en")
		var en := Achievements.ui(key)
		Copy.set_lang("ru")
		var ru := Achievements.ui(key)
		Copy.set_lang("en")
		if en == "" or ru == "" or en == ru or en == key:
			ok_text = false
			print("  ui %s" % key)
		if _uses_vy(ru) or ru.contains("—") or en.contains("—"):
			ok_voice = false
	var unique := true
	for id in seen:
		if int(seen[id]) != 1 or str(id) == "":
			unique = false
	_expect(unique, "ids unique")
	_expect(api.size() == rows.size() and not api.has(""), "Steam API names unique")
	_expect(ok_text, "every title and text in EN and RU")
	_expect(not dash, "no em or en dashes")
	_expect(ok_voice, "RU card voice is «ты»")
	var src := FileAccess.get_file_as_string("res://sim/achievements.gd")
	var wired := true
	for id in Achievements.ids():
		if not src.contains("\"%s\"" % id) and not src.contains("\"win_\" + story") and not src.contains("\"survive_\" + sid"):
			wired = false
	for id in ["survive_flood", "survive_cold", "survive_cough", "win_open_door", "win_exodus", "win_order"]:
		if not Achievements.ids().has(id):
			wired = false
	_expect(wired, "every id has a rule in earned()")


func _uses_vy(line: String) -> bool:
	var words := line.to_lower().replace(",", " ").replace(".", " ").replace("«", " ").replace("»", " ").split(" ", false)
	for w in words:
		if ["вы", "вас", "вам", "ваш", "ваша", "ваше", "ваши", "вами"].has(w):
			return true
	return false


func _new_game(run_seed: int) -> Game:
	var game := Game.new()
	game.records_path = SCRATCH.path_join("records_%d.cfg" % run_seed)
	game.setup(catalog, run_seed, 40)
	return game


func _check_pure() -> void:
	Achievements.dry = true
	Achievements.path = SCRATCH.path_join("pure.cfg")
	Achievements.refresh_profile()
	var game := _new_game(3)
	var bot := Bot.new()
	for _w in 12:
		bot._act(game)
		game.end_week()
	var before := var_to_bytes(game.export_state())
	var rng_before := [game.rng.state, game.check_rng.state, game.crunch_rng.state]
	Achievements.earned(game)
	Achievements.observe(game)
	Achievements.progress("five_stations", game)
	_expect(var_to_bytes(game.export_state()) == before, "earned() and observe() leave the exported state as it was")
	_expect([game.rng.state, game.check_rng.state, game.crunch_rng.state] == rng_before, "no RNG stream moves")
	_expect(not FileAccess.file_exists(Achievements.file()), "dry writes nothing")
	Achievements.dry = false


func _check_run() -> void:
	Achievements.path = SCRATCH.path_join("run.cfg")
	Achievements.refresh_profile()
	var game: Game = null
	var bot := Bot.new()
	bot.profile = "careful"
	for run_seed in range(1, 9):
		game = _new_game(run_seed)
		var mid: PackedStringArray = []
		while game.over == "":
			bot._act(game)
			game.end_week()
			Achievements.observe(game)
			if game.week == 9:
				mid = Achievements.earned(game)
		if game.over == "time":
			print("  winter run seed %d" % run_seed)
			_expect(not mid.has("survive_flood") and not mid.has("win_winter"), "nothing seasonal before the flood")
			break
	_expect(game != null and game.over == "time", "a careful bot run reaches week 40")
	var got := Achievements.earned(game)
	for id in ["first_room", "survive_flood", "survive_cold", "survive_cough", "win_winter"]:
		_expect(got.has(id) and Achievements.is_unlocked(id), "run unlocks %s" % id)
	_expect(got.has("steady_hands") == (int(game.stats.get("dis_max", 100)) <= 50), "steady_hands follows dis_max")
	_expect(not got.has("win_open_door") and not got.has("win_exodus") and not got.has("win_order"), "winter is not a story ending")


func _check_fields() -> void:
	Achievements.path = SCRATCH.path_join("fields.cfg")
	Achievements.refresh_profile()
	var base := _new_game(5)
	var start := Achievements.earned(base)
	var game_only := ["first_room", "first_outpost", "five_stations", "survive_flood", "survive_cold", "survive_cough",
		"win_winter", "win_open_door", "win_exodus", "win_order", "steady_hands", "first_check", "long_odds",
		"first_deal", "first_law", "pop_40"]
	var clean := true
	for id in game_only:
		if start.has(id):
			clean = false
			print("  week 1 already has %s" % id)
	_expect(clean, "a new game earns none of the run achievements")
	var cases := {
		"first_outpost": func(g: Game) -> void: _take(g, 1),
		"five_stations": func(g: Game) -> void: _take(g, 4),
		"win_open_door": func(g: Game) -> void: g.over = "open_door",
		"win_exodus": func(g: Game) -> void: g.over = "exodus",
		"win_order": func(g: Game) -> void: g.over = "order",
		"first_check": func(g: Game) -> void: g.stats["check_white_success"] = 1,
		"long_odds": func(g: Game) -> void: g.stats["check_red_success"] = 1,
		"first_deal": func(g: Game) -> void: g.audience_deals["depot"] = g.week,
		"first_law": func(g: Game) -> void: g.laws_on[_other_law(g)] = true,
		"pop_40": func(g: Game) -> void: _crowd(g, 40),
		"first_room": func(g: Game) -> void: g.journal.append({"kind": "built", "type": "workshop", "week": g.week}),
	}
	for id in cases:
		var g := _new_game(5)
		(cases[id] as Callable).call(g)
		var got := Achievements.earned(g)
		_expect(got.has(id), "%s earned by its field" % id)
	var g2 := _new_game(5)
	g2.over = "revolt"
	g2.week = 34
	_expect(not Achievements.earned(g2).has("survive_cough"), "a run lost to revolt does not count a season survived")
	var g3 := _new_game(5)
	g3.stats["check_white_success"] = 1
	_expect(not Achievements.earned(g3).has("long_odds"), "a white check is not long odds")
	var g4 := _new_game(5)
	g4.laws_on[str(catalog.factions[g4.player].get("law", ""))] = true
	_expect(not Achievements.earned(g4).has("first_law"), "the station's own starting law is not a new law")


func _take(g: Game, n: int) -> void:
	var left := n
	for sid in g.stations:
		if left <= 0:
			break
		if str(g.stations[sid].owner) != g.player:
			g.stations[sid].owner = g.player
			left -= 1


func _other_law(g: Game) -> String:
	var own := str(catalog.factions[g.player].get("law", ""))
	for id in catalog.laws:
		if str(id) != own:
			return str(id)
	return "curfew"


func _crowd(g: Game, n: int) -> void:
	var proto: Dictionary = g.residents[0]
	while g.residents.size() < n:
		var copy := proto.duplicate(true)
		copy.id = "crowd_%d" % g.residents.size()
		g.residents.append(copy)


func _check_profile() -> void:
	Achievements.path = SCRATCH.path_join("profile.cfg")
	Achievements.refresh_profile()
	var fake := FakeSteam.new()
	Achievements.backend = fake
	var told: PackedStringArray = []
	Achievements.on_unlock = func(id: String) -> void: told.append(id)
	var g := _new_game(6)
	g.over = "exodus"
	var fresh := Achievements.observe(g)
	_expect(fresh.has("win_exodus") and told.has("win_exodus"), "observe unlocks and tells the UI")
	_expect(fake.unlocked.has("ACH_WIN_EXODUS"), "the store adapter gets the unlock")
	_expect(Achievements.observe(g).is_empty(), "a second look unlocks nothing twice")
	for i in 29:
		Achievements.note_radio("radio_test_%02d" % i)
	Achievements.note_radio("radio_test_00")
	_expect(not Achievements.is_unlocked("radio_30"), "29 bulletins and a repeat are not 30")
	Achievements.note_radio("radio_test_29")
	_expect(Achievements.is_unlocked("radio_30") and told.has("radio_30"), "the 30th different bulletin unlocks radio_30")
	_expect(int(fake.stats.get("STAT_RADIO_HEARD", 0)) == 30, "radio count goes to the store stat")
	Achievements.note_visit()
	_expect(Achievements.is_unlocked("first_visit"), "a visit unlocks first_visit")
	var when := Achievements.unlocked_at("win_exodus")
	Achievements.refresh_profile()
	_expect(Achievements.is_unlocked("win_exodus") and Achievements.unlocked_at("win_exodus") == when, "unlocks reload from disk with their time")
	_expect(Achievements.progress("radio_30") == [30, 30], "radio count reloads from disk")
	_expect(Achievements.unlocked_count() == 3, "three unlocked on this profile (%d)" % Achievements.unlocked_count())
	var replay := FakeSteam.new()
	Achievements.backend = replay
	Achievements.sync_backend()
	_expect(replay.unlocked.size() == 3 and replay.unlocked.has("ACH_RADIO_30"), "sync_backend replays every unlock")
	Achievements.backend = null
	Achievements.path = SCRATCH.path_join("lore.cfg")
	Achievements.refresh_profile()
	var saved := Lore.read.duplicate()
	Lore.read.clear()
	_expect(not Achievements.earned(null).has("first_page"), "no page read, no first_page")
	for id in Lore.entries:
		for section in Lore.sections(str(id)):
			Lore.mark(str(id), section)
	var lore := Achievements.earned(null)
	_expect(lore.has("first_page") and lore.has("all_backstories"), "reading every page earns both story achievements")
	Lore.read = saved
	Achievements.on_unlock = Callable()


func _check_ui() -> void:
	Achievements.path = ""
	Achievements.refresh_profile()
	var st = load("res://ui/station.tscn").instantiate()
	st.shot_mode = true
	root.add_child(st)
	await process_frame
	await process_frame
	st._close_card()
	st.shot_mode = false
	_expect(Achievements.on_unlock.is_valid(), "the station listens for unlocks")
	st._show_main_menu()
	await process_frame
	var button: Button = null
	for b in st.menu_root.find_children("*", "Button", true, false):
		if (b as Button).text == Achievements.ui("menu"):
			button = b
	_expect(button != null, "main menu has the Achievements button")
	if button != null:
		button.pressed.emit()
	await process_frame
	_expect(st.menu_achievements.visible and st._sheet_open(), "the button opens the Achievements sheet")
	var rows: Array = st.achievements_body.find_children("Ach_*", "PanelContainer", true, false)
	_expect(rows.size() == Achievements.ids().size(), "the sheet lists every achievement (%d)" % rows.size())
	var covered := true
	for row in rows:
		var id := str(row.get_meta("achievement", ""))
		var text := _texts(row)
		if Achievements.is_hidden(id) and not Achievements.is_unlocked(id) and text.contains(Achievements.title(id)):
			covered = false
	_expect(covered, "hidden achievements stay covered until unlocked")
	Copy.set_lang("ru")
	st._open_achievements()
	await process_frame
	_expect(_texts(st.achievements_body).contains("Достижения"), "the sheet reads in Russian")
	Copy.set_lang("en")
	st._menu_back()
	await process_frame
	_expect(not st.menu_achievements.visible, "Back closes the sheet")
	_expect(Achievements.unlock("first_check"), "a direct unlock of a locked id returns true")
	await process_frame
	var toast: Control = st.get_node_or_null("AchievementToast")
	_expect(toast != null and toast.visible and _texts(toast).contains(Achievements.title("first_check")), "an unlock shows the toast")
	st.free()
	ArtPack.release_runtime_caches()
	for _frame in 6:
		await process_frame


func _texts(node: Node) -> String:
	var out := ""
	for l in node.find_children("*", "Label", true, false):
		out += (l as Label).text + "\n"
	return out


func _wipe(path: String) -> void:
	if not DirAccess.dir_exists_absolute(path):
		return
	for f in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(f))
	for d in DirAccess.get_directories_at(path):
		_wipe(path.path_join(d))
	DirAccess.remove_absolute(path)
