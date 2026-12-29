# GUT tests for IR-231 (NEW 27 Dec 2026, playtest B part 8, cause C2): all gravity passes of one resolve stage are ONE overlapping flow. A piece of pass k+1 starts in the frame its target cell is vacated by
# pass k (0 to 1/60 s later, never before), the stage lasts at most 0.46 s (IR-285) from its first start to its last landing, and a squash plays once per piece that comes to rest.
# Seams: tests/helpers/fall_stage.gd builds plans from hand-made `fall` events (one per pass), the L6 staircase `6,2>7,3`, `6,1>7,2`, `6,0>6,1` (Vector2i(x, y): x = COLUMN, y = ROW, as the timing probe prints them; in (row, column) form (2,6)>(3,7), (1,6)>(2,7), (0,6)>(1,6); IR-231 test 1 notation, OQ-313 h), a 7-pass column and a 60-pass serpentine.
# The "vacated" test and the squeeze are PROVISIONAL (OQ-313 a, b): the tests that depend on them carry OQ313 in their name.
# Check: run res://tests/presentation/test_fall_stage_ir231.gd. API: tests/API_CONTRACT.md section 57.
extends GutTest

const P := preload("res://tests/helpers/pace.gd")   # CHANGED 28 Dec 2026 (IR-285): the stage cap 0.4 s is read 0.46 s, the move cap 3.0 s 3.45 s, the plan cap 2.5 s 2.9 s
const FS := preload("res://tests/helpers/fall_stage.gd")
const FP := preload("res://tests/helpers/fuzz_plan.gd")
const R3 := preload("res://tests/helpers/round3.gd")
const FRAME: float = 1.0 / 60.0
const EPS: float = 0.0005


## The time a piece that leaves `from` for `to` (starting at `start`, quad ease-in over `fall_time`) stops overlapping `from` by more than 25 percent (the IR-233 "empty" test).
func _vacated_at(start: float, fall_time: float, from: Vector2i, to: Vector2i) -> float:
	var t: float = 0.0
	while t <= fall_time + 0.0001:
		var u: float = clampf(t / maxf(fall_time, 0.0001), 0.0, 1.0)
		var pos: Vector2 = Vector2(from) + (Vector2(to) - Vector2(from)) * u * u
		if FP.overlap(pos, from) <= FP.OVERLAP_LIMIT:
			return start + t
		t += 0.001
	return start + fall_time


# ---------------------------------------------------------------- 1
func test_IR231_T1_OQ313_staircase_pieces_start_when_the_target_cell_is_vacated_and_overlap_in_time() -> void:
	var r: Dictionary = FS.staircase()
	var ps: Array[Dictionary] = FS.pieces(r.steps)
	assert_eq(ps.size(), 3, "three pieces fall")
	if ps.size() != 3:
		return
	ps.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.start) < float(b.start) or (is_equal_approx(float(a.start), float(b.start)) and (a.from as Vector2i).y > (b.from as Vector2i).y))
	for k in range(1, ps.size()):
		var prev: Dictionary = ps[k - 1]
		var vacated: float = _vacated_at(float(prev.start), float(prev.land) - float(prev.start), prev.from, prev.to)
		var cur: Dictionary = ps[k]
		# the piece that takes the vacated cell is the one whose `to` is the previous piece's `from`
		for q in ps:
			if q.to == prev.from:
				cur = q
		if cur.to != prev.from:
			continue
		# CHANGED 30 Dec 2026 (IR-337 (2), (5)): a piece may start in the SAME frame as the piece ahead of it (lockstep: the two never overlap), so the lower bound is the start of the piece that holds its target, not that piece's vacated frame.
		assert_gte(float(cur.start), float(prev.start) - EPS, "%s starts no earlier than %s, the piece that holds its target cell (it starts at %.3f, start %.3f)" % [cur.what, prev.what, prev.start, cur.start])
		assert_lte(float(cur.start), vacated + FRAME + EPS, "%s starts within one frame of the frame its target cell is vacated (%.3f, start %.3f)" % [cur.what, vacated, cur.start])
	var overlap: bool = false
	for a in ps:
		for b in ps:
			if a != b and float(b.start) < float(a.land) - EPS and float(b.start) > float(a.start) - EPS:
				overlap = true
	assert_true(overlap, "the pieces overlap in time (no pass waits for the landing of the pass before it)")


