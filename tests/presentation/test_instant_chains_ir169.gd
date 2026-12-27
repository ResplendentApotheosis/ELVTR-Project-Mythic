# GUT tests for IR-169 (owner round 8 item 3): a special hit by a moving special starts reacting at the moment of CONTACT, not when the first effect ends.
# Contact time c: a beam c = s + d / v (s the beam step's start, d the cells from the beam's origin to the hit cell, v = 9 cells / the beam's own "travel" seconds on a 9-wide
# board; the spec's 0.35 s example gives c = s + 0.117 s for d = 3 and 0.233 s for d = 6; this plan's Rocket beam is "travel" 0.25 s, so the tests use the plan's own travel);
# a one-go blast c = the blast step's start; a Crane landing c = the landing step's start; a special that arrives by falling c = its fall's landing.
# Reaction: a Rocket / Firecracker / Orb hops 0.12 s from c and fires at c + 0.12; a Crane reacts 0.20 + 0.15 s and takes off at c + 0.35 (IR-151).
# Order and results unchanged: every case also compares the events and the finished board with a logic-only run (R3.check_events).
# API: none new beyond the existing plan fields (special_hop.start, crane_react.start / take_off, fire step starts), no new function. API_CONTRACT.md section 47.3.
# Tests 8 to 12 (ADDED 27 Dec 2026, IR-169 (7) option C, OQ-313 j and k): a set-off Rocket waits for a piece falling into its line (started, not landed at contact + 0.12 s) and fires within 1/60 s of the last such landing; helper tests/helpers/rocket_wait.gd.
# Check: run the GUT suite on res://tests/presentation.
extends GutTest

const R3 := preload("res://tests/helpers/round3.gd")
const R8 := preload("res://tests/helpers/round8.gd")
const JM := preload("res://tests/helpers/juice_moves.gd")
const BB := preload("res://tests/helpers/board_builder.gd")
const PA := preload("res://tests/helpers/picture_api.gd")
const P := preload("res://tests/helpers/p2p4.gd")
const RW := preload("res://tests/helpers/rocket_wait.gd")
const FP := preload("res://tests/helpers/fuzz_plan.gd")
const TOL: float = 0.015
const EPS: float = 0.0005
const FRAME: float = 1.0 / 60.0


func _beam_contact(steps: Array, fire_i: int, d: float, width: int = 9) -> float:
	var st: Array[float] = R3.starts(steps)
	return st[fire_i] + d * float(steps[fire_i].get("travel", 0.35)) / float(width)


func test_IR169_a_rocket_beam_sets_off_the_next_rocket_at_contact_and_its_beam_starts_before_the_first_ends() -> void:
	var r: Dictionary = R3.check_events(self, R3.builder({"R-": [[0, 4]], "Y|": [[3, 4]]}), R3.tap_move(Vector2i(0, 4)), "row Rocket over a column Rocket")
	var steps: Array = r.steps
	var st: Array[float] = R3.starts(steps)
	var fires: Array[int] = R3.idx(steps, "fire", "rocket_fire")
	assert_eq(fires.size(), 2, "two beams")
	var hop: int = R8.step_at(steps, "special_hop", "", Vector2i(3, 4))
	assert_gte(hop, 0, "B hops")
	if fires.size() != 2 or hop < 0:
		return
	var c: float = _beam_contact(steps, fires[0], 3.0)
	assert_almost_eq(float(steps[hop].start), c, TOL, "B's hop starts at the contact time s + 3 / v")
	assert_almost_eq(st[fires[1]], c + 0.12, TOL, "B's beam starts 0.12 s after contact")
	assert_lt(st[fires[1]], st[fires[0]] + float(steps[fires[0]].duration) - 0.001, "B's beam starts BEFORE the first beam ends")
	assert_lt(fires[0], fires[1], "the plan keeps the list order: A's step, then B's")
	var hit_cells: Array = []
	for e in r.events:
		if e.type == "rocket_fire":
			hit_cells.append(e.cell)
	assert_eq(hit_cells, [Vector2i(0, 4), Vector2i(3, 4)], "the event order is the logic order")


