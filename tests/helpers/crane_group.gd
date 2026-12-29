# Helper for IR-289 to IR-291 and the stuck-moment rows S01, S06, S10, S16 of IR-292: boards with a Crane group (2 to 4 flights), the group invariants and the repeat-run comparison.
# Pure logic, no scene. Contract: tests/API_CONTRACT.md section 70.2. Check: used by tests/presentation/test_cranes_ir289_291.gd and test_stuck_moments_ir292.gd.
extends RefCounted

const R3 := preload("res://tests/helpers/round3.gd")
const P := preload("res://tests/helpers/pace.gd")
const BB := preload("res://tests/helpers/board_builder.gd")
const FRAME: float = 1.0 / 60.0
const GAP: float = 0.115
const CORNERS4: Array = [[0, 0], [8, 0], [0, 8], [8, 8]]


## IR-159 test 1: Cranes C (4,4) and D (4,5) swapped, a third Crane E at (4,3); four brambles in the corners. Pulled swap (4,5) -> (4,4).
static func four_builder(moves: int = 10) -> Callable:
	return func() -> BoardModel:
		var b: BoardModel = BB.blank()
		b.palette = BB.spread_palette()
		b.moves = moves
		BB.put(b, "RC", [[4, 4]])
		BB.put(b, "YC", [[4, 5]])
		BB.put(b, "BC", [[4, 3]])
		for c in CORNERS4:
			b.add_content("OB02", c[0], c[1], 1)
		b.goals = ["OB02"]
		return b


## Crane + Crane pulled with no third Crane: three flights (S06 at 1 move left).
static func three_builder(moves: int) -> Callable:
	return func() -> BoardModel:
		var b: BoardModel = BB.blank()
		b.palette = BB.spread_palette()
		b.moves = moves
		BB.put(b, "RC", [[4, 4]])
		BB.put(b, "YC", [[4, 5]])
		for c in [[0, 0], [8, 0], [0, 8]]:
			b.add_content("OB02", c[0], c[1], 1)
		b.goals = ["OB02"]
		return b


## IR-158 test 1: Cranes A (1,4), B (2,4), plain Y (3,4), Crane C (4,4) pulled left onto L = (3,4): C and B fly.
static func two_builder() -> Callable:
	return func() -> BoardModel:
		var b: BoardModel = BB.blank()
		b.palette = BB.spread_palette()
		b.moves = 10
		BB.put(b, "RC", [[1, 4]])
		BB.put(b, "YC", [[2, 4]])
		BB.put(b, "Y", [[3, 4]])
		BB.put(b, "BC", [[4, 4]])
		for c in [[0, 8], [8, 0], [8, 8]]:
			b.add_content("OB02", c[0], c[1], 1)
		b.goals = ["OB02"]
		return b


## A bump with a Rocket and a Crane touching L = (3,4): Crane C (4,4) pulled left (IR-289 test 4, row S16).
static func knock_builder() -> Callable:
	return func() -> BoardModel:
		var b: BoardModel = BB.blank()
		b.palette = BB.spread_palette()
		b.moves = 10
		BB.put(b, "Y", [[3, 4]])
		BB.put(b, "BC", [[4, 4]])
		BB.put(b, "R-", [[2, 4]])
		BB.put(b, "GC", [[3, 3]])
		b.add_content("OB02", 8, 8, 1)
		b.goals = ["OB02"]
		return b


static func pull(a: Vector2i, b: Vector2i) -> Callable:
	return R3.swap_move(a, b, true)


static func takeoffs(steps: Array) -> Array[int]:
	return R3.idx(steps, "fire", "crane_takeoff")


static func model_cranes(board: BoardModel) -> int:
	var n: int = 0
	for y in range(board.height):
		for x in range(board.width):
			if board.get_kind(x, y) == "crane":
				n += 1
	return n


## Cranes drawn at time t that are not yet flying away: standing, or hovering (lifted) on a cell.
static func on_cells(steps: Array, before: Dictionary, t: float) -> int:
	var n: int = 0
	for p in PictureTimeline.all_pictures_at(steps, t, before):
		if String(p.kind) == "crane" and (String(p.layer) == "standing" or String(p.layer) == "waiting"):
			n += 1
	return n


