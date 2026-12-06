class_name FunPressure
extends RefCounted

## Derived stress moments: Second Wind (0..9), Breakdown (10..39), Holds together (40..99).
## Uses dedicated fun_rng only. Max 1 per station per 3 weeks, 1 per confirmed dispatch, 1 total per week.


static func roll_outcome(roll: int, cfg: Dictionary = {}) -> String:
	var wind_max := int(cfg.get("second_wind_max_roll", 9))
	var break_max := int(cfg.get("breakdown_max_roll", 39))
	if roll <= wind_max:
		return "second_wind"
	if roll <= break_max:
		return "breakdown"
	return "holds"


static func station_eligible(game) -> bool:
	if game == null or not game.fun_enabled():
		return false
	var cfg: Dictionary = game.catalog.fun_balance.get("pressure", {})
	var w := int(game.week)
	if w < int(cfg.get("start_week", 4)):
		return false
	var fun: Dictionary = game.fun
	if int(fun.get("pressure_week_fired", 0)) == w:
		return false
	var last_w := int(fun.get("pressure_last_week", -99))
	if w - last_w < int(cfg.get("station_cooldown_weeks", 3)):
		return false
	var stressed := (
		int(game.hope) <= int(cfg.get("hope_max", 20))
		or int(game.discontent) >= int(cfg.get("discontent_min", 80))
		or (_food_buffer_weeks(game) < float(cfg.get("buffer_weeks_lt", 1.0)) and _air_buffer_weeks(game) < float(cfg.get("buffer_weeks_lt", 1.0)))
	)
	if not stressed:
		return false
	return not eligible_station_residents(game).is_empty()


static func eligible_station_residents(game) -> Array:
	var ids: Array = []
	for person in game.residents:
		var pid := str(person.get("id", ""))
		if pid == "" or game._is_child(person):
			continue
		if int(person.get("sick", 0)) > 0 or int(person.get("absent", 0)) > 0 or bool(person.get("on_run", false)):
			continue
		ids.append(pid)
	ids.sort()
	return ids


## Hook inside _night immediately before final production is credited.
static func resolve_station_night(game, produced: Dictionary) -> Dictionary:
	if not station_eligible(game):
		return {}
	var eligible := eligible_station_residents(game)
	if eligible.is_empty():
		return {}
	var cfg: Dictionary = game.catalog.fun_balance.get("pressure", {})
	var fun: Dictionary = game.fun
	var w := int(game.week)
	var pick_idx: int = game.fun_rng.randi_range(0, eligible.size() - 1)
	var pid := str(eligible[pick_idx])
	var roll: int = game.fun_rng.randi_range(0, 99)
	var kind := roll_outcome(roll, cfg)
	var person: Dictionary = game.people.get(pid, {})
	var fem := str(game.sex_of(person)) == "f"
	var pname := _person_name(person)

	fun["pressure_last_week"] = w
	fun["pressure_week_fired"] = w

	var effect := {"scope": "station", "roll": roll}
	var vo_trigger := ""
	if kind == "second_wind":
		var hope_gain := int(cfg.get("station_wind_hope", 3))
		game._add_hope(hope_gain, "second_wind")
		effect["hope"] = hope_gain
		vo_trigger = "pressure.surge.station_engineer" if _is_engineer(game, pid, person) else "pressure.surge.station"
		game.notices.append(Copy.fill("fun.pressure.wind_station", {"name": pname, "fem": fem}))
	elif kind == "breakdown":
		var cut := _apply_station_breakdown(game, produced, pid, int(cfg.get("station_break_output_loss", 2)))
		effect["room"] = str(cut.get("room_uid", ""))
		effect["resource"] = str(cut.get("key", ""))
		effect["lost"] = int(cut.get("lost", 0))
		if int(effect["lost"]) > 0:
			vo_trigger = "pressure.breakdown.station"
			game.notices.append(Copy.fill("fun.pressure.break_station", {
				"name": pname,
				"fem": fem,
				"room": str(cut.get("room_name", "")),
				"res": Copy.res(str(cut.get("key", ""))),
				"n": int(cut.get("lost", 0)),
			}))
	else:
		game.notices.append(Copy.fill("fun.pressure.holds", {"name": pname, "fem": fem}))

	var receipt := {
		"id": FunDirector.alloc_id(game),
		"week": w,
		"person_id": pid,
		"kind": kind,
		"effect": effect,
		"vo_trigger": vo_trigger,
		"applied": true,
		"acknowledged": false,
	}
	fun["pressure_result"] = receipt
	PlaytestLog.event("fun_pressure", {
		"week": w,
		"id": int(receipt.id),
		"scope": "station",
		"kind": kind,
		"roll": roll,
	})
	return receipt


