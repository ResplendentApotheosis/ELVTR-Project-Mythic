# GUT tests for IR-105 (opening a water gourd; owner decision 15 Dec 2026, option C, GDD row 171): dew spreads to every
# playable cell within 2 steps (|dx| + |dy| <= 2, a diamond of up to 13 cells, the gourd's own cell included); goo takes
# one hit first and gets dew only if that hit removed it. Test numbers (T1 ...) are the numbered cases of IR-105.
# PROVISIONAL readings written to the spec's default, each test names its OQ: OQ-194 (distance), OQ-195 (several gourds),
# OQ-197 (moss). API: tests/API_CONTRACT.md section 31 (events `gourd_opened` and `dew_given`).
# Check: run the obstacle tests.
extends "res://tests/helpers/gourd_test_base.gd"


## The test 1 board: 9x9, goal OB04 count 81 with no dew yet, a gourd at (4,4), a row Rocket at (0,4). Returns [board, tracker].
func _t1() -> Array:
	var pair: Array = dew_goal_board()
	BB.put(pair[0], "R-", [[0, 4]])
	return pair


func test_IR105_T1_the_full_diamond_13_cells() -> void:
	var pair: Array = _t1()
	var board: BoardModel = pair[0]
	var t: Variant = pair[1]
	if t == null:
		return
	assert_eq(units(t, 0), 0, "0/81 before the move")
	var events: Array[BoardEvent] = MatchResolver.tap(board, Vector2i(0, 4))
	assert_eq(opened_cells(events), [Vector2i(4, 4)], "row 4 fires and the gourd opens")
	assert_dew_exactly(board, diamond(board, 4, 4), "the 13-cell diamond")
	assert_eq(BB.dew_cells(board).size(), 13)
	assert_eq(units(t, 0), 13, "goal 13/81")
	assert_eq(board.get_kind(4, 4), "plain", "after the settle (4,4) holds a piece")
	for x in range(9):
		assert_eq(board.get_kind(x, 4), "plain", "(%d,4) holds a (refilled) piece" % x)
	assert_eq(BB.empty_cells(board).size(), 0)


func test_IR105_T2_edge_of_the_board_6_cells() -> void:
	var board: BoardModel = gourd_board([Vector2i(0, 0)])
	BB.put(board, "R|", [[0, 4]])
	var events: Array[BoardEvent] = MatchResolver.tap(board, Vector2i(0, 4))
	assert_eq(opened_cells(events), [Vector2i(0, 0)], "a column Rocket in column 0 opens it")
	var want: Array = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 1), Vector2i(0, 2), Vector2i(1, 1)]
	assert_dew_exactly(board, want, "6 cells at the corner")


func test_IR105_T3_goo_blocks_12_cells() -> void:
	# Goo hp 1 under (3,3) and goo hp 2 under (5,5), no other goo or moss.
	var board: BoardModel = gourd_board()
	board.set_underlay(3, 3, "OB10", 1)
	board.set_underlay(5, 5, "OB10", 2)
	BB.put(board, "R-", [[0, 4]])
	MatchResolver.tap(board, Vector2i(0, 4))
	assert_false(board.underlay_id(3, 3) == "OB10" and board.underlay_hp(3, 3) > 0, "(3,3): the goo was hit and removed")
	assert_true(BB.has_dew(board, 3, 3), "(3,3): dew")
	assert_eq(board.underlay_id(5, 5), "OB10", "(5,5) still has goo")
	assert_eq(board.underlay_hp(5, 5), 1, "(5,5): goo hp 2 -> 1")
	assert_false(BB.has_dew(board, 5, 5), "(5,5): no dew")
	assert_eq(BB.dew_cells(board).size(), 12, "12 cells have dew: the other 11 plus (3,3)")
	for c in diamond(board, 4, 4):
		if c != Vector2i(5, 5):
			assert_true(BB.has_dew(board, c.x, c.y), "dew at %s" % c)


func test_IR105_T4_a_hole_does_not_cut_the_dew_PROVISIONAL_OQ194_option_A() -> void:
	# PROVISIONAL (OQ-194 option A: plain distance |dx| + |dy| <= 2, whatever lies between). (3,4) is not playable.
	var board: BoardModel = gourd_board()
	board.set_playable(3, 4, false)
	BB.put(board, "R-", [[0, 4]])
	MatchResolver.tap(board, Vector2i(0, 4))
	assert_false(BB.has_dew(board, 3, 4), "(3,4) is not a cell, so no dew")
	assert_true(BB.has_dew(board, 2, 4), "(2,4) (|dx| = 2) still has dew: the hole does not cut it (option B would give 11 cells)")
	assert_eq(BB.dew_cells(board).size(), 12, "12 cells have dew (13 minus the hole)")


func test_IR105_T5_obstacles_and_items_in_the_diamond_get_dew_but_no_hit() -> void:
	var board: BoardModel = gourd_board()
	board.add_content("OB02", 4, 3, 2)
	board.set_drop_item(3, 5, "OB11")
	BB.put(board, "R-", [[0, 4]])
	MatchResolver.tap(board, Vector2i(0, 4))
	assert_true(BB.has_dew(board, 4, 3), "the bramble's cell has dew")
	assert_true(BB.has_dew(board, 3, 5), "the drop item's cell has dew")
	assert_eq(board.content_id(4, 3), "OB02")
	assert_eq(board.content_hp(4, 3), 2, "the bramble is still 2 layers: a spread is not a hit")
	assert_eq(board.collected_count("OB11"), 0, "the item is not collected (IR-28, IR-30)")
	assert_eq(board.get_drop_item(3, 5), "OB11", "and is still on the board")
	assert_eq(BB.dew_cells(board).size(), 13, "13 cells have dew")


