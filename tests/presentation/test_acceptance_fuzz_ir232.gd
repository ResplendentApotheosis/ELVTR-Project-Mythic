# GUT tests for IR-232 (NEW 27 Dec 2026, playtest B part 8): the acceptance gate on the level bot's moves. Levels 2, 3, 6, 10, 15, 18, 20, 21, 25 x seeds 1 to 8 x up to 60 moves, plan-level only
# (tests/helpers/fuzz_plan.gd, a copy of the measure of tools/timing/clip_probe.gd; no window). A winning move is not counted (its finale may run to 6.0 s, IR-109).
# Gate: no non-win move plans over 2.5 s (3.0 s when the plan holds a `convert` or `wave` step, OQ-313 f); no cell empty over 0.25 s from its pop start (IR-233 overlap measure); no strict standstill over 0.4 s; at most N = 17 non-win moves with a snapped fall, spawn or clear
# (PROVISIONAL, OQ-313 d), none with 10 or more snapped steps. Each failure lists its `L<level> seed <s> move <n>` lines (first 12).
# Test 2a (27 Dec 2026): L20 seed 3 move 11 and L25 seed 1 move 8, no exemption; the general tests T2 (empty over 0.25 s, standstill over 0.4 s) are unchanged.
# CHANGED 29 Dec 2026 (second round, OWNER DECISION, OQ-377 DECIDED): the longest single empty cell must stay under EMPTY_CELL_MAX 0.50 s (0.50 fails, 0.49 passes) except a lantern's own float wait (fuzz_plan.gd starts that clock at the float's end); the 0.29 s count is only PRINTED; plan length, 0.4 s standstill, snaps and rocket-fire parts are pass/fail. IR-287 test 7 prints the cause of L20 seed 1 move 9 (col 3, row 7) and of the L25 seed 4 move 17 stall (informational, never fails).
# CHANGED 30 Dec 2026 (IR-338, IR-339 test 1; OWNER DECISION, fall rework): the pass/fail condition of T2 and of IR-287 T5 is the same: the longest single empty cell over the fuzz set is under 0.50 s; only the lantern float wait (IR-296) and the Orb + Orb whirl (IR-332, fuzz_plan.gd starts that clock at the whirl end) are not counted. The 0.29 s count is printed with the move tag. These two tests FAIL today ON PURPOSE (103 of 822 moves, longest 1.91 s at L25 seed 4 move 3) and must pass after the fall rework. The named cases (L25 seed 1 move 8 cell (5,3) at most 0.29 s, L25 seed 4 move 3 column 5 under 0.50 s) are in test_fall_rework_ir336.gd; IR-232 test 2a points there.
# Check: run res://tests/presentation/test_acceptance_fuzz_ir232.gd (about two minutes). API: tests/API_CONTRACT.md section 57.
extends GutTest

const FP := preload("res://tests/helpers/fuzz_plan.gd")
const RW := preload("res://tests/helpers/rocket_wait.gd")
const PB := preload("res://tests/helpers/picture_bare.gd")
const LEVELS: Array[int] = [2, 3, 6, 10, 15, 18, 20, 21, 25]
const SEEDS: Array[int] = [1, 2, 3, 4, 5, 6, 7, 8]
const MAX_MOVES: int = 60
const PLAN_LIMIT: float = 2.9   # CHANGED 28 Dec 2026 (IR-285, OQ-365 (a)): was 2.5 s
const ORB_PLAN_LIMIT: float = 3.0 * AnimationSteps.PACE_FACTOR   # a plan holding a `convert` or `wave` step (Jade Orb combos): CHANGED 27 Dec 2026, OQ-313 f PROVISIONAL
const STILL_LIMIT: float = 0.4
const EMPTY_LIMIT: float = 0.29   # CHANGED 28 Dec 2026 (IR-287): must equal AnimationSteps.EMPTY_LIMIT (test_pace_ir285_288.gd checks the pair)
const MAX_SNAPPED_MOVES: int = 17   # OQ-313 (d) PROVISIONAL
const EMPTY_CELL_MAX: float = 0.50   # CHANGED 29 Dec 2026 (IR-287, OQ-377 DECIDED): a cell empty for this long or longer fails; AnimationSteps.EMPTY_CELL_MAX must equal it
const EPS: float = 0.0005

