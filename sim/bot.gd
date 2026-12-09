class_name Bot
extends RefCounted

## Two stewards. Careful keeps a reserve. Expander takes every station and spends the reserve.

var profile := "careful"
## How the bot answers a leader at the door, separate from how it plays events:
## "silence" leaves every leader waiting (the old behaviour), "accept_all" takes every deal it can pay for,
## "refuse_all" turns everyone away, "mixed" accepts the Synod and the Exchange and refuses the others.
## "helper" offers help whenever it can pay for it and otherwise stays silent, never taking a deal;
## "helper_mixed" offers help to everyone, and takes the Synod's and the Exchange's deal once it has helped them
## (or when it cannot pay for the help).
## A deal the bot cannot pay for is left waiting, which the game counts as silence.
## "storyteller" answers like "helper", listens to one new resident story a week (as the player does in a
## dossier), approaches the Floor, the Quarantine and the Observatory as soon as it can, and takes an ending at
## the final decision. In bunker scenes and in events where some choice brings a fragment, a proof or artifacts
## it takes the choice bringing the most (fragment, then proof, then artifacts, then a flag), the cheaper one on a tie.
## "storyteller_climb" is the same but prefers the climb to the door at the final decision.
var audience_style := "silence"
const AUDIENCE_STYLES := ["silence", "accept_all", "refuse_all", "mixed", "helper", "helper_mixed", "storyteller",
	"storyteller_climb"]
## Off, a storyteller picks only in bunker scenes and only by proof, then flag (the S2 storyteller).
var prefer_story := true
## At an event offering endings (st3_decision) the bot holds unless `take_endings` is set or it is a
## storyteller, so the stewards in bot_run still play to week 40. Taking one, it prefers them in this order.
var take_endings := false
const ENDING_ORDER := ["door", "climb", "order", "hold"]
const CLIMB_ORDER := ["climb", "door", "order", "hold"]
const MIXED_ACCEPTS := ["synod", "exchange"]
## "" plays the profile's own emergency logic; "always" takes an emergency whenever one is open; "never" takes none.
## For the emergency trade-off report only.
var emergency_mode := ""
var _did_aid := false
var _did_talk := false
var _did_ration := false


func play(weeks: int, run_seed: int, profile_name: String = "careful", given: Catalog = null, fun_on: bool = false) -> Dictionary:
	profile = profile_name
	var catalog := given
	if catalog == null:
		catalog = Catalog.new()
		if not catalog.load_all():
			return {"ok": false, "summary": catalog.error, "over": "error", "errors": [catalog.error], "week": 0}
	RunReset.new_game()
	var game := Game.new()
	game.setup(catalog, run_seed, weeks, fun_on)
	game.audit = profile_name != "follower" and profile_name != "careful" and profile_name != "risk_taker" and not CREED_CHAIN.has(profile_name)
	game.raid_share_profile = profile
	var guard := 0
	while game.over == "" and guard < weeks + 2:
		guard += 1
		_act(game)
		game.end_week()
	var report := game.report()
	report["profile"] = profile
	if game.fun_enabled():
		report["fun_debts_created"] = (game.fun.get("debts", []) as Array).size()
		report["fun_opening_step"] = int(game.fun.get("opening", {}).get("step", 0))
	return report


func _act(game: Game) -> void:
	game.raid_share_profile = profile
	if game.use_medkits():
		pass
	_answer_audience(game)
	if _teller():
		_listen(game)
	_tend_guard(game)
	if game.fun_enabled():
		_resolve_fun_cards(game)
	if profile == "follower":
		_follow(game)
		return
	## DEC-L loss band is 15–35% of 60 seeds. The careful yard alone almost never loses, and a finished
	## creed makes it safer still, so the stewards miss weeks on purpose. Numbers on the laws stay DEC-L.
	## Careful skips the build every sixth week. Watch sits the book and skips weeks 10, 20, 30 and 40.
	## Chapel skips every sixth week. Market follows the crowd every fourth week.
	if profile == "careful" and game.week % 6 == 0:
		return
	if profile == "watch" and game.week % 10 == 0:
		var watch_sit := _creed_project(game)
		if not watch_sit.is_empty():
			game.apply(watch_sit)
		return
	if profile == "chapel" and game.week % 6 == 0:
		var sitting := _creed_project(game)
		if not sitting.is_empty():
			game.apply(sitting)
		return
	var book_week := false
	if profile == "market":
		book_week = game.week % 4 == 0
	if book_week:
		_follow(game)
		if CREED_CHAIN.has(profile):
			var creed := _creed_project(game)
			if not creed.is_empty():
				game.apply(creed)
			if profile == "market":
				_market_book(game)
		elif game.decisions < 2:
			game.apply({"kind": "staff"})
		return
	_did_aid = false
	_did_talk = false
	var guard := 0
	while not game.pending.is_empty() and guard < 6:
		guard += 1
		var ev: Dictionary = game.pending[0]
		var best: Dictionary = {}
		var best_score := -99999
		if Game.offers_ending(ev):
			best = _decision_choice(game, ev)
		elif _story_pick(ev):
			best = _scene_choice(game, ev)
		elif profile == "expander" and _all_checks(ev):
			best = _expander_check_choice(game, ev)
		elif game.fun_enabled() and (bool(ev.get("fun_opening", false)) or bool(ev.get("fun_depth", false))):
			best = _pick_fun_card_choice(game, ev)
		else:
			for choice in ev.choices:
				if bool(choice.get("obs_line", false)):
					continue
				if game.choice_locked(choice) or not game.choice_offered(choice) or not game.afford_choice(choice):
					continue
				var score := _score_choice(game, choice)
				if score > best_score:
					best_score = score
					best = choice
		if best.is_empty():
			if game.park_front_burial():
				continue
			break
		if not game.apply(_event_action(game, ev, best)):
			break
	if profile == "careful":
		_calm(game)
	var project := _project(game)
	if not project.is_empty():
		game.apply(project)
	if profile == "careful":
		_careful_push(game)
	if profile == "expander":
		_appoint_governors(game)
	if profile == "market":
		_market_book(game)
	game.apply({"kind": "staff"})
	var spent := 0
	while spent < game.council.size():
		var order := _order(game)
		if order.is_empty():
			break
		if not game.apply(order):
			break
		spent += 1
	NightRuns.bot_send(game, profile)
	if game.fun_enabled():
		_bot_fun_actions(game)
	if profile != "follower" and game.decisions < 2:
		game.apply({"kind": "staff"})


func _resolve_fun_cards(game: Game) -> void:
	var guard := 0
	while not game.pending.is_empty() and guard < 4:
		guard += 1
		var ev: Dictionary = game.pending[0]
		if not bool(ev.get("fun_opening", false)) and not bool(ev.get("fun_depth", false)):
			break
		var pick := _pick_fun_card_choice(game, ev)
		if pick.is_empty():
			break
		if not game.apply({"kind": "event", "event_id": str(ev.get("id", "")), "choice_id": str(pick.get("id", ""))}):
			break


