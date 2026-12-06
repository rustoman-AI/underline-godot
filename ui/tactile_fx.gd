class_name TactileFX
extends RefCounted

## Snappy Godot 4 Tween micro-animations ("Zero Dead Clicks") across station actions,
## modal cards, resource runway deltas, risk bars, raid resolution, and weekly dawn transitions.
## Supports instant click-to-skip and deterministic _exit_tree cleanup with zero RID leaks.
## All callbacks use WeakRef so freed UI nodes never trigger freed-lambda-capture errors.

const TRACK_BG := Color("1a140e")
const TRACK_BORDER := Color("554533")
const SAFE_COLOR := Color("b6e38a")
const CAUTION_COLOR := Color("e8b04a")
const DANGER_COLOR := Color("c4544a")
const BRASS_FLASH := Color(1.12, 1.07, 0.96, 1.0)
const REJECT_FLASH := Color(1.18, 0.80, 0.76, 1.0)

var station
var force_in_headless := false
var _entries: Array = []


func enabled() -> bool:
	if station == null or not is_instance_valid(station) or not station.is_inside_tree():
		return false
	if station._motion_off():
		return false
	if DisplayServer.get_name() == "headless" and not force_in_headless:
		return false
	return true


func has_skippable() -> bool:
	_prune()
	for entry in _entries:
		if bool(entry.get("skippable", false)):
			var tw: Tween = entry.get("tween", null)
			if tw != null and tw.is_valid() and tw.is_running():
				return true
	return false


func active_tween_count() -> int:
	_prune()
	return _entries.size()


## Snaps all skippable card/dawn/raid animations immediately to resting state on click/Space/Esc.
func skip_active() -> bool:
	_prune()
	var skipped := false
	var keep: Array = []
	for entry in _entries:
		var tw: Tween = entry.get("tween", null)
		if bool(entry.get("skippable", false)):
			if tw != null and tw.is_valid():
				tw.kill()
			var tref: WeakRef = entry.get("target_ref", null)
			if tref != null and tref.get_ref() != null:
				var snap: Callable = entry.get("snap", Callable())
				if snap.is_valid():
					snap.call()
			skipped = true
		else:
			keep.append(entry)
	_entries = keep
	return skipped


## Kills every tracked Tween and clears references during station._exit_tree().
func cleanup() -> void:
	for entry in _entries:
		var tw: Tween = entry.get("tween", null)
		if tw != null and tw.is_valid():
			tw.kill()
		var tref: WeakRef = entry.get("target_ref", null)
		if tref != null and tref.get_ref() != null:
			var snap: Callable = entry.get("snap", Callable())
			if snap.is_valid():
				snap.call()
	_entries.clear()


func press_recoil(ctrl: Control) -> void:
	if ctrl == null or not is_instance_valid(ctrl) or not enabled():
		return
	_kill_for_target(ctrl)
	_center_pivot(ctrl)
	ctrl.scale = Vector2(0.94, 0.94)
	ctrl.self_modulate = BRASS_FLASH
	var wref: WeakRef = weakref(ctrl)
	var tw: Tween = station.create_tween()
	tw.tween_property(ctrl, "scale", Vector2(1.035, 1.035), 0.065).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(ctrl, "scale", Vector2.ONE, 0.075).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(ctrl, "self_modulate", Color.WHITE, 0.14)
	_track(tw, ctrl, false, func() -> void:
		var c = wref.get_ref()
		if c != null:
			c.scale = Vector2.ONE
			c.self_modulate = Color.WHITE
	)


