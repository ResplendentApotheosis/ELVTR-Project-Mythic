# Picture-based empty-cell measure for IR-352 (30 Dec 2026): how long a playable cell shows NO live picture in PictureTimeline (a picture covers a cell when it overlaps it by more than 25 percent,
# IR-233; a hidden picture does not count; a special visible on its slot, a lifted Crane copy, a held converted special, a fragment, a drop item all count as filling it). Port of tools/timing/slow_scan2.gd.
# Exempt (closed list, IR-352 (5)): a lantern's float wait (the clock starts at the float's end, for the lantern's cell and the cell above it), the Orb + Orb whirl (the clock starts at the whirl's end), cells the logic leaves
# empty. The finale is not measured here (callers skip winning moves). Also: the frozen 153-move list and a cached replay of the bot's moves.
# Check: used by tests/presentation/test_picture_bare_gate_ir352.gd, test_slow_moves_regression_ir356.gd and the IR-353 to IR-355 tests.
extends RefCounted

const FP := preload("res://tests/helpers/fuzz_plan.gd")
const LIMIT: float = 0.50   # IR-352: this long or longer fails
const TARGET: float = 0.29
const SAMPLE: float = 0.01
const DIFF_PRINT: float = 0.10   # IR-352 (2): print both readings when they differ by more than this
const FROZEN_PATH: String = "res://tests/data/slow_moves_153_frozen.txt"
const BEFORE_PATH: String = "res://tests/data/plans_over_2_5s_before.txt"

static var _cache: Dictionary = {}


## True when a bare time fails the gate: the picture reading or the tracker reading reaches LIMIT (0.50 fails, 0.49 passes).
static func fails(picture_s: float, tracker_s: float = 0.0) -> bool:
	return picture_s >= LIMIT - 0.0005 or tracker_s >= LIMIT - 0.0005


## Lengths of the runs of `false` in `covered` (one flag per frame of `dt` seconds); an open run at the end counts when `count_open`.
static func runs_of_bare(covered: Array, dt: float, count_open: bool = true) -> Array[float]:
	var out: Array[float] = []
	var run: int = 0
	for c in covered:
		if bool(c):
			if run > 0:
				out.append(float(run) * dt)
			run = 0
		else:
			run += 1
	if run > 0 and count_open:
		out.append(float(run) * dt)
	return out


## Bare runs of every playable cell of one plan, after the exempt clocks. Returns
## {"worst": longest run (s), "cell": its cell, "from": its start, "runs": [{cell, from, len, raw}], "by_cell": {cell: longest}, "diffs": Array[String] (cells where the tracker's reading differs by more than 0.1 s)}.
## `tracker` = FP.measure(...).by_cell ({} to skip the comparison).
static func measure(steps: Array[Dictionary], before: Dictionary, after: Dictionary, tracker: Dictionary = {}) -> Dictionary:
	var starts: Array[float] = AnimationSteps.start_times(steps)
	var total: float = AnimationSteps.total_duration(steps)
	var float_end: Dictionary = {}   # lantern cell -> end of its float
	var whirl_end: Array[float] = []
	for i in range(steps.size()):
		var s: Dictionary = steps[i]
		if String(s.type) == "light_up" and String(s.get("id", "")) == "OB08" and s.has("float"):
			var fl: Dictionary = s.float
			float_end[s.cell] = starts[i] + float(fl.start) + float(fl.duration)
		if String(s.get("hold_rule", "")) == "IR-332":
			whirl_end.append(starts[i] + float(s.get("duration", 0.0)))
	var open: Dictionary = {}   # cell -> run start
	var runs: Array[Dictionary] = []
	var t: float = 0.0
	while t <= total + 0.0001:
		var covered: Dictionary = {}
		for pic in PictureTimeline.all_pictures_at(steps, t, before):
			if bool(pic.get("hidden", false)):
				continue
			var xy: Vector2 = pic.cell
			var sc: float = float(pic.get("scale", 1.0))
			for cx in range(int(floor(xy.x - 0.5 - sc * 0.5)) , int(ceil(xy.x + 0.5 + sc * 0.5)) + 1):
				for cy in range(int(floor(xy.y - 0.5 - sc * 0.5)), int(ceil(xy.y + 0.5 + sc * 0.5)) + 1):
					if FP.overlap_scaled(xy, sc, Vector2i(cx, cy)) > FP.OVERLAP_LIMIT:
						covered[Vector2i(cx, cy)] = true
		for c in before:
			if not after.has(c):
				continue   # IR-352 (4): a cell the logic leaves empty is not measured
			if covered.has(c):
				if open.has(c):
					runs.append({"cell": c, "from": float(open[c]), "end": t})
					open.erase(c)
			elif not open.has(c):
				open[c] = t
		t += SAMPLE
	for c in open:   # a run still open at the plan's end: the board shows nothing where the logic has a piece
		runs.append({"cell": c, "from": float(open[c]), "end": total + SAMPLE})
	var worst: float = 0.0
	var worst_cell: Vector2i = Vector2i(-1, -1)
	var worst_from: float = 0.0
	var by_cell: Dictionary = {}
	for r in runs:
		var c2: Vector2i = r.cell
		var clock0: float = float(r.from)
		for fc in float_end:
			if fc == c2 or (fc.x == c2.x and fc.y - 1 == c2.y):
				if float(r.from) < float(float_end[fc]):
					clock0 = maxf(clock0, float(float_end[fc]))
		for we in whirl_end:
			if float(r.from) < we:
				clock0 = maxf(clock0, we)
		r["raw"] = float(r.end) - float(r.from)
		r["len"] = maxf(0.0, float(r.end) - clock0)
		r["from"] = clock0
		by_cell[c2] = maxf(float(by_cell.get(c2, 0.0)), float(r.len))
		if float(r.len) > worst:
			worst = float(r.len)
			worst_cell = c2
			worst_from = clock0
	var diffs: Array[String] = []
	for c3 in by_cell:
		if tracker.has(c3) or not tracker.is_empty():
			var tr: float = float(tracker.get(c3, 0.0))
			if absf(float(by_cell[c3]) - tr) > DIFF_PRINT and (float(by_cell[c3]) >= TARGET or tr >= TARGET):
				diffs.append("cell %s: pictures %.2f s, tracker %.2f s" % [str(c3), float(by_cell[c3]), tr])
	return {"worst": worst, "cell": worst_cell, "from": worst_from, "runs": runs, "by_cell": by_cell, "diffs": diffs, "total": total}


