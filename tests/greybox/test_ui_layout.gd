# GUT tests for UiLayout: the pure phone / iPad layout maths (board rect, cover rect, dialogue box rect).
# Check: run the GUT suite. Needs src/presentation/ui_layout.gd (godot-engineer).
extends GutTest


func _assert_rect(actual: Rect2, expected: Rect2, label: String) -> void:
	assert_almost_eq(actual.position.x, expected.position.x, 0.01, label + " x")
	assert_almost_eq(actual.position.y, expected.position.y, 0.01, label + " y")
	assert_almost_eq(actual.size.x, expected.size.x, 0.01, label + " w")
	assert_almost_eq(actual.size.y, expected.size.y, 0.01, label + " h")


func test_constants() -> void:
	assert_eq(UiLayout.DESIGN_SIZE, Vector2(1080, 1920))
	assert_eq(UiLayout.BOARD_CELLS, 9)
	assert_eq(UiLayout.CELL_SIZE, 112.0)
	assert_eq(UiLayout.FRAME_THICKNESS, 30.0)


func test_board_rect_phone() -> void:
	_assert_rect(UiLayout.board_rect(Vector2(1080, 1920), 9, 9), Rect2(36, 456, 1008, 1008), "phone")


func test_board_rect_ipad_is_centred_sideways() -> void:
	_assert_rect(UiLayout.board_rect(Vector2(1440, 1920), 9, 9), Rect2(216, 456, 1008, 1008), "ipad")


func test_board_rect_tall_phone_is_centred_down() -> void:
	_assert_rect(UiLayout.board_rect(Vector2(1080, 2340), 9, 9), Rect2(36, 666, 1008, 1008), "tall")


func test_board_rect_smaller_board_keeps_cell_size() -> void:
	_assert_rect(UiLayout.board_rect(Vector2(1080, 1920), 8, 8), Rect2(92, 512, 896, 896), "8x8")


func test_board_rect_narrow_view_shrinks_cells_to_fit_the_frame() -> void:
	var r: Rect2 = UiLayout.board_rect(Vector2(900, 1600), 9, 9)
	var cell: float = (900.0 - 60.0) / 9.0
	_assert_rect(r, Rect2(30, (1600.0 - cell * 9.0) / 2.0, cell * 9.0, cell * 9.0), "narrow")
	assert_almost_eq(r.size.x / 9.0, 93.3333, 0.01, "cell size")


func test_board_rect_cells_are_square_and_fit() -> void:
	for view in [Vector2(1080, 1920), Vector2(1440, 1920), Vector2(900, 1600), Vector2(1080, 2340)]:
		for dims in [Vector2i(9, 9), Vector2i(7, 9), Vector2i(9, 7)]:
			var r: Rect2 = UiLayout.board_rect(view, dims.x, dims.y)
			assert_almost_eq(r.size.x / dims.x, r.size.y / dims.y, 0.001, "square cells %s %s" % [view, dims])
			assert_lte(r.size.x, view.x - 2.0 * UiLayout.FRAME_THICKNESS + 0.01, "fits width")
			assert_almost_eq(r.get_center().x, view.x / 2.0, 0.01, "centred x")
			assert_almost_eq(r.get_center().y, view.y / 2.0, 0.01, "centred y")


func test_cover_rect_same_shape() -> void:
	_assert_rect(UiLayout.cover_rect(Vector2(1080, 1920), Vector2(1080, 1920)), Rect2(0, 0, 1080, 1920), "same")


func test_cover_rect_wider_view_crops_top_and_bottom() -> void:
	_assert_rect(UiLayout.cover_rect(Vector2(1080, 1920), Vector2(1440, 1920)), Rect2(0, -320, 1440, 2560), "ipad")


func test_cover_rect_taller_view_crops_sides() -> void:
	var scale: float = 2340.0 / 1920.0
	var w: float = 1080.0 * scale
	_assert_rect(UiLayout.cover_rect(Vector2(1080, 1920), Vector2(1080, 2340)), Rect2((1080.0 - w) / 2.0, 0, w, 2340), "tall")


func test_cover_rect_always_covers_the_view() -> void:
	for view in [Vector2(1080, 1920), Vector2(1440, 1920), Vector2(1080, 2340), Vector2(900, 1600)]:
		var r: Rect2 = UiLayout.cover_rect(Vector2(1080, 1920), view)
		assert_lte(r.position.x, 0.001)
		assert_lte(r.position.y, 0.001)
		assert_gte(r.end.x, view.x - 0.001)
		assert_gte(r.end.y, view.y - 0.001)
		assert_almost_eq(r.size.x / r.size.y, 1080.0 / 1920.0, 0.001, "aspect kept")


func test_dialogue_box_phone() -> void:
	_assert_rect(UiLayout.dialogue_box_rect(Vector2(1080, 1920)), Rect2(70, 1920.0 - 110.0 - 499.2, 940, 499.2), "phone")


func test_dialogue_box_ipad_sits_40_above_the_bottom() -> void:
	_assert_rect(UiLayout.dialogue_box_rect(Vector2(1440, 1920)), Rect2(250, 1920.0 - 40.0 - 499.2, 940, 499.2), "ipad")


func test_dialogue_box_tall_phone_is_anchored_to_the_view_bottom() -> void:
	_assert_rect(UiLayout.dialogue_box_rect(Vector2(1080, 2340)), Rect2(70, 2340.0 - 110.0 - 608.4, 940, 608.4), "tall")
