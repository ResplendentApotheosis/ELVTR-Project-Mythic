# GUT tests for IR-92 (4 Dec 2026): a combo swap makes no match; the combo wins, Crane + Crane included since 13 Dec 2026 (OQ-160).
# Coordinates are (x, y). Check: run the GUT suite.
extends "res://tests/helpers/goal_test_base.gd"

const OR := preload("res://tests/helpers/orb_rocket.gd")


func _base(moves: int = 10) -> BoardModel:
	var board: BoardModel = BB.blank()
	board.palette = BB.spread_palette()
	board.moves = moves
	return board


func _no_match_no_special(events: Array) -> void:
	assert_eq(EV.count(events, "match"), 0, "no match event")
	assert_eq(EV.count(events, "special_created"), 0, "no special made")


func test_IR92_rocket_rocket_swap_lining_up_a_match_fires_only_the_combo() -> void:
	var board: BoardModel = _base()
	BB.put(board, "Y|", [[3, 4]])
	BB.put(board, "R-", [[3, 5]])
	BB.put(board, "R", [[1, 4], [2, 4]])
	board.add_content("OB02", 1, 3, 1)
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(3, 5), Vector2i(3, 4))
	_no_match_no_special(events)
	assert_eq(EV.count(events, "combo"), 1)
	assert_true(EV.same_set(EV.cleared(events), EV.union([EV.row_cells(4), EV.col_cells(3)])), "row 4 and column 3, 17 cells")
	assert_eq(board.content_hp(1, 3), 1, "bramble next to the lined-up R is not hit (IR-44)")
	assert_eq(board.moves, 9)


func test_IR92_rocket_firecracker_swap_lining_up_a_match() -> void:
	var board: BoardModel = _base()
	BB.put(board, "R-", [[4, 4]])
	BB.put(board, "YF", [[4, 3]])
	BB.put(board, "R", [[5, 3], [6, 3]])
	board.add_content("OB02", 6, 2, 1)
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(4, 3), Vector2i(4, 4))
	_no_match_no_special(events)
	var want: Dictionary = EV.union([EV.rect_cells(0, 3, 8, 5), EV.rect_cells(3, 0, 5, 8)])
	assert_eq(EV.cleared(events).size(), 45)
	assert_true(EV.same_set(EV.cleared(events), want), "rows 3-5 and columns 3-5")
	assert_eq(board.content_hp(6, 2), 1)
	assert_eq(board.moves, 9)


func test_IR92_firecracker_firecracker_swap_lining_up_five_makes_no_orb() -> void:
	var board: BoardModel = _base()
	BB.put(board, "YF", [[4, 4]])
	BB.put(board, "RF", [[4, 5]])
	BB.put(board, "R", [[2, 4], [3, 4], [5, 4], [6, 4]])
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(4, 5), Vector2i(4, 4))
	_no_match_no_special(events)
	assert_eq(EV.blast_centres(events, 1), [Vector2i(4, 4)])
	var first_blast: BoardEvent = EV.of_type(events, "blast")[0]
	assert_true(EV.same_set(EV.to_set(first_blast.cells), EV.to_set(EV.rect_cells(2, 2, 6, 6))), "5x5")
	assert_eq(board.moves, 9)


func test_IR92_crane_firecracker_swap_lining_up_a_match() -> void:
	var board: BoardModel = _base()
	BB.put(board, "R", [[1, 4], [3, 4]])
	BB.put(board, "RC", [[2, 5]])
	BB.put(board, "YF", [[2, 4]])
	board.set_overlay(1, 3, "OB03", 1)
	board.add_content("OB02", 7, 7, 1)
	board.goals = ["OB02"]
	var t: Variant = track(board, [obstacle_goal("OB02", 1)])
	if t == null:
		return
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(2, 5), Vector2i(2, 4))
	assert_eq(EV.count(events, "match"), 0, "no match event")
	assert_eq(EV.sequence(events, ["crane_target", "crane_takeoff", "crane_landing", "goal_done", "blast", "fall", "refill", "win"]),
			["crane_target", "crane_takeoff", "crane_landing", "goal_done", "blast", "fall", "refill", "win"])
	assert_eq(EV.cells_of(events, "crane_target"), [Vector2i(7, 7)])
	assert_eq(EV.cells_of(events, "crane_takeoff"), [Vector2i(2, 4)])
	assert_eq(EV.blast_centres(events, 1), [Vector2i(7, 7)])
	assert_eq(board.overlay_hp(1, 3), 1, "moss next to the lined-up R is not hit")
	assert_eq(board.get_color(1, 4), "R")
	assert_eq(board.get_color(3, 4), "R")
	assert_eq(board.moves, 9)


