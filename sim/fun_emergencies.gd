class_name FunEmergencies
extends RefCounted

## Temporary emergency levers with visible delayed bills (docs/fun_upgrade_spec.md section 4).
## One activation per week, 3-week per-lever cooldown, max 2 unresolved debt rows.

const LEVERS := ["overtime", "ration_cut", "forced_salvage"]


static func unresolved_debts(game) -> Array:
	var out: Array = []
	if game == null or not game.fun_enabled():
		return out
	for row in game.fun.get("debts", []):
		if row is Dictionary and not bool(row.get("applied", false)):
			out.append(row)
	return out


static func ration_cut_saved_tonight(game) -> int:
	if game == null or not game.fun_enabled():
		return 0
	var active: Dictionary = game.fun.get("ration_cut_tonight", {})
	if int(active.get("week", 0)) != int(game.week):
		return 0
	return maxi(0, int(active.get("saved", 0)))


static func lever_def(game, lever_id: String) -> Dictionary:
	if game == null or game.catalog == null:
		return {}
	for row in game.catalog.fun_emergencies.get("levers", []):
		if row is Dictionary and str(row.get("id", "")) == lever_id:
			return row
	return {}


## Read-only detached preview. Zero RNG draws and zero state mutation.
static func preview(game, lever_id: String, target_id: String = "") -> Dictionary:
	var out := {
		"ok": false,
		"lever": lever_id,
		"target_id": target_id,
		"reason": "",
		"due_weeks": [],
		"saved_food": 0,
		"push_pct": 0,
		"title": "",
		"relief_text": "",
		"bill_text": "",
	}
	if game == null or not game.fun_enabled() or not LEVERS.has(lever_id):
		out.reason = "disabled"
		return out
	var defin := lever_def(game, lever_id)
	if defin.is_empty():
		out.reason = "unknown"
		return out
	var cfg: Dictionary = game.catalog.fun_balance.get("emergencies", {})
	var cooldown_span := int(cfg.get("same_lever_cooldown", 3))
	var max_debts := int(cfg.get("max_active_debts", 2))
	var fun: Dictionary = game.fun
	var w := int(game.week)
	out.title = _loc(defin.get("title", {}))
	out.relief_text = _fill_loc(defin.get("relief", {}), {"pct": int(round(float(cfg.get("ration_cut_pct", 0.2)) * 100.0)),
		"max": int(cfg.get("ration_cut_max_saved", 6)), "mats": int(cfg.get("salvage_materials_now", 6))})

	if int(fun.get("emergency_week", 0)) == w:
		out.reason = Copy.t("fun.lever.used_week")
		return out
	var open_debts := unresolved_debts(game)
	if open_debts.size() >= max_debts:
		out.reason = Copy.t("fun.lever.cap_debts")
		return out
	var used_map: Dictionary = fun.get("emergency_used", {})
	if used_map.has(lever_id):
		var last_w := int(used_map[lever_id])
		if w - last_w < cooldown_span:
			out.reason = Copy.fill("fun.lever.cooldown", {"w": last_w + cooldown_span})
			return out

	match lever_id:
		"overtime":
			var room := _pick_overtime_room(game, target_id)
			if room.is_empty():
				out.reason = Copy.t("fun.lever.no_room")
				return out
			var uid := str(room.get("uid", ""))
			var pprev: Dictionary = game.push_preview(uid)
			if not bool(pprev.get("ok", false)):
				out.reason = Copy.t("fun.lever.no_room")
				return out
			out.ok = true
			out.target_id = uid
			out.push_pct = int(pprev.get("pct", 0))
			out.due_weeks = [w + 1]
			var rname := Copy.t(str(game.catalog.rooms.get(str(room.type), {}).get("name", str(room.type))))
			out.relief_text = Copy.fill("fun.lever.target_room", {"room": rname, "pct": out.push_pct}) + " · " + out.relief_text
			out.bill_text = _fill_loc(defin.get("bill", {}), {"w1": w + 1, "w2": w + 2, "person": "", "d1": int(cfg.get("overtime_w1_discontent", 3))})
		"ration_cut":
			if open_debts.size() + 2 > max_debts:
				out.reason = Copy.t("fun.lever.cap_debts")
				return out
			if game._law_on("rationing") or game._law_on("soup_line") or ration_cut_saved_tonight(game) > 0:
				out.reason = Copy.t("fun.lever.no_ration")
				return out
			var base_need: int = game.base_food_need()
			var min_need := int(cfg.get("ration_cut_min_need", 5))
			if base_need < min_need:
				out.reason = Copy.t("fun.lever.no_ration")
				return out
			var pct := float(cfg.get("ration_cut_pct", 0.2))
			var cap_save := int(cfg.get("ration_cut_max_saved", 6))
			var saved := mini(cap_save, int(floor(float(base_need) * pct)))
			if saved <= 0:
				out.reason = Copy.t("fun.lever.no_ration")
				return out
			out.ok = true
			out.saved_food = saved
			out.due_weeks = [w + 1, w + 2]
			out.relief_text = Copy.fill("fun.lever.target_food", {"n": saved}) + " · " + out.relief_text
			out.bill_text = _fill_loc(defin.get("bill", {}), {"w1": w + 1, "w2": w + 2, "person": "", "hope": -int(cfg.get("ration_w1_hope", -2)), "d1": int(cfg.get("ration_w1_discontent", 3)), "d2": int(cfg.get("ration_w2_discontent", 2))})
		"forced_salvage":
			var pid := _pick_salvage_worker(game, target_id)
			if pid == "":
				out.reason = Copy.t("fun.lever.no_worker")
				return out
			var pname := _person_label(game, pid)
			out.ok = true
			out.target_id = pid
			out.due_weeks = [w + 1]
			out.relief_text = Copy.fill("fun.lever.target_person", {"person": pname, "mats": int(cfg.get("salvage_materials_now", 6))}) + " · " + out.relief_text
			out.bill_text = _fill_loc(defin.get("bill", {}), {"w1": w + 1, "w2": w + 2, "person": pname, "d1": int(cfg.get("salvage_w1_discontent", 4))})
	return out


