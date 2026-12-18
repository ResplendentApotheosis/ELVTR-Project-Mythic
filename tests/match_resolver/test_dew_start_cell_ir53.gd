# GUT tests for IR-53 tests 33 to 47 (NEW 18 Dec 2026, OQ-208, GDD row 162 option B): a special, combo or hero booster gives dew
# only if the cell where it STARTS had dew before it started. Covers each special type starting on dew vs not, the start cell of
# swapped combos, set-off chains at their own turn, converted specials, Orb swaps, Crane take-off vs landing, goo, a gourd.
# Tests 38 and 45 (boosters) are in tests/boosters/test_dew_boosters_ir53_ir36.gd; 7b/7c/49 in test_crane_firecracker_ir91.gd;
# the Crane + Rocket negatives in test_crane_rocket_ir93.gd; the event tests (48) in tests/obstacles/test_dew_given_event_ir53.gd.
# PROVISIONAL readings used: OQ-209 (a) Orb swap start cell, (b) set-off specials measured at their own turn, (c) Crane + Crane.
# Pure logic. Check: run the GUT suite; every test here is named after IR-53.
extends "res://tests/helpers/gourd_test_base.gd"

const OR := preload("res://tests/helpers/orb_rocket.gd")


func _board() -> BoardModel:
	var board: BoardModel = BB.blank()
	board.palette = BB.spread_palette()
	board.moves = 10
	return board


func _union(lists: Array) -> Array:
	return EV.union(lists).keys()


func test_IR53_T33_a_rocket_that_starts_on_a_bare_cell_gives_no_dew_whatever_it_passes_over() -> void:
	var board: BoardModel = _board()
	BB.set_dew(board, 5, 2)
	BB.put(board, "R-", [[0, 2]])
	MatchResolver.tap(board, Vector2i(0, 2))
	assert_dew_exactly(board, [Vector2i(5, 2)], "row 2 cleared, no new dew")


func test_IR53_T34_a_column_rocket_on_dew_gives_the_whole_column() -> void:
	var board: BoardModel = _board()
	BB.set_dew(board, 3, 6)
	BB.put(board, "R|", [[3, 6]])
	MatchResolver.tap(board, Vector2i(3, 6))
	assert_dew_exactly(board, EV.col_cells(3), "column 3")


func test_IR53_T34_a_rocket_swapped_onto_a_bare_cell_gives_no_dew() -> void:
	# Dew under (3,6) only; the Rocket is swapped with a plain piece at (4,6): it now sits on (4,6), which has no dew.
	var board: BoardModel = _board()
	BB.set_dew(board, 3, 6)
	BB.put(board, "R|", [[3, 6]])
	MatchResolver.swap(board, Vector2i(3, 6), Vector2i(4, 6))
	assert_dew_exactly(board, [Vector2i(3, 6)], "the cell it sits on when it fires is bare")


func test_IR53_T34_a_rocket_swapped_onto_a_dew_cell_gives_the_whole_column_of_its_new_cell() -> void:
	var board: BoardModel = _board()
	BB.set_dew(board, 4, 6)
	BB.put(board, "R|", [[3, 6]])
	MatchResolver.swap(board, Vector2i(3, 6), Vector2i(4, 6))
	assert_dew_exactly(board, EV.col_cells(4), "column 4: the cell it sits on when it fires (IR-39)")


func test_IR53_T35_a_set_off_rocket_uses_its_own_start_cell_not_the_combos() -> void:
	# Test 17's board with dew under (7,4) only (the column Rocket's own cell): the combo starts bare, gives none; the set-off
	# column Rocket fires from (7,4), which had dew before its turn -> exactly the 9 cells of column 7 (PROVISIONAL, OQ-209 (b)).
	var board: BoardModel = _board()
	BB.set_dew(board, 7, 4)
	BB.put(board, "R-", [[4, 4]])
	BB.put(board, "R|", [[4, 5]])
	BB.put(board, "B|", [[7, 4]])
	MatchResolver.swap(board, Vector2i(4, 5), Vector2i(4, 4))
	assert_dew_exactly(board, EV.col_cells(7), "column 7 only")