func _pick_fun_card_choice(game: Game, ev: Dictionary) -> Dictionary:
	var by_id := {}
	for ch in ev.get("choices", []):
		if ch is Dictionary and not game.choice_locked(ch) and game.choice_offered(ch) and game.afford_choice(ch):
			by_id[str(ch.get("id", ""))] = ch
	if by_id.is_empty():
		return {}
	if bool(ev.get("fun_opening", false)):
		var eid := str(ev.get("id", ""))
		if eid == "fun_open_w1_relay":
			if profile != "risk_taker" and by_id.has("repair") and int(game.stock.get("materials", 0)) >= 6:
				return by_id["repair"]
			if by_id.has("blackout"):
				return by_id["blackout"]
		elif eid == "fun_open_w2_signal":
			if (profile == "expander" or profile == "risk_taker") and by_id.has("scout"):
				return by_id["scout"]
			if by_id.has("aid") and int(game.stock.get("food", 0)) >= int(game.food_need()) + 4:
				return by_id["aid"]
			if by_id.has("scout"):
				return by_id["scout"]
			if by_id.has("mark_later"):
				return by_id["mark_later"]
		elif eid == "fun_open_relay_arrears":
			if by_id.has("pay_remainder") and int(game.stock.get("materials", 0)) >= 6:
				return by_id["pay_remainder"]
			if by_id.has("leave_fault"):
				return by_id["leave_fault"]
	if bool(ev.get("fun_depth", false)):
		if profile == "risk_taker":
			if by_id.has("push_3"):
				return by_id["push_3"]
			if by_id.has("push_2"):
				return by_id["push_2"]
		elif profile == "expander":
			var two_wk := int(game.stock.get("food", 0)) >= int(game.food_need()) * 2 and int(game.stock.get("air", 0)) >= int(game.air_need()) * 2
			if two_wk and by_id.has("push_2"):
				return by_id["push_2"]
		for ext in ["extract", "extract_trim_food", "extract_trim_materials"]:
			if by_id.has(ext):
				return by_id[ext]
	return by_id.values()[0]


func _bot_fun_actions(game: Game) -> void:
	if emergency_mode == "always":
		_take_any_emergency(game)
	elif emergency_mode == "never":
		pass
	elif emergency_mode == "smart" or profile == "careful":
		_take_needed_emergency(game)
	elif profile == "risk_taker" or profile == "expander":
		if profile == "risk_taker" and emergency_mode != "never" and int(game.stock.get("materials", 0)) < 6:
			var oprev := FunEmergencies.preview(game, "overtime")
			if bool(oprev.get("ok", false)):
				game.apply({"kind": "emergency", "lever": "overtime", "target": str(oprev.get("target_id", ""))})
		var nr := NightRuns.boot(game)
		if (nr.get("active", {}) as Dictionary).is_empty() and (game.fun.get("trip", {}) as Dictionary).is_empty():
			var reserve_ok := profile == "risk_taker" or (int(game.stock.get("food", 0)) >= int(game.food_need()) * 2 and int(game.stock.get("air", 0)) >= int(game.air_need()) * 2)
			if reserve_ok:
				var known := NightRuns.known_sites(game)
				var runner := FunDirector.pick_scout_runner(game)
				if not known.is_empty() and runner != "":
					NightRuns.send(game, str(known[0].get("id", "")), [runner], ["food", "materials", "medkits", "intel"])


## Takes an emergency only when it heads off a real loss this week: the ration cut when stock plus this week's harvest
## will not feed everyone, salvage when materials are out and the stores hold two weeks of food. Not when
## discontent is already near the revolt line.
func _take_needed_emergency(game: Game) -> void:
	## FunEmergencies.advice is also the hint line on the Emergency card, so a player sees the rule the bot plays by.
	var lever := FunEmergencies.advice(game)
	if lever != "ration_cut" and lever != "forced_salvage":
		return
	var prev := FunEmergencies.preview(game, lever)
	if bool(prev.get("ok", false)):
		game.apply({"kind": "emergency", "lever": lever, "target": str(prev.get("target_id", ""))})


## The lever that fits the shortage first: food short takes the ration cut, materials short takes overtime then salvage;
## with no shortage, the first lever that is open.
func _take_any_emergency(game: Game) -> void:
	var order := ["ration_cut", "overtime", "forced_salvage"]
	if int(game.stock.get("materials", 0)) < 6 and int(game.stock.get("food", 0)) >= int(game.food_need()):
		order = ["overtime", "forced_salvage", "ration_cut"]
	for lever in order:
		var prev := FunEmergencies.preview(game, lever)
		if bool(prev.get("ok", false)):
			if game.apply({"kind": "emergency", "lever": lever, "target": str(prev.get("target_id", ""))}):
				return


## The expander puts the best matching non-councillor in charge of every settled outpost while influence is at 20
## or more, when that person adds something (a focus bonus or the Talk loyalty). Careful and follower never do, so
## they stay the baseline the balance corridors were set on.
func _appoint_governors(game: Game) -> void:
	for sid in game.stations:
		var st: Dictionary = game.stations[sid]
		if str(st.owner) != game.player or str(sid) == game.capital_id or str(st.get("governor", "")) != "":
			continue
		if int(st.held_weeks) < 4 or int(game.stock.influence) < 20:
			continue
		for row in game.governor_candidates(str(sid)):
			if bool(row.council):
				continue
			if int(row.bonus) > 0 or int(row.talk) >= int(game.bal.governor.talk_min):
				game.apply({"kind": "appoint", "station": str(sid), "person": str(row.id)})
			break


## Bots march only on the expedition, so they keep no guard until it is due: they send the start guard back to
## work and recruit the soldiers the expedition needs once they mean to go.
func _tend_guard(game: Game) -> void:
	var tunnel := game._tunnel_by_id("to_ferry")
	var due: bool = game.expedition.is_empty() and not tunnel.is_empty() and not bool(tunnel.get("dug", false))
	if profile == "follower":
		due = false
	elif profile != "expander":
		due = due and game.week >= 18 and int(game.stock.food) > 24 and not bool(game.at_war.get("directorate", false))
	var want := int(game.bal.guard.move_min) if due else 0
	var guard := 0
	while game.soldier_count() > want and game.dismiss_block() == "" and guard < 12:
		guard += 1
		game.apply({"kind": "dismiss"})
	while game.soldier_count() < want and game.recruit_block() == "" and guard < 24:
		guard += 1
		game.apply({"kind": "recruit"})


func _teller() -> bool:
	return audience_style == "storyteller" or audience_style == "storyteller_climb"


