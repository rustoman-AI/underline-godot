extends SceneTree

## Headless checks for the slice: dawn queue, then the later gates as they land.
##   godot --headless --path . -s res://sim/check_slice.gd


func _init() -> void:
	Copy.set_lang("en")
	var failed := false
	var catalog := Catalog.new()
	if not catalog.load_all():
		print("Catalog: FAIL ", catalog.error)
		quit(1)
		return
	if not _check_banners(catalog):
		failed = true
	if not _check_queue(catalog):
		failed = true
	if not _check_power(catalog):
		failed = true
	if not _check_events(catalog):
		failed = true
	if not _check_crisis(catalog):
		failed = true
	if not _check_mood(catalog):
		failed = true
	if not _check_plurals(catalog):
		failed = true
	if not _check_modals():
		failed = true
	if not _check_battle(catalog):
		failed = true
	if not _check_merge(catalog):
		failed = true
	if failed:
		print("SLICE FAIL")
		quit(1)
		return
	print("SLICE OK")
	quit(0)


func _check_banners(catalog: Catalog) -> bool:
	var missing := ArtPack.banner_faults(ArtPack.collect_banner_rows(catalog.events, catalog.check_events))
	if missing.is_empty():
		print("Banners: ok")
		return true
	print("Banners: FAIL %s" % ", ".join(missing))
	return false


func _check_queue(catalog: Catalog) -> bool:
	var game := Game.new()
	game.setup(catalog, 1, 40)
	if game.over == "error":
		print("Queue: FAIL setup")
		return false
	if not _ids_once(game, "opening report"):
		return false
	var clog: Dictionary = {}
	for ev in catalog.events:
		if str(ev.id) == "clog":
			clog = ev
	if clog.is_empty():
		print("Queue: FAIL no clog")
		return false
	var before := game.pending.size()
	game._present_event(clog)
	game._present_event(clog)
	if game.pending.size() != before and _count_id(game, "clog") > 1:
		print("Queue: FAIL clog queued twice")
		return false
	if _count_id(game, "clog") > 1:
		print("Queue: FAIL duplicate clog")
		return false
	var guard := 0
	while not game.pending.is_empty() and guard < 8:
		guard += 1
		var front: Dictionary = game.front_event()
		var id := str(front.id)
		var choices: Array = []
		for choice in front.choices:
			choices.append(str(choice.id))
		if not game.dismiss_front():
			print("Queue: FAIL dismiss stuck on %s" % id)
			return false
		if not game.pending.is_empty():
			var nxt: Dictionary = game.front_event()
			if str(nxt.id) == id:
				print("Queue: FAIL close showed %s again" % id)
				return false
			var again := true
			if nxt.choices.size() == choices.size():
				for i in choices.size():
					if str(nxt.choices[i].id) != str(choices[i]):
						again = false
			else:
				again = false
			if again:
				print("Queue: FAIL same choices after close")
				return false
	if not game.pending.is_empty():
		print("Queue: FAIL queue did not empty")
		return false
	print("Queue: ok")
	return true


func _ids_once(game: Game, label: String) -> bool:
	var seen := {}
	for ev in game.pending:
		var id := str(ev.id)
		if seen.has(id):
			print("Queue: FAIL %s lists %s twice" % [label, id])
			return false
		seen[id] = true
	if game.modal_ids().size() != game.pending.size():
		print("Queue: FAIL %s modal ids collapsed a duplicate" % label)
		return false
	return true


func _count_id(game: Game, id: String) -> int:
	var n := 0
	for ev in game.pending:
		if str(ev.id) == id:
			n += 1
	return n