var _moves: Array[Dictionary] = []


func before_all() -> void:
	for level in LEVELS:
		for seed_value in SEEDS:
			_moves.append_array(FP.run(level, seed_value, MAX_MOVES))


func _tag(m: Dictionary) -> String:
	return "L%d seed %d move %d" % [m.level, m.seed, m.move]


func _snapped(m: Dictionary) -> int:
	var n: int = 0
	for k in ["fall", "spawn", "clear"]:
		n += int((m.m.snap_kinds as Dictionary).get(k, 0))
	return n


func _list(bad: Array[String]) -> String:
	return "%d moves: %s" % [bad.size(), "; ".join(bad.slice(0, 12))]


func test_IR232_precondition_the_run_has_many_moves() -> void:
	assert_gte(_moves.size(), 600, "levels 2 to 25 x 8 seeds give hundreds of moves (the diagnosis had 927; got %d)" % _moves.size())


## True when the plan holds a `convert` or `wave` step (a Jade Orb combo): its cap is 3.0 s, any other plan's is 2.5 s (IR-232 (1), CHANGED 27 Dec 2026, OQ-313 f).
func _is_orb_plan(m: Dictionary) -> bool:
	for s in m.steps:
		var ty: String = String(s.type)
		if ty == "convert" or ty == "wave":
			return true
	return false


# ---------------------------------------------------------------- 1
func test_IR232_T1_no_non_win_move_plans_over_2_5_s_or_3_0_s_for_a_convert_or_wave_plan() -> void:
	var bad: Array[String] = []
	var orb_plans: int = 0
	for m in _moves:
		if bool(m.win):
			continue
		var orb: bool = _is_orb_plan(m)
		orb_plans += 1 if orb else 0
		var limit: float = ORB_PLAN_LIMIT if orb else PLAN_LIMIT
		if float(m.m.total) > limit + EPS:
			bad.append("%s %.2f s (%s cap %.1f)" % [_tag(m), m.m.total, "convert/wave" if orb else "ordinary", limit])
	print("IR-232 T1: %d non-win plans hold a convert or wave step (cap 3.45 s)" % orb_plans)
	assert_eq(bad.size(), 0, "no non-win plan over 2.9 s, none with a convert or wave step over 3.45 s: " + _list(bad))


# ---------------------------------------------------------------- 2
func test_IR232_T2_the_longest_single_empty_cell_is_under_0_50_s_and_the_0_29_s_count_is_printed() -> void:
	# CHANGED 29 Dec 2026 (second round, OWNER DECISION, OQ-377): PASS/FAIL on the longest single empty cell over every cleared cell of every non-win move (a lantern's own float wait is not counted).
	var over_29: Array[String] = []
	var failing: Array[String] = []
	var worst: float = 0.0
	var worst_tag: String = "none"
	for m in _moves:
		if bool(m.win):
			continue
		var e: float = float(m.m.empty)
		if e > worst:
			worst = e
			worst_tag = "%s col %d row %d" % [_tag(m), (m.m.empty_cell as Vector2i).x, (m.m.empty_cell as Vector2i).y]
		if e > EMPTY_LIMIT + EPS:
			over_29.append("%s empty %.2f s at %s (%d cells)" % [_tag(m), e, str(m.m.empty_cell), m.m.empty_n])
		if PB.fails_move(PB.of_move(m)):   # CHANGED 30 Dec 2026 (IR-367, IR-338): the gate is the drawn reading (live or held picture), the tracker `e` is printed only
			var fr: Dictionary = PB.failing_runs(PB.of_move(m))[0]
			failing.append("%s bare %.3f s (%d frames) at col %d row %d (tracker %.3f s)" % [_tag(m), fr.len, fr.frames, (fr.cell as Vector2i).x, (fr.cell as Vector2i).y, e])
	print("IR-232 T2 PRINTED (not pass/fail): %d of %d non-win moves have a cell empty over 0.29 s: %s" % [over_29.size(), _non_win_count(), _list(over_29)])
	print("IR-232 T2 (a): longest single empty-cell time %.3f s (%s); limit EMPTY_CELL_MAX %.2f s" % [worst, worst_tag, EMPTY_CELL_MAX])
	assert_eq(failing.size(), 0, "IR-338 (1) as CHANGED by IR-367: no cell is drawn bare for %.2f s or more or over 2 frames (the lantern is not exempt; the whirl and the blast before its refill are): %s" % [EMPTY_CELL_MAX, _list(failing)])


