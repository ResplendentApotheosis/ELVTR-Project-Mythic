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


# shown_facing(kind, current_shown, resting_cell, w, h): resting_cell is a Vector2i at rest, null while moving.
func _shown(kind: String, current: String, resting: Variant, w: int = 9, h: int = 9) -> String:
	var script: Script = load(PATH) as Script
	if script == null:
		fail_test("RocketFacing is missing: " + PATH)
		return "<missing>"
	if not script.has_method("shown_facing"):
		fail_test("RocketFacing.shown_facing does not exist yet (IR-106 test 4 seam)")
		return "<missing>"
	return String(script.call("shown_facing", kind, current, resting, w, h))


func test_IR106_T4_falling_rocket_keeps_facing_until_it_lands() -> void:
	var shown: String = _shown("rocket_col", "", Vector2i(2, 3))
	assert_eq(shown, "down", "at rest on (2,3)")
	# Falling: many frames, resting_cell null, including frames drawn past the middle line (y 5 or more).
	for frame in range(8):
		shown = _shown("rocket_col", shown, null)
		assert_eq(shown, "down", "falling frame %d keeps down" % frame)
	# Lands on (2,5): turns to up, once; further at-rest refreshes keep up.
	shown = _shown("rocket_col", shown, Vector2i(2, 5))
	assert_eq(shown, "up", "lands at (2,5)")
	assert_eq(_shown("rocket_col", shown, Vector2i(2, 5)), "up", "stays up")


func test_IR106_T4_short_fall_stays_down_and_row_rocket_falling_keeps_facing() -> void:
	var shown: String = _shown("rocket_col", "down", null)
	assert_eq(shown, "down")
	assert_eq(_shown("rocket_col", shown, Vector2i(2, 3)), "down", "lands (2,3) still down")
	var row: String = _shown("rocket_row", "", Vector2i(7, 1))
	assert_eq(row, "left")
	row = _shown("rocket_row", row, null)
	assert_eq(row, "left", "falling, same column")
	assert_eq(_shown("rocket_row", row, Vector2i(7, 6)), "left", "lands in the same column, same facing")


func test_IR106_T4_null_returns_current_unchanged_for_any_value() -> void:
	assert_eq(_shown("rocket_col", "up", null), "up")
	assert_eq(_shown("rocket_row", "left", null), "left")
	assert_eq(_shown("rocket_col", "", null), "", "never-set tile stays empty while moving")


func test_IR106_T4b_swap_uses_the_resting_cell() -> void:
	# Row Rocket (3,4) right; swap to (4,4) -> right (middle default) when the swap ends.
	var shown: String = _shown("rocket_row", "", Vector2i(3, 4))
	assert_eq(shown, "right")
	shown = _shown("rocket_row", shown, null)
	assert_eq(shown, "right", "mid-swap")
	shown = _shown("rocket_row", shown, Vector2i(4, 4))
	assert_eq(shown, "right", "middle default")
	# Row Rocket (3,6) swapped to (5,6): right while it moves, left only at rest on (5,6).
	shown = _shown("rocket_row", "", Vector2i(3, 6))
	assert_eq(shown, "right")
	for frame in range(4):
		shown = _shown("rocket_row", shown, null)
		assert_eq(shown, "right", "mid-swap frame %d" % frame)
	shown = _shown("rocket_row", shown, Vector2i(5, 6))
	assert_eq(shown, "left", "at rest on (5,6)")


func test_IR106_T4b_crane_carry_keeps_old_facing_in_flight() -> void:
	var shown: String = _shown("rocket_row", "", Vector2i(1, 2))
	assert_eq(shown, "right")
	for frame in range(6):
		shown = _shown("rocket_row", shown, null)
		assert_eq(shown, "right", "carried frame %d, over the right half" % frame)
	shown = _shown("rocket_row", shown, Vector2i(7, 2))
	assert_eq(shown, "left", "Crane lets go in the right half")