func _check_power(catalog: Catalog) -> bool:
	var game := Game.new()
	game.setup(catalog, 1, 40)
	if game.over == "error":
		print("Power: FAIL setup ", game.errors)
		return false
	if not game.buildable_types().has("generator"):
		print("Power: FAIL generator missing from the build list")
		return false
	var defin: Dictionary = catalog.rooms.generator
	if int(defin.materials) > int(catalog.balance.start.materials):
		print("Power: FAIL generator costs more than the opening stores")
		return false
	if int(defin.build_turns) != 2:
		print("Power: FAIL generator is not a 2-week build")
		return false
	var gens := 0
	var staffed := false
	for room in game.rooms:
		if str(room.type) != "generator":
			continue
		gens += 1
		staffed = int(room.staff.size()) >= int(defin.staff_min)
	if gens != 1 or not staffed:
		print("Power: FAIL start layout wants one staffed generator")
		return false
	var preview: Dictionary = game.build_preview("generator", 2, 0)
	if not bool(preview.ok):
		print("Power: FAIL cannot build a generator on a dug cell: ", preview.reason)
		return false
	var types: Array = []
	for uid in game.power_order:
		var room = game._room(str(uid))
		types.append(str(room.type))
	if types.slice(0, 4) != ["air_filter", "hydroponics", "quarters", "workshop"]:
		print("Power: FAIL default priority ", types)
		return false
	if not game._brownout_ids().is_empty():
		print("Power: FAIL opening week browns out with a full store")
		return false
	for room in game.rooms:
		if str(room.type) == "generator":
			room.staff = []
	game.stock.power = 4
	var dark: Array = game._brownout_ids()
	var dark_types := {}
	for uid in dark:
		dark_types[str(game._room(str(uid)).type)] = true
	if dark_types.has("air_filter") or dark_types.has("hydroponics") or not dark_types.has("workshop"):
		print("Power: FAIL brownout did not keep the top of the list: ", dark_types.keys())
		return false
	if dark_types.has("quarters"):
		print("Power: FAIL quarters went dark")
		return false
	var bare := Game.new()
	bare.setup(catalog, 1, 40)
	for room in bare.rooms:
		if str(room.type) == "generator":
			if not bare.apply({"kind": "demolish", "room": str(room.uid)}):
				print("Power: FAIL could not clear the starter generator")
				return false
	bare.stock.power = 3
	var said := false
	for row in bare.forecasts():
		if str(row.key) == "power" and str(row.text).contains("Build a generator on a dug cell"):
			said = str(row.hint) == "build:generator"
	if not said:
		print("Power: FAIL forecast ", bare.forecasts())
		return false
	var before_power := int(bare.stock.power)
	var before_hope := bare.hope
	if not bare.apply({"kind": "burn"}):
		print("Power: FAIL burn salvage")
		return false
	if int(bare.stock.power) <= before_power or bare.hope >= before_hope:
		print("Power: FAIL burn did not trade materials for power and hope")
		return false
	var digger := Game.new()
	digger.setup(catalog, 1, 40)
	if not digger.apply({"kind": "dig", "level": 0, "cell": 2}):
		print("Power: FAIL dig the cable cell")
		return false
	var guard := 0
	while not digger.dig.is_empty() and guard < 4:
		guard += 1
		digger.end_week()
	var found := false
	for entry in digger.log:
		if str(entry.text).contains("old cable"):
			found = true
	if not found:
		print("Power: FAIL cable find")
		return false
	print("Power: ok")
	return true


