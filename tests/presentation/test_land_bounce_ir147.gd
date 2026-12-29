# GUT tests for IR-147 (playtest round 3 note G, owner numbers of round 4): a falling piece accelerates on a quad ease-in, overshoots its cell by 4% of
# the cell height and settles in 0.12 s; on landing it squashes to (1.12, 0.88) in 0.06 s and returns to (1, 1) in 0.10 s with a back ease; columns
# start 0.02 s apart with the IR-130 cap of 0.05 s (OQ-243 (c) option A); the motion overlaps the next step. Presentation only.
# Tested on SAMPLED VALUES (IR-148). NEW API (tests/API_CONTRACT.md section 42.9):
#   the "fall" step holds "ease": "quad_in", "stagger": 0.02 and
#     "land": {"squash": [1.12, 0.88], "squash_time": 0.06, "return_time": 0.10, "return_ease": "back", "overshoot": 0.04, "settle_time": 0.12}
#     (no "bounces" list: one overshoot only), and "column_delays" {x: seconds} = 0.02 x the column's place among the falling columns, at most 0.05
#   AnimationSteps.land_offset(t: float) -> Dictionary {"scale": Vector2, "drop": float}
#       t = seconds after the landing starts: scale (1, 1) at 0, (1.12, 0.88) at 0.06, (1, 1) from 0.16; the return 0.06..0.16 uses a back ease, so it passes (1, 1)
#       a little (y above 1, x below 1) before it settles; "drop" = share of a cell BELOW the cell: 0 at t = 0, a single peak of 0.04 (CHANGED 22 Dec 2026, IR-166: was 0.06), 0 again from 0.12 on
# Check: run the GUT suite on res://tests/presentation.
extends GutTest

const JM := preload("res://tests/helpers/juice_moves.gd")
const NA := preload("res://tests/helpers/new_api.gd")
const R3 := preload("res://tests/helpers/round3.gd")
const EPS: float = 0.0005


func _off(t: float) -> Dictionary:
	var v: Variant = NA.call_static(self, R3.AS_PATH, "land_offset", [t])
	return v if v is Dictionary else {"scale": Vector2(1, 1), "drop": 0.0, "missing": true}


func _falls(id: String) -> Array:
	return JM.of_type(JM.run(id).steps, "fall")


func test_IR147_the_fall_step_names_the_quad_ease_in_and_the_landing_numbers() -> void:
	var falls: Array = _falls("plain")
	assert_false(falls.is_empty())
	for f in falls:
		assert_between(float(f.duration), 0.25 - EPS, 0.35 + EPS, "the fall itself is still 0.25 to 0.35 s (IR-130)")
		assert_eq(f.get("ease", ""), "quad_in", "a quad ease-in")
		# CHANGED 30 Dec 2026 (IR-337 (4)): the 0.02 s per-column start spread is removed, so the old "stagger == 0.02"
		# assertion is dropped. The real start offsets (column_delays all 0) are asserted in
		# test_IR147_three_columns_start_together_with_no_spread. The step's "stagger" key is not asserted.
		var land: Dictionary = f.get("land", {})
		assert_eq(land.get("squash", []), [1.12, 0.88], "squash to 1.12 wide, 0.88 tall")
		assert_almost_eq(float(land.get("squash_time", 0.0)), 0.06, EPS, "reached in 0.06 s")
		assert_almost_eq(float(land.get("return_time", 0.0)), 0.10, EPS, "back in 0.10 s")
		assert_eq(land.get("return_ease", ""), "back", "with a back ease")
		assert_almost_eq(float(land.get("overshoot", 0.0)), 0.04, EPS, "overshoots the cell by 4% of the cell height (IR-166, was 6%)")
		assert_almost_eq(float(land.get("settle_time", 0.0)), 0.12, EPS, "and settles in 0.12 s")
		assert_false(land.has("bounces"), "one overshoot only: the old bounce list is gone (OQ-236 (b))")