## Bare time of one cell in a measure result (0 when none).
static func bare_of(m: Dictionary, cell: Vector2i) -> float:
	return float((m.by_cell as Dictionary).get(cell, 0.0))


## The bot's moves of `level`/`seed_value` up to `upto` (cached; the longest run asked for so far is kept). Same as FP.run.
static func replay(level: int, seed_value: int, upto: int) -> Array[Dictionary]:
	var key: String = "%d_%d" % [level, seed_value]
	if _cache.has(key) and int(_cache[key].upto) >= upto:
		return _cache[key].moves
	var moves: Array[Dictionary] = FP.run(level, seed_value, upto)
	_cache[key] = {"upto": upto, "moves": moves}
	return moves


## One move of the bot's run, or {} when the run ends sooner.
static func move_of(level: int, seed_value: int, n: int) -> Dictionary:
	for m in replay(level, seed_value, n):
		if int(m.move) == n:
			return m
	return {}


## Picture measure of a played move (m = one element of FP.run), cached on the dictionary under "pb".
static func of_move(m: Dictionary) -> Dictionary:
	if not m.has("pb"):
		m["pb"] = measure(m.steps, m.before, BoardSnapshot.piece_grid(m.after_board), (m.m as Dictionary).get("by_cell", {}))
	return m.pb


## The frozen list: [{"level", "seed", "move", "cell": Vector2i, "bare_s", "t_from", "plan_s", "row8_s", "cause"}]. Empty when the file is missing.
static func frozen() -> Array[Dictionary]:
	return _read_rows(FROZEN_PATH, 10)


## Plans over 2.5 s per level before the fixes: {level: count}.
static func before_counts() -> Dictionary:
	var out: Dictionary = {}
	for r in _read_rows(BEFORE_PATH, 2):
		out[int(r.level)] = int(r.seed)   # column 2 is read into "seed"
	return out


static func _read_rows(path: String, cols: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not FileAccess.file_exists(path):
		return out
	for line in FileAccess.get_file_as_string(path).split("\n"):
		var l: String = String(line).strip_edges(false, true)
		if l == "" or l.begins_with("#"):
			continue
		var c: PackedStringArray = l.split("\t")
		if c.size() < cols:
			continue
		if cols == 2:
			out.append({"level": int(c[0]), "seed": int(c[1])})
		else:
			out.append({"level": int(c[0]), "seed": int(c[1]), "move": int(c[2]), "cell": Vector2i(int(c[3]), int(c[4])), "bare_s": float(c[5]), "t_from": float(c[6]), "plan_s": float(c[7]), "row8_s": float(c[8]), "cause": c[9]})
	return out


## "L9 seed 7 move 7"
static func tag(m: Dictionary) -> String:
	return "L%d seed %d move %d" % [int(m.level), int(m.seed), int(m.move)]