func _check_events(catalog: Catalog) -> bool:
	if catalog.events.size() < 30:
		print("Events: FAIL pool %d" % catalog.events.size())
		return false
	var sasha := 0
	var chains := 0
	var names: Array = []
	for person in catalog.residents:
		names.append(str(person.name).split(" ")[0])
	var named := 0
	var drawn := 0
	## The one-in-three follow-up rule counts data/events.json only (docs/audit/balance_gate_decisions.md).
	var base := {}
	var raw = JSON.parse_string(FileAccess.get_file_as_string("res://data/events.json"))
	for ev in raw if raw is Array else []:
		base[str(ev.get("id", ""))] = true
	for ev in catalog.events:
		if bool(ev.get("sasha", false)):
			sasha += 1
		if base.has(str(ev.id)) and not bool(ev.get("check_only", false)) and not ev.has("needs") and not ev.has("trigger"):
			drawn += 1
			if str(ev.get("follow", "")) != "":
				chains += 1
		var free := false
		for choice in ev.choices:
			var cost = choice.get("cost", {})
			var empty := true
			if cost is Dictionary:
				for key in cost:
					if int(cost[key]) > 0:
						empty = false
			if empty:
				free = true
		if not free:
			print("Events: FAIL %s has no always-affordable choice" % str(ev.id))
			return false
		var blob := str(ev.text)
		var by = ev.get("by", {})
		if by is Dictionary:
			for key in by:
				blob += " " + str(by[key])
		for person_name in names:
			if blob.contains(str(person_name)):
				named += 1
				break
	if sasha < 9:
		print("Events: FAIL sasha %d" % sasha)
		return false
	if float(chains) < float(drawn) / 3.0:
		print("Events: FAIL chains %d of %d" % [chains, drawn])
		return false
	if named < 9:
		print("Events: FAIL named residents %d" % named)
		return false
	var game := Game.new()
	game.setup(catalog, 1, 40)
	var guard := 0
	while game.over == "" and guard < 42:
		guard += 1
		game.end_week()
	if int(game.stats.get("unaffordable_dawn", 0)) > 0:
		print("Events: FAIL a dawn had no affordable option")
		return false
	var seen := {}
	for row in game.event_history:
		var id := str(row.id)
		var at := int(row.week)
		if not seen.has(id):
			seen[id] = []
		for prior in seen[id]:
			if at == int(prior) or abs(at - int(prior)) < 8:
				print("Events: FAIL %s repeated at weeks %s and %d" % [id, str(prior), at])
				return false
		seen[id].append(at)
	for ev in catalog.events:
		if bool(ev.get("major", false)) or bool(ev.get("chain_only", false)):
			continue
		if int(game.event_times.get(str(ev.id), 0)) > 2:
			print("Events: FAIL %s appeared %d times" % [str(ev.id), int(game.event_times[str(ev.id)])])
			return false
	var chain := Game.new()
	chain.setup(catalog, 2, 40)
	var clog: Dictionary = chain._event_by_id("clog")
	chain.pending.clear()
	chain.week_event_ids = {}
	if not chain._present_event(clog):
		print("Events: FAIL could not present clog")
		return false
	if not chain.apply({"kind": "event", "event_id": "clog", "choice_id": "run"}):
		print("Events: FAIL clog choice")
		return false
	if chain.follows.is_empty():
		print("Events: FAIL clog did not schedule a follow-up")
		return false
	var due := int(chain.follows[0].due)
	var gap := due - chain.week
	if gap < 2 or gap > 6 or str(chain.follows[0].memory) != "run":
		print("Events: FAIL follow gap %d memory %s" % [gap, str(chain.follows[0].memory)])
		return false
	chain.week = due
	chain.pending.clear()
	chain.week_event_ids = {}
	chain._present_due_follows()
	var front: Dictionary = chain.front_event()
	## The follow-up shows the text written for the earlier choice, whatever its current wording.
	var by_run := str(chain._event_by_id("clog_next").get("by", {}).get("run", ""))
	if str(front.id) != "clog_next" or by_run == "" or str(front.text) != by_run:
		print("Events: FAIL follow-up forgot the choice: ", front)
		return false
	print("Events: ok (%d in the pool)" % catalog.events.size())
	return true


