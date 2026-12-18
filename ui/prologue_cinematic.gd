class_name PrologueCinematic
extends Control

## Fullscreen 4-scene illustrated & voiced prologue sequence for "From One Room" (New Game).
## Explains the 03:40 surface catastrophe, the Stillwell fracture & factions, the player's role
## and 10 survivors (with an interactive Scene 3 rescue haul choice), and Mara & Jonah's urgent
## filtration plea before smoothly revealing the 1-room station.

signal finished(choice_id: String, skipped: bool)

const BRASS := Color("e2a63a")
const BRASS_SOFT := Color(0.89, 0.65, 0.23, 0.42)
const INK_LIGHT := Color("f4efe4")
const INK_BODY := Color("ebe2d0")
const INK_MUTED := Color("bfb29b")
const PANEL_BG := Color(0.06, 0.05, 0.045, 0.88)
const CARD_BG := Color(0.11, 0.09, 0.07, 0.94)
const CARD_HOVER := Color(0.18, 0.14, 0.10, 0.98)

const SCENES := [
	{
		"id": "s1_surface",
		"art": "res://assets/prologue/prologue_s1_surface.webp",
		"vo_trigger": "prologue.scene1",
		"portrait_id": "",
		"kicker_en": "03:40 AM  ·  THE SURFACE DIES",
		"kicker_ru": "03:40 УТРА  ·  ГИБЕЛЬ ПОВЕРХНОСТИ",
		"title_en": "Eleven Seconds Over Brooklyn",
		"title_ru": "Одиннадцать секунд над Бруклином",
		"speaker_en": "Station Chronicle",
		"speaker_ru": "Хроника узла Кони",
		"body_en": "At twenty to four in the morning a blinding white flash tore across the upper sky over New York. Earth's weakened magnetic shield failed for eleven seconds, and every substation from Manhattan to the Coney boardwalk blew at once.\n\nHarbor refineries ignited along the bay. Freezing chemical smog and black ash rolled down the avenues until three breaths on the street burned human lungs raw. Broken water mains flooded the stairwells as tens of thousands fled into the Brooklyn subway tunnels. Nobody who climbed back up to look ever returned.",
		"body_ru": "Без двадцати четыре утра ослепительная белая вспышка распорола небо над Нью-Йорком. Ослабленный магнитный щит Земли рухнул на одиннадцать секунд, и все подстанции от Манхэттена до побережья Кони сгорели в один миг.\n\nВдоль залива вспыхнули нефтехранилища. Ледяной ядовитый смог и чёрный пепел накрыли проспекты так плотно, что три вдоха на улице выжигали лёгкие до крови. Прорванные магистрали хлынули на лестницы, когда десятки тысяч людей бросились вниз, в тоннели бруклинского метро. Никто из поднявшихся наверх на разведку больше не вернулся.",
		"btn_en": "Continue",
		"btn_ru": "Далее",
	},
	{
		"id": "s2_stillwell",
		"art": "res://assets/prologue/prologue_s2_stillwell.webp",
		"vo_trigger": "prologue.scene2",
		"portrait_id": "jonah",
		"kicker_en": "DAY FOUR  ·  THE STILLWELL SPLIT",
		"kicker_ru": "ДЕНЬ ЧЕТВЁРТЫЙ  ·  РАСКОЛ СТИЛЛУЭЛЛА",
		"title_en": "Sealed Bulkheads and Stamped Orders",
		"title_ru": "Заваренные шлюзы и чужие приказы",
		"speaker_en": "Jonah Peck  ·  Watch Marshal",
		"speaker_ru": "Джона Пек  ·  Начальник караула",
		"body_en": "Main hub Stillwell Avenue was meant to shelter everyone, until guards produced a stamped gate order printed months before the Flash while rumors spread of a stocked bunker under City Hall called the Floor.\n\nUnderground Brooklyn fractured overnight. Lionel Abelard's Iron Directorate seized northern junctions at gunpoint. Dorothy Chen's Synod turned platforms into sickrooms preaching never to climb up, while the independent Sisters of the Garden walled off lamp farms to grow greens. Bernie Shaw's Depot crews burned that gate order in shame, Marcel Toussaint's Free Exchange priced every crate, and Niki Ortega's Lamplighters took the dark tracks. When shots reached our spur, our ten retreated here and welded the steel bulkhead shut.",
		"body_ru": "Главный узел Стиллуэлл должен был вместить всех, пока охрана не предъявила казённый приказ о закрытии ворот, отпечатанный задолго до Вспышки, а по путям пополз слух о забитом припасами бункере под мэрией по прозвищу Этаж.\n\nПодземный Бруклин раскололся в считаные дни. Железная Дирекция Лайонела Абеларда заняла северные развилки с оружием. Синод Дороти Чен открыл лазареты и объявил подъём наверх грехом, а отдельная община Сестёр Сада отгородила теплицы под лампами. Стрелочники Депо Берни Шоу сожгли позорный приказ Стиллуэлла, Свободная Биржа Марселя Туссена назначила цену каждому ящику, а Фонарщики Ники Ортеги ушли в тёмные перегоны. Когда стрельба дошла до нашей ветки, мы увели десятерых в техузел и наглухо заварили шлюз.",
		"btn_en": "Continue",
		"btn_ru": "Далее",
	},
	{
		"id": "s3_survivors",
		"art": "res://assets/prologue/prologue_s3_survivors.webp",
		"vo_trigger": "prologue.scene3",
		"portrait_id": "inez",
		"kicker_en": "CONEY SERVICE SPUR  ·  YOUR TEN SURVIVORS",
		"kicker_ru": "ТЕХУЗЕЛ КОНИ  ·  ВАШИ ДЕСЯТЬ ЛЮДЕЙ",
		"title_en": "The Shift That Never Ended",
		"title_ru": "Смена, которая не закончилась",
		"speaker_en": "Inez Calder  ·  Station Envoy",
		"speaker_ru": "Инес Кальдер  ·  Голос общины",
		"body_en": "You were the senior night shift engineer on this spur. Now ten cold, exhausted survivors sit around our single roaring generator waiting for your call: mechanic Mara Quill, veteran Jonah Peck, medic Ruth Adel, wire tech Nora Kim, myself, and five Coney neighbors pulled from the stairs.\n\nSeconds before the welding torch sealed the last gap in the steel doors, there was room to drag one final heavy load out of the smoke. What did you order the crew to save?",
		"body_ru": "До катастрофы вы были старшим сменным инженером этого участка. Теперь десять продрогших людей сидят у единственного гудящего генератора и ждут вашего слова: механик Мара Куилл, ветеран Джона Пек, фельдшер Рут Адель, связистка Нора Ким, я и пятеро соседей с лестницы Кони.\n\nЗа секунду до того, как горелка наглухо заварила последнюю щель гермоворот, из дыма можно было втащить внутрь только один тяжёлый груз. Что вы приказали спасти?",
		"choices": [
			{
				"id": "haul_meds",
				"portrait_id": "ruth",
				"title_en": "Ruth's Trauma Satchel",
				"title_ru": "Медицинская сумка Рут",
				"desc_en": "Pull clean dressings and ampoules out of the smoke before the doors lock.",
				"desc_ru": "Выдернуть из дыма чистые бинты и ампулы для раненых.",
				"bonus_en": "Medkits ready  ·  +2 Hope",
				"bonus_ru": "Аптечки готовы  ·  +2 к надежде",
			},
			{
				"id": "haul_rations",
				"portrait_id": "ann",
				"title_en": "Maggie's Kettle Crate",
				"title_ru": "Котельный ящик Мэгги",
				"desc_en": "Drag canned broth and biscuits inside so nobody shivers hungry tonight.",
				"desc_ru": "Втащить консервы и горячее варево, чтобы согреть людей в первую ночь.",
				"bonus_en": "+4 Food  ·  Calms discontent",
				"bonus_ru": "+4 еды  ·  Снижает тревогу",
			},
			{
				"id": "haul_tools",
				"portrait_id": "mara",
				"title_en": "Mara's Linesman Chest",
				"title_ru": "Инструментальный ящик Мары",
				"desc_en": "Haul heavy copper splice cable and charged cells for the first rebuild.",
				"desc_ru": "Сберечь медный кабель, реле и заряд батарей для первой стройки.",
				"bonus_en": "+4 Materials  ·  +2 Power",
				"bonus_ru": "+4 материалов  ·  +2 энергии",
			},
		],
	},
	{
		"id": "s4_generator",
		"art": "res://assets/prologue/prologue_s4_generator.webp",
		"vo_trigger": "prologue.scene4",
		"portrait_id": "mara",
		"second_portrait_id": "jonah",
		"kicker_en": "GENERATOR CHAMBER  ·  FIRST SHIFT",
		"kicker_ru": "МАШИННЫЙ ЗАЛ  ·  ПЕРВАЯ ЗАДАЧА",
		"title_en": "Soot in the Intake",
		"title_ru": "Сажа в воздуховоде",
		"speaker_en": "Mara Quill & Jonah Peck",
		"speaker_ru": "Мара Куилл и Джона Пек",
		"body_en": "Mara drops from the intake grate, coughing black diesel soot into an oil rag while Jonah braces the rattling duct.\n\n\"Listen to me, boss!\" Mara rasps, pointing her wrench toward the dark excavated bay beside the dynamo. \"Surface ash just choked the upper shaft, and our diesel exhaust has nowhere left to vent. Portable canisters hold twelve air, barely a few days of breathing. Click an open bay on Level One right now, spend ten materials on an Air Filter, and assign someone to the fans before week's end, or we suffocate in our sleep before food ever runs out!\"",
		"body_ru": "Мара спрыгивает с решётки шахты, надрывно кашляя чёрной дизельной гарью в промасленную ветошь, пока Джона плечом держит гудящий короб.\n\n«Слышишь меня, командир?!» хрипит Мара, указывая ключом в тёмный расчищенный отсек рядом с генератором. «Пепел сверху намертво забил вытяжку, и выхлопу дизеля некуда уходить! В переносных баллонах двенадцать единиц воздуха, от силы на пару суток. Сейчас же выбери свободный отсек первого яруса, вложи десять материалов в воздушный фильтр и поставь человека к вентиляторам до конца недели, иначе задохнёмся во сне раньше, чем кончится еда!»",
		"btn_en": "Take the Shift  ·  Enter Station",
		"btn_ru": "Принять смену  ·  В машинный зал",
	},
]

