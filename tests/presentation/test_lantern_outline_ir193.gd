# GUT tests for IR-193 (owner round 10 item 7, 24 Dec 2026; look values PROVISIONAL, OQ-276; CHANGES IR-175): the lantern circle gets a dark brown outline (about 8% of the diameter, at least 2 px) and a thin
# light inner ring (about 4%, alpha at most 0.7); the fill stays exactly the palette colour of the tile it needs, in a centre band the ring and outline never paint over.
# NEW API (tests/API_CONTRACT.md section 49.7): ObstacleTheme.lantern_marks(content, rect) now returns THREE entries (same function name as IR-175), in draw order:
#   {"part": "fill", "shape": "circle", "color": PieceArt.COLORS[color], "center", "radius": Rf}              (radius as in IR-175; "inner" 0, "outer" Rf)
#   {"part": "outline", "shape": "ring", "color": Color (one dark brown, any lantern colour), "center", "inner": Rf, "outer": Rf + w}      w >= 2 px, 6 to 10% of the outer diameter
#   {"part": "ring", "shape": "ring", "color": Color (white / cream, color.a <= 0.7, lighter than every palette fill), "center", "inner", "outer"}   4% (3 to 5%) of the outer diameter, wholly inside the fill band
# draw_lantern_marker draws exactly these (draw_circle for the fill, draw_arc / draw_circle for the bands), adds no node, no texture, no random call.
# Check: run res://tests/presentation/test_lantern_outline_ir193.gd.
extends GutTest

const NA := preload("res://tests/helpers/new_api.gd")
const THEME: String = "res://src/theme/obstacle_theme.gd"
const RECT: Rect2 = Rect2(Vector2(224, 336), Vector2(112, 112))


func _marks(color: String, hp: int = 1, rect: Rect2 = RECT) -> Array:
	if not NA.has_fn(THEME, "lantern_marks"):
		fail_test("missing API: ObstacleTheme.lantern_marks")
		return []
	var content: Dictionary = {"id": "OB08", "hp": hp, "color": color, "rect": Rect2i(2, 3, 1, 1), "lit": false}
	return NA.script(THEME).call("lantern_marks", content, rect) as Array


func _part(marks: Array, part: String) -> Dictionary:
	for m in marks:
		if String(m.get("part", "")) == part:
			return m
	return {}


func _lum(c: Color) -> float:
	return 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b


func test_IR193_T1_each_lantern_has_the_exact_fill_a_dark_brown_outline_and_a_lighter_thin_ring() -> void:
	for color in ["R", "Y", "B", "G"]:
		var marks: Array = _marks(color)
		if marks.is_empty():
			return
		assert_eq(marks.size(), 3, "%s: fill, outline, ring and nothing else (no symbol, no shadow, no gloss)" % color)
		var fill: Dictionary = _part(marks, "fill")
		var outline: Dictionary = _part(marks, "outline")
		var ring: Dictionary = _part(marks, "ring")
		assert_false(fill.is_empty() or outline.is_empty() or ring.is_empty(), "%s: the three parts exist" % color)
		if fill.is_empty() or outline.is_empty() or ring.is_empty():
			return
		assert_eq(fill.color, PieceArt.COLORS[color], "%s: the fill is the exact palette colour of the tile it needs" % color)
		var oc: Color = outline.color
		assert_lt(_lum(oc), 0.30, "the outline is dark")
		assert_true(oc.r >= oc.g and oc.g >= oc.b and oc.r > oc.b + 0.03, "and brown (red >= green >= blue): %s" % oc)
		var rc: Color = ring.color
		assert_lte(rc.a, 0.7 + 0.0001, "the ring is at most 70% opaque")
		assert_gt(_lum(rc), _lum(fill.color), "the ring pixels are lighter than the fill (%s)" % color)
		assert_gt(_lum(rc), 0.8, "white or cream")
		var diameter: float = 2.0 * float(outline.outer)
		var w: float = float(outline.outer) - float(outline.inner)
		assert_gte(w, 2.0, "outline at least 2 px")
		assert_between(w / diameter, 0.06, 0.10, "outline about 8 percent of the diameter (%.3f)" % (w / diameter))
		assert_almost_eq(float(outline.inner), float(fill.radius), 0.01, "the outline starts where the fill ends (its outer edge is the circle's edge)")
		var rw: float = float(ring.outer) - float(ring.inner)
		assert_between(rw / diameter, 0.03, 0.05, "ring about 4 percent of the diameter (%.3f)" % (rw / diameter))
		assert_lt(float(ring.outer), float(fill.radius) - 1.0, "a band of exact fill colour outside the ring")
		assert_gt(float(ring.inner), 1.0, "and a centre of exact fill colour inside it (the centre is never painted over)")
		for m in marks:
			assert_eq(m.center, RECT.get_center(), "centred in the lantern's cell")