func _check_crisis(catalog: Catalog) -> bool:
	for run_seed in [1, 2, 3, 4, 5]:
		var game := Game.new()
		game.setup(catalog, run_seed, 40)
		if str(game.pressure.get(game.crunch_week, "")) != "crunch":
			print("Crisis: FAIL seed %d crunch week %d is %s" % [run_seed, game.crunch_week, str(game.pressure.get(game.crunch_week, ""))])
			return false
		if not game.crisis_faults.is_empty():
			print("Crisis: FAIL ", game.crisis_faults)
			return false
		game.trade_on = true
		var posted := false
		for at in [8, 16, 24, 32]:
			if game._pressure_taken(at + 1) or game._pressure_taken(at + 2) or game.warning_weeks.has(at + 2):
				continue
			game.week = at
			var row: Dictionary = game._post_ultimatum("exchange")
			if row.is_empty() or game.demand_log.is_empty():
				continue
			var last: Dictionary = game.demand_log[game.demand_log.size() - 1]
			var span := int(last.span)
			if span < 2 or span > 3 or int(last.amount) != maxi(8, int(last.income)) * span:
				print("Crisis: FAIL demand %s" % str(last))
				return false
			if game.warning_weeks.has(int(last.deadline_week)):
				print("Crisis: FAIL warning shares week %d with a deadline" % int(last.deadline_week))
				return false
			posted = true
			break
		if not posted:
			print("Crisis: FAIL seed %d had no quiet week for an ultimatum" % run_seed)
			return false
		var guard := 0
		game.week = 1
		while game.over == "" and guard < 42:
			guard += 1
			game.end_week()
		if not game.crisis_faults.is_empty():
			print("Crisis: FAIL ", game.crisis_faults)
			return false
		for kind in [0, 1, 2]:
			game.crunch_kind = kind
			for leg in game._crunch_legs():
				var found: Dictionary = game.crunch_leg(str(leg.id))
				if str(found.get("title", "")) != str(leg.title) or str(found.get("suffer", "")) != str(leg.suffer):
					print("Crisis: FAIL journal cannot name crunch %s" % str(leg.id))
					return false
	print("Crisis: ok")
	return true


func _check_mood(catalog: Catalog) -> bool:
	var game := Game.new()
	game.setup(catalog, 1, 40)
	if not game.errors.is_empty():
		print("Mood: FAIL setup ", game.errors)
		return false
	var front: Dictionary = game.front_event()
	if not front.is_empty():
		var choice: Dictionary = game._free_choice(front)
		var caption := game.close_caption()
		if choice.is_empty() or caption != "Close: %s" % str(choice.label):
			print("Mood: FAIL close caption %s" % caption)
			return false
	game.discontent = 75
	var warning: Dictionary = game.revolt_warning()
	if not str(warning.get("text", "")).begins_with("Revolt in about"):
		print("Mood: FAIL warning ", warning)
		return false
	if warning.fixes.size() < 2:
		print("Mood: FAIL warning fixes ", warning.fixes)
		return false
	game.discontent = 98
	var dis_line := ""
	for row in game.forecasts():
		if str(row.key) == "discontent":
			dis_line = str(row.text)
	if dis_line == "" or dis_line.find("pushing") < 0:
		print("Mood: FAIL discontent forecast ", dis_line)
		return false
	game.hope = 2
	var hope_line := ""
	for row in game.forecasts():
		if str(row.key) == "hope":
			hope_line = str(row.text)
	var hope_fix := hope_line.find("Repeal") >= 0 or hope_line.find("Meeting hall") >= 0 or hope_line.find("Sermons") >= 0
	if hope_line == "" or hope_line.find("weekly slide") < 0 or not hope_fix:
		print("Mood: FAIL hope forecast ", hope_line)
		return false
	print("Mood: ok")
	return true


func _check_plurals(catalog: Catalog) -> bool:
	if Words.count(1, "week") != "1 week" or Words.count(2, "week") != "2 weeks":
		print("Plurals: FAIL helper week")
		return false
	if Words.count(0, "week") != "0 weeks":
		print("Plurals: FAIL zero stays plural")
		return false
	if Words.count(1, "crew") != "1 crew" or Words.count(2, "crew") != "2 crews":
		print("Plurals: FAIL helper crew")
		return false
	if Words.count(1, "week") == "1 weeks" or Words.count(2, "week") == "2 week":
		print("Plurals: FAIL 1 weeks or 2 week")
		return false
	var game := Game.new()
	game.setup(catalog, 1, 40)
	var lines: PackedStringArray = [
		game._week_span(0), game._week_span(1), game._week_span(2),
		game.rally_reason(), game.enact_reason("rations"), game.repeal_reason("rations"),
	]
	for key in ["air", "food", "power", "materials", "tokens", "influence"]:
		lines.append(str(game.resource_outlook(key).text))
	for row in game.forecasts():
		lines.append(str(row.text))
	var warn: Dictionary = game.revolt_warning()
	lines.append(str(warn.get("text", "")))
	for level in 3:
		for cell in 6:
			var dig: Dictionary = game.dig_preview(level, cell)
			lines.append(str(dig.reason))
			var built: Dictionary = game.build_preview("workshop", level, cell)
			lines.append(str(built.reason))
	var ui := FileAccess.get_file_as_string(ProjectSettings.globalize_path("res://ui/station.gd"))
	lines.append(ui)
	for line in lines:
		if _bad_plural(line):
			print("Plurals: FAIL 1 weeks or 2 week in: ", line.substr(0, 180))
			return false
	print("Plurals: ok")
	return true


