# GUT tests for IR-153 (playtest round 4 item 5): a new refill piece appears at 60% scale and grows to 100% in 0.15 s while it falls, ending EXACTLY at 100% with no overshoot (CHANGED 22 Dec 2026, IR-153 / IR-166, OQ-252 (c) A).
# Presentation only: the growth runs in parallel with the fall, adds no time, and keeps the column stagger (0.02 s) and the landing motion (IR-147).
# NEW plan fields (tests/API_CONTRACT.md section 42.15): the "spawn" step holds "scale_from": 0.6, "scale_to": 1.0, "scale_ease": "back", "grow_time": 0.15
#   (the rule writes the growth ease as "ease", but IR-147 already gives the spawn step "ease": "quad_in" for its fall: so the growth ease is "scale_ease")
#   (and "cell_delays": {Vector2i: float}, see IR-140, the start of each new piece after the step starts)
#   AnimationSteps.spawn_scale(t: float) -> float   scale t seconds after the piece starts to fall: 0.6 at 0, 1.0 from 0.15 s on, at most 1.00 on the way (CHANGED 22 Dec 2026: was 1.10),
#       never under 0.6 (an ease-out: it is past the half way at half the time)
# Check: run the GUT suite on res://tests/presentation.
extends GutTest

const R3 := preload("res://tests/helpers/round3.gd")
const JM := preload("res://tests/helpers/juice_moves.gd")
const NA := preload("res://tests/helpers/new_api.gd")
const P := preload("res://tests/helpers/pace.gd")   # CHANGED 28 Dec 2026 (IR-285): movement times are read x PACE_FACTOR
const EPS: float = 0.0005


func _scale(t: float) -> float:
	var v: Variant = NA.call_static(self, R3.AS_PATH, "spawn_scale", [t])
	return float(v) if v != null else -999.0


func test_IR153_the_spawn_step_names_the_growth() -> void:
	var r: Dictionary = JM.run("plain")
	JM.assert_events_unchanged(self, "plain")
	var spawns: Array = JM.of_type(r.steps, "spawn")
	assert_false(spawns.is_empty(), "a plain 3-match refills three pieces")
	for s in spawns:
		assert_almost_eq(float(s.get("scale_from", 0.0)), 0.6, EPS, "starts at 60%")
		assert_almost_eq(float(s.get("scale_to", 0.0)), 1.0, EPS, "grows to 100%")
		assert_eq(s.get("scale_ease", ""), "back", "back ease")
		assert_eq(s.get("ease", ""), "quad_in", "the spawn step's own fall keeps the quad ease-in (IR-147)")
		assert_almost_eq(float(s.get("grow_time", 0.0)), P.s(0.15), 0.004, "in 0.15 s x PACE_FACTOR = 0.17 s (IR-285)")


func test_IR153_the_growth_curve_goes_from_0_6_to_1_0_and_never_passes_1_0() -> void:
	if not R3.need(self, "spawn_scale"):
		return
	assert_almost_eq(_scale(0.0), 0.6, EPS, "a new piece starts at 60%")
	assert_almost_eq(_scale(P.s(0.15)), 1.0, EPS, "and is 100% after 0.17 s (IR-285)")
	assert_almost_eq(_scale(1.0), 1.0, EPS, "and stays")
	var best: float = -999.0
	var worst: float = 999.0
	for i in range(101):
		var v: float = _scale(P.s(0.15) * float(i) / 100.0)
		best = maxf(best, v)
		worst = minf(worst, v)
	assert_lte(best, 1.00 + EPS, "it never passes 100% (no overshoot while falling, IR-166)")
	assert_gte(worst, 0.6 - EPS, "it never dips under 60%")
	assert_gt(_scale(P.s(0.075)), 0.85, "an ease-out: at half the time it is already past 85% (a linear growth is at 80%)")


func test_IR153_three_refill_pieces_in_three_columns_each_grow_and_start_0_02_s_apart() -> void:
	# a horizontal three at the bottom of columns 2, 3, 4: three columns refill one piece each
	var tokens: Dictionary = {"R": [[2, 8], [3, 8], [4, 7]]}
	var r: Dictionary = R3.check_events(self, R3.builder(tokens), R3.swap_move(Vector2i(4, 7), Vector2i(4, 8)), "horizontal three")
	var spawns: Array[int] = R3.idx(r.steps, "spawn")
	assert_false(spawns.is_empty())
	if spawns.is_empty():
		return
	var s: Dictionary = r.steps[spawns[0]]
	assert_almost_eq(float(s.get("scale_from", 0.0)), 0.6, EPS)
	assert_almost_eq(float(s.get("scale_to", 0.0)), 1.0, EPS)
	var delays: Dictionary = s.get("cell_delays", {})
	var values: Array = []
	for c in [Vector2i(2, 0), Vector2i(3, 0), Vector2i(4, 0)]:
		assert_true(delays.has(c), "the new piece at the top of column %d has a start delay" % c.x)
		values.append(float(delays.get(c, -1.0)))
	values.sort()
	# CHANGED 30 Dec 2026 (IR-337 (4)): the 0.02 s per-column spread is removed; the columns start together.
	assert_almost_eq(float(values[1]) - float(values[0]), 0.0, 0.002, "the columns start together (IR-337 (4))")
	assert_almost_eq(float(values[2]) - float(values[1]), 0.0, 0.002)


func test_IR153_the_growth_adds_no_time_and_a_plain_three_match_stays_within_1_s() -> void:
	var r: Dictionary = JM.run("plain")
	assert_lte(JM.total(r.steps), 1.0 + EPS, "IR-130 still holds with the growth in the plan")
	var stripped: Variant = NA.call_static(self, R3.AS_PATH, "without_bounce", [r.steps])
	if stripped == null:
		return
	for s in JM.of_type(stripped, "spawn"):
		assert_false(s.has("grow_time"), "without_bounce removes the growth fields")
		assert_false(s.has("scale_from"))
	assert_almost_eq(JM.total(r.steps), JM.total(stripped), EPS, "the plan ends at the same time without the growth")