var _station_ref: WeakRef
var _scene_idx := 0
var _chosen_haul := "haul_meds"
var _closing := false
var _ken_t := 0.0
var _fade_alpha := 0.0
var _cur_tex: Texture2D
var _prev_tex: Texture2D
var _cross_t := 1.0
var _fade_tween: Tween

var _canvas: Control
var _top_bar: MarginContainer
var _step_label: Label
var _pips: Array[ColorRect] = []
var _vo_badge: HBoxContainer
var _vo_bars: Control
var _vo_speaker_lbl: Label
var _lang_btn: Button
var _skip_btn: Button

var _deck_wrap: MarginContainer
var _deck_panel: PanelContainer
var _kicker_lbl: Label
var _title_lbl: Label
var _speaker_box: HBoxContainer
var _body_lbl: Label
var _sub_strip: PanelContainer
var _sub_lbl: Label
var _action_box: Control


class _CinemaCanvas extends Control:
	var host_ref: WeakRef

	func _draw() -> void:
		var host = host_ref.get_ref() if host_ref != null else null
		if host == null:
			return
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.025, 0.025, 0.03, 1.0))
		if host._prev_tex != null and host._cross_t < 1.0:
			_draw_plate(host._prev_tex, 1.04, 1.0 - host._cross_t, host._scene_idx - 1)
		if host._cur_tex != null:
			var zoom_amt := 1.0 if Settings.reduced() else (1.0 + 0.048 * clampf(host._ken_t / 13.0, 0.0, 1.0))
			_draw_plate(host._cur_tex, zoom_amt, host._cross_t, host._scene_idx)

		# Subtle top vignette for header legibility
		var top_h := minf(110.0, size.y * 0.16)
		for i in 8:
			var t0 := float(i) / 8.0
			var a := (1.0 - t0) * 0.68
			draw_rect(Rect2(0.0, t0 * top_h, size.x, top_h / 8.0 + 1.0), Color(0.02, 0.02, 0.025, a))

		# Smooth cinematic bottom vignette under the story deck
		var bot_start := size.y * 0.44
		var bot_h := size.y - bot_start
		for i in 14:
			var t1 := float(i) / 14.0
			var a2 := clampf(t1 * t1 * 0.94, 0.0, 0.94)
			draw_rect(Rect2(0.0, bot_start + t1 * bot_h, size.x, bot_h / 14.0 + 1.5), Color(0.03, 0.025, 0.022, a2))

		if host._fade_alpha > 0.001:
			draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.02, 0.025, clampf(host._fade_alpha, 0.0, 1.0)))

	func _draw_plate(tex: Texture2D, zoom_scale: float, alpha: float, pan_seed: int) -> void:
		if tex == null or alpha <= 0.001 or size.x < 4.0 or size.y < 4.0:
			return
		var tsz := tex.get_size()
		if tsz.x < 2.0 or tsz.y < 2.0:
			return
		var cover := maxf(size.x / tsz.x, size.y / tsz.y) * zoom_scale
		var dw := tsz.x * cover
		var dh := tsz.y * cover
		var dir_x := -1.0 if (pan_seed % 2 == 1) else 1.0
		var drift := 0.0 if zoom_scale <= 1.001 else ((zoom_scale - 1.0) * 180.0 * dir_x)
		var dx := (size.x - dw) * 0.5 + drift
		# Bias slightly toward upper-center so faces & skyline sit clear above the text deck
		var dy := (size.y - dh) * 0.28
		draw_texture_rect(tex, Rect2(dx, dy, dw, dh), false, Color(1.0, 1.0, 1.0, clampf(alpha, 0.0, 1.0)))


