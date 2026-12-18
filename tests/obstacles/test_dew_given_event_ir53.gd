# GUT tests for the `dew_given` report event (IR-53 report event block, tests 29-31; IR-105 tests 1 and 10; OQ-207: a booster
# reports "special"). One test per source, no event when nothing is new, order, a level with no dew, same seed same list.
# Presentation only: no rule changes. API: tests/API_CONTRACT.md section 34. Check: run the obstacle tests.
extends "res://tests/helpers/dew_event_base.gd"


# ---------------------------------------------------------------- one test per source

func test_IR53_T29_match_reports_the_two_new_cells_with_source_match() -> void:
	var board: BoardModel = _board()
	BB.set_dew(board, 3, 5)
	BB.put(board, "R", [[2, 5], [4, 5], [3, 6]])
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(3, 6), Vector2i(3, 5))
	assert_given(events, "match", [Vector2i(2, 5), Vector2i(4, 5)], "3-match on dew (3,5)")
	assert_eq(EV.count(events, "dew_given"), 2, "exactly 2 events in all, none for (3,5) (already dewy)")
	var i_match: int = EV.index_of(events, "match")
	var i_clear: int = EV.index_of(events, "clear")
	var i_fall: int = EV.index_of(events, "fall")
	for e in given(events):
		var i: int = events.find(e)
		assert_gt(i, i_match, "after the match event")
		assert_gt(i, i_clear, "after the clear event")
		assert_lt(i, i_fall, "before the first fall")


func test_IR53_T30_rocket_reports_the_eight_new_cells_with_source_special() -> void:
	var board: BoardModel = _board()
	BB.set_dew(board, 0, 2)   # CHANGED 18 Dec 2026 (OQ-208): dew under the Rocket's own cell
	BB.put(board, "R-", [[0, 2]])
	var before: int = BB.dew_cells(board).size()
	var events: Array[BoardEvent] = MatchResolver.tap(board, Vector2i(0, 2))
	var want: Array = []
	for x in [1, 2, 3, 4, 5, 6, 7, 8]:
		want.append(Vector2i(x, 2))
	assert_given(events, "special", want, "row Rocket on row 2")
	assert_eq(EV.count(events, "dew_given"), 8, "8 events in all, none with another source")
	assert_eq(before, 1)
	assert_eq(BB.dew_cells(board).size(), 9, "the dew count rises from 1 to 9")
	var i_fire: int = EV.index_of(events, "rocket_fire")
	var i_clear: int = EV.index_of(events, "clear")
	var i_fall: int = EV.index_of(events, "fall")
	for e in given(events):
		var i: int = events.find(e)
		assert_gt(i, i_fire, "after the rocket_fire event")
		assert_gt(i, i_clear, "after the clear event")
		assert_lt(i, i_fall, "before the first fall")


func test_IR53_tail_slam_reports_special_OQ207() -> void:
	# OQ-207 (answered): boosters use "special". Dew under (4,4) only; Tail Slam on (4,4) -> 8 new cells of the 3x3.
	var board: BoardModel = _board()
	BB.set_dew(board, 4, 4)
	var events: Variant = booster("tail_slam", [board, Vector2i(4, 4)])
	if events == null:
		return
	var want: Array = EV.rect_cells(3, 3, 5, 5)
	want.erase(Vector2i(4, 4))
	assert_given(events, "special", want, "Tail Slam on dew")
	assert_eq(EV.count(events, "dew_given"), 8, "8 events, all 'special'")
	assert_dew_order(events, "Tail Slam")


func test_IR53_orb_tap_reports_special() -> void:
	# IR-53 tests 8 and 48 (CHANGED 18 Dec 2026): the Orb tap uses source "special" (OQ-207); dew under the Orb's own cell (0,0).
	var board: BoardModel = _board()
	BB.put(board, "O", [[0, 0]])
	BB.put(board, "R", [[4, 4], [4, 5], [7, 7]])
	BB.put(board, "Y", [[4, 3], [5, 4]])
	BB.set_dew(board, 0, 0)
	var events: Array[BoardEvent] = MatchResolver.tap(board, Vector2i(0, 0))
	assert_given(events, "special", [Vector2i(4, 4), Vector2i(4, 5), Vector2i(7, 7)], "Orb tap")
	assert_eq(EV.count(events, "dew_given"), 3, "3 events: (0,0) already had dew")


