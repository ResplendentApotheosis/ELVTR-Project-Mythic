# GUT tests for IR-115 (debug trace of how a Crane picked its landing cell). Debug data only: no rule changes.
# New API (tests/API_CONTRACT.md, section "IR-108 to IR-115"): BoardModel.debug_trace: bool = false (copied by copy());
# BoardModel.crane_trace: Array[Dictionary], one record per Crane flight that carries a Rocket or Firecracker, written when the
# flight is planned, only while debug_trace is true. Record keys: "from" (Vector2i), "carried" (rocket_row | rocket_col |
# firecracker), "goal" (obstacle id, e.g. "OB02"), "reason" ("unfreed fragment first" | "fewest hits left"), "candidates"
# (Array of {"cell": Vector2i, "value": int, "distance": int}), "winner" (Vector2i), "tie_break" ("most targets" | "closest" |
# "top-most" | "left-most"). The trace reads the decision only: same landing, same board, same rng with it on or off.
# Check: run the GUT suite on res://tests/match_resolver.
extends "res://tests/helpers/goal_test_base.gd"


## Crane at (1,1) after the swap, carrying `carried` (a Rocket / Firecracker token such as "Y|").
func _board(carried: String, bramble_cells: Array, trace: bool) -> BoardModel:
	var board: BoardModel = BB.blank()
	board.palette = BB.spread_palette()
	board.moves = 10
	BB.put(board, "RC", [[1, 0]])
	BB.put(board, carried, [[1, 1]])
	for c in bramble_cells:
		board.add_content("OB02", int(c[0]), int(c[1]), 1)
	board.goals = ["OB02"]
	track(board, [obstacle_goal("OB02", bramble_cells.size())])
	board.set("debug_trace", trace)
	return board


func _fly(board: BoardModel) -> Array[BoardEvent]:
	return MatchResolver.swap(board, Vector2i(1, 1), Vector2i(1, 0))


func _records(board: BoardModel) -> Array:
	var t: Variant = board.get("crane_trace")
	if t == null:
		fail_test("missing API: BoardModel.crane_trace")
		return []
	return t


func _value_of(rec: Dictionary, cell: Vector2i) -> int:
	for c in rec.get("candidates", []):
		if c.cell == cell:
			return int(c.value)
	return -1


const BRAMBLES: Array = [[3, 3], [5, 3], [5, 6], [5, 7]]


func test_IR115_column_rocket_trace_lists_four_candidates_and_the_closest_winner() -> void:
	var board: BoardModel = _board("Y|", BRAMBLES, true)
	var events: Array[BoardEvent] = _fly(board)
	var recs: Array = _records(board)
	assert_eq(recs.size(), 1, "one flight, one record")
	if recs.size() != 1:
		return
	var r: Dictionary = recs[0]
	assert_eq(r.get("from"), Vector2i(1, 1))
	assert_eq(r.get("carried"), "rocket_col")
	assert_eq(r.get("goal"), "OB02")
	assert_eq(r.get("reason"), "highest blast value (IR-196)")   # CHANGED 24 Dec 2026: was "fewest hits left"
	var cands: Array = r.get("candidates", [])
	assert_eq(cands.size(), 4, "all 4 candidates")
	assert_eq(_value_of(r, Vector2i(3, 3)), 18, "CHANGED 24 Dec 2026: V = 10 x 1 target + 8 plain (was the target count 1)")
	assert_eq(_value_of(r, Vector2i(5, 3)), 36, "V = 10 x 3 targets + 6 plain (was 3)")
	assert_eq(_value_of(r, Vector2i(5, 6)), 36)
	assert_eq(_value_of(r, Vector2i(5, 7)), 36)
	for c in cands:
		if c.cell == Vector2i(5, 3):
			assert_eq(int(c.distance), 6)
		elif c.cell == Vector2i(5, 6):
			assert_eq(int(c.distance), 9)
		elif c.cell == Vector2i(5, 7):
			assert_eq(int(c.distance), 10)
	assert_eq(r.get("winner"), Vector2i(5, 3))
	assert_eq(r.get("tie_break"), "closest")
	var landing: Array = EV.of_type(events, "crane_landing")
	assert_eq(landing[0].cell, Vector2i(5, 3), "the trace says what really happened")