## Party pressure check after combat/depth outcome is known, before committing injuries/loot.
## pre_sick_ids excludes pre-existing injuries while keeping new_injury_ids eligible for mitigation.
static func resolve_party_outcome(
	game,
	dispatch_id: String,
	roster_ids: Array,
	pre_sick_ids: Dictionary,
	new_injury_ids: Array,
	common_loot: Dictionary
) -> Dictionary:
	if game == null or not game.fun_enabled() or dispatch_id == "":
		return {}
	var cfg: Dictionary = game.catalog.fun_balance.get("pressure", {})
	var fun: Dictionary = game.fun
	var w := int(game.week)
	if int(fun.get("pressure_week_fired", 0)) == w:
		return {}
	var last_w := int(fun.get("pressure_last_week", -99))
	if w - last_w < int(cfg.get("station_cooldown_weeks", 3)):
		return {}
	var dispatches: Array = fun.get("pressure_dispatches", [])
	if dispatches.has(dispatch_id):
		return {}

	var eligible: Array = []
	var seen := {}
	for raw_id in roster_ids:
		var pid := str(raw_id)
		if pid == "" or seen.has(pid) or pre_sick_ids.has(pid):
			continue
		if not game.people.has(pid):
			continue
		var person: Dictionary = game.people[pid]
		if not game.residents.has(person) or game._is_child(person):
			continue
		seen[pid] = true
		eligible.append(pid)
	eligible.sort()
	if eligible.is_empty():
		return {}

	dispatches.append(dispatch_id)
	if dispatches.size() > 64:
		dispatches = dispatches.slice(dispatches.size() - 64)
	fun["pressure_dispatches"] = dispatches
	fun["pressure_last_week"] = w
	fun["pressure_week_fired"] = w

	var pick_idx: int = game.fun_rng.randi_range(0, eligible.size() - 1)
	var pid := str(eligible[pick_idx])
	var roll: int = game.fun_rng.randi_range(0, 99)
	var kind := roll_outcome(roll, cfg)
	var person: Dictionary = game.people.get(pid, {})
	var fem := str(game.sex_of(person)) == "f"
	var pname := _person_name(person)

	var pre_injuries := new_injury_ids.duplicate()
	var post_injuries := new_injury_ids.duplicate()
	var saved_id := ""
	var effect := {
		"scope": "party",
		"dispatch_id": dispatch_id,
		"roll": roll,
		"pre_injuries": pre_injuries,
		"post_injuries": post_injuries,
		"saved_person_id": "",
		"hope": 0,
		"loot_lost": 0,
	}
	var vo_trigger := ""

	if kind == "second_wind":
		if not post_injuries.is_empty():
			saved_id = str(post_injuries[0])
			post_injuries.remove_at(0)
			effect["post_injuries"] = post_injuries.duplicate()
			effect["saved_person_id"] = saved_id
			new_injury_ids.clear()
			for rem in post_injuries:
				new_injury_ids.append(rem)
			vo_trigger = "pressure.surge.injury_prevented"
			game.notices.append(Copy.fill("fun.pressure.wind_saved", {"name": pname, "fem": fem}))
		else:
			var fallback_hope := int(cfg.get("party_wind_fallback_hope", 2))
			game._add_hope(fallback_hope, "second_wind")
			effect["hope"] = fallback_hope
			vo_trigger = "pressure.surge.party_hope"
			game.notices.append(Copy.fill("fun.pressure.wind_party", {"name": pname, "fem": fem}))
	elif kind == "breakdown":
		var drop_cap := int(cfg.get("party_break_loot_loss", 2))
		var dropped := _trim_common_loot(common_loot, drop_cap)
		effect["loot_lost"] = dropped
		if dropped > 0:
			vo_trigger = "pressure.breakdown.party"
			game.notices.append(Copy.fill("fun.pressure.break_party", {"name": pname, "fem": fem, "n": dropped}))
	else:
		game.notices.append(Copy.fill("fun.pressure.holds", {"name": pname, "fem": fem}))

	var receipt := {
		"id": FunDirector.alloc_id(game),
		"week": w,
		"person_id": pid,
		"kind": kind,
		"effect": effect,
		"vo_trigger": vo_trigger,
		"applied": true,
		"acknowledged": false,
	}
	fun["pressure_result"] = receipt
	PlaytestLog.event("fun_pressure", {
		"week": w,
		"id": int(receipt.id),
		"scope": "party",
		"kind": kind,
		"roll": roll,
	})
	return receipt


