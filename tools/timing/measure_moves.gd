# Headless timing tool: plays real moves on real boards (BoardModel, MatchResolver) and measures how long their animation
# lasts (AnimationSteps.total_duration, after retime_finale for the win finale). Writes a table next to the owner's targets.
# Usage: "$GODOT_BIN" --headless -s res://tools/timing/measure_moves.gd -- [reports/timing/build_timings_21dec.md]
# Check: run it; every row prints a median and a worst case over 15 seeds, marked ok or slower.
extends SceneTree

const SEEDS: int = 15
const DEFAULT_OUT: String = "res://reports/timing/build_timings_21dec.md"
const COLORS: Array[String] = ["R", "Y", "B", "G"]
const IDLE_LIMIT: float = 0.05   # a stretch longer than this where nothing moves counts as slow (IR-130)

# name, what the target says, upper limit in seconds (0 = no limit given), notes shown in the report
const ROWS: Array[Dictionary] = [
	{"id": "plain", "name": "Plain 3-match (swap to still)", "target": "1.0 s or less", "limit": 1.0},
	{"id": "cascade", "name": "One cascade step (the extra time a cascade adds)", "target": "about 0.4 s", "limit": 0.45},
	{"id": "rocket", "name": "Single Rocket (tap)", "target": "1.2 to 2.0 s", "limit": 2.0},
	{"id": "firecracker", "name": "Single Firecracker (tap)", "target": "1.2 to 2.0 s", "limit": 2.0},
	{"id": "crane", "name": "Single Crane (tap)", "target": "1.2 to 2.0 s", "limit": 2.0},
	{"id": "orb_rocket", "name": "Jade Orb + Rocket", "target": "3 s or less, with Skip", "limit": 3.0},
	{"id": "orb_firecracker", "name": "Jade Orb + Firecracker", "target": "3 s or less, with Skip", "limit": 3.0},
	{"id": "orb_crane", "name": "Jade Orb + Crane", "target": "3 s or less, with Skip", "limit": 3.0},
	{"id": "orb_orb", "name": "Jade Orb + Jade Orb", "target": "3 s or less, with Skip", "limit": 3.0},
	{"id": "crane_crane", "name": "Crane + Crane", "target": "3 s or less, with Skip", "limit": 3.0},
	{"id": "finale5", "name": "Win finale, 5 leftover moves (the finale alone)", "target": "no target given; the cap is 6 s (FinalePlan.CAP)", "limit": 6.0},
]


func _init() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var out_path: String = args[0] if not args.is_empty() else DEFAULT_OUT
	if not out_path.begins_with("res://"):
		out_path = "res://" + out_path
	var results: Dictionary = {}
	for row in ROWS:
		results[row.id] = _run_row(String(row.id))
	var plain_median: float = _median(results.plain.times)
	var cascade_extra: Array[float] = []
	for t in results.cascade.times:
		cascade_extra.append(t - plain_median)
	results.cascade.times = cascade_extra
	var text: String = _report(results)
	print(text)
	_write(out_path, text)
	quit(0)


# ---------------------------------------------------------------- one row = one move over many seeds

## {"times": Array[float], "idle": float (worst idle stretch), "seeds_used": int}
func _run_row(id: String) -> Dictionary:
	var times: Array[float] = []
	var idle: float = 0.0
	for seed_value in range(1, SEEDS + 1):
		var board: BoardModel = _board_for(id, seed_value)
		var before: Dictionary = BoardSnapshot.piece_grid(board)
		var events: Array[BoardEvent] = _play(id, board)
		if id == "plain" and _count(events, "match") != 1:
			continue   # a refill made an extra match: not a plain move
		if id == "cascade" and _count(events, "match") != 2:
			continue   # exactly one cascade step wanted
		var steps: Array[Dictionary] = AnimationSteps.build(events, before, board)
		if id == "finale5":
			AnimationSteps.retime_finale(steps)
		times.append(AnimationSteps.total_duration(steps))
		idle = maxf(idle, _longest_idle(steps))
	return {"times": times, "idle": idle}


func _play(id: String, board: BoardModel) -> Array[BoardEvent]:
	match id:
		"plain", "cascade":
			return MatchResolver.swap(board, Vector2i(4, 5), Vector2i(4, 6))
		"rocket", "firecracker", "crane":
			return MatchResolver.tap(board, Vector2i(4, 4))
		"finale5":
			return MatchResolver.fire_finale(board)
	return MatchResolver.swap(board, Vector2i(4, 4), Vector2i(5, 4))   # the combos


# ---------------------------------------------------------------- the boards

