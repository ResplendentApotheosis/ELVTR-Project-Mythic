# GUT tests for IR-144 as CHANGED 22 Dec 2026 (pull to bump, OQ-244, IR-158): the bump is ONE knock, not a Newton's cradle wave.
# The dragged special lunges toward the special it bumps (step 0), then every bumped special hops up and away together (step 1), 0.10 s each.
# There is never a step 2 (no carry). A soft swap draws no knock. Presentation only: events equal a logic-only run.
# Plan step (tests/API_CONTRACT.md section 42.6 and 43), unchanged fields:
#   {"type": "crane_knock", "cell": Vector2i, "from_cell": Vector2i, "step": int (0 or 1), "start": float, "duration": float, "rise": float, "shift": float}
#   step 0 = the dragged special at L (from_cell = a bumped cell it lunges toward, rise 0); step 1 = one per bumped special (from_cell = L, hops up and away).
# Check: run the GUT suite on res://tests/presentation.
extends GutTest

const R3 := preload("res://tests/helpers/round3.gd")
const JM := preload("res://tests/helpers/juice_moves.gd")
const EPS: float = 0.0005
const OWNER_EXAMPLE: Dictionary = {"RC": [[1, 4]], "YC": [[2, 4]], "Y": [[3, 4]], "BC": [[4, 4]]}
const CROWD: Dictionary = {"BF": [[3, 5]], "Y": [[3, 4]], "R-": [[2, 4]], "B|": [[4, 4]], "GC": [[3, 3]]}


func _knocks(steps: Array) -> Array[int]:
	return R3.idx(steps, "crane_knock")


func test_IR144_one_knock_c_lunges_at_b_then_b_hops_0_1_s_later_and_a_stays() -> void:
	var r: Dictionary = R3.check_events(self, R3.builder(OWNER_EXAMPLE), R3.swap_move(Vector2i(4, 4), Vector2i(3, 4), true), "pulled owner example")
	assert_eq(R3.of_type(r.events, "bump").size(), 1, "the logic bumps B only (IR-158)")
	var knocks: Array[int] = _knocks(r.steps)
	assert_eq(knocks.size(), 2, "step 0 and step 1: one knock, no wave")
	if knocks.size() != 2:
		return
	var c: Dictionary = r.steps[knocks[0]]
	var b: Dictionary = r.steps[knocks[1]]
	assert_eq([int(c.step), int(b.step)], [0, 1])
	assert_eq([c.cell, c.from_cell], [Vector2i(3, 4), Vector2i(2, 4)], "C lunges toward B")
	assert_eq([b.cell, b.from_cell], [Vector2i(2, 4), Vector2i(3, 4)], "B is knocked from C's side")
	assert_almost_eq(float(b.start) - float(c.start), 0.10, 0.002, "B hops 0.10 s after C's step")
	var st: Array[float] = R3.starts(r.steps)
	assert_almost_eq(st[knocks[1]] - st[knocks[0]], 0.10, 0.002, "the plan starts them 0.10 s apart")
	for x in [c, b]:
		assert_almost_eq(float(x.duration), 0.10, EPS, "each step lasts 0.10 s")
		assert_between(float(x.shift), 0.10, 0.20, "it shifts about 0.15 cell")
	assert_between(float(b.rise), 0.25, 0.35, "the bumped special rises about 0.3 cell")
	for i in knocks:
		assert_eq(int(r.steps[i].cell == Vector2i(1, 4)), 0, "A never hops")


func test_IR144_no_wait_step_and_the_flights_follow_the_knock_in_list_order_c_then_b() -> void:
	var r: Dictionary = R3.play(R3.builder(OWNER_EXAMPLE), R3.swap_move(Vector2i(4, 4), Vector2i(3, 4), true))
	for s in r.steps:
		if s.type == "wait":
			assert_gt(absf(float(s.duration) - 0.15), EPS, "no 0.15 s wait per bump event")
	var st: Array[float] = R3.starts(r.steps)
	var knocks: Array[int] = _knocks(r.steps)
	assert_eq(knocks.size(), 2, "two knock steps")
	if knocks.size() != 2:
		return
	var swap_i: Array[int] = R3.idx(r.steps, "swap")
	assert_false(swap_i.is_empty(), "the plan has a swap step")
	if swap_i.is_empty():
		return
	var swap_end: float = st[swap_i[0]] + float(r.steps[swap_i[0]].duration)
	assert_almost_eq(st[knocks[0]], swap_end, 0.002, "step 0 starts at the swap step's end")
	assert_almost_eq(st[knocks[1]] - st[knocks[0]], 0.10, 0.002, "step 1 starts 0.10 s after step 0")
	var first_start: float = INF
	var wave_end: float = 0.0
	for i in knocks:
		first_start = minf(first_start, st[i])
		wave_end = maxf(wave_end, st[i] + float(r.steps[i].duration))
		assert_almost_eq(float(r.steps[i].duration), 0.10, 0.002, "each knock step lasts 0.10 s")
	assert_lte(wave_end - first_start, 0.20 + 0.002, "the knock spans at most 0.2 s")
	var order: Array = []
	for i in R3.idx(r.steps, "fire", "crane_takeoff"):
		order.append(r.steps[i].from)
		assert_gte(st[i], wave_end - EPS, "a Crane takes off after the knock")
	assert_eq(order, [Vector2i(3, 4), Vector2i(2, 4)], "two flights: C, then B (A is not set off)")