func attach(station) -> void:
	_station_ref = weakref(station)
	name = "PrologueCinematic"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	z_index = 90
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	_build_ui()
	_show_scene(0, true)
	grab_focus.call_deferred()


func render_scene_for_test(index: int) -> void:
	Voice.stop()
	_ken_t = 2.5
	_cross_t = 1.0
	_fade_alpha = 0.0
	_show_scene(clampi(index, 0, SCENES.size() - 1), false)
	if _canvas != null:
		_canvas.queue_redraw()


func _station():
	return _station_ref.get_ref() if _station_ref != null else null


func _display_font() -> Font:
	var st = _station()
	return st.display_font if st != null else null


func _body_font() -> Font:
	var st = _station()
	return st.body_font if st != null else null


func _build_ui() -> void:
	_canvas = _CinemaCanvas.new()
	_canvas.host_ref = weakref(self)
	_canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_canvas)

	# Top bar: scene pips + live voice indicator + language switch + Skip Prologue
	_top_bar = MarginContainer.new()
	_top_bar.anchor_left = 0.0
	_top_bar.anchor_right = 1.0
	_top_bar.anchor_top = 0.0
	_top_bar.anchor_bottom = 0.0
	_top_bar.offset_left = 0.0
	_top_bar.offset_right = 0.0
	_top_bar.offset_top = 0.0
	_top_bar.offset_bottom = 64.0
	_top_bar.add_theme_constant_override("margin_left", 28)
	_top_bar.add_theme_constant_override("margin_right", 28)
	_top_bar.add_theme_constant_override("margin_top", 16)
	_top_bar.add_theme_constant_override("margin_bottom", 8)
	add_child(_top_bar)

	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 14)
	top_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_top_bar.add_child(top_row)

	var left_prog := HBoxContainer.new()
	left_prog.add_theme_constant_override("separation", 8)
	left_prog.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top_row.add_child(left_prog)

	_step_label = _make_label("", 15, true, BRASS)
	left_prog.add_child(_step_label)

	_pips.clear()
	for i in SCENES.size():
		var pip := ColorRect.new()
		pip.custom_minimum_size = Vector2(34, 5)
		pip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		pip.color = BRASS if i == 0 else Color(1.0, 1.0, 1.0, 0.22)
		left_prog.add_child(pip)
		_pips.append(pip)

	_vo_badge = HBoxContainer.new()
	_vo_badge.add_theme_constant_override("separation", 8)
	_vo_badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_vo_badge.visible = false
	top_row.add_child(_vo_badge)

	var self_ref: WeakRef = weakref(self)
	_vo_bars = Control.new()
	_vo_bars.custom_minimum_size = Vector2(22, 16)
	_vo_bars.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_vo_bars.draw.connect(func() -> void:
		var h_self = self_ref.get_ref()
		if h_self == null or h_self._vo_bars == null:
			return
		var t := Time.get_ticks_msec() / 1000.0
		for i in 4:
			var bar_h := 9.0 if Settings.reduced() else (4.0 + 11.0 * (0.5 + 0.5 * sin(t * (5.2 + i * 1.6) + i * 1.2)))
			h_self._vo_bars.draw_rect(Rect2(i * 5.5, 16.0 - bar_h, 3.5, bar_h), BRASS)
	)
	_vo_badge.add_child(_vo_bars)

	_vo_speaker_lbl = _make_label("", 14, true, INK_LIGHT)
	_vo_badge.add_child(_vo_speaker_lbl)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_row.add_child(spacer)

	_lang_btn = _make_chrome_button("", func() -> void:
		var live = self_ref.get_ref()
		if live == null or live._closing:
			return
		var next_lang := "en" if Copy.ru() else "ru"
		Settings.language = next_lang
		Copy.set_lang(next_lang)
		Settings.save()
		var st = live._station()
		if st != null:
			st._refresh()
		live._show_scene(live._scene_idx, true)
	)
	_lang_btn.custom_minimum_size = Vector2(72, 36)
	top_row.add_child(_lang_btn)

	_skip_btn = _make_chrome_button("", func() -> void:
		var live = self_ref.get_ref()
		if live == null or live._closing:
			return
		live._finish_prologue(true)
	)
	_skip_btn.custom_minimum_size = Vector2(168, 36)
	_skip_btn.set_meta("prologue_skip", true)
	top_row.add_child(_skip_btn)

	# Bottom cinematic story deck
	_deck_wrap = MarginContainer.new()
	_deck_wrap.anchor_left = 0.0
	_deck_wrap.anchor_right = 1.0
	_deck_wrap.anchor_top = 1.0
	_deck_wrap.anchor_bottom = 1.0
	_deck_wrap.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_deck_wrap.offset_left = 0.0
	_deck_wrap.offset_right = 0.0
	_deck_wrap.offset_bottom = 0.0
	_deck_wrap.add_theme_constant_override("margin_left", 36)
	_deck_wrap.add_theme_constant_override("margin_right", 36)
	_deck_wrap.add_theme_constant_override("margin_bottom", 20)
	_deck_wrap.add_theme_constant_override("margin_top", 8)
	add_child(_deck_wrap)

	var center_row := HBoxContainer.new()
	center_row.alignment = BoxContainer.ALIGNMENT_CENTER
	center_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_deck_wrap.add_child(center_row)

	_deck_panel = PanelContainer.new()
	_deck_panel.custom_minimum_size = Vector2(minf(1100.0, maxf(640.0, size.x - 80.0)), 0.0)
	_deck_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var pstyle := StyleBoxFlat.new()
	pstyle.bg_color = PANEL_BG
	pstyle.border_color = BRASS_SOFT
	pstyle.border_width_top = 2
	pstyle.border_width_left = 1
	pstyle.border_width_right = 1
	pstyle.border_width_bottom = 1
	pstyle.set_corner_radius_all(6)
	pstyle.content_margin_left = 24
	pstyle.content_margin_right = 24
	pstyle.content_margin_top = 16
	pstyle.content_margin_bottom = 16
	pstyle.shadow_color = Color(0, 0, 0, 0.65)
	pstyle.shadow_size = 18
	_deck_panel.add_theme_stylebox_override("panel", pstyle)
	center_row.add_child(_deck_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_deck_panel.add_child(vbox)

	var head_row := HBoxContainer.new()
	head_row.add_theme_constant_override("separation", 14)
	head_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_child(head_row)

	_speaker_box = HBoxContainer.new()
	_speaker_box.add_theme_constant_override("separation", 8)
	_speaker_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head_row.add_child(_speaker_box)

	var title_col := VBoxContainer.new()
	title_col.add_theme_constant_override("separation", 2)
	title_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head_row.add_child(title_col)

	_kicker_lbl = _make_label("", 13, true, BRASS)
	title_col.add_child(_kicker_lbl)

	_title_lbl = _make_label("", 28, true, INK_LIGHT)
	title_col.add_child(_title_lbl)

	_body_lbl = _make_label("", 16, false, INK_BODY)
	_body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body_lbl.add_theme_constant_override("line_spacing", 3)
	vbox.add_child(_body_lbl)

	_sub_strip = PanelContainer.new()
	_sub_strip.visible = false
	_sub_strip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sstyle := StyleBoxFlat.new()
	sstyle.bg_color = Color(0.14, 0.11, 0.07, 0.85)
	sstyle.border_color = BRASS
	sstyle.border_width_left = 3
	sstyle.set_corner_radius_all(3)
	sstyle.content_margin_left = 12
	sstyle.content_margin_right = 12
	sstyle.content_margin_top = 5
	sstyle.content_margin_bottom = 5
	_sub_strip.add_theme_stylebox_override("panel", sstyle)
	_sub_lbl = _make_label("", 14, false, Color("ffe3a3"))
	_sub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_sub_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sub_strip.add_child(_sub_lbl)
	vbox.add_child(_sub_strip)

	_action_box = VBoxContainer.new()
	_action_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_child(_action_box)


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and _deck_panel != null:
		var target_w := clampf(size.x - 80.0, 560.0, 1120.0)
		_deck_panel.custom_minimum_size.x = target_w
		var tall := size.y >= 900.0
		if _title_lbl != null:
			_title_lbl.add_theme_font_size_override("font_size", 34 if tall else 27)
		if _body_lbl != null:
			_body_lbl.add_theme_font_size_override("font_size", 18 if tall else 15)


func _process(delta: float) -> void:
	if _closing:
		if _canvas != null:
			_canvas.queue_redraw()
		return
	_ken_t += delta
	if _cross_t < 1.0:
		_cross_t = minf(1.0, _cross_t + delta * 2.2)
	if _canvas != null:
		_canvas.queue_redraw()
	_sync_voice_ui()


func _unhandled_input(event: InputEvent) -> void:
	if _closing or not visible:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			_finish_prologue(true)
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_SPACE or event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER:
			var sc: Dictionary = SCENES[_scene_idx]
			if not sc.has("choices"):
				_advance_scene()
				get_viewport().set_input_as_handled()


func _sync_voice_ui() -> void:
	var speaking := Voice.playing()
	if _vo_badge != null:
		_vo_badge.visible = speaking
	if speaking and _vo_bars != null:
		_vo_bars.queue_redraw()
	if _sub_strip != null:
		_sub_strip.visible = false


func _show_scene(index: int, restart_vo: bool = true) -> void:
	var prev_idx := _scene_idx
	_scene_idx = clampi(index, 0, SCENES.size() - 1)
	var sc: Dictionary = SCENES[_scene_idx]
	var ru := Copy.ru()

	var next_tex := ArtPack.load_texture(str(sc.get("art", "")))
	if next_tex != _cur_tex:
		_prev_tex = _cur_tex
		_cur_tex = next_tex
		_cross_t = 1.0 if (_prev_tex == null or Settings.reduced() or prev_idx == _scene_idx) else 0.0
		_ken_t = 0.0

	_step_label.text = ("СЦЕНА %d ИЗ %d" if ru else "SCENE %d OF %d") % [_scene_idx + 1, SCENES.size()]
	for i in _pips.size():
		_pips[i].color = BRASS if i <= _scene_idx else Color(1.0, 1.0, 1.0, 0.22)

	_lang_btn.text = "RU / EN" if ru else "EN / RU"
	_skip_btn.text = "Пропустить пролог  »" if ru else "Skip Prologue  »"

	var spk := str(sc.get("speaker_ru" if ru else "speaker_en", ""))
	_kicker_lbl.text = "%s    ·    %s" % [str(sc.get("kicker_ru" if ru else "kicker_en", "")), spk]
	_title_lbl.text = str(sc.get("title_ru" if ru else "title_en", ""))
	_body_lbl.text = str(sc.get("body_ru" if ru else "body_en", ""))
	_vo_speaker_lbl.text = spk

	# Rebuild speaker portrait badges
	for ch in _speaker_box.get_children():
		_speaker_box.remove_child(ch)
		ch.queue_free()
	var st = _station()
	for pkey in ["portrait_id", "second_portrait_id"]:
		var pid := str(sc.get(pkey, ""))
		if pid != "" and st != null and st.has_method("_portrait_box"):
			var frame := PanelContainer.new()
			var fstyle := StyleBoxFlat.new()
			fstyle.bg_color = Color(0.08, 0.07, 0.06, 0.95)
			fstyle.border_color = BRASS
			fstyle.set_border_width_all(1)
			fstyle.set_corner_radius_all(4)
			fstyle.set_content_margin_all(2)
			frame.add_theme_stylebox_override("panel", fstyle)
			frame.add_child(st._portrait_box(pid, 52))
			_speaker_box.add_child(frame)

	# Rebuild interactive action area
	for ch in _action_box.get_children():
		_action_box.remove_child(ch)
		ch.queue_free()

	if sc.has("choices"):
		_build_choice_cards(sc.get("choices", []), ru)
	else:
		_build_nav_row(sc, ru)

	_notification(NOTIFICATION_RESIZED)

	if restart_vo and st != null and not bool(st.shot_mode):
		_play_scene_vo(sc, spk)


func _play_scene_vo(sc: Dictionary, speaker_caption: String) -> void:
	var trig := str(sc.get("vo_trigger", ""))
	if trig == "":
		return
	var row := VoiceoverManager.row_for_trigger(trig)
	if row.is_empty():
		return
	Voice.play(row, speaker_caption)


func _build_nav_row(sc: Dictionary, ru: bool) -> void:
	var nav := HBoxContainer.new()
	nav.add_theme_constant_override("separation", 12)
	nav.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_action_box.add_child(nav)

	var self_ref: WeakRef = weakref(self)
	if _scene_idx > 0:
		var back_btn := _make_chrome_button("‹ Назад" if ru else "‹ Back", func() -> void:
			var live = self_ref.get_ref()
			if live != null and not live._closing:
				Sound.play("click")
				live._show_scene(live._scene_idx - 1, true)
		)
		back_btn.custom_minimum_size = Vector2(116, 44)
		nav.add_child(back_btn)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nav.add_child(spacer)

	var next_label := str(sc.get("btn_ru" if ru else "btn_en", "Далее" if ru else "Continue")) + "  ›"
	var next_btn := _make_primary_button(next_label, func() -> void:
		var live = self_ref.get_ref()
		if live != null and not live._closing:
			Sound.play("confirm")
			live._advance_scene()
	)
	next_btn.custom_minimum_size = Vector2(248, 46)
	next_btn.set_meta("prologue_next", true)
	nav.add_child(next_btn)


func _build_choice_cards(choices: Array, ru: bool) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_action_box.add_child(row)

	var st = _station()
	var self_ref: WeakRef = weakref(self)
	for raw in choices:
		if not (raw is Dictionary):
			continue
		var cdict: Dictionary = raw
		var cid := str(cdict.get("id", "haul_meds"))
		var btn := Button.new()
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(210, 96)
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		btn.set_meta("prologue_choice", cid)

		var normal := StyleBoxFlat.new()
		normal.bg_color = CARD_BG
		normal.border_color = BRASS_SOFT
		normal.set_border_width_all(1)
		normal.border_width_top = 2
		normal.set_corner_radius_all(5)
		normal.set_content_margin_all(10)

		var hover := normal.duplicate() as StyleBoxFlat
		hover.bg_color = CARD_HOVER
		hover.border_color = BRASS
		hover.set_border_width_all(2)

		btn.add_theme_stylebox_override("normal", normal)
		btn.add_theme_stylebox_override("hover", hover)
		btn.add_theme_stylebox_override("pressed", hover)
		btn.add_theme_stylebox_override("focus", hover)

		var inner := HBoxContainer.new()
		inner.add_theme_constant_override("separation", 10)
		inner.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		inner.offset_left = 10
		inner.offset_right = -10
		inner.offset_top = 8
		inner.offset_bottom = -8
		inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(inner)

		var pid := str(cdict.get("portrait_id", ""))
		if pid != "" and st != null and st.has_method("_portrait_box"):
			var pbox: TextureRect = st._portrait_box(pid, 44)
			pbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
			pbox.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			inner.add_child(pbox)

		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 3)
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inner.add_child(col)

		var t_lbl := _make_label(str(cdict.get("title_ru" if ru else "title_en", "")), 16, true, INK_LIGHT)
		t_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(t_lbl)

		var d_lbl := _make_label(str(cdict.get("desc_ru" if ru else "desc_en", "")), 13, false, INK_MUTED)
		d_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(d_lbl)

		var b_lbl := _make_label(str(cdict.get("bonus_ru" if ru else "bonus_en", "")), 13, true, BRASS)
		b_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(b_lbl)

		btn.pressed.connect(func() -> void:
			var live = self_ref.get_ref()
			if live == null or live._closing:
				return
			Sound.play("confirm")
			live._chosen_haul = cid
			# Deferred: the next scene frees this button, which must not happen while it emits pressed.
			live._show_scene.call_deferred(3, true)
		)
		row.add_child(btn)


