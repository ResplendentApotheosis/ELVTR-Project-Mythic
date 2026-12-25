# GUT tests for IR-185 (owner round 9 item 11, 23 Dec 2026): the water gourd (OB17, closed) and the open gourd are drawn with their VISIBLE shape centred on the centre of their cell, at the same
# point in both states. PRESENTATION ONLY (new art LATER: the same test re-checks it).
# NEW API (tests/API_CONTRACT.md section 48.11): ObstacleTheme.gourd_rect(cell_rect: Rect2, key: String) -> Rect2    the rectangle the gourd picture (key ObstacleTheme.GOURD_SEALED_KEY or
#   GOURD_OPEN_KEY) is drawn into: a square of the cell's one-cell obstacle size (cell - 6 px), moved by the offset that puts the centre of the picture's opaque pixels on the cell centre.
#   The sealed gourd's draw and the open gourd's fade (greybox_board_view._gourd_pulse) both use it.
# Check: run res://tests/presentation/test_gourd_centred_ir185.gd.
extends GutTest

const NA := preload("res://tests/helpers/new_api.gd")
const OT: String = "res://src/theme/obstacle_theme.gd"
const FILES: Dictionary = {"OB17_sealed": "res://assets/board/obstacle_ob17_sealed.png", "OB17_open": "res://assets/board/obstacle_ob17_open.png"}
const CELL: Rect2 = Rect2(Vector2(128, 192), Vector2(64, 64))


## Centre of the opaque pixels (alpha > 0.1) of the picture, as a share of its size (0..1).
func _opaque_centre(path: String) -> Vector2:
	var img: Image = Image.load_from_file(ProjectSettings.globalize_path(path))
	if img == null or img.is_empty():
		return Vector2(-1, -1)
	var x0: int = img.get_width()
	var y0: int = img.get_height()
	var x1: int = -1
	var y1: int = -1
	for y in range(img.get_height()):
		for x in range(img.get_width()):
			if img.get_pixel(x, y).a > 0.1:
				x0 = mini(x0, x)
				x1 = maxi(x1, x)
				y0 = mini(y0, y)
				y1 = maxi(y1, y)
	if x1 < 0:
		return Vector2(-1, -1)
	return Vector2(float(x0 + x1 + 1) / 2.0 / float(img.get_width()), float(y0 + y1 + 1) / 2.0 / float(img.get_height()))


func _visible_centre(key: String, cell: Rect2) -> Vector2:
	var rect: Rect2 = NA.script(OT).call("gourd_rect", cell, key)
	var share: Vector2 = _opaque_centre(FILES[key])
	return rect.position + share * rect.size


func test_IR185_T1_the_gourd_is_drawn_so_its_visible_centre_is_the_cell_centre() -> void:
	if not NA.has_fn(OT, "gourd_rect"):
		fail_test("missing API: ObstacleTheme.gourd_rect (tests/API_CONTRACT.md section 48.11)")
		return
	for key in FILES:
		var rect: Rect2 = NA.script(OT).call("gourd_rect", CELL, key)
		assert_almost_eq(rect.size.x, CELL.size.x - 6.0, 0.01, "%s: the usual one-cell obstacle size" % key)
		var d: float = _visible_centre(key, CELL).distance_to(CELL.get_center())
		gut.p("%s: visible centre is %.2f px from the cell centre (%.3f of a cell)" % [key, d, d / CELL.size.x])
		assert_lte(d, 0.5, "%s: the visible centre is within 0.5 px of the cell centre" % key)


func test_IR185_T2_closed_to_open_does_not_jump() -> void:
	if not NA.has_fn(OT, "gourd_rect"):
		fail_test("missing API: ObstacleTheme.gourd_rect (tests/API_CONTRACT.md section 48.11)")
		return
	var a: Vector2 = _visible_centre("OB17_sealed", CELL)
	var b: Vector2 = _visible_centre("OB17_open", CELL)
	assert_lte(a.distance_to(b), 0.5, "the open picture's visible centre is the closed one's (%.2f px apart)" % a.distance_to(b))


func test_IR185_T3_drawn_at_its_scale_each_picture_is_within_0_03_cell_of_the_cell_centre_and_the_raw_offset_is_printed() -> void:
	for key in FILES:
		var c: Vector2 = _opaque_centre(FILES[key])
		assert_gt(c.x, 0.0, "%s loads" % key)
		var raw: Vector2 = (c - Vector2(0.5, 0.5)) * (CELL.size.x - 6.0)
		gut.p("%s: the raw art is %s px off-centre; gourd_rect must correct it" % [key, raw])
		if not NA.has_fn(OT, "gourd_rect"):
			fail_test("missing API: ObstacleTheme.gourd_rect (tests/API_CONTRACT.md section 48.11)")
			return
		assert_lte(_visible_centre(key, CELL).distance_to(CELL.get_center()), 0.03 * CELL.size.x, "%s: drawn within 0.03 cell of centre" % key)


func test_IR185_the_view_draws_both_gourd_pictures_through_gourd_rect() -> void:
	var view_src: String = FileAccess.get_file_as_string("res://scenes/greybox/greybox_board_view.gd")
	assert_true(view_src.contains("gourd_rect("), "the open gourd's fade uses gourd_rect")
	var theme_src: String = FileAccess.get_file_as_string("res://src/theme/obstacle_theme.gd")
	assert_true(theme_src.contains("gourd_rect("), "the sealed gourd's draw uses gourd_rect")
