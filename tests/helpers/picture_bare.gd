# Picture-based empty-cell measure for IR-352 / IR-367 (30 Dec 2026). Per frame (1/60 s) and per playable cell a cell is DRAWN when a live picture (non-hidden, not on the fade layer) OR a HELD picture
# (PictureTimeline.held_pictures_at, alpha >= 0.50, kinds lantern|obstacle|fading|special_slot|crane_slot|floor) covers more than 25 percent of it (FP.overlap_scaled, unchanged). `bare` = time not drawn;
# `live_bare` = time without a live picture (the old IR-233 reading, printed with the 0.29 s target). Fails: a bare run of 0.50 s or more (always, never lifted by an exemption) or more than 2 frames
# (the unnamed 1 to 2 frame allowance is the measuring step; flip STRICT_UNNAMED once rules-keeper settles IR-367 (5) against test 13). The ONLY exemption list is EXEMPTIONS (IR-367 (5a), closed).
# crane_lift_frame (owner conditions): 1 frame at most, only the Crane's own slot at its take-off start (within 1 frame), cells above/below it must stay drawn (any bare frame fails), no spread.
# Not measured: the Orb + Orb whirl, the blast until its refill starts (then every blast cell: 0.50 s only, no 2-frame rule, no exemption), the finale (callers skip winning moves), dead cells (held floor).
# Also: the frozen 153-move list and a cached replay of the bot's moves. Check: used by test_picture_bare_gate_ir352, test_slow_moves_regression_ir356, test_bare_rules_ir367 and the IR-353 to IR-355 tests.
extends RefCounted

const FP := preload("res://tests/helpers/fuzz_plan.gd")
const LIMIT: float = 0.50   # IR-352: this long or longer fails
const TARGET: float = 0.29
const FRAME: float = 1.0 / 60.0
const SAMPLE: float = FRAME
const MAX_FRAMES: int = 29   # CHANGED 1 Jan 2027 (IR-382 (4)): the 2-frame fail of IR-367 (5) no longer applies; only the 0.50 s limit (judge) fails a non-rule bare run
const STRICT_UNNAMED: bool = false   # true = ANY bare frame without a listed name fails (IR-367 test 13 read literally); QUESTION to rules-keeper, see API_CONTRACT_d.md
const ALPHA_FLOOR: float = 0.50   # IR-367 (2): the held-picture floor
const DIFF_PRINT: float = 0.10   # IR-352 (2): print both readings when they differ by more than this
const FROZEN_PATH: String = "res://tests/data/slow_moves_153_frozen.txt"
const BEFORE_PATH: String = "res://tests/data/plans_over_2_5s_before.txt"
const PT_PATH: String = "res://src/presentation/picture_timeline.gd"
const HELD_KINDS: Array[String] = ["lantern", "obstacle", "fading", "special_slot", "crane_slot", "floor"]
const CLASSES: Array[String] = ["lantern", "crane_clears_first", "slide_only", "setoff_step", "crane_flight", "special_fire", "other_visible", "hang"]
## IR-367 (5a): the CLOSED named-exemption list. An entry never lifts the 0.50 s limit. Adding one needs an owner OK (CHANGELOG + spec); a test counts the entries.
const EXEMPTIONS: Array[Dictionary] = [
	{"name": "crane_lift_frame", "cell": "the Crane's slot at take-off", "frames": 1, "reason": "the lifted copy has left and the column above is not yet drawn there (IR-353 (1))"},
]

static var _cache: Dictionary = {}
static var _api: int = -1


## True when PictureTimeline.held_pictures_at exists (the engineer's new API, API_CONTRACT_d.md).
static func held_api() -> bool:
	if _api < 0:
		_api = 0
		var s: GDScript = load(PT_PATH)
		for m in s.get_script_method_list():
			if String(m.name) == "held_pictures_at":
				_api = 1
	return _api == 1


## Held pictures at time t: [{cell: Vector2i, class: String, alpha: float, kind: String}] ([] while the API is missing).
static func held_at(steps: Array, t: float, before: Dictionary) -> Array:
	if not held_api():
		return []
	var s: GDScript = load(PT_PATH)
	return s.call("held_pictures_at", steps, t, before)