func test_IR92_orb_rocket_swap_lining_up_a_match() -> void:
	var board: BoardModel = _base()
	# Y is the most common colour: a checkerboard in columns 5-8 (no line of 3), none in columns 2 and 3.
	for x in range(5, 9):
		for y in range(9):
			if (x + y) % 2 == 0:
				BB.put(board, "Y", [[x, y]])
	BB.put(board, "O", [[4, 4]])
	BB.put(board, "R|", [[4, 5]])
	BB.put(board, "R", [[2, 4], [3, 4]])
	board.set_overlay(2, 3, "OB03", 1)
	# CHANGED 17 Dec 2026 (OQ-202): directions are drawn, not copied; draws stubbed to column for all.
	assert_true(OR.stub(board, OR.all_of(OR.COL)), "stub hook exists (API_CONTRACT section 32)")
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(4, 5), Vector2i(4, 4))
	assert_eq(EV.count(events, "match"), 0, "no match event")
	assert_eq(board.get_color(2, 4), "R", "(2,4) still holds R")
	assert_eq(board.get_color(3, 4), "R", "(3,4) still holds R")
	assert_eq(board.overlay_hp(2, 3), 1, "moss untouched")
	assert_eq(board.moves, 9)


func test_IR92_crane_rocket_swap_lining_up_a_match() -> void:
	var board: BoardModel = _base()
	board.add_content("OB02", 7, 7, 1)
	board.goals = ["OB02"]
	BB.put(board, "R", [[1, 4], [3, 4]])
	BB.put(board, "RC", [[2, 5]])
	BB.put(board, "Y-", [[2, 4]])
	var t: Variant = track(board, [obstacle_goal("OB02", 1)])
	if t == null:
		return
	var from_2_2: String = board.get_color(2, 2)
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(2, 5), Vector2i(2, 4))
	_no_match_no_special(events)
	assert_eq(EV.cells_of(events, "crane_target"), [Vector2i(7, 7)])
	assert_eq(EV.cells_of(events, "crane_takeoff"), [Vector2i(2, 4)])
	assert_eq(EV.cells_of(events, "crane_landing"), [Vector2i(7, 7)])
	assert_eq(EV.sequence(events, ["crane_target", "crane_takeoff", "crane_landing", "goal_done", "rocket_fire", "fall", "refill", "win"]),
			["crane_target", "crane_takeoff", "crane_landing", "goal_done", "rocket_fire", "fall", "refill", "win"])
	var fires: Array = EV.of_type(events, "rocket_fire")
	assert_eq(fires.size(), 1)
	if fires.size() == 1:
		assert_true(EV.same_set(EV.to_set(fires[0].cells), EV.to_set(EV.row_cells(7))), "row 7 (through the landing)")
	# Row 7 empties (1,7) and (3,7): columns 1 and 3 fall one row. The two R are in no clear event.
	var cleared: Dictionary = EV.cleared(events)
	assert_false(cleared.has(Vector2i(1, 4)), "the R from (1,4) is in no clear event")
	assert_false(cleared.has(Vector2i(3, 4)), "the R from (3,4) is in no clear event")
	assert_eq(board.get_color(1, 5), "R", "the R from (1,4) ends at (1,5)")
	assert_eq(board.get_color(3, 5), "R", "the R from (3,4) ends at (3,5)")
	assert_eq(board.get_color(2, 5), from_2_2, "(2,5) holds the piece from (2,2)")
	assert_ne(board.get_color(2, 5), "R", "so no match")
	assert_eq(board.moves, 9)