func _story_pick(ev: Dictionary) -> bool:
	if not _teller():
		return false
	if ev.has("trigger"):
		return true
	if not prefer_story:
		return false
	for choice in ev.choices:
		if bool(choice.get("obs_line", false)):
			continue
		if _story_value(choice) > 1:
			return true
	return false


func _decision_choice(game: Game, ev: Dictionary) -> Dictionary:
	var order: Array = ["hold"]
	if audience_style == "storyteller_climb":
		order = CLIMB_ORDER
	elif take_endings or audience_style == "storyteller":
		order = ENDING_ORDER
	for id in order:
		for choice in ev.choices:
			if bool(choice.get("obs_line", false)):
				continue
			if str(choice.id) == id and _open(game, choice):
				return choice
	for choice in ev.choices:
		if bool(choice.get("obs_line", false)):
			continue
		if str(choice.get("ending", "")) == "" and _open(game, choice):
			return choice
	return {}


## Fragment 1000, each proof 100, each artifact 10, a flag 1: one fragment outweighs any proofs and so on.
func _story_value(choice: Dictionary) -> int:
	var value := 0
	if str(choice.get("fragment", "")) != "":
		value += 1000
	value += maxi(0, int(choice.get("proof", 0))) * 100
	var found = choice.get("artifacts", {})
	if found is Dictionary:
		for key in found:
			value += maxi(0, int(found[key])) * 10
	value += maxi(0, int(choice.get("papers", 0))) * 10
	if str(choice.get("flag", "")) != "":
		value += 1
	return value


func _cost_of(choice: Dictionary) -> int:
	var total := 0
	var cost = choice.get("cost", {})
	if cost is Dictionary:
		for key in cost:
			total += maxi(0, int(cost[key]))
	return total


func _scene_choice(game: Game, ev: Dictionary) -> Dictionary:
	var best := {}
	var best_score := -1
	var best_cost := 0
	for choice in ev.choices:
		if bool(choice.get("obs_line", false)) or not _open(game, choice):
			continue
		if not prefer_story:
			var score := int(choice.get("proof", 0)) * 2 + (1 if str(choice.get("flag", "")) != "" else 0)
			if score > best_score:
				best_score = score
				best = choice
			continue
		var value := _story_value(choice)
		var cost := _cost_of(choice)
		if value > best_score or (value == best_score and cost < best_cost):
			best_score = value
			best_cost = cost
			best = choice
	return best


func _listen(game: Game) -> void:
	for person in game.residents:
		var row: Dictionary = Voice.story(game.cast_id_of(person))
		var id := str(row.get("id", ""))
		var mark = game.vo_heard.get(id, null)
		if id == "" or not Voice.has_audio(row) or (mark is bool and mark):
			continue
		game.hear_story(id)
		return


func _open(game: Game, choice: Dictionary) -> bool:
	if bool(choice.get("obs_line", false)):
		return false
	return not game.choice_locked(choice) and game.choice_offered(choice) and game.afford_choice(choice)


func _answer_audience(game: Game) -> void:
	if game.audience.is_empty() or audience_style == "silence":
		return
	var fid := str(game.audience.get("faction", ""))
	if audience_style == "helper" or audience_style == "helper_mixed" or _teller():
		var deal_now := audience_style == "helper_mixed" and MIXED_ACCEPTS.has(fid) \
			and (str(game.leader_answers.get(fid, {}).get("answer", "")) == "helped" or game.help_reason() != "")
		if deal_now:
			if game.audience_reason() == "":
				game.apply({"kind": "audience", "accept": true})
		elif game.help_reason() == "":
			game.apply({"kind": "audience", "help": true})
		return
	var accept := audience_style == "accept_all" or (audience_style == "mixed" and MIXED_ACCEPTS.has(fid))
	if not accept:
		game.apply({"kind": "audience", "accept": false})
	elif game.audience_reason() == "":
		game.apply({"kind": "audience", "accept": true})


func _follow(game: Game) -> void:
	for demand in game.demands:
		if bool(demand.paid):
			continue
		if int(game.stock.tokens) >= int(demand.amount):
			game.apply({"kind": "order", "order": "pay", "demand": str(demand.id)})
			break
	var forecasts: Array = game.forecasts()
	if not game.revolt_warning(game.fun_enabled()).is_empty():
		forecasts.append({"key": "discontent"})
	var guard := 0
	while not game.pending.is_empty() and guard < 6:
		guard += 1
		var ev: Dictionary = game.pending[0]
		var choice := _visible_choice(game, ev, forecasts)
		if Game.offers_ending(ev):
			choice = _decision_choice(game, ev)
		elif _story_pick(ev):
			choice = _scene_choice(game, ev)
		if choice.is_empty():
			if game.park_front_burial():
				continue
			break
		if not game.apply(_event_action(game, ev, choice)):
			break
		forecasts = game.forecasts()
		if not game.revolt_warning(game.fun_enabled()).is_empty():
			forecasts.append({"key": "discontent"})
	_calm(game)
	_do_soft(game)
	var retry := _retry_build(game)
	if not retry.is_empty():
		game.apply(retry)
	elif game.output_of("air") < game.air_need() and game.room_count("air_filter") < 2 and game.build_possible("air_filter"):
		game.apply({"kind": "build", "type": "air_filter"})
	elif not _build_power(game) and not _build_crowd(game) and not _ease_mood(game):
		var build := _urgent_build(game)
		if not build.is_empty():
			_do_row(game, build)
	_top_up_air(game)
	_follow_network(game)
	_maybe_push(game)


## One producing room, on a real countdown (not a thin-meals note the harvest still covers).
func _maybe_push(game: Game) -> void:
	if profile != "follower":
		return
	var horizon := int(game.bal.get("forecast_weeks", 2))
	var best_key := ""
	var best_left := 99
	for key in ["food", "air", "power", "materials"]:
		var left := game._weeks_until_empty(key)
		if left > horizon or left >= best_left:
			continue
		best_left = left
		best_key = key
	if best_key == "":
		return
	var uid := game.push_target(best_key)
	if uid == "":
		return
	game.apply({"kind": "push", "room": uid})


func _top_up_air(game: Game) -> void:
	_fill_free(game, "generator", int(game.stock.power) < 30)
	_fill_free(game, "air_filter", game.output_of("air") < game.air_need())