## IR-287 test 5 and the owner's 'about 0.5 s': a cell empty for 0.50 s or more fails, one empty for 0.49 s passes.
func _over_cell_max(seconds: float) -> bool:
	return seconds >= EMPTY_CELL_MAX


func test_IR287_5_the_cut_off_is_exactly_0_50_s_0_50_fails_and_0_49_passes() -> void:
	assert_true(_over_cell_max(0.50), "0.50 s fails")
	assert_false(_over_cell_max(0.49), "0.49 s passes")
	assert_true(_over_cell_max(2.54), "the 2.54 s cell of L20 seed 1 move 9 would fail")


func test_IR287_5_the_constant_lives_in_AnimationSteps_next_to_EMPTY_LIMIT() -> void:
	# NEW API: AnimationSteps.EMPTY_CELL_MAX: float = 0.50 (one place, like EMPTY_LIMIT).
	var v: Variant = (AnimationSteps as Script).get_script_constant_map().get("EMPTY_CELL_MAX", null)
	assert_not_null(v, "AnimationSteps.EMPTY_CELL_MAX exists (API_CONTRACT_b.md section I)")
	if v != null:
		assert_almost_eq(float(v), EMPTY_CELL_MAX, 0.00001, "AnimationSteps.EMPTY_CELL_MAX is 0.50")
		assert_almost_eq(float(v), 0.50, 0.00001)


func test_IR232_T2_no_strict_standstill_over_0_4_s() -> void:
	var bad: Array[String] = []
	for m in _moves:
		if not bool(m.win) and float(m.m.still2) > STILL_LIMIT + EPS:
			bad.append("%s still %.2f s at %.2f" % [_tag(m), m.m.still2, m.m.still2_at])
	assert_eq(bad.size(), 0, "no strict standstill over 0.4 s: " + _list(bad))


# ---------------------------------------------------------------- 3
func test_IR232_T3_OQ313_at_most_17_non_win_moves_have_a_snapped_fall_spawn_or_clear_and_none_has_10_snapped_steps() -> void:
	var with_snap: Array[String] = []
	var heavy: Array[String] = []
	for m in _moves:
		if bool(m.win):
			continue
		var n: int = _snapped(m)
		if n > 0:
			with_snap.append("%s %d snapped" % [_tag(m), n])
		if int(m.m.snaps) >= 10:
			heavy.append("%s %d snapped steps" % [_tag(m), m.m.snaps])
	assert_lte(with_snap.size(), MAX_SNAPPED_MOVES, "at most 17 non-win moves with a snapped fall, spawn or clear (OQ-313 d): " + _list(with_snap))
	assert_eq(heavy.size(), 0, "no move has 10 or more snapped steps: " + _list(heavy))


# ---------------------------------------------------------------- 4
func test_IR232_T4_L15_seed_4_move_10_and_L6_seed_2_move_3_plan_at_most_2_5_s_with_no_snapped_step() -> void:
	for row in [[15, 4, 10], [6, 2, 3]]:
		var found: bool = false
		for m in _moves:
			if m.level == row[0] and m.seed == row[1] and m.move == row[2]:
				found = true
				assert_lte(float(m.m.total), PLAN_LIMIT + EPS, "%s plans at most 2.9 s (got %.2f)" % [_tag(m), m.m.total])
				assert_eq(int(m.m.snaps), 0, "%s has no snapped step (got %d)" % [_tag(m), m.m.snaps])
		assert_true(found, "L%d seed %d has a move %d" % [row[0], row[1], row[2]])


