class_name OriginCampaign
extends RefCounted

## "From One Room" progressive campaign mode (docs/narrative_and_onboarding_audit.md).
## Simulation default remains "classic" so all 60-seed parity and legacy tests stay untouched.

const ORIGIN_ROSTER := [
	"jonah", "inez", "mara",
	"ruth", "nora",
	"chris", "mina", "kim", "drew", "ann",
]

const PROLOGUE_CHOICES := ["haul_meds", "haul_rations", "haul_tools"]

const TEMP_HOUSING := 10
const TEMP_STORAGE := {
	"food": 24,
	"air": 18,
	"materials": 40,
}
const START_STOCK := {
	"air": 12,
	"food": 18,
	"power": 20,
	"materials": 24,
	"tokens": 12,
}

const CLOSED_GATE_BLOCKED_EVENTS := [
	"desertion", "desertion_next",
	"toll", "toll_next", "toll_last",
	"loan", "loan_next",
	"refugees", "refugees_next",
	"knock", "knock_next", "knock_last",
	"smuggler", "smuggler_next",
	"market_food", "market_next",
	"preacher", "preacher_next",
]


static func normalize_origin(raw: String) -> String:
	var clean := raw.strip_edges().to_lower()
	if clean == "from_one":
		return "from_one"
	return "classic"


static func is_from_one(game) -> bool:
	return game != null and str(game.flags.get("campaign_origin", "classic")) == "from_one"


static func phase(game) -> int:
	if not is_from_one(game):
		return 0
	return clampi(int(game.flags.get("origin_phase", 1)), 1, 5)


static func prologue_closed_gate(game) -> bool:
	return is_from_one(game) and phase(game) <= 3


static func temp_housing_active(game) -> bool:
	return is_from_one(game) and phase(game) <= 4


static func temp_storage_active(game) -> bool:
	return is_from_one(game) and phase(game) <= 4


static func effective_housing(game, real_beds: int) -> int:
	if temp_housing_active(game):
		return maxi(real_beds, TEMP_HOUSING)
	return real_beds


static func temp_housing_bonus(game, real_beds: int) -> int:
	if not temp_housing_active(game):
		return 0
	return maxi(0, TEMP_HOUSING - real_beds)


static func effective_storage_cap(game, key: String, real_cap: int) -> int:
	if temp_storage_active(game) and TEMP_STORAGE.has(key):
		return maxi(real_cap, int(TEMP_STORAGE[key]))
	return real_cap


static func temp_storage_bonus(game, key: String, real_cap: int) -> int:
	return maxi(0, effective_storage_cap(game, key, real_cap) - real_cap)


static func begin_flags(game) -> void:
	game.flags["narrative_v1"] = true
	game.flags["campaign_origin"] = "from_one"
	game.flags["origin_phase"] = 1


static func apply_start_stock(game, start: Dictionary) -> void:
	game.stock = {
		"air": int(START_STOCK.air),
		"food": int(START_STOCK.food),
		"power": int(START_STOCK.power),
		"materials": int(START_STOCK.materials),
		"tokens": int(START_STOCK.tokens),
		"influence": int(start.get("influence", 10)),
		"blueprints": 0,
	}


static func trim_initial_roster(game) -> void:
	var keep := {}
	for id in ORIGIN_ROSTER:
		keep[str(id)] = true
	var trimmed: Array = []
	var map := {}
	for person in game.residents:
		var pid := str(person.get("id", ""))
		if not keep.has(pid):
			continue
		trimmed.append(person)
		map[pid] = person
	game.residents = trimmed
	game.people = map
	var seats: Array = []
	for seat in game.council:
		if map.has(str(seat.get("id", ""))):
			seats.append(seat)
	game.council = seats


