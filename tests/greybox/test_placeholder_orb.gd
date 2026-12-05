# Tests the Jade Orb placeholder look: a pale pearl gem with rainbow glints and its own outline, so it never reads
# as a green piece. Art skin only; no game rule (IR) is tested here (owner decision 5 Dec 2026, option A).
# Check: run the GUT suite; this file is tests/greybox/test_placeholder_orb.gd.
extends GutTest

const PLAIN: Array[String] = ["R", "Y", "B", "G"]

var _saved: Dictionary = {}
var _draw_calls: int = 0
var _draw_done: int = 0


func before_each() -> void:
	_saved = ObstacleTheme.textures.duplicate()
	ObstacleTheme.textures = {}


func after_each() -> void:
	ObstacleTheme.textures = _saved.duplicate()


func _run_draw(body: Callable) -> void:
	var node: Node2D = Node2D.new()
	add_child_autofree(node)
	_draw_calls = 0
	_draw_done = 0
	node.draw.connect(func() -> void:
		_draw_calls += 1
		body.call(node)
		_draw_done += 1)
	node.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	assert_gt(_draw_calls, 0, "the draw callback ran")
	assert_eq(_draw_done, _draw_calls, "every draw callback finished without stopping early")


func _dist(a: Color, b: Color) -> float:
	return sqrt(pow(a.r - b.r, 2) + pow(a.g - b.g, 2) + pow(a.b - b.b, 2))


# ---------------------------------------------------------------- (1) body

func test_orb_body_is_pale_and_nearly_colourless() -> void:
	var c: Color = PieceArt.ORB_BODY
	assert_lte(c.s, 0.15, "saturation low (got %f)" % c.s)
	assert_gte(c.v, 0.85, "value high (got %f)" % c.v)


# ---------------------------------------------------------------- (2) glints

func test_orb_glints_are_distinct_rainbow_hues() -> void:
	var glints: Array[Color] = PieceArt.ORB_GLINTS
	assert_gte(glints.size(), 3, "at least three glint colours")
	for i in glints.size():
		for j in range(i + 1, glints.size()):
			var d: float = absf(glints[i].h - glints[j].h)
			d = minf(d, 1.0 - d)
			assert_gte(d, 0.15, "glints %d and %d differ in hue (got %f)" % [i, j, d])


# ---------------------------------------------------------------- (3) far from piece colours

func test_orb_colours_far_from_every_piece_colour() -> void:
	var cols: Array[Color] = PieceArt.orb_colors()
	assert_gt(cols.size(), 0, "orb_colors is not empty")
	for oc in cols:
		for p in PLAIN:
			var d: float = _dist(oc, PieceArt.COLORS[p])
			assert_gte(d, 0.25, "orb colour %s vs piece %s distance %f" % [str(oc), p, d])


# ---------------------------------------------------------------- (4) no jade green

func test_orb_has_no_green_dominant_mid_colour() -> void:
	var cols: Array[Color] = PieceArt.orb_colors()
	assert_gt(cols.size(), 0, "orb_colors is not empty")
	for c in cols:
		var greenish: bool = c.g > c.r + 0.15 and c.g > c.b + 0.15 and c.s > 0.3
		assert_false(greenish, "orb colour %s is not jade-like" % str(c))


# ---------------------------------------------------------------- (5) own silhouette

func test_orb_outline_is_its_own_shape() -> void:
	var pts: PackedVector2Array = PieceArt.orb_points(40.0)
	assert_gte(pts.size(), 5, "gem cut has at least 5 points")
	for c in PLAIN:
		assert_ne(pts.size(), PieceArt.shape_points(c, 40.0).size(), "point count differs from %s" % c)
	for p in pts:
		assert_lte(p.length(), 40.0 * 1.05, "point %s inside the piece" % str(p))


# ---------------------------------------------------------------- (6) draw smoke

func test_draw_orb_without_colour() -> void:
	await _run_draw(func(node: Node2D) -> void:
		ObstacleTheme.draw_piece(node, {"kind": "orb", "color": ""}, 64.0))


func test_draw_orb_with_green_colour_field() -> void:
	await _run_draw(func(node: Node2D) -> void:
		ObstacleTheme.draw_piece(node, {"kind": "orb", "color": "G"}, 64.0))