func test_IR144_every_bumped_special_hops_together_in_step_1_never_a_step_2() -> void:
	var r: Dictionary = R3.check_events(self, R3.builder(CROWD), R3.swap_move(Vector2i(3, 5), Vector2i(3, 4), true), "three bumped specials")
	assert_eq(R3.of_type(r.events, "bump").size(), 3, "Rocket, Rocket and one Crane bumped")
	var ones: Array = []
	for i in _knocks(r.steps):
		var k: int = int(r.steps[i].step)
		assert_true(k == 0 or k == 1, "no step above 1 (no carry)")
		if k == 1:
			ones.append(i)
	assert_eq(ones.size(), 3, "three hops in step 1")
	if ones.size() == 3:
		assert_almost_eq(float(r.steps[ones[0]].start), float(r.steps[ones[1]].start), EPS, "they hop together")
		assert_almost_eq(float(r.steps[ones[0]].start), float(r.steps[ones[2]].start), EPS)


func test_IR144_a_soft_swap_a_tap_or_a_lone_swap_has_no_knock() -> void:
	var soft_r: Dictionary = R3.play(R3.builder(OWNER_EXAMPLE), R3.swap_move(Vector2i(4, 4), Vector2i(3, 4)))
	assert_true(_knocks(soft_r.steps).is_empty(), "a soft swap draws no knock, however close the Cranes are")
	var false_r: Dictionary = R3.play(R3.builder(OWNER_EXAMPLE), R3.swap_move(Vector2i(4, 4), Vector2i(3, 4), false))
	assert_true(_knocks(false_r.steps).is_empty(), "flag false: no knock")
	var tap: Dictionary = R3.play(R3.builder({"RC": [[4, 4]]}), R3.tap_move(Vector2i(4, 4)))
	assert_true(_knocks(tap.steps).is_empty(), "a tap bumps nothing")
	var lone: Dictionary = R3.play(R3.builder({"RC": [[4, 4]]}), R3.swap_move(Vector2i(4, 4), Vector2i(5, 4), true))
	assert_true(_knocks(lone.steps).is_empty(), "a pulled Crane with nothing next to it: no knock")


func test_IR144_soft_events_unchanged_when_bump_is_false() -> void:
	# "Event list unchanged when bump is false": the 3-argument call, the explicit false and the old behaviour all give the same list.
	var a: Dictionary = R3.play(R3.builder(OWNER_EXAMPLE), R3.swap_move(Vector2i(4, 4), Vector2i(3, 4)))
	var b: Dictionary = R3.play(R3.builder(OWNER_EXAMPLE), R3.swap_move(Vector2i(4, 4), Vector2i(3, 4), false))
	assert_eq(a.sig, b.sig, "flag false = no flag")
	assert_eq(R3.of_type(a.events, "bump").size(), 0)
	assert_eq(R3.of_type(a.events, "crane_takeoff").size(), 1, "only C flies")


func test_IR144_a_pulled_crane_crane_with_4_flights_stays_in_3_s_and_offers_skip() -> void:
	var tokens: Dictionary = {"RC": [[4, 4], [4, 5]], "BC": [[4, 3]]}
	var r: Dictionary = R3.check_events(self, R3.builder(tokens), R3.swap_move(Vector2i(4, 5), Vector2i(4, 4), true), "pulled Crane + Crane + E")
	assert_eq(R3.of_type(r.events, "crane_takeoff").size(), 4, "4 flights")
	assert_lte(JM.total(r.steps), 3.0 + EPS, "the plan is at most 3.0 s (IR-128; gaps shrink first)")
	assert_true(AnimationSteps.needs_skip(r.steps), "a combo shows Skip (IR-154)")


func test_IR144_a_bump_that_is_part_of_a_combo_keeps_the_3_s_cap() -> void:
	var tokens: Dictionary = {"RC": [[4, 4], [5, 3]], "RF": [[5, 4]]}
	var r: Dictionary = R3.check_events(self, R3.builder(tokens), R3.swap_move(Vector2i(4, 4), Vector2i(5, 4), true), "crane + firecracker + bump")
	assert_lte(JM.total(r.steps), 3.0 + EPS, "the combo, knock included, is at most 3.0 s")