func _advance_scene() -> void:
	if _scene_idx + 1 < SCENES.size():
		_show_scene(_scene_idx + 1, true)
	else:
		_finish_prologue(false)


func _finish_prologue(skipped: bool) -> void:
	if _closing:
		return
	_closing = true
	Voice.fade(0.45)
	var st = _station()
	if skipped or Settings.reduced() or st == null or bool(st.shot_mode):
		finished.emit(_chosen_haul, skipped)
		queue_free()
		return
	if _fade_tween != null and _fade_tween.is_valid():
		_fade_tween.kill()
	var self_ref: WeakRef = weakref(self)
	_fade_tween = create_tween()
	_fade_tween.tween_property(self, "modulate:a", 0.0, 0.55)
	_fade_tween.tween_callback(func() -> void:
		var live = self_ref.get_ref()
		if live == null:
			return
		live.finished.emit(live._chosen_haul, skipped)
		live.queue_free()
	)


func _make_label(txt: String, px: int, use_display: bool, col: Color) -> Label:
	var lab := Label.new()
	lab.text = txt
	lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lab.add_theme_font_size_override("font_size", px)
	lab.add_theme_color_override("font_color", col)
	var font := _display_font() if use_display else _body_font()
	if font != null:
		lab.add_theme_font_override("font", font)
	return lab


