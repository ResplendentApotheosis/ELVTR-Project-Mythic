# GUT tests for IR-108 (specials are seen firing; Jade Orb combos are immediate and fast). Presentation only: the planned
# steps AnimationSteps.build makes from the real MatchResolver events; no waiting, no scene.
# New data expected on the "fire" steps (API: tests/API_CONTRACT.md, section "IR-108 to IR-115"):
#   rocket_fire step: direction "row" | "column"; blast step: size 3 | 5; crane_takeoff step: from, to, carried
#   ("none" | "rocket" | "firecracker"), path (>= 3 Vector2i positions from `from` to `to`); a new "convert" step for a Jade Orb
#   conversion: cells, kinds (parallel Array[String], the kind each becomes), one step, at most 0.60 s (owner round 5, was 0.30 s).
# Coordinates are (x, y). Check: run the GUT suite on res://tests/presentation.
extends GutTest

const BB := preload("res://tests/helpers/board_builder.gd")
const EV := preload("res://tests/helpers/event_utils.gd")
const EPS: float = 0.0001


func _board() -> BoardModel:
	var board: BoardModel = BB.blank()
	board.palette = BB.spread_palette()
	return board


func _tap(board: BoardModel, cell: Vector2i) -> Dictionary:
	var before: Dictionary = BoardSnapshot.piece_grid(board)
	var events: Array[BoardEvent] = MatchResolver.tap(board, cell)
	return {"events": events, "steps": AnimationSteps.build(events, before, board)}


func _swap(board: BoardModel, a: Vector2i, b: Vector2i) -> Dictionary:
	var before: Dictionary = BoardSnapshot.piece_grid(board)
	var events: Array[BoardEvent] = MatchResolver.swap(board, a, b)
	return {"events": events, "steps": AnimationSteps.build(events, before, board)}


func _fires(steps: Array, name: String) -> Array:
	var out: Array = []
	for s in steps:
		if s.type == "fire" and s.name == name:
			out.append(s)
	return out


func _of_type(steps: Array, type: String) -> Array:
	var out: Array = []
	for s in steps:
		if s.type == type:
			out.append(s)
	return out


func _index_of(steps: Array, step: Dictionary) -> int:
	for i in range(steps.size()):
		if is_same(steps[i], step):
			return i
	return -1


# ---------------------------------------------------------------- Rocket

func test_IR108_rocket_column_fire_step_holds_cell_direction_and_line() -> void:
	var board: BoardModel = _board()
	BB.put(board, "R|", [[4, 2]])
	var r: Dictionary = _tap(board, Vector2i(4, 2))
	var fires: Array = _fires(r.steps, "rocket_fire")
	assert_eq(fires.size(), 1, "one rocket_fire step")
	if fires.is_empty():
		return
	var f: Dictionary = fires[0]
	assert_eq(f.cell, Vector2i(4, 2))
	assert_eq(f.get("direction"), "column", "the step says which way the mark travels")
	var want: Array = []
	for y in range(9):
		want.append(Vector2i(4, y))
	assert_eq(f.cells.size(), 9, "the whole column")
	assert_true(EV.same_set(EV.to_set(f.cells), EV.to_set(want)), "cells (4,0) to (4,8)")
	assert_between(float(f.duration), 0.15 - EPS, 0.40 + EPS, "the mark crosses the line in 0.15 to 0.40 s")


func test_IR108_rocket_row_fire_step_direction_is_row() -> void:
	var board: BoardModel = _board()
	BB.put(board, "Y-", [[2, 5]])
	var r: Dictionary = _tap(board, Vector2i(2, 5))
	var fires: Array = _fires(r.steps, "rocket_fire")
	assert_eq(fires.size(), 1)
	if not fires.is_empty():
		assert_eq(fires[0].get("direction"), "row")
		assert_eq(fires[0].cells.size(), 9)


# ---------------------------------------------------------------- Firecracker

func test_IR108_firecracker_blast_step_3x3_and_duration() -> void:
	var board: BoardModel = _board()
	BB.put(board, "RF", [[3, 3]])
	var r: Dictionary = _tap(board, Vector2i(3, 3))
	var blasts: Array = _fires(r.steps, "blast")
	assert_eq(blasts.size(), 1)
	if blasts.is_empty():
		return
	var b: Dictionary = blasts[0]
	assert_eq(b.cell, Vector2i(3, 3), "centre")
	assert_eq(b.get("size"), 3)
	assert_eq(b.cells.size(), 9, "the whole 3x3")
	assert_gte(float(b.duration), 0.20 - EPS, "the explosion shows at least 0.20 s")


