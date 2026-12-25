# Works out what the lantern shrine's "needs row" shows (IR-112): one entry per needed colour (its real piece picture and the
# count still needed) and where to draw them. Pure data, no drawing. Check: run the GUT suite on res://tests/presentation (test_shrine_pips_ir112.gd).
class_name ShrinePips
extends RefCounted

const MIN_PICTURE: float = 24.0   # smallest picture side in pixels on a phone-sized board (cell 40)


## One entry per needed colour, in the order the level lists them:
## {"color", "count" (still needed), "total" (needed at the start), "done" (count 0, or the shrine is lit), "look"}.
static func entries(content: BoardContent) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if content == null:
		return out
	for color in content.needs_total:
		var total: int = int(content.needs_total[color])
		var count: int = clampi(int(content.needs.get(color, 0)), 0, total)
		out.append({
			"color": String(color), "count": 0 if content.lit else count, "total": total,
			"done": content.lit or count == 0,
			"look": {"kind": "plain", "color": String(color), "item": ""},
		})
	return out


## Where to draw `entry_count` entries. A 1-cell shrine has no room inside, so they go in a strip right under it (kept on
## the board, 9 cells wide at most); a bigger shrine keeps them inside its own cells. Each entry: the picture and, to its right, the count.
## Returns {"strip": bool, "area": Rect2, "entries": [{"picture": Rect2, "count": Rect2}]}.
static func layout_entries(entry_count: int, shrine: Rect2, cell: float) -> Dictionary:
	var strip: bool = shrine.size.x <= cell * 1.01 and shrine.size.y <= cell * 1.01
	var area: Rect2 = shrine
	if strip:
		var width: float = maxf(float(entry_count), 1.0) * cell * 1.3
		var board_width: float = cell * 9.0
		width = minf(width, board_width)
		var left: float = clampf(shrine.get_center().x - width * 0.5, 0.0, board_width - width)
		area = Rect2(left, shrine.end.y, width, cell * 0.75)
	var list: Array[Dictionary] = []
	if entry_count > 0:
		var cols: int = _columns(entry_count, area)
		var rows: int = ceili(float(entry_count) / float(cols))
		var slot: Vector2 = Vector2(area.size.x / float(cols), area.size.y / float(rows))
		var side: float = minf(slot.y * 0.9, slot.x * 0.55)
		for i in range(entry_count):
			var origin: Vector2 = area.position + Vector2(float(i % cols) * slot.x, float(i / cols) * slot.y)
			var top: float = origin.y + (slot.y - side) * 0.5
			var picture: Rect2 = Rect2(origin.x + slot.x * 0.03, top, side, side)
			var count: Rect2 = Rect2(picture.end.x + 1.0, top, maxf(slot.x * 0.94 - side - 1.0, 1.0), side)
			list.append({"picture": picture, "count": count})
	return {"strip": strip, "area": area, "entries": list}


## The column count that gives the biggest pictures.
static func _columns(entry_count: int, area: Rect2) -> int:
	var best: int = 1
	var best_side: float = -1.0
	for c in range(1, entry_count + 1):
		var rows: int = ceili(float(entry_count) / float(c))
		var side: float = minf(area.size.y / float(rows) * 0.9, area.size.x / float(c) * 0.55)
		if side > best_side:
			best_side = side
			best = c
	return best
