# Works out the small coloured pips drawn on a lantern shrine (IR-112): one per piece it needed, grouped by colour.
# Pure data, no drawing. Check: run the GUT suite on res://tests/presentation (test_shrine_pips_ir112.gd).
class_name ShrinePips
extends RefCounted

const MIN_PIP: float = 12.0   # smallest pip width in pixels (phone size)


## One entry per needed piece: {"color": "R", "filled": bool}. Colours stay in the order the level lists them;
## filled pips come first inside a colour. A lit shrine shows every pip filled.
static func pips(content: BoardContent) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if content == null:
		return out
	for color in content.needs_total:
		var total: int = int(content.needs_total[color])
		var still: int = clampi(int(content.needs.get(color, 0)), 0, total)
		var filled: int = total if content.lit else total - still
		for i in range(total):
			out.append({"color": String(color), "filled": i < filled})
	return out


## Where to draw each pip inside `area`: a left-to-right grid of square pips that do not overlap.
static func layout(pip_count: int, area: Rect2) -> Array[Rect2]:
	var out: Array[Rect2] = []
	if pip_count <= 0:
		return out
	var best: float = 0.0
	var cols: int = 1
	for c in range(1, pip_count + 1):
		var rows: int = ceili(float(pip_count) / float(c))
		var side: float = minf(area.size.x / float(c), area.size.y / float(rows))
		if side > best:
			best = side
			cols = c
	var gap: float = best * 0.15
	var side: float = best - gap
	var rows_used: int = ceili(float(pip_count) / float(cols))
	var start: Vector2 = area.position + Vector2(
		(area.size.x - best * cols) * 0.5 + gap * 0.5, (area.size.y - best * rows_used) * 0.5 + gap * 0.5)
	for i in range(pip_count):
		out.append(Rect2(start + Vector2(float(i % cols) * best, float(i / cols) * best), Vector2(side, side)))
	return out
