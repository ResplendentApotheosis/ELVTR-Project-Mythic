# IR-231 (27 Dec 2026): the gravity passes of one resolve stage (the `fall` steps with no clear between them) play as ONE overlapping flow.
# A piece of a later pass starts when its target cell has been left (no live picture over 25 percent of it, IR-233), a piece that moves twice
# starts its second leg when its first ends, and the stage from first start to last landing lasts at most STAGE_MAX: the fall time is shortened
# down to the floor first, then the starts are squeezed together. Looks only: moves, events and final cells are untouched.
# Check: run res://tests/presentation/test_fall_stage_ir231.gd and tools/timing/step_dump.gd -- staircase.
class_name FallFlow
extends RefCounted

const STAGE_MAX: float = 0.4 * AnimationSteps.PACE_FACTOR       # IR-171 (1): the link cap
const FLOOR: float = 0.12          # AnimationSteps.STEP_FLOORS default
const OVERLAP_LIMIT: float = 0.25  # IR-233
const BETWEEN: Array[String] = ["spawn", "squash", "debris", "spark", "hit", "obstacle_cleared", "goal_done", "light_up", "dew_given", "ally_free", "shake"]


## Re-times every fall stage of `steps` (call after the steps have their first timing, before the final sync is added).
static func apply(steps: Array[Dictionary]) -> void:
	var i: int = 0
	while i < steps.size():
		if String(steps[i].type) == "fall" and not (steps[i].moves as Array).is_empty() and not steps[i].has("at"):
			var group: Array[int] = [i]
			var j: int = i + 1
			while j < steps.size():
				var t: String = String(steps[j].type)
				if t == "fall":
					if steps[j].has("at"):
						break
					if not (steps[j].moves as Array).is_empty():
						group.append(j)
				elif not BETWEEN.has(t):
					break
				j += 1
			if group.size() >= 2:
				if not stage_paths(steps, group, j):
					_flow(steps, group, j)
			i = group[group.size() - 1] + 1
		else:
			i += 1


# ---------------------------------------------------------------- IR-336 / IR-337 (30 Dec 2026): one continuous move per piece, each starting when its own dependencies are met

const SAMPLE_STEP: float = 1.0 / 60.0   # sampling step of the no-overlap check
const NO_OVERLAP: float = 0.25         # IR-233 / IR-179: two moving pieces never share more than this share of a cell


## The path of one piece as the cells it passes (cell units): a vertical hop lists every cell, a sideways hop only its two ends.
static func _extend_legs(legs: Array[Vector2i], to: Vector2i) -> void:
	var a: Vector2i = legs[legs.size() - 1]
	if a.x == to.x and to.y > a.y:
		for y in range(a.y + 1, to.y + 1):
			legs.append(Vector2i(a.x, y))
	else:
		legs.append(to)


## Length of a path in cells (a one-cell diagonal leg counts 1.41).
static func path_length(legs: Array) -> float:
	var total: float = 0.0
	for k in range(1, legs.size()):
		total += (Vector2(legs[k]) - Vector2(legs[k - 1])).length()
	return total


## Where a piece is when it has covered `share` (0..1) of the length of its path, in cell units: straight and diagonal legs run into each other with no stop.
static func path_point(legs: Array, share: float) -> Vector2:
	if legs.size() < 2:
		return Vector2(legs[0]) if legs.size() == 1 else Vector2.ZERO
	var want: float = clampf(share, 0.0, 1.0) * path_length(legs)
	for k in range(1, legs.size()):
		var a: Vector2 = Vector2(legs[k - 1])
		var b: Vector2 = Vector2(legs[k])
		var seg: float = (b - a).length()
		if want <= seg + 0.000001 or k == legs.size() - 1:
			return a.lerp(b, clampf(want / maxf(seg, 0.000001), 0.0, 1.0))
		want -= seg
	return Vector2(legs[legs.size() - 1])


## How long a piece takes along a path of `length` cells: the old pace x 1.15 (0.2875 s for one cell, 0.345 s for three), never over FALL_MAX.
static func path_time(length: float) -> float:
	return minf(AnimationSteps.FALL_BASE + AnimationSteps.FALL_PATH_PER_CELL * maxf(length - 1.0, 0.0), AnimationSteps.FALL_MAX)


static func _area(a: Vector2, b: Vector2) -> float:
	return maxf(0.0, 1.0 - absf(a.x - b.x)) * maxf(0.0, 1.0 - absf(a.y - b.y))


static func _at(p: Dictionary, t: float) -> Vector2:
	var u: float = clampf((t - float(p.s)) / float(p.T), 0.0, 1.0)
	return _along(p, u * u)


## `path_point` on the cached points and running lengths of a piece (the scheduler samples it a great many times).
static func _along(p: Dictionary, share: float) -> Vector2:
	var pts: Array = p.pts
	var cum: Array = p.cum
	var want: float = clampf(share, 0.0, 1.0) * float(p.len)
	var k: int = 1
	while k < pts.size() - 1 and want > float(cum[k]):
		k += 1
	if pts.size() < 2:
		return pts[0]
	var a: Vector2 = pts[k - 1]
	var b: Vector2 = pts[k]
	var seg: float = float(cum[k]) - float(cum[k - 1])
	return a.lerp(b, clampf((want - float(cum[k - 1])) / maxf(seg, 0.000001), 0.0, 1.0))


static func _here(p: Dictionary, t: float) -> bool:
	return not (bool(p.refill) and t < float(p.s) - 0.000001)   # a new piece is made above the board at its start


## True when the cell piece `q` comes to rest in is free at `s` (stage seconds) of every piece already placed, or the piece standing there starts in this very frame (IR-337).
static func _target_ok(q: Dictionary, s: float, placed: Array[Dictionary]) -> bool:
	var target: Vector2 = Vector2(q.to)
	for p in placed:
		if not (p.box as Rect2).has_point(target) or not _here(p, s):   # the box holds every cell the piece can touch, so a piece whose box misses the target cannot overlap it
			continue
		if _area(_at(p, s), target) > NO_OVERLAP and not (p.from == q.to and absf(float(p.s) - s) < 0.000001):
			return false
	return true


