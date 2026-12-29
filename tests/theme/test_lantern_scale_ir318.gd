# GUT tests for IR-318 (NEW 28 Dec 2026): the lantern picture is scaled on the sprite, one scale for every stage and colour, and never overlaps its four neighbours by more than a quarter of a cell.
# NEW API (tests/API_CONTRACT.md section 70.5): ObstacleTheme.lantern_rect(cell: Rect2) -> Rect2, the box (pixels) the lantern picture is drawn in for a lantern on `cell` (the same for closed, open, lit and for the float at rest scale);
#   ObstacleTheme.lantern_sprite_scale() -> float, box side / cell side (OQ-375 (b): the art fills about 94 percent of the cell; the engineer picks the value that clears the overlap check).
# Overlap is IR-233's measure: intersection area / cell area. The three file checksums below are PINNED from the delivered art (28 Dec 2026): a change means the art was edited.
# Check: run res://tests/theme/test_lantern_scale_ir318.gd.
extends GutTest

const L := preload("res://tests/helpers/lantern_v2.gd")
const AF := preload("res://tests/helpers/art_files.gd")
const OT: String = "res://src/theme/obstacle_theme.gd"
const NA := preload("res://tests/helpers/new_api.gd")
const SIZES: Array[float] = [48.0, 64.0, 96.0]
const MD5: Dictionary = {
	"b_closed": "e9887cb439eaf6c384b9bcac41e0a685", "b_lit": "8696c57b886d7018cdfd5a98d8d3d2ba", "b_open": "a6ae968016256bedca44d1218afc8697",
	"g_closed": "8a7b31771ac02d9b7d9f4824f4dbd6ea", "g_lit": "1bb612ec02aeb05cd85f31829d43020a", "g_open": "2cda6347e661d6cbd9a1f807e9a748f2",
	"r_closed": "efa6cc7fb91190281d0c296a8e9d276b", "r_lit": "77d4ea6a6f42709aca8e57f4ca012ad9", "r_open": "2be2f1bd4447b22266c5356ce0919b88",
	"y_closed": "3c7a6d05b85ef6d0a64c31dff805d2f5", "y_lit": "951ab425b4219ed1f664a50f2c9c83a9", "y_open": "eef6470caef9ac9a34023a7baf8cc9e1",
}


func _rect(cell: Rect2) -> Variant:
	if not NA.has_fn(OT, "lantern_rect"):
		fail_test("missing API: ObstacleTheme.lantern_rect(cell: Rect2) -> Rect2 (tests/API_CONTRACT.md section 70.5)")
		return null
	return NA.script(OT).call("lantern_rect", cell)


func _share(a: Rect2, cell: Rect2) -> float:
	return a.intersection(cell).get_area() / cell.get_area()


func test_IR318_T1_the_box_overlaps_each_of_the_four_neighbours_by_at_most_a_quarter_at_48_64_and_96_px() -> void:
	for px in SIZES:
		var cell: Rect2 = Rect2(Vector2(4.0 * px, 4.0 * px), Vector2(px, px))
		var r: Variant = _rect(cell)
		if r == null:
			return
		var box: Rect2 = r as Rect2
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var nb: Rect2 = Rect2(cell.position + Vector2(d) * px, cell.size)
			assert_lte(_share(box, nb), 0.25, "cell %d px, neighbour %s: overlap share" % [int(px), d])
		assert_almost_eq(box.get_center().x, cell.get_center().x, 0.5, "centred on its cell (x) at %d px" % int(px))
		assert_almost_eq(box.get_center().y, cell.get_center().y, 0.5, "centred on its cell (y) at %d px" % int(px))


func test_IR318_T1b_the_picture_is_still_big_enough_to_read_at_least_80_percent_of_the_cell() -> void:
	# guards against "fixing" an overlap by shrinking the lantern to nothing; 0.80 is the tester's floor, the spec says about 94 percent
	var r: Variant = _rect(Rect2(0, 0, 64, 64))
	if r == null:
		return
	assert_gte((r as Rect2).size.x / 64.0, 0.80)
	assert_lte((r as Rect2).size.x / 64.0, 1.45, "never more than 45 percent bigger than the cell")


func test_IR318_T2_one_sprite_scale_for_all_stages_and_colours_and_every_cell_size() -> void:
	if not NA.has_fn(OT, "lantern_sprite_scale"):
		fail_test("missing API: ObstacleTheme.lantern_sprite_scale() -> float (tests/API_CONTRACT.md section 70.5)")
		return
	var k: float = float(NA.script(OT).call("lantern_sprite_scale"))
	assert_gt(k, 0.0)
	for px in SIZES:
		var r: Variant = _rect(Rect2(0, 0, px, px))
		if r == null:
			return
		assert_almost_eq((r as Rect2).size.x / px, k, 0.001, "scale equals the one constant at %d px" % int(px))
		assert_almost_eq((r as Rect2).size.y / px, k, 0.001, "square")
	# the same rect is used for any key: the function takes no colour or stage, so the three stages and four colours cannot differ
	var params: int = 0
	for m in NA.script(OT).get_script_method_list():
		if String(m.name) == "lantern_rect":
			params = (m.args as Array).size()
	assert_eq(params, 1, "lantern_rect takes the cell only: no colour or stage argument")


func test_IR318_T3_the_twelve_files_are_256_square_and_their_checksums_are_the_delivered_art() -> void:
	for c in L.COLOURS:
		for s in L.STAGES:
			var path: String = "res://assets/board/obstacle_ob08_%s_%s.png" % [c, s]
			assert_eq(AF.png_size(path), Vector2i(256, 256), path)
			assert_eq(FileAccess.get_md5(path), String(MD5["%s_%s" % [c, s]]), "%s: the file was changed (the art is never edited to fix the size)" % path)