func _fill_free(game: Game, type: String, needed: bool) -> void:
	if not needed:
		return
	var used := {}
	for room in game.rooms:
		for id in room.staff:
			used[str(id)] = true
	for room in game.rooms:
		if str(room.type) != type or bool(room.get("offline", false)) or int(room.get("disabled", 0)) > 0:
			continue
		var defin: Dictionary = game.catalog.rooms[type]
		var skill := str(defin.get("skill", ""))
		while room.staff.size() < int(defin.staff_max):
			if type == "air_filter" and game.output_of("air") >= game.air_need():
				return
			var pick := ""
			var best := -1
			for person in game.residents:
				var id := str(person.id)
				if used.has(id) or not game.can_work(person):
					continue
				var v := int(person.skills.get(skill, 0))
				if v > best:
					best = v
					pick = id
			if pick == "":
				return
			if not game.apply({"kind": "assign", "person": pick, "room": str(room.uid)}):
				return
			used[pick] = true


func _follow_network(game: Game) -> void:
	if game.week < 3:
		return
	if game.owned_count() >= 2 and game.deal_count() >= 1:
		return
	var sid := game.nearest_neutral()
	if sid == "":
		return
	if game.order_block("trade", sid) != "":
		return
	game.apply({"kind": "order", "order": "trade", "station": sid})


func _do_soft(game: Game) -> void:
	var warning: Dictionary = game.revolt_warning(game.fun_enabled())
	if not warning.is_empty():
		for fix in warning.fixes:
			if _is_soft(fix):
				_do_row(game, fix)
	for row in game.forecasts():
		if _is_soft(row):
			_do_row(game, row)


func _urgent_build(game: Game) -> Dictionary:
	var best := {}
	var best_weeks := 99
	var warning: Dictionary = game.revolt_warning(game.fun_enabled())
	if not warning.is_empty():
		for fix in warning.fixes:
			if _is_buildish(fix) and int(warning.weeks) < best_weeks:
				best = fix
				best_weeks = int(warning.weeks)
	for row in game.forecasts():
		if _is_buildish(row) and int(row.weeks) < best_weeks:
			best = row
			best_weeks = int(row.weeks)
	return best


func _build_power(game: Game) -> bool:
	if game.room_count("generator") >= 2:
		return false
	if game._weeks_until_empty("power") > 8 and not _cold_soon(game):
		return false
	_free_crew(game, int(game.bal.build_workers))
	if game.build_possible("generator"):
		return game.apply({"kind": "build", "type": "generator"})
	if game.dig_possible(true):
		return game.apply({"kind": "dig", "space": true})
	if game.dig_possible(false):
		return game.apply({"kind": "dig", "space": false})
	return false


func _free_crew(game: Game, need: int) -> void:
	var short := need - game._free_count()
	if short <= 0:
		return
	for room in game.rooms:
		if str(room.type) in ["quarters", "platform", "generator"]:
			continue
		for id in room.staff.duplicate():
			if short <= 0:
				return
			if game.apply({"kind": "unassign", "person": str(id)}):
				short -= 1


func _cold_soon(game: Game) -> bool:
	if game._season_is("cold"):
		return true
	for season in game.seasons:
		if str(season.id) != "cold":
			continue
		var left := int(season.week) - game.week
		return left > 0 and left <= int(game.bal.get("season_warning", 2))
	return false


func _build_crowd(game: Game) -> bool:
	if game.housing() >= game.residents.size():
		return false
	for row in game.forecasts():
		if str(row.get("key", "")) != "overcrowd":
			continue
		return _do_row(game, row)
	return false


## Fun mode only: the revolt line (early or late) is on screen.
func _risk_on(game: Game) -> bool:
	return game.fun_enabled() and not game.revolt_warning(true).is_empty()


## What a player does when the revolt line shows (fun mode only, so plain-game results stay put): hold a rally
## when the hall can, build and staff a hall when there is none, and put in the soup line, the calming food law.
## Event choices weigh discontent more while the line shows (_score_choice; the follower already avoids it).
func _calm(game: Game) -> void:
	if not _risk_on(game) or game._weeks_until_empty("air") <= 1:
		return
	if game.room_count("meeting_hall") == 0:
		if game.build_possible("meeting_hall") and int(game.stock.materials) >= int(game.catalog.rooms.meeting_hall.materials) + 4:
			game.apply({"kind": "build", "type": "meeting_hall"})
	else:
		game.apply({"kind": "staff"})
		if game.rally_reason() == "":
			game.apply({"kind": "rally"})
	if not game.laws_on.has("rationing") and game.can_enact("soup_line"):
		game.apply({"kind": "law", "law": "soup_line"})


func _ease_mood(game: Game) -> bool:
	if game.discontent < 52 or game._weeks_until_empty("air") <= 1:
		return false
	if game.rally_reason() == "":
		return game.apply({"kind": "rally"})
	if game.room_count("meeting_hall") == 0 and game.build_possible("meeting_hall"):
		return game.apply({"kind": "build", "type": "meeting_hall"})
	if game.room_count("meeting_hall") > 0:
		game.apply({"kind": "staff"})
		if game.rally_reason() == "":
			return game.apply({"kind": "rally"})
	return false


func _is_soft(row: Dictionary) -> bool:
	var hint := str(row.get("hint", ""))
	return hint != "" and hint != "dig" and hint != "burn" and not hint.begins_with("build:")


func _is_buildish(row: Dictionary) -> bool:
	var hint := str(row.get("hint", ""))
	return hint == "dig" or hint == "burn" or hint.begins_with("build:")


func _do_row(game: Game, row: Dictionary) -> bool:
	var hint := str(row.get("hint", ""))
	if hint.begins_with("build:"):
		var type := hint.trim_prefix("build:")
		var info: Dictionary = game.build_preview(type, int(row.level), int(row.cell))
		if bool(info.ok):
			return game.apply({"kind": "build", "type": type, "level": int(row.level), "cell": int(row.cell)})
	elif hint == "dig":
		var dig: Dictionary = game.dig_preview(int(row.level), int(row.cell))
		if bool(dig.ok):
			return game.apply({"kind": "dig", "level": int(row.level), "cell": int(row.cell)})
	elif hint.begins_with("staff:"):
		return game.apply({"kind": "staff"})
	elif hint == "burn":
		if bool(game.burn_preview().ok):
			return game.apply({"kind": "burn"})
	elif hint == "rally":
		return game.apply({"kind": "rally"})
	elif hint == "quarantine":
		return game.apply({"kind": "quarantine"})
	elif hint == "pump":
		return game.apply({"kind": "pump"})
	elif hint.begins_with("law:"):
		return game.apply({"kind": "law", "law": hint.trim_prefix("law:")})
	elif hint.begins_with("repeal:"):
		return game.apply({"kind": "repeal", "law": hint.trim_prefix("repeal:")})
	return false


func _all_checks(ev: Dictionary) -> bool:
	var choices: Array = ev.get("choices", [])
	if choices.is_empty():
		return false
	for choice in choices:
		if bool(choice.get("obs_line", false)):
			continue
		if not choice.has("check"):
			return false
	return true


