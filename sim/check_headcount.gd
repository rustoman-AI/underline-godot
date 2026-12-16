extends SceneTree

## Lines that state how many people the run began with follow the start: Mara's opening card says ten from One Room
## and balance.json start_pop in the classic start, and the classic card has its own recording in EN and RU.
##   godot --headless --path . -s res://sim/check_headcount.gd

var bad: PackedStringArray = []


func _expect(ok: bool, what: String) -> void:
	if not ok:
		bad.append(what)


func _card(catalog: Catalog, origin: String) -> Dictionary:
	var game := Game.new()
	game.setup(catalog, 7, 40, false, origin)
	NarrativeDirector.start(game, origin)
	for ev in game.pending:
		if str(ev.id) == "narrative_silence":
			return {"game": game, "ev": ev}
	bad.append("%s: no opening card" % origin)
	return {}


func _init() -> void:
	var catalog := Catalog.new()
	if not catalog.load_all():
		print("FAIL catalog: " + catalog.error)
		quit(1)
		return
	var classic := _card(catalog, "classic")
	var one := _card(catalog, "from_one")
	if bad.is_empty():
		var said := {"classic": ["Twenty-five of us made it", "Нас двадцать пять за"], "from_one": ["Ten of us made it", "Нас десятеро за"]}
		var source: Dictionary = classic.game._event_by_id("narrative_silence")
		_expect(source.get("text_by_count", {}).has(str(int(catalog.balance.start_pop))),
			"no opening text for start_pop %d: write and record one" % int(catalog.balance.start_pop))
		_expect(NarrativeDirector.start_count(classic.game) == classic.game.residents.size(), "classic count is not the roster")
		_expect(NarrativeDirector.start_count(one.game) == one.game.residents.size(), "one room count is not the roster")
		for lang in ["en", "ru"]:
			Copy.set_lang(lang)
			var at := 0 if lang == "en" else 1
			for pair in [["classic", classic], ["from_one", one]]:
				var shown := Copy.t(pair[1].game.line_of(pair[1].ev, "text"))
				_expect(shown.contains(said[pair[0]][at]), "%s %s card says: %s" % [pair[0], lang, shown])
			var row := Voice.event_show("event", "narrative_silence", "body", Copy.t(classic.game.line_of(classic.ev, "text")))
			_expect(Voice.has_audio(row), "classic %s card has no recording" % lang)
			_expect(Voice.spoken(row).contains(said.classic[at]), "classic %s recording says the wrong count" % lang)
			_expect(Voice.event_show("event", "narrative_silence", "body", Copy.t(one.game.line_of(one.ev, "text"))).is_empty(),
				"the classic %s recording also plays on the one room card" % lang)
		Copy.set_lang("en")
	for line in bad:
		print("FAIL " + line)
	print("HEADCOUNT CHECK OK" if bad.is_empty() else "HEADCOUNT CHECK FAILED (%d)" % bad.size())
	quit(0 if bad.is_empty() else 1)
