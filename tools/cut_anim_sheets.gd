extends SceneTree

## Cut the preferred set 3 sheets (wrench, water, carry) into six 384 x 512 frames each, with the soles on one
## floor line and one figure height per sheet. Output goes to incoming-art/anim_set3/cut, not assets/.
## Sheets whose figures touch are split at the thinnest column between them; contact sheets show the result.
const SHEETS := [
	"wrench_body03_v2", "wrench_body01_v1", "wrench_body07_v1", "wrench_body11_v2",
	"water_body03_v1", "water_body01_v1", "water_body07_v1", "water_body11_v1",
	"carry_body03_v1", "carry_body01_v2", "carry_body07_v2", "carry_body11_v2",
]
const SOURCE := "res://incoming-art/anim_set3/"
const OUT := "res://incoming-art/anim_set3/cut/"
const COUNT := 6
const CELL := Vector2i(384, 512)
const FLOOR := 488
const BODY_X := 150
const FIGURE := 448.0
const ALPHA := 0.25
## Pixels this opaque join a piece; faint ghosts below it stay apart and go, unless they touch the main figure.
const SOLID := 0.5


func _initialize() -> void:
	var failed: PackedStringArray = []
	for name in SHEETS:
		if not _cut(name):
			failed.append(name)
	print("failed: %s" % [", ".join(failed)])
	quit(0 if failed.is_empty() else 1)


func _cut(name: String) -> bool:
	var sheet := Image.load_from_file(SOURCE + name + ".png")
	if sheet == null or sheet.is_empty():
		push_error("%s: cannot load" % name)
		return false
	sheet.convert(Image.FORMAT_RGBA8)
	var spans := _spans(sheet)
	if spans.size() != COUNT:
		push_error("%s: %d figures found, expected %d" % [name, spans.size(), COUNT])
		return false
	var cells: Array[Image] = []
	var used: Array[Rect2i] = []
	var soles: Array[float] = []
	for span in spans:
		var cell := sheet.get_region(Rect2i(span.x, 0, span.y - span.x + 1, sheet.get_height()))
		_keep_body(cell)
		var box := cell.get_used_rect()
		cells.append(cell)
		used.append(box)
		soles.append(float(box.end.y - 1))
	var heights: Array[float] = []
	for box in used:
		heights.append(float(box.size.y))
	heights.sort()
	var factor := FIGURE / heights[heights.size() / 2]
	var dir := ProjectSettings.globalize_path(OUT + name)
	DirAccess.make_dir_recursive_absolute(dir)
	var contact := Image.create(CELL.x * COUNT, CELL.y, false, Image.FORMAT_RGBA8)
	contact.fill(Color(0.86, 0.86, 0.86))
	for i in COUNT:
		var frame := _frame(cells[i], used[i], factor)
		if frame == null:
			return false
		if frame.save_png(dir.path_join("f%d.png" % i)) != OK:
			push_error("%s: could not save frame %d" % [name, i])
			return false
		contact.blend_rect(frame, Rect2i(Vector2i.ZERO, CELL), Vector2i(i * CELL.x, 0))
		print("%s f%d: span %s box %s sole %.0f" % [name, i, spans[i], used[i], soles[i]])
	for x in contact.get_width():
		contact.set_pixel(x, FLOOR, Color(0.9, 0.2, 0.2))
	contact.save_png(ProjectSettings.globalize_path(OUT + name + "_contact.png"))
	print("%s: height median %.0f, factor %.4f" % [name, FIGURE / factor, factor])
	return true


## One frame: the figure scaled by factor, its feet centred on BODY_X and its soles on FLOOR. Null when it does not fit.
func _frame(cell: Image, box: Rect2i, factor: float) -> Image:
	var feet := _feet_x(cell, box)
	var figure := cell.get_region(box)
	var size := Vector2i(roundi(box.size.x * factor), roundi(box.size.y * factor))
	figure.resize(size.x, size.y, Image.INTERPOLATE_LANCZOS)
	var at := Vector2i(roundi(BODY_X - (feet - box.position.x) * factor), FLOOR - size.y + 1)
	if at.x < 0 or at.y < 0 or at.x + size.x > CELL.x or at.y + size.y > CELL.y:
		push_error("figure out of cell at %s size %s" % [at, size])
		return null
	var out := Image.create(CELL.x, CELL.y, false, Image.FORMAT_RGBA8)
	out.fill(Color(0, 0, 0, 0))
	out.blit_rect(figure, Rect2i(Vector2i.ZERO, size), at)
	return out