func test_IR53_T26_crane_landing_reports_one_event_at_6_2() -> void:
	# Test 26 board: 71 cells with dew; the 10 without are (6,2) (holding Y) and column 0. Crane at (6,5) on dew.
	var board: BoardModel = _board()
	BB.put(board, "GC", [[6, 5]])
	BB.put(board, "Y", [[6, 2]])
	var bare: Array = [Vector2i(6, 2)]
	for y in range(9):
		bare.append(Vector2i(0, y))
	BB.dew_level(board, bare)
	board.goals = ["OB04"]
	var events: Array[BoardEvent] = MatchResolver.tap(board, Vector2i(6, 5))
	assert_eq(EV.cells_of(events, "crane_landing"), [Vector2i(6, 2)], "the Crane lands on (6,2)")
	assert_eq(EV.count(events, "dew_given"), 1, "exactly one dew_given")
	assert_given(events, "special", [Vector2i(6, 2)], "Crane landing")
	assert_gt(EV.index_of(events, "dew_given"), EV.index_of(events, "crane_landing"), "after the landing")
	assert_lt(EV.index_of(events, "dew_given"), EV.index_of(events, "fall"), "before the first fall")


func test_IR105_T1_gourd_reports_13_gourd_events() -> void:
	var pair: Array = dew_goal_board()
	var board: BoardModel = pair[0]
	BB.put(board, "R-", [[0, 4]])
	var events: Array[BoardEvent] = MatchResolver.tap(board, Vector2i(0, 4))
	assert_eq(EV.count(events, "gourd_opened"), 1)
	assert_given(events, "gourd", diamond(board, 4, 4), "the 13-cell diamond")
	assert_eq(EV.count(events, "dew_given"), 13, "13 events in all (the Rocket adds none: its dew is not 'before')")
	var i_open: int = EV.index_of(events, "gourd_opened")
	var i_fall: int = EV.index_of(events, "fall")
	for e in given(events):
		var i: int = events.find(e)
		assert_gt(i, i_open, "after gourd_opened")
		assert_lt(i, i_fall, "before the first fall")


func test_IR105_T10_goo_board_reports_12_gourd_events() -> void:
	var board: BoardModel = gourd_board()
	board.set_underlay(3, 3, "OB10", 1)
	board.set_underlay(5, 5, "OB10", 2)
	BB.put(board, "R-", [[0, 4]])
	var events: Array[BoardEvent] = MatchResolver.tap(board, Vector2i(0, 4))
	var want: Array = diamond(board, 4, 4)
	want.erase(Vector2i(5, 5))
	assert_given(events, "gourd", want, "test 3 board: 12 cells, not (5,5)")


func test_IR105_T10_a_later_rocket_reports_four_special_events() -> void:
	var pair: Array = dew_goal_board()
	var board: BoardModel = pair[0]
	BB.put(board, "R-", [[0, 4]])
	MatchResolver.tap(board, Vector2i(0, 4))
	board.set_piece(4, 3, "rocket_col", "R")   # CHANGED 18 Dec 2026 (OQ-208): starts on (4,3), a cell the gourd dewed
	var events: Array[BoardEvent] = MatchResolver.tap(board, Vector2i(4, 3))
	assert_given(events, "special", [Vector2i(4, 0), Vector2i(4, 1), Vector2i(4, 7), Vector2i(4, 8)], "later column Rocket")
	assert_eq(EV.count(events, "dew_given"), 4, "the 5 already-dewy cells of the column get none")