func test_IR105_T6_moss_in_the_diamond_gets_dew_underneath_PROVISIONAL_OQ197() -> void:
	# PROVISIONAL (OQ-197, spec default): the spread is not a hit, so the moss is untouched and dew goes under it.
	var board: BoardModel = gourd_board()
	board.set_overlay(3, 3, "OB03", 2)
	BB.put(board, "R-", [[0, 4]])
	MatchResolver.tap(board, Vector2i(0, 4))
	assert_true(BB.has_dew(board, 3, 3), "(3,3) has dew under the moss")
	assert_eq(board.overlay_id(3, 3), "OB03")
	assert_eq(board.overlay_hp(3, 3), 2, "moss hp 2 untouched")
	assert_eq(BB.dew_cells(board).size(), 13)


func test_IR105_T7_two_gourds_in_reading_order_PROVISIONAL_OQ195() -> void:
	# PROVISIONAL (OQ-195, spec default). Gourds (2,4) and (6,4), a row Rocket in row 4 opens both: `gourd_opened` (2,4), its
	# dew cells, `gourd_opened` (6,4), its dew cells; the diamonds share only (4,4): 25 cells with dew, goal 25/81.
	var pair: Array = dew_goal_board([Vector2i(2, 4), Vector2i(6, 4)])
	var board: BoardModel = pair[0]
	var t: Variant = pair[1]
	if t == null:
		return
	BB.put(board, "R-", [[0, 4]])
	var events: Array[BoardEvent] = MatchResolver.tap(board, Vector2i(0, 4))
	assert_eq(opened_cells(events), [Vector2i(2, 4), Vector2i(6, 4)], "top-most then left-most: (2,4) first")
	var i1: int = EV.index_of(events, "gourd_opened", 0)
	var i2: int = EV.index_of(events, "gourd_opened", 1)
	var first: Array = []
	var second: Array = []
	for i in range(events.size()):
		if events[i].type != "dew_given":
			continue
		if i > i1 and i < i2:
			first.append(events[i].cell)
		elif i > i2:
			second.append(events[i].cell)
	var d1: Array[Vector2i] = diamond(board, 2, 4)
	var d2: Array[Vector2i] = diamond(board, 6, 4)
	assert_true(EV.same_set(EV.to_set(first), EV.to_set(d1)), "between the two opened events: the dew of the first diamond, got %s" % [first])
	var rest: Array = []
	for c in d2:
		if not d1.has(c):
			rest.append(c)
	assert_true(EV.same_set(EV.to_set(second), EV.to_set(rest)), "after the second: the dew of the second diamond not already given, got %s" % [second])
	assert_eq(BB.dew_cells(board).size(), 25, "25 cells have dew")
	assert_eq(units(t, 0), 25, "goal 25/81 (a cell counts once)")


func test_IR105_T8_a_later_special_on_a_dewed_cell_spreads_the_gourds_dew_on() -> void:
	# CHANGED 18 Dec 2026 (OQ-208). After test 1: a column Rocket sitting on (4,3), a cell the gourd dewed, tapped in a later move
	# starts on dew, so by IR-53 all 9 cells of column 4 get dew (4 new: (4,0), (4,1), (4,7), (4,8)) -> 17 cells.
	var pair: Array = _t1()
	var board: BoardModel = pair[0]
	MatchResolver.tap(board, Vector2i(0, 4))
	assert_eq(BB.dew_cells(board).size(), 13, "13 cells after the opening")
	assert_true(BB.has_dew(board, 4, 3), "(4,3) was dewed by the gourd")
	board.set_piece(4, 3, "rocket_col", "R")
	MatchResolver.tap(board, Vector2i(4, 3))
	assert_eq(BB.dew_cells(board).size(), 17, "17 cells after the column Rocket")
	for y in range(9):
		assert_true(BB.has_dew(board, 4, y), "(4,%d) has dew" % y)


func test_IR105_T8_a_later_special_on_a_bare_cell_gives_no_dew() -> void:
	# IR-105 test 8, second half (CHANGED 18 Dec 2026): a column Rocket on (4,0), a bare cell, gives no dew: still 13 cells.
	var pair: Array = _t1()
	var board: BoardModel = pair[0]
	MatchResolver.tap(board, Vector2i(0, 4))
	board.set_piece(4, 0, "rocket_col", "R")
	MatchResolver.tap(board, Vector2i(4, 0))
	assert_eq(BB.dew_cells(board).size(), 13, "still 13 cells: the Rocket started on a bare cell")


func test_IR105_T9_the_opening_finishes_the_dew_goal() -> void:
	# The harness gives dew to every cell except the 13 cells of the gourd's diamond (68/81); the Rocket opens the gourd:
	# one `goal_done` right after the dew that finished it, before the first fall; the win comes after the settle.
	var board: BoardModel = gourd_board()
	BB.put(board, "R-", [[0, 4]])
	var bare: Array = diamond(board, 4, 4)
	BB.dew_level(board, bare)
	board.goals = ["OB04"]
	var t: Variant = track_dew(board, [obstacle_goal("OB04", 81)])
	if t == null:
		return
	assert_eq(units(t, 0), 68, "68/81 before the Rocket")
	var events: Array[BoardEvent] = MatchResolver.tap(board, Vector2i(0, 4))
	assert_eq(units(t, 0), 81, "81/81")
	assert_eq(EV.count(events, "goal_done"), 1, "exactly one goal done event")
	var i_goal: int = EV.index_of(events, "goal_done")
	assert_gt(i_goal, EV.index_of(events, "gourd_opened"), "after the gourd opened")
	assert_lt(i_goal, EV.index_of(events, "fall"), "before the first fall")
	assert_eq(EV.count(events, "win"), 1)
	assert_eq(events.back().type, "win", "the win comes after the settle")