func test_IR169_a_rocket_beam_over_a_crane_starts_its_hop_and_flight_at_contact() -> void:
	var r: Dictionary = R3.check_events(self, R3.builder({"R-": [[0, 4]], "RC": [[6, 4]]}), R3.tap_move(Vector2i(0, 4)), "row Rocket over a Crane at (6,4)")
	var steps: Array = r.steps
	var st: Array[float] = R3.starts(steps)
	var fire: int = R3.idx(steps, "fire", "rocket_fire")[0]
	var react: int = R3.idx(steps, "crane_react")[0] if not R3.idx(steps, "crane_react").is_empty() else -1
	assert_gte(react, 0, "the Crane reacts")
	if react < 0:
		return
	var c: float = _beam_contact(steps, fire, 6.0)
	assert_almost_eq(float(steps[react].start), c, TOL, "crane_react.start = s + 6 / v")
	assert_almost_eq(float(steps[react].take_off), float(steps[react].start) + 0.35, 0.005, "the take-off is exactly start + 0.35 s (it waits for nothing else)")
	var off: int = R3.idx(steps, "fire", "crane_takeoff")[0]
	assert_almost_eq(st[off], float(steps[react].take_off), 0.005, "take_off names the flight's start")
	assert_lt(st[off], c + 0.4, "the old schedule waited for the first beam, its clear and its fall (take-off at 1.2 s); the new one does not")


func test_IR169_a_blast_drawn_in_one_go_starts_the_crane_reaction_at_the_blast_start() -> void:
	var r: Dictionary = R3.check_events(self, R3.builder({"RF": [[4, 4]], "RC": [[5, 5]]}), R3.tap_move(Vector2i(4, 4)), "Firecracker over a Crane")
	var steps: Array = r.steps
	var st: Array[float] = R3.starts(steps)
	var blast: int = R3.idx(steps, "fire", "blast")[0]
	var react: Array[int] = R3.idx(steps, "crane_react")
	assert_eq(react.size(), 1)
	if react.is_empty():
		return
	assert_almost_eq(float(steps[react[0]].start), st[blast], 0.005, "the Crane's start equals the blast's start")
	assert_almost_eq(float(steps[react[0]].take_off), st[blast] + 0.35, 0.005, "take-off at start + 0.35 s")


## IR-169 (6) / (4): a Crane landing on a cell holding a Rocket. A 4x4 board with seed 8: the tapped Crane at (0,0) picks the Rocket's cell (3,3) (found by scanning seeds).
func test_IR169_a_crane_landing_on_a_rocket_starts_its_hop_at_the_landing_and_its_beam_0_12_s_later() -> void:
	var build: Callable = func() -> BoardModel:
		var b: BoardModel = BB.blank(4, 4, 8)
		b.palette = BB.spread_palette()
		BB.put(b, "Y|", [[3, 3]])
		BB.put(b, "RC", [[0, 0]])
		return b
	var r: Dictionary = R3.check_events(self, build, R3.tap_move(Vector2i(0, 0)), "Crane lands on a Rocket")
	var steps: Array = r.steps
	var st: Array[float] = R3.starts(steps)
	var landing: int = R3.idx(steps, "fire", "crane_landing")[0] if not R3.idx(steps, "fire", "crane_landing").is_empty() else -1
	var hop: int = R8.step_at(steps, "special_hop", "", Vector2i(3, 3))
	var fire: int = R8.step_at(steps, "fire", "rocket_fire", Vector2i(3, 3))
	assert_true(landing >= 0 and hop >= 0 and fire >= 0, "the landing, the hop and the beam exist (landing %d hop %d fire %d)" % [landing, hop, fire])
	if landing < 0 or hop < 0 or fire < 0:
		return
	assert_almost_eq(float(steps[hop].start), st[landing], 0.01, "the Rocket's hop starts at the Crane's landing time")
	assert_almost_eq(st[fire], float(steps[hop].start) + 0.12, 0.01, "its beam starts 0.12 s later")
	assert_lt(st[fire], st[landing] + float(steps[landing].duration) + 0.001, "not after the landing step's end")


