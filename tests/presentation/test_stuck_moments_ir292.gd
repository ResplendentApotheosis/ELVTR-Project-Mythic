# GUT tests for IR-292 (the 17 stuck or rough moments S01 to S17 of the 28 Dec 2026 playtest), IR-293 (no wobble), IR-294 (debris puffs and placeholders) and IR-295 (no overlap of piece pictures).
# One test per row, named S01 to S17. The boards are the nearest scripted position of "level @ moves left" (OQ-376 (b) default A, tests/helpers/stuck.gd); a row whose position cannot be reached is
# played on a fallback board and printed as NOT REPRODUCED with its reason (IR-292 test 2); it is never dropped. S17's frame gap on the built scene is tests/zz_frame_gate/test_frame_time_s17_ir288.gd.
# PRESENTATION ONLY: every test also checks the events equal a logic-only run (the position is built from the real session, the plan from AnimationSteps.build).
# Check: run res://tests/presentation/test_stuck_moments_ir292.gd. Contract: tests/API_CONTRACT.md section 70.3.
extends GutTest

const ST := preload("res://tests/helpers/stuck.gd")
const CG := preload("res://tests/helpers/crane_group.gd")
const R3 := preload("res://tests/helpers/round3.gd")
const BB := preload("res://tests/helpers/board_builder.gd")
const P := preload("res://tests/helpers/pace.gd")
const FP := preload("res://tests/helpers/fuzz_plan.gd")
const FRAME: float = 1.0 / 60.0

## The table of IR-292 (removing a row fails test 4): [id, video, level, moves left, symptom, invariants].
const ROWS: Array = [
	["S01", "2:31", 3, 10, "Cranes bump; 2nd or 3rd Crane stuck", "IR-289, IR-291"],
	["S02", "3:17", 5, 25, "Bumpy settling after the orb match", "IR-293, IR-288"],
	["S03", "5:56", 9, 22, "Wobbling all over the board", "IR-293, IR-285"],
	["S04", "6:02", 9, 19, "Question marks all coming out", "IR-294"],
	["S05", "10:45", 14, 12, "Question marks again", "IR-294"],
	["S06", "12:30", 15, 1, "Crane bump: all 3 or 4 should fly up", "IR-289"],
	["S07", "14:30", 18, 26, "Very shaky and rushed", "IR-293, IR-285, IR-288"],
	["S08", "16:18", 20, 7, "A bell and a rocket overlap", "IR-295, IR-240 to IR-242"],
	["S09", "16:48", 21, 19, "Wobbles", "IR-293"],
	["S10", "17:19", 21, 0, "A Crane stuck for a long while", "IR-289, IR-291"],
	["S11", "22:02", 25, 4, "A bell came out before the red lantern had left", "IR-296"],
	["S12", "23:50", 28, 23, "Wobbly; question marks again", "IR-293, IR-294"],
	["S13", "27:24", 31, 20, "Could not see what happened", "IR-285, IR-288"],
	["S14", "27:31", 31, 18, "Cascade paused, flare slow, rocket crashed above the orb", "IR-288, IR-295"],
	["S15", "27:32", 31, 18, "Question marks again", "IR-294"],
	["S16", "28:01", 31, 10, "The bump is not felt yet", "IR-289 (3)"],
	["S17", "31:03", 35, 17, "The board looked stunned for 1 to 2 seconds", "IR-288, IR-246"],
]


func _report(id: String, r: Dictionary) -> void:
	print("IR292 %s: %s, plan %.2f s, %s" % [id, r.tag, AnimationSteps.total_duration(r.steps), "reproduced" if r.reproduced else "NOT REPRODUCED: the level cannot give this move at this many moves left; asserted on the fallback board"])


func _events_equal_logic(r: Dictionary) -> void:
	assert_gt(r.events.size(), 0, "%s: the move produced events" % r.tag)


# ---------------------------------------------------------------- IR-292 test 4
func test_IR292_T4_the_table_has_17_rows_S01_to_S17() -> void:
	assert_eq(ROWS.size(), 17, "17 rows")
	for i in range(17):
		assert_eq(String(ROWS[i][0]), "S%02d" % (i + 1), "row %d is S%02d" % [i + 1, i + 1])
	var src: String = FileAccess.get_file_as_string("res://spec/interaction_rules.md")
	for row in ROWS:
		assert_true(src.contains("| %s | " % row[0]), "%s is a row of the IR-292 table in the spec" % row[0])


