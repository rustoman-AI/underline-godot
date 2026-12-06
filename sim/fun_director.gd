class_name FunDirector
extends RefCounted

## Coordinates Fun Upgrade state, schema-28 validation, Weeks 1-3 onboarding,
## due emergency bills, due depth expeditions, and Cliffhanger Dawn Hooks.

const FUN_SEED_MASK := 0x46554E
const DEFAULT_ROUTE_SITE := "riverside_ruins"


static func blank(enabled: bool = false) -> Dictionary:
	return {
		"version": 1,
		"enabled": enabled,
		"opening": {
			"step": 0,
			"relay_fault": false,
			"repair_due": 0,
			"repair_remaining": 0,
			"route_site": DEFAULT_ROUTE_SITE,
		},
		"emergency_week": 0,
		"emergency_used": {},
		"ration_cut_tonight": {"week": 0, "saved": 0},
		"debts": [],
		"pressure_last_week": -99,
		"pressure_week_fired": 0,
		"pressure_dispatches": [],
		"pressure_result": {},
		"trip": {},
		"dawn_hook": {},
		"next_id": 1,
	}


static func seed_rng(rng: RandomNumberGenerator, run_seed: int) -> void:
	rng.seed = int(run_seed) ^ FUN_SEED_MASK


static func stream_state_for_seed(run_seed: int) -> int:
	var rng := RandomNumberGenerator.new()
	seed_rng(rng, run_seed)
	return rng.state


static func alloc_id(game) -> int:
	var nxt := maxi(1, int(game.fun.get("next_id", 1)))
	game.fun["next_id"] = nxt + 1
	return nxt


## Strict atomic validation for schema-28 staged states (docs/fun_upgrade_spec.md section 7).
static func problem(state: Dictionary, cat: Catalog) -> String:
	var fun = state.get("fun", null)
	if not (fun is Dictionary):
		return "fun is not a dictionary"
	if typeof(fun.get("version")) != TYPE_INT or int(fun.version) != 1:
		return "fun.version invalid"
	if typeof(fun.get("enabled")) != TYPE_BOOL:
		return "fun.enabled not bool"
	if typeof(fun.get("next_id")) != TYPE_INT or int(fun.next_id) < 1:
		return "fun.next_id invalid"
	if typeof(fun.get("emergency_week")) != TYPE_INT or int(fun.emergency_week) < 0 or int(fun.emergency_week) > int(state.max_weeks):
		return "fun.emergency_week out of range"
	if typeof(fun.get("pressure_last_week")) != TYPE_INT:
		return "fun.pressure_last_week not int"

	var opening = fun.get("opening", null)
	if not (opening is Dictionary):
		return "fun.opening invalid"
	if typeof(opening.get("step")) != TYPE_INT or int(opening.step) < 0 or int(opening.step) > 4:
		return "fun.opening.step invalid"
	if typeof(opening.get("relay_fault")) != TYPE_BOOL:
		return "fun.opening.relay_fault not bool"
	if typeof(opening.get("repair_due")) != TYPE_INT or int(opening.repair_due) < 0:
		return "fun.opening.repair_due invalid"
	if typeof(opening.get("repair_remaining")) != TYPE_INT or int(opening.repair_remaining) < 0 or int(opening.repair_remaining) > 20:
		return "fun.opening.repair_remaining invalid"
	var rsite := str(opening.get("route_site", ""))
	if rsite != "" and NightRuns.site_by_id(rsite).is_empty():
		return "fun.opening.route_site unknown"

	var used = fun.get("emergency_used", null)
	if not (used is Dictionary):
		return "fun.emergency_used invalid"
	for k in used:
		if not FunEmergencies.LEVERS.has(str(k)) or typeof(used[k]) != TYPE_INT or int(used[k]) < 1:
			return "fun.emergency_used.%s invalid" % str(k)

	var debts = fun.get("debts", null)
	if not (debts is Array) or (debts as Array).size() > 128:
		return "fun.debts invalid"
	var seen_ids := {}
	var room_uids := {}
	for room in state.get("rooms", []):
		if room is Dictionary:
			room_uids[str(room.get("uid", ""))] = true
	var people: Dictionary = state.get("people", {})
	for row in debts:
		if not (row is Dictionary):
			return "fun.debt row invalid"
		if typeof(row.get("id")) != TYPE_INT or int(row.id) < 1 or seen_ids.has(int(row.id)):
			return "fun.debt id duplicate or invalid"
		seen_ids[int(row.id)] = true
		if typeof(row.get("due_week")) != TYPE_INT or int(row.due_week) < 1:
			return "fun.debt due_week invalid"
		if typeof(row.get("applied")) != TYPE_BOOL:
			return "fun.debt applied not bool"
		var kind := str(row.get("kind", ""))
		if not ["overtime", "ration_cut", "ration_cut_tail", "forced_salvage"].has(kind):
			return "fun.debt kind unknown"
		var payload = row.get("payload", null)
		if not (payload is Dictionary):
			return "fun.debt payload invalid"
		var r_uid := str(payload.get("room", ""))
		if r_uid != "" and not room_uids.has(r_uid):
			return "fun.debt unknown room %s" % r_uid
		var p_id := str(payload.get("person", ""))
		if p_id != "" and not people.has(p_id):
			return "fun.debt unknown person %s" % p_id

	var dispatches = fun.get("pressure_dispatches", null)
	if not (dispatches is Array) or (dispatches as Array).size() > 128:
		return "fun.pressure_dispatches invalid"

	var pres = fun.get("pressure_result", null)
	if not (pres is Dictionary):
		return "fun.pressure_result invalid"
	if not (pres as Dictionary).is_empty():
		if typeof(pres.get("id")) != TYPE_INT or int(pres.id) < 1:
			return "fun.pressure_result id invalid"
		var ppid := str(pres.get("person_id", ""))
		if ppid != "" and not people.has(ppid):
			return "fun.pressure_result unknown person"
		if not ["second_wind", "breakdown", "holds"].has(str(pres.get("kind", ""))):
			return "fun.pressure_result kind invalid"

	var trip = fun.get("trip", null)
	if not (trip is Dictionary):
		return "fun.trip invalid"
	if not (trip as Dictionary).is_empty():
		var why_trip := _trip_problem(trip, state, cat)
		if why_trip != "":
			return why_trip

	var hook = fun.get("dawn_hook", null)
	if not (hook is Dictionary):
		return "fun.dawn_hook invalid"
	if not (hook as Dictionary).is_empty():
		if typeof(hook.get("week")) != TYPE_INT or int(hook.week) < 1:
			return "fun.dawn_hook week invalid"

	return ""