func reject_shake(ctrl: Control) -> void:
	if ctrl == null or not is_instance_valid(ctrl) or not enabled():
		return
	_kill_for_target(ctrl)
	_center_pivot(ctrl)
	ctrl.self_modulate = REJECT_FLASH
	var wref: WeakRef = weakref(ctrl)
	if ctrl.get_parent() is Container:
		ctrl.rotation_degrees = -2.2
		var tw_rot: Tween = station.create_tween()
		tw_rot.tween_property(ctrl, "rotation_degrees", 2.0, 0.045)
		tw_rot.tween_property(ctrl, "rotation_degrees", -1.2, 0.045)
		tw_rot.tween_property(ctrl, "rotation_degrees", 0.0, 0.05)
		tw_rot.parallel().tween_property(ctrl, "self_modulate", Color.WHITE, 0.16)
		_track(tw_rot, ctrl, false, func() -> void:
			var c = wref.get_ref()
			if c != null:
				c.rotation_degrees = 0.0
				c.self_modulate = Color.WHITE
		)
		return
	var base_pos := ctrl.position
	var tw: Tween = station.create_tween()
	tw.tween_property(ctrl, "position:x", base_pos.x + 5.0, 0.04)
	tw.tween_property(ctrl, "position:x", base_pos.x - 4.0, 0.04)
	tw.tween_property(ctrl, "position:x", base_pos.x + 2.0, 0.04)
	tw.tween_property(ctrl, "position:x", base_pos.x, 0.04)
	tw.parallel().tween_property(ctrl, "self_modulate", Color.WHITE, 0.16)
	_track(tw, ctrl, false, func() -> void:
		var c = wref.get_ref()
		if c != null:
			c.position = base_pos
			c.self_modulate = Color.WHITE
	)