## The first frame (s) in which a filling piece starts to move after the Orb + Orb blast; -1.0 when the plan has no blast. Uses PictureTimeline.blast_refill_start when it exists, else the first
## `spawn` or `fall` step that starts at or after the `orb_blast` step.
static func refill_start(steps: Array) -> float:
	var s: GDScript = load(PT_PATH)
	for m in s.get_script_method_list():
		if String(m.name) == "blast_refill_start":
			return float(s.call("blast_refill_start", steps))
	var starts: Array[float] = AnimationSteps.start_times(steps)
	var bi: int = -1
	for i in range(steps.size()):
		if String(steps[i].type) == "orb_blast":
			bi = i
			break
	if bi < 0:
		return -1.0
	for i in range(bi, steps.size()):
		if (String(steps[i].type) == "spawn" or String(steps[i].type) == "fall") and starts[i] >= starts[bi] - 0.0001:
			return starts[i]
	return starts[bi] + float(steps[bi].get("duration", 0.0))


## True when a held picture of this alpha counts as drawn (IR-367 (2): 0.50 or more).
static func counts_as_drawn(alpha: float) -> bool:
	return alpha >= ALPHA_FLOOR - 0.0001


## One bare run judged. `frames` = bare frames, `exemption` = a name of EXEMPTIONS ("" for none), `blast` = a blast cell after the refill start.
## Returns {fails: bool, why: String}. The 0.50 s limit is never lifted; a blast cell has only that limit; an exemption has its own frame cap.
static func judge(frames: int, exemption: String = "", blast: bool = false) -> Dictionary:
	if float(frames) * FRAME >= LIMIT - 0.0005:
		return {"fails": true, "why": "limit"}
	if blast:
		return {"fails": false, "why": ""}
	if exemption != "":
		for e in EXEMPTIONS:
			if String(e.name) == exemption:
				return {"fails": frames > int(e.frames), "why": "exemption_too_long" if frames > int(e.frames) else ""}
		return {"fails": true, "why": "unknown_exemption"}
	if frames > MAX_FRAMES:
		return {"fails": true, "why": "two_frames"}
	if STRICT_UNNAMED and frames >= 1:
		return {"fails": true, "why": "unnamed_frame"}
	return {"fails": false, "why": ""}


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


## Cells drawn at time t: {"live": {cell: true}, "held": {cell: kind}, "all": {cell: true}} (held only at alpha >= ALPHA_FLOOR and over 25 percent of the cell).
static func drawn_at(steps: Array, t: float, before: Dictionary) -> Dictionary:
	var live: Dictionary = {}
	var held: Dictionary = {}
	for pic in PictureTimeline.all_pictures_at(steps, t, before):
		if bool(pic.get("hidden", false)) or bool(pic.get("on_fade_layer", false)) or String(pic.get("layer", "")) == "fading":
			continue
		var xy: Vector2 = pic.cell
		var sc: float = float(pic.get("scale", 1.0))
		for cx in range(int(floor(xy.x - 0.5 - sc * 0.5)), int(ceil(xy.x + 0.5 + sc * 0.5)) + 1):
			for cy in range(int(floor(xy.y - 0.5 - sc * 0.5)), int(ceil(xy.y + 0.5 + sc * 0.5)) + 1):
				if FP.overlap_scaled(xy, sc, Vector2i(cx, cy)) > FP.OVERLAP_LIMIT:
					live[Vector2i(cx, cy)] = true
	for h in held_at(steps, t, before):
		if not counts_as_drawn(float(h.get("alpha", 1.0))):
			continue
		var pos: Vector2 = Vector2(h.get("pos", Vector2(h.cell)))
		if FP.overlap_scaled(pos, float(h.get("scale", 1.0)), h.cell) > FP.OVERLAP_LIMIT:
			held[h.cell] = String(h.kind)
	var all: Dictionary = live.duplicate()
	for c in held:
		all[c] = true
	return {"live": live, "held": held, "all": all}


