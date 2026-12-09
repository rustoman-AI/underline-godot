extends SceneTree

## Run order gate: a run's outcome and saved state depend only on its seed and its choices, never on runs played
## before it in the same app session (New game without restarting) or on the process it runs in.
## Seeds 1-10, careful with fun off and expander with fun on: in order, then in reverse in the same process (one shared
## catalog, as the station keeps one), then each seed in its own child process. Every seed must end the same way
## with the same full export_state hash (MD5 of the JSON, all RNG streams included) in all three.
## RunReset.new_game() clears the per-run statics; Game.best_score() keeps the cross-run best out of the state.
##   godot --headless --path . -s res://sim/check_run_order.gd

const SEEDS := [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]
const CASES := [["careful", false], ["expander", true]]


func _init() -> void:
	Copy.set_lang("en")
	var child := -1
	for arg in OS.get_cmdline_user_args():
		if str(arg).begins_with("--child="):
			child = int(str(arg).trim_prefix("--child="))
	var catalog := Catalog.new()
	if not catalog.load_all():
		print("RUN ORDER FAIL catalog ", catalog.error)
		quit(1)
		return
	if child > 0:
		for case in CASES:
			print("ROW %s" % _row(catalog, child, str(case[0]), bool(case[1])))
		quit(0)
		return
	var forward := {}
	for run_seed in SEEDS:
		for case in CASES:
			forward[_key(run_seed, case)] = _row(catalog, run_seed, str(case[0]), bool(case[1]))
	var backward := {}
	var reversed_seeds: Array = SEEDS.duplicate()
	reversed_seeds.reverse()
	for run_seed in reversed_seeds:
		for case in CASES:
			backward[_key(run_seed, case)] = _row(catalog, run_seed, str(case[0]), bool(case[1]))
	var alone := _children()
	var bad: PackedStringArray = []
	var same := 0
	for run_seed in SEEDS:
		for case in CASES:
			var key := _key(run_seed, case)
			var a := str(forward[key])
			var b := str(backward[key])
			var c := str(alone.get(key, "missing"))
			if a != b or a != c:
				bad.append("%s in order %s, reversed %s, own process %s" % [key, a, b, c])
			else:
				same += 1
	print("Run order: %d of %d seed runs identical in order, reversed and in their own process" % [same, SEEDS.size() * CASES.size()])
	for line in bad.slice(0, 12):
		print("  ", line)
	if not bad.is_empty():
		print("RUN ORDER FAIL %d" % bad.size())
		quit(1)
		return
	print("RUN ORDER OK")
	quit(0)


func _key(run_seed: int, case: Array) -> String:
	return "%s %s seed %d" % [str(case[0]), "fun" if bool(case[1]) else "plain", run_seed]


## Mirrors Bot.play (RunReset first), with the records file left as it is: the best score is not in the state.
func _row(catalog: Catalog, run_seed: int, profile: String, fun_on: bool) -> String:
	RunReset.new_game()
	var game := Game.new()
	game.records_path = "user://check_run_order_records.cfg"
	game.setup(catalog, run_seed, 40, fun_on)
	game.audit = profile == "expander"
	game.raid_share_profile = profile
	var bot := Bot.new()
	bot.profile = profile
	var guard := 0
	while game.over == "" and guard < 42:
		guard += 1
		bot._act(game)
		game.end_week()
	var state := JSON.stringify(game.export_state(), "", true)
	return "%s w%d %s" % [str(game.over), int(game.week), state.md5_text()]


## Each seed in a fresh Godot process; returns key -> row.
func _children() -> Dictionary:
	var out := {}
	var exe := OS.get_executable_path()
	var project := ProjectSettings.globalize_path("res://")
	for run_seed in SEEDS:
		var lines: Array = []
		var args := ["--headless", "--path", project, "-s", "res://sim/check_run_order.gd", "--", "--child=%d" % run_seed]
		var code := OS.execute(exe, args, lines, true)
		var rows: Array = []
		for chunk in lines:
			for line in str(chunk).split("\n"):
				if line.begins_with("ROW "):
					rows.append(line.trim_prefix("ROW ").strip_edges())
		if code != 0 or rows.size() != CASES.size():
			print("  child seed %d exit %d rows %d" % [run_seed, code, rows.size()])
			continue
		for i in CASES.size():
			out[_key(run_seed, CASES[i])] = rows[i]
	return out
