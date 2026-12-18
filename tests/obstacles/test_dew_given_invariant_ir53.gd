# GUT tests for the `dew_given` invariant (IR-53 report event, test (c)): over a whole tap / swap / booster on level-like dew boards
# (gourd, cascade, combo, Crane, goo, moss) the number of events == the increase in dewy cells, no cell twice, each event's cell
# had no dew before and has dew after, and the dew goal's progress equals the dewy cells (reading the events changes nothing).
# Presentation only. API: tests/API_CONTRACT.md section 34. Check: run the obstacle tests.
extends "res://tests/helpers/dew_event_base.gd"


## A 9x9 dew-goal board (goal OB04 count 81, no dew yet) with the given gourds. Returns [board, tracker].
func _level(gourds: Array = []) -> Array:
	return dew_goal_board(gourds)


func test_IR53_invariant_gourd_opened_by_a_rocket() -> void:
	var pair: Array = _level([Vector2i(4, 4)])
	var board: BoardModel = pair[0]
	BB.put(board, "R-", [[0, 4]])
	var events: Array = check_resolve(board, func(): return MatchResolver.tap(board, Vector2i(0, 4)), pair[1], "gourd + Rocket")
	assert_eq(EV.count(events, "dew_given"), 13)


func test_IR53_invariant_gourd_plus_earlier_dew_in_the_line() -> void:
	# Gourd and a special in one resolve: the gourd's diamond, then the rest of the row (dew already under (0,4), the Rocket's own cell).
	var pair: Array = _level([Vector2i(4, 4)])
	var board: BoardModel = pair[0]
	BB.set_dew(board, 0, 4)   # CHANGED 18 Dec 2026 (OQ-208): the Rocket's own cell
	BB.put(board, "R-", [[0, 4]])
	var events: Array = check_resolve(board, func(): return MatchResolver.tap(board, Vector2i(0, 4)), pair[1], "gourd + special")
	assert_eq(EV.count(events, "dew_given"), 16, "13 gourd + 3 special")


func test_IR53_invariant_two_gourds_goo_and_moss() -> void:
	var pair: Array = _level([Vector2i(2, 4), Vector2i(6, 4)])
	var board: BoardModel = pair[0]
	board.set_underlay(4, 4, "OB10", 2)      # in both diamonds: takes a hit from each opening, so it is removed by the second
	board.set_underlay(3, 3, "OB10", 3)      # one hit survives: no dew
	board.set_overlay(5, 5, "OB03", 2)       # moss: dew goes under it
	BB.put(board, "R-", [[0, 4]])
	check_resolve(board, func(): return MatchResolver.tap(board, Vector2i(0, 4)), pair[1], "two gourds, goo, moss")


func test_IR53_invariant_cascade_with_gourd_on_the_board() -> void:
	var pair: Array = _level([Vector2i(7, 1)])
	var board: BoardModel = pair[0]
	board.palette = BB.spread_palette()
	board.moves = 10
	BB.put(board, "R", [[3, 6], [3, 7], [2, 8]])
	BB.put(board, "Y", [[3, 8]])
	BB.put(board, "G", [[3, 3], [4, 6], [5, 6]])
	BB.set_dew(board, 3, 7)
	var events: Array = check_resolve(board, func(): return MatchResolver.swap(board, Vector2i(2, 8), Vector2i(3, 8)), pair[1], "cascade")
	assert_eq(EV.count(events, "match"), 2, "a cascade match happened")
	assert_eq(EV.count(events, "dew_given"), 4)


func test_IR53_invariant_cascade_random_refills_seeded() -> void:
	# The default (random, seeded) palette: refills may form further matches; the invariant must hold whatever happens.
	for seed_value in [1, 2, 3, 4, 5]:
		var board: BoardModel = BB.blank(9, 9, seed_value)
		board.moves = 10
		BB.put(board, "R", [[3, 6], [3, 7], [2, 8]])
		BB.put(board, "Y", [[3, 8]])
		BB.put(board, "G", [[3, 3], [4, 6], [5, 6]])
		BB.dew_level(board, all_cells(board))
		BB.set_dew(board, 3, 7)
		board.goals = ["OB04"]
		var t: Variant = track_dew(board, [obstacle_goal("OB04", 81)])
		if t == null:
			return
		check_resolve(board, func(): return MatchResolver.swap(board, Vector2i(2, 8), Vector2i(3, 8)), t, "seed %d" % seed_value)


func test_IR53_invariant_rocket_plus_rocket_combo_with_goo_and_moss() -> void:
	var pair: Array = _level([])
	var board: BoardModel = pair[0]
	BB.set_dew(board, 4, 5)   # CHANGED 18 Dec 2026: a swapped cell
	BB.put(board, "R-", [[4, 4]])
	BB.put(board, "R|", [[4, 5]])
	board.set_underlay(1, 4, "OB10", 1)
	board.set_underlay(4, 7, "OB10", 2)
	board.set_overlay(4, 1, "OB03", 1)
	board.set_overlay(7, 4, "OB03", 2)
	var events: Array = check_resolve(board, func(): return MatchResolver.swap(board, Vector2i(4, 5), Vector2i(4, 4)), pair[1], "Rocket + Rocket")
	assert_gt(EV.count(events, "dew_given"), 0)