## Bare runs of every playable cell of one plan. Returns
## {"worst": longest bare run (s), "cell", "from", "runs": [{cell, from, end, frames, len, raw, live_len, kinds, exempt, blast, fails, why}], "by_cell": {cell: longest bare s}, "live_by_cell": {cell: longest live_bare s},
##  "held_by_cell": {cell: Array of held kinds seen while the cell had no live picture}, "exempted": [{name, cell, frames, t}], "floors": [cells shown as held floor], "fails": bool, "diffs", "total", "refill_start"}.
## `tracker` = FP.measure(...).by_cell ({} to skip the comparison; the tracker is the old live reading, printed only).
## `voids` (IR-372, 31 Dec 2026): non-playable cells; they are never measured, never a bare run, never a floor (a void is not a dead cell, IR-367 (7)). The grids hold no piece on a void, so the default [] gives the same answer.
static func measure(steps: Array[Dictionary], before: Dictionary, after: Dictionary, tracker: Dictionary = {}, voids: Array = []) -> Dictionary:
	var starts: Array[float] = AnimationSteps.start_times(steps)
	var total: float = AnimationSteps.total_duration(steps)
	var rs: float = refill_start(steps)
	var skip_from: float = INF   # the whirl and the blast up to the refill start are not measured (IR-367 (6))
	var skip_to: float = -1.0
	var takeoffs: Array[Dictionary] = []
	for i in range(steps.size()):
		var s: Dictionary = steps[i]
		if String(s.get("hold_rule", "")) == "IR-332":
			skip_from = minf(skip_from, starts[i])
			skip_to = maxf(skip_to, starts[i] + float(s.get("duration", 0.0)))
		if String(s.type) == "fire" and String(s.get("name", "")) == "crane_takeoff":
			takeoffs.append({"cell": s.get("from", s.get("cell", Vector2i(-1, -1))), "t": starts[i]})
	if rs >= 0.0:
		skip_to = maxf(skip_to, rs - 0.0001)
	# The cells measured: every cell with a piece before AND after (IR-352 (4): a cell the logic leaves empty for good is not measured, it shows its floor, IR-367 (7)), plus every cell that had NO piece
	# before but has one after because an obstacle, lantern or locked piece was on it (IR-367 (2b), (2c)): its clock starts at the first step that hits it (hit, obstacle_cleared, light_up).
	var cells: Dictionary = {}
	for c in before:
		if after.has(c):
			cells[c] = 0.0
	for c in after:
		if cells.has(c) or before.has(c):
			continue
		var first: float = INF
		for i in range(steps.size()):
			var s: Dictionary = steps[i]
			if ["hit", "obstacle_cleared", "light_up"].has(String(s.type)) and (s.get("cell", Vector2i(-9, -9)) == c or (s.get("cells", []) as Array).has(c)):
				first = minf(first, starts[i])
		if first < INF:
			cells[c] = first
	for v in voids:
		cells.erase(v)
	var bare_open: Dictionary = {}   # cell -> {from_i, blast, floor kinds}
	var live_open: Dictionary = {}   # cell -> {from_i, kinds: {}}
	var runs: Array[Dictionary] = []
	var live_runs: Array[Dictionary] = []
	var floors: Dictionary = {}
	var n: int = int(ceil(total / FRAME)) + 1
	for i in range(n + 1):
		var t: float = float(i) * FRAME
		var measured: bool = not (t >= skip_from - 0.0001 and t < skip_to + 0.0001)
		if not measured:
			for c in bare_open.keys():
				runs.append(_close_run(c, bare_open[c], i, live_open, takeoffs))
			bare_open.clear()
			for c in live_open.keys():
				live_runs.append(_close_live(c, live_open[c], i))
			live_open.clear()
			continue
		var d: Dictionary = drawn_at(steps, t, before)
		for c in cells:
			if t < float(cells[c]) - 0.0001:
				continue   # an obstacle cell (no piece before the move) is drawn by its obstacle until the step that hits it starts
			if d.live.has(c):
				if live_open.has(c):
					live_runs.append(_close_live(c, live_open[c], i))
					live_open.erase(c)
			else:
				if not live_open.has(c):
					live_open[c] = {"from_i": i, "kinds": {}}
				if d.held.has(c):
					live_open[c].kinds[String(d.held[c])] = true
			if d.all.has(c):
				if bare_open.has(c):
					runs.append(_close_run(c, bare_open[c], i, live_open, takeoffs))
					bare_open.erase(c)
			elif not bare_open.has(c):
				bare_open[c] = {"from_i": i, "blast": rs >= 0.0 and t >= rs - 0.0001}
		for h in held_at(steps, t, before):
			if String(h.kind) == "floor" and not voids.has(h.cell):
				floors[h.cell] = true
	for c in bare_open.keys():
		runs.append(_close_run(c, bare_open[c], n + 1, live_open, takeoffs))
	for c in live_open.keys():
		live_runs.append(_close_live(c, live_open[c], n + 1))
	var worst: float = 0.0
	var worst_cell: Vector2i = Vector2i(-1, -1)
	var worst_from: float = 0.0
	var by_cell: Dictionary = {}
	var live_by_cell: Dictionary = {}
	var held_by_cell: Dictionary = {}
	var exempted: Array[Dictionary] = []
	var any_fail: bool = false
	for r in runs:
		var c2: Vector2i = r.cell
		var j: Dictionary = judge(int(r.frames), String(r.exempt), bool(r.blast))
		r["fails"] = bool(j.fails)
		r["why"] = String(j.why)
		if bool(r.get("neighbour", false)):
			r["fails"] = true   # a bare frame beside the Crane's slot at take-off always fails
			r["why"] = "crane_neighbour_bare"
			j = {"fails": true, "why": "crane_neighbour_bare"}
		any_fail = any_fail or bool(j.fails)
		if String(r.exempt) != "":
			exempted.append({"name": r.exempt, "cell": c2, "frames": r.frames, "t": r.from})
		by_cell[c2] = maxf(float(by_cell.get(c2, 0.0)), float(r.len))
		if float(r.len) > worst:
			worst = float(r.len)
			worst_cell = c2
			worst_from = float(r.from)
	for lr in live_runs:
		var c3: Vector2i = lr.cell
		if float(lr.len) > float(live_by_cell.get(c3, 0.0)):
			live_by_cell[c3] = float(lr.len)
			held_by_cell[c3] = (lr.kinds as Dictionary).keys()
	var diffs: Array[String] = []
	for c4 in live_by_cell:
		if tracker.has(c4) or not tracker.is_empty():
			var tr: float = float(tracker.get(c4, 0.0))
			if absf(float(live_by_cell[c4]) - tr) > DIFF_PRINT and (float(live_by_cell[c4]) >= TARGET or tr >= TARGET):
				diffs.append("cell %s: live pictures %.2f s, tracker %.2f s" % [str(c4), float(live_by_cell[c4]), tr])
	return {"worst": worst, "cell": worst_cell, "from": worst_from, "runs": runs, "by_cell": by_cell, "live_by_cell": live_by_cell, "held_by_cell": held_by_cell, "exempted": exempted,
		"floors": floors.keys(), "fails": any_fail, "diffs": diffs, "total": total, "refill_start": rs}


