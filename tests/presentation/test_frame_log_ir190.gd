# GUT tests for IR-190 (owner round 10 item 4, 24 Dec 2026): the timing tool plays the same moves on Level 1 and Level 17 and writes a report comparing them. The window part cannot run in a test, so the
# logic that makes the report is a pure class that these tests drive with made-up numbers; the tool script must exist and use it.
# NEW API (tests/API_CONTRACT.md section 49.4): FrameLog (tools/timing/frame_log.gd, class_name FrameLog, all static):
#   const MOVES: Array[String]  the 10 moves of IR-165 (2) in order; const ORDER: Array[String] = ["l1_first", "l17_first", "l1_repeat", "l17_repeat", "l17_fresh"]
#   summarise(frame_ms: Array) -> {"frames": int, "median": float, "p99": float, "max": float, "over_25": int}
#   node_counts(root: Node) -> {"pictures": int, "effects": int, "tweens": int, "nodes": int}   (pictures = group "piece_pictures" under root; nodes = subtree size; tweens = MotionRegistry.total_active())
#   compare(a: Dictionary, b: Dictionary) -> {"median_diff": float (b - a), "p99_diff": float, "flags": Array[String]}; a, b = {"label", "summary", "slow": [{"ms", "step"}]}
#       flags: "median_ratio" when one median is over 1.5 x the other; "slow_frame:<label>:<ms>:<step>" for every frame over 25 ms
#   leak_flag(first: Dictionary, repeat: Dictionary) -> bool     true when repeat.pictures_at_start (any move) is greater than first's
#   report(blocks: Dictionary, machine: String, build: String) -> String     blocks: ORDER key -> {"label", "summary", "slow", "moves": Array[String], "counts": Array}
# tools/timing/frame_compare.gd: the window tool (extends SceneTree), plays FrameLog.MOVES on res://levels/level_001.json and level_017.json in FrameLog.ORDER.
# Check: run res://tests/presentation/test_frame_log_ir190.gd.
extends GutTest

const FL: String = "res://tools/timing/frame_log.gd"
const NA := preload("res://tests/helpers/new_api.gd")
const R9 := preload("res://tests/helpers/round9.gd")


func _call(fn: String, args: Array) -> Variant:
	if not NA.has_fn(FL, fn):
		fail_test("missing API: FrameLog.%s (tests/API_CONTRACT.md section 49.4)" % fn)
		return null
	return NA.script(FL).callv(fn, args)


func _block(label: String, frames: Array, slow: Array = []) -> Dictionary:
	return {"label": label, "summary": _call("summarise", [frames]), "slow": slow, "moves": ["plain_3", "cascade_3"], "counts": [{"pictures": 81, "effects": 3, "tweens": 0, "nodes": 400}]}


func test_IR190_T0_the_move_list_and_the_run_order_are_the_specified_ones() -> void:
	if not NA.has_fn(FL, "summarise"):
		fail_test("missing API: FrameLog (tests/API_CONTRACT.md section 49.4)")
		return
	var c: Dictionary = NA.script(FL).get_script_constant_map()
	assert_eq(c.get("ORDER", []), ["l1_first", "l17_first", "l1_repeat", "l17_repeat", "l17_fresh"], "Level 1, Level 17, Level 1 repeat, Level 17 repeat, then Level 17 alone in a fresh session")
	assert_eq((c.get("MOVES", []) as Array).size(), 10, "the ten moves of IR-165 (2)")
	for name in ["plain_3", "invalid_swap", "cascade_3", "rocket_tap", "firecracker_tap", "crane_firecracker", "orb_rocket_7", "orb_crane", "orb_orb", "finale_10"]:
		assert_true((c.get("MOVES", []) as Array).has(name), name)


func test_IR190_T1_a_block_has_frame_count_median_p99_max_and_the_count_over_25_ms() -> void:
	var frames: Array = []
	for i in range(100):
		frames.append(10.0 + float(i) * 0.1)   # 10.0 to 19.9 ms
	frames[99] = 40.0
	var s: Variant = _call("summarise", [frames])
	if s == null:
		return
	assert_eq(int(s.frames), 100)
	assert_almost_eq(float(s.median), 15.0, 0.1, "median")
	assert_almost_eq(float(s.max), 40.0, 0.0001, "max")
	assert_gte(float(s.p99), 19.0, "99th percentile is at the top of the range")
	assert_eq(int(s.over_25), 1, "one frame over 25 ms")