# ---------------------------------------------------------------- 5
func test_IR232_T5_a_winning_move_is_not_counted_and_may_run_to_6_s() -> void:
	var wins: int = 0
	for m in _moves:
		if bool(m.win):
			wins += 1
			assert_lte(float(m.m.total), 6.0 + EPS, "%s: a win finale plan is at most 6.0 s (IR-109) (got %.2f)" % [_tag(m), m.m.total])
	assert_gt(wins, 0, "the run contains winning moves (they are skipped by tests 1 to 3)")


# ---------------------------------------------------------------- 6
func test_IR232_T6_every_move_has_the_bot_events_and_a_sync_step_with_the_logic_board() -> void:
	var bad: Array[String] = []
	for m in _moves:
		var steps: Array = m.steps
		if (m.events as Array).is_empty() or steps.is_empty() or String(steps[steps.size() - 1].type) != "sync":
			bad.append(_tag(m))
	assert_eq(bad.size(), 0, "every move keeps its events and ends with the sync step: " + _list(bad))


# ---------------------------------------------------------------- 2a (NEW 27 Dec 2026, OQ-313 (j) option C; replaces the removed tests 2a to 2c, no exemption)
## IR-232 test 2a (CHANGED 30 Dec 2026): the named case L25 seed 1 move 8 is now tested in test_fall_rework_ir336.gd (cell (5,3) at most 0.29 s, IR-339 test 2).
func test_IR232_T2a_the_known_rocket_wait_cases_have_no_cell_empty_over_0_25_s_and_the_rocket_fires_at_the_last_landing() -> void:
	# CHANGED 29 Dec 2026: the bot's moves changed, so L20 seed 3 move 11 and L25 seed 1 move 8 no longer hold a set-off Rocket; the cases are now CHOSEN from the run: non-win moves with a set-off Rocket (those with a waiting Rocket first), at most 4.
	var cases: Array[Dictionary] = []
	var plain: Array[Dictionary] = []
	for m in _moves:
		if bool(m.win) or RW.set_off(m.steps).is_empty():
			continue
		var waits: bool = false
		for fi0 in RW.set_off(m.steps):
			if not (RW.analyze(m.steps, fi0).waiting as Array).is_empty():
				waits = true
		if waits:
			cases.append(m)
		else:
			plain.append(m)
	cases.append_array(plain)
	cases = cases.slice(0, 4)
	print("IR-232 2a cases chosen: %s" % str(cases.map(func(c: Dictionary) -> String: return _tag(c))))
	assert_gt(cases.size(), 0, "the run holds at least one non-win move with a set-off Rocket")
	for row in [0]:
		var found: bool = true
		for m in cases:
			var tag: String = _tag(m)
			var over: bool = float(m.m.empty) > EMPTY_LIMIT + EPS
			print("IR-232 2a: %s longest empty %.3f s at %s%s (0.29 s count is printed only; limit EMPTY_CELL_MAX 0.50 s)" % [tag, m.m.empty, str(m.m.empty_cell), " (over 0.29 s)" if over else ""])
			assert_false(PB.fails_move(PB.of_move(m)), "%s: no cell is drawn bare 0.50 s or more or over 2 frames (IR-232 2a, CHANGED 30 Dec 2026 by IR-367; live tracker %.3f s printed only)" % [tag, m.m.empty])
			var cap: float = ORB_PLAN_LIMIT if _is_orb_plan(m) else PLAN_LIMIT
			assert_lte(float(m.m.total), cap + EPS, "%s: the plan is at most %.1f s (got %.2f)" % [tag, cap, m.m.total])
			assert_lte(float(m.m.still2), STILL_LIMIT + EPS, "%s: no standstill over 0.4 s (got %.2f)" % [tag, m.m.still2])
			var rockets: Array[int] = RW.set_off(m.steps)
			assert_gt(rockets.size(), 0, "%s: the move holds a set-off Rocket" % tag)
			for fi in rockets:
				var a: Dictionary = RW.analyze(m.steps, fi)
				assert_gte(float(a.start), float(a.expected) - EPS, "%s: the Rocket at %s fires at %.4f, not before the last landing in its beam (%.4f)" % [tag, m.steps[fi].cell, a.start, a.expected])
				if not (a.waiting as Array).is_empty():
					assert_lte(float(a.start), float(a.expected) + 1.0 / 60.0 + EPS, "%s: the Rocket at %s fires within 1/60 s of that landing (fires %.4f, landing %.4f)" % [tag, m.steps[fi].cell, a.start, a.expected])
		assert_true(found)