## True when, starting at `s` and taking `T` seconds, piece `q` never shares more than a quarter of a cell with a piece already placed.
static func _clear_path(q: Dictionary, s: float, T: float, placed: Array[Dictionary]) -> bool:
	var n: int = maxi(int(ceil(T / SAMPLE_STEP)), 1)
	var qpos: Array[Vector2] = []   # sized when the first neighbour is found, then one sample at a time as needed
	var qhave: PackedByteArray = PackedByteArray()
	var dt: float = T / float(n)
	var qlen: float = q.len
	var vq: float = 2.0 * qlen / T   # top speed of a quad ease-in over its whole length, cells per second
	var qpts: Array = q.pts
	var qcum: Array = q.cum
	var qn: int = qpts.size() - 1
	var q_refill: bool = bool(q.refill)
	for p in (q.nb as Array[Dictionary]):
		if qpos.is_empty():
			qpos.resize(n + 1)
			qhave.resize(n + 1)
		var ps: float = float(p.s)
		var pT: float = float(p.T)
		var pe: float = p.pe
		var p_refill: bool = bool(p.refill)
		var at_start: Vector2 = p.at_start
		var at_end: Vector2 = p.at_end
		var ppts: Array = p.pts
		var pcum: Array = p.cum
		var plen: float = p.len
		var pn: int = ppts.size() - 1
		var reach: float = (vq + float(p.vmax)) * dt * 1.001   # the most the gap between the two can close in one sample step
		var k: int = 0
		while k <= n:
			var t: float = s + T * float(k) / float(n)
			if p_refill and t < ps - 0.000001:
				k += 1
				continue
			var pp: Vector2
			if t <= ps:
				pp = at_start
			elif t >= pe:
				pp = at_end
			else:
				var u: float = (t - ps) / pT
				var want: float = u * u * plen
				var j: int = 1
				while j < pn and want > float(pcum[j]):
					j += 1
				pp = (ppts[j - 1] as Vector2).lerp(ppts[j], clampf((want - float(pcum[j - 1])) / maxf(float(pcum[j]) - float(pcum[j - 1]), 0.000001), 0.0, 1.0))
			var qp: Vector2
			if qhave[k] == 1:
				qp = qpos[k]
			else:
				var uq: float = clampf((t - s) / T, 0.0, 1.0)
				var wantq: float = uq * uq * qlen
				var jq: int = 1
				while jq < qn and wantq > float(qcum[jq]):
					jq += 1
				qp = (qpts[jq - 1] as Vector2).lerp(qpts[jq], clampf((wantq - float(qcum[jq - 1])) / maxf(float(qcum[jq]) - float(qcum[jq - 1]), 0.000001), 0.0, 1.0))
				qpos[k] = qp
				qhave[k] = 1
			var gx: float = absf(pp.x - qp.x) - 1.0
			var gy: float = absf(pp.y - qp.y) - 1.0
			if gx >= 0.0 or gy >= 0.0:
				# a gap of at least a cell on one axis: the next samples cannot overlap until the gap could have closed
				k += 1 + int(maxf(gx, gy) / reach) if reach > 0.0 else 1
				continue
			if (-gx) * (-gy) > NO_OVERLAP:
				return false
			k += 1
	return true


## The shortest time (not under `T`) piece `q` can take from `s` without touching a piece in front of it: a piece behind never speeds past the one it follows, it takes longer. -1 when none up to 3 times `T` works.
static func _stretch_to_fit(q: Dictionary, s: float, T: float, placed: Array[Dictionary]) -> float:
	# the loosest time first (when even that touches a piece, no time in between fits: one test instead of 29), then a binary search for the shortest fit
	if _clear_path(q, s, T, placed):
		return T
	if not _clear_path(q, s, T * (1.0 + 0.07 * 28.0), placed):
		return -1.0
	var lo: int = 0   # known not to fit
	var hi: int = 28   # known to fit
	while hi - lo > 1:
		var mid: int = (lo + hi) / 2
		if _clear_path(q, s, T * (1.0 + 0.07 * float(mid)), placed):
			hi = mid
		else:
			lo = mid
	return T * (1.0 + 0.07 * float(hi))

## When `p` has left `cell` for good (no more than a quarter of the cell covered): the last sampled moment it covers it, plus one sample.
static func _left_cell_at(p: Dictionary, cell: Vector2i) -> float:
	var last: float = float(p.s)
	if not (p.box as Rect2).has_point(Vector2(cell)):
		return last + 0.0005   # the piece never comes within a cell of it
	var ps: float = float(p.s)
	var end: float = ps + float(p.T)
	var target: Vector2 = Vector2(cell)
	var step: float = 1.0 / 240.0
	var reach: float = float(p.vmax) * step * 1.001   # the most the piece can move between two samples
	var t: float = ps
	var i: int = 0
	while t <= end + 0.000001:
		var a: Vector2 = _at(p, t)
		var gx: float = absf(a.x - target.x) - 1.0
		var gy: float = absf(a.y - target.y) - 1.0
		if gx >= 0.0 or gy >= 0.0:
			i += 1 + int(maxf(gx, gy) / reach) if reach > 0.0 else 1   # a gap of a cell or more cannot close for that many samples
		else:
			if (-gx) * (-gy) > NO_OVERLAP:
				last = t + step
			i += 1
		t = ps + float(i) * step
	return last + 0.0005


## The cleared cells of the round before the stage and when each pops (plan seconds): a piece never moves through a cell before it has popped.
static func _pop_times(steps: Array[Dictionary], starts: Array[float], first: int) -> Dictionary:
	var out: Dictionary = {}
	var j: int = first - 1
	while j >= 0:
		var s: Dictionary = steps[j]
		var ty: String = String(s.type)
		if ty == "fall" or ty == "spawn" or ty == "swap" or ty == "sync" or ty == "shuffle" or ty == "invalid_swap":
			break
		if ty == "clear":
			var delays: Array = s.get("delays", [])
			var cells: Array = s.cells
			for k in range(cells.size()):
				var at: float = starts[j] + (float(delays[k]) if k < delays.size() else 0.0) + AnimationSteps.POP_FALL_GAP
				out[cells[k]] = maxf(float(out.get(cells[k], -1.0)), at)
		elif ty == "collect" and s.has("cell"):
			out[s.cell] = maxf(float(out.get(s.cell, -1.0)), starts[j])
		j -= 1
	return out


## True when piece `blocker` stands in the way of piece `q` (on a cell of its path, or in its column above a refill's cell).
static func _in_the_way(q: Dictionary, blocker: Dictionary) -> bool:
	var b: Vector2i = blocker.from
	if bool(blocker.refill) or b == q.from:
		return false
	if bool(q.refill) and b.x == (q.from as Vector2i).x and b.y <= (q.legs[1] as Vector2i).y:
		return true
	return (q.legs as Array).has(b)