func test_IR115_trace_on_or_off_gives_the_same_flight_board_and_next_draw() -> void:
	var on: BoardModel = _board("Y|", BRAMBLES, true)
	var off: BoardModel = _board("Y|", BRAMBLES, false)
	var ev_on: Array[BoardEvent] = _fly(on)
	var ev_off: Array[BoardEvent] = _fly(off)
	assert_eq(EV.cells_of(ev_on, "crane_landing"), EV.cells_of(ev_off, "crane_landing"), "same landing")
	assert_eq(BoardSnapshot.piece_grid(on), BoardSnapshot.piece_grid(off), "same board afterwards")
	assert_eq(on.rng.state, off.rng.state, "same next random draw: the trace draws nothing")
	assert_eq(on.moves, off.moves)


func test_IR115_debug_off_writes_nothing() -> void:
	var board: BoardModel = _board("Y|", BRAMBLES, false)
	_fly(board)
	assert_eq(_records(board).size(), 0, "the trace sink received nothing")


func test_IR115_firecracker_flight_also_writes_a_record() -> void:
	var board: BoardModel = _board("YF", BRAMBLES, true)
	_fly(board)
	var recs: Array = _records(board)
	assert_eq(recs.size(), 1)
	if recs.size() == 1:
		assert_eq(recs[0].get("carried"), "firecracker")
		assert_gte((recs[0].get("candidates", []) as Array).size(), 1)


func test_IR115_unfreed_fragment_first_is_the_only_candidate() -> void:
	var board: BoardModel = BB.blank()
	board.palette = BB.spread_palette()
	board.moves = 10
	BB.put(board, "RC", [[1, 0]])
	BB.put(board, "Y|", [[1, 1]])
	BB.put(board, "Q", [[6, 2]])
	for c in BRAMBLES:
		board.add_content("OB02", int(c[0]), int(c[1]), 1)
	board.goals = ["fragment", "OB02"]
	track(board, [obstacle_goal("OB11", 1, true), obstacle_goal("OB02", 4)])
	board.set("debug_trace", true)
	_fly(board)
	var recs: Array = _records(board)
	assert_eq(recs.size(), 1)
	if recs.size() != 1:
		return
	assert_eq(recs[0].get("reason"), "unfreed fragment first")
	var cands: Array = recs[0].get("candidates", [])
	assert_eq(cands.size(), 1, "the fragment cell only")
	if cands.size() == 1:
		assert_eq(cands[0].cell, Vector2i(6, 2))
	assert_eq(recs[0].get("winner"), Vector2i(6, 2))


func test_IR115_equal_value_and_distance_the_top_most_wins() -> void:
	# Crane at (4,4) after the swap; brambles at (4,1) and (4,7): same column, value 1 each? Each column holds one bramble,
	# both at distance 3 from (4,4): the top-most (4,1) wins.
	var board: BoardModel = BB.blank()
	board.palette = BB.spread_palette()
	board.moves = 10
	BB.put(board, "RC", [[4, 3]])
	BB.put(board, "Y|", [[4, 4]])
	board.add_content("OB02", 4, 1, 1)
	board.add_content("OB02", 4, 7, 1)
	board.goals = ["OB02"]
	track(board, [obstacle_goal("OB02", 2)])
	board.set("debug_trace", true)
	MatchResolver.swap(board, Vector2i(4, 4), Vector2i(4, 3))
	var recs: Array = _records(board)
	assert_eq(recs.size(), 1)
	if recs.size() == 1:
		assert_eq(recs[0].get("winner"), Vector2i(4, 1))
		assert_eq(recs[0].get("tie_break"), "top-most")