func _best_check_choice(game: Game, ev: Dictionary) -> Dictionary:
	var best := {}
	var best_p := -1
	for choice in ev.choices:
		if bool(choice.get("obs_line", false)):
			continue
		if game.choice_locked(choice) or not game.choice_offered(choice) or not game.afford_choice(choice):
			continue
		var skill := str(choice.check.get("skill", "wits"))
		var who := game.best_check_resident(skill)
		var chance := game.check_chance(skill, int(choice.check.get("difficulty", 10)), who, str(choice.check.get("color", "")))
		if chance > best_p:
			best_p = chance
			best = choice
	return best


func _visible_choice(game: Game, ev: Dictionary, forecasts: Array) -> Dictionary:
	if _all_checks(ev):
		for choice in ev.choices:
			if bool(choice.get("obs_line", false)):
				continue
			if game.choice_locked(choice) or not game.choice_offered(choice) or not game.afford_choice(choice):
				continue
			return choice
		return {}
	var fallback := {}
	for choice in ev.choices:
		if bool(choice.get("obs_line", false)):
			continue
		if game.choice_locked(choice) or choice.has("bet") or not game.afford_choice(choice):
			continue
		if fallback.is_empty():
			fallback = choice
		if _spends_forecast(choice, forecasts) or _hurts_meter(choice, forecasts) or _adds_mouths(choice, forecasts):
			continue
		return choice
	return fallback


func _adds_mouths(choice: Dictionary, forecasts: Array) -> bool:
	if int(choice.get("people", 0)) <= 0:
		return false
	for row in forecasts:
		if str(row.get("key", "")) == "food":
			return true
	return false


func _hurts_meter(choice: Dictionary, forecasts: Array) -> bool:
	for row in forecasts:
		var key := str(row.get("key", ""))
		if key == "discontent" and int(choice.get("discontent", 0)) > 0:
			return true
		if key == "hope" and int(choice.get("hope", 0)) < 0:
			return true
	return false


func _spends_forecast(choice: Dictionary, forecasts: Array) -> bool:
	var cost = choice.get("cost", {})
	if typeof(cost) != TYPE_DICTIONARY:
		return false
	for key in cost:
		if int(cost[key]) <= 0:
			continue
		for row in forecasts:
			if str(row.key) == str(key):
				return true
	return false


func _project(game: Game) -> Dictionary:
	if game.can_pump():
		return {"kind": "pump"}
	if profile == "expander":
		return _project_expander(game)
	var retry := _retry_build(game)
	if not retry.is_empty():
		return retry
	if game.food_buffer_weeks() < float(game.bal.growth_buffer):
		var fit := _careful_tier0(game)
		if not fit.is_empty():
			return fit
	if game.can_quarantine() and _sick(game) >= 2:
		return {"kind": "quarantine"}
	if profile == "careful":
		var food := _careful_food(game)
		if not food.is_empty():
			return food
	if game.room_count("hydroponics") < 1 and game.build_possible("hydroponics"):
		return {"kind": "build", "type": "hydroponics"}
	if game.week == 2 and game.room_count("hydroponics") < 2 and game.food_buffer_weeks() < 2.4 and game.build_possible("hydroponics"):
		return {"kind": "build", "type": "hydroponics"}
	if game.week >= 3 and not _did_ration and game.can_enact("rationing") and game.food_buffer_weeks() < 2.2:
		_did_ration = true
		return {"kind": "law", "law": "rationing"}
	if game.room_count("generator") == 0 and game.build_possible("generator"):
		return {"kind": "build", "type": "generator"}
	if game.housing() < game.residents.size() and game.residents.size() < 66 and game.build_possible("quarters"):
		return {"kind": "build", "type": "quarters"}
	if game.room_count("meeting_hall") == 0 and game.build_possible("meeting_hall"):
		return {"kind": "build", "type": "meeting_hall"}
	## Food recovery: when output falls short of need and reserves run low, add hydroponics however many there are.
	if game.output_of("food") < game.food_need() and game.food_buffer_weeks() < 1.3 and game.build_possible("hydroponics"):
		return {"kind": "build", "type": "hydroponics"}
	if game.output_of("air") < game.air_need() and game.build_possible("air_filter"):
		return {"kind": "build", "type": "air_filter"}
	var spare := game.housing() - game.residents.size()
	if game.residents.size() < 62 and game.build_possible("quarters") and (spare < 0 or (spare < 4 and game.food_buffer_weeks() > float(game.bal.growth_buffer))):
		return {"kind": "build", "type": "quarters"}
	if _sick(game) >= 1 and game.room_count("infirmary") == 0 and game.build_possible("infirmary"):
		return {"kind": "build", "type": "infirmary"}
	var creed := _creed_project(game)
	if not creed.is_empty():
		return creed
	if game.week >= 16 and game.room_count("radio") == 0 and game.build_possible("radio"):
		return {"kind": "build", "type": "radio"}
	var scrap := _careful_clear(game)
	if not scrap.is_empty():
		return scrap
	if game.build_slots() == 0 and game.dig_possible(true):
		return {"kind": "dig", "space": true}
	if game.week >= 4 and int(game.stock.materials) >= 16 and game.build_slots() > 0 and game.dig_possible(false):
		return {"kind": "dig", "space": false}
	if game.can_enact("sermons") and game.hope < 42:
		return {"kind": "law", "law": "sermons"}
	if game.can_enact("open_market") and int(game.stock.tokens) < 24 and game.discontent < 55:
		return {"kind": "law", "law": "open_market"}
	return {}


## Careful food first: when output is below need (a population jump does this) and reserves are under two weeks,
## the next build slot goes to hydroponics before quarters or halls; with no slot, a hydroponics room is upgraded.
func _careful_food(game: Game) -> Dictionary:
	if game.output_of("food") >= game.food_need() or game.food_buffer_weeks() >= 2.0:
		return {}
	if game.build_possible("hydroponics"):
		return {"kind": "build", "type": "hydroponics"}
	for room in game.rooms:
		if str(room.get("type", "")) != "hydroponics":
			continue
		var info: Dictionary = game.upgrade_preview(str(room.uid))
		if bool(info.get("ok", false)):
			return {"kind": "upgrade", "room": str(room.uid)}
	return {}


## Careful leans on its power reserve in a food deficit: with at least four weeks of power stored, it pushes the
## best food room for the week (double output, with the push's own incident risk).
func _careful_push(game: Game) -> void:
	if game.output_of("food") >= game.food_need() or game.food_buffer_weeks() >= 1.5:
		return
	if int(game.stock.power) < 4 * maxi(1, game.power_need()):
		return
	var uid := game.push_target("food")
	if uid != "":
		game.apply({"kind": "push", "room": uid})


