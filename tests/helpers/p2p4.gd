# Test helper for the P2, P3 and P4 presentation rules (IR-222 to IR-230, 26 Dec 2026; tests/API_CONTRACT.md section 56): plan queries (pop start of a cell, empty windows, falling pieces),
# board builders for obstacles and hero boosters, and the booster plan step. Pure logic, no scene; a missing function fails ONE test with a clear message.
# Check: used by tests/presentation/test_obstacle_hits_ir222.gd, test_fade_layer_ir223.gd, test_fall_at_pop_ir224.gd, test_obstacle_fade_ir225.gd, test_booster_ir226.gd and test_booster_*_ir227..230.gd.
extends RefCounted

const R3 := preload("res://tests/helpers/round3.gd")
const PA := preload("res://tests/helpers/picture_api.gd")
const JM := preload("res://tests/helpers/juice_moves.gd")
const NA := preload("res://tests/helpers/new_api.gd")
const BB := preload("res://tests/helpers/board_builder.gd")
const FRAME: float = 1.0 / 60.0
const STEP: float = 1.0 / 480.0
const EPS: float = 0.0005
const ICON_DIR: String = "res://assets/ui/"
const ICONS: Dictionary = {"hoof_tap": "booster_hoof_tap", "tail_slam": "booster_tail_slam", "peach_toss": "booster_peach_toss", "feather_fan": "booster_feather_fan"}
const FRAME_KEYS: Dictionary = {"hoof_tap": "hoof", "tail_slam": "tail", "peach_toss": "peach", "feather_fan": "fan"}
const SHOWN_STEPS: Array[String] = ["hit", "obstacle_cleared", "debris", "pop_span", "wait", "sync"]   # steps that move nothing on their own (IR-222 (4))


# ---------------------------------------------------------------- moves

static func tail_move(c: Vector2i) -> Callable:
	return func(bd: BoardModel) -> Array[BoardEvent]: return BoosterService.tail_slam(bd, c)


static func peach_move(c: Vector2i, line: String) -> Callable:
	return func(bd: BoardModel) -> Array[BoardEvent]: return BoosterService.peach_toss(bd, c, line)


static func fan_move() -> Callable:
	return func(bd: BoardModel) -> Array[BoardEvent]: return BoosterService.feather_fan(bd)


## The move of a booster by name: hoof_tap and tail_slam on (cell), peach_toss on (cell) along `line`, feather_fan with no cell.
static func booster_move(name: String, cell: Vector2i = Vector2i(4, 4), line: String = "row") -> Callable:
	match name:
		"hoof_tap":
			return R3.hoof_move(cell)
		"tail_slam":
			return tail_move(cell)
		"peach_toss":
			return peach_move(cell, line)
	return fan_move()


# ---------------------------------------------------------------- boards

## 9x9 board with no match and many possible moves (4 colours in a diagonal pattern), seed 7, with a palette of 12 spread colours for refills.
## `extra` = {token: cells} placed on top (R3.board style tokens, e.g. {"Q": [[3, 3]]}).
static func patterned(extra: Dictionary = {}) -> BoardModel:
	var b: BoardModel = BoardModel.new(9, 9, 7)
	b.auto_shuffle = false
	var cols: Array = ["R", "Y", "B", "G"]
	for y in range(9):
		for x in range(9):
			b.set_piece(x, y, "plain", String(cols[(x + 2 * y) % 4]))
	b.palette = BB.spread_palette()
	for tok in extra:
		BB.put(b, String(tok), extra[tok])
	return b


static func patterned_builder(extra: Dictionary = {}, setup: Callable = Callable()) -> Callable:
	return func() -> BoardModel:
		var b: BoardModel = patterned(extra)
		if setup.is_valid():
			setup.call(b)
		return b


## A plain 9x9 filler board (R3.board) with a row Rocket at (0,4) and goo (OB03, overlay) of `hp` on the cells x = 1..6 of row 4.
static func goo_row_builder(hp: int = 1) -> Callable:
	return func() -> BoardModel:
		var b: BoardModel = R3.board({"R-": [[0, 4]]})
		for x in range(1, 7):
			b.set_overlay(x, 4, "OB03", hp)
		return b


# ---------------------------------------------------------------- plan queries

