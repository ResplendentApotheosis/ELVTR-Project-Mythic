# GUT tests for IR-106 (Rocket icon facing, presentation only; board size and middle line provisional, OQ-206).
# API: RocketFacing.facing(kind, cell, width, height) -> "up"/"down"/"left"/"right" ("" for other kinds), see
# tests/API_CONTRACT.md section 33. The class is reached through load() so a missing file fails the tests, not the script.
# Coordinates are (x, y), y grows downward. Check: run the GUT suite on res://tests/presentation.
extends GutTest

const BB := preload("res://tests/helpers/board_builder.gd")
const EV := preload("res://tests/helpers/event_utils.gd")
const PATH: String = "res://src/presentation/rocket_facing.gd"


func _facing(kind: String, x: int, y: int, w: int, h: int) -> String:
	var script: Script = load(PATH) as Script
	if script == null:
		fail_test("RocketFacing is missing: " + PATH)
		return "<missing>"
	return String(script.call("facing", kind, Vector2i(x, y), w, h))


func _col(x: int, y: int, w: int, h: int) -> String:
	return _facing("rocket_col", x, y, w, h)


func _row(x: int, y: int, w: int, h: int) -> String:
	return _facing("rocket_row", x, y, w, h)


func test_IR106_T1_9x9_column_rocket_down_top_up_bottom() -> void:
	for x in [0, 4, 8]:
		for y in range(0, 5):
			assert_eq(_col(x, y, 9, 9), "down", "col (%d,%d)" % [x, y])
		for y in range(5, 9):
			assert_eq(_col(x, y, 9, 9), "up", "col (%d,%d)" % [x, y])


func test_IR106_T2_9x9_row_rocket_right_left_up_left_of_board() -> void:
	for y in [0, 4, 8]:
		for x in range(0, 5):
			assert_eq(_row(x, y, 9, 9), "right", "row (%d,%d)" % [x, y])
		for x in range(5, 9):
			assert_eq(_row(x, y, 9, 9), "left", "row (%d,%d)" % [x, y])


func test_IR106_T3_7x7() -> void:
	for y in range(0, 4):
		assert_eq(_col(2, y, 7, 7), "down", "col y=%d" % y)
	for y in range(4, 7):
		assert_eq(_col(2, y, 7, 7), "up", "col y=%d" % y)
	for x in range(0, 4):
		assert_eq(_row(x, 2, 7, 7), "right", "row x=%d" % x)
	for x in range(4, 7):
		assert_eq(_row(x, 2, 7, 7), "left", "row x=%d" % x)


func test_IR106_T3_6x6_has_no_middle_line() -> void:
	for y in range(0, 3):
		assert_eq(_col(1, y, 6, 6), "down", "col y=%d" % y)
	for y in range(3, 6):
		assert_eq(_col(1, y, 6, 6), "up", "col y=%d" % y)
	for x in range(0, 3):
		assert_eq(_row(x, 1, 6, 6), "right", "row x=%d" % x)
	for x in range(3, 6):
		assert_eq(_row(x, 1, 6, 6), "left", "row x=%d" % x)


func test_IR106_T3_5_wide_9_high_uses_each_axis_size() -> void:
	for x in range(0, 3):
		assert_eq(_row(x, 3, 5, 9), "right", "row x=%d" % x)
	for x in range(3, 5):
		assert_eq(_row(x, 3, 5, 9), "left", "row x=%d" % x)
	for y in range(0, 5):
		assert_eq(_col(2, y, 5, 9), "down", "col y=%d uses H=9" % y)
	for y in range(5, 9):
		assert_eq(_col(2, y, 5, 9), "up", "col y=%d uses H=9" % y)


func test_IR106_T3_4x4() -> void:
	for y in range(0, 2):
		assert_eq(_col(0, y, 4, 4), "down", "col y=%d" % y)
	for y in range(2, 4):
		assert_eq(_col(0, y, 4, 4), "up", "col y=%d" % y)


func test_IR106_T3_holes_change_nothing() -> void:
	# A 9x9 board with (3,3) a hole: the facing is the table value for every cell of that row, hole or not.
	var board: BoardModel = BB.blank()
	board.set_playable(3, 3, false)
	for x in range(board.width):
		if x != 3:
			assert_eq(_col(x, 3, board.width, board.height), "down", "col (%d,3), hole at (3,3)" % x)
	assert_eq(_col(4, 3, board.width, board.height), "down")
	assert_eq(_row(2, 3, board.width, board.height), "right")


func test_IR106_other_kinds_give_empty_string() -> void:
	for kind in ["", "firecracker", "crane", "orb", "plain", "drop"]:
		assert_eq(_facing(kind, 1, 1, 9, 9), "", "kind '%s'" % kind)


