# GUT tests for dew and hero boosters (IR-36 + IR-53, GDD row 162; CHANGED 18 Dec 2026, OQ-208): a booster gives dew to every cell it covers
# only if its starting cell (the tapped cell, Tail Slam centre) had dew; Hoof Tap never adds dew by itself; Feather Fan gives none; goo blocks it.
# Peach Toss uses the IR-99 form peach_toss(board, cell, line) (API_CONTRACT.md 24). Check: run the GUT suite.
extends "res://tests/helpers/goal_test_base.gd"


func _board() -> BoardModel:
	var board: BoardModel = BB.blank()
	board.palette = BB.spread_palette()
	board.moves = 10
	return board


func _assert_dew_exactly(board: BoardModel, want: Array, why: String) -> void:
	var have: Array[Vector2i] = BB.dew_cells(board)
	assert_eq(have.size(), want.size(), "%s: %d cells have dew, got %s" % [why, want.size(), have])
	for c in want:
		assert_true(BB.has_dew(board, c.x, c.y), "%s: dew at %s" % [why, c])


func test_IR53_tail_slam_on_dew_gives_the_whole_3x3() -> void:
	# IR-53 test 18 (13 Dec 2026, OQ-162): dew under (4,4) only -> exactly the 9 cells (3-5, 3-5) have dew.
	var board: BoardModel = _board()
	BB.set_dew(board, 4, 4)
	var events: Variant = booster("tail_slam", [board, Vector2i(4, 4)])
	if events == null:
		return
	_assert_dew_exactly(board, EV.rect_cells(3, 3, 5, 5), "Tail Slam")
	assert_eq(board.moves, 10, "moves unchanged (IR-62)")


func test_IR53_tail_slam_next_to_dew_not_on_it_gives_no_dew() -> void:
	var board: BoardModel = _board()
	BB.set_dew(board, 4, 2)
	if booster("tail_slam", [board, Vector2i(4, 4)]) == null:
		return
	_assert_dew_exactly(board, [Vector2i(4, 2)], "Tail Slam next to dew")


func test_IR53_peach_toss_row_gives_the_whole_row() -> void:
	# IR-53 test 20: dew under (5,2) only (a plain piece there), tapped on (5,2) -> all 9 cells of row 2 have dew.
	var board: BoardModel = _board()
	BB.set_dew(board, 5, 2)
	if dash(board, Vector2i(5, 2), "row") == null:
		return
	_assert_dew_exactly(board, EV.row_cells(2), "Peach Toss row 2")


func test_IR53_peach_toss_diagonal_on_dew_gives_all_nine_diagonal_cells() -> void:
	# IR-53 test 21: the diagonal (0,0)..(8,8) is the "\" choice (diag_down_right) from any cell (k,k). Dew under (4,4) only.
	var board: BoardModel = _board()
	BB.set_dew(board, 4, 4)
	if dash(board, Vector2i(4, 4), "diag_down_right") == null:
		return
	var want: Array[Vector2i] = []
	for k in range(9):
		want.append(Vector2i(k, k))
	_assert_dew_exactly(board, want, "Peach Toss diagonal")
	assert_eq(board.moves, 10, "moves unchanged (IR-62)")


func test_IR53_peach_toss_diagonal_with_dew_off_the_diagonal_gives_no_new_dew() -> void:
	# IR-53 test 21 (second half): dew under (4,3) only (not on the diagonal) -> no new dew.
	var board: BoardModel = _board()
	BB.set_dew(board, 4, 3)
	if dash(board, Vector2i(2, 2), "diag_down_right") == null:
		return
	_assert_dew_exactly(board, [Vector2i(4, 3)], "Peach Toss diagonal, dew off the line")


func test_IR53_hoof_tap_never_gives_new_dew() -> void:
	var board: BoardModel = _board()
	BB.set_dew(board, 4, 3)
	if booster("hoof_tap", [board, Vector2i(4, 4)]) == null:
		return
	_assert_dew_exactly(board, [Vector2i(4, 3)], "Hoof Tap on a cell next to dew")
	if booster("hoof_tap", [board, Vector2i(4, 3)]) == null:
		return
	_assert_dew_exactly(board, [Vector2i(4, 3)], "Hoof Tap on the dew cell itself")


func test_IR53_hoof_tap_that_sets_off_a_rocket_on_dew_lets_the_rocket_give_its_whole_row_dew() -> void:
	# IR-53 test 23 (CHANGED 18 Dec 2026, OQ-208): dew under (0,2) only; row Rocket at (0,2). The booster gives no new dew (one
	# cell, already dewy); the set-off Rocket starts on (0,2), which had dew, so all 9 cells of row 2 have dew.
	var board: BoardModel = _board()
	BB.set_dew(board, 0, 2)
	BB.put(board, "R-", [[0, 2]])
	if booster("hoof_tap", [board, Vector2i(0, 2)]) == null:
		return
	_assert_dew_exactly(board, EV.row_cells(2), "Hoof Tap on a Rocket on dew")


func test_IR53_hoof_tap_that_sets_off_a_rocket_not_on_dew_gives_no_dew() -> void:
	# IR-53 test 23, second half: dew under (5,2) only (not under the Rocket) -> the Rocket gives no dew; no new dew.
	var board: BoardModel = _board()
	BB.set_dew(board, 5, 2)
	BB.put(board, "R-", [[0, 2]])
	if booster("hoof_tap", [board, Vector2i(0, 2)]) == null:
		return
	_assert_dew_exactly(board, [Vector2i(5, 2)], "Hoof Tap on a Rocket on a bare cell")


