extends SceneTree
## News bulletins: all 20 present with audio, the state conditions hold, and the three-week gap and no-repeat work.


func _initialize() -> void:
	var bad: PackedStringArray = []
	var catalog := Catalog.new()
	if not catalog.load_all():
		print("RADIO NEWS CHECK FAIL: catalog")
		quit(1)
		return
	var game := Game.new()
	game.setup(catalog, 5, 40)
	Voice.load_all()
	var items := Voice.of_type("radio_news")
	if items.size() != 20:
		bad.append("expected 20 bulletins, got %d" % items.size())
	for item in items:
		for lang in ["audio_en", "audio_ru"]:
			if not ResourceLoader.exists(str(item.get(lang, ""))):
				bad.append("missing " + str(item.get(lang, "")))
		if item.has("unless_station") and not game.stations.has(str(item.unless_station.id)):
			bad.append("unknown station in " + str(item.id))
	var toll := Voice.line("news_01_toll")
	if not Radio.news_fits(game, toll):
		bad.append("toll should fit a new game")
	game.stations["library"]["deals"] = 1
	if Radio.news_fits(game, toll):
		bad.append("toll should not play with the Jay St route open")
	var floor_item := Voice.line("news_20_static")
	game.floor_met = true
	if Radio.news_fits(game, floor_item):
		bad.append("static should not play once the Floor is met")
	var heard := {}
	for i in 18:
		game.week = 1 + i * Radio.NEWS_GAP
		var item := Radio.news(game)
		if item.is_empty() or heard.has(str(item.id)):
			bad.append("week %d gave %s" % [game.week, item.get("id", "nothing")])
			break
		heard[str(item.id)] = true
		game.journal_note("radio", {"id": str(item.id)})
		game.week += Radio.NEWS_GAP - 1
		if not Radio.news(game).is_empty():
			bad.append("a second bulletin inside the gap at week %d" % game.week)
			break
	for line in bad:
		print(line)
	print("RADIO NEWS CHECK " + ("OK" if bad.is_empty() else "FAIL"))
	quit(0 if bad.is_empty() else 1)