func test_IR108_firecracker_in_the_corner_is_cut_at_the_edge() -> void:
	var board: BoardModel = _board()
	BB.put(board, "RF", [[0, 0]])
	var r: Dictionary = _tap(board, Vector2i(0, 0))
	var blasts: Array = _fires(r.steps, "blast")
	assert_eq(blasts.size(), 1)
	if not blasts.is_empty():
		assert_eq(blasts[0].get("size"), 3)
		assert_eq(blasts[0].cells.size(), 4, "cut at the corner")


func test_IR108_firecracker_plus_firecracker_is_size_5_with_25_cells() -> void:
	var board: BoardModel = _board()
	BB.put(board, "RF", [[4, 4]])
	BB.put(board, "YF", [[5, 4]])
	var r: Dictionary = _swap(board, Vector2i(4, 4), Vector2i(5, 4))
	var blasts: Array = _fires(r.steps, "blast")
	assert_eq(blasts.size(), 1, "one big blast")
	if blasts.is_empty():
		return
	assert_eq(blasts[0].get("size"), 5)
	assert_eq(blasts[0].cells.size(), 25)
	assert_gte(float(blasts[0].duration), 0.20 - EPS)


func test_IR108_crane_plus_firecracker_one_blast_size_3_at_the_landing() -> void:
	var board: BoardModel = _board()
	BB.put(board, "RC", [[2, 6]])
	BB.put(board, "YF", [[2, 7]])
	var r: Dictionary = _swap(board, Vector2i(2, 7), Vector2i(2, 6))
	var blasts: Array = _fires(r.steps, "blast")
	assert_eq(blasts.size(), 1, "one blast step")
	var landing: Array = EV.of_type(r.events, "crane_landing")
	if blasts.is_empty() or landing.is_empty():
		fail_test("no blast step or no landing event")
		return
	assert_eq(blasts[0].get("size"), 3)
	assert_eq(blasts[0].cell, landing[0].cell, "centred on the landing cell")


# ---------------------------------------------------------------- Crane flight

func test_IR108_crane_flight_step_has_from_to_path_and_duration() -> void:
	var board: BoardModel = _board()
	BB.put(board, "RC", [[2, 2]])
	var r: Dictionary = _tap(board, Vector2i(2, 2))
	var offs: Array = _fires(r.steps, "crane_takeoff")
	var landing: Array = EV.of_type(r.events, "crane_landing")
	assert_eq(offs.size(), 1)
	if offs.is_empty() or landing.is_empty():
		return
	var f: Dictionary = offs[0]
	assert_eq(f.get("from"), Vector2i(2, 2), "take-off cell")
	assert_eq(f.get("to"), landing[0].cell, "landing cell")
	assert_ne(f.get("from"), f.get("to"), "a flight from a cell to itself is not allowed")
	assert_eq(f.get("carried"), "none")
	assert_gte(float(f.duration), 0.40 - EPS, "the flight lasts at least 0.40 s")
	var path: Array = f.get("path", [])
	assert_gte(path.size(), 3, "drawn at 3 or more positions")
	if path.size() >= 2:
		assert_eq(path[0], f.get("from"))
		assert_eq(path[path.size() - 1], f.get("to"))


func test_IR108_crane_carrying_a_rocket_says_so() -> void:
	var board: BoardModel = _board()
	BB.put(board, "RC", [[2, 6]])
	BB.put(board, "Y-", [[2, 7]])
	var r: Dictionary = _swap(board, Vector2i(2, 7), Vector2i(2, 6))
	var offs: Array = _fires(r.steps, "crane_takeoff")
	assert_eq(offs.size(), 1)
	if not offs.is_empty():
		assert_eq(offs[0].get("carried"), "rocket")
		assert_gte(float(offs[0].duration), 0.40 - EPS)


func test_IR108_crane_carrying_a_firecracker_says_so() -> void:
	var board: BoardModel = _board()
	BB.put(board, "RC", [[2, 6]])
	BB.put(board, "YF", [[2, 7]])
	var r: Dictionary = _swap(board, Vector2i(2, 7), Vector2i(2, 6))
	var offs: Array = _fires(r.steps, "crane_takeoff")
	assert_eq(offs.size(), 1)
	if not offs.is_empty():
		assert_eq(offs[0].get("carried"), "firecracker")


# ---------------------------------------------------------------- Jade Orb combos

const SEVEN: Array = [[0, 0], [2, 1], [6, 1], [8, 2], [1, 6], [7, 7], [3, 8]]


func _orb_board(partner: String, cells: Array) -> BoardModel:
	var board: BoardModel = _board()
	BB.put(board, "O", [[4, 4]])
	BB.put(board, partner, [[5, 4]])
	BB.put(board, "R", cells)
	return board


