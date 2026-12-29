# Test helper for IR-169 (7) (27 Dec 2026, OQ-313 (j) option C EXTENDED): works out, from a built plan, when a set-off Rocket should fire. A set-off Rocket (it has a special_hop on its cell)
# fires at contact c + 0.12 s unless a BEAM PIECE has not landed by then: a piece whose fall ends in a cell of the Rocket's line (not the Rocket's own cell) and whose `fall` step is BEFORE the Rocket's
# rocket_fire step in the plan list (started or not). Then it fires at the latest such landing (within 1/60 s, never before). Also offers a seeded search for boards that produce each kind of case.
# Pure plan data, no scene. Check: used by tests/presentation/test_instant_chains_ir169.gd, test_chain_start_ir189.gd and test_acceptance_fuzz_ir232.gd.
extends RefCounted

const R3 := preload("res://tests/helpers/round3.gd")
const R8 := preload("res://tests/helpers/round8.gd")
const P := preload("res://tests/helpers/p2p4.gd")
const BB := preload("res://tests/helpers/board_builder.gd")
const HOP: float = 0.12
const EPS: float = 0.0005
const FRAME: float = 1.0 / 60.0

static var _plan_cache: Dictionary = {}


## Indexes of the rocket_fire steps that are set off (a special_hop sits on the same cell).
static func set_off(steps: Array) -> Array[int]:
	var st: Array[float] = R3.starts(steps)
	var out: Array[int] = []
	for i in R3.idx(steps, "fire", "rocket_fire"):
		var h: int = R8.step_at(steps, "special_bounce", "", steps[i].cell)
		if h >= 0 and st[i] >= st[h] + HOP - EPS:   # a hop that ends before the fire: a real set-off (a combo or a swap-made fire has no such gap)
			out.append(i)
	return out


## For the set-off Rocket fire step `fire_i` (pieces from P.falling_pieces, each with its `step` index, `to`, `start`, `land`):
## "c" (the latest hop start on the Rocket's cell), "base" (c + 0.12), "waiting" (BEAM pieces not landed at base: `to` in the line, not the Rocket's cell, fall step index below fire_i, land > base; started or not),
## "unstarted" (the part of waiting that starts after base), "landed" (beam pieces landed by base), "later" (pieces into the line that do not count: fall step after the fire, or starting at or within 1/60 s after the fire's start = the Rocket's own refill),
## "later_step" (later pieces whose fall step is after the fire and that start more than 1/60 s after the fire's start), "refill" (later pieces starting within [fire start, fire start + 1/60 s]),
## "outside" (pieces destined outside the line whose path crosses a line cell), "expected" (max(base, the waiting landings)), "start" (the fire step's start), "line" (cells).
static func analyze(steps: Array, fire_i: int) -> Dictionary:
	var st: Array[float] = R3.starts(steps)
	var s: Dictionary = steps[fire_i]
	var c: float = -INF   # the latest hop on the Rocket's cell that starts at or before its fire
	for j in range(steps.size()):
		if steps[j].type == "special_bounce" and steps[j].get("cell", Vector2i(-9, -9)) == s.cell and st[j] <= st[fire_i] + EPS:
			c = maxf(c, st[j])
	if c == -INF:
		c = st[fire_i] - HOP
	var base: float = c + HOP
	var line: Dictionary = {}
	for cell in s.get("cells", []):
		line[cell] = true
	var waiting: Array[Dictionary] = []
	var unstarted: Array[Dictionary] = []
	var landed: Array[Dictionary] = []
	var later: Array[Dictionary] = []
	var later_step: Array[Dictionary] = []
	var refill: Array[Dictionary] = []
	var outside: Array[Dictionary] = []
	var expected: float = base
	var fs: float = st[fire_i]
	for pc in P.falling_pieces(steps):
		if not line.has(pc.to):
			for pc_cell in pc.path:
				if line.has(pc_cell):
					outside.append(pc)
					break
			continue
		if pc.to == s.cell:
			if int(pc.step) > fire_i and float(pc.start) >= fs - EPS and float(pc.start) <= fs + FRAME + EPS:
				refill.append(pc)   # the Rocket's own cell refilled with the fire: never waited for
			continue
		var ps: float = float(pc.start)
		# own refill = a piece AFTER the fire in the list that starts with the fire; a piece BEFORE the fire in the list always counts as a beam piece, even if a too-early fire makes it start at or after the fire (that is the bug the tests catch)
		var own_refill: bool = int(pc.step) > fire_i and ps >= fs - EPS and ps <= fs + FRAME + EPS
		if int(pc.step) > fire_i:
			later.append(pc)
			if own_refill:
				refill.append(pc)
			else:
				later_step.append(pc)
		elif float(pc.land) > base + EPS:
			waiting.append(pc)
			if ps > base + EPS:
				unstarted.append(pc)
			expected = maxf(expected, float(pc.land))
		else:
			landed.append(pc)
	return {"c": c, "base": base, "waiting": waiting, "unstarted": unstarted, "landed": landed, "later": later, "later_step": later_step, "refill": refill, "outside": outside, "expected": expected, "start": fs, "line": line}