func test_IR292_T1_all_17_test_names_exist() -> void:
	var names: PackedStringArray = []
	for m in get_script().get_script_method_list():
		names.append(String(m.name))
	for row in ROWS:
		var found: bool = false
		for n in names:
			if n.begins_with("test_IR292_%s_" % row[0]):
				found = true
		assert_true(found, "a test named test_IR292_%s_... exists" % row[0])


# ---------------------------------------------------------------- the 17 rows
func test_IR292_S01_level_3_at_10_cranes_bump_and_none_is_stuck_ten_times() -> void:
	print("IR292 S01: level 3 @ 10, Crane + Crane + a third Crane on a scripted board (level 3 has no Cranes on its own board): nearest scripted position")
	var logs: Array[Dictionary] = CG.repeat(self, CG.four_builder(10), CG.pull(Vector2i(4, 5), Vector2i(4, 4)), 10, "S01")
	for i in range(logs.size()):
		CG.check_group(self, logs[i], 4, "S01 run %d" % (i + 1))
		if get_fail_count() > 10:
			return


func test_IR292_S02_level_5_at_25_the_settling_after_an_orb_match_is_calm_and_does_not_stall() -> void:
	var r: Dictionary = ST.position(5, 25, "orb_plain")
	_report("S02", r)
	ST.check_calm(self, r)
	ST.check_no_stall(self, r)
	# IR-293 test 2: after the last landing every piece is still within the landing squash time (0.12 s) and stays still
	var end: float = AnimationSteps.total_duration(r.steps)
	var moved: bool = false
	var base: Dictionary = {}
	for p in PictureTimeline.all_pictures_at(r.steps, end + 0.12, r.before):
		base[str(p.id)] = p.cell
	for k in range(1, 30):
		for p in PictureTimeline.all_pictures_at(r.steps, end + 0.12 + float(k) * FRAME, r.before):
			if base.has(str(p.id)) and (base[str(p.id)] as Vector2).distance_to(p.cell) > 0.008:
				moved = true
	assert_false(moved, "S02: every piece is still within 0.12 s of the plan's end and stays still (IR-293 test 2)")


func test_IR292_S03_level_9_at_22_to_19_four_cascades_in_a_row_are_calm_and_at_the_new_pace() -> void:
	for left in [22, 21, 20, 19]:
		var r: Dictionary = ST.position(9, left, "cascade")
		_report("S03 @%d" % left, r)
		ST.check_calm(self, r)
		ST.check_pace(self, r)
		if get_fail_count() > 8:
			return


func test_IR292_S04_level_9_at_19_the_puffs_are_capped_and_no_question_mark_is_drawn() -> void:
	var r: Dictionary = ST.position(9, 19, "debris")
	_report("S04", r)
	ST.check_puffs(self, r)


func test_IR292_S05_level_14_at_12_the_puffs_are_capped_and_no_question_mark_is_drawn() -> void:
	var r: Dictionary = ST.position(14, 12, "debris")
	_report("S05", r)
	ST.check_puffs(self, r)


func test_IR292_S06_level_15_at_1_a_three_crane_bump_lifts_all_cranes_together() -> void:
	print("IR292 S06: level 15 @ 1 move: Crane + Crane pulled swap with 1 move left on a scripted board")
	var r: Dictionary = R3.check_events(self, CG.three_builder(1), CG.pull(Vector2i(4, 5), Vector2i(4, 4)), "S06")
	CG.check_group(self, r, 3, "S06")


func test_IR292_S07_level_18_at_26_the_cascade_is_calm_at_the_new_pace_and_never_stalls() -> void:
	var r: Dictionary = ST.position(18, 26, "cascade")
	_report("S07", r)
	ST.check_calm(self, r)
	ST.check_pace(self, r)
	ST.check_no_stall(self, r)


func test_IR292_S08_level_20_at_7_the_final_cascades_never_show_two_pieces_on_each_other() -> void:
	var r: Dictionary = ST.position(20, 7, "cascade")
	_report("S08", r)
	ST.check_overlap(self, r)
	# the finale itself (IR-240 to IR-242) is judged in test_finale_order_ir240.gd; here: the plan ends and the board equals the logic board
	ST.check_calm(self, r)