## Every pop start of `cell` in the plan (a cascade clears a cell more than once): the clear step's start plus that cell's delay; a lifted special is taken off, not popped (IR-181); an Orb + Orb wave pops at `pop_delays`.
static func pop_starts(steps: Array, cell: Vector2i) -> Array[float]:
	var st: Array[float] = R3.starts(steps)
	var out: Array[float] = []
	for i in range(steps.size()):
		var ty: String = String(steps[i].type)
		if ty == "fire" and LEAVE_FIRES.has(String(steps[i].get("name", ""))) and _fire_cell(steps[i]) == cell and _was_lifted(steps, cell):
			out.append(_crane_landing(steps, st, i) if String(steps[i].name) == "crane_takeoff" and _converted(steps, cell) else st[i])   # OQ-311 A: the frame a converted special leaves; OQ-312 A: a converted Crane's slot is held until THAT Crane lands
			continue
		var cells: Array = steps[i].get("cells", [])
		var k: int = cells.find(cell)
		if k < 0:
			continue
		if ty == "wave":
			var wp: Array = steps[i].get("pop_delays", [])
			if wp.size() == cells.size():
				out.append(st[i] + float(wp[k]))
			continue
		if ty != "clear" or (steps[i].get("lifted", []) as Array).has(cell):
			continue
		var delays: Array = steps[i].get("delays", [])
		out.append(st[i] + (float(delays[k]) if delays.size() == cells.size() else 0.0))
	return out


## The first pop start of `cell` (INF when none).
static func pop_start(steps: Array, cell: Vector2i) -> float:
	var best: float = INF
	for p in pop_starts(steps, cell):
		best = minf(best, p)
	return best


## Steps of one type as [{"i": index, "s": step, "t": start}].
static func steps_of(steps: Array, type: String, id: String = "") -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var st: Array[float] = R3.starts(steps)
	for i in range(steps.size()):
		if String(steps[i].type) == type and (id == "" or String(steps[i].get("id", steps[i].get("name", ""))) == id):
			out.append({"i": i, "s": steps[i], "t": st[i]})
	return out


## The one booster step of the plan ({} when none).
static func booster_step(steps: Array) -> Dictionary:
	var list: Array[Dictionary] = steps_of(steps, "booster")
	if list.is_empty():
		return {}
	var s: Dictionary = (list[0].s as Dictionary).duplicate()
	s["_t"] = list[0].t
	s["_i"] = list[0].i
	return s


## Longest stretch (seconds) in which some hit or obstacle_cleared step plays and no other moving step does (IR-222 (4)). Debris, waits and pop spans do not count as moving.
static func only_hit_effects_stretch(steps: Array) -> float:
	var st: Array[float] = R3.starts(steps)
	var end: float = PA.plan_end(steps)
	var worst: float = 0.0
	var run: float = 0.0
	var t: float = 0.0
	while t <= end:
		var hit_on: bool = false
		var other_on: bool = false
		for i in range(steps.size()):
			var d: float = float(steps[i].get("duration", 0.0))
			if d <= 0.0 or t < st[i] or t >= st[i] + d:
				continue
			var ty: String = String(steps[i].type)
			if ty == "hit" or ty == "obstacle_cleared":
				hit_on = true
			elif not SHOWN_STEPS.has(ty):
				other_on = true
		if hit_on and not other_on:
			run += STEP
			worst = maxf(worst, run)
		else:
			run = 0.0
		t += STEP
	return worst


## Empty windows of the plan, counted from the START of the pop (IR-224 (3), owner decision OQ-308 (c), 26 Dec 2026):
## [{"cell", "r" (= the pop start p), "f" (the first time a live piece falls into or stands in the cell: the start of the first falling or spawning piece whose path holds the cell, not before p), "g" (the later of p and the pop start of the cleared cell below it)}].
## A dying picture does not fill the cell. A cell nothing falls into is not listed (IR-180 (4)).
static func windows(steps: Array, _before: Dictionary = {}) -> Array[Dictionary]:
	var st: Array[float] = R3.starts(steps)
	var pops: Array[Dictionary] = []
	for i in range(steps.size()):
		if String(steps[i].type) != "clear":
			continue
		var cells: Array = steps[i].get("cells", [])
		var delays: Array = steps[i].get("delays", [])
		for k in range(cells.size()):
			if (steps[i].get("lifted", []) as Array).has(cells[k]):
				continue
			pops.append({"cell": cells[k], "p": st[i] + (float(delays[k]) if delays.size() == cells.size() else 0.0)})
	for i in range(steps.size()):   # Jade Orb + Jade Orb: the wave pops each cell at pop_delays[k] (the landing of its ball)
		if String(steps[i].type) != "wave":
			continue
		var wc: Array = steps[i].get("cells", [])
		var wp: Array = steps[i].get("pop_delays", [])
		for k in range(wc.size()):
			if wp.size() == wc.size():
				pops.append({"cell": wc[k], "p": st[i] + float(wp[k])})   # `pop` is the pop's LENGTH (WAVE_POP), not an offset: the pop starts at pop_delays[k]
	var pieces: Array[Dictionary] = falling_pieces(steps)
	var out: Array[Dictionary] = []
	for pp in pops:
		var f: float = INF
		for pc in pieces:
			if (pc.path as Array).has(pp.cell) and float(pc.start) >= float(pp.p) - EPS:
				f = minf(f, float(pc.start))
		if f == INF:
			continue
		out.append({"cell": pp.cell, "r": float(pp.p), "f": f, "g": float(pp.p)})
	for w in out:
		var below: Vector2i = (w.cell as Vector2i) + Vector2i(0, 1)
		for o in out:
			if o.cell == below and float(o.r) > float(w.r) and float(o.r) < float(w.f):
				w["g"] = maxf(float(w.g), float(o.r))
	return out


