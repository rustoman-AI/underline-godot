extends SceneTree

## Strips corner backdrop via border flood-fill with soft anti-aliased alpha ramp,
## then exports 256px + 32px + 24px RGBA PNGs.

const JOBS := [
	["res://incoming-art/fun_upgrade/icon_lever_overtime.jpg", "res://assets/icons/actions/lever_overtime", [256, 24]],
	["res://incoming-art/fun_upgrade/icon_lever_rations.jpg", "res://assets/icons/actions/lever_rations", [256, 24]],
	["res://incoming-art/fun_upgrade/icon_lever_salvage.jpg", "res://assets/icons/actions/lever_salvage", [256, 24]],
	["res://incoming-art/fun_upgrade/badge_second_wind.jpg", "res://assets/icons/status/badge_second_wind", [256, 32, 24]],
	["res://incoming-art/fun_upgrade/badge_breakdown.jpg", "res://assets/icons/status/badge_breakdown", [256, 32, 24]],
]


func _init() -> void:
	for job in JOBS:
		var src_path: String = job[0]
		var dst_stem: String = job[1]
		var sizes: Array = job[2]
		var img := Image.load_from_file(ProjectSettings.globalize_path(src_path))
		if img == null or img.is_empty():
			push_error("Cannot load " + src_path)
			quit(1)
			return
		img.convert(Image.FORMAT_RGBA8)
		img.resize(512, 512, Image.INTERPOLATE_LANCZOS)
		_strip_border_bg(img)
		for sz in sizes:
			var copy := img.duplicate() as Image
			copy.resize(int(sz), int(sz), Image.INTERPOLATE_LANCZOS)
			var out_path := "%s.png" % dst_stem if int(sz) == 256 else "%s_%d.png" % [dst_stem, int(sz)]
			copy.save_png(ProjectSettings.globalize_path(out_path))
	print("CUT FUN ICONS OK")
	quit(0)


func _strip_border_bg(img: Image) -> void:
	var w := img.get_width()
	var h := img.get_height()
	var bg := _corner_avg(img, w, h)
	var visited := PackedByteArray()
	visited.resize(w * h)
	var queue: Array[int] = []
	for x in w:
		_try_push(img, bg, x, 0, w, visited, queue)
		_try_push(img, bg, x, h - 1, w, visited, queue)
	for y in h:
		_try_push(img, bg, 0, y, w, visited, queue)
		_try_push(img, bg, w - 1, y, w, visited, queue)
	var head := 0
	while head < queue.size():
		var idx: int = queue[head]
		head += 1
		var x := idx % w
		var y := idx / w
		img.set_pixel(x, y, Color(0, 0, 0, 0))
		if x > 0:
			_try_push(img, bg, x - 1, y, w, visited, queue)
		if x + 1 < w:
			_try_push(img, bg, x + 1, y, w, visited, queue)
		if y > 0:
			_try_push(img, bg, x, y - 1, w, visited, queue)
		if y + 1 < h:
			_try_push(img, bg, x, y + 1, w, visited, queue)
	# Feather boundary pixels touching transparent neighbors
	var snap := img.duplicate() as Image
	for y in range(1, h - 1):
		for x in range(1, w - 1):
			var c := snap.get_pixel(x, y)
			if c.a <= 0.0:
				continue
			var trans_n := 0
			for off in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]:
				if snap.get_pixel(x + off.x, y + off.y).a <= 0.0:
					trans_n += 1
			if trans_n > 0:
				var d := _color_dist(c, bg)
				c.a = clampf(d / 0.35, 0.25, 0.92)
				img.set_pixel(x, y, c)


func _corner_avg(img: Image, w: int, h: int) -> Color:
	var pts := [Vector2i(2, 2), Vector2i(w - 3, 2), Vector2i(2, h - 3), Vector2i(w - 3, h - 3)]
	var r := 0.0
	var g := 0.0
	var b := 0.0
	for p in pts:
		var c := img.get_pixel(p.x, p.y)
		r += c.r
		g += c.g
		b += c.b
	return Color(r * 0.25, g * 0.25, b * 0.25, 1.0)


func _try_push(img: Image, bg: Color, x: int, y: int, w: int, visited: PackedByteArray, queue: Array[int]) -> void:
	var idx := y * w + x
	if visited[idx] != 0:
		return
	var c := img.get_pixel(x, y)
	if _color_dist(c, bg) <= 0.22:
		visited[idx] = 1
		queue.append(idx)


func _color_dist(a: Color, b: Color) -> float:
	var dr := a.r - b.r
	var dg := a.g - b.g
	var db := a.b - b.b
	return sqrt(dr * dr + dg * dg + db * db)