func test_IR53_T38_tail_slam_with_dew_in_the_3x3_but_not_at_the_centre_gives_no_dew() -> void:
	# IR-53 test 38 (NEW 18 Dec 2026): dew under (5,4) only; Tail Slam centred on (4,4) -> no new dew.
	var board: BoardModel = _board()
	BB.set_dew(board, 5, 4)
	if booster("tail_slam", [board, Vector2i(4, 4)]) == null:
		return
	_assert_dew_exactly(board, [Vector2i(5, 4)], "Tail Slam, dew not at the centre")


func test_IR53_T38_peach_toss_with_dew_on_the_line_but_not_at_the_tapped_cell_gives_no_dew() -> void:
	# IR-53 tests 20 and 38 (CHANGED 18 Dec 2026): dew under (5,2) only; tapped on (3,2), line row 2 -> no new dew.
	var board: BoardModel = _board()
	BB.set_dew(board, 5, 2)
	if dash(board, Vector2i(3, 2), "row") == null:
		return
	_assert_dew_exactly(board, [Vector2i(5, 2)], "Peach Toss tapped on a bare cell")


func test_IR53_peach_toss_diagonal_with_dew_on_the_line_but_not_at_the_tapped_cell_gives_no_dew() -> void:
	# IR-53 test 21, third case (CHANGED 18 Dec 2026): dew under (2,2) only, tapped on (4,4) -> no new dew.
	var board: BoardModel = _board()
	BB.set_dew(board, 2, 2)
	if dash(board, Vector2i(4, 4), "diag_down_right") == null:
		return
	_assert_dew_exactly(board, [Vector2i(2, 2)], "Peach Toss diagonal tapped on a bare cell")


## IR-53 test 45 board: Orb at `orb`, R (most common) at 4 cells outside column 4 so the Hoof Tap's fall does not move them.
func _orb_board(orb: Vector2i) -> BoardModel:
	var board: BoardModel = _board()
	BB.put(board, "O", [[orb.x, orb.y]])
	BB.put(board, "R", [[1, 1], [7, 7], [2, 6], [6, 2]])
	BB.set_dew(board, 4, 4)
	return board


func test_IR53_T45_hoof_tap_on_a_jade_orb_on_dew_gives_every_cleared_cell_dew() -> void:
	# IR-53 test 45 (NEW 18 Dec 2026): dew under (4,4) only; Orb at (4,4). The Orb's colour clear starts on (4,4) (dew), so every
	# cell it clears has dew: the 4 R cells and (4,4) = 5 cells.
	var board: BoardModel = _orb_board(Vector2i(4, 4))
	if booster("hoof_tap", [board, Vector2i(4, 4)]) == null:
		return
	_assert_dew_exactly(board, [Vector2i(4, 4), Vector2i(1, 1), Vector2i(7, 7), Vector2i(2, 6), Vector2i(6, 2)], "Orb clear started on dew")


func test_IR53_T45_hoof_tap_on_a_jade_orb_not_on_dew_gives_no_new_dew() -> void:
	# IR-53 test 45, second half: the Orb at (5,5), no dew under it (dew under (4,4) only) -> no new dew.
	var board: BoardModel = _orb_board(Vector2i(5, 5))
	if booster("hoof_tap", [board, Vector2i(5, 5)]) == null:
		return
	_assert_dew_exactly(board, [Vector2i(4, 4)], "Orb clear started on a bare cell")


func test_IR53_booster_onto_goo_takes_its_hit_first() -> void:
	# IR-53 test 24: 3x3 minus the goo cell that survives = 8 cells.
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
	assert_eq(BB.dew_cells(board).size(), 8, "8 cells with dew in total")


func test_IR53_feather_fan_gives_no_dew() -> void:
	var board: BoardModel = _board()
	BB.set_dew(board, 4, 4)
	BB.set_dew(board, 2, 2)
	if booster("feather_fan", [board]) == null:
		return
	_assert_dew_exactly(board, [Vector2i(4, 4), Vector2i(2, 2)], "Feather Fan")


func test_IR36_tail_slam_dew_goal_reaches_count_and_wins() -> void:
	# IR-36 Tail Slam dew test (rewritten 17 Dec 2026): moves 5; a 5x5 board, all 25 cells playable; only goal OB04
	# count 25 (every playable cell, IR-61); dew on 17 cells: (2,2) and the 16 cells outside x 1-3, y 1-3 (17/25).
	# Tail Slam centred on (2,2) clears the piece on (2,2), a dew cell, so all 9 cells (1-3, 1-3) get dew -> 25/25, a
	# win once the board settles, moves 5 (IR-62). The coins side is in tests/greybox/test_level_session_tail_slam_ir97.gd.
	var board: BoardModel = BB.blank(5, 5)
	board.palette = BB.spread_palette()
	board.moves = 5
	var bare: Array = []
	for y in range(1, 4):
		for x in range(1, 4):
			if Vector2i(x, y) != Vector2i(2, 2):
				bare.append(Vector2i(x, y))
	assert_eq(BB.dew_level(board, bare), 17, "precondition: 17 cells have dew")
	var t: Variant = track_dew(board, [obstacle_goal("OB04", 25)])
	if t == null:
		return
	assert_eq(units(t, 0), 17, "17/25 at the start")
	var events: Variant = booster("tail_slam", [board, Vector2i(2, 2)])
	if events == null:
		return
	assert_eq(BB.dew_cells(board).size(), 25, "every cell has dew (the 3x3 gave 8 new ones)")
	assert_eq(units(t, 0), 25, "25/25")
	assert_true(t.is_goal_done(0), "goal done")
	assert_eq(EV.count(events, "win"), 1, "a win once the board settles")
	assert_eq(board.moves, 5, "moves = 5 (IR-62)")
