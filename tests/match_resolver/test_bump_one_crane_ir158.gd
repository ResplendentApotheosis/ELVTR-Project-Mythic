# GUT tests for IR-158 (22 Dec 2026, OQ-244 and OQ-245 default): a bump sets off exactly ONE extra Paper Crane, however many touch or chain;
# the extra Crane bumps nobody (no Newton's cradle carry). Which one (PROVISIONAL, OQ-245): straight ahead of L in the drag direction,
# else the first in waiting-list order (lowest, then left-most). Test numbers are the numbered cases of IR-158. Coordinates are (x, y).
# API: tests/API_CONTRACT.md section 43. Check: run the GUT suite on res://tests/match_resolver.
extends "res://tests/helpers/bump_test_base.gd"

const CORNERS: Array = [Vector2i(0, 8), Vector2i(8, 0), Vector2i(8, 8)]


## Row 4: Crane A (1,4), Crane B (2,4), plain Y (3,4), Crane C (4,4); three brambles; C is dragged left to L = (3,4).
func _example(moves: int = 10) -> BoardModel:
	var board: BoardModel = make_board(moves, CORNERS)
	BB.put(board, "RC", [[1, 4]])
	BB.put(board, "YC", [[2, 4]])
	BB.put(board, "Y", [[3, 4]])
	BB.put(board, "BC", [[4, 4]])
	return board


## A board for the "which one" cases: C at (4,4) dragged left onto a plain piece at L = (3,4); (2,4) plain; brambles far away.
func _which() -> BoardModel:
	var board: BoardModel = make_board(10, [Vector2i(8, 8)])
	BB.put(board, "Y", [[3, 4]])
	BB.put(board, "BC", [[4, 4]])
	return board


func test_IR158_T1_one_extra_crane_not_the_whole_line() -> void:
	var board: BoardModel = _example()
	var events: Array[BoardEvent] = pull(board, Vector2i(4, 4), Vector2i(3, 4))
	assert_eq(EV.count(events, "invalid_swap"), 0)
	assert_eq(bumps(events), [[Vector2i(3, 4), Vector2i(2, 4), "crane"]], "one bump event (3,4) -> (2,4); none for A")
	assert_eq(takeoffs(events), [Vector2i(3, 4), Vector2i(2, 4)], "exactly two take-offs: C, then B")
	assert_eq(EV.cells_of(events, "crane_target"), [Vector2i(0, 8), Vector2i(8, 0)], "C: (0,8) 5.00; B: (8,0) and (8,8) tie at 7.21, top-most")
	assert_eq(EV.cells_of(events, "crane_landing"), [Vector2i(0, 8), Vector2i(8, 0)])
	assert_eq(board.get_kind(1, 4), "crane", "A is still at (1,4), never lifted")
	assert_eq(units(board.get("goal_tracker"), 0), 2, "goal 2/3")
	assert_eq(EV.count(events, "win"), 0)
	assert_eq(board.moves, 9)
	var first_landing: int = EV.index_of(events, "crane_landing", 0)
	var second_target: int = EV.index_of(events, "crane_target", 1)
	assert_true(EV.index_after(events, "fall", first_landing) in range(first_landing + 1, second_target), "fall between the flights")
	assert_true(EV.index_after(events, "refill", first_landing) in range(first_landing + 1, second_target), "refill between the flights")


func test_IR158_T2_soft_swap_only_c_flies() -> void:
	var board: BoardModel = _example()
	var events: Array[BoardEvent] = soft(board, Vector2i(4, 4), Vector2i(3, 4))
	assert_eq(EV.count(events, "bump"), 0)
	assert_eq(takeoffs(events), [Vector2i(3, 4)], "only C")
	assert_eq(board.get_kind(2, 4), "crane", "B stays")
	assert_eq(board.get_kind(1, 4), "crane", "A stays")