func test_IR53_T36_a_firecracker_with_dew_inside_the_blast_but_not_under_it_gives_none() -> void:
	var board: BoardModel = _board()
	BB.set_dew(board, 5, 4)
	BB.put(board, "RF", [[4, 4]])
	MatchResolver.tap(board, Vector2i(4, 4))
	assert_dew_exactly(board, [Vector2i(5, 4)], "no new dew")


func test_IR53_T37_chain_of_converted_rockets_each_looks_at_its_own_cell_at_its_own_turn() -> void:
	# PROVISIONAL (OQ-209 (b)). Orb (8,0), row Rocket (7,0); R only at (0,5), (4,5) and in columns 7 and 8. Dew under (0,5) only.
	# Draws in firing order (lowest first, then left-most): (8,7), (7,6), (0,5), (4,5), (8,3), (7,2) -> (0,5) row, all others column.
	var cells: Array = [[0, 5], [4, 5], [8, 7], [7, 6], [8, 3], [7, 2]]
	var board: BoardModel = _board()
	BB.put(board, "R", cells)
	BB.put(board, "O", [[8, 0]])
	BB.put(board, "z-", [[7, 0]])
	BB.set_dew(board, 0, 5)
	assert_true(OR.stub(board, [OR.COL, OR.COL, OR.ROW, OR.COL, OR.COL, OR.COL]), "stub hook exists (API_CONTRACT section 32)")
	MatchResolver.swap(board, Vector2i(7, 0), Vector2i(8, 0))
	assert_dew_exactly(board, _union([EV.row_cells(5), EV.col_cells(4)]), "row 5 and column 4: 17 cells")


func test_IR53_T37_dew_under_none_of_the_converted_cells_gives_no_dew() -> void:
	var board: BoardModel = _board()
	BB.put(board, "R", [[0, 5], [4, 5], [8, 7], [7, 6], [8, 3], [7, 2]])
	BB.put(board, "O", [[8, 0]])
	BB.put(board, "z-", [[7, 0]])
	BB.set_dew(board, 8, 8)
	assert_true(OR.stub(board, [OR.COL, OR.COL, OR.ROW, OR.COL, OR.COL, OR.COL]), "stub hook exists (API_CONTRACT section 32)")
	MatchResolver.swap(board, Vector2i(7, 0), Vector2i(8, 0))
	assert_dew_exactly(board, [Vector2i(8, 8)], "no Rocket gives dew")


func test_IR53_orb_plus_firecracker_each_converted_firecracker_has_its_own_start_cell() -> void:
	# Orb (8,0), Firecracker (7,0); R at (4,4) and (1,1) only; dew under (4,4) only: the (4,4) Firecracker blasts its 3x3 with dew,
	# the (1,1) one starts bare and gives none -> exactly the 9 cells (3-5, 3-5).
	var board: BoardModel = _board()
	BB.put(board, "R", [[4, 4], [1, 1]])
	BB.put(board, "O", [[8, 0]])
	BB.put(board, "zF", [[7, 0]])
	BB.set_dew(board, 4, 4)
	MatchResolver.swap(board, Vector2i(7, 0), Vector2i(8, 0))
	assert_dew_exactly(board, EV.rect_cells(3, 3, 5, 5), "the first converted Firecracker's 3x3 only")


func test_IR53_T39_crane_tap_gives_dew_to_its_take_off_cell_and_landing_cell_if_the_take_off_cell_had_dew() -> void:
	var board: BoardModel = _board()
	board.add_content("OB02", 6, 2, 1)
	board.goals = ["OB02"]
	track(board, [obstacle_goal("OB02", 1)])
	BB.put(board, "GC", [[4, 4]])
	BB.set_dew(board, 4, 4)
	var events: Array[BoardEvent] = MatchResolver.tap(board, Vector2i(4, 4))
	assert_eq(EV.cells_of(events, "crane_landing"), [Vector2i(6, 2)], "lands on the bramble")
	assert_dew_exactly(board, [Vector2i(4, 4), Vector2i(6, 2)], "take-off and landing cells")