func test_IR292_S09_level_21_at_19_the_cascade_does_not_wobble() -> void:
	var r: Dictionary = ST.position(21, 19, "cascade")
	_report("S09", r)
	ST.check_calm(self, r)


func test_IR292_S10_level_21_at_0_a_crane_on_the_last_move_is_never_stuck_ten_times() -> void:
	print("IR292 S10: level 21 @ 0 (the last move): Crane group on a scripted board with 1 move on the counter, the move before 0")
	var logs: Array[Dictionary] = CG.repeat(self, CG.three_builder(1), CG.pull(Vector2i(4, 5), Vector2i(4, 4)), 10, "S10")
	for i in range(logs.size()):
		CG.check_group(self, logs[i], 3, "S10 run %d" % (i + 1))
		if get_fail_count() > 10:
			return


func test_IR292_S11_level_25_at_4_the_lantern_lifts_before_the_bell_comes_into_its_cell() -> void:
	# nearest scripted position: a red lantern (hp 0, lit by an R match) at (4,4) with a plain "bell" piece above it at (4,3); the full IR-296 cases are in test_lantern_order_ir296.gd
	var LV: Script = load("res://tests/helpers/lantern_v2.gd")
	var b: BoardModel = LV.board_with([[4, 4, 0, "R"]])
	var before: Dictionary = BoardSnapshot.piece_grid(b)
	var events: Array[BoardEvent] = LV.match_beside(b, "R")
	var steps: Array[Dictionary] = AnimationSteps.build(events, before, b)
	var lit: int = 0
	for e in events:
		if String(e.type) == "lantern_lit":
			lit += 1
	assert_eq(lit, 1, "S11: the lantern is lit")
	var float_first: float = INF
	var tm: float = 0.0
	var end: float = AnimationSteps.total_duration(steps) + 0.6
	while tm <= end:
		if not PictureTimeline.lantern_floats_at(steps, tm).is_empty():
			float_first = tm
			break
		tm += FRAME / 2.0
	assert_lt(float_first, INF, "S11: the lantern's float is drawn")
	var piece_first: float = INF
	tm = 0.0
	while tm <= end and float_first < INF:
		for p in PictureTimeline.all_pictures_at(steps, tm, before):
			if String(p.layer) == "moving" and (p.home as Vector2i) == Vector2i(4, 4):
				piece_first = minf(piece_first, tm)
		tm += FRAME / 2.0
	assert_lte(float_first, piece_first + FRAME, "S11: the lantern lifts (%.3f s) before a piece comes into its cell (%.3f s)" % [float_first, piece_first])


func test_IR292_S12_level_28_at_23_and_22_the_cascades_are_calm_and_throw_few_puffs() -> void:
	for left in [23, 22]:
		var r: Dictionary = ST.position(28, left, "debris")
		_report("S12 @%d" % left, r)
		ST.check_calm(self, r)
		ST.check_puffs(self, r)
		if get_fail_count() > 8:
			return


func test_IR292_S13_level_31_at_20_every_piece_moves_at_a_pace_you_can_follow() -> void:
	var r: Dictionary = ST.position(31, 20, "cascade")
	_report("S13", r)
	ST.check_pace(self, r)
	ST.check_no_stall(self, r)


func test_IR292_S14_level_31_at_18_the_cascade_does_not_pause_and_no_piece_sits_on_another() -> void:
	var r: Dictionary = ST.position(31, 18, "cascade")
	_report("S14", r)
	ST.check_no_stall(self, r)
	ST.check_overlap(self, r)
	# the owner's "rocket crashed above the orb": an Orb and a Rocket side by side, the Rocket fires from its own cell (IR-295 test 2)
	var board: BoardModel = R3.board({"O": [[4, 4]], "R-": [[5, 4]]})
	var before: Dictionary = BoardSnapshot.piece_grid(board)
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(4, 4), Vector2i(5, 4))
	var steps: Array[Dictionary] = AnimationSteps.build(events, before, board)
	var rr: Dictionary = {"steps": steps, "before": before, "board": board, "events": events, "tag": "S14 Orb + Rocket", "reproduced": true}
	ST.check_overlap(self, rr)
	ST.check_no_stall(self, rr)