static func activate(game, lever_id: String, target_id: String = "") -> bool:
	var prev := preview(game, lever_id, target_id)
	if not bool(prev.get("ok", false)):
		return false
	var cfg: Dictionary = game.catalog.fun_balance.get("emergencies", {})
	var fun: Dictionary = game.fun
	var w := int(game.week)
	var actual_target := str(prev.get("target_id", ""))

	match lever_id:
		"overtime":
			# Decorate existing room push so yield, risk, and push_weeks stay unified.
			if not game._apply_push(actual_target):
				return false
			var debt_ot := {
				"id": FunDirector.alloc_id(game),
				"kind": "overtime",
				"lever": "overtime",
				"created_week": w,
				"due_week": w + 1,
				"payload": {
					"room": actual_target,
					"discontent": int(cfg.get("overtime_w1_discontent", 3)),
				},
				"applied": false,
			}
			(fun["debts"] as Array).append(debt_ot)
		"ration_cut":
			var saved := int(prev.get("saved_food", 0))
			fun["ration_cut_tonight"] = {"week": w, "saved": saved}
			game.decisions += 1
			var d1 := {
				"id": FunDirector.alloc_id(game),
				"kind": "ration_cut",
				"lever": "ration_cut",
				"created_week": w,
				"due_week": w + 1,
				"payload": {
					"hope": int(cfg.get("ration_w1_hope", -2)),
					"discontent": int(cfg.get("ration_w1_discontent", 3)),
				},
				"applied": false,
			}
			var d2 := {
				"id": FunDirector.alloc_id(game),
				"kind": "ration_cut_tail",
				"lever": "ration_cut",
				"created_week": w,
				"due_week": w + 2,
				"payload": {
					"discontent": int(cfg.get("ration_w2_discontent", 2)),
				},
				"applied": false,
			}
			(fun["debts"] as Array).append(d1)
			(fun["debts"] as Array).append(d2)
		"forced_salvage":
			if not game.people.has(actual_target):
				return false
			var person: Dictionary = game.people[actual_target]
			var gain := int(cfg.get("salvage_materials_now", 6))
			var away_weeks := int(cfg.get("salvage_absent_weeks", 2))
			game._unassign(actual_target)
			person.absent = away_weeks
			game.stock.materials = int(game.stock.materials) + gain
			game.decisions += 1
			var debt_sv := {
				"id": FunDirector.alloc_id(game),
				"kind": "forced_salvage",
				"lever": "forced_salvage",
				"created_week": w,
				"due_week": w + 1,
				"payload": {
					"person": actual_target,
					"discontent": int(cfg.get("salvage_w1_discontent", 4)),
				},
				"applied": false,
			}
			(fun["debts"] as Array).append(debt_sv)

	fun["emergency_week"] = w
	var used_map: Dictionary = fun.get("emergency_used", {})
	used_map[lever_id] = w
	fun["emergency_used"] = used_map
	fun["last_emergency_Event"] = {"id": FunDirector.alloc_id(game), "lever": lever_id, "week": w}
	game._log("EMERGENCY %s %s" % [lever_id, actual_target], true)
	PlaytestLog.event("fun_choice", {"kind": "emergency", "id": lever_id, "week": w})
	return true


