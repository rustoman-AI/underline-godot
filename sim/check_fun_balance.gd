extends SceneTree

## Fun-on balance gate: losses per bot with the fun upgrade on (Bot.play fun_on = true), seeds 1-N.
## Bands are noise-aware (docs/DECISIONS.md, 9 Dec): each is at least twice the spread the same build shows between
## seed sets of that size (docs/review/morning_2026-12-09.md). The follower must lose at least once.
##   godot --headless --path . -s res://sim/check_fun_balance.gd                 (60 seeds, default suite)
##   godot --headless --path . -s res://sim/check_fun_balance.gd -- --seeds=120  (slow job, tools/check_slow.ps1)
## A fun-on run costs about 5 s (fun off about 1 s), so 60 seeds in one process took 15.5 minutes. The check splits the
## seeds over SHARDS child processes (seed % SHARDS) and adds up their losses; children write user://fun_balance_*.json.

const PROFILES := ["careful", "expander", "follower"]
const SHARDS := 4
## Owner bands for 60 seeds, 10 Dec. Five 60-seed sets on seeds 1-300 gave careful 12-21, expander 24-38, follower 9-18.
const BANDS_60 := {"careful": [9, 27], "expander": [0, 40], "follower": [1, 32]}
## Slow job, 120 seeds (docs/SLOW_CHECKS.md). Five 120-seed sets on seeds 1-600 gave careful 31-39 (mean 35),
## expander 52-69 (62), follower 19-31 (27). Each band is the mean plus or minus the spread, so twice the spread wide.
const BANDS_120 := {"careful": [27, 43], "expander": [45, 79], "follower": [15, 39]}


func _init() -> void:
	Copy.set_lang("en")
	var seeds := 60
	var shard := -1
	for arg in OS.get_cmdline_user_args():
		var text := str(arg)
		if text.begins_with("--seeds="):
			seeds = int(text.trim_prefix("--seeds="))
		elif text.begins_with("--shard="):
			shard = int(text.trim_prefix("--shard="))
	if seeds != 60 and seeds != 120:
		print("FUN BALANCE FAIL seeds must be 60 or 120, got %d" % seeds)
		quit(1)
		return
	var catalog := Catalog.new()
	if not catalog.load_all():
		print("FUN BALANCE FAIL catalog ", catalog.error)
		quit(1)
		return
	if shard >= 0:
		_write_shard(catalog, seeds, shard)
		quit(0)
		return
	var lost := {}
	for profile in PROFILES:
		lost[profile] = 0
	var errors: Array = []
	var parts := _run_shards(seeds)
	if parts.size() != SHARDS:
		print("FUN BALANCE FAIL %d of %d shards reported" % [parts.size(), SHARDS])
		quit(1)
		return
	for part in parts:
		for profile in PROFILES:
			lost[profile] += int(part.lost.get(profile, 0))
		errors.append_array(part.get("errors", []))
	var ok := errors.is_empty()
	for line in errors.slice(0, 8):
		print("  run error ", line)
	var bands: Dictionary = BANDS_120 if seeds == 120 else BANDS_60
	for profile in PROFILES:
		var band: Array = bands[profile]
		var n := int(lost[profile])
		var inside := n >= int(band[0]) and n <= int(band[1])
		print("%s lost %d of %d, band %d-%d: %s" % [profile, n, seeds, int(band[0]), int(band[1]), "ok" if inside else "OUT"])
		ok = ok and inside
	if not ok:
		print("FUN BALANCE FAIL")
		quit(1)
		return
	print("FUN BALANCE OK")
	quit(0)


## Child: seeds where seed % SHARDS == shard, all three bots, fun on.
func _write_shard(catalog: Catalog, seeds: int, shard: int) -> void:
	var lost := {}
	for profile in PROFILES:
		lost[profile] = 0
	var errors: Array = []
	for run_seed in range(1, seeds + 1):
		if run_seed % SHARDS != shard:
			continue
		for profile in PROFILES:
			var row: Dictionary = Bot.new().play(40, run_seed, profile, catalog, true)
			if str(row.get("over", "")) != "time":
				lost[profile] += 1
			var errs: Array = row.get("errors", [])
			if not errs.is_empty():
				errors.append("%s seed %d %s" % [profile, run_seed, str(errs[0])])
	var out := ""
	for arg in OS.get_cmdline_user_args():
		if str(arg).begins_with("--out="):
			out = str(arg).trim_prefix("--out=")
	var file := FileAccess.open(out, FileAccess.WRITE)
	file.store_string(JSON.stringify({"lost": lost, "errors": errors}))
	file.close()


## Parent: starts SHARDS children, waits, reads their files.
func _run_shards(seeds: int) -> Array:
	var exe := OS.get_executable_path()
	var project := ProjectSettings.globalize_path("res://")
	var pids: Array = []
	var outs: Array = []
	for shard in SHARDS:
		var out := "user://fun_balance_%d_%d_%d.json" % [OS.get_process_id(), seeds, shard]
		DirAccess.remove_absolute(ProjectSettings.globalize_path(out))
		outs.append(out)
		pids.append(OS.create_process(exe, ["--headless", "--path", project, "-s", "res://sim/check_fun_balance.gd", "--",
			"--seeds=%d" % seeds, "--shard=%d" % shard, "--out=%s" % out]))
	var running := true
	while running:
		OS.delay_msec(500)
		running = false
		for pid in pids:
			if int(pid) > 0 and OS.is_process_running(int(pid)):
				running = true
	var parts: Array = []
	for out in outs:
		var text := FileAccess.get_file_as_string(out)
		var data: Variant = JSON.parse_string(text) if text != "" else null
		if data is Dictionary and data.has("lost"):
			parts.append(data)
		DirAccess.remove_absolute(ProjectSettings.globalize_path(out))
	return parts