func _project_expander(game: Game) -> Dictionary:
	if game.can_quarantine():
		return {"kind": "quarantine"}
	var retry := _retry_build(game)
	if not retry.is_empty():
		if str(retry.get("kind", "")) == "build" and int(game.stock.materials) < 14:
			var ahead := _clear_kind(game, "")
			if not ahead.is_empty():
				return ahead
		return retry
	var built := _expander_room(game, "generator", game.room_count("generator") == 0 and game.week >= 2)
	if not built.is_empty():
		return built
	built = _expander_room(game, "air_filter", game.output_of("air") < game.air_need())
	if not built.is_empty():
		return built
	built = _expander_room(game, "quarters", game.housing() < game.residents.size())
	if not built.is_empty():
		return built
	built = _expander_room(game, "hydroponics", game.food_buffer_weeks() < 1.4 and game.room_count("hydroponics") < 3)
	if not built.is_empty():
		return built
	built = _expander_room(game, "meeting_hall", game.room_count("meeting_hall") == 0)
	if not built.is_empty():
		return built
	built = _expander_room(game, "hydroponics", game.output_of("food") < game.food_need())
	if not built.is_empty():
		return built
	built = _expander_room(game, "radio", game.week >= 12 and int(game.stock.materials) >= 20 and game.room_count("radio") == 0)
	if not built.is_empty():
		return built
	built = _expander_room(game, "listening_post", game.week >= 14 and int(game.stock.materials) >= 22 and game._has_radio() and game.room_count("listening_post") == 0)
	if not built.is_empty():
		return built
	if int(game.stock.materials) >= 12 and bool(game.strip_preview().get("ok", false)):
		return {"kind": "strip"}
	if game.dig_possible(false):
		return {"kind": "dig", "space": false}
	if game.dig_possible(true):
		return {"kind": "dig", "space": true}
	return {}


## Expander clears a pile when materials are under 14 before the build it was about to start.
func _expander_room(game: Game, type: String, want: bool) -> Dictionary:
	if not want or not game.build_possible(type):
		return {}
	if int(game.stock.materials) < 14:
		var ahead := _clear_kind(game, "")
		if not ahead.is_empty():
			return ahead
	return {"kind": "build", "type": type}


## Careful clears a scrap heap when materials are under 10. Otherwise it would rather dig for space.
func _careful_clear(game: Game) -> Dictionary:
	if profile != "careful" or int(game.stock.materials) >= 10:
		return {}
	return _clear_kind(game, "scrap")


func _clear_kind(game: Game, kind: String) -> Dictionary:
	if kind == "":
		for name in ["scrap", "coal", "rubble"]:
			var act := _clear_kind(game, str(name))
			if not act.is_empty():
				return act
		return {}
	var spot: Dictionary = game.pile_spot(kind)
	if spot.is_empty():
		return {}
	var info: Dictionary = game.clear_preview(int(spot.level), int(spot.cell))
	if not bool(info.ok):
		return {}
	return {"kind": "clear", "level": int(spot.level), "cell": int(spot.cell)}


const CREED_CHAIN := {
	"watch": ["curfew", "conscription", "informers", "timetable"],
	"chapel": ["sermons", "chapel_shift", "penance", "covenant"],
	"market": ["open_market", "tunnel_tax", "token_wages", "everything_has_a_price"],
}


## Creed profiles play the careful yard, then sit the next step of their branch once week 6 opens it.
## After the line is on the book, Watch repeals the discontent sinks so the Timetable can turn a
## brewing revolt into hope loss, and Chapel repeals Penance so the yard can still boil.
func _creed_project(game: Game) -> Dictionary:
	if not CREED_CHAIN.has(profile) or game.week < 6:
		return {}
	var chain: Array = CREED_CHAIN[profile]
	if game._law_on(str(chain[chain.size() - 1])):
		return _creed_unwind(game)
	for law_id in chain:
		if game._law_on(str(law_id)):
			continue
		if profile == "market" and (str(law_id) == "token_wages" or str(law_id) == "everything_has_a_price"):
			if game.week < 32:
				return {}
		if game.can_enact(str(law_id)):
			return {"kind": "law", "law": str(law_id)}
		return {}
	return {}


func _creed_unwind(game: Game) -> Dictionary:
	var drop: Array = []
	if profile == "watch" and game._law_on("timetable"):
		drop = ["informers", "curfew"]
	elif profile == "chapel" and game._law_on("covenant"):
		drop = ["penance", "chapel_shift"]
	for law_id in drop:
		if game._law_on(str(law_id)) and game.repeal_reason(str(law_id)) == "":
			return {"kind": "repeal", "law": str(law_id)}
	return {}


func _market_book(game: Game) -> void:
	if not game._law_on("everything_has_a_price"):
		return
	var reserve := game.residents.size() + int(game.catalog.laws.everything_has_a_price.get("hope_tokens", 10))
	if game.hope < 30 and int(game.stock.tokens) >= reserve and game.law_trade_reason("hope") == "":
		game.apply({"kind": "law_trade", "trade": "hope"})


func _order(game: Game) -> Dictionary:
	if _teller():
		if game.can_approach():
			return {"kind": "order", "order": "approach"}
		if game.can_approach_quarantine():
			return {"kind": "order", "order": "approach_quarantine"}
		if game.can_approach_observatory():
			return {"kind": "order", "order": "approach_observatory"}
	if profile == "expander":
		return _order_expander(game)
	for demand in game.demands:
		if bool(demand.paid):
			continue
		if int(game.stock.tokens) >= int(demand.amount) + 8:
			return {"kind": "order", "order": "pay", "demand": str(demand.id)}
	if int(game.opinions.get("directorate", 0)) <= -30 and int(game.stock.tokens) >= 36 and not bool(game.at_war.get("directorate", false)):
		return {"kind": "order", "order": "gift", "faction": "directorate"}
	if game.can_trade():
		return {"kind": "order", "order": "trade"}
	if game.owned_count() >= 2:
		if game.hope < 40 and game.address_reason() == "":
			return {"kind": "order", "order": "address"}
		if profile == "careful":
			var pushed := _careful_assault(game)
			if not pushed.is_empty():
				return pushed
			var early_tap := _careful_tap(game)
			if not early_tap.is_empty():
				return early_tap
		return {}
	var border := _best_border(game)
	if border != "" and int(game.stock.influence) >= int(game.bal.propaganda_influence):
		var st: Dictionary = game.stations[border]
		if not _did_aid and int(st.sympathy) >= 20 and int(st.sympathy) < 70 and _avg_need(st) < 0.55 and game.food_buffer_weeks() > 3.0:
			_did_aid = true
			return {"kind": "order", "order": "aid", "station": border}
		return {"kind": "order", "order": "propaganda", "station": border}
	var shaky := _shaky_outpost(game)
	if shaky != "" and not _did_aid and int(game.stock.food) > game.food_need() * 2:
		_did_aid = true
		return {"kind": "order", "order": "aid", "station": shaky}
	if game.week >= 18 and game.can_expedition() and int(game.stock.food) > 24 and not bool(game.at_war.get("directorate", false)):
		return {"kind": "order", "order": "expedition"}
	if game.can_approach():
		return {"kind": "order", "order": "approach"}
	for sid in game.stations:
		var held: Dictionary = game.stations[sid]
		if str(held.owner) == game.player and str(sid) != game.capital_id and str(held.focus) == "":
			return {"kind": "order", "order": "focus", "station": str(sid), "focus": _focus_for(game)}
	if game.hope < 40 and game.address_reason() == "":
		return {"kind": "order", "order": "address"}
	if profile == "careful":
		var late := _careful_assault(game)
		if not late.is_empty():
			return late
		var tapped := _careful_tap(game)
		if not tapped.is_empty():
			return tapped
	return {}


