# GUT tests for IR-171 (4a) (ADDED 26 Dec 2026, OQ-310 (b), PROVISIONAL: it reads the builder's PlanTiming.compress): early snap. A step that cannot finish by 3.0 s is snapped at its OWN start
# (not animated to 3.0 s), a step that starts after 3.0 s is snapped at 3.0 s, a step that can finish plays, event order and counts are unchanged, a snapped step's dependants start within a frame.
# API: AnimationSteps.compress_plan(steps, cap, floors) -> Array[Dictionary] (= PlanTiming.compress); AnimationSteps.start_times(steps). Check: run res://tests/presentation/test_plan_compress_ir171.gd.
extends GutTest

const EPS: float = 0.0005
const P := preload("res://tests/helpers/pace.gd")   # CHANGED 28 Dec 2026 (IR-285, OQ-365 (a) default A): the default cap is 3.45 s and the flight floor 0.46 s
const CAP: float = 3.0 * AnimationSteps.PACE_FACTOR   # CHANGED 1 Jan 2027 (IR-390): read from PACE_FACTOR
const FLOOR: float = 0.40 * AnimationSteps.PACE_FACTOR   # CHANGED 1 Jan 2027 (IR-390)


func _cranes(n: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i in range(n):
		out.append({"type": "fire", "name": "crane_takeoff", "n": i, "duration": 0.5})   # floor 0.46 s: step k starts at 0.46 k after compression
	return out


func test_IR171_4a_OQ310_a_step_that_starts_at_2_8_s_with_a_0_4_s_floor_is_snapped_at_2_8_s_not_at_3_0_s() -> void:
	var out: Array[Dictionary] = AnimationSteps.compress_plan(_cranes(12))
	var st: Array[float] = AnimationSteps.start_times(out)
	assert_eq(out.size(), 12, "nothing dropped or merged")
	assert_almost_eq(st[7], 7.0 * FLOOR, 0.003, "step 7 starts at 7 x floor (2.8 s at pace 1.0)")
	assert_true(bool(out[7].get("snap", false)), "step 7 cannot finish (3.22 + 0.46 > 3.45): it is a snap")
	assert_almost_eq(float(out[7].duration), 0.0, EPS, "a snap has no length")


func test_IR171_4a_OQ310_a_step_that_can_finish_by_3_s_plays_normally() -> void:
	var out: Array[Dictionary] = AnimationSteps.compress_plan(_cranes(12))
	var st: Array[float] = AnimationSteps.start_times(out)
	for i in range(7):
		assert_false(bool(out[i].get("snap", false)), "step %d plays" % i)
		assert_almost_eq(float(out[i].duration), FLOOR, 0.003, "step %d keeps its 0.46 s floor" % i)
		assert_lte(st[i] + float(out[i].duration), CAP + 0.003, "step %d finishes by 3.45 s" % i)
	assert_almost_eq(st[5], 5.0 * FLOOR, 0.003, "step 5 starts at 5 x floor and plays its floor length")


func test_IR171_4a_OQ310_event_order_and_counts_are_unchanged_and_no_snap_is_after_3_s() -> void:
	var out: Array[Dictionary] = AnimationSteps.compress_plan(_cranes(12))
	var st: Array[float] = AnimationSteps.start_times(out)
	assert_eq(out.size(), 12)
	var prev: float = -1.0
	for i in range(out.size()):
		assert_eq(int(out[i].n), i, "plan order is event order")
		assert_gte(st[i], prev - EPS, "step %d does not start before the step before it" % i)
		prev = st[i]
		if bool(out[i].get("snap", false)):
			assert_lte(st[i], CAP + EPS, "step %d: a snap is never later than 3.45 s" % i)
			assert_gte(st[i], 7.0 * FLOOR - 0.003, "step %d: snapped at the start it would have had, not before the animated steps end" % i)
	assert_lte(AnimationSteps.total_duration(out), CAP + EPS, "the plan ends by 3.45 s")


func test_IR171_4a_OQ310_a_step_that_would_start_after_3_s_is_snapped_no_later_than_3_s() -> void:
	var steps: Array[Dictionary] = _cranes(8)
	steps.append({"type": "pop", "n": 8, "duration": 0.12, "at": 6.0})   # asks to start long after the cap (3.45 s)
	var out: Array[Dictionary] = AnimationSteps.compress_plan(steps)
	var st: Array[float] = AnimationSteps.start_times(out)
	assert_eq(out.size(), 9, "nothing dropped")
	assert_true(bool(out[8].get("snap", false)), "the late step is a snap")
	assert_lte(st[8], CAP + EPS, "applied by 3.45 s")
	assert_gte(st[8], st[7] - EPS, "and not before the step before it (event order)")
	assert_true(bool(out[7].get("snap", false)), "step 7 is still snapped at its own start")
	assert_almost_eq(st[7], 7.0 * FLOOR, 0.003)


func test_IR171_4a_OQ310_dependent_steps_of_a_snapped_step_start_within_one_frame() -> void:
	var steps: Array[Dictionary] = _cranes(12)
	var out: Array[Dictionary] = AnimationSteps.compress_plan(steps)
	var st: Array[float] = AnimationSteps.start_times(out)
	for i in range(8, 12):
		assert_lte(st[i] - st[i - 1], 1.0 / 60.0 + EPS, "step %d starts within a frame of the snapped step %d it follows (IR-189)" % [i, i - 1])
