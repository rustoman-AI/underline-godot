extends SceneTree

## Mid and late game pressure, report only: the stewards on seeds 1-60 with fun mode on. For each run it keeps the
## end state (population, food in weeks of meals) and, week by week, the discontent, whether the revolt warning was
## on screen before End turn, and the week of a revolt. Prints a summary per profile and writes the rows to
## build/pressure_report.tsv.
##   godot --headless --path . -s res://sim/pressure_report.gd [-- --seeds=60 --profiles=careful,expander,follower --fun=off]

var catalog: Catalog
var fun_on := true
## --bal=key:value,key:value overrides balance.json in memory for a what-if run (nothing is written).
var overrides := {}
var fun_overrides := {}
var tag := ""
var emergency_mode := ""


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	Copy.set_lang("en")
	var seeds := 60
	var profiles := ["careful", "expander", "follower"]
	for arg in OS.get_cmdline_user_args():
		if str(arg).begins_with("--seeds="):
			seeds = int(str(arg).trim_prefix("--seeds="))
		elif str(arg).begins_with("--bal="):
			for pair in str(arg).trim_prefix("--bal=").split(","):
				var kv := pair.split(":")
				overrides[kv[0]] = float(kv[1]) if kv[1].is_valid_float() else kv[1]
			tag = "_" + str(arg).trim_prefix("--bal=").replace(":", "").replace(",", "_")
		elif str(arg).begins_with("--fbal="):
			# section.key:value for fun_balance.json, e.g. emergencies.ration_w1_discontent:5
			for pair in str(arg).trim_prefix("--fbal=").split(","):
				var kv := pair.split(":")
				if kv.size() < 2:
					continue
				fun_overrides[kv[0]] = float(kv[1])
			tag += "_" + str(arg).trim_prefix("--fbal=").replace(":", "").replace(",", "_").replace(".", "")
		elif str(arg).begins_with("--emergency="):
			emergency_mode = str(arg).trim_prefix("--emergency=")
			tag += "_em" + emergency_mode
		elif str(arg) == "--fun=off":
			fun_on = false
		elif str(arg).begins_with("--profiles="):
			profiles = Array(str(arg).trim_prefix("--profiles=").split(","))
	catalog = Catalog.new()
	if not catalog.load_all():
		print("PRESSURE REPORT FAILED catalog " + catalog.error)
		quit(1)
		return
	for key in overrides:
		catalog.balance[key] = overrides[key]
	for key in fun_overrides:
		var bits: PackedStringArray = str(key).split(".")
		var section: Dictionary = catalog.fun_balance.get(bits[0], {})
		section[bits[1]] = fun_overrides[key]
		catalog.fun_balance[bits[0]] = section
	if not overrides.is_empty() or not fun_overrides.is_empty():
		print("what-if overrides %s %s" % [str(overrides), str(fun_overrides)])
	var tsv: PackedStringArray = ["profile\tseed\tover\tweek\tpop10\tpop20\tpop30\tpop_end\tfood_end_wk\tfood_max_wk\tdis_max\tdis_w30\tfirst_warn\twarn_weeks\trevolt_week\tlead\tshortage_weeks\tstations"]
	for profile in profiles:
		var rows: Array = []
		for s in range(1, seeds + 1):
			rows.append(_play(str(profile), s))
		for r in rows:
			tsv.append("\t".join(PackedStringArray([profile, r.seed, r.over, r.week, r.pop10, r.pop20, r.pop30, r.pop_end, "%.1f" % r.food_end, "%.1f" % r.food_max, r.dis_max, r.dis30, r.first_warn, r.warn_weeks, r.revolt_week, r.lead, r.shortage_weeks, r.stations])))
		_summary(str(profile), rows)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build"))
	# Long what-if tags pass the Windows path limit; fall back to a short hash so the run still saves and quits.
	if tag.length() > 60:
		tag = "_h%x" % tag.hash()
	var f := FileAccess.open("res://build/pressure_report%s%s.tsv" % ["" if fun_on else "_fun_off", tag], FileAccess.WRITE)
	if f == null:
		print("PRESSURE REPORT could not save the tsv")
	else:
		f.store_string("\n".join(tsv) + "\n")
		f.close()
	print("PRESSURE REPORT DONE")
	quit(0)