func test_IR147_a_long_fall_still_has_one_overshoot_and_no_second_bounce() -> void:
	# a column Rocket empties the whole column: the refill pieces fall 5 to 9 cells
	var r: Dictionary = R3.check_events(self, R3.builder({"R|": [[4, 4]]}), R3.tap_move(Vector2i(4, 4)), "column rocket")
	var steps: Array = []
	for i in R3.idx(r.steps, "fall") + R3.idx(r.steps, "spawn"):
		steps.append(r.steps[i])
	assert_false(steps.is_empty())
	for f in steps:
		var land: Dictionary = f.get("land", {})
		assert_almost_eq(float(land.get("overshoot", 0.0)), 0.04, EPS, "%s step: one overshoot of 4%%" % f.type)
		assert_false(land.has("bounces"), "%s step: no second bounce" % f.type)
		assert_eq(f.get("ease", ""), "quad_in", "%s step: quad ease-in" % f.type)


func test_IR147_the_sampled_squash_is_1_12_by_0_88_at_0_06_s_and_back_to_1_1_at_0_16_s() -> void:
	if not R3.need(self, "land_offset"):
		return
	assert_almost_eq((_off(0.0).scale as Vector2).x, 1.0, 0.01, "starts at normal size")
	assert_almost_eq((_off(0.0).scale as Vector2).y, 1.0, 0.01)
	var at: Vector2 = _off(0.06).scale
	assert_almost_eq(at.x, 1.12, 0.01, "1.12 wide at 0.06 s")
	assert_almost_eq(at.y, 0.88, 0.01, "0.88 tall at 0.06 s")
	for t in [0.16, 0.30, 1.0]:
		var s: Vector2 = _off(t).scale
		assert_almost_eq(s.x, 1.0, EPS, "settled at %s s" % t)
		assert_almost_eq(s.y, 1.0, EPS)
	var lowest: float = 9.0
	var low_at: float = -1.0
	var squash_runs: int = 0
	var in_squash: bool = false
	for i in range(0, 201):
		var s: Vector2 = _off(float(i) * 0.001).scale
		if s.y < lowest:
			lowest = s.y
			low_at = float(i) * 0.001
		var squashed: bool = s.y < 0.99
		if squashed and not in_squash:
			squash_runs += 1
		in_squash = squashed
	assert_almost_eq(lowest, 0.88, 0.005, "the lowest scale.y is 0.88")
	assert_almost_eq(low_at, 0.06, 0.005, "reached at 0.06 s")
	assert_eq(squash_runs, 1, "one squash")


func test_IR147_the_return_from_the_squash_uses_a_back_ease() -> void:
	if not R3.need(self, "land_offset"):
		return
	var top_y: float = 0.0
	var low_x: float = 9.0
	for i in range(61, 160):
		var s: Vector2 = _off(float(i) * 0.001).scale
		top_y = maxf(top_y, s.y)
		low_x = minf(low_x, s.x)
	assert_gt(top_y, 1.002, "the tall side passes 1.0 a little on its way back (a back ease, not a sine or linear return)")
	assert_lt(low_x, 0.998, "and the wide side dips under 1.0 a little")
	assert_lt(top_y, 1.05, "but only a little")


func test_IR147_the_drop_overshoots_4_percent_once_and_is_back_at_the_cell_by_0_12_s() -> void:
	if not R3.need(self, "land_offset"):
		return
	var peak: float = 0.0
	var low: float = 9.0
	var runs: int = 0
	var in_run: bool = false
	for i in range(0, 301):
		var d: float = float(_off(float(i) * 0.001).drop)
		peak = maxf(peak, d)
		low = minf(low, d)
		var below: bool = d > 0.001
		if below and not in_run:
			runs += 1
		in_run = below
	assert_almost_eq(peak, 0.04, 0.004, "the largest drop is 4% of a cell below the cell (IR-166, was 6%)")
	assert_gte(low, -0.001, "it never goes above the cell (one overshoot, no second bounce)")
	assert_eq(runs, 1, "one overshoot")
	assert_almost_eq(float(_off(0.0).drop), 0.0, 0.002, "it arrives at the cell first")
	assert_almost_eq(float(_off(0.12).drop), 0.0, 0.002, "and is back on the cell at 0.12 s")
	assert_almost_eq(float(_off(0.5).drop), 0.0, EPS)


