# GUT tests for dew and hero boosters (IR-36 + IR-53, GDD row 120, OQ-120 A, trial): a booster that clears a
# piece on a dew cell spreads dew one step; Hoof Tap never adds dew; Feather Fan gives none; goo blocks it.
# Bamboo Dash uses the IR-99 form bamboo_dash(board, cell, line) (API_CONTRACT.md 24). Check: run the GUT suite.
extends "res://tests/helpers/goal_test_base.gd"


func _board() -> BoardModel:
	var board: BoardModel = BB.blank()
	board.palette = BB.spread_palette()
	board.moves = 10
	return board


func _assert_dew_exactly(board: BoardModel, want: Array[Vector2i], why: String) -> void:
	var have: Array[Vector2i] = BB.dew_cells(board)
	assert_eq(have.size(), want.size(), "%s: %d cells have dew, got %s" % [why, want.size(), have])
	for c in want:
		assert_true(BB.has_dew(board, c.x, c.y), "%s: dew at %s" % [why, c])


func test_IR53_tail_slam_on_dew_spreads_like_a_single_blast() -> void:
	var board: BoardModel = _board()
	BB.set_dew(board, 4, 4)
	var events: Variant = booster("tail_slam", [board, Vector2i(4, 4)])
	if events == null:
		return
	_assert_dew_exactly(board, [Vector2i(4, 4), Vector2i(3, 4), Vector2i(5, 4), Vector2i(4, 3), Vector2i(4, 5)], "Tail Slam")
	assert_eq(board.moves, 10, "moves unchanged (IR-62)")


func test_IR53_tail_slam_next_to_dew_not_on_it_gives_no_dew() -> void:
	var board: BoardModel = _board()
	BB.set_dew(board, 4, 2)
	if booster("tail_slam", [board, Vector2i(4, 4)]) == null:
		return
	_assert_dew_exactly(board, [Vector2i(4, 2)], "Tail Slam next to dew")


func test_IR53_bamboo_dash_row_spreads_like_a_rocket() -> void:
	var board: BoardModel = _board()
	BB.set_dew(board, 5, 2)
	if dash(board, Vector2i(5, 2), "row") == null:
		return
	_assert_dew_exactly(board, [Vector2i(4, 2), Vector2i(5, 2), Vector2i(6, 2)], "Bamboo Dash row 2")


func test_IR53_bamboo_dash_diagonal_diagonal_neighbours_never_touch() -> void:
	# IR-53 / IR-99: the diagonal (0,0)..(8,8) is the "\" choice (diag_down_right) from any cell (k,k).
	var board: BoardModel = _board()
	BB.set_dew(board, 4, 4)
	BB.set_dew(board, 4, 3)
	if dash(board, Vector2i(4, 4), "diag_down_right") == null:
		return
	_assert_dew_exactly(board, [Vector2i(4, 4), Vector2i(4, 3), Vector2i(3, 3)], "Bamboo Dash diagonal, dew under (4,4)+(4,3)")
	assert_false(BB.has_dew(board, 5, 5), "(5,5) only touches (4,4) diagonally: no dew")
	assert_eq(board.moves, 10, "moves unchanged (IR-62)")


func test_IR53_bamboo_dash_diagonal_with_dew_on_one_cell_only_gives_no_new_dew() -> void:
	var board: BoardModel = _board()
	BB.set_dew(board, 4, 4)
	if dash(board, Vector2i(2, 2), "diag_down_right") == null:
		return
	_assert_dew_exactly(board, [Vector2i(4, 4)], "Bamboo Dash diagonal, dew under (4,4) only")


func test_IR53_hoof_tap_never_gives_new_dew() -> void:
	var board: BoardModel = _board()
	BB.set_dew(board, 4, 3)
	if booster("hoof_tap", [board, Vector2i(4, 4)]) == null:
		return
	_assert_dew_exactly(board, [Vector2i(4, 3)], "Hoof Tap on a cell next to dew")
	if booster("hoof_tap", [board, Vector2i(4, 3)]) == null:
		return
	_assert_dew_exactly(board, [Vector2i(4, 3)], "Hoof Tap on the dew cell itself")


func test_IR53_hoof_tap_that_sets_off_a_rocket_lets_the_rocket_spread_dew() -> void:
	var board: BoardModel = _board()
	BB.set_dew(board, 5, 2)
	BB.put(board, "R-", [[0, 2]])
	if booster("hoof_tap", [board, Vector2i(0, 2)]) == null:
		return
	_assert_dew_exactly(board, [Vector2i(4, 2), Vector2i(5, 2), Vector2i(6, 2)], "Hoof Tap on a Rocket")


func test_IR53_booster_onto_goo_takes_its_hit_first() -> void:
	var board: BoardModel = _board()
	BB.set_dew(board, 4, 4)
	board.set_underlay(5, 4, "OB10", 1)
	board.set_underlay(4, 5, "OB10", 2)
	if booster("tail_slam", [board, Vector2i(4, 4)]) == null:
		return
	assert_true(BB.has_dew(board, 5, 4), "(5,4): goo removed, dew")
	assert_eq(board.underlay_id(4, 5), "OB10", "(4,5) still goo")
	assert_eq(board.underlay_hp(4, 5), 1, "(4,5): goo hp 2 -> 1")
	assert_false(BB.has_dew(board, 4, 5), "(4,5): no dew")
	assert_true(BB.has_dew(board, 3, 4) and BB.has_dew(board, 4, 3), "(3,4) and (4,3) get dew")


func test_IR53_feather_fan_gives_no_dew() -> void:
	var board: BoardModel = _board()
	BB.set_dew(board, 4, 4)
	BB.set_dew(board, 2, 2)
	if booster("feather_fan", [board]) == null:
		return
	_assert_dew_exactly(board, [Vector2i(4, 4), Vector2i(2, 2)], "Feather Fan")


func test_IR36_tail_slam_dew_goal_reaches_count_and_wins() -> void:
	# Moves 5; only goal OB04 count 10; dew at (4,4) and (0,8)..(7,8) = 9 cells. Tail Slam on (4,4) -> 13 cells,
	# the goal shows 10/10, a win once the board settles, moves 5.
	var board: BoardModel = _board()
	board.moves = 5
	BB.set_dew(board, 4, 4)
	for x in range(8):
		BB.set_dew(board, x, 8)
	var t: Variant = track_dew(board, [obstacle_goal("OB04", 10)])
	if t == null:
		return
	assert_eq(units(t, 0), 9, "9/10 at the start")
	var events: Variant = booster("tail_slam", [board, Vector2i(4, 4)])
	if events == null:
		return
	assert_eq(BB.dew_cells(board).size(), 13, "13 cells have dew")
	assert_eq(units(t, 0), 10, "10/10: stops at the count")
	assert_true(t.is_goal_done(0), "goal done")
	assert_eq(EV.count(events, "win"), 1, "a win once the board settles")
	assert_eq(board.moves, 5, "moves = 5 (IR-62)")