func test_IR105_T10_two_gourds_each_event_sits_between_its_opening_and_the_next() -> void:
	var pair: Array = dew_goal_board([Vector2i(2, 4), Vector2i(6, 4)])
	var board: BoardModel = pair[0]
	BB.put(board, "R-", [[0, 4]])
	var events: Array[BoardEvent] = MatchResolver.tap(board, Vector2i(0, 4))
	var i1: int = EV.index_of(events, "gourd_opened", 0)
	var i2: int = EV.index_of(events, "gourd_opened", 1)
	assert_true(i1 > -1 and i2 > i1, "two openings in order")
	var first: int = 0
	var second: int = 0
	for i in range(events.size()):
		if events[i].type != "dew_given":
			continue
		assert_eq(String(events[i].data.get("source", "")), "gourd")
		if i > i1 and i < i2:
			first += 1
		elif i > i2:
			second += 1
		else:
			fail_test("dew_given at %d is before the first gourd_opened" % i)
	assert_eq(first, 13, "13 events for the first gourd")
	assert_eq(second, 12, "12 new events for the second (the diamonds share (4,4))")


func test_IR53_gourd_and_special_in_one_move_gourd_events_first_no_cell_twice() -> void:
	# Gourd at (4,4) plus dew already under (0,4), the row Rocket's own cell (CHANGED 18 Dec 2026, OQ-208): the Rocket starts on dew, so it spreads over the row
	# too. The gourd's 13 events come first ("gourd"); the row cells the diamond did not reach, (1,4), (7,4), (8,4), follow as "special".
	var board: BoardModel = gourd_board()
	BB.set_dew(board, 0, 4)
	BB.put(board, "R-", [[0, 4]])
	var events: Array[BoardEvent] = MatchResolver.tap(board, Vector2i(0, 4))
	assert_given(events, "gourd", diamond(board, 4, 4), "the gourd's diamond")
	assert_given(events, "special", [Vector2i(1, 4), Vector2i(7, 4), Vector2i(8, 4)], "the rest of the row")
	var last_gourd: int = -1
	var first_special: int = 9999
	for i in range(events.size()):
		if events[i].type != "dew_given":
			continue
		if events[i].data.get("source", "") == "gourd":
			last_gourd = i
		else:
			first_special = mini(first_special, i)
	assert_lt(last_gourd, first_special, "every gourd event comes before the special ones")
	assert_gt(EV.index_of(events, "dew_given"), EV.index_of(events, "gourd_opened"), "the first splash follows gourd_opened")


# ---------------------------------------------------------------- no event when nothing is new

func test_IR53_T31_goo_and_already_dewy_cells_get_no_event() -> void:
	# Dew under (4,4); goo hp 1 under (5,4), goo hp 2 under (4,5); Tail Slam on (4,4).
	var board: BoardModel = _board()
	BB.set_dew(board, 4, 4)
	board.set_underlay(5, 4, "OB10", 1)
	board.set_underlay(4, 5, "OB10", 2)
	var events: Variant = booster("tail_slam", [board, Vector2i(4, 4)])
	if events == null:
		return
	var want: Array = EV.rect_cells(3, 3, 5, 5)
	want.erase(Vector2i(4, 4))
	want.erase(Vector2i(4, 5))
	assert_given(events, "special", want, "7 newly dewed cells incl. (5,4) (goo removed)")
	assert_eq(EV.count(events, "dew_given"), 7, "no event for (4,4) or (4,5)")


func test_IR53_a_rocket_along_an_all_dew_row_reports_nothing() -> void:
	var board: BoardModel = _board()
	for x in range(9):
		BB.set_dew(board, x, 2)
	BB.put(board, "R-", [[0, 2]])
	var events: Array[BoardEvent] = MatchResolver.tap(board, Vector2i(0, 2))
	assert_eq(EV.count(events, "rocket_fire"), 1, "the Rocket fired")
	assert_eq(EV.count(events, "dew_given"), 0, "every cell already had dew: 0 events")


func test_IR53_a_match_wholly_on_dew_reports_nothing() -> void:
	var board: BoardModel = _board()
	for x in [2, 3, 4]:
		BB.set_dew(board, x, 5)
	BB.put(board, "R", [[2, 5], [4, 5], [3, 6]])
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(3, 6), Vector2i(3, 5))
	assert_eq(EV.count(events, "match"), 1)
	assert_eq(EV.count(events, "dew_given"), 0)