func test_IR169_two_specials_with_the_same_contact_time_start_together_in_list_order() -> void:
	var r: Dictionary = R3.check_events(self, R3.builder({"RF": [[3, 3]], "Y-": [[2, 2]], "RC": [[4, 4]]}), R3.tap_move(Vector2i(3, 3)), "blast over a Rocket and a Crane")
	var steps: Array = r.steps
	var hop: int = R8.step_at(steps, "special_hop", "", Vector2i(2, 2))
	var react: Array[int] = R3.idx(steps, "crane_react")
	assert_true(hop >= 0 and react.size() == 1, "both react")
	if hop < 0 or react.is_empty():
		return
	assert_almost_eq(float(steps[hop].start), float(steps[react[0]].start), 0.005, "the same contact time for both")
	var st: Array[float] = R3.starts(steps)
	var fire: int = R3.idx(steps, "fire", "rocket_fire")[0]
	assert_almost_eq(st[fire], float(steps[hop].start) + 0.12, 0.01, "the Rocket fires at c + 0.12 s")
	var off: int = R3.idx(steps, "fire", "crane_takeoff")[0]
	assert_almost_eq(st[off], float(steps[react[0]].start) + 0.35, 0.01, "the Crane takes off at c + 0.35 s")
	assert_lt(off, fire, "list order: the lower Crane (4,4) comes before the Rocket (2,2)")


func test_IR169_a_special_that_arrives_by_falling_reacts_no_earlier_than_its_fall_lands() -> void:
	var r: Dictionary = R3.check_events(self, R3.builder({"RF": [[4, 4]], "R-": [[3, 5]], "RC": [[4, 2]]}), R3.tap_move(Vector2i(4, 4)), "a Crane falls into a later beam")
	var steps: Array = r.steps
	var st: Array[float] = R3.starts(steps)
	var react: Array[int] = R3.idx(steps, "crane_react")
	assert_eq(react.size(), 1, "the fallen Crane is hit by the set-off Rocket's row")
	if react.is_empty():
		return
	var fall: int = -1
	for i in R3.idx(steps, "fall"):
		for m in steps[i].moves:
			if m.from == Vector2i(4, 2) and m.to == Vector2i(4, 5):
				fall = i
	assert_gte(fall, 0, "the Crane's fall step exists")
	if fall < 0:
		return
	assert_gte(float(steps[react[0]].start), st[fall] + 0.25 - 0.01, "its contact time is its fall's landing, never earlier")
	# CHANGED 27 Dec 2026 (IR-169 (7), OQ-313 j option C): the set-off Rocket fires at contact + 0.12 s, or, when a piece destined into its line is falling at that moment, within 1/60 s of the last such landing, never before it.
	var fires: Array[int] = RW.set_off(steps)
	assert_eq(fires.size(), 1, "the blast sets off the row Rocket")
	if fires.size() == 1:
		var a: Dictionary = RW.analyze(steps, fires[0])
		assert_true(RW.fires_on_time(a), "the Rocket fires at %.3f s; expected %.3f s (contact + 0.12 s = %.3f s; %d piece(s) falling in its line then)" % [a.start, a.expected, a.base, a.waiting.size()])
		if not (a.waiting as Array).is_empty():
			assert_gte(float(a.start), float(a.expected) - 0.0005, "never before the last landing in its beam")


func test_IR169_overlapping_effects_keep_one_picture_per_cell_and_the_board_equals_the_logic_board_every_frame() -> void:
	if not PA.need(self, "board_at"):
		return
	var cases: Array[Dictionary] = [
		{"label": "Firecracker over a row Rocket (overlap cells)", "tokens": {"RF": [[4, 4]], "Y-": [[3, 3]]}, "move": R3.tap_move(Vector2i(4, 4))},
		{"label": "row Rocket over a column Rocket", "tokens": {"R-": [[0, 4]], "Y|": [[3, 4]]}, "move": R3.tap_move(Vector2i(0, 4))},
	]
	for c in cases:
		var r: Dictionary = R3.check_events(self, R3.builder(c.tokens), c.move, c.label)
		var end: float = PA.plan_end(r.steps)
		var t: float = 0.0
		while t <= end:
			var board: Dictionary = PA.board_at(r.steps, t, r.before)
			for cell in board:
				assert_lte(board[cell].size(), 1, "%s t=%.3f: one picture per cell %s" % [c.label, t, cell])
			assert_eq(PA.first_diff(PA.flatten(board), PA.flatten(PA.expected_board_at(r.events, t, r.steps, r.before))), "", "%s t=%.3f: the board equals the logic board" % [c.label, t])
			t += FRAME * 3.0
			if get_fail_count() > 5:
				return
		assert_eq(PA.first_diff(PA.flatten(PA.board_after_skip(r.steps, r.before)), PA.logic_flat(r.board)), "", "%s: Skip shows the logic board" % c.label)