func _board_for(id: String, seed_value: int) -> BoardModel:
	var board: BoardModel = BoardModel.new(9, 9, seed_value)
	board.auto_shuffle = false
	if id == "plain" or id == "cascade":
		board.palette = ["R", "Y", "B", "G", "P"]
		for y in range(9):
			for x in range(9):
				board.set_piece(x, y, "plain", "f%d_%d" % [x, y])   # every piece unique: no match until the swap
		for c in [Vector2i(2, 5), Vector2i(3, 5), Vector2i(4, 6)]:
			board.set_piece(c.x, c.y, "plain", "R")
		if id == "cascade":
			# after the R match clears, the Y above column 2 falls next to two Y and makes a second match
			for c in [Vector2i(0, 5), Vector2i(1, 5), Vector2i(2, 4)]:
				board.set_piece(c.x, c.y, "plain", "Y")
		return board
	board.palette = COLORS.duplicate()
	for y in range(9):
		for x in range(9):
			board.set_piece(x, y, "plain", COLORS[(x + 2 * y) % 4])   # no three in a line anywhere
	match id:
		"rocket":
			board.set_piece(4, 4, "rocket_row", "")
		"firecracker":
			board.set_piece(4, 4, "firecracker", "")
		"crane":
			board.set_piece(4, 4, "crane", "")
		"orb_rocket":
			board.set_piece(4, 4, "orb", "")
			board.set_piece(5, 4, "rocket_col", "")
		"orb_firecracker":
			board.set_piece(4, 4, "orb", "")
			board.set_piece(5, 4, "firecracker", "")
		"orb_crane":
			board.set_piece(4, 4, "orb", "")
			board.set_piece(5, 4, "crane", "")
		"orb_orb":
			board.set_piece(4, 4, "orb", "")
			board.set_piece(5, 4, "orb", "")
		"crane_crane":
			board.set_piece(4, 4, "crane", "")
			board.set_piece(5, 4, "crane", "")
		"finale5":
			board.moves = 5
	return board


# ---------------------------------------------------------------- numbers

static func _count(events: Array[BoardEvent], type: String) -> int:
	var n: int = 0
	for e in events:
		if e.type == type:
			n += 1
	return n


## The longest stretch where no step with a picture is running (a plain "wait" step or a gap counts as nothing moving).
static func _longest_idle(steps: Array[Dictionary]) -> float:
	var starts: Array[float] = AnimationSteps.start_times(steps)
	var spans: Array[Vector2] = []
	var end_all: float = AnimationSteps.total_duration(steps)
	for i in range(steps.size()):
		var d: float = float(steps[i].get("duration", 0.0))
		if d > 0.0 and String(steps[i].type) != "wait":
			spans.append(Vector2(starts[i], starts[i] + d))
	spans.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	var worst: float = 0.0
	var covered: float = 0.0
	for s in spans:
		worst = maxf(worst, s.x - covered)
		covered = maxf(covered, s.y)
	return maxf(worst, end_all - covered)


static func _median(values: Array[float]) -> float:
	if values.is_empty():
		return 0.0
	var sorted: Array[float] = values.duplicate()
	sorted.sort()
	return sorted[sorted.size() / 2]


static func _max(values: Array[float]) -> float:
	var m: float = 0.0
	for v in values:
		m = maxf(m, v)
	return m


# ---------------------------------------------------------------- the report

func _report(results: Dictionary) -> String:
	var lines: Array[String] = []
	lines.append("# Build timings, 21 Dec 2026")
	lines.append("")
	lines.append("Made by `tools/timing/measure_moves.gd` (real BoardModel, MatchResolver and AnimationSteps; no scene, no waiting). Each row is the animation time of one move, median and worst of up to %d seeds. Targets come from `handoffs/juice-targets-s1-video.md` and `handoffs/juice-measurements-s2-video.md`." % SEEDS)
	lines.append("Idle = the longest stretch inside the move where nothing moves (a wait step or a gap). The target is none; more than %.1f s counts as slow." % IDLE_LIMIT)
	lines.append("")
	lines.append("| Move | Owner's target | Median (s) | Worst (s) | Idle (s) | Verdict |")
	lines.append("|---|---|---|---|---|---|")
	for row in ROWS:
		var r: Dictionary = results[row.id]
		var times: Array[float] = r.times
		var median: float = _median(times)
		var worst: float = _max(times)
		var slow_time: bool = median > float(row.limit)
		var slow_idle: bool = float(r.idle) > IDLE_LIMIT
		var verdict: String = "ok"
		if slow_time or slow_idle:
			verdict = "slower" + (" (time)" if slow_time and not slow_idle else (" (idle)" if slow_idle and not slow_time else " (time and idle)"))
		if times.is_empty():
			verdict = "no data"
		lines.append("| %s | %s | %.2f | %.2f | %.2f | %s |" % [row.name, row.target, median, worst, float(r.idle), verdict])
	lines.append("")
	var plan: Dictionary = FinalePlan.build(5)
	lines.append("Finale plan for 5 leftover moves: last Rocket appears at %.2f s, all fire at %.2f s, ends at %.2f s. Skip is visible from time 0 and jumps to the result with the same coins (%d)." % [float(plan.appear_starts[4]), float(plan.go_at), float(plan.end), int(plan.coins)])
	lines.append("")
	lines.append("A win on top of this: the winning move's own animation plays first (see the plain and special rows), then the finale above.")
	return "\n".join(lines) + "\n"


func _write(path: String, text: String) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		push_error("measure_moves: cannot write %s" % path)
		return
	f.store_string(text)
	f.close()