## The group invariants of IR-289 (1), (2), (4) on a played plan `r` (R3.play result).
static func check_group(t: GutTest, r: Dictionary, flights: int, label: String) -> void:
	var steps: Array = r.steps
	var st: Array[float] = R3.starts(steps)
	var offs: Array[int] = takeoffs(steps)
	var reacts: Array[int] = R3.idx(steps, "crane_react")
	t.assert_eq(offs.size(), flights, "%s: %d flights" % [label, flights])
	t.assert_eq(reacts.size(), flights, "%s: every flight has its own lift (`crane_react`) step: %d of %d" % [label, reacts.size(), flights])
	if offs.size() != flights or reacts.size() != flights:
		return
	var lift_start: float = st[reacts[0]]
	for i in reacts:
		t.assert_lte(absf(st[i] - lift_start), FRAME + 0.001, "%s: all lift steps share one start (%.3f vs %.3f)" % [label, st[i], lift_start])
	for k in range(offs.size()):
		if k > 0:
			t.assert_gte(st[offs[k]], st[offs[k - 1]] - 0.0005, "%s: take-offs are in logic order" % label)
			t.assert_lte(st[offs[k]] - st[offs[k - 1]], GAP + 0.005, "%s: flight %d takes off at most 0.115 s after the one before (%.3f)" % [label, k, st[offs[k]] - st[offs[k - 1]]])
		t.assert_lte(st[offs[k]], lift_start + P.s(0.35) + float(k) * GAP + 0.01, "%s: flight %d takes off within the reaction (0.40 s) plus its turn" % [label, k])
		t.assert_gte(st[offs[k]], lift_start - 0.001, "%s: never before the lift" % label)
	t.assert_eq(R3.idx(steps, "fire", "crane_landing").size(), flights, "%s: %d landings" % [label, flights])
	var end: float = AnimationSteps.total_duration(steps)
	# Cranes that never fly (IR-158: a bump sets off at most one Crane, so a third Crane in the row stays standing) are bystanders, not "stuck" pictures.
	var bystanders: int = maxi(0, on_cells(steps, r.before, st[offs[0]] - 0.001) - flights)
	var tm: float = lift_start
	while tm <= end + FRAME:
		var departed: int = 0
		for o in offs:
			if tm >= st[o] + 0.005:
				departed += 1
		var extra: int = on_cells(steps, r.before, tm) - (flights - departed) - bystanders
		if extra > 0:
			t.fail_test("%s t=%.3f: %d Crane picture(s) still on a cell after their take-off (stuck)" % [label, tm, extra])
			break
		tm += FRAME
	t.assert_eq(on_cells(steps, r.before, end + FRAME), model_cranes(r.board), "%s: at the end the Crane pictures equal the Cranes in the model (IR-177)" % label)


static func plan_signature(steps: Array) -> String:
	var st: Array[float] = R3.starts(steps)
	var parts: PackedStringArray = []
	for i in range(steps.size()):
		var s: Dictionary = steps[i]
		parts.append("%s|%s|%s|%.4f|%.4f" % [s.type, s.get("name", ""), s.get("cell", ""), st[i], float(s.get("duration", 0.0))])
	return "\n".join(parts)


## One text line per sampled frame: every picture's id, kind, layer, rounded position and alpha (the draw log).
static func frame_lines(steps: Array, before: Dictionary, end: float) -> Array[String]:
	var out: Array[String] = []
	var tm: float = 0.0
	while tm <= end + FRAME:
		var items: PackedStringArray = []
		for p in PictureTimeline.all_pictures_at(steps, tm, before):
			items.append("%s:%s:%s:%.3f,%.3f:%.2f" % [p.id, p.kind, p.layer, float(p.cell.x), float(p.cell.y), float(p.get("alpha", 1.0))])
		items.sort()
		out.append("%.3f " % tm + ";".join(items))
		tm += FRAME
	return out


## Plays the same setup `runs` times in this process; every run must give the first run's plan and draw log (IR-291). Returns every run's R3.play result.
static func repeat(t: GutTest, build: Callable, move: Callable, runs: int, label: String) -> Array[Dictionary]:
	var logs: Array[Dictionary] = []
	var first_plan: String = ""
	var first_frames: Array[String] = []
	for run in range(runs):
		var r: Dictionary = R3.play(build, move)
		var plan: String = plan_signature(r.steps)
		var frames: Array[String] = frame_lines(r.steps, r.before, AnimationSteps.total_duration(r.steps))
		if run == 0:
			first_plan = plan
			first_frames = frames
		else:
			t.assert_eq(plan, first_plan, "%s: run %d has a different plan than run 1" % [label, run + 1])
			t.assert_eq(frames.size(), first_frames.size(), "%s: run %d has a different frame count" % [label, run + 1])
			for f in range(mini(frames.size(), first_frames.size())):
				if frames[f] != first_frames[f]:
					t.fail_test("%s: run %d differs from run 1 at frame %d (t = %.3f)" % [label, run + 1, f, float(f) * FRAME])
					break
		logs.append(r)
	return logs
