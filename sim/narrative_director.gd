class_name NarrativeDirector
extends RefCounted

## New player-run narrative contract. Unflagged saves and reference simulations
## retain their original scheduling and RNG consumption.
static func enabled(game) -> bool:
	return game != null and bool(game.flags.get("narrative_v1", false))


## How many people this run began with: the From One Room roster, or balance.json start_pop. Opening lines that
## state a headcount pick their variant by this.
static func start_count(game) -> int:
	return OriginCampaign.ORIGIN_ROSTER.size() if OriginCampaign.is_from_one(game) else int(game.bal.start_pop)


static func start(game, origin: String = "classic") -> void:
	if OriginCampaign.normalize_origin(origin) == "from_one" or OriginCampaign.is_from_one(game):
		if not OriginCampaign.is_from_one(game):
			OriginCampaign.begin_flags(game)
		OriginCampaign.start_dawn_cards(game)
		return
	if enabled(game):
		return
	game.flags["narrative_v1"] = true
	game.flags["campaign_origin"] = "classic"
	game.audience = {}
	# Queue in reading order before the already prepared Week 1 fault.
	for id in ["narrative_neighbors", "narrative_silence"]:
		var ev: Dictionary = game._event_by_id(id)
		if game._present_event(ev):
			game.pending.push_front(game.pending.pop_back())


static func allowed(game, ev: Dictionary) -> bool:
	if not enabled(game):
		return true
	var event_id := str(ev.get("id", ""))
	if event_id.begins_with("origin_"):
		if not OriginCampaign.is_from_one(game):
			return false
		if event_id == "origin_p1_air":
			return true
		return game.flags.has("narrative_factions")
	if event_id not in ["narrative_silence", "narrative_neighbors"] and not game.flags.has("narrative_factions"):
		return false
	if OriginCampaign.prologue_closed_gate(game):
		if OriginCampaign.CLOSED_GATE_BLOCKED_EVENTS.has(event_id):
			return false
		if event_id == "st1_first_paper" and (OriginCampaign.phase(game) < 3 or int(game.room_count("workshop")) < 1):
			return false
	var rule: Dictionary = game.catalog.narrative.get("rules", {}).get(event_id, {})
	for id in rule.get("completed", []):
		if not game.flags.has("narrative_done_" + str(id)):
			return false
	for key in rule.get("flags", []):
		if not game.flags.has(str(key)):
			return false
	for kind in rule.get("rooms", []):
		if game.room_count(str(kind)) == 0:
			return false
	for fid in rule.get("audiences", []):
		if not game.audience_last.has(str(fid)):
			return false
	for id in rule.get("residents", []):
		var present := false
		for person in game.residents:
			if str(person.id) == str(id) and int(person.get("absent", 0)) == 0:
				present = true
				break
		if not present:
			return false
	if int(game.stats.get("named_dead", 0)) < int(rule.get("min_deaths", 0)):
		return false
	if rule.has("recent_birth"):
		var newborn := false
		for person in game.residents:
			var age: int = int(game.week) - int(person.get("born_week", -999))
			if game._is_child(person) and age >= 0 and age <= int(rule.recent_birth):
				newborn = true
				break
		if not newborn:
			return false
	return game.week >= int(rule.get("min_week", 1))


static func resolved(game, ev: Dictionary) -> void:
	if enabled(game):
		game.flags["narrative_done_" + str(ev.id)] = true
		OriginCampaign.check_progression(game)


static func on_dawn(game) -> void:
	if not enabled(game):
		return
	if OriginCampaign.is_from_one(game):
		OriginCampaign.check_progression(game)
	var id := ""
	var paper_ready: bool = game.week >= 3
	if OriginCampaign.is_from_one(game):
		paper_ready = OriginCampaign.phase(game) >= 3 and int(game.room_count("workshop")) >= 1
	var gate_call_ready: bool = game.week >= 7 and (not OriginCampaign.is_from_one(game) or OriginCampaign.phase(game) >= 4)
	if paper_ready and not game.flags.has("narrative_done_st1_first_paper"):
		id = "st1_first_paper"
	elif gate_call_ready and not game.flags.has("narrative_done_narrative_gate_call"):
		id = "narrative_gate_call"
	if id == "":
		return
	for i in game.pending.size():
		if str(game.pending[i].id) == id:
			var queued: Dictionary = game.pending[i]
			game.pending.remove_at(i)
			game.pending.push_front(queued)
			return
	var ev: Dictionary = game._event_by_id(id)
	if game._present_event(ev):
		game.pending.push_front(game.pending.pop_back())


static func audience_allowed(game, fid: String) -> bool:
	if not enabled(game):
		return true
	if not game.flags.has("narrative_factions"):
		return false
	if OriginCampaign.prologue_closed_gate(game):
		return false
	# Knowing about papers is required even when the player chose to burn them.
	# Bernie can discuss a destroyed copy without inventing a second physical copy.
	return fid != "depot" or game.flags.has("narrative_done_st1_first_paper")