func card_pop_in(card_ctrl: Control) -> void:
	if card_ctrl == null or not is_instance_valid(card_ctrl) or not enabled():
		return
	_kill_for_target(card_ctrl)
	_center_pivot(card_ctrl)
	card_ctrl.scale = Vector2(0.968, 0.968)
	card_ctrl.modulate.a = 0.0
	var wref: WeakRef = weakref(card_ctrl)
	var tw: Tween = station.create_tween()
	tw.set_parallel(true)
	tw.tween_property(card_ctrl, "scale", Vector2.ONE, 0.15).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(card_ctrl, "modulate:a", 1.0, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_track(tw, card_ctrl, true, func() -> void:
		var c = wref.get_ref()
		if c != null:
			c.scale = Vector2.ONE
			c.modulate.a = 1.0
	)


func stagger_rows(container: Container, step_sec: float = 0.032) -> void:
	if container == null or not is_instance_valid(container) or not enabled():
		return
	_kill_for_target(container)
	var row_refs: Array = []
	var rows: Array = []
	for child in container.get_children():
		if child is CanvasItem and (child as CanvasItem).visible:
			var ci := child as CanvasItem
			ci.modulate.a = 0.0
			rows.append(ci)
			row_refs.append(weakref(ci))
	if rows.is_empty():
		return
	var tw: Tween = station.create_tween()
	tw.set_parallel(true)
	for i in rows.size():
		var ci: CanvasItem = rows[i]
		tw.tween_property(ci, "modulate:a", 1.0, 0.14).set_delay(float(i) * step_sec).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_track(tw, container, true, func() -> void:
		for rref in row_refs:
			var ci_obj = (rref as WeakRef).get_ref()
			if ci_obj != null:
				ci_obj.modulate.a = 1.0
	)


func pulse_bar(bar: Control, urgent: bool = false) -> void:
	if bar == null or not is_instance_valid(bar) or not enabled():
		return
	_kill_for_target(bar)
	bar.self_modulate = DANGER_COLOR.lightened(0.25) if urgent else BRASS_FLASH
	var wref: WeakRef = weakref(bar)
	var tw: Tween = station.create_tween()
	tw.tween_property(bar, "self_modulate", Color.WHITE, 0.22).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_track(tw, bar, false, func() -> void:
		var b = wref.get_ref()
		if b != null:
			b.self_modulate = Color.WHITE
	)


## Builds a station-palette animated risk/odds bar.
## invert_good = true colors high % as safe (e.g. raid win_pct); false colors high % as danger (e.g. accident/encounter %).
func build_risk_bar(pct: int, invert_good: bool = false, bar_height: float = 8.0) -> Control:
	var clamped := clampi(pct, 0, 100)
	var ratio := float(clamped) / 100.0
	var fill_col := _risk_color(clamped, invert_good)

	var frame := Panel.new()
	frame.custom_minimum_size = Vector2(120.0, bar_height)
	frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := StyleBoxFlat.new()
	box.bg_color = TRACK_BG
	box.border_color = TRACK_BORDER
	box.set_border_width_all(1)
	box.set_corner_radius_all(2)
	frame.add_theme_stylebox_override("panel", box)

	var fill := ColorRect.new()
	fill.name = "RiskFill"
	fill.color = fill_col
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fill.anchor_left = 0.0
	fill.anchor_top = 0.0
	fill.anchor_bottom = 1.0
	fill.offset_left = 1.0
	fill.offset_top = 1.0
	fill.offset_right = -1.0
	fill.offset_bottom = -1.0

	if not enabled():
		fill.anchor_right = ratio
		frame.add_child(fill)
		return frame

	fill.anchor_right = 0.0
	frame.add_child(fill)
	var wref: WeakRef = weakref(fill)
	var tw: Tween = station.create_tween()
	tw.tween_property(fill, "anchor_right", ratio, 0.24).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	var high_danger := (not invert_good and clamped >= 40) or (invert_good and clamped < 40)
	if high_danger:
		fill.self_modulate = Color(1.22, 0.92, 0.88, 1.0)
		tw.parallel().tween_property(fill, "self_modulate", Color.WHITE, 0.28)
	_track(tw, fill, true, func() -> void:
		var f = wref.get_ref()
		if f != null:
			f.anchor_right = ratio
			f.self_modulate = Color.WHITE
	)
	return frame


func _risk_color(pct: int, invert_good: bool) -> Color:
	var risk := 100 - pct if invert_good else pct
	if risk >= 45:
		return DANGER_COLOR
	if risk >= 22:
		return CAUTION_COLOR
	return SAFE_COLOR


func _center_pivot(ctrl: Control) -> void:
	var sz := ctrl.size
	if sz.x < 2.0 or sz.y < 2.0:
		sz = ctrl.custom_minimum_size
	if sz.x < 2.0 or sz.y < 2.0:
		sz = Vector2(48.0, 32.0)
	ctrl.pivot_offset = sz * 0.5


func _track(tw: Tween, target: Object, skippable: bool, snap: Callable) -> void:
	_prune()
	_entries.append({
		"tween": tw,
		"target_id": target.get_instance_id(),
		"target_ref": weakref(target),
		"skippable": skippable,
		"snap": snap,
	})


func kill_target(target: Object) -> void:
	if target != null and is_instance_valid(target):
		_kill_for_target(target)


func _kill_for_target(target: Object) -> void:
	var tid := target.get_instance_id()
	var keep: Array = []
	for entry in _entries:
		if int(entry.get("target_id", 0)) == tid:
			var tw: Tween = entry.get("tween", null)
			if tw != null and tw.is_valid():
				tw.kill()
			var tref: WeakRef = entry.get("target_ref", null)
			if tref != null and tref.get_ref() != null:
				var snap: Callable = entry.get("snap", Callable())
				if snap.is_valid():
					snap.call()
		else:
			keep.append(entry)
	_entries = keep


func _prune() -> void:
	var keep: Array = []
	for entry in _entries:
		var tw: Tween = entry.get("tween", null)
		var tref: WeakRef = entry.get("target_ref", null)
		if tref == null or tref.get_ref() == null:
			if tw != null and tw.is_valid():
				tw.kill()
			continue
		if tw != null and tw.is_valid() and tw.is_running():
			keep.append(entry)
	_entries = keep