# ---------------------------------------------------------------- tests 8 to 12 (ADDED 27 Dec 2026, IR-169 (7), OQ-313 (j) option C). The boards come from a seeded search (tests/helpers/rocket_wait.gd `find`): a set-off Rocket whose line
# has a piece that is falling (started at or before contact + 0.12 s, not landed) / already landed / not yet started. "Expected" is derived from the plan's own fall data and special_hop.

## T8: a piece (a Crane or a plain piece) is still falling into the Rocket's line at contact + 0.12 s -> the fire starts within 1/60 s of its landing and not before it; events and board equal the logic-only run.
func test_IR169_T8_a_set_off_rocket_waits_for_a_piece_still_falling_in_its_beam_and_fires_within_one_frame_of_its_landing() -> void:
	var c: Dictionary = RW.find("wait")
	assert_false(c.is_empty(), "a seeded move exists whose set-off Rocket has a falling piece in its line at contact + 0.12 s")
	if c.is_empty():
		return
	var r: Dictionary = R3.check_events(self, c.build, c.move, "T8 " + String(c.label))
	var fi: int = RW.set_off(r.steps)[0] if not RW.set_off(r.steps).is_empty() else -1
	assert_gte(fi, 0, "the plan holds a set-off Rocket")
	if fi < 0:
		return
	var a: Dictionary = RW.analyze(r.steps, fi)
	assert_gt(float(a.expected), float(a.base) + 0.001, "precondition: a piece is falling in the line at contact + 0.12 s (%s)" % c.label)
	assert_gte(float(a.start), float(a.expected) - RW.EPS, "%s: the Rocket does not fire before the last landing in its beam (fires %.4f, last landing %.4f)" % [c.label, a.start, a.expected])
	assert_lte(float(a.start), float(a.expected) + FRAME + RW.EPS, "%s: it fires within 1/60 s of that landing (fires %.4f)" % [c.label, a.start])


## T9: the piece in the line has already landed at contact + 0.12 s -> fires at contact + 0.12 s, no wait.
func test_IR169_T9_a_piece_that_has_already_landed_by_contact_plus_0_12_s_does_not_delay_the_rocket() -> void:
	var c: Dictionary = RW.find("landed")
	assert_false(c.is_empty(), "a seeded move exists whose set-off Rocket has a piece in its line that landed before contact + 0.12 s")
	if c.is_empty():
		return
	R3.check_events(self, c.build, c.move, "T9 " + String(c.label))
	var a: Dictionary = c.a
	assert_almost_eq(float(a.start), float(a.base), FRAME + RW.EPS, "%s: fires at contact + 0.12 s within 1/60 s (fires %.4f, contact + 0.12 s = %.4f)" % [c.label, a.start, a.base])
	assert_gte(float(a.start), float(a.base) - RW.EPS, "%s: never before contact + 0.12 s" % c.label)


## T10: the only falling piece is destined outside the Rocket's line, or starts to fall after contact + 0.12 s -> fires at contact + 0.12 s.
func test_IR169_T10_a_piece_outside_the_line_or_starting_after_contact_plus_0_12_s_does_not_delay_the_rocket() -> void:
	var c: Dictionary = RW.find("other")
	assert_false(c.is_empty(), "a seeded move exists whose set-off Rocket has only pieces starting after contact + 0.12 s in its line")
	if c.is_empty():
		return
	R3.check_events(self, c.build, c.move, "T10 " + String(c.label))
	var a: Dictionary = c.a
	assert_almost_eq(float(a.start), float(a.base), FRAME + RW.EPS, "%s: fires at contact + 0.12 s (fires %.4f, expected %.4f)" % [c.label, a.start, a.base])
	assert_gte(float(a.start), float(a.base) - RW.EPS, "%s: never before contact + 0.12 s" % c.label)
	# a piece destined outside the line never counts, even when it passes a beam cell: the Rocket (3,5)-style board of test 6 has such pieces
	var none: Dictionary = RW.find("none")
	if not none.is_empty():
		assert_almost_eq(float(none.a.start), float(none.a.base), FRAME + RW.EPS, "%s: no piece falls into the line: fires at contact + 0.12 s" % none.label)


