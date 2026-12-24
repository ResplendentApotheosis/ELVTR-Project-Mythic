# Finds where the Peach Toss line pop-up may sit so it never covers an arrow of the four lines (IR-194 rule 8). Pure maths on
# rectangles and polygons: no nodes, no random numbers. The arrows are drawn as a band one cell wide plus a triangle at each end.
# Check: run res://tests/boosters/test_peach_popup_rect_ir194.gd.
class_name PeachPopupSpot
extends RefCounted

const STEP: float = 12.0        # the search grid, in pixels
const TOUCH: float = 0.4        # an overlap under this is only a touch, not a cover
const DIRS: Dictionary = {"row": Vector2(1, 0), "col": Vector2(0, 1), "diag_down_right": Vector2(1, 1), "diag_down_left": Vector2(-1, 1)}


## The arrow shapes of the four lines through `cell`. `origin` = top-left of cell (0,0) on screen, `cs` = cell size.
## A line that covers one cell is drawn as that cell only (a marked cell).
static func arrows(board: BoardModel, cell: Vector2i, origin: Vector2, cs: float) -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	for line in BoosterService.PEACH_LINES:
		var d: Vector2 = (DIRS[line] as Vector2).normalized()
		var cells: Array[Vector2i] = BoosterService.peach_line_cells(board, cell, line)
		var first: Vector2 = Vector2.ZERO
		var last: Vector2 = Vector2.ZERO
		var lo: float = INF
		var hi: float = -INF
		for c in cells:
			var p: Vector2 = origin + (Vector2(c) + Vector2(0.5, 0.5)) * cs
			var t: float = p.dot(d)
			if t < lo:
				lo = t
				first = p
			if t > hi:
				hi = t
				last = p
		if cells.size() <= 1:
			var m: Vector2 = origin + (Vector2(cell) + Vector2(0.5, 0.5)) * cs
			out.append(_band(m, m, Vector2(1, 0), cs * 0.5))
			continue
		out.append(_band(first, last, d, cs * 0.5))
		var n: Vector2 = Vector2(-d.y, d.x)
		for sgn in [-1.0, 1.0]:
			var end: Vector2 = last if sgn > 0.0 else first
			var base: Vector2 = end + d * sgn * (cs * 0.5)
			out.append(PackedVector2Array([base + n * cs * 0.5, base - n * cs * 0.5, base + d * sgn * cs * 0.5]))
	return out


## The popup rect: `wanted` if it is a valid spot, else the valid spot nearest to it (same size, searched on a 12 px grid over the
## screen), else (no valid spot exists, OQ-281) the nearest spot that touches the fewest arrows. Valid = fully on screen, off every
## `blockers` rectangle (booster buttons, the prompt band) and clear of every arrow. `soft` rectangles (the top bar and goal row) are
## kept clear too when a spot exists that does so; if not, they are ignored.
static func choose(wanted: Rect2, screen: Rect2, blockers: Array[Rect2], shapes: Array[PackedVector2Array], soft: Array[Rect2] = []) -> Rect2:
	if not soft.is_empty():
		var both: Array[Rect2] = blockers.duplicate()
		both.append_array(soft)
		var strict: Rect2 = _search(wanted, screen, both, shapes)
		if _arrow_hits(strict, screen, both, shapes, true) == 0:
			return strict
	return _search(wanted, screen, blockers, shapes)


static func _search(wanted: Rect2, screen: Rect2, blockers: Array[Rect2], shapes: Array[PackedVector2Array]) -> Rect2:
	if _arrow_hits(wanted, screen, blockers, shapes, true) == 0:
		return wanted
	var best: Rect2 = wanted
	var best_d: float = INF
	var y: float = screen.position.y
	while y + wanted.size.y <= screen.end.y + 0.01:
		var x: float = screen.position.x
		while x + wanted.size.x <= screen.end.x + 0.01:
			var r: Rect2 = Rect2(Vector2(x, y), wanted.size)
			var d: float = r.position.distance_squared_to(wanted.position)
			if d < best_d and _arrow_hits(r, screen, blockers, shapes, true) == 0:
				best = r
				best_d = d
			x += STEP
		y += STEP
	if best_d < INF:
		return best
	# No clear spot: the nearest one that touches the fewest arrows.
	var fewest: int = 1 << 30
	y = screen.position.y
	while y + wanted.size.y <= screen.end.y + 0.01:
		var x2: float = screen.position.x
		while x2 + wanted.size.x <= screen.end.x + 0.01:
			var r2: Rect2 = Rect2(Vector2(x2, y), wanted.size)
			var hits: int = _arrow_hits(r2, screen, blockers, shapes, false)
			var d2: float = r2.position.distance_squared_to(wanted.position)
			if hits >= 0 and (hits < fewest or (hits == fewest and d2 < best_d)):
				fewest = hits
				best = r2
				best_d = d2
			x2 += STEP
		y += STEP
	return best


## -1 when the rect is off screen or on a blocker; else how many arrow shapes it touches (stops at the first when `stop_early`).
static func _arrow_hits(r: Rect2, screen: Rect2, blockers: Array[Rect2], shapes: Array[PackedVector2Array], stop_early: bool) -> int:
	if r.position.x < screen.position.x - 0.5 or r.position.y < screen.position.y - 0.5 \
			or r.end.x > screen.end.x + 0.5 or r.end.y > screen.end.y + 0.5:
		return -1 if not stop_early else 1
	for b in blockers:
		if r.intersection(b).get_area() > 1.0:
			return -1 if not stop_early else 1
	var poly: PackedVector2Array = PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
	var count: int = 0
	for s in shapes:
		if _near_box(r, s) and _overlap(poly, s):
			count += 1
			if stop_early:
				return count
	return count


static func _near_box(r: Rect2, poly: PackedVector2Array) -> bool:
	var lo: Vector2 = poly[0]
	var hi: Vector2 = poly[0]
	for p in poly:
		lo = Vector2(minf(lo.x, p.x), minf(lo.y, p.y))
		hi = Vector2(maxf(hi.x, p.x), maxf(hi.y, p.y))
	return r.end.x > lo.x and r.position.x < hi.x and r.end.y > lo.y and r.position.y < hi.y


## A rectangle along d from `a` to `b`, `half` longer at each end and `half` each side.
static func _band(a: Vector2, b: Vector2, d: Vector2, half: float) -> PackedVector2Array:
	var n: Vector2 = Vector2(-d.y, d.x)
	var p0: Vector2 = a - d * half
	var p1: Vector2 = b + d * half
	return PackedVector2Array([p0 + n * half, p1 + n * half, p1 - n * half, p0 - n * half])


## Two convex polygons overlap by more than TOUCH on every separating axis.
static func _overlap(a: PackedVector2Array, b: PackedVector2Array) -> bool:
	for poly in [a, b]:
		for i in range(poly.size()):
			var e: Vector2 = poly[(i + 1) % poly.size()] - poly[i]
			var axis: Vector2 = Vector2(-e.y, e.x).normalized()
			var amin: float = INF
			var amax: float = -INF
			var bmin: float = INF
			var bmax: float = -INF
			for p in a:
				amin = minf(amin, p.dot(axis))
				amax = maxf(amax, p.dot(axis))
			for p in b:
				bmin = minf(bmin, p.dot(axis))
				bmax = maxf(bmax, p.dot(axis))
			if minf(amax, bmax) - maxf(amin, bmin) <= TOUCH:
				return false
	return true