func test_IR231_T1_staircase_stage_lasts_at_most_0_4_s_and_has_three_squashes() -> void:
	var r: Dictionary = FS.staircase()
	assert_lte(FS.stage_length(r.steps), P.s(0.4) + EPS, "the stage from the first start to the last landing is at most 0.46 s (IR-285) (was 0.75 s here, 2.89 s in the clip)")
	var sq: Array[Vector2i] = FS.squashes(r.steps)
	assert_eq(sq.size(), 3, "one squash per piece at its final cell, 3 in all")
	for c in [Vector2i(7, 3), Vector2i(7, 2), Vector2i(6, 1)]:
		assert_true(sq.has(c), "a squash at the final cell %s" % c)


# ---------------------------------------------------------------- 2
func test_IR231_T2_OQ313_a_column_of_seven_one_piece_passes_is_one_stage_of_at_most_0_4_s() -> void:
	var r: Dictionary = FS.serpentine(7)
	assert_lte(FS.stage_length(r.steps), P.s(0.4) + EPS, "7 passes in series: the stage is at most 0.46 s (IR-285) (durations shortened to the floor)")
	var snapped: int = 0
	for s in r.steps:
		if bool(s.get("snap", false)):
			snapped += 1
	assert_eq(snapped, 0, "nothing is snapped for 7 passes")
	for pc in FS.pieces(r.steps):
		assert_gt(float(pc.land) - float(pc.start), 0.0, "%s moves for a while (no piece stops partway)" % pc.what)
	assert_eq(FS.squashes(r.steps).size(), 7, "the squash count equals the count of pieces that come to rest (7)")


# ---------------------------------------------------------------- 3
func test_IR231_T3_OQ313_a_stage_of_60_passes_lasts_at_most_0_4_s_or_is_snapped_and_counted() -> void:
	var r: Dictionary = FS.serpentine(60)
	var snapped: int = 0
	for s in r.steps:
		if bool(s.get("snap", false)) and ["fall", "spawn", "clear"].has(String(s.type)):
			snapped += 1
	var length: float = FS.stage_length(r.steps)
	assert_true(length <= P.s(0.4) + EPS or snapped > 0, "60 passes: either the stage is at most 0.46 s (IR-285) (got %.3f s) or it is snapped (IR-171 (4a)) and counted by IR-232 (snapped %d)" % [length, snapped])
	assert_lte(AnimationSteps.total_duration(r.steps), P.s(3.0) + EPS, "the plan stays within 3.45 s")
	assert_lte(snapped, 9, "a 60-pass stage does not snap 10 or more fall steps (IR-232 (4))")


# ---------------------------------------------------------------- 4
func test_IR231_T4_the_next_chain_step_starts_within_one_frame_of_the_stage_last_landing() -> void:
	var r: Dictionary = FS.staircase()
	var st: Array[float] = R3.starts(r.steps)
	var last_land: float = -INF
	for pc in FS.pieces(r.steps):
		last_land = maxf(last_land, float(pc.land))
	var sync: int = r.steps.size() - 1
	assert_eq(String(r.steps[sync].type), "sync")
	assert_lte(st[sync] - last_land, FRAME + EPS, "the step after the stage starts within one frame of its LAST landing, not after each pass (start %.3f, last landing %.3f)" % [st[sync], last_land])
	assert_gte(st[sync], last_land - 0.1, "and not before the landing by more than the squash")


# ---------------------------------------------------------------- 5
func test_IR231_T5_a_piece_with_two_passes_is_one_continuous_move_with_one_squash_at_its_final_cell() -> void:
	var passes: Array = [
		[{"from": Vector2i(3, 3), "to": Vector2i(4, 4)}],
		[{"from": Vector2i(4, 4), "to": Vector2i(4, 5)}],
	]
	var r: Dictionary = FS.plan(passes, [Vector2i(3, 3)])
	var sq: Array[Vector2i] = FS.squashes(r.steps)
	assert_eq(sq.size(), 1, "one squash for the one piece")
	assert_true(sq.has(Vector2i(4, 5)), "at its final cell (4, 5)")
	assert_false(sq.has(Vector2i(4, 4)), "none at the cell in between")
	var ps: Array[Dictionary] = FS.pieces(r.steps)
	ps.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.start) < float(b.start))
	if ps.size() >= 2:
		assert_lte(absf(float(ps[1].start) - float(ps[0].land)), FRAME + EPS, "the second leg starts when the first ends (one continuous move, no zero-movement frame)")
	assert_lte(FS.stage_length(r.steps), P.s(0.4) + EPS, "the stage is at most 0.46 s (IR-285)")