static func _trip_problem(trip: Dictionary, state: Dictionary, _cat: Catalog) -> String:
	if typeof(trip.get("id")) != TYPE_INT or int(trip.id) < 1:
		return "fun.trip id invalid"
	var depth = trip.get("depth")
	if typeof(depth) != TYPE_INT or int(depth) < 1 or int(depth) > 3:
		return "fun.trip depth out of bounds"
	if typeof(trip.get("due_week")) != TYPE_INT or int(trip.due_week) < 1:
		return "fun.trip due_week invalid"
	if typeof(trip.get("blueprint_earned")) != TYPE_BOOL:
		return "fun.trip blueprint_earned not bool"
	var phase := str(trip.get("phase", ""))
	if not ["choice", "travel", "overflow", "encounter_return"].has(phase):
		return "fun.trip phase invalid"
	var site_id := str(trip.get("site_id", ""))
	if NightRuns.site_by_id(site_id).is_empty():
		return "fun.trip site unknown"
	var crew = trip.get("crew_ids", null)
	if not (crew is Array) or (crew as Array).is_empty() or (crew as Array).size() > 3:
		return "fun.trip crew_ids invalid"
	var people: Dictionary = state.get("people", {})
	var staffed := {}
	for room in state.get("rooms", []):
		if room is Dictionary:
			for sid in room.get("staff", []):
				staffed[str(sid)] = true
	var seen_crew := {}
	for cid in crew:
		var pid := str(cid)
		if seen_crew.has(pid) or not people.has(pid):
			return "fun.trip crew duplicate or unknown"
		seen_crew[pid] = true
		if staffed.has(pid):
			return "fun.trip crew %s simultaneously staffed and away" % pid
	# Cross-validate against P74 active reservation while traveling or holding choice
	var nr: Dictionary = state.get("flags", {}).get("night_runs", {})
	var nr_active: Dictionary = nr.get("active", {})
	if nr_active.is_empty():
		return "fun.trip missing night_runs.active reservation"
	var cargo = trip.get("cargo", null)
	if not (cargo is Dictionary):
		return "fun.trip cargo invalid"
	for k in ["food", "materials", "medkits", "intel"]:
		if typeof(cargo.get(k, 0)) != TYPE_INT or int(cargo.get(k, 0)) < 0:
			return "fun.trip cargo.%s negative or invalid" % k
	return ""


