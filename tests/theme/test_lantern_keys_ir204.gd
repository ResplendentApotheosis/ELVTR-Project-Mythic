# GUT tests for IR-204 (25 Dec 2026, GDD row 501): the paper-screen lantern picture is chosen by colour and state: 12 keys OB08_{r,b,g,y}_{closed,torn,open}.
# CHANGES ObstacleTheme.lantern_key (old signature: screen_hp only). OQ-300: the goal icon uses the colour of the first lantern of the level, state closed.
# NEW API (tests/API_CONTRACT.md section 51): ObstacleTheme.lantern_key(screen_hp: int, color: String) -> String; ObstacleTheme.content_keys(content, rect) -> Array[String];
#   GoalIcon.key_for(id, is_fragment, lantern_color = "") -> String; GoalIcon.first_lantern_color(level: Dictionary) -> String (board letter of the first OB08 in "objects", "" if none).
# Check: run res://tests/theme/test_lantern_keys_ir204.gd.
extends GutTest

const NA := preload("res://tests/helpers/new_api.gd")
const AF := preload("res://tests/helpers/art_files.gd")
const BB := preload("res://tests/helpers/board_builder.gd")
const OT: String = "res://src/theme/obstacle_theme.gd"
const LETTER: Dictionary = {"R": "r", "B": "b", "G": "g", "Y": "y"}
const CELL: Rect2 = Rect2(0, 0, 64, 64)


func _key(hp: int, color: String) -> String:
	var info: Dictionary = {}
	for m in NA.script(OT).get_script_method_list():
		if String(m.name) == "lantern_key":
			info = m
	if info.is_empty() or (info.args as Array).size() < 2:
		fail_test("missing API: ObstacleTheme.lantern_key(screen_hp, color) (tests/API_CONTRACT.md section 51)")
		return "<missing>"
	return String(NA.script(OT).call("lantern_key", hp, color))


func _keys(content: Dictionary) -> Array:
	if not NA.has_fn(OT, "content_keys"):
		fail_test("missing API: ObstacleTheme.content_keys (tests/API_CONTRACT.md section 51)")
		return ["<missing>"]
	return NA.script(OT).call("content_keys", content, CELL) as Array


func test_IR204_T1_lantern_key_for_every_hp_and_colour() -> void:
	for color in LETTER:
		for hp in [3, 2]:
			assert_eq(_key(hp, color), "OB08_%s_closed" % LETTER[color])
		assert_eq(_key(1, color), "OB08_%s_torn" % LETTER[color])
		assert_eq(_key(0, color), "OB08_%s_open" % LETTER[color])


func test_IR204_T2_the_twelve_keys_and_files() -> void:
	for l in ["r", "b", "g", "y"]:
		for state in ["closed", "torn", "open"]:
			var key: String = "OB08_%s_%s" % [l, state]
			AF.check_key(self, key, "res://assets/board/obstacle_ob08_%s_%s.png" % [l, state])
			assert_true(ObstacleTheme.has_art(key), "has_art %s (run --import once so the new files are imported)" % key)


func test_IR204_T3_a_red_lantern_is_closed_then_torn_then_open() -> void:
	assert_eq(_keys({"id": "OB08", "hp": 2, "color": "R"}), ["OB08_r_closed"])
	assert_eq(_keys({"id": "OB08", "hp": 1, "color": "R"}), ["OB08_r_torn"])
	assert_eq(_keys({"id": "OB08", "hp": 0, "color": "R"}), ["OB08_r_open"], "screen gone, not yet lit")


func test_IR204_T3b_a_real_lantern_walks_the_three_pictures_through_the_snapshot() -> void:
	var board: BoardModel = BB.blank()
	BB.add_lantern(board, 4, 4, 2, "B")
	var obstacles: Dictionary = BoardSnapshot.obstacle_grid(board)
	assert_eq(_keys(obstacles.content[Vector2i(4, 4)]), ["OB08_b_closed"])
	BoardSnapshot.apply_hit(obstacles, "content", Vector2i(4, 4), "OB08", 1)
	assert_eq(_keys(obstacles.content[Vector2i(4, 4)]), ["OB08_b_torn"])
	BoardSnapshot.apply_hit(obstacles, "content", Vector2i(4, 4), "OB08", 0)
	assert_eq(_keys(obstacles.content[Vector2i(4, 4)]), ["OB08_b_open"])


func test_IR204_T4_two_colours_draw_two_keys_and_the_picture_is_deterministic() -> void:
	var a: Array = _keys({"id": "OB08", "hp": 2, "color": "G"})
	var b: Array = _keys({"id": "OB08", "hp": 2, "color": "Y"})
	assert_ne(a, b)
	seed(99)
	var expected: int = randi()
	seed(99)
	for i in range(5):
		assert_eq(_keys({"id": "OB08", "hp": 2, "color": "G"}), a)
	assert_eq(randi(), expected, "no random draw")
	assert_eq(a.size(), 1, "one picture per lantern")


func test_IR204_T5_an_unknown_colour_gives_empty_key_no_error() -> void:
	assert_eq(_key(2, "P"), "")
	assert_eq(_key(1, ""), "")
	assert_eq(_key(0, "red"), "", "level words are mapped to letters by the loader; the theme takes the letter only")


func test_IR204_T6_goal_icon_uses_the_first_lanterns_colour_closed() -> void:
	if not NA.has_fn("res://src/presentation/goal_icon.gd", "key_for"):
		fail_test("missing API: GoalIcon.key_for")
		return
	var info: Dictionary = {}
	for m in NA.script("res://src/presentation/goal_icon.gd").get_script_method_list():
		if String(m.name) == "key_for":
			info = m
	if (info.args as Array).size() < 3:
		fail_test("missing API: GoalIcon.key_for(id, is_fragment, lantern_color = \"\") (tests/API_CONTRACT.md section 51)")
		return
	var s: Script = NA.script("res://src/presentation/goal_icon.gd")
	assert_eq(s.call("key_for", "OB08", false, "B"), "OB08_b_closed")
	assert_eq(s.call("key_for", "OB08", false, "Y"), "OB08_y_closed")


func test_IR204_T6b_first_lantern_colour_of_a_level_file() -> void:
	var path: String = "res://src/presentation/goal_icon.gd"
	if not NA.has_fn(path, "first_lantern_color"):
		fail_test("missing API: GoalIcon.first_lantern_color(level) (tests/API_CONTRACT.md section 51)")
		return
	var s: Script = NA.script(path)
	var level: Dictionary = {"objects": [{"type": "OB02", "x": 0, "y": 0, "hp": 1}, {"type": "OB08", "x": 1, "y": 3, "hp": 1, "color": "blue"}, {"type": "OB08", "x": 2, "y": 3, "hp": 1, "color": "red"}]}
	assert_eq(s.call("first_lantern_color", level), "B")
	assert_eq(s.call("first_lantern_color", {"objects": []}), "")
	var lvl22: Variant = LevelLoader.read_level_file("res://levels/level_022.json")
	assert_eq(s.call("first_lantern_color", lvl22), "R", "level 22 starts with a red lantern")