## Longest empty time of the plan (seconds) over every window (pop-start measure).
static func longest_empty(steps: Array, before: Dictionary = {}) -> float:
	var worst: float = 0.0
	for w in windows(steps, before):
		worst = maxf(worst, float(w.f) - float(w.g))
	return worst


## Every piece that falls or spawns in the plan: [{"start", "path": Array[Vector2i] (cells it passes and ends in), "what"}] (start is absolute).
static func falling_pieces(steps: Array) -> Array[Dictionary]:
	var st: Array[float] = R3.starts(steps)
	var pieces: Array[Dictionary] = []
	for i in range(steps.size()):
		var s: Dictionary = steps[i]
		if s.type == "fall":
			var cd: Dictionary = s.get("column_delays", {})
			var md: Dictionary = s.get("move_delays", {})
			for m in s.moves:
				var from: Vector2i = m["from"]
				var to: Vector2i = m["to"]
				var d: float = float(md.get(to, cd.get(from.x, 0.0)))
				var path: Array[Vector2i] = []
				for y in range(from.y + 1, to.y + 1):
					path.append(Vector2i(from.x, y))
				pieces.append({"start": st[i] + d, "land": st[i] + d + float(s.get("fall_time", 0.3)), "path": path, "what": "fall %s->%s" % [from, to], "to": to, "from": from, "step": i})
		elif s.type == "spawn":
			var cds: Dictionary = s.get("cell_delays", {})
			var cc: Dictionary = s.get("column_delays", {})
			for p in s.pieces:
				if bool(p.get("held", false)):
					continue
				var c: Vector2i = p.cell
				var path2: Array[Vector2i] = []
				for y in range(0, c.y + 1):
					path2.append(Vector2i(c.x, y))
				pieces.append({"start": st[i] + float(cds.get(c, cc.get(c.x, 0.0))), "land": st[i] + float(cds.get(c, cc.get(c.x, 0.0))) + float(s.get("fall_time", 0.3)), "path": path2, "what": "spawn into %s" % c, "to": c, "step": i})
	return pieces


## IR-224 (1): for each falling piece whose path crosses a cell that was emptied by a pop, the start minus the pop start that emptied the cell it waits for.
## CHANGED 26 Dec 2026 (builder's diagnosis): a pop on a path cell counts only while that cell is still EMPTY: it is ignored when another piece departed after that pop and has STARTED toward the cell
## (a replacement that has STARTED, IR-224 test 7 CLARIFIED 26 Dec 2026) before this piece starts (a refilled cell is not waited for). Among the counting pops the latest one not after start + one frame is used.
## Returns {"worst_late", "worst_early" (> 0: starts before the pop), "checked", "late_what", "early_what", "violators": Array of {"what", "start", "pop", "delta"} for every piece whose delta is outside 0 .. 1/60 s}.
static func start_versus_pop(steps: Array) -> Dictionary:
	var out: Dictionary = {"worst_late": -INF, "worst_early": -INF, "checked": 0, "late_what": "", "early_what": "", "violators": []}
	var pieces: Array[Dictionary] = falling_pieces(steps)
	for pc in pieces:
		var last_p: float = -INF
		for c in pc.path:
			for p in pop_starts(steps, c):
				if p > float(pc.start) + FRAME + EPS:
					continue
				var refilled: bool = false
				for q in pieces:
					if q != pc and (q.to == c or (q.path as Array).has(c)) and float(q.start) >= p - EPS and float(q.start) <= float(pc.start) + EPS:   # OQ-311 A: refilled = STARTED (grows or falls toward the cell), not landed
						refilled = true
						break
				if not refilled:
					last_p = maxf(last_p, p)
		if last_p == -INF:
			continue
		out.checked = int(out.checked) + 1
		var late: float = float(pc.start) - last_p
		var early: float = last_p - float(pc.start)
		if late > FRAME + EPS or early > EPS:
			(out.violators as Array).append({"what": String(pc.what), "start": float(pc.start), "pop": last_p, "delta": late})
		if late > float(out.worst_late):
			out.worst_late = late
			out.late_what = String(pc.what)
		if early > float(out.worst_early):
			out.worst_early = early
			out.early_what = String(pc.what)
	return out