static func _apply_station_breakdown(game, produced: Dictionary, pid: String, max_loss: int) -> Dictionary:
	var candidates: Array = []
	var dark := WeekForecast.dark_rooms(game)
	for room in game.rooms:
		var rtype := str(room.get("type", ""))
		var defin: Dictionary = game.catalog.rooms.get(rtype, {})
		var base: Dictionary = defin.get("base", {})
		for key in ["food", "air", "power", "materials"]:
			if not base.has(key) or int(produced.get(key, 0)) <= 0:
				continue
			var y: Dictionary = WeekForecast.room_yield(game, room, key, dark)
			if int(y.get("amount", 0)) <= 0:
				continue
			candidates.append({
				"uid": str(room.get("uid", "")),
				"has_person": (room.get("staff", []) as Array).has(pid),
				"key": key,
				"room_amount": int(y.amount),
				"name": Copy.t(str(defin.get("name", rtype))),
			})
	if candidates.is_empty():
		return {"lost": 0}
	candidates.sort_custom(func(a, b):
		if bool(a.has_person) != bool(b.has_person):
			return bool(a.has_person)
		return str(a.uid) < str(b.uid)
	)
	var pick: Dictionary = candidates[0]
	var key := str(pick.key)
	var avail := mini(int(produced.get(key, 0)), int(pick.room_amount))
	var loss := clampi(mini(max_loss, avail), 0, int(produced.get(key, 0)))
	produced[key] = maxi(0, int(produced.get(key, 0)) - loss)
	return {
		"room_uid": str(pick.uid),
		"room_name": str(pick.name),
		"key": key,
		"lost": loss,
	}


static func _trim_common_loot(loot: Dictionary, max_loss: int) -> int:
	var left := max_loss
	var dropped := 0
	for _step in max_loss:
		if left <= 0:
			break
		var food := int(loot.get("food", 0))
		var mats := int(loot.get("materials", 0))
		if food <= 0 and mats <= 0:
			break
		if food >= mats and food > 0:
			loot["food"] = food - 1
		else:
			loot["materials"] = mats - 1
		dropped += 1
		left -= 1
	return dropped


static func _food_buffer_weeks(game) -> float:
	var need := maxi(1, int(game.food_need()))
	return float(int(game.stock.get("food", 0))) / float(need)


static func _air_buffer_weeks(game) -> float:
	var need := maxi(1, int(game.air_need()))
	return float(int(game.stock.get("air", 0))) / float(need)


static func _is_engineer(game, pid: String, person: Dictionary) -> bool:
	for room in game.rooms:
		var rtype := str(room.get("type", ""))
		if (rtype == "generator" or rtype == "workshop") and (room.get("staff", []) as Array).has(pid):
			return true
	var tech := int(person.get("skills", {}).get("tech", 0))
	return tech >= 3


static func _person_name(person: Dictionary) -> String:
	if Copy.ru() and str(person.get("name_ru", "")) != "":
		return str(person.name_ru)
	return Copy.person(str(person.get("name", "")))