## IR-336 / IR-337: re-times the stage `group` (fall passes, with the refills among them) as ONE move per piece. Every piece gets its whole path (the passes it
## takes part in), a duration from the length of that path, and a start = the latest of: when the cell it comes to rest in is vacated (a piece that leaves in the very
## frame it starts counts), when its own source is there, when the cells on its path have popped; plus a wait only where two moving pieces would otherwise overlap.
## Nothing else delays it: not another column's landing, not a pass boundary. The first step of the stage carries all the moves; the other passes are left empty.
## Returns false (and changes nothing) for a stage it cannot read (a refilled piece that moves on in a later pass).
static func stage_paths(steps: Array[Dictionary], group: Array[int], trail: int) -> bool:
	var starts: Array[float] = AnimationSteps.start_times(steps)
	var first: int = group[0]
	var t0: float = starts[first]
	var pops: Dictionary = _pop_times(steps, starts, first)
	var pieces: Array[Dictionary] = []
	var at_cell: Dictionary = {}   # cell -> index in pieces (who stands there now)
	var spawn_steps: Array[int] = []
	for j in range(first, trail):
		var s: Dictionary = steps[j]
		var ty: String = String(s.type)
		if ty == "spawn":
			if not (s.get("in_place", []) as Array).is_empty():
				return _no("spawn in place")
			spawn_steps.append(j)
			var rise: Dictionary = s.get("rise", {})
			var cd: Dictionary = s.get("cell_delays", {})
			var col: Dictionary = s.get("column_delays", {})
			for pi in range(s.pieces.size()):
				var p: Dictionary = s.pieces[pi]
				if bool(p.get("held", false)):
					return _no("held")
				var c: Vector2i = p.cell
				var r: int = maxi(int(rise.get(c.x, 1)), 1)
				var legs: Array[Vector2i] = [Vector2i(c.x, c.y - r), c]
				var lo: float = 0.0   # a new piece needs the cleared cells above it (and its own) gone; the older refill steps carry the old chain timing, which is not read
				pieces.append({"from": Vector2i(c.x, c.y - r), "to": c, "legs": legs, "refill": true, "lower": lo, "T": float(s.get("fall_time", AnimationSteps.FALL_BASE)), "step": j, "cell": c, "continued": false, "pi": pi})
				at_cell[c] = pieces.size() - 1
		elif ty == "fall":
			if s.has("at") or bool(s.get("lantern_hold", false)):
				return _no("at or lantern")
			var md: Dictionary = s.get("move_delays", {})
			for m in s.moves:
				var from: Vector2i = m["from"]
				var to: Vector2i = m["to"]
				if from == to:
					continue
				if at_cell.has(from):
					var idx: int = at_cell[from]
					if bool(pieces[idx].refill):
						pieces[idx]["continued"] = true   # a new piece that falls on in a later pass: its whole way is one move
					at_cell.erase(from)
					_extend_legs(pieces[idx].legs, to)
					pieces[idx]["to"] = to
					at_cell[to] = idx
				else:
					var legs2: Array[Vector2i] = [from]
					_extend_legs(legs2, to)
					var lo2: float = (starts[j] - t0 + float(md.get(to, 0.0))) if j == first else 0.0   # only the first pass is anchored to the clear; a later pass is chained behind the one before it by the older timing, which is not read
					pieces.append({"from": from, "to": to, "legs": legs2, "refill": false, "lower": lo2, "T": 0.0, "step": j})
					at_cell[to] = pieces.size() - 1
	if pieces.is_empty():
		return _no("empty")
	var extra: Dictionary = AnimationSteps.test_fall_extra()
	for p in pieces:
		var lo3: float = maxf(float(p.lower), 0.0)
		if bool(p.refill):
			var cell0: Vector2i = p.cell
			var rise_n: float = float(cell0.y - (p.from as Vector2i).y)   # how many cells above its own the piece starts
			for y in range(0, cell0.y + 1):
				var above: Vector2i = Vector2i(cell0.x, y)
				if pops.has(above):
					# the piece only reaches row y a little after it starts (quad ease-in): the cell above its own may pop that much later; its own cell has popped when it starts
					var reach: float = 0.0
					if y < cell0.y:
						reach = float(p.T) * sqrt(maxf(0.0, float(y) - 0.75 - float(cell0.y) + rise_n) / maxf(rise_n, 1.0))
					lo3 = maxf(lo3, float(pops[above]) - t0 - reach)
		if not bool(p.refill) or bool(p.continued):
			for c in p.legs:
				if c != p.from and pops.has(c):
					lo3 = maxf(lo3, float(pops[c]) - t0)
			p["T"] = path_time(path_length(p.legs))
		p["lower"] = lo3
		p["T"] = float(p.T) + float(extra.get((p.to as Vector2i).x, 0.0))
		var lo_x: float = INF
		var hi_x: float = -INF
		var lo_y: float = INF
		var hi_y: float = -INF
		for c in p.legs:
			lo_x = minf(lo_x, float(c.x))
			hi_x = maxf(hi_x, float(c.x))
			lo_y = minf(lo_y, float(c.y))
			hi_y = maxf(hi_y, float(c.y))
		p["box"] = Rect2(lo_x - 1.0, lo_y - 1.0, hi_x - lo_x + 2.0, hi_y - lo_y + 2.0)
		p["raw"] = Rect2(lo_x, lo_y, hi_x - lo_x, hi_y - lo_y)   # where the piece's centre can be (no margin)
		var pts: Array[Vector2] = []
		var cum: Array[float] = [0.0]
		for c in p.legs:
			pts.append(Vector2(c))
			if pts.size() > 1:
				cum.append(cum[cum.size() - 1] + pts[pts.size() - 1].distance_to(pts[pts.size() - 2]))
		p["pts"] = pts
		p["cum"] = cum
		p["len"] = cum[cum.size() - 1]
	# order: a piece waits only for the pieces standing in its way, so those are placed first; the lowest landing first
	var placed: Array[Dictionary] = []
	var todo: Array[int] = []
	for k in range(pieces.size()):
		todo.append(k)
	var ways: Array = []   # for each piece, the pieces standing in its way (worked out once)
	var waiting: Array[int] = []   # for each piece, how many of those are not placed yet
	for k in range(pieces.size()):
		var in_way: Array[int] = []
		for m in range(pieces.size()):
			if m != k and _in_the_way(pieces[k], pieces[m]):
				in_way.append(m)
		ways.append(in_way)
		waiting.append(in_way.size())
	var blocks_of: Array = []   # the opposite: who is waiting for piece m
	for k in range(pieces.size()):
		blocks_of.append([])
	for k in range(pieces.size()):
		for m in ways[k]:
			(blocks_of[m] as Array).append(k)
	while not todo.is_empty():
		var pick: int = -1
		for k in todo:
			var ready: bool = int(waiting[k]) == 0
			if ready and (pick < 0 or _before(pieces[k], pieces[pick])):
				pick = k
		if pick < 0:
			for k in todo:
				if pick < 0 or _before(pieces[k], pieces[pick]):
					pick = k
		todo.erase(pick)
		for w in blocks_of[pick]:
			waiting[w] = int(waiting[w]) - 1
		var q: Dictionary = pieces[pick]
		var nb: Array[Dictionary] = []   # placed pieces whose paths can come within a cell of this one (worked out once)
		for p in placed:
			if (p.box as Rect2).intersects(q.raw):
				nb.append(p)
		q["nb"] = nb
		var cands: Array[float] = [float(q.lower)]
		for p in placed:
			if p.from == q.to or _in_the_way(q, p):
				cands.append(maxf(float(p.s), float(q.lower)))
				cands.append(maxf(_left_cell_at(p, q.to), float(q.lower)))
		cands.sort()
		var chosen: float = -1.0
		var chosen_time: float = float(q.T)
		var s_try: float = float(q.lower)
		var ci: int = 0
		while s_try < float(q.lower) + 3.0 and chosen < 0.0:   # the earliest time its target is free: the named moments (a piece that leaves in this frame, a cell just vacated) and every 1/120 s
			var tries: Array[float] = []
			while ci < cands.size() and float(cands[ci]) <= s_try + 0.000001:
				tries.append(float(cands[ci]))
				ci += 1
			tries.append(s_try)
			for ts in tries:
				if chosen < 0.0 and _target_ok(q, ts, placed):
					var fit: float = _stretch_to_fit(q, ts, float(q.T), placed)
					if fit > 0.0:
						chosen = ts
						chosen_time = fit
					else:
						s_try += 1.0 / 60.0   # blocked all the way: look again a few frames later, not at every 1/120 s
			s_try += 1.0 / 120.0
		if chosen < 0.0:
			chosen = float(q.lower)
			for p in placed:
				chosen = maxf(chosen, float(p.s) + float(p.T))
		q["T"] = chosen_time
		q["s"] = chosen
		q["pe"] = chosen + chosen_time
		q["at_start"] = _at(q, chosen)
		q["at_end"] = _at(q, chosen + chosen_time)
		q["vmax"] = 2.0 * float(q.len) / chosen_time
		placed.append(q)
	if debug_print:
		for p in pieces:
			print("  piece %s>%s lower %.3f T %.3f start %.3f legs %s" % [str(p.from), str(p.to), float(p.lower), float(p.T), float(p.s), str(p.legs)])
	_write_stage(steps, group, spawn_steps, pieces)
	return true