## True when `fn` exists in the script at `path`; otherwise fails the test ONCE and returns false.
static func need(t: GutTest, path: String, fn: String) -> bool:
	if NA.has_fn(path, fn):
		return true
	t.fail_test("missing API: %s.%s (tests/API_CONTRACT.md section 56)" % [path.get_file(), fn])
	return false


## Start of the first `clear` step that lists `cell` (lifted or not, plus the cell's delay); INF when none. For a cell the logic clears by taking its special (an Orb tapped by a Hoof Tap).
static func clear_start(steps: Array, cell: Vector2i) -> float:
	var st: Array[float] = R3.starts(steps)
	for i in range(steps.size()):
		if String(steps[i].type) != "clear":
			continue
		var cells: Array = steps[i].get("cells", [])
		var k: int = cells.find(cell)
		if k >= 0:
			var delays: Array = steps[i].get("delays", [])
			return st[i] + (float(delays[k]) if delays.size() == cells.size() else 0.0)
	return INF


## Every violator of 0 <= start - pop <= 1/60 s as one text (count, then each piece with its start, pop and delta); "" when none. `limit` is the most late allowed (default one frame).
static func violators_text(sv: Dictionary, limit: float = FRAME) -> String:
	var bad: Array[String] = []
	for v in sv.violators:
		if float(v.delta) > limit + EPS or float(v.delta) < -EPS:
			bad.append("%s start %.4f pop %.4f delta %+.4f" % [v.what, v.start, v.pop, v.delta])
	if bad.is_empty():
		return ""
	return "%d violators: %s" % [bad.size(), "; ".join(bad)]


const LEAVE_FIRES: Array[String] = ["rocket_fire", "blast", "crane_takeoff"]


## The cell a fire step starts from (its `from` for a Crane, else its `cell`).
static func _fire_cell(step: Dictionary) -> Vector2i:
	if step.has("from"):
		return step.from
	return step.get("cell", Vector2i(-1, -1))


## True when some clear step holds `cell` in its `lifted` list (a special taken off or converted: IR-140, IR-181).
static func _was_lifted(steps: Array, cell: Vector2i) -> bool:
	for s in steps:
		if String(s.type) == "clear" and (s.get("lifted", []) as Array).has(cell):
			return true
	return false


## True when `cell` was converted by a combo: it is in a clear step's `lifted` list of 4 or more cells (Jade Orb + Rocket / Firecracker / Crane, IR-140).
static func _converted(steps: Array, cell: Vector2i) -> bool:
	for s in steps:
		if String(s.type) == "clear" and (s.get("lifted", []) as Array).size() >= 4 and (s.lifted as Array).has(cell):
			return true
	return false


## OQ-312 default A: the start of the first `crane_landing` on the take-off's target at or after the take-off (the take-off's own start when none).
static func _crane_landing(steps: Array, st: Array[float], takeoff: int) -> float:
	var target: Vector2i = steps[takeoff].get("to", steps[takeoff].get("target", Vector2i(-1, -1)))
	for j in range(takeoff + 1, steps.size()):
		if String(steps[j].type) == "fire" and String(steps[j].get("name", "")) == "crane_landing" and steps[j].get("target", steps[j].get("cell", Vector2i(-2, -2))) == target and st[j] >= st[takeoff]:
			return st[j]
	return st[takeoff]


## OQ-312 default A: [{"takeoff", "landing"}] of every converted Crane that left `cell` (empty for any other cell).
static func held_slots(steps: Array, cell: Vector2i) -> Array[Dictionary]:
	var st: Array[float] = R3.starts(steps)
	var out: Array[Dictionary] = []
	for i in range(steps.size()):
		var s: Dictionary = steps[i]
		if String(s.type) == "fire" and String(s.get("name", "")) == "crane_takeoff" and s.get("from", Vector2i(-1, -1)) == cell and _converted(steps, cell):
			out.append({"takeoff": st[i], "landing": _crane_landing(steps, st, i)})
	return out
