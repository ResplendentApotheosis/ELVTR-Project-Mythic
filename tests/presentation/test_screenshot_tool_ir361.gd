# GUT tests for IR-361 (30 Dec 2026, OWNER DECISION in chat): the screenshot tool exists, lists its cases, writes into screenshots/, and screenshots/ is in .gitignore (never committed).
# Only the tool, its case list and .gitignore are tested here (rendering needs a window; the owner or the producer runs the tool and looks at the pictures).
# NEW API (tests/API_CONTRACT_c.md section C3): res://tools/screens/screenshot_tool.gd with const OUT_DIR = "res://screenshots/", const SIZES: Array[Vector2i] = [(412, 915), (538, 802)], const TUTORIAL_LEVELS = [1, 2, 3, 10, 12, 13, 26, 34, 38],
#   static output_names() -> Array[String] (every file name the tool writes, both sizes, for example "tutorial_level_01_412x915.png"; also one story scene, the landing page and one pop-up per size).
# Check: run this file with -gselect=test_screenshot_tool_ir361.
extends GutTest

const TOOL: String = "res://tools/screens/screenshot_tool.gd"
const LEVELS: Array[int] = [1, 2, 3, 10, 12, 13, 26, 34, 38]


func _tool() -> GDScript:
	if not FileAccess.file_exists(TOOL):
		fail_test("missing tool: %s (IR-361)" % TOOL)
		return null
	return load(TOOL) as GDScript


func test_IR361_0_the_tool_exists_and_writes_into_screenshots() -> void:
	var t: GDScript = _tool()
	if t == null:
		return
	var c: Dictionary = t.get_script_constant_map()
	assert_eq(String(c.get("OUT_DIR", "")), "res://screenshots/", "OUT_DIR is the screenshots/ folder")
	var sizes: Array = c.get("SIZES", [])
	assert_eq(sizes, [Vector2i(412, 915), Vector2i(538, 802)], "both viewport sizes")


func test_IR361_1_every_named_screen_has_a_file_name_at_both_sizes() -> void:
	var t: GDScript = _tool()
	if t == null:
		return
	var names: Array = t.call("output_names")
	assert_true(names.has("tutorial_level_01_412x915.png"), "the stable example name exists")
	for size in ["412x915", "538x802"]:
		for level in LEVELS:
			var n: String = "tutorial_level_%02d_%s.png" % [level, size]
			assert_true(names.has(n), "the three-line tutorial picture %s is in the list (IR-361 test 3)" % n)
		for word in ["story", "landing", "popup"]:
			assert_true(names.any(func(x: Variant) -> bool: return String(x).begins_with(word) and String(x).ends_with("_%s.png" % size)), "a %s picture at %s is in the list" % [word, size])
	assert_eq(names.size(), 2 * (LEVELS.size() + 3), "exactly the listed cases: %d tutorial levels + story + landing + pop-up, at two sizes" % LEVELS.size())
	var seen: Dictionary = {}
	for n in names:
		assert_false(seen.has(n), "stable, unique name %s" % n)
		seen[n] = true


func test_IR361_2_screenshots_folder_is_listed_in_gitignore() -> void:
	var lines: PackedStringArray = FileAccess.get_file_as_string("res://.gitignore").split("\n")
	var found: bool = false
	for l in lines:
		var s: String = l.strip_edges()
		if s == "screenshots/" or s == "/screenshots/" or s == "screenshots" or s == "/screenshots":
			found = true
	assert_true(found, ".gitignore has a line `screenshots/` so the pictures are never committed")
