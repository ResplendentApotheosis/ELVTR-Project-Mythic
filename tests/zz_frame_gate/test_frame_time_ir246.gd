# GUT tests for IR-245, IR-246, IR-247 (NEW 28 Dec 2026, owner playtest 27 Dec 2026 sections 1 and 4): the headless frame-time gate. Each input of the owner's list is played on a real board view and queue;
# the gap between two drawn frames while pieces move must stay under 130 ms. Finale inputs (win move + finale, played to the end): levels 1, 2, 3, 9, 12, 14, 23, 24, 28, 29, 35, 38.
# Play inputs (level @ moves left): 2@6, 10@29, 14@12, 15@24, 16@26 (debris), 20@8, 22@24 (Crane fill), 34@22, 36@14, 39@5 (sideways Rocket). Judder (a redraw only every second frame, 3 beats in a row)
# is also checked for the finale of level 38 and for 14@12, 15@24, 16@26. The boards are fixed by seed: the bot's first win on each finale level, the best cascade or debris move at the start of a play level.
# These are a measurement of the build, as IR-232 is: wall-clock frames in a headless run (OQ-325 (c): not a phone). Every test prints "FRAMEGATE <tag> max <ms> in <step>" so the report can list the worst gaps.
# Lives in tests/zz_frame_gate so it runs LAST: its played scenes leave dead tweens in the scene tree that break the count in IR-173 if they run before it. Helper: tests/helpers/frame_gate.gd. Check: run res://tests/zz_frame_gate/test_frame_time_ir246.gd (about 2 to 4 minutes).
extends GutTest

const FG := preload("res://tests/helpers/frame_gate.gd")


## The played scenes leave finished tweens in the global registry; clear them so later tests (IR-173 counts) start clean.
func after_each() -> void:
	MotionRegistry.end_everything()
	for i in range(8):
		await get_tree().process_frame


func _report(tag: String, r: Dictionary) -> void:
	print("FRAMEGATE %s max %.1f ms in step '%s', frames %d, judder run %d, plan %.2f s" % [tag, float(r.max) * 1000.0, String(r.what), (r.frames as Array).size(), int(r.judder), float(r.steps_total)])


func _finale(level: int) -> void:
	var win: Dictionary = FG.find_win(level)
	assert_false(win.is_empty(), "L%d: the bot found no win with a finale in 6 seeds (precondition of the gate)" % level)
	if win.is_empty():
		return
	var session: LevelSession = FG.session_before_win(level, win)
	var move: Dictionary = (win.moves as Array)[(win.moves as Array).size() - 1]
	var r: Dictionary = await FG.play(self, session, move)
	var tag: String = "L%d @0 finale (%d Rockets)" % [level, int(win.left)]
	_report(tag, r)
	assert_lt(float(r.max), FG.LIMIT, "%s: longest gap while pieces move was %.0f ms in step '%s' (limit 130 ms)" % [tag, float(r.max) * 1000.0, r.what])
	if level == 38:
		assert_lt(int(r.judder), FG.JUDDER_BEATS, "%s: the board redrew only every second frame for %d beats in a row (judder)" % [tag, int(r.judder)])


func _play_input(level: int, left: int, kind: String) -> void:
	var p: Dictionary = FG.prepare_play(level, left, kind)
	assert_false(p.is_empty(), "L%d @%d (%s): could not prepare the move (precondition of the gate)" % [level, left, kind])
	if p.is_empty():
		return
	var r: Dictionary = await FG.play(self, p.session, p.move)
	var tag: String = "L%d @%d %s" % [level, left, kind]
	_report(tag, r)
	assert_lt(float(r.max), FG.LIMIT, "%s: longest gap while pieces move was %.0f ms in step '%s' (limit 130 ms)" % [tag, float(r.max) * 1000.0, r.what])
	if ["L14@12", "L15@24", "L16@26"].has("L%d@%d" % [level, left]):
		assert_lt(int(r.judder), FG.JUDDER_BEATS, "%s: the board redrew only every second frame for %d beats in a row (judder)" % [tag, int(r.judder)])


# ---------------------------------------------------------------- IR-246 test 1, finale inputs
func test_IR246_T1_finale_level_1() -> void:
	await _finale(1)


func test_IR246_T1_finale_level_2() -> void:
	await _finale(2)


func test_IR246_T1_finale_level_3() -> void:
	await _finale(3)


func test_IR246_T1_finale_level_9() -> void:
	await _finale(9)


func test_IR246_T1_finale_level_12() -> void:
	await _finale(12)


func test_IR246_T1_finale_level_14() -> void:
	await _finale(14)


func test_IR246_T1_finale_level_23() -> void:
	await _finale(23)


func test_IR246_T1_finale_level_24() -> void:
	await _finale(24)


func test_IR246_T1_finale_level_28() -> void:
	await _finale(28)


func test_IR246_T1_finale_level_29() -> void:
	await _finale(29)


func test_IR246_T1_finale_level_35() -> void:
	await _finale(35)


func test_IR246_T1_finale_level_38_no_gap_and_no_judder() -> void:
	await _finale(38)