func test_IR190_T2_the_difference_lines_and_the_flags() -> void:
	var a: Dictionary = _block("Level 1", [10.0, 11.0, 12.0, 13.0, 14.0])
	var b: Dictionary = _block("Level 17", [20.0, 21.0, 22.0, 23.0, 24.0])
	var d: Variant = _call("compare", [a, b])
	if d == null:
		return
	assert_almost_eq(float(d.median_diff), 10.0, 0.01, "Level 17 minus Level 1, median")
	assert_almost_eq(float(d.p99_diff), 10.0, 0.5, "and 99th percentile")
	assert_true((d.flags as Array).has("median_ratio"), "a median more than 1.5 x the other is flagged")
	var ok: Variant = _call("compare", [a, _block("Level 17", [11.0, 12.0, 13.0, 14.0, 15.0])])
	assert_false((ok.flags as Array).has("median_ratio"), "close medians are not flagged")


func test_IR190_T3_a_40_ms_frame_on_level_17_is_listed_with_the_step_playing() -> void:
	var a: Dictionary = _block("Level 1", [10.0, 11.0, 12.0])
	var b: Dictionary = _block("Level 17", [10.0, 40.0, 12.0], [{"ms": 40.0, "step": "fall"}])
	var d: Variant = _call("compare", [a, b])
	if d == null:
		return
	var found: bool = false
	for f in d.flags:
		if String(f).begins_with("slow_frame:") and String(f).contains("Level 17") and String(f).contains("40") and String(f).contains("fall"):
			found = true
	assert_true(found, "a slow_frame flag names Level 17, 40 ms and the step: %s" % [d.flags])


func test_IR190_T4_a_repeat_with_more_pictures_than_the_first_run_is_a_leak() -> void:
	var first: Dictionary = {"pictures_at_start": 81}
	assert_true(_call("leak_flag", [first, {"pictures_at_start": 81}]) == false, "equal counts: no leak")
	assert_true(_call("leak_flag", [first, {"pictures_at_start": 83}]) == true, "two extra pictures at the start of the repeat: a leak (IR-177)")


func test_IR190_T5_the_report_has_a_block_per_level_and_the_difference_and_changes_nothing() -> void:
	var blocks: Dictionary = {"l1_first": _block("Level 1", [10.0, 11.0, 12.0]), "l17_first": _block("Level 17", [14.0, 15.0, 16.0]),
		"l1_repeat": _block("Level 1", [10.0, 11.0, 12.0]), "l17_repeat": _block("Level 17", [14.0, 15.0, 16.0]), "l17_fresh": _block("Level 17", [14.0, 15.0, 16.0])}
	var copy: Dictionary = blocks.duplicate(true)
	var text: Variant = _call("report", [blocks, "test machine", "test build"])
	if text == null:
		return
	var t: String = String(text)
	for needle in ["Level 1", "Level 17", "test machine", "test build", "median", "p99", "pictures", "tweens", "nodes", "plain_3", "difference"]:
		assert_true(t.to_lower().contains(needle.to_lower()), "the report mentions '%s'" % needle)
	assert_eq(blocks, copy, "the report only reads its data (no game state, no input changes)")


func test_IR190_T6_node_counts_read_a_real_view() -> void:
	var att: LevelAttempt = LevelLoader.load_file(LevelLoader.level_path(1), {"seed": 3})
	var view: GreyboxBoardView = GreyboxBoardView.new()
	add_child_autofree(view)
	view.setup(att.board)
	var n: Variant = _call("node_counts", [view])
	if n == null:
		return
	assert_eq(int(n.pictures), R9.pictures(view).size(), "pictures = the piece_pictures group under the view (IR-177)")
	assert_eq(int(n.nodes), R9.subtree(view), "nodes = the whole subtree")
	assert_gte(int(n.tweens), 0)
	assert_true(n.has("effects"))


func test_IR190_T7_the_window_tool_exists_and_uses_the_pure_class() -> void:
	var path: String = "res://tools/timing/frame_compare.gd"
	assert_true(FileAccess.file_exists(path), "tools/timing/frame_compare.gd exists")
	if not FileAccess.file_exists(path):
		return
	var src: String = FileAccess.get_file_as_string(path)
	assert_true(src.contains("FrameLog"), "it builds its report with FrameLog")
	assert_true(src.contains("level_001") or src.contains("level_path(1)") or src.contains("(1)"), "it plays Level 1")
	assert_true(src.contains("level_017") or src.contains("level_path(17)") or src.contains("(17)"), "and Level 17")
