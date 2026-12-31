# GUT tests for IR-360 (30 Dec 2026, OWNER DECISION in chat): the shiver detector tool in tools/timing, and the four step-7 debug switches (PIECE_MIPMAPS, PIECE_PIXEL_SNAP, LANDING_SETTLE_GUARD, FPS_CAP_60), each default OFF.
# The tool MUST exist (a missing file is a FAILURE, never pending). Names are the test-engineer's proposal (tests/API_CONTRACT_c.md section C2); the engineer may rename only by telling test-engineer.
# NEW API: res://tools/timing/shiver_detector.gd (class_name ShiverDetector): static detect(track, planned, level, move) -> Array[Dictionary], static scan_plan(steps, before, level, move) -> Array[Dictionary],
#   static format_line(d) -> String, static report_text(lines, moves_measured) -> String, static write_report(lines, moves_measured, path = REPORT_PATH) -> String, const REPORT_PATH.
#   res://src/presentation/debug_switches.gd (class_name DebugSwitches): static var PIECE_MIPMAPS, PIECE_PIXEL_SNAP, LANDING_SETTLE_GUARD, FPS_CAP_60 (all false).
#   res://src/presentation/landing_guard.gd (class_name LandingGuard): static settle_then_fall(settle_from, settle_dur, new_start, new_to, fall_dur, guard, dt) -> Array[Vector2].
# Track format: Array of {"t": float, "cell": Vector2i, "pos": Vector2 (px, y grows downward), "writer": String}; planned: Array of {"cell": Vector2i, "start": float, "end": float} (a plan bounce window).
# Check: run this file with -gselect=test_shiver_tool_ir360.
extends GutTest

const JM := preload("res://tests/helpers/juice_moves.gd")
const JS := preload("res://tests/helpers/juice_switch.gd")
const P := preload("res://tests/helpers/pace.gd")
const TOOL: String = "res://tools/timing/shiver_detector.gd"
const SW: String = "res://src/presentation/debug_switches.gd"
const GUARD: String = "res://src/presentation/landing_guard.gd"
const NAMES: Array[String] = ["PIECE_MIPMAPS", "PIECE_PIXEL_SNAP", "LANDING_SETTLE_GUARD", "FPS_CAP_60"]
const FRAME: float = 1.0 / 60.0


func after_each() -> void:
	for n in NAMES:
		JS.set_switch(SW, n, true)
	JS.restore_juice()


func _tool() -> GDScript:
	if not FileAccess.file_exists(TOOL):
		fail_test("missing tool: %s (IR-360; the shiver detector is required, this is not pending)" % TOOL)
		return null
	return load(TOOL) as GDScript


## A tile at x 0 moving down 60 px/s, going UP 2 px for one frame at t = 0.5, then down again. Writer "fall tween" except the reversal frame: "land_offset".
func _track(cell: Vector2i) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var y: float = 100.0
	for i in range(60):
		var t: float = float(i) * FRAME
		y += 1.0
		var writer: String = "fall tween"
		if i == 30:
			y -= 3.0   # up 2 px net
			writer = "land_offset"
		out.append({"t": t, "cell": cell, "pos": Vector2(0.0, y), "writer": writer})
	return out


func test_IR360_1_the_tool_exists_and_logs_a_two_pixel_reversal_with_its_writer() -> void:
	var tool: GDScript = _tool()
	if tool == null:
		return
	var lines: Array = tool.call("detect", _track(Vector2i(3, 4)), [], 7, 12)
	assert_eq(lines.size(), 1, "one reversal outside any plan step gives one line")
	if lines.is_empty():
		return
	var d: Dictionary = lines[0]
	assert_eq(int(d.get("level", -1)), 7, "level")
	assert_eq(int(d.get("move", -1)), 12, "move")
	assert_eq(d.get("cell"), Vector2i(3, 4), "tile cell")
	assert_eq(String(d.get("axis", "")), "y", "axis y")
	assert_true(d.has("t") and d.has("before") and d.has("at") and d.has("after"), "frame time and the positions before, at and after the reversal")
	assert_false(bool(d.get("planned", true)), "not named by a plan step")
	assert_eq(String(d.get("writer", "")), "land_offset", "the writer of the position is named")
	var text: String = String(tool.call("format_line", d))
	for part in ["7", "12", "y", "land_offset"]:
		assert_true(text.contains(part), "the printed line shows %s: %s" % [part, text])


func test_IR360_1b_the_same_track_inside_a_planned_bounce_gives_no_line() -> void:
	var tool: GDScript = _tool()
	if tool == null:
		return
	var planned: Array = [{"cell": Vector2i(3, 4), "start": 0.4, "end": 0.6}]
	assert_eq((tool.call("detect", _track(Vector2i(3, 4)), planned, 7, 12) as Array).size(), 0, "a planned bounce (a plan step names it, IR-293) is not a shiver")
	var other: Array = [{"cell": Vector2i(0, 0), "start": 0.4, "end": 0.6}]
	assert_eq((tool.call("detect", _track(Vector2i(3, 4)), other, 7, 12) as Array).size(), 1, "a window on another cell does not excuse it")