func test_IR193_T2_two_lanterns_of_different_colours_share_outline_and_ring_and_differ_in_fill() -> void:
	var a: Array = _marks("R")
	var b: Array = _marks("B")
	if a.is_empty() or b.is_empty():
		return
	assert_eq(_part(a, "outline").get("color"), _part(b, "outline").get("color"), "same outline colour")
	assert_eq(_part(a, "ring").get("color"), _part(b, "ring").get("color"), "same ring colour")
	assert_ne(_part(a, "fill").get("color"), _part(b, "fill").get("color"), "different fills")


func test_IR193_T3_the_same_lantern_gives_the_same_picture_every_time_and_draws_no_random_number() -> void:
	var first: Array = _marks("G")
	if first.is_empty():
		return
	seed(777)
	var expected: int = randi()
	seed(777)
	for i in range(5):
		assert_eq(_marks("G"), first, "frame %d: identical" % i)
		assert_eq(_marks("G", 2), first, "the hp of the screen does not change it")
	assert_eq(randi(), expected, "the global random generator is untouched")
	var source: String = FileAccess.get_file_as_string(THEME)
	var a: int = source.find("static func lantern_marks")
	var b: int = source.find("\nstatic func ", a + 10)
	var body: String = source.substr(maxi(a, 0), (b if b > a else source.length()) - maxi(a, 0))
	for banned in ["randi", "randf", "rand_range", "RandomNumberGenerator", "shuffle", "pick_random"]:
		assert_false(body.contains(banned), "lantern_marks uses no %s" % banned)


func test_IR193_T4_one_picture_per_lantern_no_extra_node_and_no_texture() -> void:
	var source: String = FileAccess.get_file_as_string(THEME)
	var a: int = source.find("static func draw_lantern_marker")
	assert_gte(a, 0)
	if a < 0:
		return
	var b: int = source.find("\nstatic func ", a + 10)
	var body: String = source.substr(a, (b if b > a else source.length()) - a)
	assert_true(body.contains("lantern_marks("), "it draws what lantern_marks returns")
	for banned in ["add_child", "Sprite2D", "TextureRect", "draw_texture", "PieceArt.draw_shape", "randi", "randf", "Node2D.new"]:
		assert_false(body.contains(banned), "no %s (one picture, drawn once, IR-173)" % banned)
	for m in _marks("Y"):
		assert_false(m.has("texture") or m.has("sprite") or m.has("symbol"), "no picture, no symbol")


func test_IR193_T5_level_22_lanterns_all_get_the_three_parts() -> void:
	var attempt: LevelAttempt = LevelLoader.load_file("res://levels/level_022.json", {"seed": 5})
	var n: int = 0
	for key in attempt.board.all_contents():
		if key.id != "OB08":
			continue
		n += 1
		var marks: Array = _marks(String(key.color), int(key.hp))
		if marks.is_empty():
			return
		assert_eq(marks.size(), 3, "a level 22 lantern of colour %s" % key.color)
	assert_gt(n, 5, "level 22 has lanterns")
