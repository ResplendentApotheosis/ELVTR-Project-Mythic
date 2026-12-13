# Tests the board's look: breathing room round final piece art (ART_SCALE, art_rect), a soft light-green checker floor
# on a dark teal background, and placeholder obstacles that must still read on the light floor. No IR rule.
# Check: run the GUT suite; this file is tests/greybox/test_board_look.gd.
extends GutTest

var _saved: Dictionary = {}
var _draw_calls: int = 0
var _draw_done: int = 0


func before_each() -> void:
	_saved = ObstacleTheme.textures.duplicate()


func after_each() -> void:
	ObstacleTheme.textures = _saved.duplicate()


# ART_SCALE and art_rect are looked up by name so this file still loads (and fails test by test) before they exist.
func _art_scale() -> float:
	var script: GDScript = load("res://src/theme/obstacle_theme.gd") as GDScript
	return float(script.get_script_constant_map().get("ART_SCALE", -1.0))


func _art_rect(size: float) -> Rect2:
	var script: GDScript = load("res://src/theme/obstacle_theme.gd") as GDScript
	if not script.has_method("art_rect"):
		fail_test("ObstacleTheme.art_rect(size) does not exist yet")
		return Rect2(1000, 1000, 0, 0)
	return script.call("art_rect", size) as Rect2


func _dist(a: Color, b: Color) -> float:
	return Vector3(a.r - b.r, a.g - b.g, a.b - b.b).length()


func _check_light_green(name: String, c: Color) -> void:
	assert_between(c.h, 0.20, 0.36, "%s hue is green" % name)
	assert_gte(c.v, 0.80, "%s is light" % name)
	assert_between(c.s, 0.05, 0.25, "%s is soft green, not white and not strong" % name)


func _check_teal(name: String, c: Color) -> void:
	assert_between(c.h, 0.45, 0.58, "%s hue is teal" % name)
	assert_lte(c.v, 0.35, "%s is dark" % name)
	assert_gte(c.s, 0.25, "%s is not grey" % name)


# ---------------------------------------------------------------- breathing room

func test_art_scale_between_80_and_90_percent() -> void:
	assert_between(_art_scale(), 0.80, 0.90)


func test_art_rect_size_64() -> void:
	var r: Rect2 = _art_rect(64.0)
	var side: float = 64.0 * _art_scale()
	assert_almost_eq(r.size.x, side, 0.01)
	assert_almost_eq(r.size.y, side, 0.01)
	assert_almost_eq(r.position.x, -side / 2.0, 0.01)
	assert_almost_eq(r.position.y, -side / 2.0, 0.01)


func test_art_rect_size_100() -> void:
	var r: Rect2 = _art_rect(100.0)
	var side: float = 100.0 * _art_scale()
	assert_almost_eq(r.size.x, side, 0.01)
	assert_almost_eq(r.size.y, side, 0.01)
	assert_almost_eq(r.position.x, -side / 2.0, 0.01)
	assert_almost_eq(r.position.y, -side / 2.0, 0.01)


func test_art_rect_is_centred_on_origin() -> void:
	for s in [64.0, 100.0, 37.0]:
		var r: Rect2 = _art_rect(s)
		assert_almost_eq(r.get_center().x, 0.0, 0.01)
		assert_almost_eq(r.get_center().y, 0.0, 0.01)
		assert_lt(r.size.x, s, "smaller than the piece box so pieces do not touch")


func test_placeholder_pieces_still_draw_with_empty_table() -> void:
	ObstacleTheme.textures = {}
	var node: Node2D = Node2D.new()
	add_child_autofree(node)
	node.draw.connect(func() -> void:
		_draw_calls += 1
		for c in ["R", "Y", "B", "G"]:
			ObstacleTheme.draw_piece(node, {"kind": "plain", "color": c}, 64.0)
		ObstacleTheme.draw_piece(node, {"kind": "crane", "color": ""}, 64.0)
		ObstacleTheme.draw_piece(node, {"kind": "orb", "color": ""}, 64.0)
		_draw_done += 1)
	node.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	assert_gt(_draw_calls, 0, "the draw callback ran")
	assert_eq(_draw_done, _draw_calls, "every draw finished")


# ---------------------------------------------------------------- light-green floor on a dark teal background

func test_background_is_deep_teal() -> void:
	_check_teal("BACKGROUND", ObstacleTheme.BACKGROUND)


func test_floor_a_is_light_green() -> void:
	_check_light_green("FLOOR_A", ObstacleArt.FLOOR_A)


func test_floor_b_is_light_green() -> void:
	_check_light_green("FLOOR_B", ObstacleArt.FLOOR_B)


func test_background_darker_than_both_floors() -> void:
	assert_lt(ObstacleTheme.BACKGROUND.v, ObstacleArt.FLOOR_A.v)
	assert_lt(ObstacleTheme.BACKGROUND.v, ObstacleArt.FLOOR_B.v)


func test_checker_is_soft_but_visible() -> void:
	var d: float = absf(ObstacleArt.FLOOR_A.v - ObstacleArt.FLOOR_B.v)
	assert_gte(d, 0.015, "checker still visible")
	assert_lte(d, 0.06, "checker soft")


# ---------------------------------------------------------------- placeholders still read on the light floor

func test_dew_reads_on_floor_a() -> void:
	var dew: Color = ObstacleArt.DEW
	var blended: Color = ObstacleArt.FLOOR_A.lerp(Color(dew.r, dew.g, dew.b), dew.a)
	assert_gte(_dist(blended, ObstacleArt.FLOOR_A), 0.20)


func test_dew_reads_on_floor_b() -> void:
	var dew: Color = ObstacleArt.DEW
	var blended: Color = ObstacleArt.FLOOR_B.lerp(Color(dew.r, dew.g, dew.b), dew.a)
	assert_gte(_dist(blended, ObstacleArt.FLOOR_B), 0.20)


func test_moss_reads_on_both_floors() -> void:
	assert_gte(_dist(ObstacleArt.MOSS, ObstacleArt.FLOOR_A), 0.25)
	assert_gte(_dist(ObstacleArt.MOSS, ObstacleArt.FLOOR_B), 0.25)


func test_bramble_vine_reads_on_both_floors() -> void:
	assert_gte(_dist(ObstacleArt.BRAMBLE_VINE, ObstacleArt.FLOOR_A), 0.25)
	assert_gte(_dist(ObstacleArt.BRAMBLE_VINE, ObstacleArt.FLOOR_B), 0.25)