func _check_modals() -> bool:
	var Deck = load("res://ui/modals.gd")
	var deck = Deck.new()
	deck.push(Deck.AMBIENT, "build")
	deck.push(Deck.NARRATIVE, "dawn")
	if deck.visible_count() != 1 or deck.depth() != 2 or deck.top_token() != "dawn":
		print("Modals: FAIL event over build list")
		return false
	deck.pop()
	if deck.visible_count() != 1 or deck.top_token() != "build":
		print("Modals: FAIL ambient restore")
		return false
	deck.pop()
	if deck.visible_count() != 0:
		print("Modals: FAIL empty")
		return false
	print("Modals: ok")
	return true


func _check_battle(catalog: Catalog) -> bool:
	Copy.set_lang("en")
	if Copy.t("combat.toast.armor") != "Platform guard in scrap plate.":
		print("Battle: FAIL armor toast")
		return false
	if Copy.t("combat.epilogue.force_moment") != "Was the platform worth their names?":
		print("Battle: FAIL force moment")
		return false
	if Copy.t("combat.dead") != "%s — dead" or Copy.t("combat.injured") != "%s — injured %d weeks":
		print("Battle: FAIL named loss lines")
		return false
	if Copy.t("combat.named_risk") != "~%d named at risk" or Copy.t("combat.mod_flood") != "Flooded edge":
		print("Battle: FAIL mod or named risk key")
		return false
	if Copy.t("order.assault_gate") != "Need a Breach kit or 2 pressure weeks.":
		print("Battle: FAIL assault gate key")
		return false
	Copy.set_lang("ru")
	if Copy.t("combat.order.patrol") != "Патруль" or Copy.t("combat.order.raid") != "Набег" or Copy.t("combat.order.assault") != "Штурм":
		print("Battle: FAIL RU order titles")
		return false
	Copy.set_lang("en")
	var game := Game.new()
	game.setup(catalog, 3, 40)
	if game.over == "error":
		print("Battle: FAIL setup ", game.errors)
		return false
	var roster: Dictionary = game.party_roster()
	if roster.members.size() != 8 or absf(float(roster.effective_size) - 8.0) > 0.01:
		print("Battle: FAIL roster ", roster.members.size(), " eff ", roster.effective_size)
		return false
	for member in roster.members:
		if str(member.id) == "jonah":
			print("Battle: FAIL Jonah rostered")
			return false
	var cap := str(game.capital_id)
	var hop := ""
	for n in game._neighbors(cap):
		hop = str(n)
		break
	if hop == "":
		print("Battle: FAIL no neighbor")
		return false
	var sq: Dictionary = game.squads[game.player]
	var edge := game._edge(cap, hop)
	edge.state = "flooded"
	edge.flooded = true
	game.stations[hop].unrest = 0
	var wet: Dictionary = game._battle_factors(sq, hop, false)
	edge.state = "open"
	edge.flooded = false
	var dry: Dictionary = game._battle_factors(sq, hop, false)
	if not is_equal_approx(float(wet.attack), float(dry.attack) * 0.85):
		print("Battle: FAIL flood atk ", wet.attack, " ", dry.attack)
		return false
	game.stations[hop].unrest = 4
	var dark: Dictionary = game._battle_factors(sq, hop, false)
	if not is_equal_approx(float(dark.attack), float(dry.attack) * 1.10):
		print("Battle: FAIL dark atk ", dark.attack, " ", dry.attack)
		return false
	if not is_equal_approx(float(dark.defense), float(dry.defense) * 0.90):
		print("Battle: FAIL dark def ", dark.defense, " ", dry.defense)
		return false
	game.stations[hop].unrest = 0
	var enemy: Dictionary = game.squads.directorate
	var parked := str(sq.station)
	sq.station = "vault" if game.stations.has("vault") else hop
	if str(sq.station) == cap or str(sq.station) == hop:
		sq.station = str(game.squads.exchange.station)
	var guarded: Dictionary = game._battle_factors(enemy, hop, false)
	sq.station = parked
	var open: Dictionary = game._battle_factors(enemy, hop, false)
	var fort := float(game.stations[hop].fort)
	var expect := float(guarded.defense) / float(open.defense)
	if not is_equal_approx(expect, (fort + 0.10) / fort):
		print("Battle: FAIL home guard ", expect, " fort ", fort)
		return false
	var gear0 := float(sq.gear)
	game.stock.materials = 40
	var shop := "room_0_1_workshop"
	if not game.apply({"kind": "upgrade", "room": shop}) or bool(sq.get("armor_fit", false)):
		print("Battle: FAIL first upgrade")
		return false
	# Armor is a tier 1 salvage upgrade and requires a blueprint.
	game.stock.blueprints = 1
	if not game.apply({"kind": "upgrade", "room": shop}) or not bool(sq.armor_fit):
		print("Battle: FAIL armor upgrade")
		return false
	if not is_equal_approx(float(sq.gear), gear0 + 0.15):
		print("Battle: FAIL gear ", sq.gear)
		return false
	var plated := false
	for note in game.notices:
		if str(note) == Copy.t("combat.toast.armor"):
			plated = true
	if not plated:
		print("Battle: FAIL armor notice")
		return false
	game.stations[hop].owner = "directorate"
	game.stations[hop].known = true
	game.stations[hop].garrison = 1
	game.stations[hop].fort = 0.2
	game.stations[hop].unrest = 0
	var before_station := str(sq.station)
	if game._order_patrol(hop) or str(sq.station) != before_station:
		print("Battle: FAIL patrol fought a hostile")
		return false
	game.injury_bias = 0.0
	game.stations[hop].intel = 2
	sq.gear = 8.0
	game.stock.food = 30
	var pop0 := game.residents.size()
	if not game._order_raid(hop, true) or game.residents.size() >= pop0:
		print("Battle: FAIL raid deaths ", pop0, " -> ", game.residents.size(), " block ", game._raid_gate(hop))
		return false
	var fresh := Game.new()
	fresh.setup(catalog, 5, 40)
	fresh.week = 4
	fresh.injury_bias = 1.0
	var side := ""
	for n in fresh._neighbors(fresh.capital_id):
		side = str(n)
		break
	fresh.stations[side].owner = "directorate"
	fresh.stations[side].known = true
	fresh.stations[side].garrison = 1
	fresh.stations[side].fort = 0.2
	fresh.stations[side].unrest = 0
	fresh.stations[side].low_weeks = 2
	fresh.at_war.directorate = true
	fresh.squads[fresh.player].gear = 8.0
	var hope0 := fresh.hope
	var pop1 := fresh.residents.size()
	if not fresh._order_assault(side, true):
		print("Battle: FAIL assault ", fresh._assault_gate(side))
		return false
	if str(fresh.stations[side].owner) != fresh.player:
		print("Battle: FAIL force capture")
		return false
	if fresh.hope - hope0 != int(fresh.bal.assault_hope):
		print("Battle: FAIL hope ", fresh.hope - hope0, " expected ", fresh.bal.assault_hope)
		return false
	if fresh.residents.size() != pop1:
		print("Battle: FAIL injuries killed ", pop1, " -> ", fresh.residents.size())
		return false
	if not _fought_notes(fresh):
		return false
	var pushed := Game.new()
	pushed.setup(catalog, 7, 40)
	pushed.week = 4
	pushed.injury_bias = 1.0
	var gate := ""
	for n in pushed._neighbors(pushed.capital_id):
		gate = str(n)
		break
	pushed.stations[gate].owner = "directorate"
	pushed.stations[gate].known = true
	pushed.stations[gate].garrison = 1
	pushed.stations[gate].fort = 0.2
	pushed.stations[gate].low_weeks = 0
	pushed.stations[gate].unrest = 0
	pushed.at_war.directorate = true
	pushed.squads[pushed.player].gear = 8.0
	pushed.artifacts.breach = 1
	if not pushed._order_assault(gate, true) or str(pushed.stations[gate].owner) != pushed.player or int(pushed.artifacts.breach) != 0:
		print("Battle: FAIL breach skip ", pushed._assault_gate(gate), " owner ", pushed.stations[gate].owner)
		return false
	var preview: Dictionary = game.battle_preview("raid", hop)
	if not preview.has("named_at_risk") or not preview.has("mods"):
		print("Battle: FAIL preview shape")
		return false
	print("Battle: ok")
	return true