static func init_grid_from_one(game) -> void:
	var levels := int(game.catalog.grid.levels)
	var width := int(game.catalog.grid.cells)
	for level in levels:
		for cell in width:
			game.cells[game._ck(level, cell)] = {
				"level": level, "cell": cell, "dug": false, "room": "",
				"find": "", "flooded": false, "walled": false,
			}
	for find in game.catalog.grid.finds:
		var key: String = game._ck(int(find.level), int(find.cell))
		if game.cells.has(key):
			game.cells[key].find = str(find.find)
	for open in game.catalog.grid.open:
		var okey: String = game._ck(int(open.level), int(open.cell))
		if game.cells.has(okey):
			game.cells[okey].dug = true
	# Only the core generator at Level 1, Cell 2 starts lit; all other open bays are unbuilt.
	game._place_room("generator", 1, 2)


static func start_dawn_cards(game) -> void:
	if not is_from_one(game):
		return
	game.audience = {}
	# Remove any premature random dawn events rolled before narrative orientation.
	var kept: Array = []
	for ev in game.pending:
		var eid := str(ev.get("id", ""))
		if eid in ["narrative_silence", "narrative_neighbors", "origin_p1_air"]:
			kept.append(ev)
	game.pending = kept
	for id in ["origin_p1_air", "narrative_neighbors", "narrative_silence"]:
		_push_front_unique(game, id)


## Resolves the 4-scene fullscreen prologue choice and clears the duplicate intro cards
## so the player enters the 1-room station directly with zero redundant modal popups.
static func complete_prologue(game, choice_id: String = "haul_meds") -> void:
	if not is_from_one(game):
		return
	if bool(game.flags.get("prologue_seen", false)):
		return
	var pick := choice_id if PROLOGUE_CHOICES.has(choice_id) else "haul_meds"
	game.flags["prologue_seen"] = true
	game.flags["prologue_choice"] = pick
	game.flags["narrative_premise"] = true
	game.flags["narrative_factions"] = true
	game.flags["origin_p1_briefed"] = true
	game.flags["narrative_done_narrative_silence"] = true
	game.flags["narrative_done_narrative_neighbors"] = true
	game.flags["narrative_done_origin_p1_air"] = true

	var rest: Array = []
	for ev in game.pending:
		var eid := str(ev.get("id", ""))
		if eid in ["narrative_silence", "narrative_neighbors", "origin_p1_air"]:
			continue
		rest.append(ev)
	game.pending = rest

	match pick:
		"haul_meds":
			game.flags["medkits"] = true
			game._add_hope(2, "prologue")
			game._note(
				"Ruth saved her trauma satchel at the bulkhead: medkits ready, +2 hope.",
				"Рут спасла медицинскую сумку у шлюза: аптечки готовы, +2 к надежде."
			)
		"haul_rations":
			game.stock.food = mini(game.storage_cap("food"), int(game.stock.get("food", 0)) + 4)
			game._add_discontent(-1, "prologue")
			game._note(
				"Salty Maggie's kettle crate hauled inside: +4 food, spirits steadied.",
				"Котельный ящик Солёной Мэгги втащен внутрь: +4 еды, напряжение спало."
			)
		"haul_tools":
			game.stock.materials = mini(game.storage_cap("materials"), int(game.stock.get("materials", 0)) + 4)
			game.stock.power = int(game.stock.get("power", 0)) + 2
			game._note(
				"Mara's splice chest and batteries hauled inside: +4 materials, +2 power.",
				"Ящик Мары с кабелем и батареями спасён у шлюза: +4 материалов, +2 энергии."
			)


static func _push_front_unique(game, event_id: String) -> void:
	for i in game.pending.size():
		if str(game.pending[i].get("id", "")) == event_id:
			var existing: Dictionary = game.pending[i]
			game.pending.remove_at(i)
			game.pending.push_front(existing)
			return
	var ev: Dictionary = game._event_by_id(event_id)
	if ev.is_empty():
		return
	if game._present_event(ev):
		game.pending.push_front(game.pending.pop_back())


