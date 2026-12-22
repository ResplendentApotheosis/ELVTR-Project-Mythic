# GUT tests for IR-144 (playtest round 3, note F): the Crane bump is drawn as a Newton's cradle: the swapped Crane lunges toward the
# Crane it touches, then each bumped Crane hops up and away, 0.10 s per step, before the Cranes fly. Presentation only.
# Crane + Crane next to a third Crane stays ON HOLD (OQ-178): nothing here tests it.
# NEW plan step (tests/API_CONTRACT.md section 42.6), replacing the old 0.15 s "wait" per bump event:
#   {"type": "crane_knock", "cell": Vector2i, "from_cell": Vector2i, "step": int, "start": float, "duration": float, "rise": float, "shift": float}
#   step 0 = the swapped Crane (cell = its cell, from_cell = the touched Crane's cell: it lunges TOWARD from_cell, rise 0);
#   step k >= 1 = a bumped Crane (cell = its cell, from_cell = the Crane that knocked it: it hops up and AWAY from from_cell);
#   "start" = seconds after the wave's first knock (step 0) starts; "duration" 0.10 (0.05 to 0.10, shrinks when the wave would pass 0.8 s);
#   "rise" about 0.3 (0.25 to 0.35) for k >= 1; "shift" about 0.15 (0.10 to 0.20).
# Check: run the GUT suite on res://tests/presentation.
extends GutTest

const R3 := preload("res://tests/helpers/round3.gd")
const JM := preload("res://tests/helpers/juice_moves.gd")
const EPS: float = 0.0005
const OWNER_EXAMPLE: Dictionary = {"RC": [[1, 4]], "YC": [[2, 4]], "Y": [[3, 4]], "BC": [[4, 4]]}


func _knocks(steps: Array) -> Array[int]:
	return R3.idx(steps, "crane_knock")


func _by_step(steps: Array) -> Dictionary:
	var out: Dictionary = {}
	for i in _knocks(steps):
		var k: int = int(steps[i].step)
		if not out.has(k):
			out[k] = []
		(out[k] as Array).append(i)
	return out


func test_IR144_owner_example_knock_then_b_then_a_each_0_1_s() -> void:
	var r: Dictionary = R3.check_events(self, R3.builder(OWNER_EXAMPLE), R3.swap_move(Vector2i(4, 4), Vector2i(3, 4)), "owner example")
	assert_eq(R3.of_type(r.events, "crane_bump").size(), 2, "the logic bumps B and A")
	var by: Dictionary = _by_step(r.steps)
	assert_eq(by.size(), 3, "steps 0, 1 and 2")
	if by.size() != 3:
		return
	var st: Array[float] = R3.starts(r.steps)
	var c: Dictionary = r.steps[by[0][0]]
	var b: Dictionary = r.steps[by[1][0]]
	var a: Dictionary = r.steps[by[2][0]]
	assert_eq([c.cell, c.from_cell], [Vector2i(3, 4), Vector2i(2, 4)], "C lunges toward B")
	assert_eq([b.cell, b.from_cell], [Vector2i(2, 4), Vector2i(3, 4)], "B is knocked from C's side")
	assert_eq([a.cell, a.from_cell], [Vector2i(1, 4), Vector2i(2, 4)], "A is knocked by B")
	assert_almost_eq(float(c.start), 0.0, EPS)
	assert_almost_eq(float(b.start), 0.10, EPS, "B hops at 0.10 s")
	assert_almost_eq(float(a.start), 0.20, EPS, "A hops at 0.20 s")
	assert_almost_eq(st[by[1][0]] - st[by[0][0]], 0.10, 0.002, "the plan starts them 0.10 s apart")
	assert_almost_eq(st[by[2][0]] - st[by[1][0]], 0.10, 0.002)
	for x in [c, b, a]:
		assert_almost_eq(float(x.duration), 0.10, EPS, "each step lasts 0.10 s")
		assert_between(float(x.shift), 0.10, 0.20, "it shifts about 0.15 cell")
	for x in [b, a]:
		assert_between(float(x.rise), 0.25, 0.35, "a bumped Crane rises about 0.3 cell")