func test_IR158_T3_which_one_lower_first_straight_ahead_first_covered_is_no_candidate() -> void:
	var none_ahead: BoardModel = _which()
	BB.put(none_ahead, "GC", [[3, 3], [3, 5]])
	var e1: Array[BoardEvent] = pull(none_ahead, Vector2i(4, 4), Vector2i(3, 4))
	assert_eq(BumpApi.cells(e1), [Vector2i(3, 5)], "none straight ahead: the lower one, (3,5)")
	assert_eq(takeoffs(e1).size(), 3, "C, the bumped Crane, and (3,3) which falls into (3,5) and is set off (IR-41)")
	var ahead: BoardModel = _which()
	BB.put(ahead, "GC", [[3, 3], [3, 5], [2, 4]])
	var e2: Array[BoardEvent] = pull(ahead, Vector2i(4, 4), Vector2i(3, 4))
	assert_eq(BumpApi.cells(e2), [Vector2i(2, 4)], "a Crane straight ahead at (2,4) wins")
	var covered: BoardModel = _which()
	BB.put(covered, "GC", [[3, 3], [3, 5], [2, 4]])
	covered.set_overlay(2, 4, "OB03", 1)
	var e3: Array[BoardEvent] = pull(covered, Vector2i(4, 4), Vector2i(3, 4))
	assert_eq(BumpApi.cells(e3), [Vector2i(3, 5)], "the covered Crane is no candidate")
	assert_false(BumpApi.cells(e3).has(Vector2i(2, 4)), "the locked Crane is in no bump event")
	assert_eq(takeoffs(e3).slice(0, 3), [Vector2i(3, 4), Vector2i(3, 5), Vector2i(3, 5)], "not lifted at the bump: the first take-offs are C, the bumped Crane, the fallen Crane")


func test_IR158_T4_a_line_of_five_gives_one_extra() -> void:
	var board: BoardModel = _which()
	BB.put(board, "GC", [[0, 4], [1, 4], [2, 4]])
	var events: Array[BoardEvent] = pull(board, Vector2i(4, 4), Vector2i(3, 4))
	assert_eq(BumpApi.cells(events), [Vector2i(2, 4)], "only (2,4)")
	assert_eq(takeoffs(events).size(), 2, "C and one extra")
	assert_eq(board.get_kind(0, 4), "crane")
	assert_eq(board.get_kind(1, 4), "crane")


func test_IR158_T5_a_cluster_round_the_corner_is_not_reached() -> void:
	var board: BoardModel = _which()
	BB.put(board, "GC", [[3, 3], [4, 3]])   # B above L; A beside B (diagonal to L)
	var events: Array[BoardEvent] = pull(board, Vector2i(4, 4), Vector2i(3, 4))
	assert_eq(BumpApi.cells(events), [Vector2i(3, 3)], "B is the extra Crane")
	assert_eq(board.get_kind(4, 3), "crane", "A is not reached")


func test_IR158_T6_firecracker_bumps_a_rocket_and_one_crane() -> void:
	var board: BoardModel = make_board(10)
	BB.put(board, "BF", [[4, 4]])
	BB.put(board, "Y", [[3, 4]])
	BB.put(board, "R-", [[2, 4]])
	BB.put(board, "GC", [[3, 3], [3, 5]])
	var events: Array[BoardEvent] = pull(board, Vector2i(4, 4), Vector2i(3, 4))
	var pairs: Array = bumps(events)
	assert_eq(pairs.size(), 2, "the Rocket and ONE Crane")
	var cells: Array = BumpApi.cells(events)
	assert_true(cells.has(Vector2i(2, 4)), "the Rocket straight ahead")
	assert_true(cells.has(Vector2i(3, 5)), "the lower Crane (no Crane straight ahead)")
	assert_false(cells.has(Vector2i(3, 3)), "the Crane above L is not bumped (the blast covers it: IR-41, not a bump)")


func test_IR158_T7_the_extra_crane_does_not_carry() -> void:
	var board: BoardModel = _example()
	BB.put(board, "GC", [[2, 5]])   # touches B from below
	var events: Array[BoardEvent] = pull(board, Vector2i(4, 4), Vector2i(3, 4))
	assert_eq(BumpApi.cells(events), [Vector2i(2, 4)], "still only B")
	assert_eq(takeoffs(events), [Vector2i(3, 4), Vector2i(2, 4)])
	assert_eq(board.get_kind(2, 5), "crane", "the Crane under B stays")
	assert_eq(board.get_kind(1, 4), "crane", "A stays")


func test_IR158_last_move_both_flights_happen_before_the_win_or_fail() -> void:
	var board: BoardModel = make_board(1, [Vector2i(0, 8), Vector2i(8, 0)])
	BB.put(board, "RC", [[1, 4]])
	BB.put(board, "YC", [[2, 4]])
	BB.put(board, "Y", [[3, 4]])
	BB.put(board, "BC", [[4, 4]])
	var events: Array[BoardEvent] = pull(board, Vector2i(4, 4), Vector2i(3, 4))
	assert_eq(board.moves, 0)
	assert_eq(EV.count(events, "crane_takeoff"), 2)
	assert_eq(EV.count(events, "win"), 1, "both brambles are cleared by the two flights")
	assert_eq(EV.count(events, "fail"), 0)
	assert_gt(EV.index_of(events, "win"), EV.index_of(events, "crane_landing", 1), "win only after the last landing")