func _play(profile: String, run_seed: int) -> Dictionary:
	var bot := Bot.new()
	bot.profile = profile
	bot.emergency_mode = emergency_mode
	var game := Game.new()
	game.setup(catalog, run_seed, 40, fun_on)
	game.audit = profile != "follower" and profile != "careful" and profile != "risk_taker" and not Bot.CREED_CHAIN.has(profile)
	game.raid_share_profile = profile
	var out := {"seed": run_seed, "pop10": 0, "pop20": 0, "pop30": 0, "dis_max": 0, "dis30": 0, "first_warn": 0, "warn_weeks": 0,
		"revolt_week": 0, "lead": 0, "food_max": 0.0, "dis_by_week": []}
	var warned_run := 0
	var early_run := 0
	var guard := 0
	while game.over == "" and guard < 42:
		guard += 1
		bot._act(game)
		# What the player sees before End turn: the revolt line in the forecast.
		if not game.revolt_warning(true).is_empty():
			early_run += 1
		else:
			early_run = 0
		if not game.revolt_warning(false).is_empty():
			out.warn_weeks += 1
			if out.first_warn == 0:
				out.first_warn = game.week
			warned_run += 1
		else:
			warned_run = 0
		var week := int(game.week)
		game.end_week()
		out.dis_max = maxi(int(out.dis_max), int(game.discontent))
		out.dis_by_week.append(int(game.discontent))
		out.food_max = maxf(float(out.food_max), game.food_buffer_weeks())
		if week == 10:
			out.pop10 = game.residents.size()
		elif week == 20:
			out.pop20 = game.residents.size()
		elif week == 30:
			out.pop30 = game.residents.size()
			out.dis30 = int(game.discontent)
		if game.over == "revolt" and out.revolt_week == 0:
			out.revolt_week = week
			out.lead = warned_run
			out["lead55"] = early_run
	out["over"] = game.over
	out["week"] = game.week
	out["pop_end"] = game.residents.size()
	out["food_end"] = game.food_buffer_weeks()
	out["shortage_weeks"] = int(game.stats.shortage_weeks)
	out["stations"] = game.owned_count()
	out["hope_end"] = int(game.hope)
	out["discontent_end"] = int(game.discontent)
	out["emergencies"] = int(game.dis_totals.get("emergency_bill", 0))
	out["dis_sources"] = game.dis_totals.duplicate()
	out["hope_sources"] = game.hope_totals.duplicate()
	return out


