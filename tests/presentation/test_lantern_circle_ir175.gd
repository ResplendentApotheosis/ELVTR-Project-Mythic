# CHANGED 24 Dec 2026 (round 10 item 7, IR-193): the circle is no longer plain: it has a dark brown outline and a thin light ring (tests in test_lantern_outline_ir193.gd); the IR-175 fill rules below are read on the "fill" entry.
# GUT tests for IR-175 (owner round 8 item 9; screen look PROVISIONAL, OQ-260): the level 22 paper-screen lantern (OB08) draws ONE plain circle in exactly the colour of the plain
# tile it needs: colour only, no shape, no picture, no random draw. Presentation only: goals, events and coins are unchanged (IR-74, IR-121 tests stay).
# NEW API (tests/API_CONTRACT.md section 47.7):
#   ObstacleTheme.lantern_marks(content: Dictionary, rect: Rect2) -> Array[Dictionary]
#     exactly ONE entry {"shape": "circle", "color": Color (== PieceArt.COLORS[content.color], the one shared constant), "center": Vector2, "radius": float}; no "texture" / "sprite" key;
#     the same content and rect always give the same entry; no random call; the entry does not depend on the screen's hp. draw_lantern_marker draws exactly that and nothing else
#     (no PieceArt.draw_shape, no texture, no second circle or ring).
# Check: run the GUT suite on res://tests/presentation.
extends GutTest

const NA := preload("res://tests/helpers/new_api.gd")
const THEME: String = "res://src/theme/obstacle_theme.gd"
const RECT: Rect2 = Rect2(Vector2(224, 336), Vector2(112, 112))


## CHANGED 24 Dec 2026 (IR-193): lantern_marks returns the fill circle (part "fill") with an outline and a ring; the IR-175 fill rule is read on the fill entry.
func _fill(marks: Array) -> Dictionary:
	for m in marks:
		if String(m.get("part", "fill")) == "fill":
			return m
	return {}


func _marks(color: String, hp: int = 1, rect: Rect2 = RECT) -> Array:
	if not NA.has_fn(THEME, "lantern_marks"):
		fail_test("missing API: ObstacleTheme.lantern_marks (tests/API_CONTRACT.md section 47.7)")
		return []
	var content: Dictionary = {"id": "OB08", "hp": hp, "color": color, "rect": Rect2i(2, 3, 1, 1), "lit": false}
	var r: Variant = NA.script(THEME).call("lantern_marks", content, rect)
	return r as Array


func _level22_lanterns() -> Array:
	var level: Variant = LevelLoader.read_level_file("res://levels/level_022.json")
	var out: Array = []
	if level is Dictionary:
		for o in (level as Dictionary).get("objects", []):
			if o is Dictionary and String(o.get("type", "")) == "OB08":
				out.append(o)
	return out


func test_IR175_every_level_22_lantern_has_one_circle_in_the_exact_tile_colour() -> void:
	var lanterns: Array = _level22_lanterns()
	assert_gt(lanterns.size(), 5, "level 22 has lanterns")
	var attempt: LevelAttempt = LevelLoader.load_file("res://levels/level_022.json", {"seed": 5})
	var seen_colors: Dictionary = {}
	for key in attempt.board.all_contents():
		if key.id != "OB08":
			continue
		var m: Array = _marks(String(key.color), int(key.hp))
		if m.is_empty():
			return
		assert_eq(m.size(), 3, "CHANGED 24 Dec 2026 (IR-193): the fill circle, a dark brown outline and a thin light ring; nothing else (no symbol node)")
		var e: Dictionary = _fill(m)
		assert_eq(e.shape, "circle")
		assert_eq(e.color, PieceArt.COLORS[String(key.color)], "the fill is the plain tile's palette colour, exact RGB (%s)" % key.color)
		assert_false(e.has("texture") or e.has("sprite") or e.has("symbol"), "no picture, no symbol")
		assert_gt(float(e.radius), 0.0)
		assert_true(RECT.has_point(e.center), "the circle sits inside the lantern")
		seen_colors[String(key.color)] = true
	assert_gte(seen_colors.size(), 3, "level 22 uses several colours")


func test_IR175_two_lanterns_of_different_colours_give_two_different_palette_circles() -> void:
	var a: Array = _marks("R")
	var b: Array = _marks("B")
	if a.is_empty() or b.is_empty():
		return
	assert_eq(_fill(a).color, PieceArt.COLORS["R"])
	assert_eq(_fill(b).color, PieceArt.COLORS["B"])
	assert_ne(_fill(a).color, _fill(b).color)


func test_IR175_the_same_lantern_gives_the_same_circle_every_time_and_draws_no_random_number() -> void:
	var first: Array = _marks("G")
	if first.is_empty():
		return
	seed(12345)
	var expected: int = randi()
	seed(12345)
	for i in range(5):
		assert_eq(_marks("G"), first, "frame %d: an identical circle (colour, size, position)" % i)
	assert_eq(randi(), expected, "the global random generator is untouched (no random draw)")
	var source: String = FileAccess.get_file_as_string(THEME)
	var a: int = source.find("static func lantern_marks")
	var b: int = source.find("\nstatic func ", a + 10)
	var body: String = source.substr(maxi(a, 0), (b if b > a else source.length()) - maxi(a, 0))
	for banned in ["randi", "randf", "rand_range", "RandomNumberGenerator", "shuffle", "pick_random"]:
		assert_false(body.contains(banned), "lantern_marks uses no %s" % banned)


func test_IR175_the_circle_stays_while_the_screen_is_hit_and_opened() -> void:
	var closed: Array = _marks("Y", 2)
	var hit: Array = _marks("Y", 1)
	var open: Array = _marks("Y", 0)
	if closed.is_empty():
		return
	assert_eq(hit, closed, "one hit on the screen does not change the circle")
	assert_eq(open, closed, "an open lantern shows the same circle until the light-up effect")


func test_IR175_the_marker_draws_only_that_circle() -> void:
	var source: String = FileAccess.get_file_as_string(THEME)
	var a: int = source.find("static func draw_lantern_marker")
	assert_gte(a, 0, "draw_lantern_marker exists")
	if a < 0:
		return
	var b: int = source.find("\nstatic func ", a + 10)
	var body: String = source.substr(a, (b if b > a else source.length()) - a)
	assert_true(body.contains("lantern_marks("), "it draws what lantern_marks returns")
	for banned in ["PieceArt.draw_shape", "draw_texture", "draw_polyline", "draw_colored_polygon", "randi", "randf"]:
		assert_false(body.contains(banned), "no %s: colour only, no shape, no picture" % banned)
	assert_lte(body.count("draw_circle("), 3, "CHANGED (IR-193): the fill, plus at most the outline and ring drawn as circles")


func test_IR175_goals_events_and_coins_are_the_logic_result() -> void:
	# The view change cannot reach the model: lantern_marks is a pure function of the content dictionary and a rect; the model's lantern events stay as IR-74 and IR-121 test them.
	var attempt: LevelAttempt = LevelLoader.load_file("res://levels/level_022.json", {"seed": 5})
	var before: String = JSON.stringify(BoardSnapshot.piece_grid(attempt.board).size())
	var rng_state: int = attempt.board.rng.state
	for c in attempt.board.all_contents():
		if c.id == "OB08":
			_marks(String(c.color), int(c.hp))
	assert_eq(attempt.board.rng.state, rng_state, "the board's random state is unchanged by drawing")
	assert_eq(JSON.stringify(BoardSnapshot.piece_grid(attempt.board).size()), before)