# ---------------------------------------------------------------- order

func test_IR53_order_goal_done_follows_the_last_dew_given_of_a_match() -> void:
	# Every cell has dew but (2,5) and (4,5) (goal 79/81); the 3-match on the dewy (3,5) finishes it.
	var board: BoardModel = _board()
	BB.put(board, "R", [[2, 5], [4, 5], [3, 6]])
	BB.dew_level(board, [Vector2i(2, 5), Vector2i(4, 5)])
	board.goals = ["OB04"]
	var t: Variant = track_dew(board, [obstacle_goal("OB04", 81)])
	if t == null:
		return
	assert_eq(units(t, 0), 79)
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(3, 6), Vector2i(3, 5))
	assert_eq(units(t, 0), 81)
	assert_eq(EV.count(events, "dew_given"), 2)
	var i_goal: int = EV.index_of(events, "goal_done")
	assert_gt(i_goal, last_index_of_type(events, "dew_given"), "goal_done after the last dew_given")
	assert_lt(i_goal, EV.index_of(events, "fall"), "and before the first fall")


func test_IR105_order_goal_done_follows_the_last_gourd_dew_given() -> void:
	var board: BoardModel = gourd_board()
	BB.put(board, "R-", [[0, 4]])
	BB.dew_level(board, diamond(board, 4, 4))
	board.goals = ["OB04"]
	var t: Variant = track_dew(board, [obstacle_goal("OB04", 81)])
	if t == null:
		return
	var events: Array[BoardEvent] = MatchResolver.tap(board, Vector2i(0, 4))
	assert_eq(EV.count(events, "dew_given"), 13)
	assert_gt(EV.index_of(events, "goal_done"), last_index_of_type(events, "dew_given"), "goal_done after the last dew_given")
	assert_lt(EV.index_of(events, "goal_done"), EV.index_of(events, "fall"), "before the first fall")


func test_IR53_order_cascade_matches_each_report_before_their_own_fall() -> void:
	# The cascade board: dew under (3,7). The first match gives (3,6),(3,8) dew; the cascade G match on (3,6) then gives (4,6),(5,6).
	var board: BoardModel = cascade_board(10)
	board.palette = BB.spread_palette()
	BB.set_dew(board, 3, 7)
	var events: Array[BoardEvent] = swap_cascade(board)
	assert_eq(EV.count(events, "match"), 2, "a first match and one cascade match")
	assert_given(events, "match", [Vector2i(3, 6), Vector2i(3, 8), Vector2i(4, 6), Vector2i(5, 6)], "both matches")
	assert_dew_order(events, "cascade")
	var i_first_fall: int = EV.index_of(events, "fall")
	var first_wave: int = 0
	for e in given(events):
		if events.find(e) < i_first_fall:
			first_wave += 1
	assert_eq(first_wave, 2, "only the first match's 2 events come before the first fall")


# ---------------------------------------------------------------- a level with no dew

func test_IR53_a_level_with_no_dew_and_no_gourd_gives_zero_dew_given() -> void:
	var board: BoardModel = cascade_board(10)
	board.palette = BB.spread_palette()
	var total: int = 0
	total += EV.count(swap_cascade(board), "dew_given")
	BB.put(board, "R-", [[0, 2]])
	total += EV.count(MatchResolver.tap(board, Vector2i(0, 2)), "dew_given")
	BB.put(board, "RF", [[6, 6]])
	total += EV.count(MatchResolver.tap(board, Vector2i(6, 6)), "dew_given")
	var slam: Variant = booster("tail_slam", [board, Vector2i(4, 4)])
	if slam != null:
		total += EV.count(slam, "dew_given")
	assert_eq(total, 0, "no dew on the board, no gourd: nothing is ever reported")
	assert_eq(BB.dew_cells(board).size(), 0)


# ---------------------------------------------------------------- determinism

