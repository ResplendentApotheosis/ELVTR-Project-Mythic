# GUT tests for IR-204 (25 Dec 2026, GDD row 501), now under IR-270 and IR-275 (28 Dec 2026): the paper-screen lantern picture is chosen by colour and stage: 12 keys OB08_{r,b,g,y}_{closed,open,lit}.
# CHANGES ObstacleTheme.lantern_key (old signature: screen_hp only). OQ-300: the goal icon uses the colour of the first lantern of the level, state closed.
# NEW API (tests/API_CONTRACT.md section 51): ObstacleTheme.lantern_key(screen_hp: int, color: String) -> String; ObstacleTheme.content_keys(content, rect) -> Array[String];
#   GoalIcon.key_for(id, is_fragment, lantern_color = "") -> String; GoalIcon.first_lantern_color(level: Dictionary) -> String (board letter of the first OB08 in "objects", "" if none).
# Check: run res://tests/theme/test_lantern_keys_ir204.gd.
extends GutTest

const NA := preload("res://tests/helpers/new_api.gd")
const LV2 := preload("res://tests/helpers/lantern_v2.gd")
const AF := preload("res://tests/helpers/art_files.gd")
const BB := preload("res://tests/helpers/board_builder.gd")
const OT: String = "res://src/theme/obstacle_theme.gd"
const LETTER: Dictionary = {"R": "r", "B": "b", "G": "g", "Y": "y"}
const CELL: Rect2 = Rect2(0, 0, 64, 64)


# CHANGED 28 Dec 2026 (IR-270, IR-275): tests 1 to 3 of IR-204 are SUPERSEDED. T1 and T2 moved to tests/theme/test_lantern_v2_ir270.gd (12 keys, new
# lantern_key(colour, stage)); T3 and T3b stay (they still hold under IR-270 when hp_start is absent or equal to hp); T4 and T5 stay, T5 uses the new signature.
func _key(color: String, stage: String) -> String:
	return LV2.key(self, color, stage)


func _keys(content: Dictionary) -> Array:
	if not NA.has_fn(OT, "content_keys"):
		fail_test("missing API: ObstacleTheme.content_keys (tests/API_CONTRACT.md section 51)")
		return ["<missing>"]
	return NA.script(OT).call("content_keys", content, CELL) as Array


func test_IR204_T3_a_red_lantern_is_closed_then_open_then_lit() -> void:
	assert_eq(_keys({"id": "OB08", "hp": 2, "color": "R"}), ["OB08_r_closed"])
	assert_eq(_keys({"id": "OB08", "hp": 1, "color": "R"}), ["OB08_r_open"])
	assert_eq(_keys({"id": "OB08", "hp": 0, "color": "R"}), ["OB08_r_lit"], "screen gone, not yet lit: H = 1, the lit picture rests (IR-270)")


func test_IR204_T3b_a_real_lantern_walks_closed_open_lit_through_the_snapshot() -> void:
	var board: BoardModel = BB.blank()
	BB.add_lantern(board, 4, 4, 2, "B")
	var obstacles: Dictionary = BoardSnapshot.obstacle_grid(board)
	assert_eq(_keys(obstacles.content[Vector2i(4, 4)]), ["OB08_b_closed"])
	BoardSnapshot.apply_hit(obstacles, "content", Vector2i(4, 4), "OB08", 1)
	assert_eq(_keys(obstacles.content[Vector2i(4, 4)]), ["OB08_b_open"])
	BoardSnapshot.apply_hit(obstacles, "content", Vector2i(4, 4), "OB08", 0)
	assert_eq(_keys(obstacles.content[Vector2i(4, 4)]), ["OB08_b_lit"])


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
	assert_eq(_key("P", "closed"), "")
	assert_eq(_key("", "lit"), "")
	assert_eq(_key("red", "open"), "", "level words are mapped to letters by the loader; the theme takes the letter only")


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