func test_IR106_T4_rocket_moves_facing_recomputed_from_new_cell() -> void:
	# Column Rocket (2,3) -> down; gravity drops it to (2,5) -> up.
	assert_eq(_col(2, 3, 9, 9), "down")
	assert_eq(_col(2, 5, 9, 9), "up")
	# Row Rocket (3,4) right; swapped sideways to (4,4) still right (middle); slides diagonally to (5,5) -> left.
	assert_eq(_row(3, 4, 9, 9), "right")
	assert_eq(_row(4, 4, 9, 9), "right")
	assert_eq(_row(5, 5, 9, 9), "left")


func test_IR106_T4_gravity_really_moves_the_rocket_and_facing_follows() -> void:
	# Real board: a column Rocket at (2,3) with an empty cell chain below it falls; its facing is read from where it lands.
	var board: BoardModel = BB.blank()
	board.set_piece(2, 3, "rocket_col", "")
	for y in range(4, 9):
		board.set_piece(2, y, "", "")
	assert_eq(_col(2, 3, board.width, board.height), "down")
	var fall_events: Array[BoardEvent] = []
	BoardGravity.apply(board, fall_events)
	var found: Array[Vector2i] = BB.find_kind(board, "rocket_col")
	assert_eq(found.size(), 1, "one column Rocket")
	if found.size() == 1:
		assert_eq(found[0], Vector2i(2, 8), "fell to the bottom")
		assert_eq(_col(found[0].x, found[0].y, board.width, board.height), "up", "bottom half faces up")


func test_IR106_T5_same_input_same_answer_and_no_random_draw() -> void:
	var board: BoardModel = BB.blank()
	var state_before: int = board.rng.state
	var a: String = _col(4, 0, 9, 9)
	var b: String = _col(4, 0, 9, 9)
	assert_eq(a, "down")
	assert_eq(a, b, "pure: same input, same answer")
	assert_eq(_col(4, 8, 9, 9), "up")
	assert_eq(_row(0, 4, 9, 9), "right")
	assert_eq(board.rng.state, state_before, "the seeded stream is untouched")
	assert_eq(board.rocket_direction_draws, [], "no Orb + Rocket draws logged")


func _tap_column(facing_cell: Vector2i) -> Dictionary:
	# Tap a column Rocket on a fresh 9x9 board; facing is looked up first (and ignored by the rules).
	var board: BoardModel = BB.blank()
	board.palette = BB.spread_palette()
	board.set_piece(facing_cell.x, facing_cell.y, "rocket_col", "")
	var face: String = _facing("rocket_col", facing_cell.x, facing_cell.y, board.width, board.height)
	var events: Array[BoardEvent] = MatchResolver.tap(board, facing_cell)
	return {"board": board, "events": events, "face": face}


func test_IR106_T5_tapping_up_or_down_facing_rocket_clears_the_whole_column() -> void:
	var top: Dictionary = _tap_column(Vector2i(4, 0))
	var bottom: Dictionary = _tap_column(Vector2i(4, 8))
	assert_eq(top["face"], "down")
	assert_eq(bottom["face"], "up")
	for r in [top, bottom]:
		var events: Array = r["events"]
		assert_eq(EV.count(events, "rocket_fire"), 1, "one fire")
		var fire: BoardEvent = EV.of_type(events, "rocket_fire")[0]
		assert_eq(String(fire.kind), "rocket_col")
		assert_true(EV.same_set(EV.to_set(fire.cells), EV.to_set(EV.col_cells(4))), "whole column 4, both ways")
		var cleared: Dictionary = EV.cleared(events)
		for y in range(9):
			assert_true(cleared.has(Vector2i(4, y)), "(4,%d) cleared" % y)
		assert_false(r["events"].is_empty())
	# Same event types in the same order whichever way the icon faces.
	var top_types: Array = []
	for e in top["events"]:
		top_types.append(e.type)
	var bottom_types: Array = []
	for e in bottom["events"]:
		bottom_types.append(e.type)
	assert_eq(top_types, bottom_types, "same event list shape")


func test_IR106_T5_facing_is_not_stored_in_board_or_saved_look() -> void:
	var board: BoardModel = BB.blank()
	board.set_piece(4, 0, "rocket_col", "")
	board.set_piece(4, 8, "rocket_col", "")
	for p in board.get_property_list():
		assert_false(String(p["name"]).containsn("facing"), "BoardModel has no facing field: " + String(p["name"]))
	var look: Dictionary = BoardSnapshot.look_at(board, Vector2i(4, 0))
	assert_eq(look["kind"], "rocket_col")
	for key in look.keys():
		assert_false(String(key).containsn("facing"), "piece look has no facing key")
	var copy: BoardModel = board.copy()
	assert_eq(copy.get_kind(4, 0), "rocket_col")
	assert_eq(copy.get_kind(4, 8), "rocket_col")
	assert_eq(BB.snapshot(copy), BB.snapshot(board), "a copy is the same board")
	var save: Dictionary = SaveFile.new_save()
	assert_false(JSON.stringify(save).containsn("facing"), "save file has no facing")