func test_IR147_the_fall_accelerates_on_a_quad_ease_in() -> void:
	if not R3.need(self, "fall_ease"):
		return
	var half: float = float(NA.script(R3.AS_PATH).call("fall_ease", 0.5))
	assert_almost_eq(half, 0.25, 0.01, "quad ease-in: a quarter of the distance in the first half of the time")


func test_IR147_three_columns_start_together_with_no_spread() -> void:
	var r: Dictionary = R3.check_events(self, R3.builder({"RF": [[4, 6]]}), R3.tap_move(Vector2i(4, 6)), "blast over three columns")
	var falls: Array[int] = R3.idx(r.steps, "fall")
	assert_false(falls.is_empty())
	if falls.is_empty():
		return
	var f: Dictionary = r.steps[falls[0]]
	var delays: Array = (f.get("column_delays", {}) as Dictionary).values()
	delays.sort()
	assert_eq(delays.size(), 3, "three columns fall")
	if delays.size() == 3:
		# CHANGED 30 Dec 2026 (IR-337 (4)): was 0, 0.02, 0.04 s. The per-column spread is removed on purpose.
		for k in range(3):
			assert_almost_eq(float(delays[k]), 0.0, 0.002, "column place %d starts together with the first (offset 0)" % k)


func test_IR147_six_columns_reach_the_0_05_s_cap_and_none_waits_longer() -> void:
	# a 6 wide board: a row Rocket clears 6 columns, so 6 columns fall
	var build: Callable = func() -> BoardModel: return R3.board({"R-": [[0, 4]]}, 6, 9)
	var r: Dictionary = R3.check_events(self, build, R3.tap_move(Vector2i(0, 4)), "row rocket on a 6 wide board")
	var falls: Array[int] = R3.idx(r.steps, "fall")
	assert_false(falls.is_empty())
	if falls.is_empty():
		return
	var delays: Array = ((r.steps[falls[0]].get("column_delays", {}) as Dictionary).values())
	delays.sort()
	assert_eq(delays.size(), 6, "six columns fall")
	if delays.size() == 6:
		# CHANGED 23 Dec 2026 (IR-180): a row Rocket's columns now start as the beam passes each one, so their delays
		# follow the beam, not the fixed 0.02 s steps. What is kept from IR-130/IR-147: the first column starts at once,
		# the delays only grow, and each column's own extra wait over the one before stays at most 0.05 s (no slow stairs).
		assert_almost_eq(float(delays[0]), 0.0, 0.002, "the first column starts at once")
		for k in range(1, 6):
			var gap: float = float(delays[k]) - float(delays[k - 1])
			assert_gte(gap, -EPS, "column place %d does not start before the one before it" % k)
			assert_lte(gap, 0.05 * AnimationSteps.PACE_FACTOR + EPS, "column place %d waits at most 0.05 s x1.15 after the column before it (IR-130 cap per step; the beam that sets the delays is paced x1.15, IR-285)" % k)


func test_IR147_a_plain_three_match_is_at_most_1_s_with_the_0_12_s_swap_and_the_landing_motion() -> void:
	var r: Dictionary = JM.run("plain")
	JM.assert_events_unchanged(self, "plain")
	assert_lte(JM.total(r.steps), 1.0 + EPS, "a plain 3-match swap to still is at most 1.0 s")
	var swaps: Array = JM.of_type(r.steps, "swap")
	assert_almost_eq(float(swaps[0].duration) if not swaps.is_empty() else -1.0, 0.12 * AnimationSteps.PACE_FACTOR, 0.002, "with the 0.12 s swap x1.15 (IR-285)")
	var falls: Array = JM.of_type(r.steps, "fall")
	var spawns: Array = JM.of_type(r.steps, "spawn")
	assert_false(falls.is_empty())
	for s in falls + spawns:
		assert_lte(float(s.duration), 0.35 + EPS, "the fall's own duration excludes the landing motion")
	# the landing motion (0.16 s) is counted only if it outlasts the last step: the board takes the next swap when the last step ends
	assert_lte(AnimationSteps.still_time(r.steps), JM.total(r.steps) + EPS, "the board accepts the next swap when the last step ends")
