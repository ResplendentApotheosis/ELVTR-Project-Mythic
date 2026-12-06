# GUT tests for IR-99 at the BoosterService level: Bamboo Dash through a tapped cell along one of 4 lines
# (row, column, "\" diagonal (x+k, y+k), "/" diagonal (x-k, y+k)), every playable cell of the line, holes skipped.
# Written BEFORE the code: BoosterService.bamboo_dash(board, cell: Vector2i, line: String) (API_CONTRACT.md 24).
# Check: run the GUT suite with -gselect=test_bamboo_dash_ir99.gd.
extends "res://tests/helpers/goal_test_base.gd"

const TAP: Vector2i = Vector2i(2, 3)


func _board(moves: int = 10) -> BoardModel:
	var board: BoardModel = BB.blank()
	board.palette = BB.spread_palette()
	board.moves = moves
	return board


func _booster_event(events: Array) -> BoardEvent:
	for e in events:
		if (e as BoardEvent).type == "booster":
			return e
	fail_test("no booster event")
	return null


## The booster event names Bamboo Dash, the tapped cell, the line and exactly `want` (default (e)).
## The booster's own clear (source "booster") lists the same cells.
func _assert_covers(events: Variant, cell: Vector2i, line: String, want: Array, msg: String) -> void:
	if events == null:
		return
	var ev: BoardEvent = _booster_event(events)
	if ev == null:
		return
	assert_eq(String(ev.data.get("name", "")), "bamboo_dash", msg + ": name")
	assert_eq(String(ev.data.get("line", "")), line, msg + ": data.line")
	assert_eq(ev.cell, cell, msg + ": the booster event's cell is the tapped cell")
	assert_true(EV.same_set(EV.to_set(ev.cells), EV.to_set(want)), "%s: covered %s, want %s" % [msg, str(ev.cells), str(want)])
	var i: int = EV.index_of_clear(events, "booster")
	assert_gte(i, 0, msg + ": a booster clear")
	if i >= 0:
		assert_true(EV.same_set(EV.to_set(events[i].cells), EV.to_set(want)), "%s: booster clear %s" % [msg, str(events[i].cells)])


func _cells(list: Array) -> Array:
	var out: Array = []
	for p in list:
		out.append(Vector2i(int(p[0]), int(p[1])))
	return out


func _no_event_on(events: Variant, hole: Vector2i, msg: String) -> void:
	if events == null:
		return
	for e in events:
		var ev: BoardEvent = e
		if ev.type == "fall" or ev.type == "refill":
			continue
		assert_ne(ev.cell, hole, "%s: no %s event for the hole" % [msg, ev.type])
		assert_false(ev.cells.has(hole), "%s: hole not in %s" % [msg, ev.type])


# ---------------------------------------------------------------- the 4 lines from (2,3)

func test_IR99_row_through_tapped_cell_covers_its_9_cells() -> void:
	var board: BoardModel = _board()
	var events: Variant = dash(board, TAP, "row")
	_assert_covers(events, TAP, "row", EV.row_cells(3), "row 3")
	assert_eq(board.moves, 10, "IR-62: no move used")


func test_IR99_column_through_tapped_cell_covers_its_9_cells() -> void:
	var board: BoardModel = _board()
	_assert_covers(dash(board, TAP, "col"), TAP, "col", EV.col_cells(2), "column 2")


func test_IR99_down_right_diagonal_from_2_3_covers_8_cells() -> void:
	var board: BoardModel = _board()
	var want: Array = _cells([[0, 1], [1, 2], [2, 3], [3, 4], [4, 5], [5, 6], [6, 7], [7, 8]])
	_assert_covers(dash(board, TAP, "diag_down_right"), TAP, "diag_down_right", want, "\\ through (2,3)")


func test_IR99_down_left_diagonal_from_2_3_covers_6_cells() -> void:
	var board: BoardModel = _board()
	var want: Array = _cells([[5, 0], [4, 1], [3, 2], [2, 3], [1, 4], [0, 5]])
	_assert_covers(dash(board, TAP, "diag_down_left"), TAP, "diag_down_left", want, "/ through (2,3)")


# ---------------------------------------------------------------- clipped by edges, corner

func test_IR99_diagonals_clipped_by_edges_from_6_1() -> void:
	var c: Vector2i = Vector2i(6, 1)
	_assert_covers(dash(_board(), c, "diag_down_right"), c, "diag_down_right",
		_cells([[5, 0], [6, 1], [7, 2], [8, 3]]), "\\ through (6,1): 4 cells")
	_assert_covers(dash(_board(), c, "diag_down_left"), c, "diag_down_left",
		_cells([[7, 0], [6, 1], [5, 2], [4, 3], [3, 4], [2, 5], [1, 6], [0, 7]]), "/ through (6,1): 8 cells")


func test_IR99_corner_one_cell_diagonal_is_a_full_use_and_other_diagonal_has_9() -> void:
	var c: Vector2i = Vector2i(0, 8)
	var board: BoardModel = _board()
	var events: Variant = dash(board, c, "diag_down_right")
	_assert_covers(events, c, "diag_down_right", [c], "\\ through the corner (0,8): only itself (default (d))")
	_assert_covers(dash(_board(), c, "diag_down_left"), c, "diag_down_left",
		_cells([[0, 8], [1, 7], [2, 6], [3, 5], [4, 4], [5, 3], [6, 2], [7, 1], [8, 0]]), "/ through (0,8): 9 cells")


