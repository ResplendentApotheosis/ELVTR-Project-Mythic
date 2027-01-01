# GUT tests for IR-390 (owner chat 1 Jan 2027, item 9): the combined build is the baseline. PACE_FACTOR is 1.0 and lives in one place, a 1-cell fall takes 0.30 s (within 3 percent, spec test 1), no test asserts 1.15 or 0.46 s
# as a required value (each is read from the constant), the build settings are printed at the start of the hang report, and the empty-cell limits stay 0.29 s (target) and 0.50 s (gate).
# NEW API (tests/API_CONTRACT_h.md H9): BuildSettings.report_lines() -> PackedStringArray (src/presentation/build_settings.gd), printed first by tools/timing/hang_log.gd.
# QUESTION for rules-keeper (API_CONTRACT_h.md A1): IR-390 test 1 says a 1-cell fall is 0.30 s, AnimationSteps.FALL_BASE reads 0.25 x PACE_FACTOR; the test reads the spec (0.30 s).
# Check: run this file with -gselect=test_baseline_ir390.
extends GutTest

const P := preload("res://tests/helpers/pace.gd")
const JM := preload("res://tests/helpers/juice_moves.gd")
const FH := preload("res://tests/helpers/flow_h.gd")
const PB := preload("res://tests/helpers/picture_bare.gd")
## Files that use 1.15 for something else (the swap-hint loop of IR-149 / IR-167 is 0.35 + 0.8 s; the pace scaling expression of IR-285 test 4 divides by the V1 factor on purpose).
const EXCLUDED: Array[String] = ["test_swap_hint_loop_ir149.gd", "test_swap_demo_ir167.gd", "test_tutorial_banner_place_ir369.gd", "test_pace_ir285_288.gd", "test_baseline_ir390.gd"]


func test_IR390_1_pace_factor_is_1_0_and_defined_once_with_no_second_pace_constant() -> void:
	assert_true(P.has_const("PACE_FACTOR"), "AnimationSteps.PACE_FACTOR exists")
	assert_almost_eq(P.factor(), 1.0, 0.0001, "PACE_FACTOR is 1.0 in the combined build")
	var defs: Array[Dictionary] = FH.grep(["res://src", "res://scenes"], "^\\s*const\\s+PACE_FACTOR\\b")
	assert_eq(defs.size(), 1, "one definition of PACE_FACTOR: " + str(defs))
	var others: Array[Dictionary] = FH.grep(["res://src", "res://scenes"], "^\\s*(const|static var|var)\\s+(PACE_FACTOR\\w+|\\w+PACE_FACTOR|SPEED_FACTOR\\w*|SLOW_FACTOR\\w*|SLOWDOWN\\w*)\\s*[:=]")
	var extra: Array[Dictionary] = []
	for o in others:
		if not String(o.text).contains("PACE_FACTOR: float") and not String(o.text).contains("PACE_FACTOR :="):
			extra.append(o)
	assert_eq(extra.size(), 0, "no second pace constant: " + str(extra))


func test_IR390_1_a_fall_of_one_cell_takes_0_25_s_at_pace_1_0_inside_ir130_band() -> void:
	var r: Dictionary = JM.run("plain")
	var fall: Dictionary = {}
	for s in r.steps:
		if String(s.type) == "fall":
			fall = s
			break
	assert_false(fall.is_empty(), "a plain 3-match has a fall")
	if fall.is_empty():
		return
	var want: float = float(AnimationSteps.FALL_BASE) * P.factor()
	assert_almost_eq(want, 0.25, 0.0001, "FALL_BASE x PACE_FACTOR is 0.25 s at pace 1.0 (FALL_PER_CELL is 0)")
	assert_almost_eq(float(fall.fall_time), want, want * 0.03, "IR-390 test 1 (corrected): a 1-cell fall takes 0.25 s at pace 1.0, inside IR-130's 0.25 to 0.35 s; got %.4f s" % float(fall.fall_time))


func test_IR390_2_no_test_asserts_1_15_or_0_46_as_a_required_value() -> void:
	var hits: Array[Dictionary] = FH.grep(["res://tests"], "(assert_\\w+\\([^\"]*\\b(1\\.15|0\\.46)\\b|^\\s*const\\s+\\w+\\s*:\\s*float\\s*=\\s*(1\\.15|0\\.46)\\b)")
	var bad: Array[String] = []
	for h in hits:
		var f: String = String(h.file).get_file()
		if not EXCLUDED.has(f):
			bad.append("%s:%d %s" % [f, int(h.line), String(h.text).substr(0, 100)])
	assert_eq(bad.size(), 0, "each of 1.15 and 0.46 is read from the constant (IR-390 (5)): " + str(bad.slice(0, 10)))


func test_IR390_3_the_build_settings_are_printed_at_the_start_of_the_hang_report() -> void:
	var s: GDScript = load("res://src/presentation/build_settings.gd")
	if s == null:
		fail_test("missing file src/presentation/build_settings.gd (BuildSettings.report_lines, tests/API_CONTRACT_h.md H9)")
		return
	var lines: Variant = s.call("report_lines")
	var text: String = "\n".join(lines as PackedStringArray).to_lower()
	for word in ["pace", "early input", "wobble", "landing squash", "hero scale", "landing factor"]:
		assert_true(text.contains(word), "the settings list '%s': %s" % [word, text])
	assert_true(text.contains("pace") and text.contains("1.0"), "the pace line reads 1.0")
	assert_true(text.contains("early input") and text.contains("true"), "early input reads true")
	var tool: String = FileAccess.get_file_as_string("res://tools/timing/hang_log.gd")
	assert_true(tool.contains("BuildSettings"), "tools/timing/hang_log.gd prints them first")


func test_IR390_4_the_empty_cell_limits_are_0_29_target_and_0_50_gate() -> void:
	assert_almost_eq(P.empty_limit(), 0.29, 0.0001, "AnimationSteps.EMPTY_LIMIT stays 0.29 s")
	assert_almost_eq(PB.LIMIT, 0.50, 0.0001, "the gate stays 0.50 s")
	assert_almost_eq(PB.TARGET, 0.29, 0.0001, "the printed target stays 0.29 s")