static func _before(a: Dictionary, b: Dictionary) -> bool:
	if int((a.to as Vector2i).y) != int((b.to as Vector2i).y):
		return int((a.to as Vector2i).y) > int((b.to as Vector2i).y)
	if (a.to as Vector2i).x != (b.to as Vector2i).x:
		return (a.to as Vector2i).x < (b.to as Vector2i).x
	return int((a.from as Vector2i).y) > int((b.from as Vector2i).y)


## Writes the stage back: the first pass step holds one move per piece ({"from", "to", "legs"}), each with its own start (`move_delays`) and time (`move_times`); the
## other passes are empty; every refill step keeps its pieces with their own start (`cell_delays`) and time.
static func _write_stage(steps: Array[Dictionary], group: Array[int], spawn_steps: Array[int], pieces: Array[Dictionary]) -> void:
	var first: int = group[0]
	var moves: Array = []
	var delays: Dictionary = {}
	var times: Dictionary = {}
	var end_all: float = 0.0
	var f_max: float = 0.0
	var existing: Array[Dictionary] = []
	for p in pieces:
		if not bool(p.refill):
			existing.append(p)
	existing.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int((a.from as Vector2i).y) > int((b.from as Vector2i).y))   # a piece leaves its cell before another one comes in
	for p in existing:
		moves.append({"from": p.from, "to": p.to, "legs": p.legs})
		delays[p.to] = float(p.s)
		times[p.to] = float(p.T)
		end_all = maxf(end_all, float(p.s) + float(p.T))
		f_max = maxf(f_max, float(p.T))
	for k in range(group.size()):
		var s: Dictionary = steps[group[k]]
		if k == 0:
			s["moves"] = moves
			s["move_delays"] = delays
			s["move_times"] = times
			s["column_delays"] = {}
			s["fall_time"] = f_max
			s["stage_f"] = f_max
			s["staggered"] = true
			s["paths"] = true
			continue
		s["moves"] = []
		s["move_delays"] = {}
		s["move_times"] = {}
		s["column_delays"] = {}
		s["with"] = first
		s["offset"] = 0.0
		s["blocks"] = false
		s["lead"] = 0.0
		s["duration"] = 0.0
		s["base_duration"] = 0.0
		s.erase("at")
	for sp in spawn_steps:
		var s2: Dictionary = steps[sp]
		var base: float = INF
		var last: float = 0.0
		var ft: float = 0.0
		for p in pieces:
			if bool(p.refill) and int(p.step) == sp:
				base = minf(base, float(p.s))
				ft = maxf(ft, float(p.T))
		if base == INF:
			continue
		var cell_delays: Dictionary = {}
		var made: Array = (s2.pieces as Array).duplicate()
		for p in pieces:
			if bool(p.refill) and int(p.step) == sp:
				cell_delays[p.to] = float(p.s) - base
				last = maxf(last, float(p.s) - base + float(p.T))
				end_all = maxf(end_all, float(p.s) + float(p.T))
				var entry: Dictionary = (made[int(p.pi)] as Dictionary).duplicate()
				entry["cell"] = p.to
				entry["time"] = float(p.T)
				entry["start"] = p.from
				entry["cell0"] = p.cell
				if (p.legs as Array).size() > 2:
					entry["legs"] = p.legs
				made[int(p.pi)] = entry
		s2["pieces"] = made
		s2["cell_delays"] = cell_delays
		s2["column_delays"] = {}
		s2["fall_time"] = ft
		s2["stage_f"] = ft
		s2["staggered"] = true
		s2["with"] = first
		s2["offset"] = base
		s2["duration"] = last
		s2["base_duration"] = last
	var s0: Dictionary = steps[first]
	s0["duration"] = maxf(end_all, f_max)
	s0["base_duration"] = s0["duration"]


## Seconds after a piece starts a move of `delta` cells (quad ease-in over `ft`) until it covers its own cell by 25 percent or less.
static func vacate_time(delta: Vector2, ft: float) -> float:
	var k: int = 0
	while k <= 200:
		var u2: float = (float(k) / 200.0) * (float(k) / 200.0)
		if maxf(0.0, 1.0 - absf(delta.x) * u2) * maxf(0.0, 1.0 - absf(delta.y) * u2) <= OVERLAP_LIMIT:
			return ft * float(k) / 200.0
		k += 1
	return ft