## Runs at start of _dawn_after_orders before new event rolls.
static func on_dawn_debts(game) -> void:
	if game == null or not game.fun_enabled():
		return
	FunEmergencies.apply_due_debts(game)


## Runs after NightRuns.dawn so due depth trips (and any party pressure) consume fun_rng first,
## followed by W1-W2 opening bills/cards and cliffhanger dawn hook projection.
static func on_dawn_opening_and_hook(game) -> void:
	if game == null or not game.fun_enabled():
		return
	_resolve_opening_bills_and_cards(game)
	if str(game.over) == "":
		game.fun["dawn_hook"] = build_dawn_hook(game)


static func _resolve_opening_bills_and_cards(game) -> void:
	var fun: Dictionary = game.fun
	var opening: Dictionary = fun.get("opening", {})
	var w := int(game.week)
	var cfg: Dictionary = game.catalog.fun_balance.get("opening", {})

	# Settle deferred W1 relay repair bill first at W2 dawn
	if int(opening.get("repair_due", 0)) > 0 and int(opening.get("repair_due", 0)) <= w and int(opening.get("repair_remaining", 0)) > 0:
		var rem := int(opening.get("repair_remaining", 0))
		var have := maxi(0, int(game.stock.get("materials", 0)))
		var pay := mini(have, rem)
		game.stock.materials = have - pay
		rem -= pay
		opening["repair_remaining"] = rem
		opening["repair_due"] = 0
		if rem <= 0:
			opening["relay_fault"] = false
			game.notices.append(Copy.fill("fun.open.bill_paid", {"n": pay}))
		else:
			opening["relay_fault"] = true
			game.notices.append(Copy.fill("fun.open.bill_partial", {"paid": pay, "rem": rem}))
			_queue_opening_arrears_card(game, rem)

	var from_one := OriginCampaign.is_from_one(game)
	var ophase := OriginCampaign.phase(game)
	var ready_w1: bool = (ophase >= 2) if from_one else (w == 1)
	var ready_w2: bool = (ophase >= 4) if from_one else (w == 2)
	var ready_w3: bool = (ophase >= 5) if from_one else (w == 3)

	if ready_w1 and int(opening.get("step", 0)) == 0:
		var ev1 := _opening_event_template(game, "fun_open_w1_relay")
		if not ev1.is_empty():
			_replace_one_minor_with(game, ev1)
			opening["step"] = 1
	elif ready_w2 and int(opening.get("step", 0)) == 1:
		var ev2 := _opening_event_template(game, "fun_open_w2_signal")
		if not ev2.is_empty():
			var scout_runner := pick_scout_runner(game)
			var site_id := str(opening.get("route_site", DEFAULT_ROUTE_SITE))
			var can_scout := scout_runner != "" and NightRuns.intel_of(game, site_id) >= 2 and (NightRuns.boot(game).get("active", {}) as Dictionary).is_empty()
			var filtered: Array = []
			for ch in ev2.get("choices", []):
				var cid := str(ch.get("id", ""))
				if cid == "scout" and not can_scout:
					continue
				if cid == "mark_later" and can_scout:
					continue
				filtered.append(ch)
			ev2["choices"] = filtered
			ev2["scout_runner"] = scout_runner
			ev2["route_site"] = site_id
			_replace_one_minor_with(game, ev2)
			opening["step"] = 2
	elif ready_w3 and int(opening.get("step", 0)) == 2:
		opening["step"] = 3

	fun["opening"] = opening


static func _queue_opening_arrears_card(game, remaining: int) -> void:
	if _has_pending_id(game, "fun_open_relay_arrears"):
		return
	var ev := _opening_event_template(game, "fun_open_relay_arrears")
	if ev.is_empty():
		return
	for ch in ev.get("choices", []):
		if str(ch.get("id", "")) == "pay_remainder":
			ch["cost"] = {"materials": remaining}
	game.pending.append(ev)