func test_IR360_2_a_seeded_move_with_both_juice_switches_off_lists_every_reversal_with_a_writer() -> void:
	var tool: GDScript = _tool()
	if tool == null:
		return
	JS.set_switch(JS.AS_PATH, "SWAP_WOBBLE_ENABLED", false)
	JS.set_switch(JS.AS_PATH, "LANDING_JUICE_ENABLED", false)
	for id in ["plain", "cascade", "invalid", "rocket"]:
		var r: Dictionary = JM.run(id)
		var lines: Array = tool.call("scan_plan", r.steps, r.before, 1, 1)
		for d in lines:
			assert_ne(String((d as Dictionary).get("writer", "")), "", "%s: every logged reversal names its writer: %s" % [id, d])
		print("IR360 %s: %d reversal(s) outside planned bounces" % [id, lines.size()])
		assert_gt((r.steps as Array).size(), 0, "%s: the seeded move has plan steps to scan" % id)
		assert_ne(String(tool.call("report_text", lines, 1)), "", "%s: the report text is not empty" % id)


func test_IR360_3_the_four_switches_exist_once_default_on_and_change_only_drawing() -> void:
	for n in NAMES:
		assert_eq(JS.get_switch(SW, n), true, "%s exists and is TRUE by default on final/visuals-v3 (missing API: DebugSwitches.%s)" % [n, n])
		var defs: Array[Dictionary] = P.grep(["res://src", "res://scenes"], "(?m)^\\s*(const|static var|var)\\s+%s\\b" % n)
		assert_eq(defs.size(), 1, "one definition of %s: %s" % [n, defs])
	assert_eq(JS.get_switch(SW, "LOG_SHIVERS"), false, "LOG_SHIVERS is false by default")
	assert_eq(JS.get_switch(SW, "VIEWPORT_PIXEL_SNAP"), true, "VIEWPORT_PIXEL_SNAP is true by default")
	for n in NAMES:
		for id in ["plain", "cascade"]:
			JS.set_switch(SW, n, false)
			var off: Dictionary = JM.run(id)
			assert_true(JS.set_switch(SW, n, true), "%s can be set at run time" % n)
			var on: Dictionary = JM.run(id)
			JS.set_switch(SW, n, true)
			assert_eq(on.sig, off.sig, "%s on/off, %s: identical events" % [n, id])
			assert_eq(BoardSnapshot.piece_grid(on.board), BoardSnapshot.piece_grid(off.board), "%s on/off, %s: identical final board" % [n, id])
			assert_eq(on.steps, off.steps, "%s on/off, %s: the plan is the same (the switch changes only drawing)" % [n, id])


func test_IR360_4_landing_settle_guard_on_gives_one_continuous_track_when_a_landed_piece_falls_again() -> void:
	if not FileAccess.file_exists(GUARD):
		fail_test("missing API: LandingGuard (%s), tests/API_CONTRACT_c.md C2" % GUARD)
		return
	var g: GDScript = load(GUARD) as GDScript
	# a piece settles from y 100 for 0.12 s, but a new fall begins at 0.06 s towards y 164 (one cell of 64 px), lasting 0.3 s
	var on: Array = g.call("settle_then_fall", Vector2(0, 100), 0.12, 0.06, Vector2(0, 164), 0.3, true, FRAME)
	assert_gt(on.size(), 10, "the guarded track has samples")
	var worst_up: float = 0.0
	var worst_jump: float = 0.0
	for i in range(1, on.size()):
		var dy: float = (on[i] as Vector2).y - (on[i - 1] as Vector2).y
		worst_up = maxf(worst_up, -dy)
		worst_jump = maxf(worst_jump, absf(dy))
	assert_lte(worst_up, 0.001, "guard on: no frame moves back up (no jump back to a stale start)")
	assert_lte(worst_jump, 12.0, "guard on: no single-frame jump (one continuous track)")
	assert_almost_eq((on[on.size() - 1] as Vector2).y, 164.0, 0.01, "and it ends on the new cell")
	var off: Array = g.call("settle_then_fall", Vector2(0, 100), 0.12, 0.06, Vector2(0, 164), 0.3, false, FRAME)
	var off_up: float = 0.0
	for i in range(1, off.size()):
		off_up = maxf(off_up, (off[i - 1] as Vector2).y - (off[i] as Vector2).y)
	print("IR360 guard off: largest upward step %.2f px (the stale start the guard removes)" % off_up)


func test_IR360_5_the_report_is_written_under_tools_timing_and_says_none_when_nothing_is_found() -> void:
	var tool: GDScript = _tool()
	if tool == null:
		return
	var path: String = String(tool.get_script_constant_map().get("REPORT_PATH", ""))
	assert_true(path.begins_with("res://tools/timing/"), "REPORT_PATH is under tools/timing: %s" % path)
	var text: String = String(tool.call("report_text", [], 40))
	assert_true(text.to_lower().contains("none"), "prints none when nothing is found: " + text)
	assert_true(text.contains("40"), "and the moves measured (40)")
	var tmp: String = "res://tools/timing/zz_shiver_test_report.txt"
	var written: String = String(tool.call("write_report", [], 40, tmp))
	assert_true(FileAccess.file_exists(tmp), "the report file is written (%s)" % written)
	assert_true(FileAccess.get_file_as_string(tmp).to_lower().contains("none"), "the file says none")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp))