static func _flow(steps: Array[Dictionary], group: Array[int], trail: int) -> void:
	var starts: Array[float] = AnimationSteps.start_times(steps)
	var spawns: Array[int] = []
	for j in range(group[0], trail):   # the refills inside the stage and the ones right after its last pass
		if String(steps[j].type) == "spawn":
			spawns.append(j)
	var f0: float = 0.0
	for g in group:
		f0 = maxf(f0, float(steps[g].get("fall_time", AnimationSteps.FALL_BASE)))
	var lower: Array = []   # per pass: Array of float (the earliest start of each move: pass 0 keeps its own delay, e.g. the wait for a pop)
	for k in range(group.size()):
		var s: Dictionary = steps[group[k]]
		var md: Dictionary = s.get("move_delays", {})
		var cd: Dictionary = s.get("column_delays", {})
		var row: Array[float] = []
		for m in s.moves:
			var to: Vector2i = m["to"]
			row.append(float(md.get(to, cd.get(to.x, 0.0))) + (starts[group[0]] - starts[group[0]]) if k == 0 else 0.0)
		lower.append(row)
	var f: float = f0
	var plan: Dictionary = _schedule(steps, group, lower, f, spawns)
	var pop_wait: float = 0.0   # IR-180: a beam or blast reaches the columns one by one; the wait for the pop is the cause's time, not a fall time
	for lo_row in (lower[0] as Array):
		pop_wait = maxf(pop_wait, float(lo_row))
	var broke_obstacle: bool = false   # a tile broke in this move just before the stage (the player watches that spot)
	var earlier_fall: bool = false
	for jj0 in range(0, group[0]):
		if String(steps[jj0].type) == "fall" and not (steps[jj0].moves as Array).is_empty():
			earlier_fall = true
	for jj in range(maxi(group[0] - 12, 0), group[0]):
		if String(steps[jj].type) == "obstacle_cleared":
			broke_obstacle = true
	var keeps_pace: bool = pop_wait >= 0.05   # a stage behind a beam, blast or ball, or one that slides a piece sideways after a tile broke, keeps the owner's pace
	for g2 in group:
		for mv in steps[g2].moves:
			if broke_obstacle and (not earlier_fall or group.size() >= 5) and group.size() >= 3 and (mv["from"] as Vector2i).x != (mv["to"] as Vector2i).x:
				keeps_pace = true
	var limit: float = STAGE_MAX + pop_wait
	var f_floor: float = FLOOR if not keeps_pace else maxf(FLOOR, AnimationSteps.FALL_BASE * 0.99)   # IR-285: a stage behind a beam, blast or ball keeps the owner's pace; its length is the beam's time plus the fall chain
	while float(plan.length) > limit + 0.0001 and f > f_floor + 0.0001:
		f = maxf(f_floor, f - 0.01)
		plan = _schedule(steps, group, lower, f, spawns)
	var squeeze: float = 1.0
	if float(plan.length) > limit + 0.0001 and not keeps_pace:
		var latest: float = float(plan.length) - f
		squeeze = maxf(0.0, (limit - f) / maxf(latest, 0.0001))
	# write the pass steps
	var stage_end: float = 0.0
	var offsets: Array = plan.offsets
	var first: int = group[0]
	for k in range(group.size()):
		var s: Dictionary = steps[group[k]]
		var o: Array = offsets[k]
		var lo: float = INF
		for v in o:
			lo = minf(lo, float(v) * squeeze)
		var per_move: Dictionary = {}
		var longest: float = 0.0
		for n in range(s.moves.size()):
			var rel: float = float(o[n]) * squeeze - (lo if k > 0 else 0.0)
			per_move[(s.moves[n] as Dictionary)["to"]] = rel
			longest = maxf(longest, rel)
			stage_end = maxf(stage_end, float(o[n]) * squeeze + f)
		s["move_delays"] = per_move
		s["column_delays"] = {}
		s["fall_time"] = f
		s["stage_f"] = f
		s["staggered"] = true
		if k > 0:
			s["with"] = first
			s["offset"] = lo
			s["blocks"] = false
			s["lead"] = 0.0
			s["duration"] = f + longest
			s["base_duration"] = s["duration"]
			s.erase("at")
	for sp in spawns:
		var s2: Dictionary = steps[sp]
		var cell_delays: Dictionary = {}
		var sd: Dictionary = plan.spawn_d[sp]
		var base: float = float(sd.get("floor", 0.0)) * squeeze
		for p in s2.pieces:
			var c: Vector2i = p.cell
			cell_delays[c] = maxf(float(sd.get(c, 0.0)) * squeeze - base, 0.0)
			stage_end = maxf(stage_end, base + float(cell_delays[c]) + f)
		s2["cell_delays"] = cell_delays
		s2["column_delays"] = {}
		s2["fall_time"] = f
		s2["stage_f"] = f
		s2["staggered"] = true
		s2["with"] = first
		s2["offset"] = base
	var total: float = maxf(stage_end, f)
	steps[first]["duration"] = total
	steps[first]["base_duration"] = total
	for sp2 in spawns:
		steps[sp2]["duration"] = maxf(total - float(steps[sp2].get("offset", 0.0)), f)
		steps[sp2]["base_duration"] = steps[sp2]["duration"]