# ---------------------------------------------------------------- IR-246 test 1, play inputs
func test_IR246_T1_play_L2_at_6_cascade() -> void:
	await _play_input(2, 6, "cascade")


func test_IR246_T1_play_L10_at_29_cascade() -> void:
	await _play_input(10, 29, "cascade")


func test_IR246_T1_play_L14_at_12_cascade_no_judder() -> void:
	await _play_input(14, 12, "cascade")


func test_IR246_T1_play_L15_at_24_cascade_no_judder() -> void:
	await _play_input(15, 24, "cascade")


func test_IR245_T1_L16_at_26_match_beside_the_chest_has_no_gap_and_no_judder_and_ends_well_under_3_s() -> void:
	var p: Dictionary = FG.prepare_play(16, 26, "debris")
	assert_false(p.is_empty(), "L16 @26: could not prepare the move")
	if p.is_empty():
		return
	var r: Dictionary = await FG.play(self, p.session, p.move)
	_report("L16 @26 debris", r)
	assert_lt(float(r.max), FG.LIMIT, "L16 @26: longest gap while pieces or debris move was %.0f ms in step '%s'" % [float(r.max) * 1000.0, r.what])
	assert_lt(int(r.judder), FG.JUDDER_BEATS, "L16 @26: the board redrew only every second frame for %d beats in a row" % int(r.judder))
	var frames: Array = r.frames
	var last_moving: float = 0.0
	for f in frames:
		if bool(f.moving):
			last_moving = float(f.t)
	assert_lt(last_moving, 2.5, "L16 @26: the burst's effect lasts well under the 3 s seen (last moving frame %.2f s)" % last_moving)


func test_IR246_T1_play_L16_at_26_is_in_the_gate_list() -> void:
	assert_true(FG.PLAY_INPUTS.any(func(p: Array) -> bool: return int(p[0]) == 16 and int(p[1]) == 26), "the gate list holds 16@26")


func test_IR246_T1_play_L20_at_8_cascade() -> void:
	await _play_input(20, 8, "cascade")


func test_IR246_T1_play_L34_at_22_cascade() -> void:
	await _play_input(34, 22, "cascade")


func test_IR246_T1_play_L36_at_14_cascade() -> void:
	await _play_input(36, 14, "cascade")


# ---------------------------------------------------------------- IR-247
func test_IR247_T1_L22_at_24_crane_fill_has_no_gap_of_130_ms() -> void:
	await _play_input(22, 24, "crane_fill")


func test_IR247_T2_L39_at_5_sideways_rocket_has_no_gap_of_130_ms() -> void:
	await _play_input(39, 5, "rocket_sideways")


func test_IR247_T3_the_gate_list_must_hold_both_worst_cases() -> void:
	assert_true(FG.gate_complete(FG.PLAY_INPUTS), "the real list holds 22@24 and 39@5")
	var without22: Array = FG.PLAY_INPUTS.filter(func(p: Array) -> bool: return int(p[0]) != 22)
	var without39: Array = FG.PLAY_INPUTS.filter(func(p: Array) -> bool: return int(p[0]) != 39)
	assert_false(FG.gate_complete(without22), "without 22@24 the gate is incomplete")
	assert_false(FG.gate_complete(without39), "without 39@5 the gate is incomplete")
	assert_eq(FG.PLAY_INPUTS.size(), 10, "all ten play inputs of the handoff")
	assert_eq(FG.FINALE_LEVELS.size(), 12, "all twelve finale levels of the handoff")


# ---------------------------------------------------------------- IR-246 test 2: the measure itself
func _frames(gaps_ms: Array, moving: Array) -> Array:
	var out: Array = [{"t": 0.0, "moving": false, "what": ""}]
	var t: float = 0.0
	for i in range(gaps_ms.size()):
		t += float(gaps_ms[i]) / 1000.0
		out.append({"t": t, "moving": bool(moving[i]), "what": "fall"})
	return out


func test_IR246_T2_a_gap_of_exactly_130_ms_with_a_piece_moving_fails() -> void:
	assert_true(FG.fails(_frames([16.7, 130.0, 16.7], [true, true, true])))


func test_IR246_T2_a_gap_of_129_ms_passes() -> void:
	assert_false(FG.fails(_frames([16.7, 129.0, 16.7], [true, true, true])))


func test_IR246_T2_a_400_ms_gap_on_a_still_board_is_not_counted() -> void:
	var f: Array = _frames([16.7, 400.0, 16.7], [true, false, false])
	assert_false(FG.fails(f))
	assert_lt(float(FG.worst_gap(f).max), 0.13)


func test_IR246_T2_judder_counts_three_beats_of_changed_then_still() -> void:
	var f: Array = _frames([16.7, 16.7, 16.7, 16.7, 16.7, 16.7, 16.7, 16.7], [true, false, true, false, true, false, true, false])
	assert_gte(FG.judder_run(f), 3)
	var smooth: Array = _frames([16.7, 16.7, 16.7, 16.7, 16.7, 16.7], [true, true, true, true, true, true])
	assert_eq(FG.judder_run(smooth), 0)