## True when `a` (from analyze) shows the Rocket fires at the right time: never before expected, and within 1/60 s after it.
static func fires_on_time(a: Dictionary) -> bool:
	if float(a.start) < float(a.expected) - EPS:
		return false
	return float(a.start) <= float(a.expected) + FRAME + EPS


## Candidate builds for the search: [{"label", "build", "move"}]. Firecracker + Rocket in its ring (many cells, both directions), a Crane in the ring, Rocket beam over a Rocket, and the seeded fuzz moves.
static func candidates() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var tap_fc: Callable = R3.tap_move(Vector2i(4, 4))
	for dx in range(-1, 2):
		for dy in range(-1, 2):
			if dx == 0 and dy == 0:
				continue
			for tok in ["Y-", "Y|"]:
				var cell: Array = [4 + dx, 4 + dy]
				out.append({"label": "RF(4,4) + %s at %s" % [tok, cell], "build": R3.builder({"RF": [[4, 4]], tok: [cell]}), "move": tap_fc})
				out.append({"label": "RF(4,4) + %s at %s + Crane(4,2)" % [tok, cell], "build": R3.builder({"RF": [[4, 4]], tok: [cell], "RC": [[4, 2]]}), "move": tap_fc})
	for rx in range(1, 8):
		for ry in [0, 2, 4, 6, 8]:
			for tok in ["Y-", "Y|"]:
				out.append({"label": "Rocket A(0,%d) beam + %s at (%d,%d)" % [ry, tok, rx, ry], "build": R3.builder({"R-": [[0, ry]], tok: [[rx, ry]]}), "move": R3.tap_move(Vector2i(0, ry))})
				out.append({"label": "Crane(4,4) + %s at (%d,%d)" % [tok, rx, ry], "build": R3.builder({"RC": [[4, 4]], tok: [[rx, ry]]}), "move": R3.tap_move(Vector2i(4, 4))})
	for sd in range(1, 801):
		var f: Dictionary = R8.fuzz_case(sd)
		out.append({"label": "fuzz seed %d" % sd, "build": f.build, "move": f.move})
	return out


## True when the analysis `a` has the case `kind` (the kinds overlap; every kind but "wait" requires that NO beam piece is unlanded at c + 0.12 s): "wait" (some beam piece unlanded at c + 0.12 s, started or not),
## "landed" (a piece into the line landed by c + 0.12 s), "later_step" (a piece into the line whose fall step is after the fire and that starts after the fire's start), "refill" (a piece after the fire in the list that starts
## with the fire into the line = the Rocket's own refill), "outside" (a piece destined outside the line crosses the line), "none" (nothing falls in or across the line).
static func has_kind(a: Dictionary, kind: String) -> bool:
	if kind == "wait":
		return not (a.waiting as Array).is_empty()
	if not (a.waiting as Array).is_empty():
		return false
	match kind:
		"landed":
			return not (a.landed as Array).is_empty()
		"later_step":
			return not (a.later_step as Array).is_empty()
		"refill":
			return not (a.refill as Array).is_empty()
		"outside":
			return not (a.outside as Array).is_empty()
		"none":
			return (a.later as Array).is_empty() and (a.landed as Array).is_empty() and (a.outside as Array).is_empty()
	return false


## The first candidate whose plan holds a set-off Rocket of class `kind` (see has_kind). `min_total` (> 0) also demands a plan at least that long; `filter(a, r) -> bool` (optional) narrows the case further.
## Returns {} or {"label", "build", "move", "r", "fire", "a"}. Plans are cached between calls.
static func find(kind: String, min_total: float = 0.0, filter: Callable = Callable()) -> Dictionary:
	for cand in candidates():
		var key: String = String(cand.label)
		if not _plan_cache.has(key):
			_plan_cache[key] = R3.play(cand.build, cand.move)
		var r: Dictionary = _plan_cache[key]
		if min_total > 0.0 and AnimationSteps.total_duration(r.steps) < min_total:
			continue
		for fi in set_off(r.steps):
			var a: Dictionary = analyze(r.steps, fi)
			if has_kind(a, kind) and (filter.is_null() or bool(filter.call(a, r))):
				return {"label": cand.label, "build": cand.build, "move": cand.move, "r": r, "fire": fi, "a": a}
	return {}