func _make_chrome_button(txt: String, on_press: Callable) -> Button:
	var btn := Button.new()
	btn.text = txt
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.add_theme_font_size_override("font_size", 14)
	if _display_font() != null:
		btn.add_theme_font_override("font", _display_font())
	btn.add_theme_color_override("font_color", INK_LIGHT)
	btn.add_theme_color_override("font_hover_color", BRASS)
	btn.add_theme_color_override("font_pressed_color", BRASS)
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.08, 0.07, 0.06, 0.86)
	st.border_color = Color(0.75, 0.62, 0.40, 0.48)
	st.set_border_width_all(1)
	st.set_corner_radius_all(4)
	st.content_margin_left = 12
	st.content_margin_right = 12
	st.content_margin_top = 6
	st.content_margin_bottom = 6
	var hov := st.duplicate() as StyleBoxFlat
	hov.bg_color = Color(0.16, 0.13, 0.09, 0.96)
	hov.border_color = BRASS
	btn.add_theme_stylebox_override("normal", st)
	btn.add_theme_stylebox_override("hover", hov)
	btn.add_theme_stylebox_override("pressed", hov)
	btn.add_theme_stylebox_override("focus", hov)
	btn.pressed.connect(on_press)
	return btn


func _make_primary_button(txt: String, on_press: Callable) -> Button:
	var btn := Button.new()
	btn.text = txt
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.add_theme_font_size_override("font_size", 18)
	if _display_font() != null:
		btn.add_theme_font_override("font", _display_font())
	btn.add_theme_color_override("font_color", Color("1a1008"))
	btn.add_theme_color_override("font_hover_color", Color("1a1008"))
	btn.add_theme_color_override("font_pressed_color", Color("fff0c8"))
	var st := StyleBoxFlat.new()
	st.bg_color = Color("d89a34")
	st.border_color = Color("f6ce7b")
	st.set_border_width_all(1)
	st.border_width_top = 2
	st.set_corner_radius_all(4)
	st.content_margin_left = 18
	st.content_margin_right = 18
	st.content_margin_top = 8
	st.content_margin_bottom = 8
	var hov := st.duplicate() as StyleBoxFlat
	hov.bg_color = Color("eab048")
	hov.border_color = Color("fff2c6")
	btn.add_theme_stylebox_override("normal", st)
	btn.add_theme_stylebox_override("hover", hov)
	btn.add_theme_stylebox_override("pressed", hov)
	btn.add_theme_stylebox_override("focus", hov)
	btn.pressed.connect(on_press)
	return btn