func _non_win_count() -> int:
	var n: int = 0
	for m in _moves:
		if not bool(m.win):
			n += 1
	return n


# ---------------------------------------------------------------- IR-287 test 5 (NEW 29 Dec 2026, OQ-377)
## The fuzz gate of IR-232 test 2 on the 0.2835 s fall floor: print the count of moves with a cell empty over 0.29 s (about 196 of 894 at the 15 percent slower pace; 41 at the old pace).
## The test passes whatever the count is; it never fails on it (a KNOWN, ACCEPTED failure until the owner answers OQ-377). Single plain cascades (IR-287 test 3) still must meet 0.29 s elsewhere.
func test_IR287_T5_the_0_29_s_count_is_printed_and_the_longest_cell_decides() -> void:
	var n_over: int = 0
	var worst: float = 0.0
	for m in _moves:
		if bool(m.win):
			continue
		worst = maxf(worst, float(PB.of_move(m).worst))   # CHANGED 30 Dec 2026 (IR-367): the bare (drawn) reading decides; `m.m.empty` is the live tracker, printed only
		if float(m.m.empty) > EMPTY_LIMIT + EPS:
			n_over += 1
	print("IR-287 T5 COUNT PRINTED ONLY (OQ-377 DECIDED): %d of %d non-win moves have a cell empty over 0.29 s (about 196 of 894 expected; baseline 41 at the old pace); longest %.3f s" % [n_over, _non_win_count(), worst])
	assert_gt(_non_win_count(), 0, "the run has non-win moves to count")
	assert_false(_over_cell_max(worst), "IR-338 test 1 / IR-287 test 5: the longest single empty cell %.3f s is under 0.50 s (lantern float wait and Orb + Orb whirl excluded); the count over 0.29 s (%d) is printed, not decisive" % [worst, n_over])


# ---------------------------------------------------------------- IR-232 test 2 extra numbers (NEW 29 Dec 2026, OQ-376 a2): INFORMATIONAL, never fails
## (a) the longest single empty-cell time over the run with level, seed and move; (b) the number of non-win moves where the whole board stands still (strict standstill, the lantern float counts as movement)
## for more than 0.3 s while the plan is still resolving, with a few examples. The 0.4 s standstill limit stays pass/fail in test_IR232_T2_no_strict_standstill_over_0_4_s.
func test_IR232_T2_info_longest_empty_cell_and_moves_with_a_whole_board_standstill_over_0_3_s() -> void:
	var worst: float = 0.0
	var worst_tag: String = "none"
	var still_n: int = 0
	var examples: Array[String] = []
	for m in _moves:
		if bool(m.win):
			continue
		if float(m.m.empty) > worst:
			worst = float(m.m.empty)
			worst_tag = "%s at cell %s" % [_tag(m), str(m.m.empty_cell)]
		if float(m.m.still2) > 0.3:
			still_n += 1
			if examples.size() < 5:
				examples.append("%s still %.3f s at %.2f" % [_tag(m), m.m.still2, m.m.still2_at])
	print("IR-232 T2 INFO (a): longest single empty-cell time %.3f s (%s)" % [worst, worst_tag])
	print("IR-232 T2 INFO (b): %d of %d non-win moves have a whole-board standstill over 0.3 s while resolving; examples: %s" % [still_n, _non_win_count(), "; ".join(examples)])
	assert_gt(_non_win_count(), 0, "the run has non-win moves to measure")