## Offsets (seconds after the stage start) of every move for the fall time `f`; `length` = last landing; `left_at` = cell -> when its piece has left it.
static func _schedule(steps: Array[Dictionary], group: Array[int], lower: Array, f: float, spawns: Array[int]) -> Dictionary:
	var left_at: Dictionary = {}
	var spawn_d: Dictionary = {}   # spawn step -> cell -> start delay
	var spawn_done: Array[int] = []
	var landed_at: Dictionary = {}
	var train_at: Dictionary = {}   # cell -> [start, cells moved down] of the piece now leaving it straight down (IR-295: the piece behind it may start with it)
	var offsets: Array = []
	var length: float = 0.0
	var prev_lo: float = 0.0   # a pass never starts before the pass before it (the view and the plan tracker hand pieces over in step order)
	for k in range(group.size()):
		_place_spawns(steps, spawns, spawn_done, group[k], left_at, landed_at, spawn_d, f, prev_lo)
		var moves: Array = steps[group[k]].moves
		var row: Array[float] = []
		for n in range(moves.size()):
			var from: Vector2i = moves[n]["from"]
			var to: Vector2i = moves[n]["to"]
			var o: float = float((lower[k] as Array)[n])
			var behind: Array = train_at.get(to, []) as Array
			if not behind.is_empty() and from.x == to.x and to.y - from.y <= int(behind[1]) and to.y > from.y:
				o = maxf(o, float(behind[0]))   # IR-295: the same fall, one cell behind: both move together, the gap never closes
			elif left_at.has(to):
				o = maxf(o, float(left_at[to]))
			if landed_at.has(from):
				o = maxf(o, float(landed_at[from]))
			o = maxf(o, prev_lo)
			row.append(o)
			length = maxf(length, o + f)
		for _round in range(moves.size()):   # IR-295: a piece never starts before the piece it is about to take the place of, when that one falls in the same pass (the train moves together)
			var moved: bool = false
			for n in range(moves.size()):
				var to4: Vector2i = moves[n]["to"]
				var from4: Vector2i = moves[n]["from"]
				for m in range(moves.size()):
					var from5: Vector2i = moves[m]["from"]
					var to5: Vector2i = moves[m]["to"]
					if m != n and from5 == to4 and from4.x == to4.x and to5.x == from5.x and to5.y > from5.y:
						var end4: Vector2i = to4   # where the follower's whole move ends (its legs in this step are one move)
						for _hop in range(moves.size()):
							var next_leg: int = -1
							for q in range(moves.size()):
								if q > n and (moves[q]["from"] as Vector2i) == end4:
									next_leg = q
							if next_leg < 0:
								break
							end4 = moves[next_leg]["to"]
						var need: float = row[m]
						if end4.y - from4.y > to5.y - from5.y:   # it falls farther than the piece in front: it would catch up, so it waits until that piece has left (IR-233)
							need += safe_wait(float(to5.y - from5.y), float(end4.y - from4.y), f)
						if need > row[n] + 0.0001:
							row[n] = need
							moved = true
					if m < n and to5 == from4 and absf(row[n] - row[m]) > 0.0001:   # IR-295: two legs of one piece in one step are ONE move (PictureTimeline), it starts once, at the later of the two
						row[n] = row[m]   # the merged move starts with its first leg (that leg carries the wait for the piece in front); a later start of the second leg would only hold the cell empty longer

						moved = true
			if not moved:
				break
		for n in range(moves.size()):
			length = maxf(length, row[n] + f)
		for n in range(moves.size()):
			var from2: Vector2i = moves[n]["from"]
			var to2: Vector2i = moves[n]["to"]
			landed_at.erase(from2)
		for n in range(moves.size()):
			var from3: Vector2i = moves[n]["from"]
			var to3: Vector2i = moves[n]["to"]
			left_at[from3] = row[n] + vacate_time(Vector2(to3 - from3), f)
			landed_at[to3] = row[n] + f
			train_at.erase(to3)
			if to3.x == from3.x and to3.y > from3.y:
				train_at[from3] = [row[n], to3.y - from3.y]
			left_at.erase(to3)
		offsets.append(row)
		prev_lo = INF
		for v in row:
			prev_lo = minf(prev_lo, v)
	_place_spawns(steps, spawns, spawn_done, 1 << 30, left_at, landed_at, spawn_d, f, prev_lo)
	for sd in spawn_d.values():
		for dv in (sd as Dictionary).values():
			length = maxf(length, float(dv) + f)
	return {"offsets": offsets, "length": length, "left_at": left_at, "spawn_d": spawn_d}


## The refill steps before step index `before`: every new piece starts when the cell it enters has been left (it grows into view from above), and lands `f` later.
static func _place_spawns(steps: Array[Dictionary], spawns: Array[int], done: Array[int], before: int, left_at: Dictionary, landed_at: Dictionary, spawn_d: Dictionary, f: float, floor_t: float) -> void:
	for sp in spawns:
		if sp >= before or done.has(sp):
			continue
		done.append(sp)
		var s: Dictionary = steps[sp]
		var rise: Dictionary = s.get("rise", {})
		var old: Dictionary = s.get("cell_delays", {})
		var per_cell: Dictionary = {}
		for p in s.pieces:
			var c: Vector2i = p.cell
			var r: float = float(maxi(int(rise.get(c.x, 1)), 1))
			var d: float = float(old.get(c, 0.0))
			if left_at.has(Vector2i(c.x, 0)) and c.y > 0:   # IR-295: a new piece that comes down through the top row waits until the piece standing there has left it
				d = maxf(d, float(left_at[Vector2i(c.x, 0)]))
			if left_at.has(c):
				d = maxf(d, float(left_at[c]) - f * sqrt(maxf(0.0, 1.0 - 1.0 / r)))
			per_cell[c] = maxf(d, floor_t)   # a refill never starts before the pass before it (pieces are handed over in step order)
			landed_at[c] = float(per_cell[c]) + f
		var by_column: Dictionary = {}   # IR-295: the new piece above never starts before the new piece below it in the same column (they fall together; the lower one first)
		for p3 in s.pieces:
			var c3: Vector2i = p3.cell
			if not by_column.has(c3.x):
				by_column[c3.x] = []
			(by_column[c3.x] as Array).append(c3)
		for col in by_column:
			var cells_down: Array = by_column[col]
			cells_down.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.y > b.y)
			var running: float = 0.0
			for c4 in cells_down:
				running = maxf(running, float(per_cell[c4]))
				per_cell[c4] = running
				landed_at[c4] = running + f
		per_cell["floor"] = floor_t
		spawn_d[sp] = per_cell


## After the 3.0 s squeeze (IR-171) has scaled each step by its own factor: the passes and refills of one stage start in index order again (a pass whose
## start came out earlier than the pass before it is moved up to it). The view and the plan tracker hand pieces from pass to pass in start order.
static func keep_order(steps: Array[Dictionary]) -> void:
	var last: Dictionary = {}   # anchor step -> latest start of its passes so far
	var starts: Array[float] = AnimationSteps.start_times(steps)   # computed once; only a changed offset makes it stale (the steps before i never change)
	for i in range(steps.size()):
		var s: Dictionary = steps[i]
		var t: String = String(s.type)
		if (t != "fall" and t != "spawn") or not s.has("with") or bool(s.get("snap", false)):
			continue
		var a: int = int(s.with)
		var prev: float = float(last.get(a, -1.0))
		if starts[i] < prev:   # even by one float step: the tracker sorts by exact start, then index
			s["offset"] = float(s.get("offset", 0.0)) + (prev - starts[i]) + 0.000000001
			starts = AnimationSteps.start_times(steps)
		last[a] = maxf(prev, starts[i])