static func _queue_once(game, event_id: String, to_front: bool = true) -> void:
	if game.flags.has("narrative_done_" + event_id):
		return
	for ev in game.pending:
		if str(ev.get("id", "")) == event_id:
			return
	var tmpl: Dictionary = game._event_by_id(event_id)
	if tmpl.is_empty():
		return
	if game._present_event(tmpl):
		if to_front:
			game.pending.push_front(game.pending.pop_back())


static func has_staffed_room(game, room_type: String) -> bool:
	for room in game.rooms:
		if str(room.get("type", "")) != room_type:
			continue
		if bool(room.get("offline", false)) or bool(room.get("switched_off", false)):
			continue
		var staff: Array = room.get("staff", [])
		if not staff.is_empty():
			return true
	return false


static func has_paired_cell(game, level: int, cell: int) -> bool:
	if not is_from_one(game):
		return false
	var proj = game.flags.get("origin_project", null)
	if not (proj is Dictionary):
		return false
	return int(proj.get("level", -1)) == level and int(proj.get("cell", -1)) == cell


static func paired_companion_type(game, build_type: String) -> String:
	if not is_from_one(game) or phase(game) != 2:
		return ""
	if game.flags.has("origin_project"):
		return ""
	if build_type == "hydroponics" and int(game.room_count("quarters")) == 0:
		return "quarters"
	if build_type == "quarters" and int(game.room_count("hydroponics")) == 0:
		return "hydroponics"
	return ""


static func pick_companion_spot(game, comp_type: String, skip_level: int, skip_cell: int) -> Dictionary:
	var preferred := [0, 0] if comp_type == "quarters" else [1, 1]
	var pkey: String = game._ck(int(preferred[0]), int(preferred[1]))
	if (int(preferred[0]) != skip_level or int(preferred[1]) != skip_cell) and game.cells.has(pkey):
		var pcell: Dictionary = game.cells[pkey]
		if game._cell_buildable(pcell):
			return pcell
	for key in game.cells:
		var cell: Dictionary = game.cells[key]
		if int(cell.level) == skip_level and int(cell.cell) == skip_cell:
			continue
		if game._cell_buildable(cell):
			return cell
	return {}


static func paired_preview(game, build_type: String, level: int, cell: int) -> Dictionary:
	var comp := paired_companion_type(game, build_type)
	if comp == "" or not game.catalog.rooms.has(comp) or not game.catalog.rooms.has(build_type):
		return {}
	var spot2 := pick_companion_spot(game, comp, level, cell)
	if spot2.is_empty():
		return {}
	var base_cost := int(game.catalog.rooms[build_type].materials)
	var escrow := int(game.catalog.rooms[comp].materials)
	return {
		"companion": comp,
		"companion_name": str(game.catalog.rooms[comp].name),
		"level": int(spot2.level),
		"cell": int(spot2.cell),
		"escrow": escrow,
		"total_materials": base_cost + escrow,
		"affordable": int(game.stock.get("materials", 0)) >= base_cost + escrow,
	}


static func on_build_started(game, build_type: String, level: int, cell: int) -> void:
	if not is_from_one(game) or phase(game) != 2:
		return
	var comp := paired_companion_type(game, build_type)
	if comp == "" or not game.catalog.rooms.has(comp):
		return
	var escrow := int(game.catalog.rooms[comp].materials)
	if int(game.stock.get("materials", 0)) < escrow:
		return
	var spot2 := pick_companion_spot(game, comp, level, cell)
	if spot2.is_empty():
		return
	game.stock.materials = int(game.stock.materials) - escrow
	game.flags["origin_project"] = {
		"type": comp,
		"level": int(spot2.level),
		"cell": int(spot2.cell),
		"escrow": escrow,
	}
	var cname := str(game.catalog.rooms[comp].name)
	game._note(
		"Paired restoration queued: %s (%d materials in escrow)." % [cname, escrow],
		"Парное восстановление: %s (%d материалов в резерве)." % [Copy.t(cname), escrow]
	)