## Injury notes must land on the person, including when story_events was missing, and the fought pool must read back.
func _fought_notes(game: Game) -> bool:
	var injured: Array = game.last_combat_report.get("injured", [])
	if injured.is_empty():
		print("Battle: FAIL assault injured nobody")
		return false
	var place := str(game.last_combat_report.get("place", ""))
	var who := str(injured[0].get("name", ""))
	var saw := false
	for person in game.residents:
		if str(person.get("name", "")) != who:
			continue
		for ev in person.get("story_events", []):
			if str(ev.get("pool", "")) != "fought":
				continue
			saw = true
			var line := game.journal_line(ev)
			if line != "Fought at %s." % place:
				print("Battle: FAIL fought journal '%s'" % line)
				return false
		break
	if not saw:
		print("Battle: FAIL fought note missing for ", who)
		return false
	var bare := {"name": "Ada Quinn", "memory": 0}
	game._note_fought(bare, "Union Sq")
	var events: Array = bare.get("story_events", [])
	if events.size() != 1 or str(events[0].get("pool", "")) != "fought" or int(bare.memory) != 5:
		print("Battle: FAIL fought note on a person without story_events ", events)
		return false
	if game.journal_line(events[0]) != "Fought at Union Sq.":
		print("Battle: FAIL fought journal on a new note ", game.journal_line(events[0]))
		return false
	return true