## IR-233 / IR-188 (NEW 27 Dec 2026, OQ-313): the slot a Crane leaves at take-off is empty for the whole flight (0.4 to 0.8 s) when the logic's gravity falls come only
## after the landing. The columns joined to the Crane's slot (by sideways slides) that nothing else touches before that fall start to move at the take-off, in their own steps;
## the later falls keep the other columns. Same events, same final cells: it only moves WHEN the pieces of those columns fall. (Orb + Crane, with several take-offs, keeps OQ-312 default A.)
## Call BEFORE `apply`; `finish_slots` after it.
static func crane_slots(steps: Array[Dictionary]) -> void:
	var count: int = steps.size()
	var takeoffs: Array[int] = []
	for i in range(count):
		if String(steps[i].type) == "fire" and String(steps[i].get("name", "")) == "crane_takeoff" and not bool(steps[i].get("finale", false)):
			takeoffs.append(i)
	if takeoffs.size() != 1:
		return
	var o: int = takeoffs[0]
	var slot: Vector2i = steps[o].get("from", Vector2i(-1, -1))
	var pick: Vector2i = steps[o].get("pick_up", Vector2i(-1, -1))   # IR-353: the cell of the special a Crane carries away is vacated at the take-off too
	if slot.x < 0:
		return
	# the stage: the fall passes (and what sits between them) after the landing, up to the next clear
	var passes: Array[int] = []
	var spawns: Array[int] = []
	var squashes: Array[int] = []
	var touched: Array[int] = []
	var slot_top: int = 9999   # the highest row (smallest y) any step between take-off and fall touches in the slot column
	var j: int = o + 1
	while j < count:
		var s: Dictionary = steps[j]
		var t: String = String(s.type)
		if t == "fall":
			if s.has("at") or (s.moves as Array).is_empty():
				return
			passes.append(j)
		elif t == "spawn":
			if passes.is_empty():
				return
			spawns.append(j)
		elif t == "squash":
			if not passes.is_empty():
				squashes.append(j)
		elif t == "clear" and ((s.cells as Array) == [slot] or (pick.x >= 0 and (s.cells as Array) == [pick])):
			pass   # the logic's clear of the Crane's own cell
		elif t == "clear" or t == "convert" or t == "shuffle" or t == "wave" or t == "special" or t == "sync":
			if passes.is_empty():
				return   # something else is cleared or made before the fall: leave it
			break
		else:
			for x in _columns_of(s):
				if not touched.has(x):
					touched.append(x)
			slot_top = mini(slot_top, _top_row_in(s, slot.x))
		j += 1
	if passes.is_empty():
		return
	# columns joined by slides
	var comp: Array[int] = [slot.x]
	if pick.x >= 0 and not comp.has(pick.x):
		comp.append(pick.x)
	var grew: bool = true
	while grew:
		grew = false
		for p in passes:
			for m in steps[p].moves:
				var a: int = (m["from"] as Vector2i).x
				var b: int = (m["to"] as Vector2i).x
				if a != b and (comp.has(a) != comp.has(b)):
					comp.append(a if not comp.has(a) else b)
					grew = true
	var straight_only: bool = false   # a joined column is touched by the landing: only the slot column falls early, and only the straight moves that are ready (see _straight_plan)
	for x in comp:
		if touched.has(x):
			if touched.has(slot.x) and slot_top <= slot.y:   # a landing below the slot (a larger row) does not stop the pieces above it
				return
			straight_only = true
	if straight_only:
		comp = [slot.x]
	var plan: Dictionary = _straight_plan(steps, passes, spawns, slot) if straight_only else {}
	var fills_slot: bool = false
	for p in passes:
		for m in steps[p].moves:
			if (m["to"] as Vector2i) == slot or (pick.x >= 0 and (m["to"] as Vector2i) == pick):
				fills_slot = true
	if not fills_slot:
		return
	var made: Array[Dictionary] = []
	var first_new: int = steps.size()
	var early_landed: Array[Vector2i] = []
	for p in passes:
		var fall: Dictionary = steps[p]
		var early_moves: Array = []
		var late_moves: Array = []
		for n in range((fall.moves as Array).size()):
			var m: Dictionary = fall.moves[n]
			if (comp.has((m["from"] as Vector2i).x) if not straight_only else (plan.moves.get(p, []) as Array).has(n)):
				early_moves.append(m.duplicate())
			else:
				late_moves.append(m)
		if early_moves.is_empty():
			continue
		var fe: Dictionary = fall.duplicate(true)
		fe["moves"] = early_moves
		_make_early(fe, o if made.is_empty() else first_new)
		fe["move_delays"] = {}
		fe["column_delays"] = {}
		fe["staggered"] = false
		var ft: float = float(fall.get("fall_time", AnimationSteps.FALL_BASE))
		fe["duration"] = ft
		fe["base_duration"] = ft
		made.append(fe)
		for m in early_moves:
			if not early_landed.has(m["to"] as Vector2i):
				early_landed.append(m["to"])
		for m in early_moves:
			early_landed.erase(m["from"] as Vector2i)
		fall["moves"] = late_moves
		fall["move_delays"] = {}
		fall["column_delays"] = {}
		if late_moves.is_empty():
			fall["duration"] = 0.0
			fall["base_duration"] = 0.0
			fall["blocks"] = false
			fall["lead"] = 0.0
	for sp in spawns:
		var s2: Dictionary = steps[sp]
		var keep: Array = []
		var take: Array = []
		for p2 in s2.pieces:
			if (comp.has((p2.cell as Vector2i).x) if not straight_only else (plan.spawns.get(sp, []) as Array).has(p2.cell)):
				take.append(p2.duplicate(true))
			else:
				keep.append(p2)
		if take.is_empty():
			continue
		var se: Dictionary = s2.duplicate(true)
		se["pieces"] = take
		_make_early(se, first_new)
		var cd: Dictionary = {}
		for p3 in take:
			cd[p3.cell] = 0.0
			early_landed.append(p3.cell)
		se["cell_delays"] = cd
		se["column_delays"] = {}
		se["staggered"] = false
		made.append(se)
		var old_cd: Dictionary = s2.get("cell_delays", {})
		for p3 in take:
			old_cd.erase(p3.cell)
		s2["pieces"] = keep
		s2["cell_delays"] = old_cd
		s2["column_delays"] = {}
	for q in squashes:
		var s3: Dictionary = steps[q]
		var q_keep: Array = []
		var q_take: Array = []
		for c in s3.cells:
			if (comp.has((c as Vector2i).x) if not straight_only else (plan.squash as Array).has(c)):
				q_take.append(c)
			else:
				q_keep.append(c)
		if q_take.is_empty():
			continue
		var qe: Dictionary = s3.duplicate(true)
		qe["cells"] = q_take
		_make_early(qe, first_new)
		qe["squash_early"] = true
		s3["cells"] = q_keep
		made.append(qe)
	if made.is_empty():
		return
	if not (made[0].type == "fall"):
		return
	for e in made:
		steps.append(e)


## After `apply`: an early squash starts when the early stage has landed.
static func finish_slots(steps: Array[Dictionary]) -> void:
	for s in steps:
		if bool(s.get("squash_early", false)):
			var anchor: int = int(s.with)
			s["offset"] = float(steps[anchor].get("duration", 0.0))