func _cascade_run(seed_value: int) -> Array:
	var board: BoardModel = BB.blank(9, 9, seed_value)   # the default palette: refills are random but seeded
	board.moves = 10
	BB.put(board, "R", [[3, 6], [3, 7], [2, 8]])
	BB.put(board, "Y", [[3, 8]])
	BB.put(board, "G", [[3, 3], [4, 6], [5, 6]])
	BB.set_dew(board, 3, 7)
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(2, 8), Vector2i(3, 8))
	return given_signature(events)


func test_IR53_same_seed_same_dew_given_list() -> void:
	var a: Array = _cascade_run(77)
	var b: Array = _cascade_run(77)
	assert_gt(a.size(), 0, "the run gives dew")
	assert_eq(a, b, "same seed, same resolve: the same dew_given list")


# ---------------------------------------------------------------- NEW 18 Dec 2026 (OQ-208): IR-53 tests 33 and 48

func test_IR53_T33_a_rocket_that_starts_on_a_bare_cell_reports_no_dew_given_at_all() -> void:
	# Dew under (5,2) only (a plain piece there); row Rocket at (0,2) -> row 2 cleared, no new dew, zero dew_given events.
	var board: BoardModel = _board()
	BB.set_dew(board, 5, 2)
	BB.put(board, "R-", [[0, 2]])
	var events: Array[BoardEvent] = MatchResolver.tap(board, Vector2i(0, 2))
	assert_eq(EV.count(events, "rocket_fire"), 1, "the Rocket fired")
	assert_eq(EV.count(events, "dew_given"), 0, "a special that gives no dew reports none")
	assert_eq(BB.dew_cells(board).size(), 1, "exactly 1 cell has dew")


func test_IR53_T48_orb_plus_orb_on_dew_reports_80_special_events() -> void:
	# Test 9's board (Orb + Orb, dew under (1,8) only, the dragged-from cell) -> 80 events, all "special".
	var board: BoardModel = _board()
	BB.put(board, "O", [[0, 8], [1, 8]])
	BB.set_dew(board, 1, 8)
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(1, 8), Vector2i(0, 8))
	assert_eq(EV.count(events, "dew_given"), 80, "80 events: every cell but (1,8)")
	for e in given(events):
		assert_eq(String(e.data.get("source", "")), "special", "source stays 'special'")
	assert_eq(BB.dew_cells(board).size(), 81)


func test_IR53_T48_orb_plus_orb_with_dew_under_neither_swapped_cell_reports_nothing() -> void:
	var board: BoardModel = _board()
	BB.put(board, "O", [[0, 8], [1, 8]])
	BB.set_dew(board, 4, 4)
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(1, 8), Vector2i(0, 8))
	assert_eq(EV.count(events, "dew_given"), 0, "no dew from the combo, so no event")


func test_IR53_T48_rocket_plus_rocket_either_swapped_cell_reports_special_events() -> void:
	# IR-53 tests 10 and 48: dew under the cell moved into, (4,4): 16 new cells (the 17 of row 4 and column 4 minus (4,4)).
	var board: BoardModel = _board()
	BB.set_dew(board, 4, 4)
	BB.put(board, "R-", [[4, 4]])
	BB.put(board, "R|", [[4, 5]])
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(4, 5), Vector2i(4, 4))
	assert_eq(EV.count(events, "dew_given"), 16, "16 events")
	for e in given(events):
		assert_eq(String(e.data.get("source", "")), "special")


func test_IR53_T48_gourd_then_a_rocket_that_starts_on_a_bare_cell_reports_only_gourd_events() -> void:
	# IR-53 test 46: the Rocket starts on a bare cell, so only the gourd's 13 events appear.
	var pair: Array = dew_goal_board()
	var board: BoardModel = pair[0]
	BB.put(board, "R-", [[0, 4]])
	var events: Array[BoardEvent] = MatchResolver.tap(board, Vector2i(0, 4))
	assert_eq(EV.count(events, "dew_given"), 13, "13 events, all 'gourd'")
	for e in given(events):
		assert_eq(String(e.data.get("source", "")), "gourd")