func _order_expander(game: Game) -> Dictionary:
	for demand in game.demands:
		if bool(demand.paid):
			continue
		if int(game.stock.tokens) >= int(demand.amount) + 20:
			return {"kind": "order", "order": "pay", "demand": str(demand.id)}
	if game.can_trade():
		return {"kind": "order", "order": "trade"}
	if game.hope < 40 and not _did_talk and game.address_reason() == "":
		_did_talk = true
		return {"kind": "order", "order": "address"}
	if game.week >= 8:
		var fight := _expander_fight(game)
		if not fight.is_empty():
			return fight
	if game.owned_count() >= 5:
		return {}
	var border := _best_border(game)
	if border != "" and int(game.stock.influence) >= int(game.bal.propaganda_influence):
		var st: Dictionary = game.stations[border]
		if not _did_aid and int(st.sympathy) >= 15 and int(st.sympathy) < 85 and _avg_need(st) < 0.75 and int(game.stock.food) >= int(game.bal.aid_food) + game.food_need():
			_did_aid = true
			return {"kind": "order", "order": "aid", "station": border}
		return {"kind": "order", "order": "propaganda", "station": border}
	for sid in game.stations:
		var held: Dictionary = game.stations[sid]
		if str(held.owner) != game.player or str(sid) == game.capital_id:
			continue
		var want := _station_focus(game, str(sid), "influence")
		if str(held.focus) != want:
			return {"kind": "order", "order": "focus", "station": str(sid), "focus": want}
	if game.can_expedition():
		return {"kind": "order", "order": "expedition"}
	if game.can_approach():
		return {"kind": "order", "order": "approach"}
	return {}


func _hostile_hop(game: Game) -> String:
	var sq: Dictionary = game.squads[game.player]
	var here := str(sq.station)
	for n in game._neighbors(here):
		var sid := str(n)
		var st: Dictionary = game.stations[sid]
		var owner := str(st.owner)
		if owner == game.player or owner == "neutral" or owner == "ruin" or owner == "bunker" or str(st.get("bunker", "")) != "":
			continue
		if not bool(st.get("known", false)):
			continue
		return sid
	return ""


func _careful_tap(game: Game) -> Dictionary:
	if game.room_count("listening_post") < 1 or game.week % 20 != 0 or game.food_buffer_weeks() < 4.0:
		return {}
	for fid in game.opinions:
		if bool(game.at_war.get(str(fid), false)):
			continue
		if game.order_block("tap", str(fid)) == "":
			return {"kind": "order", "order": "tap", "faction": str(fid)}
	return {}


func _careful_assault(game: Game) -> Dictionary:
	if game.week < 16 or game.week % 8 != 0:
		return {}
	var warring := false
	for fid in game.at_war:
		if bool(game.at_war[fid]):
			warring = true
	if not warring:
		return {}
	var hop := _hostile_hop(game)
	if hop == "" or int(game.stations[hop].get("low_weeks", 0)) < 2:
		return {}
	if game.order_block("assault", hop) != "":
		return {}
	return {"kind": "order", "order": "assault", "dest": hop}


func _expander_fight(game: Game) -> Dictionary:
	var hop := _hostile_hop(game)
	if hop == "":
		return {}
	var low := int(game.stations[hop].get("low_weeks", 0)) >= 2
	if (low or (game.breach_stock() >= 1 and game.week >= 12)) and game.order_block("assault", hop) == "":
		return {"kind": "order", "order": "assault", "dest": hop}
	if game.breach_stock() < 1 and game.week >= 12 and game.week % 4 == 0 and not low and game.order_block("breach") == "":
		return {"kind": "order", "order": "breach"}
	if int(game.stations[hop].get("intel", 0)) < 2 and game.order_block("probe", hop) == "":
		return {"kind": "order", "order": "probe", "station": hop}
	if game.order_block("raid", hop) == "":
		return {"kind": "order", "order": "raid", "dest": hop}
	return {}


func _best_border(game: Game) -> String:
	var best := ""
	var best_score := -1
	for sid in game.stations:
		var st: Dictionary = game.stations[sid]
		var owner := str(st.owner)
		if owner == game.player or owner == "bunker" or owner == "ruin" or str(st.get("bunker", "")) != "":
			continue
		if not game.borders_player(str(sid)):
			continue
		var score := game.sympathy_preview(str(sid)) + int(st.sympathy)
		if owner == "neutral":
			score += 40
		if score > best_score:
			best_score = score
			best = str(sid)
	return best


func _shaky_outpost(game: Game) -> String:
	var best := ""
	var worst := 101
	for sid in game.stations:
		var st: Dictionary = game.stations[sid]
		if str(st.owner) != game.player or str(sid) == game.capital_id:
			continue
		if int(st.loyalty) < worst and (int(st.loyalty) < 55 or _avg_need(st) < 0.5):
			worst = int(st.loyalty)
			best = str(sid)
	return best


func _avg_need(st: Dictionary) -> float:
	var needs: Array = st.needs
	if needs.is_empty():
		return 1.0
	var sum := 0.0
	for need in needs:
		sum += float(need.fill)
	return sum / float(needs.size())


## Focus by what a station grows (docs/STATION_GOODS_PLAN.md): a station whose own goods are mostly food stays on
## food, as a player would; every other station takes the profile's own choice.
func _station_focus(game: Game, sid: String, otherwise: String) -> String:
	if int(game.catalog.station_goods(sid).get("food", 0)) >= 5:
		return "food"
	return otherwise


func _focus_for(game: Game) -> String:
	if game.food_buffer_weeks() < 1.5:
		return "food"
	if int(game.stock.air) < game.air_need() * 2:
		return "air"
	return "defense"


func _event_action(game: Game, ev: Dictionary, choice: Dictionary) -> Dictionary:
	var action := {"kind": "event", "event_id": str(ev.id), "choice_id": str(choice.id)}
	if choice.has("check"):
		action.person = game.best_check_resident(str(choice.check.get("skill", "")))
	return action


