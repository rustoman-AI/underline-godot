extends SceneTree
## A click on a figure: the person says one line for their state, never the same line twice in a row, and not again
## inside the cooldown.


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var bad: PackedStringArray = []
	var st = load("res://ui/station.tscn").instantiate()
	root.add_child(st)
	for _i in 8:
		await process_frame
	var game = st.game
	var id := str(game.residents[0].id)
	var person: Dictionary = game.people[id]
	var voices := {"m": 0, "f": 0, "y": 0, "o": 0}
	for one in game.residents:
		var v: String = st._bark_voice(one)
		if v != st._bark_voice(one):
			bad.append("voice changes for " + str(one.id))
		if (v in ["f", "o"]) != (game.sex_of(one) == "f"):
			bad.append("wrong sex voice for " + str(one.id))
		voices[v] += 1
	for v in voices:
		if voices[v] == 0:
			bad.append("nobody has voice " + v)
	var seen := {}
	for n in 6:
		person["sick"] = 0
		person["mood"] = 0
		game.discontent = 15
		game.stock.food = 9999
		if n == 1:
			person["sick"] = 2
		if n == 2:
			game.stock.food = 0
		if n == 3:
			person["mood"] = -3
		var state: String = st._bark_state(person)
		if state != ["idle", "sick", "hungry", "angry", "idle", "idle"][n] and state != "working":
			bad.append("state %d was %s" % [n, state])
	person["sick"] = 1
	var first := "-"
	for k in 7:
		Voice.stop()
		st.bark_at = 0
		st.bark_people.clear()
		st._bark(id)
		var said: String = Voice.now_id
		if said == "":
			bad.append("no line on bark %d" % k)
			continue
		if not said.begins_with("bark_sick_") or not said.ends_with("_" + st._bark_voice(person)):
			bad.append("wrong state line " + said)
		if said == first:
			bad.append("same line twice: " + said)
		first = said
		seen[said] = true
	if seen.size() < 6:
		bad.append("only %d different sick lines in 7 barks" % seen.size())
	Voice.stop()
	st.bark_at = 0
	st.bark_people.clear()
	st._bark(id)
	var once := Voice.now_id
	Voice.stop()
	st._bark(id)
	if Voice.now_id != "":
		bad.append("spoke again inside the cooldown")
	## Let the voice and UI players go before quitting, or their streams are reported as leaked at exit.
	Voice.stop()
	st.free()
	await create_timer(0.5).timeout
	if bad.is_empty():
		print("BARK CLICK CHECK OK")
		quit(0)
	else:
		for line in bad:
			print("  FAIL " + line)
		print("BARK CLICK CHECK FAIL")
		quit(1)