static func on_build_cancelled(game) -> void:
	var proj = game.flags.get("origin_project", null)
	if not (proj is Dictionary):
		return
	var escrow := maxi(0, int(proj.get("escrow", 0)))
	game.stock.materials = int(game.stock.get("materials", 0)) + escrow
	game.flags.erase("origin_project")
	if escrow > 0:
		game._note(
			"Paired restoration cancelled: +%d materials refunded." % escrow,
			"Парное восстановление отменено: возвращено +%d материалов." % escrow
		)


static func on_build_finished(game) -> void:
	var proj = game.flags.get("origin_project", null)
	if proj is Dictionary:
		var ctype := str(proj.get("type", ""))
		var clevel := int(proj.get("level", -1))
		var ccell := int(proj.get("cell", -1))
		game.flags.erase("origin_project")
		var key: String = game._ck(clevel, ccell)
		if game.catalog.rooms.has(ctype) and game.cells.has(key) and bool(game.cells[key].dug) and str(game.cells[key].room) == "":
			game._place_room(ctype, clevel, ccell)
			game._log("%s is finished" % str(game.catalog.rooms[ctype].name))
			game._journal("built", {"type": ctype})
	check_progression(game)


static func transfer_preview(game) -> Dictionary:
	var real_beds: int = game.real_housing()
	var stores := {}
	for key in ["food", "air", "materials"]:
		var rcap: int = game.real_storage_cap(key)
		var have := int(game.stock.get(key, 0))
		stores[key] = {
			"have": have,
			"permanent_cap": rcap,
			"temp_bonus": temp_storage_bonus(game, key, rcap),
			"overflow_if_retired": maxi(0, have - rcap),
		}
	return {
		"real_beds": real_beds,
		"temp_beds": temp_housing_bonus(game, real_beds),
		"population": game.residents.size(),
		"stores": stores,
	}


static func check_progression(game) -> void:
	if not is_from_one(game):
		return
	var guard_loop := 0
	while guard_loop < 5:
		guard_loop += 1
		var p := phase(game)
		if p == 1:
			if not game.flags.has("narrative_factions"):
				return
			if not has_staffed_room(game, "air_filter"):
				return
			game.flags["origin_phase"] = 2
			game.flags["origin_phase_cue"] = 2
			if not game.flags.has("origin_cart_mat"):
				game.flags["origin_cart_mat"] = true
				game.stock.materials = mini(game.storage_cap("materials"), int(game.stock.get("materials", 0)) + 12)
				game._note(
					"Mara wipes the soot off her face: clean air is flowing, and the siding cart yielded +12 materials.",
					"Мара вытирает сажу с лица: по залу пошёл чистый воздух, а вагончик на отстое дал +12 материалов."
				)
			_queue_once(game, "origin_p2_food_bunks", false)
		elif p == 2:
			if not has_staffed_room(game, "hydroponics") or int(game.room_count("quarters")) < 1:
				return
			game.flags["origin_phase"] = 3
			game.flags["origin_phase_cue"] = 3
			if not game.flags.has("origin_locker_mat"):
				game.flags["origin_locker_mat"] = true
				game.stock.materials = mini(game.storage_cap("materials"), int(game.stock.get("materials", 0)) + 12)
				game._note(
					"Ruth rolls up the last floor mats as real bunks fill; Jonah pries +12 materials from a traction locker.",
					"Рут убирает настилы с холодного бетона в жилой отсек; Джона достаёт +12 материалов из тягового шкафа."
				)
			_queue_once(game, "origin_p3_workshop", false)
		elif p == 3:
			if int(game.room_count("workshop")) < 1:
				return
			if not game.flags.has("narrative_done_st1_first_paper"):
				_queue_once(game, "st1_first_paper", false)
				return
			game.flags["origin_phase"] = 4
			game.flags["origin_phase_cue"] = 4
			if not game.flags.has("origin_gate_mat"):
				game.flags["origin_gate_mat"] = true
				game.stock.materials = mini(game.storage_cap("materials"), int(game.stock.get("materials", 0)) + 6)
				game._note(
					"Jonah cuts the weld on the Coney bulkhead (+6 materials salvaged) and lights the main Platform.",
					"Джона срезает сварной шов на гермоворотах (+6 материалов) и включает свет на главной платформе."
				)
			if int(game.room_count("platform")) == 0:
				_restore_platform(game)
			_queue_once(game, "origin_p4_gate_radio", false)
		elif p == 4:
			if int(game.room_count("platform")) < 1 or not has_staffed_room(game, "radio"):
				return
			var preview := transfer_preview(game)
			game.flags["origin_phase"] = 5
			game.flags["origin_phase_cue"] = 5
			game.flags["origin_complete_week"] = int(game.week)
			if game.squads.has(game.player):
				game.squads[game.player].guard = true
			var lost_parts: PackedStringArray = []
			for key in ["food", "air", "materials"]:
				var cap: int = game.storage_cap(key)
				var have := int(game.stock.get(key, 0))
				if have > cap:
					lost_parts.append("%s %d" % [key, have - cap])
					game.stock[key] = cap
			if lost_parts.is_empty():
				game._note(
					"Inez locks onto Brooklyn's carrier frequencies. Temporary crates retired into permanent bays (%d beds ready)." % int(preview.real_beds),
					"Инес ловит частоты станций Бруклина. Временные ящики перенесены в постоянные отсеки (мест: %d)." % int(preview.real_beds)
				)
			else:
				game._note(
					"Subway network online; permanent bays active, unstored crate overflow lost (%s)." % ", ".join(lost_parts),
					"Сеть метро открыта; постоянные отсеки активны, излишек вне складов потерян (%s)." % ", ".join(lost_parts)
				)
			return
		else:
			return


