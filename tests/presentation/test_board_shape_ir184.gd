# GUT tests for IR-184 (owner round 9 item 9, 23 Dec 2026; filler art LATER, OQ-268): the board frame and the cell backgrounds follow only the playable cells, so Level 18's void top-right 4x4 reads as a shaped
# board. PRESENTATION ONLY: layout, input, falls and events unchanged.
# NEW API (tests/API_CONTRACT.md section 48.10):
#   BoardFrame (src/presentation/board_frame.gd, class_name BoardFrame, all static; `cells` rows use "#" playable, "." void, as the level file):
#     frame_segments(cells: Array[String]) -> Array     [{"cell": Vector2i, "side": "top"|"bottom"|"left"|"right"}], one per side of a playable cell whose neighbour is void or outside the grid
#     background_cells(cells: Array[String]) -> Array[Vector2i]   the playable cells
#   GreyboxScene.drawn_frame_segments() -> Array and GreyboxScene.drawn_background_count() -> int    what the screen draws now (the same set as BoardFrame for the loaded level)
# Check: run res://tests/presentation/test_board_shape_ir184.gd.
extends GutTest

const R9 := preload("res://tests/helpers/round9.gd")
const NA := preload("res://tests/helpers/new_api.gd")
const BF: String = "res://src/presentation/board_frame.gd"
var _paths: Array[String] = []


func after_each() -> void:
	for p in _paths:
		R9.cleanup(p)
	_paths = []


func _segs(rows: Array[String]) -> Array:
	return NA.script(BF).call("frame_segments", rows)


func _has(segs: Array, cell: Vector2i, side: String) -> bool:
	for s in segs:
		if s.cell == cell and s.side == side:
			return true
	return false


func _level18() -> Array[String]:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://levels/level_018.json"))
	var rows: Array[String] = []
	for r in d.cells:
		rows.append(String(r))
	return rows


func _full(w: int = 9, h: int = 9) -> Array[String]:
	var rows: Array[String] = []
	for y in range(h):
		rows.append("#".repeat(w))
	return rows


func test_IR184_T1_level_18_outlines_the_notch_and_draws_nothing_between_two_void_cells() -> void:
	if not R9.need_static(self, BF, "frame_segments", "BoardFrame"):
		return
	var rows: Array[String] = _level18()
	var segs: Array = _segs(rows)
	for s in segs:
		var c: Vector2i = s.cell
		assert_eq(rows[c.y][c.x], "#", "a segment belongs to a playable cell, not %s" % c)
	for y in range(0, 4):
		assert_true(_has(segs, Vector2i(4, y), "right"), "the playable column next to the notch is outlined on its right at row %d" % y)
	for x in range(5, 9):
		assert_true(_has(segs, Vector2i(x, 4), "top"), "the playable row under the notch is outlined on its top at column %d" % x)
	assert_false(_has(segs, Vector2i(4, 1), "left"), "no segment between two playable cells")
	assert_true(_has(segs, Vector2i(0, 0), "top") and _has(segs, Vector2i(0, 0), "left"), "the outer edge is outlined")
	assert_true(_has(segs, Vector2i(8, 8), "bottom") and _has(segs, Vector2i(8, 8), "right"), "the outer edge is outlined")
	assert_true(_has(segs, Vector2i(0, 8), "bottom"))
	var expected: int = 0
	for y in range(9):
		for x in range(9):
			if rows[y][x] != "#":
				continue
			for d in [Vector2i(0, -1), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0)]:
				var n: Vector2i = Vector2i(x, y) + d
				if n.x < 0 or n.y < 0 or n.x > 8 or n.y > 8 or rows[n.y][n.x] != "#":
					expected += 1
	assert_eq(segs.size(), expected, "exactly one segment per playable side facing a void cell or the outside")


func test_IR184_T2_background_count_is_the_playable_cells_and_none_in_the_void_block() -> void:
	if not R9.need_static(self, BF, "background_cells", "BoardFrame"):
		return
	var cells: Array = NA.script(BF).call("background_cells", _level18())
	assert_eq(cells.size(), 65, "Level 18 has 65 playable cells")
	for y in range(0, 4):
		for x in range(5, 9):
			assert_false(cells.has(Vector2i(x, y)), "no background at the void cell (%d,%d)" % [x, y])


func test_IR184_T3_a_full_board_draws_the_plain_rectangle_36_segments_and_81_backgrounds() -> void:
	if not R9.need_static(self, BF, "frame_segments", "BoardFrame"):
		return
	assert_eq(_segs(_full()).size(), 36, "4 x 9 outer segments only")
	assert_eq((NA.script(BF).call("background_cells", _full()) as Array).size(), 81)


func test_IR184_T4_a_single_hole_in_the_middle_gets_four_inner_segments() -> void:
	if not R9.need_static(self, BF, "frame_segments", "BoardFrame"):
		return
	var rows: Array[String] = _full()
	rows[4] = "####.####"
	var segs: Array = _segs(rows)
	assert_eq(segs.size(), 36 + 4, "the outer 36 plus 4 around the hole")
	assert_true(_has(segs, Vector2i(3, 4), "right") and _has(segs, Vector2i(5, 4), "left") and _has(segs, Vector2i(4, 3), "bottom") and _has(segs, Vector2i(4, 5), "top"), "the four sides facing the hole")
	assert_eq((NA.script(BF).call("background_cells", rows) as Array).size(), 80)


func test_IR184_T5_the_screen_draws_exactly_that_set_and_the_layout_does_not_shift() -> void:
	var o18: Dictionary = await R9.open_scene(self, 18)
	_paths.append(o18.path)
	var scene: Control = o18.scene
	if not R9.need_method(self, scene, "drawn_frame_segments", "GreyboxScene") or not R9.need_method(self, scene, "drawn_background_count", "GreyboxScene"):
		return
	if not R9.need_static(self, BF, "frame_segments", "BoardFrame"):
		return
	var want: Array = _segs(_level18())
	var got: Array = scene.call("drawn_frame_segments")
	assert_eq(got.size(), want.size(), "the screen draws as many segments as the pure function says")
	for s in want:
		assert_true(_has(got, s.cell, s.side), "the screen draws %s %s" % [s.cell, s.side])
	assert_eq(int(scene.call("drawn_background_count")), 65, "65 backgrounds")
	var grid18: Node2D = scene.get("board_grid")
	var o20: Dictionary = await R9.open_scene(self, 20)
	_paths.append(o20.path)
	var grid20: Node2D = (o20.scene as Control).get("board_grid")
	var b20: BoardModel = ((o20.scene as Control).get("session") as LevelSession).board()
	if b20.width == 9 and b20.height == 9:
		assert_eq(float(grid18.get("cell_size")), float(grid20.get("cell_size")), "same cell size as a full 9x9 board with no tutorial band (level 20, like with like)")
		assert_eq(grid18.position, grid20.position, "same position: nothing shifts")