func _summary(profile: String, rows: Array) -> void:
	var n := rows.size()
	var overs := {}
	var pop_end: Array = []
	var food_end: Array = []
	var pop70 := 0
	var food5 := 0
	var either := 0
	var revolts: Array = []
	var warned_before := 0
	var leads: Array = []
	var leads55: Array = []
	for r in rows:
		overs[r.over] = int(overs.get(r.over, 0)) + 1
		pop_end.append(int(r.pop_end))
		food_end.append(float(r.food_end))
		var big_pop: bool = int(r.pop_end) > 70
		var big_food: bool = float(r.food_end) > 5.0
		if big_pop:
			pop70 += 1
		if big_food:
			food5 += 1
		if big_pop or big_food:
			either += 1
		if int(r.revolt_week) > 0:
			revolts.append(int(r.revolt_week))
			leads.append(int(r.lead))
			leads55.append(int(r.get("lead55", 0)))
			if int(r.lead) >= 1:
				warned_before += 1
	var dis_src := {}
	var hope_src := {}
	for r in rows:
		for k in r.dis_sources:
			dis_src[k] = float(dis_src.get(k, 0.0)) + float(r.dis_sources[k]) / n
		for k in r.hope_sources:
			hope_src[k] = float(hope_src.get(k, 0.0)) + float(r.hope_sources[k]) / n
	pop_end.sort()
	food_end.sort()
	revolts.sort()
	leads.sort()
	leads55.sort()
	print("== %s, %d seeds, fun %s" % [profile, n, "on" if fun_on else "off"])
	print("  endings %s" % str(overs))
	print("  population at the end: median %d, p10 %d, p90 %d, max %d; over 70 in %d/%d" % [_pct(pop_end, 0.5), _pct(pop_end, 0.1), _pct(pop_end, 0.9), pop_end.back(), pop70, n])
	print("  food at the end (weeks of meals): median %.1f, p10 %.1f, p90 %.1f, max %.1f; over 5 in %d/%d" % [_pctf(food_end, 0.5), _pctf(food_end, 0.1), _pctf(food_end, 0.9), food_end.back(), food5, n])
	print("  population over 70 or food over 5 weeks: %d/%d" % [either, n])
	var surv: Array = rows.filter(func(r): return str(r.over) != "revolt")
	var sp: Array = surv.map(func(r): return int(r.pop_end))
	var sf: Array = surv.map(func(r): return float(r.food_end))
	var sh: Array = surv.map(func(r): return int(r.hope_end))
	var ah: Array = rows.map(func(r): return int(r.hope_end))
	var bills: Array = rows.map(func(r): return float(r.emergencies))
	sp.sort(); sf.sort(); sh.sort(); ah.sort()
	print("  week 40 survivors %d: population median %d, mean %.1f; food median %.1f wk, mean %.1f; hope median %d, mean %.1f; emergency bills per run %.1f" % [surv.size(), _pct(sp, 0.5), _mean(sp), _pctf(sf, 0.5), _mean(sf), _pct(sh, 0.5), _mean(sh), _mean(bills)])
	print("  all runs at the end: population mean %.1f, food mean %.1f, hope mean %.1f" % [_mean(pop_end), _mean(food_end), _mean(ah)])

	print("  discontent per run by source (mean, top 10): %s" % _top(dis_src, 10))
	print("  hope per run by source (mean, top 10): %s" % _top(hope_src, 10))
	if revolts.is_empty():
		print("  revolts: none")
	else:
		var in_band := 0
		for w in revolts:
			if w >= 29 and w <= 38:
				in_band += 1
		print("  revolts %d/%d: weeks %s (%d in weeks 29-38)" % [revolts.size(), n, str(revolts), in_band])
		print("  warned on the week before End turn: %d/%d; weeks of warning in a row before the revolt: %s, median %d" % [warned_before, revolts.size(), str(leads), _pct(leads, 0.5)])
		var three := 0
		for l in leads55:
			if int(l) >= 3:
				three += 1
		print("  early risk line: median %d weeks ahead, 3+ weeks ahead in %d/%d" % [_pct(leads55, 0.5), three, leads55.size()])


func _top(src: Dictionary, k: int) -> String:
	var keys := src.keys()
	keys.sort_custom(func(a, b): return absf(float(src[a])) > absf(float(src[b])))
	var bits: PackedStringArray = []
	for key in keys.slice(0, k):
		bits.append("%s %+.1f" % [str(key), float(src[key])])
	return ", ".join(bits)


func _mean(values: Array) -> float:
	if values.is_empty():
		return 0.0
	var t := 0.0
	for v in values:
		t += float(v)
	return t / values.size()


func _pct(values: Array, q: float) -> int:
	if values.is_empty():
		return 0
	return int(values[clampi(int(floor(q * (values.size() - 1))), 0, values.size() - 1)])


func _pctf(values: Array, q: float) -> float:
	if values.is_empty():
		return 0.0
	return float(values[clampi(int(floor(q * (values.size() - 1))), 0, values.size() - 1)])