static func apply_opening_choice(game, ev: Dictionary, choice: Dictionary) -> bool:
	var eid := str(ev.get("id", ""))
	var cid := str(choice.get("id", ""))
	var opening: Dictionary = game.fun.get("opening", {})
	var cfg: Dictionary = game.catalog.fun_balance.get("opening", {})

	if eid == "fun_open_w1_relay":
		if cid == "repair":
			var cost: Dictionary = choice.get("cost", {"materials": int(cfg.get("w1_repair_materials", 4))})
			if not game._afford(cost):
				return false
			game._pay(cost)
			game._add_hope(int(cfg.get("w1_repair_hope", 1)), "relay_repair")
			opening["relay_fault"] = false
			opening["repair_due"] = 0
			opening["repair_remaining"] = 0
		elif cid == "blackout":
			var drop := mini(int(cfg.get("w1_blackout_power_loss", 4)), maxi(0, int(game.stock.get("power", 0))))
			game.stock.power = maxi(0, int(game.stock.get("power", 0)) - drop)
			opening["relay_fault"] = true
			opening["repair_due"] = (int(game.week) + 1) if OriginCampaign.is_from_one(game) else 2
			opening["repair_remaining"] = int(cfg.get("w1_blackout_bill_materials", 6))
		else:
			return false
		game.fun["opening"] = opening
		PlaytestLog.event("fun_choice", {"week": int(game.week), "id": eid, "choice": cid})
		return true

	if eid == "fun_open_w2_signal":
		if cid == "aid":
			var aid_cost: Dictionary = choice.get("cost", {"food": int(cfg.get("w2_aid_food", 4))})
			if not game._afford(aid_cost):
				return false
			game._pay(aid_cost)
			game._add_hope(int(cfg.get("w2_aid_hope", 2)), "signal_aid")
			game.flags["fun_first_contact_signal"] = true
		elif cid == "scout":
			var runner := str(ev.get("scout_runner", ""))
			if runner == "" or NightRuns.block_reason(game, runner) != "":
				runner = pick_scout_runner(game)
			var site_id := str(ev.get("route_site", opening.get("route_site", DEFAULT_ROUTE_SITE)))
			if runner == "" or NightRuns.send(game, site_id, [runner], ["food", "materials", "medkits", "intel"]) != "":
				# Graceful fallback if runner became ineligible mid-turn
				game.flags["fun_signal_marked_later"] = true
		elif cid == "mark_later":
			game.flags["fun_signal_marked_later"] = true
		else:
			return false
		game.fun["opening"] = opening
		PlaytestLog.event("fun_choice", {"week": int(game.week), "id": eid, "choice": cid})
		return true

	if eid == "fun_open_relay_arrears":
		if cid == "pay_remainder":
			var rem_cost: Dictionary = choice.get("cost", {})
			if not game._afford(rem_cost):
				return false
			game._pay(rem_cost)
			opening["relay_fault"] = false
			opening["repair_remaining"] = 0
		elif cid == "leave_fault":
			opening["relay_fault"] = true
		else:
			return false
		game.fun["opening"] = opening
		PlaytestLog.event("fun_choice", {"week": int(game.week), "id": eid, "choice": cid})
		return true

	return false


static func pick_scout_runner(game) -> String:
	var best_id := ""
	var best_score := -1
	for person in game.residents:
		var pid := str(person.get("id", ""))
		if pid == "" or game._is_council(pid):
			continue
		if NightRuns.block_reason(game, pid) != "":
			continue
		var score := int(game.check_value_projected(person, "senses")) + int(game.check_value_projected(person, "grit"))
		# Prefer free worker or non-critical staff
		if str(person.get("room", "")) == "":
			score += 3
		if score > best_score or (score == best_score and (best_id == "" or pid < best_id)):
			best_score = score
			best_id = pid
	return best_id