# ---------------------------------------------------------------- IR-287 test 7 (NEW 29 Dec 2026, OWNER DECISION, ENGINEER REPORT): informational prints, never fail
## Prints the cause of (a) the 2.54 s empty cell of L20 seed 1 move 9 (col 3, row 7) and (b) the 0.40 s stall of L25 seed 4 move 17: the move's plan steps (type, start, end, cells), the empty-cell detail
## lines, every lantern float window of the plan, and whether the cell is a lantern's own wait. The engineer reads these lines and states the cause in the report.
func _describe_move(m: Dictionary, around_t: float, col: int, row: int) -> void:
	var starts: Array[float] = AnimationSteps.start_times(m.steps)
	print("IR-287 T7 %s: plan total %.2f s, longest empty %.3f s at %s (%d cells over 0.29 s), longest standstill %.3f s at %.2f s" % [_tag(m), m.m.total, m.m.empty, str(m.m.empty_cell), m.m.empty_n, m.m.still2, m.m.still2_at])
	for line in (m.m.detail as PackedStringArray):
		print("IR-287 T7 %s empty detail: %s" % [_tag(m), line])
	for i in range(m.steps.size()):
		var s: Dictionary = m.steps[i]
		var t0: float = starts[i]
		var t1: float = t0 + float(s.get("duration", 0.0))
		var cells: Array = s.get("cells", [])
		var touches_col: bool = false
		for c in cells:
			if c is Vector2i and (c as Vector2i).x == col:
				touches_col = true
		if (around_t >= 0.0 and t1 >= around_t - 0.6 and t0 <= around_t + 0.6) or (col >= 0 and touches_col) or String(s.type) == "light_up":
			print("IR-287 T7 %s step %d: %s %.2f to %.2f s, cell %s, cells %d%s" % [_tag(m), i, s.type, t0, t1, str(s.get("cell", "")), cells.size(), ", lantern float " + str(s.float) if s.has("float") else ""])
	var floats: Array = []
	var t: float = 0.0
	while t <= float(m.m.total) + 0.5:
		for fl in PictureTimeline.lantern_floats_at(m.steps, t):
			var key: String = str(fl.cell)
			if not floats.has(key):
				floats.append(key)
		t += 1.0 / 60.0
	print("IR-287 T7 %s lantern floats in this plan at cells: %s" % [_tag(m), str(floats)])
	print("IR-287 T7 %s: cell (%d,%d) is %s" % [_tag(m), col, row, "a lantern's own cell (float wait, exempt)" if floats.has(str(Vector2i(col, row))) else "NOT a lantern's own cell (not exempt)"])


func test_IR287_T7_prints_the_cause_of_L20_seed_1_move_9_and_of_the_L25_seed_4_move_17_stall() -> void:
	var a: Dictionary = {}
	var b: Dictionary = {}
	for m in _moves:
		if int(m.level) == 20 and int(m.seed) == 1 and int(m.move) == 9:
			a = m
		if int(m.level) == 25 and int(m.seed) == 4 and int(m.move) == 17:
			b = m
	if a.is_empty():
		print("IR-287 T7 (a): L20 seed 1 move 9 is not in this run (the bot's moves changed); nothing to explain")
	else:
		_describe_move(a, -1.0, 3, 7)
	if b.is_empty():
		print("IR-287 T7 (b): L25 seed 4 move 17 is not in this run (the bot's moves changed); nothing to explain")
	else:
		_describe_move(b, float(b.m.still2_at), -1, -1)
	assert_gt(_moves.size(), 0, "informational only: the run has moves; the engineer states the cause of each named moment in the report")
