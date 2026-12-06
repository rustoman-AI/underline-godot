extends SceneTree

## Reproduce the legacy careful resource failures without changing the bot or rules.
const SEEDS := [7, 15, 17, 22, 23, 24, 25, 26, 29, 30]


func _init() -> void:
	Copy.set_lang("en")
	var catalog := Catalog.new()
	if not catalog.load_all():
		push_error(catalog.error)
		quit(1)
		return
	var runs: Array = []
	for seed in SEEDS:
		var game := Game.new()
		game.setup(catalog, seed, 40, false)
		var bot := Bot.new()
		var history: Array = []
		while game.over == "":
			var week := game.week
			bot._act(game)
			var before := {
				"week": week, "population": game.residents.size(), "housing": game.housing(),
				"food_output": game.output_of("food"), "food_need": game.food_need(),
				"power": int(game.stock.power), "active_season": game.active_season.duplicate(true),
				"skip_build_week": week % 6 == 0,
			}
			game.end_week()
			before["population_after"] = game.residents.size()
			before["food_buffer_after"] = game.food_buffers.back() if not game.food_buffers.is_empty() else 0.0
			before["shortage_count"] = int(game.stats.shortage_weeks)
			history.append(before)
		var report := game.report()
		var resource_logs: Array = []
		for entry in game.log:
			var text := str(entry.text)
			if text.contains("SHORT") or text.contains("BORN") or text.contains("Quarters") or text.contains("REFUGE"):
				resource_logs.append(entry.duplicate(true))
		runs.append({"seed": seed, "over": game.over, "pop40": report.pop40,
			"food_med": report.food_med, "shortage_weeks": report.shortage_weeks,
			"shortage_causes": game.stats.get("shortage_causes", []),
			"history": history, "resource_log": resource_logs})
		print("Seed %d: pop %d, food %.2f, shortages %d %s" % [seed, report.pop40, report.food_med, report.shortage_weeks, str(game.stats.get("shortage_causes", []))])
	var file := FileAccess.open("res://build/balance_seed_diagnostics.json", FileAccess.WRITE)
	if file == null:
		quit(1)
		return
	file.store_string(JSON.stringify({"schema": Game.SAVE_SCHEMA, "profile": "careful", "fun_enabled": false, "runs": runs}, "\t") + "\n")
	file.close()
	quit(0)