func test_IR92_crane_orb_swap_lining_up_a_match() -> void:
	var board: BoardModel = _base()
	board.add_content("OB02", 7, 7, 1)
	board.goals = ["OB02"]
	BB.put(board, "R", [[1, 4], [3, 4]])
	BB.put(board, "RC", [[2, 5]])
	BB.put(board, "O", [[2, 4]])
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(2, 5), Vector2i(2, 4))
	_no_match_no_special(events)
	var i_swap: int = EV.index_of(events, "swap")
	assert_true(i_swap >= 0 and i_swap + 1 < events.size(), "a swap event with events after it")
	if i_swap >= 0 and i_swap + 1 < events.size():
		assert_eq(events[i_swap + 1].type, "orb_fire", "the first event after the swap is the Orb's conversion (IR-94)")
	var conv: Array = EV.of_type(events, "orb_fire")
	assert_eq(conv.size(), 1)
	if conv.size() == 1:
		assert_eq(conv[0].color, "R", "the 2 R beat the unique fillers; the red Crane is not counted")
		assert_true(EV.same_set(EV.to_set(conv[0].cells), EV.to_set([Vector2i(1, 4), Vector2i(3, 4)])), "the two R are converted")
	assert_eq(EV.cells_of(events, "crane_takeoff"), [Vector2i(1, 4), Vector2i(3, 4)], "converted Cranes only; the swapped Crane never flies")
	assert_eq(EV.index_of_clear(events, "orb"), -1, "no Orb colour clear")
	assert_eq(board.moves, 9)


func test_IR92_IR27_crane_crane_swap_lining_up_a_match_is_the_three_crane_combo() -> void:
	# Rewritten 13 Dec 2026 (OQ-160): Crane + Crane is a combo, so no special + special swap is left outside IR-92.
	# Moves 10. Only goal OB02 count 3, brambles (1 layer) at (0,0), (8,0), (8,8). Cranes at (2,5), (2,4); R at (1,4), (3,4).
	var board: BoardModel = _base()
	BB.put(board, "RC", [[2, 5]])
	BB.put(board, "YC", [[2, 4]])
	BB.put(board, "R", [[1, 4], [3, 4]])
	for c in [[0, 0], [8, 0], [8, 8]]:
		board.add_content("OB02", c[0], c[1], 1)
	board.goals = ["OB02"]
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(2, 5), Vector2i(2, 4))
	_no_match_no_special(events)
	assert_eq(EV.cells_of(events, "crane_takeoff"), [Vector2i(2, 4), Vector2i(2, 4), Vector2i(2, 4)], "three flights, all from (2,4), none from (2,5)")
	assert_eq(board.moves, 9)
	var cleared: Dictionary = EV.cleared(events)
	assert_false(cleared.has(Vector2i(1, 4)) or cleared.has(Vector2i(3, 4)), "the lined-up R are not covered, so not cleared")


func test_IR92_cascade_after_the_combo_still_matches() -> void:
	var board: BoardModel = _base()
	BB.put(board, "Y|", [[3, 4]])
	BB.put(board, "R-", [[3, 5]])
	BB.put(board, "R", [[1, 4], [2, 4]])
	# Row 4 clears; column 0 drops (0,2),(0,3) to (0,3),(0,4), lining up with (0,5): a G cascade.
	BB.put(board, "G", [[0, 2], [0, 3], [0, 5]])
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(3, 5), Vector2i(3, 4))
	var m: Array = EV.of_type(events, "match")
	assert_eq(m.size(), 1, "only the cascade match")
	if m.size() == 1:
		assert_true(EV.same_set(EV.to_set(m[0].cells), EV.to_set([Vector2i(0, 3), Vector2i(0, 4), Vector2i(0, 5)])))
		assert_true(EV.index_of(events, "match") > EV.index_of(events, "combo"), "after the combo")
