# Test helper for IR-169 (7) (27 Dec 2026, OQ-313 (j) option C): works out, from a built plan, when a set-off Rocket should fire. A set-off Rocket (it has a special_hop on its cell)
# fires at contact + 0.12 s unless a piece whose destination lies in its line is falling at that moment (fall started at or before it, landing after it); then at the last such landing.
# Also offers a seeded search for boards that produce each kind of case. Pure plan data, no scene. Check: used by tests/presentation/test_instant_chains_ir169.gd and test_acceptance_fuzz_ir232.gd.
extends RefCounted

const R3 := preload("res://tests/helpers/round3.gd")
const R8 := preload("res://tests/helpers/round8.gd")
const P := preload("res://tests/helpers/p2p4.gd")
const BB := preload("res://tests/helpers/board_builder.gd")
const HOP: float = 0.12
const EPS: float = 0.0005
const FRAME: float = 1.0 / 60.0


## Indexes of the rocket_fire steps that are set off (a special_hop sits on the same cell).
static func set_off(steps: Array) -> Array[int]:
	var st: Array[float] = R3.starts(steps)
	var out: Array[int] = []
	for i in R3.idx(steps, "fire", "rocket_fire"):
		var h: int = R8.step_at(steps, "special_hop", "", steps[i].cell)
		if h >= 0 and st[i] >= st[h] + HOP - EPS:   # a hop that ends before the fire: a real set-off (a combo or a swap-made fire has no such gap)
			out.append(i)
	return out


## For the set-off Rocket fire step `fire_i`: {"c", "base" (c + 0.12), "waiting" (pieces started, not landed at base, destined into the line), "landed" (pieces destined into the line that landed by base),
## "later" (pieces into the line that start after base), "expected" (base, or the latest landing of the waiting ones), "start" (the fire step's start), "line" (cells)}.
static func analyze(steps: Array, fire_i: int) -> Dictionary:
	var st: Array[float] = R3.starts(steps)
	var s: Dictionary = steps[fire_i]
	var c: float = -INF   # the latest hop on the Rocket's cell that starts at or before its fire
	for j in range(steps.size()):
		if steps[j].type == "special_hop" and steps[j].get("cell", Vector2i(-9, -9)) == s.cell and st[j] <= st[fire_i] + EPS:
			c = maxf(c, st[j])
	if c == -INF:
		c = st[fire_i] - HOP
	var base: float = c + HOP
	var line: Dictionary = {}
	for cell in s.get("cells", []):
		line[cell] = true
	var waiting: Array[Dictionary] = []
	var landed: Array[Dictionary] = []
	var later: Array[Dictionary] = []
	var expected: float = base
	for pc in P.falling_pieces(steps):
		if not line.has(pc.to) or pc.to == s.cell:
			continue
		if float(pc.start) > base + EPS:
			later.append(pc)
		elif float(pc.land) > base + EPS:
			waiting.append(pc)
			expected = maxf(expected, float(pc.land))
		else:
			landed.append(pc)
	return {"c": c, "base": base, "waiting": waiting, "landed": landed, "later": later, "expected": expected, "start": st[fire_i], "line": line}


## True when `a` (from analyze) shows the Rocket fires at the right time: never before expected; and when it waited, within 1/60 s of it.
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


## The first candidate whose plan holds a set-off Rocket classified as `kind`: "wait" (some piece waiting), "landed" (a piece into the line already landed at c + 0.12, none waiting),
## "other" (no piece into the line started by c + 0.12 although some other piece falls, none landed), "none" (no piece falls into the line at all).
## `min_total` (> 0) also demands a plan at least that long; `filter(a, r) -> bool` (optional) narrows the case further. Returns {} or {"label", "build", "move", "r", "fire", "a"}.
static func find(kind: String, min_total: float = 0.0, filter: Callable = Callable()) -> Dictionary:
	for cand in candidates():
		var r: Dictionary = R3.play(cand.build, cand.move)
		if min_total > 0.0 and AnimationSteps.total_duration(r.steps) < min_total:
			continue
		for fi in set_off(r.steps):
			var a: Dictionary = analyze(r.steps, fi)
			var k: String
			if not (a.waiting as Array).is_empty():
				k = "wait"
			elif not (a.landed as Array).is_empty():
				k = "landed"
			elif not (a.later as Array).is_empty():
				k = "other"
			else:
				k = "none"
			if k == kind and (filter.is_null() or bool(filter.call(a, r))):
				return {"label": cand.label, "build": cand.build, "move": cand.move, "r": r, "fire": fi, "a": a}
	return {}
