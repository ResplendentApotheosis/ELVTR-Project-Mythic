# GUT tests for IR-205 (25 Dec 2026, GDD row 501): no colour circle, outline or ring on a lantern; the three old lantern pictures and their .import files are deleted;
# no old key or file name is left in src/ or tests/. REPLACES test_lantern_circle_ir175.gd and test_lantern_outline_ir193.gd (IR-175 and IR-193 are RETIRED).
# The old names are built from pieces below so this file does not contain them itself.
# NEW API (tests/API_CONTRACT.md section 51): lantern_marks and draw_lantern_marker and the colour constants LANTERN_OUTLINE / LANTERN_RING are REMOVED from ObstacleTheme.
# Check: run res://tests/theme/test_lantern_no_circle_ir205.gd.
extends GutTest

const NA := preload("res://tests/helpers/new_api.gd")
const OT: String = "res://src/theme/obstacle_theme.gd"
const OLD_STATES: Array[String] = ["clo" + "sed", "to" + "rn", "op" + "en"]


func _scripts_under(dir: String, out: Array[String]) -> void:
	var d: DirAccess = DirAccess.open(dir)
	if d == null:
		return
	for f in d.get_files():
		if f.ends_with(".gd"):
			out.append(dir.path_join(f))
	for sub in d.get_directories():
		_scripts_under(dir.path_join(sub), out)


func test_IR205_T1_the_six_old_files_are_gone() -> void:
	for state in OLD_STATES:
		var png: String = "res://assets/board/obstacle_ob08_" + state + ".png"
		assert_false(FileAccess.file_exists(png), "%s is deleted" % png)
		assert_false(FileAccess.file_exists(png + ".import"), "%s.import is deleted" % png)


func test_IR205_T2_no_old_key_or_file_name_is_left_in_src_or_tests() -> void:
	var files: Array[String] = []
	_scripts_under("res://src", files)
	_scripts_under("res://tests", files)
	assert_gt(files.size(), 100, "the scan found the scripts")
	var needles: Array[String] = []
	for state in OLD_STATES:
		needles.append("OB08_" + state)
		needles.append("obstacle_ob08_" + state)
	for f in files:
		var text: String = FileAccess.get_file_as_string(f)
		for n in needles:
			assert_false(text.contains(n), "%s must not contain %s" % [f, n])


func test_IR205_T3_no_circle_function_or_colour_constants_are_left() -> void:
	assert_false(NA.has_fn(OT, "lantern_marks"), "lantern_marks (the circle) is removed")
	assert_false(NA.has_fn(OT, "draw_lantern_marker"), "draw_lantern_marker is removed")
	var source: String = FileAccess.get_file_as_string(OT)
	assert_false(source.contains("LANTERN_OUTLINE"), "the outline colour is removed")
	assert_false(source.contains("LANTERN_RING"), "the ring colour is removed")


func test_IR205_T3b_one_lantern_is_one_picture_and_nothing_else() -> void:
	if not NA.has_fn(OT, "content_keys"):
		fail_test("missing API: ObstacleTheme.content_keys (tests/API_CONTRACT.md section 51)")
		return
	for color in ["R", "B", "G", "Y"]:
		for hp in [3, 1, 0]:
			var keys: Array = NA.script(OT).call("content_keys", {"id": "OB08", "hp": hp, "color": color}, Rect2(0, 0, 64, 64))
			assert_eq(keys.size(), 1, "%s hp %d: one picture (IR-173)" % [color, hp])