## Resolves due emergency debts at _dawn_after_orders of W+1 / W+2 before new choices.
static func apply_due_debts(game) -> Array:
	var applied_now: Array = []
	if game == null or not game.fun_enabled():
		return applied_now
	var w := int(game.week)
	var debts: Array = game.fun.get("debts", [])
	for row in debts:
		if not (row is Dictionary) or bool(row.get("applied", false)):
			continue
		if int(row.get("due_week", 999)) > w:
			continue
		row["applied"] = true
		var payload: Dictionary = row.get("payload", {})
		var hope_d := int(payload.get("hope", 0))
		var dis_d := int(payload.get("discontent", 0))
		if hope_d != 0:
			game._add_hope(hope_d, "emergency_bill")
		if dis_d != 0:
			game._add_discontent(dis_d, "emergency_bill")
		var lever_id := str(row.get("lever", row.get("kind", "")))
		var defin := lever_def(game, lever_id)
		var title := _loc(defin.get("title", {})) if not defin.is_empty() else lever_id
		game.notices.append(Copy.fill("fun.lever.debt_paid", {"detail": title}))
		game._log("DEBT paid %s #%d" % [str(row.get("kind", "")), int(row.get("id", 0))], true)
		PlaytestLog.event("fun_debt_paid", {
			"week": w,
			"id": int(row.get("id", 0)),
			"kind": str(row.get("kind", "")),
			"hope": hope_d,
			"discontent": dis_d,
		})
		applied_now.append(row.duplicate(true))
	return applied_now


## Records any unpaid obligations into the chronicle when a campaign ends early.
static func stamp_unpaid_chronicle(game) -> void:
	if game == null or not game.fun_enabled():
		return
	var seen := {}
	for row in unresolved_debts(game):
		var did := int(row.get("id", 0))
		if seen.has(did):
			continue
		seen[did] = true
		var lever_id := str(row.get("lever", row.get("kind", "")))
		var defin := lever_def(game, lever_id)
		var title_en := str(defin.get("title", {}).get("en", lever_id))
		var title_ru := str(defin.get("title", {}).get("ru", title_en))
		game._note_moment("emergency_unpaid", {
			"week": int(row.get("created_week", int(game.week))),
			"due": int(row.get("due_week", int(game.week) + 1)),
			"title_en": title_en,
			"title_ru": title_ru,
		}, 3)


static func eligible_overtime_rooms(game) -> Array:
	var out: Array = []
	for room in game.rooms:
		var uid := str(room.get("uid", ""))
		var pprev: Dictionary = game.push_preview(uid)
		if bool(pprev.get("ok", false)):
			out.append(room)
	return out


static func eligible_salvage_workers(game) -> Array:
	var ids: Array = []
	var busy := {}
	for room in game.rooms:
		for sid in room.get("staff", []):
			busy[str(sid)] = true
	for job in [game.dig, game.clear, game.build]:
		for wid in job.get("workers", []):
			busy[str(wid)] = true
	var locked: Array = game._locked_ids()
	for person in game.residents:
		var pid := str(person.get("id", ""))
		if pid == "" or busy.has(pid) or locked.has(pid):
			continue
		if game._is_child(person) or game._is_council(pid) or str(game.governor_of(pid)) != "":
			continue
		if int(person.get("sick", 0)) > 0 or int(person.get("absent", 0)) > 0 or bool(person.get("on_run", false)):
			continue
		if NightRuns.party_blocked(game, pid):
			continue
		ids.append(pid)
	ids.sort()
	return ids


static func _pick_overtime_room(game, target_id: String) -> Dictionary:
	var eligible := eligible_overtime_rooms(game)
	if eligible.is_empty():
		return {}
	if target_id != "":
		for room in eligible:
			if str(room.get("uid", "")) == target_id:
				return room
		return {}
	return eligible[0]


static func _pick_salvage_worker(game, target_id: String) -> String:
	var ids := eligible_salvage_workers(game)
	if ids.is_empty():
		return ""
	if target_id != "":
		return target_id if ids.has(target_id) else ""
	return str(ids[0])


static func _person_label(game, pid: String) -> String:
	if not game.people.has(pid):
		return pid
	var person: Dictionary = game.people[pid]
	if Copy.ru() and str(person.get("name_ru", "")) != "":
		return str(person.name_ru)
	return Copy.person(str(person.get("name", pid)))


static func _loc(pack: Dictionary) -> String:
	if Copy.ru() and str(pack.get("ru", "")) != "":
		return str(pack.ru)
	return str(pack.get("en", ""))


## When an emergency is the right call this week, the same rule the careful bot plays by:
## "hold" while discontent is over 50 or the revolt warning shows (a bill landing within two weeks can tip a revolt),
## "ration_cut" when stock plus this week's harvest will not feed everyone and hope is 35 or more,
## "forced_salvage" when materials are under 3 and the stores hold two weeks of food, "" otherwise (not worth it).
static func advice(game) -> String:
	if game == null:
		return ""
	if int(game.discontent) > 50 or not (game.revolt_warning(true) as Dictionary).is_empty():
		return "hold"
	var need := int(game.food_need())
	if need - int(game.stock.get("food", 0)) - int(game.output_of("food")) > 0 and int(game.hope) >= 35:
		return "ration_cut"
	if int(game.stock.get("materials", 0)) < 3 and int(game.stock.get("food", 0)) >= need * 2:
		return "forced_salvage"
	return ""


static func _fill_loc(pack: Dictionary, vars: Dictionary) -> String:
	var line := _loc(pack)
	for k in vars:
		line = line.replace("{%s}" % str(k), str(vars[k]))
	return line