func _no_lift_hold(steps: Array) -> void:
	for s in steps:
		if s.type == "wait":
			assert_false(absf(float(s.duration) - AnimationSteps.LIFT_HOLD) < EPS, "no LIFT_HOLD wait inside an Orb combo")


func _no_single_pops(steps: Array) -> void:
	assert_eq(_of_type(steps, "special").size(), 0, "converted pieces appear together in the convert step, not one by one")


func test_IR108_orb_plus_rocket_one_fast_conversion_then_quick_fires() -> void:
	var board: BoardModel = _orb_board("B-", SEVEN)
	var r: Dictionary = _swap(board, Vector2i(4, 4), Vector2i(5, 4))
	var steps: Array = r.steps
	var conv: Array = _of_type(steps, "convert")
	assert_eq(conv.size(), 1, "one conversion step")
	if conv.is_empty():
		return
	assert_eq(conv[0].cells.size(), 7)
	assert_eq(conv[0].kinds.size(), 7, "the kind each becomes")
	for k in conv[0].kinds:
		assert_true(String(k) == "rocket_row" or String(k) == "rocket_col", "each becomes a Rocket")
	assert_lte(float(conv[0].duration), 0.60 + EPS, "the conversion takes at most 0.60 s (owner round 5, was 0.30 s)")
	_no_lift_hold(steps)
	_no_single_pops(steps)
	var starts: Array[float] = AnimationSteps.start_times(steps)
	var fire_starts: Array[float] = []
	for i in range(steps.size()):
		if steps[i].type == "fire" and steps[i].name == "rocket_fire":
			fire_starts.append(starts[i])
	assert_eq(fire_starts.size(), 7, "7 fires follow")
	for i in range(1, fire_starts.size()):
		assert_lte(fire_starts[i] - fire_starts[i - 1], 0.15 + EPS, "fire %d starts at most 0.15 s after the one before" % i)


func test_IR108_orb_plus_firecracker_conversion_is_immediate_and_fires_are_close() -> void:
	var board: BoardModel = _orb_board("BF", [[0, 0], [2, 1], [6, 1], [8, 2]])
	var r: Dictionary = _swap(board, Vector2i(4, 4), Vector2i(5, 4))
	var steps: Array = r.steps
	var conv: Array = _of_type(steps, "convert")
	assert_eq(conv.size(), 1)
	if not conv.is_empty():
		assert_eq(conv[0].cells.size(), 4)
		assert_lte(float(conv[0].duration), 0.60 + EPS, "conversion at most 0.60 s (owner round 5)")
	_no_lift_hold(steps)
	var starts: Array[float] = AnimationSteps.start_times(steps)
	var blast_starts: Array[float] = []
	for i in range(steps.size()):
		if steps[i].type == "fire" and steps[i].name == "blast":
			blast_starts.append(starts[i])
	assert_eq(blast_starts.size(), 4)
	for i in range(1, blast_starts.size()):
		assert_lte(blast_starts[i] - blast_starts[i - 1], 0.15 + EPS)


func test_IR108_orb_plus_crane_one_at_a_time_with_short_gaps() -> void:
	var board: BoardModel = _orb_board("BC", [[0, 0], [2, 1], [6, 1], [8, 2]])
	var r: Dictionary = _swap(board, Vector2i(4, 4), Vector2i(5, 4))
	var steps: Array = r.steps
	var conv: Array = _of_type(steps, "convert")
	assert_eq(conv.size(), 1)
	if not conv.is_empty():
		assert_eq(conv[0].cells.size(), 4)
		assert_lte(float(conv[0].duration), 0.60 + EPS, "conversion at most 0.60 s (owner round 5)")
	_no_lift_hold(steps)
	var starts: Array[float] = AnimationSteps.start_times(steps)
	var offs: Array[int] = []
	for i in range(steps.size()):
		if steps[i].type == "fire" and steps[i].name == "crane_takeoff":
			offs.append(i)
	assert_eq(offs.size(), 4, "4 Crane flights")
	var seen_from: Dictionary = {}
	for k in range(offs.size()):
		var fr: Vector2i = steps[offs[k]].from
		assert_false(seen_from.has(fr), "no two flights share a take-off cell")
		seen_from[fr] = true
		if k > 0:
			var gap: float = starts[offs[k]] - starts[offs[k - 1]]
			assert_gte(gap, -EPS, "take-offs follow the logic order")
			assert_lte(gap, 0.10 + EPS, "flight %d takes off at most 0.10 s after the previous take-off (flights may overlap)" % k)