# ---------------------------------------------------------------- 6
func test_IR231_T6_the_stage_final_pictures_equal_the_logic_board_and_events_are_unchanged() -> void:
	var r: Dictionary = FS.staircase()
	var last: Dictionary = r.steps[r.steps.size() - 1]
	assert_eq(String(last.type), "sync", "the plan ends with the sync step")
	var expected: Dictionary = (r.final as Dictionary).duplicate()
	for c in [Vector2i(6, 2), Vector2i(6, 1), Vector2i(6, 0)]:
		expected.erase(c)
	var look_a: Dictionary = (r.before as Dictionary)[Vector2i(6, 2)]
	var look_b: Dictionary = (r.before as Dictionary)[Vector2i(6, 1)]
	var look_c: Dictionary = (r.before as Dictionary)[Vector2i(6, 0)]
	expected[Vector2i(7, 3)] = look_a
	expected[Vector2i(7, 2)] = look_b
	expected[Vector2i(6, 1)] = look_c
	var got: Dictionary = PictureTimeline.board_at(r.steps, AnimationSteps.total_duration(r.steps) + 0.1, r.before)
	for c in expected:
		assert_true(got.has(c), "a picture stands at %s when the stage is over" % c)
	assert_eq(got.size(), expected.size(), "no other pictures stand")
	assert_eq(r.events.size(), 3, "the events are the three passes, unchanged by building the plan")


# ---------------------------------------------------------------- on the bot's real moves (the clip rows)
func test_IR231_T1_OQ313_the_real_L6_seed_2_move_3_plays_its_falls_as_one_flow_of_at_most_0_4_s() -> void:
	var moves: Array[Dictionary] = FP.run(6, 2, 3)
	assert_gte(moves.size(), 3, "level 6 seed 2 has a move 3")
	if moves.size() < 3:
		return
	var m: Dictionary = moves[2]
	var falls: int = 0
	for s in m.steps:
		if String(s.type) == "fall":
			falls += 1
	assert_gt(falls, 1, "the clip row has several fall passes (11 fall steps before the fix); got %d" % falls)
	var st: Array[float] = R3.starts(m.steps)
	# group the fall steps of one stage: no clear step between them
	var stage_first: float = INF
	var stage_last: float = -INF
	var worst: float = 0.0
	for i in range(m.steps.size()):
		var t: String = String(m.steps[i].type)
		if t == "clear":
			worst = maxf(worst, stage_last - stage_first if stage_first < INF else 0.0)
			stage_first = INF
			stage_last = -INF
		elif t == "fall":
			stage_first = minf(stage_first, st[i])
			stage_last = maxf(stage_last, st[i] + float(m.steps[i].duration))
	worst = maxf(worst, stage_last - stage_first if stage_first < INF else 0.0)
	# CHANGED 30 Dec 2026 (IR-338 (6), OQ-384 (b) default A): when the 0.46 s stage cap and the empty limit cannot both hold, the empty limit wins and the stage may run longer, inside the move cap of IR-171.
	var over_cap: bool = worst > P.s(0.4) + 0.12 + EPS
	if over_cap:
		print("IR-231 T1 L6 seed 2 move 3: stage %.3f s, over the 0.46 s cap; longest empty cell %.3f s" % [worst, float(m.m.empty)])
	assert_true(not over_cap or (float(m.m.empty) < 0.50 and worst <= P.s(3.0) + EPS), "the longest fall stage of L6 seed 2 move 3 is at most 0.46 s (IR-285) plus the 0.12 s squash tail, or longer only while every cleared cell is empty under 0.50 s and the stage is inside the move cap (got %.3f s, empty %.3f s)" % [worst, float(m.m.empty)])
	assert_lte(float(m.m.total), 2.9 + EPS, "the move plans at most 2.9 s (IR-232 test 4, IR-285)")