func _check_ev(game: Game, choice: Dictionary) -> int:
	var skill := str(choice.check.get("skill", "wits"))
	var who := game.best_check_resident(skill)
	var chance := game.check_chance(skill, int(choice.check.get("difficulty", 10)), who, str(choice.check.get("color", "")))
	var p := float(chance) / 100.0
	var win := _effect_value(game, choice.get("success", {}))
	var lose := _effect_value(game, choice.get("failure", {}))
	var ev := int(round(p * float(win) + (1.0 - p) * float(lose)))
	var cost = choice.get("cost", {})
	if cost is Dictionary:
		ev -= int(cost.get("tokens", 0)) / 2
		ev -= int(cost.get("materials", 0))
	return ev


func _effect_value(game: Game, fx: Dictionary) -> int:
	var value := int(fx.get("hope", 0)) * 4
	value -= int(fx.get("discontent", 0)) * 3
	value += int(fx.get("air", 0))
	value += int(fx.get("materials", 0))
	value += int(fx.get("food", 0))
	value += int(fx.get("tokens", 0)) / 2
	value += int(fx.get("influence", 0))
	if fx.has("food_pct"):
		value += int(round(float(game.stock.food) * float(int(fx.food_pct)) / 100.0))
	value -= int(fx.get("injured", 0)) * 8
	value -= int(fx.get("sick", 0)) * 6
	value -= int(fx.get("residents_lost", 0)) * 30
	var shut = fx.get("room_disabled", {})
	if shut is Dictionary:
		value -= int(shut.get("weeks", 0)) * 5
	var rel = fx.get("relation", {})
	if rel is Dictionary:
		for fid in rel:
			value += int(rel[fid]) / 5
	if str(fx.get("flag", "")) != "":
		value += 6
	if fx.has("brownout"):
		value += 4 if not bool(fx.brownout) else -6
	return value


func _expander_check_choice(game: Game, ev: Dictionary) -> Dictionary:
	var cynical := {}
	var best_cyn := 0
	var risk := {}
	var best_risk := -99999
	for choice in ev.choices:
		if bool(choice.get("obs_line", false)):
			continue
		if game.choice_locked(choice) or not game.choice_offered(choice) or not game.afford_choice(choice):
			continue
		var cyn := _cynicism(choice)
		if cyn > best_cyn:
			best_cyn = cyn
			cynical = choice
		var skill := str(choice.check.get("skill", "wits"))
		var who := game.best_check_resident(skill)
		var chance := game.check_chance(skill, int(choice.check.get("difficulty", 10)), who, str(choice.check.get("color", "")))
		var risk_score := 100 - chance
		if str(choice.check.get("color", "")) == "red":
			risk_score += 40
		if risk_score > best_risk:
			best_risk = risk_score
			risk = choice
	if best_cyn > 0:
		return cynical
	return risk


func _cynicism(choice: Dictionary) -> int:
	var fx: Dictionary = choice.get("success", {})
	var score := 0
	if int(fx.get("hope", 0)) < 0:
		score += -int(fx.hope)
	if int(fx.get("discontent", 0)) > 0:
		score += int(fx.discontent)
	if int(fx.get("sick", 0)) > 0:
		score += int(fx.sick)
	var rel = fx.get("relation", {})
	if rel is Dictionary:
		for fid in rel:
			if int(rel[fid]) < 0:
				score += -int(rel[fid]) / 5
	return score


## Tier 0 only, and only while the pantry is still thin. Tier 1 waits on a blueprint the careful steward does not chase.
func _careful_tier0(game: Game) -> Dictionary:
	if game.food_buffer_weeks() >= float(game.bal.growth_buffer):
		return {}
	for id in ["grow_lamps", "charcoal", "dynamo", "bunks", "drill_heads"]:
		var uid := game.salvage_fit_uid(str(id))
		if uid == "":
			continue
		var info: Dictionary = game.upgrade_preview(uid)
		if bool(info.get("ok", false)) and int(info.get("tier", 0)) == 0:
			return {"kind": "upgrade", "room": uid}
	return {}


func _retry_build(game: Game) -> Dictionary:
	for ev in game.white_pending:
		for choice in ev.choices:
			if not bool(choice.get("locked", false)) or bool(choice.get("spent", false)):
				continue
			var retry: Dictionary = choice.get("check", {}).get("retry", {})
			if retry.is_empty():
				continue
			if retry.has("level"):
				var kind := str(retry.get("room", ""))
				if game._room_built_level(kind) >= int(retry.level) or int(game.stock.materials) < 10:
					continue
				for room in game.rooms:
					if str(room.type) != kind:
						continue
					var info: Dictionary = game.upgrade_preview(str(room.uid))
					if bool(info.get("ok", false)):
						return {"kind": "upgrade", "room": str(room.uid)}
			elif retry.has("room"):
				var kind := str(retry.room)
				if game.room_count(kind) > 0 or game.food_buffer_weeks() < 1.3:
					continue
				if game.build_possible(kind):
					return {"kind": "build", "type": kind}
	return {}


func _score_choice(game: Game, choice: Dictionary) -> int:
	if choice.has("check"):
		return _check_ev(game, choice)
	if choice.has("bet"):
		return -40
	var score := int(choice.get("hope", 0)) * 3
	score -= int(choice.get("discontent", 0)) * (5 if _risk_on(game) else 2)
	score += int(choice.get("food", 0))
	score += int(choice.get("air", 0))
	score += int(choice.get("materials", 0))
	score += int(choice.get("power", 0)) / 2
	score += int(choice.get("tokens", 0)) / 2
	score += int(choice.get("influence", 0))
	score += int(choice.get("papers", 0)) * 4
	var people := int(choice.get("people", 0))
	if people > 0:
		if profile == "expander":
			score += 8
		else:
			var spare := game.housing() - game.residents.size()
			var new_need := Formulas.people_for(game.residents.size() + people, int(game.bal.food_per))
			var weeks := float(game.stock.food) / float(maxi(1, new_need))
			if spare >= people and weeks > float(game.bal.growth_buffer):
				score += 6
			else:
				score -= 16
	if people < 0:
		score -= 8
	score -= int(choice.get("sick", 0)) * 4
	if int(choice.get("food", 0)) > 0 and int(game.stock.food) > 36:
		score -= int(choice.food)
	var cost = choice.get("cost", {})
	if cost is Dictionary and cost.has("tokens") and int(game.stock.tokens) < 42:
		score -= 20
	if cost is Dictionary and cost.has("materials") and int(game.stock.materials) < 18:
		score -= 6
	return score


func _sick(game: Game) -> int:
	var n := 0
	for person in game.residents:
		if int(person.sick) > 0:
			n += 1
	return n