static func _restore_platform(game) -> void:
	var target_level := 1
	var target_cell := 0
	var pkey: String = game._ck(target_level, target_cell)
	if not game.cells.has(pkey) or not game._cell_buildable(game.cells[pkey]):
		var alt: Dictionary = game._first_build_cell()
		if alt.is_empty():
			return
		target_level = int(alt.level)
		target_cell = int(alt.cell)
	game._place_room("platform", target_level, target_cell)
	game._journal("built", {"type": "platform"})
	game._note(
		"Station gate and platform restored (+12 permanent bunks).",
		"Станционные ворота и платформа восстановлены (+12 постоянных мест)."
	)


## Rooms of this type that are finished: room_count() also counts the one still being built.
static func _built(game, type: String) -> int:
	var n := int(game.room_count(type))
	if not game.build.is_empty() and str(game.build.get("type", "")) == type:
		n -= 1
	return n


static func next_task_text(game, ru: bool = false) -> String:
	if not is_from_one(game):
		return ""
	var p := phase(game)
	match p:
		1:
			if _built(game, "air_filter") == 0:
				if not game.build.is_empty() and str(game.build.get("type", "")) == "air_filter":
					return "Завершите постройку воздушного фильтра (конец недели) и назначьте техника." if ru else "Finish building the Air Filter (End Week), then assign a worker."
				return "Задача 1 из 4: постройте воздушный фильтр в свободном отсеке (10 материалов) и назначьте техника." if ru else "Step 1 of 4: Build an Air Filter in an open bay (10 materials) and assign a worker."
			return "Задача 1 из 4: назначьте хотя бы одного жителя в воздушный фильтр." if ru else "Step 1 of 4: Assign at least one worker to the Air Filter."
		2:
			var has_food := _built(game, "hydroponics") > 0
			var has_bunks := _built(game, "quarters") > 0
			if not has_food or not has_bunks:
				if not game.build.is_empty():
					return "Дождитесь завершения стройки фермы и жилого отсека, затем назначьте людей на еду." if ru else "Finish restoring Hydroponics and Quarters, then staff food production."
				return "Задача 2 из 4: восстановите гидропонику и жилой отсек (парный проект: 18 материалов)." if ru else "Step 2 of 4: Restore Hydroponics and Quarters (paired project: 18 materials)."
			return "Задача 2 из 4: назначьте работников в гидропонику для первого урожая." if ru else "Step 2 of 4: Assign workers to Hydroponics for the first harvest."
		3:
			if _built(game, "workshop") == 0:
				if not game.build.is_empty() and str(game.build.get("type", "")) == "workshop":
					return "Дождитесь завершения мастерской и разберитесь с найденной папкой." if ru else "Finish building the Workshop, then decide what to do with the recovered folder."
				return "Задача 3 из 4: постройте мастерскую (8 материалов), чтобы чинить станцию." if ru else "Step 3 of 4: Build a Workshop (8 materials) so the shelter can make its own parts."
			return "Задача 3 из 4: примите решение по найденной папке приказов Стиллуэлла." if ru else "Step 3 of 4: Resolve the recovered Stillwell order folder in Pending Events."
		4:
			if _built(game, "radio") == 0:
				if not game.build.is_empty() and str(game.build.get("type", "")) == "radio":
					return "Дождитесь завершения радиорубки и назначьте радиста, чтобы открыть линии." if ru else "Finish the Radio Room, then assign an operator to open the Metro lines."
				return "Задача 4 из 4: ворота расчищены; постройте радиорубку (12 материалов) и назначьте радиста." if ru else "Step 4 of 4: Platform restored; build a Radio Room (12 materials) and assign an operator."
			return "Задача 4 из 4: назначьте радиста в радиорубку, чтобы открыть карту линий." if ru else "Step 4 of 4: Assign an operator to the Radio Room to unlock the subway network."
		_:
			return ""


