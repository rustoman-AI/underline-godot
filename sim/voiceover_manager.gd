class_name VoiceoverManager
extends RefCounted

## Runtime adapter for data/vo/fun_upgrade.json (type == "fun_cue").
## Pure presentation layer: never mutates Game state or RNG, deduplicates per receipt,
## respects mandatory speech priority, and falls back silently when audio files are absent.

const COOLDOWN_WEEKS := 3
const MANDATORY_KINDS := ["story", "leader", "event_show", "event"]

static var _by_trigger: Dictionary = {}
static var _indexed := false
static var _seen_receipts: Dictionary = {}
static var _shortage_state: Dictionary = {}
static var _queued_after: Dictionary = {}


static func ensure_loaded() -> void:
	if _indexed and Voice.loaded:
		return
	Voice.load_all()
	_by_trigger.clear()
	for kind in ["fun_cue", "narrative_cue"]:
		for row in Voice.of_type(kind):
			var trig := str(row.get("trigger", ""))
			if trig != "":
				_by_trigger[trig] = row
	_indexed = true


static func reset_session() -> void:
	_seen_receipts.clear()
	_shortage_state.clear()
	_queued_after.clear()


static func row_for_trigger(trigger: String) -> Dictionary:
	ensure_loaded()
	return _by_trigger.get(trigger, {})


static func has_trigger(trigger: String) -> bool:
	return not row_for_trigger(trigger).is_empty()


static func subtitle_for_trigger(trigger: String) -> String:
	var row := row_for_trigger(trigger)
	if row.is_empty():
		return ""
	return Voice.text(row)


## Seeds already-acknowledged receipts after loading a saved run so reload never replays old VO.
static func sync_loaded_game(game) -> void:
	if game == null:
		return
	var gid := int(game.get_instance_id())
	var seen: Dictionary = _seen_receipts.get(gid, {})
	var fun: Dictionary = game.get("fun") if game.get("fun") is Dictionary else {}
	if not fun.is_empty():
		var hook: Dictionary = fun.get("dawn_hook", {})
		if bool(hook.get("acknowledged", false)) and int(hook.get("id", 0)) > 0:
			seen["hook:%d" % int(hook.id)] = true
		var pres: Dictionary = fun.get("pressure_result", {})
		if bool(pres.get("acknowledged", false)) and int(pres.get("id", 0)) > 0:
			seen["pressure:%d" % int(pres.id)] = true
		for debt in fun.get("debts", []):
			if debt is Dictionary and bool(debt.get("applied", false)):
				seen["debt:%d" % int(debt.get("id", 0))] = true
		var opening: Dictionary = fun.get("opening", {})
		var step := int(opening.get("step", 0))
		if step >= 1:
			seen["open:w1"] = true
		if step >= 2:
			seen["open:w2"] = true
	if str(game.over) != "":
		# Allow the ending screen to speak once if opened fresh, unless explicitly marked
		pass
	_seen_receipts[gid] = seen
	_seed_shortage_baseline(game)


static func mark_seen(game, receipt_key: String) -> void:
	if game == null or receipt_key == "":
		return
	var gid := int(game.get_instance_id())
	var seen: Dictionary = _seen_receipts.get(gid, {})
	seen[receipt_key] = true
	_seen_receipts[gid] = seen


static func was_seen(game, receipt_key: String) -> bool:
	if game == null or receipt_key == "":
		return false
	var gid := int(game.get_instance_id())
	var seen: Dictionary = _seen_receipts.get(gid, {})
	return bool(seen.get(receipt_key, false))


## Emits a semantic trigger once per receipt_key.
## Returns {accepted, played, queued, trigger, id, text, audio_path, caption}.
static func emit(
	game,
	trigger: String,
	receipt_key: String = "",
	caption: String = "",
	queue_after_mandatory: bool = false
) -> Dictionary:
	var row := row_for_trigger(trigger)
	if row.is_empty():
		return {"accepted": false}
	if receipt_key != "" and was_seen(game, receipt_key):
		return {"accepted": false, "duplicate": true}
	var cap := caption if caption != "" else _speaker_caption(str(row.get("speaker", "")))
	if Voice.playing() and MANDATORY_KINDS.has(Voice.now_kind):
		if queue_after_mandatory:
			if receipt_key != "":
				mark_seen(game, receipt_key)
			_queued_after = {"row": row, "caption": cap, "trigger": trigger}
			return {
				"accepted": true,
				"played": false,
				"queued": true,
				"trigger": trigger,
				"id": str(row.get("id", "")),
				"text": Voice.text(row),
				"audio_path": Voice.audio(row),
				"caption": cap,
			}
		return {"accepted": false, "busy": true}
	if receipt_key != "":
		mark_seen(game, receipt_key)
	var length := Voice.play(row, cap)
	return {
		"accepted": true,
		"played": length > 0.0,
		"queued": false,
		"length": length,
		"trigger": trigger,
		"id": str(row.get("id", "")),
		"text": Voice.text(row),
		"audio_path": Voice.audio(row),
		"caption": cap,
		"row": row,
	}


## Drains a queued post-event cue (such as dawn.hook.*) once mandatory event speech finishes.
static func pump_queued() -> Dictionary:
	if _queued_after.is_empty():
		return {}
	if Voice.playing():
		return {}
	var item := _queued_after
	_queued_after = {}
	var row: Dictionary = item.get("row", {})
	if row.is_empty():
		return {}
	var cap := str(item.get("caption", ""))
	var length := Voice.play(row, cap)
	return {
		"accepted": true,
		"played": length > 0.0,
		"length": length,
		"trigger": str(item.get("trigger", "")),
		"id": str(row.get("id", "")),
		"text": Voice.text(row),
		"caption": cap,
		"row": row,
	}


