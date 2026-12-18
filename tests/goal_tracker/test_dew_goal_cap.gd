# GUT tests for IR-61 dew goals after the 17 Dec 2026 rewrite (GDD rows 169-170): every playable cell is a target, the
# count equals the playable cells, progress is the number of cells with dew, so it can't pass the count.
# RETIRED here (deleted, not loosened): "progress stops at the count 9/10 (OQ-73)", "72/72 with 77 cells", and the
# seed-cell validator tests "count 4/5/6 with 5 seeds, 72 ok, 73 rejected, no seeds count 1 ok" (OQ-74, 90% limit).
# API: tests/API_CONTRACT.md sections 10 and 31. Check: run the GoalTracker tests.
extends "res://tests/helpers/goal_test_base.gd"


func _count_errors(board: BoardModel, count: int) -> Variant:
	return tracker_static("goal_count_errors", [[obstacle_goal("OB04", count)], board])


func test_ir61_dew_9x9_count_81_row_rocket_gives_the_5_bare_cells_dew_81_of_81_one_win() -> void:
	# IR-61 test (17 Dec 2026): 76 cells have dew; the 5 cells without dew are all in row 4, the other 4 cells of row 4
	# hold plain pieces on dew. A row Rocket along row 4 gives its 5 bare cells dew (IR-53) -> 81/81 (done); the
	# cascade in the same move gives nothing more to count; one win event once the move settles.
	var bare: Array = [Vector2i(0, 4), Vector2i(1, 4), Vector2i(2, 4), Vector2i(3, 4), Vector2i(4, 4)]
	var board: BoardModel = BB.blank()
	board.palette = BB.spread_palette()
	assert_eq(BB.dew_level(board, bare), 76, "precondition: 76 cells have dew")
	# Row 4 holds a row Rocket; clearing row 4 drops row 1 onto row 2: the G line (3,2),(4,2),(5,2) is a cascade.
	BB.put(board, "R-", [[5, 4]])   # CHANGED 18 Dec 2026 (OQ-208): the Rocket must START on a dew cell, (5,4)
	BB.put(board, "G", [[3, 1], [4, 1], [5, 1]])
	var t: Variant = track_dew(board, [obstacle_goal("OB04", 81)])
	if t == null:
		return
	assert_eq(units(t, 0), 76, "76/81 at the start")
	var events: Array[BoardEvent] = MatchResolver.tap(board, Vector2i(5, 4))
	assert_eq(BB.dew_cells(board).size(), 81, "every cell has dew")
	assert_eq(units(t, 0), 81, "81/81, never more")
	assert_true(t.is_goal_done(0), "goal done")
	assert_eq(EV.count(events, "goal_done"), 1, "one goal done event")
	assert_eq(EV.count(events, "win"), 1, "one win event once the move settles")
	assert_true(EV.count(events, "match") >= 1, "the cascade happened after the Rocket (it adds nothing to count)")


func test_ir61_validator_dew_count_0_and_count_1_are_rejected_on_a_full_board() -> void:
	# Replaces "no seed cells, count 1 valid; count 0 rejected": the count must equal the 81 playable cells.
	for count in [0, 1]:
		var r: Variant = _count_errors(BB.blank(), count)
		if r != null:
			assert_false(r.is_empty(), "count %d on 81 playable cells is rejected" % count)


func test_ir61_validator_dew_count_equal_to_the_playable_cells_is_valid_whatever_is_placed_on_them() -> void:
	# Brambles and a water gourd sit on playable cells; there are no seed cells to subtract (IR-61).
	var board: BoardModel = BB.blank()
	board.add_content("OB02", 0, 0, 2)
	board.add_content("OB06", 3, 3, 2, 2, 2)
	board.add_content(GourdIds.id(), 7, 7, 1)
	var r: Variant = _count_errors(board, 81)
	if r != null:
		assert_true(r.is_empty(), "81 playable cells, count 81: %s" % [r])