## Strict atomic validation for serialized origin flags in staged saves.
static func problem(state: Dictionary, cat) -> String:
	var flags = state.get("flags", null)
	if not (flags is Dictionary):
		return "flags malformed"
	var fdict: Dictionary = flags
	if not fdict.has("campaign_origin"):
		if fdict.has("origin_phase") or fdict.has("origin_project"):
			return "origin state without campaign_origin"
		return ""
	var origin := str(fdict.get("campaign_origin", ""))
	if origin != "classic" and origin != "from_one":
		return "unknown campaign_origin %s" % origin
	if origin == "classic":
		if fdict.has("origin_phase") or fdict.has("origin_project"):
			return "origin_phase on classic save"
		return ""
	var raw_phase = fdict.get("origin_phase", null)
	if (typeof(raw_phase) != TYPE_INT and typeof(raw_phase) != TYPE_FLOAT) or int(raw_phase) < 1 or int(raw_phase) > 5:
		return "origin_phase invalid %s" % str(raw_phase)
	if fdict.has("prologue_choice"):
		var pc := str(fdict.get("prologue_choice", ""))
		if not PROLOGUE_CHOICES.has(pc):
			return "prologue_choice invalid %s" % pc
	if fdict.has("origin_project"):
		var proj = fdict.get("origin_project")
		if not (proj is Dictionary):
			return "origin_project malformed"
		var ptype := str(proj.get("type", ""))
		if not ["quarters", "hydroponics"].has(ptype) or not cat.rooms.has(ptype):
			return "origin_project type %s invalid" % ptype
		var lvl := int(proj.get("level", -1))
		var cl := int(proj.get("cell", -1))
		var key := "%d:%d" % [lvl, cl]
		var cells: Dictionary = state.get("cells", {})
		if not cells.has(key) or not bool(cells[key].get("dug", false)) or str(cells[key].get("room", "")) != "":
			return "origin_project cell %s invalid" % key
		var esc = proj.get("escrow", null)
		if (typeof(esc) != TYPE_INT and typeof(esc) != TYPE_FLOAT) or int(esc) < 0:
			return "origin_project escrow invalid"
		var bld: Dictionary = state.get("build", {})
		if bld.is_empty():
			return "origin_project without active build"
	return ""