func test_IR144_no_old_015_s_wait_and_the_cranes_fly_after_the_wave_in_the_logic_order() -> void:
	var r: Dictionary = R3.play(R3.builder(OWNER_EXAMPLE), R3.swap_move(Vector2i(4, 4), Vector2i(3, 4)))
	for s in r.steps:
		if s.type == "wait":
			assert_gt(absf(float(s.duration) - 0.15), EPS, "no 0.15 s wait per bump event any more")
	var st: Array[float] = R3.starts(r.steps)
	var wave_end: float = 0.0
	for i in _knocks(r.steps):
		wave_end = maxf(wave_end, st[i] + float(r.steps[i].duration))
	assert_gt(wave_end, 0.0, "the plan holds the wave")
	var order: Array = []
	for i in R3.idx(r.steps, "fire", "crane_takeoff"):
		order.append(r.steps[i].from)
		assert_gte(st[i], wave_end - EPS, "a Crane takes off after the knock wave")
	assert_eq(order, [Vector2i(3, 4), Vector2i(1, 4), Vector2i(2, 4)], "the flights still go C, A, B (OQ-141)")


func test_IR144_two_cranes_in_the_same_step_hop_together() -> void:
	var tokens: Dictionary = {"RC": [[2, 4]], "YC": [[3, 3]], "Y": [[3, 4]], "BC": [[4, 4]]}
	var r: Dictionary = R3.check_events(self, R3.builder(tokens), R3.swap_move(Vector2i(4, 4), Vector2i(3, 4)), "two in one step")
	var same: int = 0
	for e in R3.of_type(r.events, "crane_bump"):
		if int(e.data.get("step", 0)) == 1:
			same += 1
	assert_eq(same, 2, "the logic bumps two Cranes in step 1")
	var by: Dictionary = _by_step(r.steps)
	assert_true(by.has(1) and (by[1] as Array).size() == 2, "two knock steps with step 1")
	if by.has(1) and (by[1] as Array).size() == 2:
		assert_almost_eq(float(r.steps[by[1][0]].start), float(r.steps[by[1][1]].start), EPS, "they hop together")
		var st: Array[float] = R3.starts(r.steps)
		assert_almost_eq(st[by[1][0]], st[by[1][1]], 0.002)


func test_IR144_a_chain_of_eight_steps_fits_in_0_8_s() -> void:
	var tokens: Dictionary = {"RC": [[0, 4], [1, 4], [2, 4], [3, 4], [4, 4], [5, 4], [6, 4], [7, 4], [8, 3]], "Y": [[8, 4]]}
	var r: Dictionary = R3.check_events(self, R3.builder(tokens), R3.swap_move(Vector2i(8, 3), Vector2i(8, 4)), "chain of 8")
	assert_eq(R3.of_type(r.events, "crane_bump").size(), 8, "eight bump steps in the logic")
	var knocks: Array[int] = _knocks(r.steps)
	assert_eq(knocks.size(), 9, "step 0 plus eight bumped Cranes")
	var end: float = 0.0
	for i in knocks:
		var s: Dictionary = r.steps[i]
		end = maxf(end, float(s.start) + float(s.duration))
		assert_between(float(s.duration), 0.05 - EPS, 0.10 + EPS, "the step time shrinks, never below 0.05 s")
	assert_lte(end, 0.8 + EPS, "the whole wave lasts at most 0.8 s")


func test_IR144_a_tap_or_a_lone_crane_swap_has_no_knock() -> void:
	var r: Dictionary = R3.play(R3.builder({"RC": [[4, 4]]}), R3.tap_move(Vector2i(4, 4)))
	assert_true(_knocks(r.steps).is_empty(), "a tap bumps nothing")
	var r2: Dictionary = R3.play(R3.builder({"RC": [[4, 4]]}), R3.swap_move(Vector2i(4, 4), Vector2i(5, 4)))
	assert_true(_knocks(r2.steps).is_empty(), "a Crane with no Crane next to it bumps nothing")


func test_IR144_a_bump_that_is_part_of_a_combo_keeps_the_3_s_cap() -> void:
	# Crane + Firecracker with a third Crane next to the swapped Crane: the wave counts toward IR-128's 3.0 s.
	var tokens: Dictionary = {"RC": [[4, 4], [5, 3]], "RF": [[5, 4]]}
	var r: Dictionary = R3.check_events(self, R3.builder(tokens), R3.swap_move(Vector2i(4, 4), Vector2i(5, 4)), "crane + firecracker + bump")
	assert_lte(JM.total(r.steps), 3.0 + EPS, "the combo, wave included, is at most 3.0 s")