# ---------------------------------------------------------------- holes

func test_IR99_hole_on_the_diagonal_is_skipped_cells_beyond_still_covered() -> void:
	var board: BoardModel = _board()
	board.set_playable(4, 5, false)
	var events: Variant = dash(board, TAP, "diag_down_right")
	_assert_covers(events, TAP, "diag_down_right",
		_cells([[0, 1], [1, 2], [2, 3], [3, 4], [5, 6], [6, 7], [7, 8]]), "\\ with a hole at (4,5): 7 cells")
	_no_event_on(events, Vector2i(4, 5), "diagonal")


func test_IR99_hole_on_the_row_is_skipped() -> void:
	var board: BoardModel = _board()
	board.set_playable(5, 3, false)
	var want: Array = EV.row_cells(3)
	want.erase(Vector2i(5, 3))
	var events: Variant = dash(board, TAP, "row")
	_assert_covers(events, TAP, "row", want, "row 3 with a hole at (5,3): 8 cells")
	_no_event_on(events, Vector2i(5, 3), "row")


# ---------------------------------------------------------------- one hit per multi-cell obstacle

func test_IR99_tall_pillar_crossed_by_diagonal_takes_one_hit() -> void:
	var board: BoardModel = _board()
	board.add_content("OB06", 4, 2, 3, 1, 4)   # x=4, y=2..5
	if dash(board, Vector2i(4, 4), "diag_down_right") == null:
		return
	assert_eq(board.content_hp(4, 2), 2, "pillar hp 3 -> 2")


func test_IR99_square_pillar_with_two_cells_on_the_diagonal_takes_one_hit() -> void:
	var board: BoardModel = _board()
	board.add_content("OB06", 4, 4, 3, 2, 2)   # (4,4),(5,4),(4,5),(5,5)
	if dash(board, Vector2i(0, 0), "diag_down_right") == null:
		return
	assert_eq(board.content_hp(4, 4), 2, "the line covers (4,4) and (5,5) of it: hp 2, not 1 (IR-36, IR-07)")


# ---------------------------------------------------------------- specials, collect

func test_IR99_diagonal_sets_off_a_column_rocket_event_order() -> void:
	var board: BoardModel = _board()
	BB.put(board, "R|", [[5, 6]])
	var events: Variant = dash(board, TAP, "diag_down_right")
	if events == null:
		return
	var seq: Array = EV.sequence(events, ["booster", "clear", "fall", "refill", "rocket_fire"])
	# The column Rocket clears all 9 cells of column 5 on a fully playable board, so nothing is left
	# to fall: BoardGravity emits no fall event, only the refill (IR-32, IR-51; as in
	# test_special_effects.gd and test_goal_done_event.gd).
	assert_eq(seq, ["booster", "clear", "fall", "refill", "rocket_fire", "clear", "refill"],
		"booster, its clear, fall, refill, Rocket fire (and its clear), refill (no fall: column 5 is empty)")
	var fires: Array = EV.of_type(events, "rocket_fire")
	assert_eq(fires.size(), 1)
	if fires.size() == 1:
		assert_eq(fires[0].cell, Vector2i(5, 6))
		assert_eq(fires[0].kind, "rocket_col")
	assert_lt(EV.index_of_clear(events, "booster"), EV.index_of(events, "rocket_fire"))
	assert_eq(board.moves, 10, "no move used")
	assert_eq(EV.count(events, "fail"), 0)


func test_IR99_fragment_and_hatchling_on_the_diagonal_are_collected() -> void:
	var board: BoardModel = _board(6)
	board.set_drop_item(4, 5, "fragment")
	board.set_drop_item(6, 7, "OB11")
	var t: Variant = track(board, [obstacle_goal("OB11", 1, true), obstacle_goal("OB11", 2)], 38)
	if t == null:
		return
	var events: Variant = dash(board, TAP, "diag_down_right")
	if events == null:
		return
	var items: Array = []
	for e in EV.of_type(events, "collected"):
		items.append(String(e.data.get("item", "")))
	assert_true(items.has("fragment"), "fragment collected, never deleted (IR-34): %s" % str(items))
	assert_true(items.has("OB11"), "hatchling collected (IR-34)")
	assert_eq(units(t, 0), 1, "fragment goal +1")
	assert_eq(units(t, 1), 2, "hatchling +1, and the fragment's carrier counts too (IR-31)")
	assert_eq(board.moves, 6)


# ---------------------------------------------------------------- bad line value

func test_IR99_unknown_line_value_changes_nothing() -> void:
	var board: BoardModel = _board()
	var before: String = BB.snapshot(board)
	var events: Variant = dash(board, TAP, "diagonal")
	if events == null:
		return
	assert_eq((events as Array).size(), 0, "no events for an unknown line")
	assert_eq(BB.snapshot(board), before)