## Columns a step touches (its cell, from, to, cells and rect).
static func _columns_of(s: Dictionary) -> Array[int]:
	var out: Array[int] = []
	if String(s.type) == "wait" or String(s.type) == "pop_span":
		return out
	for key in ["cell", "from", "to"]:
		if s.has(key) and s[key] is Vector2i and (s[key] as Vector2i).x >= 0 and not out.has((s[key] as Vector2i).x):
			out.append((s[key] as Vector2i).x)
	if s.has("cells"):
		for c in s.cells:
			if c is Vector2i and not out.has((c as Vector2i).x):
				out.append((c as Vector2i).x)
	if s.has("rect") and s.rect is Rect2i:
		var r: Rect2i = s.rect
		for x in range(r.position.x, r.end.x):
			if not out.has(x):
				out.append(x)
	return out


static func _make_early(s: Dictionary, anchor: int) -> void:
	for key in ["with", "offset", "at", "depends_on", "cause_done", "hold", "hold_rule", "lead"]:
		s.erase(key)
	s["with"] = anchor
	s["offset"] = 0.0
	s["blocks"] = false
	s["lead"] = 0.0
	s["slot_early"] = true


## True when a step changes anything in column `x` (a clear, an effect cell, a hit, a landing, a flight).
static func _touches_column(s: Dictionary, x: int) -> bool:
	for key in ["cell", "from", "to"]:
		if s.has(key) and s[key] is Vector2i and (s[key] as Vector2i).x == x and (s[key] as Vector2i).x >= 0:
			return String(s.type) != "wait" and String(s.type) != "pop_span"
	if s.has("cells"):
		for c in s.cells:
			if c is Vector2i and (c as Vector2i).x == x:
				return true
	if s.has("rect") and s.rect is Rect2i:
		var r: Rect2i = s.rect
		return x >= r.position.x and x < r.end.x
	return false


## The fallback of `crane_slots` when the Crane's landing touches a joined column: only the slot's own column falls early, and only the moves that can already happen at take-off:
## a straight move whose piece is there (it started there, or an earlier early move put it there) into a cell that is empty (the slot, or a cell an early move left). A slide, a
## move into a cell a later step fills, or a move out of a cell a later step fills keeps its place after the landing. Returns {"moves": pass -> [move index], "spawns": spawn -> [cell],
## "squash": [cells whose last arrival is early]}.
static func _straight_plan(steps: Array[Dictionary], passes: Array[int], spawns: Array[int], slot: Vector2i) -> Dictionary:
	var order: Array[int] = []
	order.append_array(passes)
	order.append_array(spawns)
	order.sort()
	var state: Dictionary = {}   # cell -> "empty" | "here" (a piece stands there early) | "late" (a later step fills it); a cell not listed holds its own piece ("here")
	state[slot] = "empty"
	var out_moves: Dictionary = {}
	var out_spawns: Dictionary = {}
	var final_early: Dictionary = {}
	for j in order:
		var s: Dictionary = steps[j]
		if String(s.type) == "fall":
			var ms: Array = s.moves
			var picked: Array = []
			var changed: bool = true
			while changed:
				changed = false
				for n in range(ms.size()):
					if picked.has(n):
						continue
					var fr: Vector2i = ms[n]["from"]
					var to: Vector2i = ms[n]["to"]
					if fr.x == slot.x and to.x == slot.x and String(state.get(fr, "here")) == "here" and String(state.get(to, "here")) == "empty" and _path_clear(state, fr, to):
						picked.append(n)
						state[to] = "here"
						state[fr] = "empty"
						final_early[to] = true
						changed = true
			for n in range(ms.size()):
				if not picked.has(n):
					var to2: Vector2i = ms[n]["to"]
					if to2.x == slot.x:
						state[to2] = "late"
						final_early[to2] = false
			out_moves[j] = picked
		else:
			var cells: Array = []
			for p in s.pieces:
				var c: Vector2i = p.cell
				if c.x != slot.x:
					continue
				if String(state.get(c, "here")) == "empty":
					cells.append(c)
					state[c] = "here"
					final_early[c] = true
				else:
					state[c] = "late"
					final_early[c] = false
			out_spawns[j] = cells
	var sq: Array = []
	for c in final_early:
		if bool(final_early[c]):
			sq.append(c)
	return {"moves": out_moves, "spawns": out_spawns, "squash": sq}


## The smallest row of a cell `s` touches in column `x` (9999 when none).
static func _top_row_in(s: Dictionary, x: int) -> int:
	var top: int = 9999
	if String(s.type) == "wait" or String(s.type) == "pop_span":
		return top
	for key in ["cell", "from", "to"]:
		if s.has(key) and s[key] is Vector2i and (s[key] as Vector2i).x == x:
			top = mini(top, (s[key] as Vector2i).y)
	if s.has("cells"):
		for c in s.cells:
			if c is Vector2i and (c as Vector2i).x == x:
				top = mini(top, (c as Vector2i).y)
	if s.has("rect") and s.rect is Rect2i:
		var r: Rect2i = s.rect
		if x >= r.position.x and x < r.end.x:
			top = mini(top, r.position.y)
	return top


## True when every cell between a straight move's ends (same column) is empty in `state`, so the early piece falls through nothing.
static func _path_clear(state: Dictionary, fr: Vector2i, to: Vector2i) -> bool:
	for y in range(mini(fr.y, to.y) + 1, maxi(fr.y, to.y)):
		if String(state.get(Vector2i(fr.x, y), "here")) != "empty":
			return false
	return true



## The shortest wait (seconds, at most the blocker's vacate time) after which a piece that falls `d_follow` cells never comes closer than 0.77 cells to the piece `gap` cells
## in front of it that falls `d_lead` cells (both quad ease-in over `ft`, the lead having started `0` s earlier). Same column: the overlap is then at most 0.23 of a cell.
static func safe_wait(d_lead: float, d_follow: float, ft: float) -> float:
	var vac: float = vacate_time(Vector2(0.0, d_lead), ft)
	var k: int = 0
	while k <= 40:
		var delay: float = vac * float(k) / 40.0
		var ok: bool = true
		var s: int = 0
		while s <= 60 and ok:
			var t: float = ft * float(s) / 60.0 * 1.3
			var u_lead: float = clampf(t / ft, 0.0, 1.0)
			var u_follow: float = clampf((t - delay) / ft, 0.0, 1.0)
			var gap: float = 1.0 + d_lead * u_lead * u_lead - d_follow * u_follow * u_follow
			if gap < 0.77:
				ok = false
			s += 1
		if ok:
			return delay
		k += 1
	return vac


static var debug_print: bool = false
static var why_not: Array[String] = []   # why a stage kept the older structure (a probe reads it)


static func _no(reason: String) -> bool:
	why_not.append(reason)
	return false