## Builds one truthful Cliffhanger Dawn Hook row (docs/fun_upgrade_spec.md section 6).
## Priority: due debt next week > confirmed deeper trip > seasonal threat <=2w > unresolved signal > room/salvage goal.
static func build_dawn_hook(game) -> Dictionary:
	var w := int(game.week)
	var hook_id := alloc_id(game)

	# 1. Due debt next week (emergency bill or W1 relay repair bill)
	var opening: Dictionary = game.fun.get("opening", {})
	if int(opening.get("repair_due", 0)) == w + 1 and int(opening.get("repair_remaining", 0)) > 0:
		return _hook(hook_id, w, "relay_bill", w + 1, "fun.hook.debt_due", {}, "dawn.hook.debt_due")
	var due_next: Array = []
	for debt in FunEmergencies.unresolved_debts(game):
		if int(debt.get("due_week", 0)) == w + 1:
			due_next.append(debt)
	if not due_next.is_empty():
		due_next.sort_custom(func(a, b): return int(a.get("id", 0)) < int(b.get("id", 0)))
		return _hook(hook_id, w, "debt_%d" % int(due_next[0].id), w + 1, "fun.hook.debt_due", {}, "dawn.hook.debt_due")

	# 2. Player-confirmed deeper trip (or active night run out in the dark)
	var trip: Dictionary = game.fun.get("trip", {})
	if not trip.is_empty() and str(trip.get("phase", "")) == "travel":
		return _hook(hook_id, w, str(trip.get("site_id", "trip")), int(trip.get("due_week", w + 1)), "fun.hook.party_deeper", {}, "dawn.hook.party_deeper")

	# 3. Scheduled seasonal threat within 2 weeks
	var upcoming := _upcoming_season_within(game, 2)
	if not upcoming.is_empty():
		var s_kind := str(upcoming.get("kind", ""))
		var s_due := int(upcoming.get("week", w + 1))
		if s_kind == "cold":
			return _hook(hook_id, w, "season_cold", s_due, "fun.hook.cold_forecast", {}, "dawn.hook.cold_forecast")
		return _hook(hook_id, w, "season_" + s_kind, s_due, "fun.hook.season_soon", {"season": s_kind}, "")

	# 4. Unresolved known signal
	if bool(game.flags.get("fun_signal_marked_later", false)) and (NightRuns.boot(game).get("active", {}) as Dictionary).is_empty():
		return _hook(hook_id, w, "signal_route", w + 1, "fun.hook.signal_route", {}, "")

	# 5. Genuine room or salvage goal (blueprint ready > worn air_filter > general calm reserve)
	if int(game.stock.get("blueprints", 0)) > 0:
		return _hook(hook_id, w, "blueprint_ready", w + 1, "fun.hook.blueprint_ready", {}, "dawn.hook.blueprint_ready")
	if _has_filter_repair_goal(game):
		return _hook(hook_id, w, "mend_filter", w + 1, "fun.hook.quiet_opportunity", {}, "dawn.hook.quiet_opportunity")
	return _hook(hook_id, w, "salvage_goal", w + 1, "fun.hook.salvage_goal", {}, "")


static func hook_text(hook: Dictionary) -> String:
	var key := str(hook.get("text_key", ""))
	if key == "":
		return ""
	var vars: Dictionary = hook.get("vars", {}).duplicate()
	if vars.has("season"):
		vars["season"] = Copy.season(str(vars["season"]))
	return Copy.fill(key, vars)


static func acknowledge_dawn_hook(game) -> void:
	if game == null or not game.fun_enabled():
		return
	var hook: Dictionary = game.fun.get("dawn_hook", {})
	if not hook.is_empty():
		hook["acknowledged"] = true
		game.fun["dawn_hook"] = hook


static func _hook(id: int, week: int, source_id: String, due_week: int, text_key: String, vars: Dictionary, vo_trigger: String) -> Dictionary:
	return {
		"id": id,
		"week": week,
		"source_id": source_id,
		"due_week": due_week,
		"text_key": text_key,
		"vars": vars,
		"vo_trigger": vo_trigger,
		"acknowledged": false,
	}


static func _upcoming_season_within(game, horizon: int) -> Dictionary:
	if not game.has_method("forecasts"):
		return {}
	for s_kind in ["cold", "flood", "cough"]:
		if game._season_is(s_kind):
			continue
		for delta in range(1, horizon + 1):
			var check_w := int(game.week) + delta
			if game.has_method("_season_at") and str(game._season_at(check_w)) == s_kind:
				return {"kind": s_kind, "week": check_w}
	return {}


static func _has_filter_repair_goal(game) -> bool:
	for room in game.rooms:
		if str(room.get("type", "")) == "air_filter":
			if float(room.get("efficiency", 1.0)) < 0.92 or int(room.get("disabled", 0)) > 0 or int(room.get("upgrade", 0)) < 1:
				return true
	return false


static func _opening_event_template(game, id: String) -> Dictionary:
	for row in game.catalog.fun_opening.get("events", []):
		if row is Dictionary and str(row.get("id", "")) == id:
			return row.duplicate(true)
	return {}


static func _replace_one_minor_with(game, card: Dictionary) -> void:
	for i in range(game.pending.size() - 1, -1, -1):
		var ev: Dictionary = game.pending[i]
		if not bool(ev.get("major", false)) and str(ev.get("cm", "")) == "" and not bool(ev.get("night_run", false)) and not bool(ev.get("fun_opening", false)) and not ev.has("trigger"):
			game.pending.remove_at(i)
			break
	game.pending.push_front(card)


static func _has_pending_id(game, id: String) -> bool:
	for ev in game.pending:
		if ev is Dictionary and str(ev.get("id", "")) == id:
			return true
	return false