func test_IR106_T4b_diagonal_slide_turns_only_on_arrival() -> void:
	var shown: String = _shown("rocket_row", "", Vector2i(4, 3))
	assert_eq(shown, "right")
	shown = _shown("rocket_row", shown, null)
	shown = _shown("rocket_row", shown, null)
	assert_eq(shown, "right", "sliding")
	shown = _shown("rocket_row", shown, Vector2i(5, 5))
	assert_eq(shown, "left", "arrives at (5,5)")


func test_IR106_T4c_created_rocket_shows_its_creation_cell_facing() -> void:
	# A new tile starts with facing "" and is first set from its creation cell (resting).
	assert_eq(_shown("rocket_col", "", Vector2i(6, 7)), "up")
	assert_eq(_shown("rocket_row", "", Vector2i(1, 2)), "right")


func test_IR106_T4c_orb_rocket_conversion_uses_new_kind_at_its_cell() -> void:
	assert_eq(_shown("rocket_col", "", Vector2i(7, 1)), "down", "column kind at (7,1)")
	assert_eq(_shown("rocket_row", "", Vector2i(7, 1)), "left", "row kind at (7,1)")
	# Converted in place from a Rocket that was resting: the new kind is set from the resting cell.
	assert_eq(_shown("rocket_row", "down", Vector2i(7, 1)), "left", "old facing string is replaced")


func test_IR106_T4c_created_then_dropped_in_same_resolve_keeps_creation_facing() -> void:
	var shown: String = _shown("rocket_col", "", Vector2i(6, 1))
	assert_eq(shown, "down", "created at (6,1)")
	for frame in range(10):
		shown = _shown("rocket_col", shown, null)
		assert_eq(shown, "down", "dropping frame %d" % frame)
	assert_eq(_shown("rocket_col", shown, Vector2i(6, 7)), "up", "lands on (6,7)")


func test_IR106_other_kinds_shown_facing_is_empty_at_rest() -> void:
	for kind in ["", "firecracker", "crane", "orb", "plain", "drop"]:
		assert_eq(_shown(kind, "", Vector2i(1, 1)), "", "kind '%s'" % kind)


# --- scene-level seam (no scene file: a bare view node and a bare tile) ---
const VIEW_PATH: String = "res://scenes/greybox/greybox_board_view.gd"
const TILE_PATH: String = "res://scenes/greybox/piece_tile.gd"


func test_IR106_T4_scene_tile_facing_unchanged_while_moving_changes_at_rest() -> void:
	var view: Node2D = (load(VIEW_PATH) as Script).new() as Node2D
	add_child_autofree(view)
	view.set("board", BB.blank())
	var tile: Node2D = (load(TILE_PATH) as Script).new() as Node2D
	view.add_child(tile)
	tile.call("set_look", {"kind": "rocket_col", "color": "", "item": ""})
	var cs: float = float(view.get("cell_size"))
	tile.position = Vector2(2.5, 3.5) * cs
	var ok: bool = tile.has_method("is_moving") and tile.has_method("set_moving") and view.has_method("face_rocket")
	assert_true(ok, "needs GreyboxPieceTile.is_moving()/set_moving() and GreyboxBoardView.face_rocket(tile)")
	if not ok:
		return
	assert_false(tile.call("is_moving"), "a new tile is at rest")
	view.call("face_rocket", tile)
	assert_eq(tile.get("facing"), "down", "first set from its resting cell (2,3)")
	tile.call("set_moving", true)
	assert_true(tile.call("is_moving"))
	# Drawn well below the middle line while still falling: facing must not change.
	for y in [4.2, 5.5, 6.9]:
		tile.position = Vector2(2.5, y) * cs
		view.call("face_rocket", tile)
		assert_eq(tile.get("facing"), "down", "falling, drawn at y=%s" % y)
	# Lands on (2,5): at rest.
	tile.position = Vector2(2.5, 5.5) * cs
	tile.call("set_moving", false)
	view.call("face_rocket", tile)
	assert_eq(tile.get("facing"), "up", "at rest on (2,5)")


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