static func _close_run(c: Vector2i, o: Dictionary, end_i: int, live_open: Dictionary, takeoffs: Array[Dictionary]) -> Dictionary:
	var frames: int = end_i - int(o.from_i)
	var from_t: float = float(o.from_i) * FRAME
	var cr: Dictionary = crane_match(c, from_t, frames, takeoffs)
	return {"cell": c, "from": from_t, "end": float(end_i) * FRAME, "frames": frames, "len": float(frames) * FRAME, "raw": float(frames) * FRAME, "exempt": "crane_lift_frame" if cr.kind == "slot" else "",
		"neighbour": cr.kind == "neighbour", "blast": bool(o.blast), "fails": false, "why": ""}


## IR-367 (5a) crane_lift_frame, owner conditions (30 Dec 2026). Returns {kind: "slot" | "neighbour" | ""}.
## "slot": the run starts within 1 frame of a Crane take-off on that Crane's OWN slot cell (any length: judge() fails it when over 1 frame). No spread: nothing else is exempt.
## "neighbour": a run on the cell directly above or below the slot in its column that overlaps the take-off frames; those cells must stay drawn, so ANY bare frame there fails.
static func crane_match(c: Vector2i, from_t: float, frames: int, takeoffs: Array[Dictionary]) -> Dictionary:
	for tk in takeoffs:
		var tc: Vector2i = tk.cell
		var t0: float = float(tk.t)
		if tc == c and absf(from_t - t0) <= FRAME + 0.0001:
			return {"kind": "slot"}
		if c.x == tc.x and absi(c.y - tc.y) == 1 and from_t <= t0 + 2.0 * FRAME + 0.0001 and from_t + float(frames) * FRAME >= t0 - FRAME + 0.0001:
			return {"kind": "neighbour"}
	return {"kind": ""}


## Per-level report data from a list of measure results: {"count": crane_lift_frame runs, "bug_rows": [{cell, t, frames}]}. A take-off bare over 1 frame, or a bare neighbour, is a BUG row (the gate fails it).
static func crane_lift_summary(measures: Array) -> Dictionary:
	var count: int = 0
	var bugs: Array[Dictionary] = []
	for m in measures:
		for r in (m.runs as Array):
			if String(r.exempt) == "crane_lift_frame":
				if int(r.frames) > 1:
					bugs.append({"cell": r.cell, "t": r.from, "frames": r.frames})
				else:
					count += 1
			elif bool(r.get("neighbour", false)):
				bugs.append({"cell": r.cell, "t": r.from, "frames": r.frames})
	return {"count": count, "bug_rows": bugs}


static func _close_live(c: Vector2i, o: Dictionary, end_i: int) -> Dictionary:
	return {"cell": c, "from": float(o.from_i) * FRAME, "len": float(end_i - int(o.from_i)) * FRAME, "kinds": o.kinds}


## True when any bare run of a measure result fails (IR-367 (5)).
static func fails_move(m: Dictionary) -> bool:
	return bool(m.fails)


## The failing bare runs of a measure result: [{cell, from, frames, len, why}].
static func failing_runs(m: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for r in m.runs:
		if bool(r.fails):
			out.append(r)
	return out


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
