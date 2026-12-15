class_name AchievementsUI
extends RefCounted

## The unlock toast and the Achievements sheet in the main menu. Data and saving live in sim/achievements.gd.

const GOLD := Color("e2a63a")
const TOAST_HOLD := 4.5


## A plate in the lower right, above the End turn button. Several unlocks in one go queue up one after another.
static func toast(station, id: String) -> void:
	if station == null or not is_instance_valid(station) or bool(station.shot_mode):
		return
	var queue: Array = station.get_meta("ach_queue", [])
	queue.append(id)
	station.set_meta("ach_queue", queue)
	if queue.size() == 1:
		_show_next(station)


static func _show_next(station) -> void:
	if station == null or not is_instance_valid(station):
		return
	var queue: Array = station.get_meta("ach_queue", [])
	if queue.is_empty():
		return
	var id := str(queue[0])
	var plate := _plate(station)
	var head: Label = plate.get_node("Box/Head")
	var name: Label = plate.get_node("Box/Name")
	head.text = Achievements.ui("unlocked_toast")
	name.text = Achievements.title(id)
	plate.visible = true
	plate.modulate.a = 1.0
	plate.reset_size()
	var view: Vector2 = station.size
	var w := maxf(plate.get_combined_minimum_size().x, 300.0)
	var h := plate.get_combined_minimum_size().y
	plate.position = Vector2(view.x - w - 24.0, view.y - h - 96.0)
	plate.size = Vector2(w, h)
	Sound.play("achievement")
	var tween: Tween = station.create_tween()
	tween.tween_interval(TOAST_HOLD)
	tween.tween_property(plate, "modulate:a", 0.0, 0.6)
	tween.tween_callback(func() -> void:
		plate.visible = false
		var rest: Array = station.get_meta("ach_queue", [])
		if not rest.is_empty():
			rest.pop_front()
		station.set_meta("ach_queue", rest)
		_show_next(station))


static func _plate(station) -> PanelContainer:
	var plate: PanelContainer = station.get_node_or_null("AchievementToast")
	if plate != null:
		return plate
	plate = PanelContainer.new()
	plate.name = "AchievementToast"
	plate.z_index = 240
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var face := StyleBoxFlat.new()
	face.bg_color = Color(0.07, 0.06, 0.05, 0.95)
	face.border_color = GOLD
	face.border_width_left = 4
	face.border_width_top = 1
	face.border_width_right = 1
	face.border_width_bottom = 1
	face.set_corner_radius_all(3)
	face.set_content_margin_all(12)
	face.content_margin_left = 16
	plate.add_theme_stylebox_override("panel", face)
	var box := VBoxContainer.new()
	box.name = "Box"
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 2)
	var head: Label = station._label("", 14, false, false)
	head.name = "Head"
	head.add_theme_color_override("font_color", GOLD)
	box.add_child(head)
	var name: Label = station._label("", 22, true, false)
	name.name = "Name"
	name.add_theme_color_override("font_color", Color("f4efe4"))
	box.add_child(name)
	plate.add_child(box)
	plate.visible = false
	station.add_child(plate)
	return plate


## Fills the Achievements sheet: heading with Back, the count, then one row per achievement in a scroll.
static func fill(station, body: VBoxContainer, game = null) -> void:
	for child in body.get_children():
		body.remove_child(child)
		child.queue_free()
	station.on_paper = true
	var head: HBoxContainer = station._sheet_head(Achievements.ui("title"))
	body.add_child(head)
	var total := Achievements.ids().size()
	var count: Label = station._label(Achievements.ui("count") % [Achievements.unlocked_count(), total], 16, false, false)
	count.add_theme_color_override("font_color", station.PAPER_MUTED)
	body.add_child(count)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var tall := clampf(float(station.size.y) - 260.0, 240.0, 620.0)
	scroll.custom_minimum_size = Vector2(700, tall)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 6)
	scroll.add_child(list)
	body.add_child(scroll)
	for id in Achievements.ids():
		list.add_child(_row(station, id, game))


static func _row(station, id: String, game) -> Control:
	var open := Achievements.is_unlocked(id)
	var covered := not open and Achievements.is_hidden(id)
	var row := PanelContainer.new()
	row.name = "Ach_" + id
	row.set_meta("achievement", id)
	row.set_meta("unlocked", open)
	var face := StyleBoxFlat.new()
	face.bg_color = Color(0, 0, 0, 0.06) if not open else Color(0.886, 0.651, 0.227, 0.14)
	face.border_color = GOLD if open else Color(0, 0, 0, 0.18)
	face.border_width_left = 4
	face.set_content_margin_all(8)
	face.content_margin_left = 12
	row.add_theme_stylebox_override("panel", face)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	row.add_child(box)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	var name: Label = station._label(Achievements.ui("hidden_title") if covered else Achievements.title(id), 20, true, false)
	name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if not open:
		name.add_theme_color_override("font_color", station.PAPER_MUTED)
	top.add_child(name)
	var state_text := Achievements.ui("locked")
	if open:
		var when := Time.get_date_string_from_unix_time(Achievements.unlocked_at(id))
		state_text = Achievements.ui("unlocked_on") % when
	var state: Label = station._label(state_text, 14, false, false)
	state.add_theme_color_override("font_color", GOLD if open else station.PAPER_MUTED)
	top.add_child(state)
	box.add_child(top)
	var line: Label = station._label(Achievements.ui("hidden_text") if covered else Achievements.text(id), 15, false, false)
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.custom_minimum_size = Vector2(620, 0)
	box.add_child(line)
	var have := Achievements.progress(id, game)
	if not open and have.size() == 2 and int(have[1]) > 0:
		var bar_row := HBoxContainer.new()
		bar_row.add_theme_constant_override("separation", 8)
		bar_row.add_child(station._progress_bar(float(have[0]) / float(have[1]), 160.0))
		var nums: Label = station._label(Achievements.ui("progress") % [int(have[0]), int(have[1])], 13, false, false)
		nums.add_theme_color_override("font_color", station.PAPER_MUTED)
		bar_row.add_child(nums)
		box.add_child(bar_row)
	return row