static func clear_queued() -> void:
	_queued_after.clear()


## Resolves highest-priority raid launch cue.
static func raid_launch_trigger(preview: Dictionary, site_intel: int) -> String:
	if int(preview.get("named_at_risk", 0)) > 0 or int(preview.get("known_at_risk", 0)) > 0:
		return "raid.launch.named_risk"
	if site_intel >= 2:
		return "raid.launch.intel_confirmed"
	return "raid.launch.confirmed"


## Resolves raid return cue (injury wins over clean return).
static func raid_return_trigger(report: Dictionary) -> String:
	var injured: Array = report.get("injured", [])
	var dead: Array = report.get("dead", [])
	if not injured.is_empty() or not dead.is_empty():
		return "raid.return.injured"
	return "raid.return.no_injuries"


## Resolves sealed ending trigger (subset of 6 authored cues; 40-week check for time).
static func ending_trigger(game) -> String:
	if game == null:
		return ""
	var over := str(game.over)
	match over:
		"time":
			if int(game.max_weeks) == 40 and int(game.week) >= 40:
				return "ending.time.sealed"
			return ""
		"hope":
			return "ending.hope.sealed"
		"revolt":
			return "ending.revolt.sealed"
		"collapse":
			return "ending.collapse.sealed"
		"open_door":
			return "ending.door.sealed"
		"exodus":
			return "ending.climb.sealed"
	return ""


## Checks crisis/shortage threshold entry & recovery with hysteresis and cooldown.
## Returns at most one trigger string per dawn/action check, never repeating every frame.
static func poll_shortage_trigger(game) -> String:
	if game == null or str(game.over) != "":
		return ""
	var gid := int(game.get_instance_id())
	if not _shortage_state.has(gid):
		_seed_shortage_baseline(game)
		return ""
	var st: Dictionary = _shortage_state[gid]
	var prev: Dictionary = st.get("active", {})
	var last_week: Dictionary = st.get("last_week", {})
	var now := _compute_shortage_flags(game)
	var week := int(game.week)
	var chosen := ""

	var enter_order := [
		["food", "shortage.food.entered"],
		["air", "shortage.air.entered"],
		["power", "shortage.power.entered"],
		["hope", "shortage.hope.critical_entered"],
		["discontent", "shortage.discontent.critical_entered"],
		["medkits", "shortage.medkits.injury_uncovered"],
		["housing", "shortage.housing.entered"],
		["materials", "shortage.materials.repair_blocked"],
	]
	for pair in enter_order:
		var key: String = pair[0]
		var trig: String = pair[1]
		if bool(now.get(key, false)) and not bool(prev.get(key, false)):
			if week - int(last_week.get(trig, -99)) >= COOLDOWN_WEEKS:
				chosen = trig
				last_week[trig] = week
				break

	if chosen == "":
		if not bool(now.get("food", false)) and bool(prev.get("food", false)) and int(game.stock.get("food", 0)) >= maxi(1, int(game.food_need()) * 2):
			var trig_f := "shortage.food.cleared"
			if week - int(last_week.get(trig_f, -99)) >= COOLDOWN_WEEKS:
				chosen = trig_f
				last_week[trig_f] = week
		elif not bool(now.get("power", false)) and bool(prev.get("power", false)) and int(game.stock.get("power", 0)) >= maxi(2, int(game.power_need())):
			var trig_p := "shortage.power.cleared"
			if week - int(last_week.get(trig_p, -99)) >= COOLDOWN_WEEKS:
				chosen = trig_p
				last_week[trig_p] = week

	st["active"] = now
	st["last_week"] = last_week
	_shortage_state[gid] = st
	return chosen


static func _seed_shortage_baseline(game) -> void:
	if game == null:
		return
	var gid := int(game.get_instance_id())
	_shortage_state[gid] = {
		"active": _compute_shortage_flags(game),
		"last_week": {},
	}


static func _compute_shortage_flags(game) -> Dictionary:
	var food_need := maxi(1, int(game.food_need()))
	var air_need := maxi(1, int(game.air_need()))
	var pwr_need := int(game.power_need())
	var sick_n := int(game.sick_count()) if game.has_method("sick_count") else 0
	var beds := int(game.housing()) if game.has_method("housing") else 999
	var broken := false
	for room in game.rooms:
		if int(room.get("disabled", 0)) > 0 or float(room.get("efficiency", 1.0)) < 0.65:
			broken = true
			break
	return {
		"food": int(game.stock.get("food", 0)) < food_need,
		"air": int(game.stock.get("air", 0)) < air_need,
		"power": pwr_need > 0 and int(game.stock.get("power", 0)) < pwr_need,
		"hope": int(game.hope) <= 15,
		"discontent": int(game.discontent) >= 80,
		"medkits": sick_n > 0 and not bool(game.flags.get("medkits", false)),
		"housing": game.residents.size() > beds,
		"materials": broken and int(game.stock.get("materials", 0)) < 2,
	}


static func _speaker_caption(archetype: String) -> String:
	match archetype:
		"engineer":
			return Copy.t("Engineer") if Copy.ru() else "Engineer"
		"medic":
			return Copy.t("Medic") if Copy.ru() else "Medic"
		"watch_captain":
			return Copy.t("Watch") if Copy.ru() else "Watch"
		"tunnel_scout":
			return Copy.t("Scout") if Copy.ru() else "Scout"
		_:
			return Copy.t("Station")