## T11: two pieces in the line land at different times -> the fire starts within 1/60 s of the LATER landing, not at the earlier one, and not at the end of a longer fall stage.
func test_IR169_T11_with_two_falling_pieces_in_the_beam_the_rocket_fires_at_the_later_landing_not_the_earlier_nor_the_stage_end() -> void:
	var two: Callable = func(a: Dictionary, _r: Dictionary) -> bool:
		var lands: Array[float] = []
		for pc in a.waiting:
			if not lands.has(snappedf(float(pc.land), 0.001)):
				lands.append(snappedf(float(pc.land), 0.001))
		lands.sort()
		return lands.size() >= 2 and lands[lands.size() - 1] - lands[0] >= 0.03
	var c: Dictionary = RW.find("wait", 0.0, two)
	assert_false(c.is_empty(), "a seeded move exists whose set-off Rocket has two pieces in its line landing at least 0.03 s apart")
	if c.is_empty():
		return
	R3.check_events(self, c.build, c.move, "T11 " + String(c.label))
	var a: Dictionary = c.a
	var earliest: float = INF
	for pc in a.waiting:
		earliest = minf(earliest, float(pc.land))
	assert_gt(float(a.start), earliest + 0.02, "%s: not at the earlier landing (%.4f); fires %.4f" % [c.label, earliest, a.start])
	assert_gte(float(a.start), float(a.expected) - RW.EPS, "%s: not before the later landing %.4f" % [c.label, a.expected])
	assert_lte(float(a.start), float(a.expected) + FRAME + RW.EPS, "%s: within 1/60 s of the later landing" % c.label)
	var stage_end: float = 0.0
	for pc in _pieces(c.r.steps):
		stage_end = maxf(stage_end, float(pc.land))
	if stage_end > float(a.expected) + 0.05:
		assert_lt(float(a.start), stage_end - 0.02, "%s: not at the end of the fall stage (%.4f)" % [c.label, stage_end])


func _pieces(steps: Array) -> Array[Dictionary]:
	return P.falling_pieces(steps)


## T12: a wait that would take the plan over the cap -> other steps shorten first, the fire is never before the last landing, no fall, spawn or clear is snapped, no standstill over 0.4 s.
## The longest waiting case of the seeded search (plan at least 2.0 s) stands in for an over-cap wait; the fuzz gate (test_acceptance_fuzz_ir232 test 2a) checks the two known real cases.
func test_IR169_T12_a_long_wait_shortens_other_steps_first_and_is_never_cut_short_or_snapped() -> void:
	var c: Dictionary = RW.find("wait", 2.0)
	assert_false(c.is_empty(), "a seeded move with a waiting set-off Rocket and a plan of at least 2.0 s exists")
	if c.is_empty():
		return
	var r: Dictionary = R3.check_events(self, c.build, c.move, "T12 " + String(c.label))
	var a: Dictionary = c.a
	assert_gte(float(a.start), float(a.expected) - RW.EPS, "%s: the fire is not before the last landing in its beam (fires %.4f, landing %.4f)" % [c.label, a.start, a.expected])
	var m: Dictionary = FP.measure(r.steps, r.before, BoardSnapshot.piece_grid(r.board))
	var cap: float = 3.0 if _has_orb_step(r.steps) else 2.5
	assert_lte(float(m.total), cap + RW.EPS, "%s: the plan is at most %.1f s (got %.3f)" % [c.label, cap, m.total])
	var snapped: int = 0
	for k in ["fall", "spawn", "clear"]:
		snapped += int((m.snap_kinds as Dictionary).get(k, 0))
	assert_eq(snapped, 0, "%s: no fall, spawn or clear is snapped (%s)" % [c.label, str(m.snap_kinds)])
	assert_lte(float(m.still2), 0.4 + RW.EPS, "%s: no standstill over 0.4 s (got %.3f)" % [c.label, m.still2])


func _has_orb_step(steps: Array) -> bool:
	for s in steps:
		if String(s.type) == "convert" or String(s.type) == "wave":
			return true
	return false