func test_IR53_T39_crane_tap_from_a_bare_cell_gives_no_dew() -> void:
	var board: BoardModel = _board()
	board.add_content("OB02", 6, 2, 1)
	board.goals = ["OB02"]
	track(board, [obstacle_goal("OB02", 1)])
	BB.put(board, "GC", [[4, 4]])
	BB.set_dew(board, 3, 3)
	MatchResolver.tap(board, Vector2i(4, 4))
	assert_dew_exactly(board, [Vector2i(3, 3)], "no new dew: the level has no dew goal, so the landing gives none either")


func _crane_crane_board(dew_cell: Vector2i) -> BoardModel:
	var board: BoardModel = _board()
	for c in [[0, 0], [8, 0], [8, 8]]:
		board.add_content("OB02", c[0], c[1], 1)
	board.goals = ["OB02"]
	track(board, [obstacle_goal("OB02", 3)])
	BB.put(board, "GC", [[4, 4]])
	BB.put(board, "YC", [[4, 5]])
	BB.set_dew(board, dew_cell.x, dew_cell.y)
	return board


func test_IR53_T40_crane_plus_crane_with_dew_under_the_launch_cell_gives_dew_to_l_and_the_three_landings() -> void:
	var board: BoardModel = _crane_crane_board(Vector2i(4, 4))
	MatchResolver.swap(board, Vector2i(4, 5), Vector2i(4, 4))
	assert_dew_exactly(board, [Vector2i(4, 4), Vector2i(0, 0), Vector2i(8, 0), Vector2i(8, 8)], "L and the 3 landing cells")


func test_IR53_T40_crane_plus_crane_with_dew_under_the_other_swapped_cell_gives_none() -> void:
	# PROVISIONAL (OQ-209 (c)): the other swapped cell A, (4,5), only emptied, counts for nothing.
	var board: BoardModel = _crane_crane_board(Vector2i(4, 5))
	MatchResolver.swap(board, Vector2i(4, 5), Vector2i(4, 4))
	assert_dew_exactly(board, [Vector2i(4, 5)], "no new dew")


func test_IR53_T42_orb_tap_with_dew_under_a_cleared_cell_but_not_under_the_orb_gives_none() -> void:
	var board: BoardModel = _board()
	BB.put(board, "O", [[0, 0]])
	BB.put(board, "R", [[4, 4], [4, 5], [7, 7]])
	BB.set_dew(board, 4, 4)
	MatchResolver.tap(board, Vector2i(0, 0))
	assert_dew_exactly(board, [Vector2i(4, 4)], "no new dew")


func _orb_swap_board(dew_cell: Vector2i) -> BoardModel:
	var board: BoardModel = _board()
	BB.put(board, "O", [[4, 4]])
	BB.put(board, "B", [[5, 4], [1, 1], [7, 7]])
	BB.set_dew(board, dew_cell.x, dew_cell.y)
	return board


func test_IR53_T43_orb_swapped_with_a_plain_piece_starts_on_the_cell_it_sits_on_after_the_swap() -> void:
	# PROVISIONAL (OQ-209 (a)). Swap (5,4)->(4,4): the Orb now sits on (5,4), the B on (4,4). Dew under (5,4) only.
	var board: BoardModel = _orb_swap_board(Vector2i(5, 4))
	MatchResolver.swap(board, Vector2i(5, 4), Vector2i(4, 4))
	assert_dew_exactly(board, [Vector2i(5, 4), Vector2i(4, 4), Vector2i(1, 1), Vector2i(7, 7)], "every cell that held a B, and (5,4)")


func test_IR53_T43_orb_swapped_with_a_plain_piece_with_dew_under_its_old_cell_gives_none() -> void:
	var board: BoardModel = _orb_swap_board(Vector2i(4, 4))
	MatchResolver.swap(board, Vector2i(5, 4), Vector2i(4, 4))
	assert_dew_exactly(board, [Vector2i(4, 4)], "no new dew")


func _orb_crane_board(dew_cells: Array) -> BoardModel:
	var board: BoardModel = _board()
	BB.put(board, "R", [[0, 8], [2, 7]])
	BB.put(board, "O", [[4, 4]])
	BB.put(board, "zC", [[4, 5]])
	board.add_content("OB02", 0, 0, 1)
	board.add_content("OB02", 8, 0, 1)
	board.goals = ["OB02"]
	track(board, [obstacle_goal("OB02", 2)])
	for c in dew_cells:
		BB.set_dew(board, c.x, c.y)
	return board