## Clear every opaque piece of the cell except the largest connected one, which is the figure with its tool.
## Loose pieces left by a neighbouring figure in the same column span are removed this way.
func _keep_body(cell: Image) -> void:
	var w := cell.get_width()
	var h := cell.get_height()
	var label := PackedInt32Array()
	label.resize(w * h)
	label.fill(0)
	var sizes: Array[int] = [0]
	for start in w * h:
		if label[start] != 0 or cell.get_pixel(start % w, start / w).a <= SOLID:
			continue
		var id := sizes.size()
		sizes.append(0)
		label[start] = id
		var queue: Array[int] = [start]
		while not queue.is_empty():
			var p: int = queue.pop_back()
			sizes[id] += 1
			var x := p % w
			var y := p / w
			for dy in [-1, 0, 1]:
				for dx in [-1, 0, 1]:
					var nx: int = x + dx
					var ny: int = y + dy
					if nx < 0 or ny < 0 or nx >= w or ny >= h:
						continue
					var q := ny * w + nx
					if label[q] != 0 or cell.get_pixel(nx, ny).a <= SOLID:
						continue
					label[q] = id
					queue.append(q)
	var best := 1
	for id in range(1, sizes.size()):
		if sizes[id] > sizes[best]:
			best = id
	for p in w * h:
		var x := p % w
		var y := p / w
		if label[p] == best or cell.get_pixel(x, y).a <= 0.0:
			continue
		if not _touches(label, w, h, x, y, best, 3):
			cell.set_pixel(x, y, Color(0, 0, 0, 0))


## True when a pixel of piece id lies within reach pixels of (x, y), so soft edges of the figure are kept.
func _touches(label: PackedInt32Array, w: int, h: int, x: int, y: int, id: int, reach: int) -> bool:
	for dy in range(-reach, reach + 1):
		for dx in range(-reach, reach + 1):
			var nx := x + dx
			var ny := y + dy
			if nx >= 0 and ny >= 0 and nx < w and ny < h and label[ny * w + nx] == id:
				return true
	return false


## Horizontal centre of the opaque pixels in the lowest rows of the figure, where the feet stand.
func _feet_x(cell: Image, box: Rect2i) -> float:
	var total := 0.0
	var count := 0
	for y in range(maxi(box.position.y, box.end.y - 30), box.end.y):
		for x in range(box.position.x, box.end.x):
			if cell.get_pixel(x, y).a > ALPHA:
				total += x
				count += 1
	return total / count if count > 0 else box.position.x + box.size.x * 0.5


## Six column spans of the figures. Runs of opaque columns separated by a small gap; touching figures are split
## at the thinnest column in the middle of the widest span until there are as many spans as frames.
func _spans(sheet: Image) -> Array[Vector2i]:
	var counts: Array[int] = []
	for x in sheet.get_width():
		var n := 0
		for y in sheet.get_height():
			if sheet.get_pixel(x, y).a > ALPHA:
				n += 1
		counts.append(n)
	var spans: Array[Vector2i] = []
	var start := -1
	for x in counts.size() + 1:
		var on := x < counts.size() and counts[x] >= 3
		if on and start < 0:
			start = x
		elif not on and start >= 0:
			if spans.size() > 0 and start - spans[-1].y < 4:
				spans[-1].y = x - 1
			elif x - 1 - start >= 8:
				spans.append(Vector2i(start, x - 1))
			start = -1
	while spans.size() < COUNT and spans.size() > 0:
		var widest := 0
		for i in spans.size():
			if spans[i].y - spans[i].x > spans[widest].y - spans[widest].x:
				widest = i
		var span := spans[widest]
		var mid := (span.x + span.y) / 2
		var cut := mid
		for x in range(span.x + (span.y - span.x) / 4, span.y - (span.y - span.x) / 4):
			if counts[x] < counts[cut]:
				cut = x
		spans[widest] = Vector2i(span.x, cut)
		spans.insert(widest + 1, Vector2i(cut + 1, span.y))
	return spans
