# GUT tests for IR-330 (29 Dec 2026, OWNER DECISION, GDD row 183): the lantern picture is drawn at 90 percent of its former size, LANTERN_SPRITE_SCALE = 1.24 x 0.9 = 1.116, the same for the three
# stages and four colours, centred in the cell at 48, 64 and 96 px; neighbouring lanterns overlap by at most IR-318's quarter cell (reported). The art files are not edited (IR-318 test 3 keeps its checksums).
# No new API: ObstacleTheme.LANTERN_SPRITE_SCALE (now 1.116), lantern_sprite_scale(), lantern_rect(cell). Check: run res://tests/theme/test_lantern_scale_ir330.gd
extends GutTest

const L := preload("res://tests/helpers/lantern_v2.gd")
const SIZES: Array[float] = [48.0, 64.0, 96.0]


func test_IR330_1_the_constant_and_the_scale_are_1_116_for_every_stage_and_colour() -> void:
	assert_almost_eq(float(ObstacleTheme.LANTERN_SPRITE_SCALE), 1.116, 0.001, "LANTERN_SPRITE_SCALE is 1.24 x 0.9")
	assert_almost_eq(ObstacleTheme.lantern_sprite_scale(), 1.116, 0.001, "lantern_sprite_scale()")
	for c in L.COLOURS:
		for s in L.STAGES:
			var key: String = L.key(self, String(c), String(s))   # the picture exists for every colour and stage; the scale function takes neither
			assert_ne(key, "", "%s %s has a picture key" % [c, s])
			assert_almost_eq(ObstacleTheme.lantern_rect(Rect2(0, 0, 64, 64)).size.x / 64.0, 1.116, 0.001, "%s %s drawn at 1.116 of the cell" % [c, s])


func test_IR330_2_the_picture_is_centred_in_its_cell_at_48_64_and_96_px() -> void:
	for px in SIZES:
		var cell: Rect2 = Rect2(Vector2(3.0 * px, 5.0 * px), Vector2(px, px))
		var r: Rect2 = ObstacleTheme.lantern_rect(cell)
		assert_almost_eq(r.get_center().x, cell.get_center().x, 0.5, "centre x at %d px" % int(px))
		assert_almost_eq(r.get_center().y, cell.get_center().y, 0.5, "centre y at %d px" % int(px))
		assert_almost_eq(r.size.x / px, 1.116, 0.001, "scale at %d px" % int(px))


func test_IR330_3_two_adjacent_lanterns_overlap_by_at_most_a_quarter_cell_and_the_numbers_are_printed() -> void:
	var px: float = 64.0
	var a: Rect2 = ObstacleTheme.lantern_rect(Rect2(Vector2(0, 0), Vector2(px, px)))
	var b: Rect2 = ObstacleTheme.lantern_rect(Rect2(Vector2(px, 0), Vector2(px, px)))
	var share: float = a.intersection(b).get_area() / (px * px)
	print("IR330 lantern box width %.1f%% of the cell, adjacent overlap %.3f of a cell" % [a.size.x / px * 100.0, share])
	assert_lte(share, 0.25, "overlap at most IR-318's quarter cell")
	if a.size.x <= px:
		assert_eq(share, 0.0, "a box not wider than the cell overlaps nothing")
	assert_lt(a.size.x / px, 1.24 - 0.05, "smaller than the old 1.24 (the old overlap was 0.12 of a cell; the owner's aim is less)")