func test_IR53_T44_orb_plus_crane_each_converted_crane_uses_its_own_take_off_cell() -> void:
	var board: BoardModel = _orb_crane_board([Vector2i(0, 8)])
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(4, 5), Vector2i(4, 4))
	assert_eq(EV.cells_of(events, "crane_takeoff")[0], Vector2i(0, 8), "the first converted Crane takes off from (0,8)")
	assert_eq(EV.cells_of(events, "crane_landing")[0], Vector2i(0, 0), "and lands on (0,0)")
	assert_dew_exactly(board, [Vector2i(0, 8), Vector2i(0, 0)], "the take-off and landing cells of the first Crane only")


func test_IR53_T44_orb_plus_crane_dew_under_the_used_up_cells_gives_none() -> void:
	for dew_cell in [Vector2i(4, 4), Vector2i(4, 5)]:
		var board: BoardModel = _orb_crane_board([dew_cell])
		MatchResolver.swap(board, Vector2i(4, 5), Vector2i(4, 4))
		assert_dew_exactly(board, [dew_cell], "dew under %s (used up): no new dew" % dew_cell)


func test_IR53_T46_a_water_gourd_then_a_rocket_that_starts_on_a_bare_cell_adds_nothing() -> void:
	var pair: Array = dew_goal_board()
	var board: BoardModel = pair[0]
	BB.put(board, "R-", [[0, 4]])
	MatchResolver.tap(board, Vector2i(0, 4))
	assert_eq(BB.dew_cells(board).size(), 13, "the gourd's diamond only")


func test_IR53_T46_a_later_rocket_on_a_cell_the_gourd_dewed_spreads_over_its_row() -> void:
	var pair: Array = dew_goal_board()
	var board: BoardModel = pair[0]
	BB.put(board, "R-", [[0, 4]])
	MatchResolver.tap(board, Vector2i(0, 4))
	assert_true(BB.has_dew(board, 3, 3), "(3,3) is in the diamond")
	board.set_piece(3, 3, "rocket_row", "R")
	MatchResolver.tap(board, Vector2i(3, 3))
	assert_eq(BB.dew_cells(board).size(), 19, "6 new cells in row 3: 19 in all")
	for x in range(9):
		assert_true(BB.has_dew(board, x, 3), "(%d,3) has dew" % x)


func _t47_board(goo_hp: int) -> BoardModel:
	var board: BoardModel = _board()
	BB.set_dew(board, 4, 5)
	BB.put(board, "R-", [[4, 4]])
	BB.put(board, "R|", [[4, 5]])
	BB.put(board, "B|", [[7, 4]])
	board.set_underlay(7, 4, "OB10", goo_hp)
	return board


func test_IR53_T47_goo_under_a_set_off_rockets_cell_removed_by_the_combo_lets_it_spread() -> void:
	# PROVISIONAL (OQ-209 (b)). The combo covers (7,4): goo hp 1 removed, (7,4) gets dew, so the column Rocket starts on dew.
	var board: BoardModel = _t47_board(1)
	MatchResolver.swap(board, Vector2i(4, 5), Vector2i(4, 4))
	assert_dew_exactly(board, _union([EV.row_cells(4), EV.col_cells(4), EV.col_cells(7)]), "25 cells")


func test_IR53_T47_goo_that_survives_the_combo_blocks_the_dew_and_the_rocket_gives_none() -> void:
	var board: BoardModel = _t47_board(2)
	MatchResolver.swap(board, Vector2i(4, 5), Vector2i(4, 4))
	assert_false(BB.has_dew(board, 7, 4), "(7,4): goo survived the combo's hit, no dew")
	var want: Array = _union([EV.row_cells(4), EV.col_cells(4)])
	want.erase(Vector2i(7, 4))
	assert_dew_exactly(board, want, "row 4 and column 4 minus (7,4); the column Rocket started bare")