func test_IR53_invariant_orb_plus_orb_whole_board() -> void:
	var pair: Array = _level([])
	var board: BoardModel = pair[0]
	BB.put(board, "O", [[0, 8], [1, 8]])
	BB.set_dew(board, 1, 8)   # CHANGED 18 Dec 2026: a swapped cell
	var events: Array = check_resolve(board, func(): return MatchResolver.swap(board, Vector2i(1, 8), Vector2i(0, 8)), pair[1], "Orb + Orb")
	assert_eq(EV.count(events, "dew_given"), 80, "all cells but the one that had dew")


func test_IR53_invariant_firecracker_then_cascade_on_dew() -> void:
	# IR-53 test 14 shape: the blast gives the 3x3, the cascade match adds more.
	var pair: Array = _level([])
	var board: BoardModel = pair[0]
	board.palette = BB.spread_palette()
	BB.set_dew(board, 4, 4)   # CHANGED 18 Dec 2026: the Firecracker's own cell
	BB.put(board, "RF", [[4, 4]])
	BB.put(board, "R", [[4, 6], [4, 7], [1, 5]])
	check_resolve(board, func(): return MatchResolver.tap(board, Vector2i(4, 4)), pair[1], "Firecracker")


func test_IR53_invariant_crane_landing_on_the_test_26_board() -> void:
	var board: BoardModel = _board()
	BB.put(board, "GC", [[6, 5]])
	BB.put(board, "Y", [[6, 2]])
	var bare: Array = [Vector2i(6, 2)]
	for y in range(9):
		bare.append(Vector2i(0, y))
	BB.dew_level(board, bare)
	board.goals = ["OB04"]
	var t: Variant = track_dew(board, [obstacle_goal("OB04", 81)])
	if t == null:
		return
	assert_eq(units(t, 0), 71)
	var events: Array = check_resolve(board, func(): return MatchResolver.tap(board, Vector2i(6, 5)), t, "Crane")
	assert_eq(units(t, 0), 72, "goal 72/81")
	assert_eq(EV.count(events, "dew_given"), 1)


func test_IR53_invariant_crane_on_a_gourd_board() -> void:
	# IR-103 test 4: the Crane lands on the only uncovered target, the gourd; it opens: the diamond's new cells are reported.
	var board: BoardModel = gourd_board([Vector2i(4, 4)])
	BB.put(board, "GC", [[0, 0]])
	BB.dew_level(board, [Vector2i(4, 4)])
	board.goals = ["OB04"]
	var t: Variant = track_dew(board, [obstacle_goal("OB04", 81)])
	if t == null:
		return
	var events: Array = check_resolve(board, func(): return MatchResolver.tap(board, Vector2i(0, 0)), t, "Crane on a gourd")
	assert_eq(EV.count(events, "gourd_opened"), 1)
	assert_eq(EV.count(events, "dew_given"), 1, "only the gourd's own cell is new")


func test_IR53_invariant_goo_and_moss_in_a_rocket_line() -> void:
	var pair: Array = _level([])
	var board: BoardModel = pair[0]
	BB.set_dew(board, 0, 2)   # CHANGED 18 Dec 2026: the Rocket's own cell
	BB.put(board, "R-", [[0, 2]])
	board.set_underlay(1, 2, "OB10", 1)
	board.set_overlay(2, 2, "OB03", 1)
	board.set_underlay(2, 2, "OB10", 1)
	board.set_underlay(4, 2, "OB10", 1)
	board.set_underlay(6, 2, "OB10", 2)
	board.set_overlay(7, 2, "OB03", 1)
	var events: Array = check_resolve(board, func(): return MatchResolver.tap(board, Vector2i(0, 2)), pair[1], "goo and moss")
	assert_eq(EV.count(events, "dew_given"), 6, "7 cells have dew in all, (0,2) already had it")


func test_IR53_invariant_tail_slam_on_goo() -> void:
	var pair: Array = _level([])
	var board: BoardModel = pair[0]
	BB.set_dew(board, 4, 4)
	board.set_underlay(5, 4, "OB10", 1)
	board.set_underlay(4, 5, "OB10", 2)
	var events: Array = check_resolve(board, func(): return booster("tail_slam", [board, Vector2i(4, 4)]) as Array, pair[1], "Tail Slam on goo")
	assert_eq(EV.count(events, "dew_given"), 7)


func test_IR53_invariant_peach_toss_diagonal() -> void:
	var pair: Array = _level([])
	var board: BoardModel = pair[0]
	BB.set_dew(board, 4, 4)
	var events: Array = check_resolve(board, func(): return dash(board, Vector2i(4, 4), "diag_down_right") as Array, pair[1], "Peach Toss")
	assert_eq(EV.count(events, "dew_given"), 8, "the 9 diagonal cells but (4,4)")


func test_IR53_events_do_not_change_goal_progress_or_dew() -> void:
	# The same resolve gives the same dew and the same progress whatever the events say: run it twice from the same seed,
	# once reading the events and once ignoring them.
	var results: Array = []
	for read_events in [true, false]:
		var pair: Array = _level([Vector2i(4, 4)])
		var board: BoardModel = pair[0]
		BB.put(board, "R-", [[0, 4]])
		var events: Array[BoardEvent] = MatchResolver.tap(board, Vector2i(0, 4))
		if read_events:
			assert_eq(EV.count(events, "dew_given"), 13)
		results.append([BB.dew_cells(board).size(), units(pair[1], 0), BB.snapshot(board)])
	assert_eq(results[0], results[1])