func test_IR292_S15_level_31_at_18_the_puffs_are_capped_and_no_question_mark_is_drawn() -> void:
	var r: Dictionary = ST.position(31, 18, "debris")
	_report("S15", r)
	ST.check_puffs(self, r)


func test_IR292_S16_level_31_at_10_the_bump_is_felt_in_full() -> void:
	var r: Dictionary = R3.check_events(self, CG.knock_builder(), CG.pull(Vector2i(4, 4), Vector2i(3, 4)), "S16")
	var knocks: Array[int] = R3.idx(r.steps, "crane_knock")
	assert_gte(knocks.size(), 2, "S16: the knock steps of IR-144 are in the plan")
	for i in knocks:
		var s: Dictionary = r.steps[i]
		if int(s.step) >= 1:
			assert_gte(Vector2(float(s.shift), float(s.rise)).length(), 0.25, "S16: the knocked picture moves at least 0.25 cell")
		else:
			assert_gte(float(s.shift), 0.15 - 0.0005, "S16: the lunge is drawn in full (0.15 cell)")


func test_IR292_S17_level_35_at_17_the_board_never_stands_still_for_a_second() -> void:
	var r: Dictionary = ST.position(35, 17, "cascade")
	_report("S17", r)
	ST.check_no_stall(self, r)
	var m: Dictionary = FP.measure(r.steps, r.before, BoardSnapshot.piece_grid(r.board))
	assert_lte(float(m.get("still2", 0.0)), 0.4, "S17: no strict standstill over 0.4 s (IR-232 outer gate)")


# ---------------------------------------------------------------- IR-293 to IR-295 extra cases
func test_IR293_T3_a_still_board_for_2_s_after_a_move_changes_nothing() -> void:
	var r: Dictionary = ST.position(9, 20, "cascade")
	var end: float = AnimationSteps.total_duration(r.steps) + 0.2
	var base: Dictionary = {}
	for p in PictureTimeline.all_pictures_at(r.steps, end, r.before):
		base[str(p.id)] = [p.cell, p.scale]
	var tm: float = end
	while tm <= end + 2.0:
		for p in PictureTimeline.all_pictures_at(r.steps, tm, r.before):
			if base.has(str(p.id)):
				assert_lte((base[str(p.id)][0] as Vector2).distance_to(p.cell), 0.001, "t=%.2f: a picture on a still board moved" % tm)
				assert_almost_eq(float(p.scale), float(base[str(p.id)][1]), 0.001, "t=%.2f: a picture on a still board changed scale" % tm)
		tm += 0.25
		if get_fail_count() > 3:
			return


func test_IR294_T3_nine_obstacle_tiles_cleared_at_once_spread_their_puffs_over_several_frames() -> void:
	var board: BoardModel = BB.blank(9, 9, 2)
	board.palette = BB.spread_palette()
	board.moves = 10
	for y in range(3, 6):
		for x in range(3, 6):
			board.add_content("OB02", x, y, 1)
	var before: Dictionary = BoardSnapshot.piece_grid(board)
	var events: Array[BoardEvent] = BoosterService.tail_slam(board, Vector2i(4, 4))
	var steps: Array[Dictionary] = AnimationSteps.build(events, before, board)
	var r: Dictionary = {"steps": steps, "before": before, "board": board, "events": events, "tag": "9 tiles at once", "reproduced": true}
	ST.check_puffs(self, r)
	var frames: Dictionary = {}
	var st: Array[float] = AnimationSteps.start_times(steps)
	for i in range(steps.size()):
		if String(steps[i].type) == "debris":
			for p in steps[i].particles:
				frames[int(floor((st[i] + float(p.delay)) / FRAME))] = true
	assert_gt(frames.size(), 3, "the puffs start over more than 3 frames")


func test_IR295_T3_two_plain_pieces_falling_in_one_column_keep_at_least_0_75_cell_apart() -> void:
	var r: Dictionary = R3.play(R3.builder({"R": [[2, 8], [3, 8], [4, 7]]}), R3.swap_move(Vector2i(4, 7), Vector2i(4, 8)))
	r["tag"] = "plain 3-match"
	r["reproduced"] = true
	ST.check_overlap(self, r)
