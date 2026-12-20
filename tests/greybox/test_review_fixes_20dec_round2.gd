# GUT tests for the owner's second-round decisions of 20 Dec 2026: level screen board band (D), level background
# strength and picture (E), water gourd art keys (G). Pure logic.
# Check: run the GUT suite; this file is tests/greybox/test_review_fixes_20dec_round2.gd.
extends GutTest

const GOURD_WAIT: String = "waiting for the water gourd pictures from the art branch"


func _between(view: Vector2, top: float, bottom: float, cols: int, rows: int) -> Rect2:
	var sc: GDScript = load("res://src/presentation/ui_layout.gd") as GDScript
	if not sc.has_method("board_rect_between"):
		fail_test("UiLayout.board_rect_between is missing")
		return Rect2()
	return sc.board_rect_between(view, top, bottom, cols, rows)


# ---- D: board between the goal row and the booster bar

func test_board_between_tall_phone() -> void:
	var r: Rect2 = _between(Vector2(1080, 2340), 420.0, 2000.0, 9, 9)
	assert_almost_eq(r.size.x, 1008.0, 0.01)
	assert_almost_eq(r.size.y, 1008.0, 0.01)
	assert_almost_eq(r.position.y, 706.0, 0.01, "420 + (1580 - 1008) / 2")
	assert_almost_eq(r.position.x, 36.0, 0.01)


func test_board_between_has_the_same_cell_size_as_board_rect() -> void:
	for view in [Vector2(1080, 1920), Vector2(1440, 1920), Vector2(1080, 2340), Vector2(600, 1200)]:
		for dims in [Vector2i(9, 9), Vector2i(7, 8), Vector2i(5, 5)]:
			var a: Rect2 = UiLayout.board_rect(view, dims.x, dims.y)
			var b: Rect2 = _between(view, 300.0, view.y - 250.0, dims.x, dims.y)
			assert_almost_eq(b.size.x, a.size.x, 0.01, "%s %s width" % [view, dims])
			assert_almost_eq(b.size.y, a.size.y, 0.01, "%s %s height" % [view, dims])


func test_board_between_is_centred_in_the_band_and_in_the_width() -> void:
	var cases: Array = [
		[Vector2(1080, 1920), 380.0, 1700.0, 9, 9],
		[Vector2(1440, 1920), 400.0, 1750.0, 7, 8],
		[Vector2(1080, 1920), 300.0, 1800.0, 5, 6],
	]
	for c in cases:
		var view: Vector2 = c[0]
		var r: Rect2 = _between(view, c[1], c[2], c[3], c[4])
		assert_almost_eq(r.get_center().y, (float(c[1]) + float(c[2])) / 2.0, 0.01, str(c))
		assert_almost_eq(r.get_center().x, view.x / 2.0, 0.01, str(c))


# ---- E: level background

func test_level_background_picture_strength_is_030() -> void:
	var sc: GDScript = load("res://src/theme/obstacle_theme.gd") as GDScript
	assert_eq(sc.get_script_constant_map().get("LEVEL_BG_PICTURE_STRENGTH", -1.0), 0.30)


func test_level_background_stays_beige() -> void:
	assert_eq(ObstacleTheme.LEVEL_BACKGROUND, Color8(236, 224, 200))


func test_level_background_key_is_the_restored_picture() -> void:
	var sc: GDScript = load("res://src/theme/character_art.gd") as GDScript
	if not sc.has_method("level_background_key"):
		fail_test("CharacterArt.level_background_key is missing")
		return
	for level in [1, 10, 11, 25, 26, 50]:
		assert_eq(sc.level_background_key(level), CharacterArt.background_key(level, true), "level %d" % level)
	assert_eq(sc.level_background_key(25), "BG_21_30_restored")
	assert_eq(sc.level_background_key(0), "")
	assert_eq(sc.level_background_key(51), "")


# ---- G: water gourd (OB17)

func test_gourd_keys_and_paths() -> void:
	assert_eq(ObstacleTheme.TEXTURES.get("OB17_sealed", ""), "res://assets/board/obstacle_ob17_sealed.png")
	assert_eq(ObstacleTheme.TEXTURES.get("OB17_open", ""), "res://assets/board/obstacle_ob17_open.png")


func test_gourd_open_fade_is_03() -> void:
	var sc: GDScript = load("res://src/theme/obstacle_theme.gd") as GDScript
	assert_eq(sc.get_script_constant_map().get("GOURD_OPEN_FADE", -1.0), 0.3)


func test_gourd_art_follows_the_files() -> void:
	for key in ["OB17_sealed", "OB17_open"]:
		var path: String = String(ObstacleTheme.TEXTURES.get(key, ""))
		if path == "":
			fail_test("%s has no path" % key)
			continue
		if ResourceLoader.exists(path):
			assert_true(ObstacleTheme.has_art(key), "%s loads" % key)
			var tex: Texture2D = load(path) as Texture2D
			if tex != null:
				assert_eq(tex.get_width(), 256, "%s width" % key)
				assert_eq(tex.get_height(), 256, "%s height" % key)
		else:
			assert_false(ObstacleTheme.has_art(key), "%s missing: placeholder kept, no error" % key)
	if not ResourceLoader.exists("res://assets/board/obstacle_ob17_sealed.png"):
		pending(GOURD_WAIT)