func _check_merge(catalog: Catalog) -> bool:
	var game := Game.new()
	game.setup(catalog, 3, 40)
	if game.over == "error":
		print("Merge: FAIL setup")
		return false
	var starter := ""
	for room in game.rooms:
		if str(room.type) == "hydroponics" and starter == "":
			starter = str(room.uid)
	var alone: Dictionary = game.room_detail(starter)
	if int(alone.get("block_width", 0)) != 1 or str(alone.get("disaster_note", "x")) != "":
		print("Merge: FAIL single room card")
		return false
	var before := game.housing()
	game._place_room("quarters", 2, 0)
	game._place_room("quarters", 2, 1)
	if game.housing() != before + 18:
		print("Merge: FAIL housing %d -> %d" % [before, game.housing()])
		return false
	var qid := str(game.cells["2:0"].room)
	var quarters: Dictionary = game.room_detail(qid)
	if int(quarters.block_width) != 2 or int(quarters.merge_bonus) != 2:
		print("Merge: FAIL quarters detail")
		return false
	if str(quarters.disaster_note) != "A disaster here hits all 2 cells.":
		print("Merge: FAIL disaster line ", quarters.disaster_note)
		return false
	var qcells: Array = quarters.cells
	if qcells.size() != 2 or int(qcells[0]) != 0 or int(qcells[1]) != 1:
		print("Merge: FAIL cells ", qcells)
		return false
	if not game._apply_demolish(qid):
		print("Merge: FAIL demolish")
		return false
	var remain := str(game.cells["2:1"].room)
	if game.merge_group_of(remain).size() != 1:
		print("Merge: FAIL split")
		return false
	if not game._apply_demolish(remain):
		print("Merge: FAIL demolish rest")
		return false
	game._place_room("hydroponics", 2, 0)
	var preview: Dictionary = game.merge_preview("hydroponics", 2, 1)
	var locked := "Joins Hydroponics: +10% food, 1 fewer worker. Shares power, sickness and disasters."
	if not bool(preview.joins) or str(preview.bonus_line) != locked or int(preview.width) != 2:
		print("Merge: FAIL hydro tag ", preview.bonus_line)
		return false
	if bool(game.merge_preview("workshop", 2, 1).joins):
		print("Merge: FAIL workshop joined hydro")
		return false
	Copy.set_lang("ru")
	var ru_line := str(game.merge_preview("hydroponics", 2, 1).bonus_line)
	Copy.set_lang("en")
	var ru_locked := "Стыкуется с Гидропоникой: +10% еды, на 1 меньше рабочих. Общие энергия, болезнь и беды."
	if ru_line != ru_locked:
		print("Merge: FAIL ru tag ", ru_line)
		return false
	game._place_room("hydroponics", 2, 1)
	var hid := str(game.cells["2:0"].room)
	var hid2 := str(game.cells["2:1"].room)
	var hydro: Dictionary = game.room_detail(hid)
	if int(hydro.crew_need) != 3 or int(hydro.block_width) != 2:
		print("Merge: FAIL crew need ", hydro.crew_need)
		return false
	if str(game.merge_group_of(hid2)[0]) != hid:
		print("Merge: FAIL group order")
		return false
	game.stock.materials = 100
	if not game._apply_upgrade(hid):
		print("Merge: FAIL upgrade")
		return false
	if int(game._room(hid).upgrade) != 1 or int(game._room(hid2).upgrade) != 1:
		print("Merge: FAIL upgrade did not cover the block")
		return false
	var spent := 100 - int(game.stock.materials)
	if spent != int(game.catalog.rooms["hydroponics"].upgrade_materials):
		print("Merge: FAIL upgrade spent %d" % spent)
		return false
	if game.merge_group_of(hid).size() != 2:
		print("Merge: FAIL upgrade split the block")
		return false
	game.cells["2:2"].dug = true
	if bool(game.merge_preview("hydroponics", 2, 2).joins):
		print("Merge: FAIL upgraded block accepted a new room")
		return false
	if not game._apply_demolish(hid) or not game._apply_demolish(hid2):
		print("Merge: FAIL clear hydros")
		return false
	game._place_room("hydroponics", 2, 0)
	game._place_room("hydroponics", 2, 2)
	var mid: Dictionary = game.merge_preview("hydroponics", 2, 1)
	if not bool(mid.joins) or int(mid.width) != 3:
		print("Merge: FAIL width 3 ", mid.width, " ", mid.joins)
		return false
	if str(mid.bonus_line) != "Joins Hydroponics: +20% food, 2 fewer workers. Shares power, sickness and disasters.":
		print("Merge: FAIL tag3 ", mid.bonus_line)
		return false
	game._place_room("hydroponics", 2, 1)
	var mid_id := str(game.cells["2:1"].room)
	game.cells["2:1"].walled = true
	game.active_season = {"id": "flood", "start": int(game.week)}
	game.pumped = false
	game.flood_guard = false
	game._apply_flood_if_needed()
	var mid_room = game._room(mid_id)
	if not bool(game.cells["2:1"].flooded) or mid_room == null or not bool(mid_room.offline):
		print("Merge: FAIL flood shared across the block")
		return false
	if game.merge_group_of("missing").size() != 0:
		print("Merge: FAIL unknown uid")
		return false
	print("Merge: ok")
	return true


func _bad_plural(text: String) -> bool:
	if text.find("1 weeks") >= 0:
		return true
	var from := 0
	while true:
		var at := text.find("2 week", from)
		if at < 0:
			return false
		var tail := at + 6
		if tail >= text.length() or text.substr(tail, 1) != "s":
			return true
		from = tail
	return false
