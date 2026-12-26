# GUT tests for IR-222 (26 Dec 2026, plan P2a): the picture effect of an obstacle `hit` or `obstacle_cleared` event starts at the cause time of its cell (the cell's pop start), blocks nothing, and never delays the
# fall or the next chain step. PRESENTATION ONLY; the 0.3 s added-time limit is the owner's (OQ-308 (a), 26 Dec 2026).
# NEW API (tests/API_CONTRACT.md section 56.1): every `hit` and `obstacle_cleared` step of AnimationSteps.build has "blocks": false and starts (R3.starts) at its cell's pop start (clear step start + that cell's delay).
# Boards use goo (OB03, overlay, one layer) under a row Rocket's beam: events are those of the logic and stay unchanged.
# Check: run res://tests/presentation/test_obstacle_hits_ir222.gd
extends GutTest

const R3 := preload("res://tests/helpers/round3.gd")
const P := preload("res://tests/helpers/p2p4.gd")
const PA := preload("res://tests/helpers/picture_api.gd")
const FRAME: float = 1.0 / 60.0
const EPS: float = 0.0005
const ROCKET: Vector2i = Vector2i(0, 4)


func _plan() -> Dictionary:
	return R3.check_events(self, P.goo_row_builder(1), R3.tap_move(ROCKET), "row Rocket over 6 goo cells")


func _plain_plan() -> Dictionary:
	return R3.check_events(self, R3.builder({"R-": [[0, 4]]}), R3.tap_move(ROCKET), "same move, plain board")


# ---------------------------------------------------------------- 1
func test_IR222_T1_six_hit_effects_start_at_the_six_beam_contact_times_and_block_nothing() -> void:
	var r: Dictionary = _plan()
	var hits: Array[Dictionary] = P.steps_of(r.steps, "hit")
	var gone: Array[Dictionary] = P.steps_of(r.steps, "obstacle_cleared")
	assert_eq(hits.size(), 6, "one hit effect per goo cell")
	assert_eq(gone.size(), 6, "one cleared effect per goo cell")
	var first: float = INF
	var last: float = -INF
	for h in hits + gone:
		var s: Dictionary = h.s
		var cell: Vector2i = s.cell
		var pop: float = P.pop_start(r.steps, cell)
		assert_lt(pop, INF, "a clear step names %s" % cell)
		assert_almost_eq(float(h.t), pop, FRAME + EPS, "%s of %s starts at the cell's pop start (%.3f), not after the effects before it (got %.3f)" % [s.type, cell, pop, float(h.t)])
		assert_false(bool(s.get("blocks", true)), "%s of %s has no `blocks` (it holds back nothing)" % [s.type, cell])
		first = minf(first, float(h.t))
		last = maxf(last, float(h.t))
	assert_lte(last - first, 0.4 + EPS, "all effects start within 0.4 s of the first (the chain-step limit)")
	assert_lte(P.only_hit_effects_stretch(r.steps), 0.05 + EPS, "no stretch over 0.05 s in which only hit effects play")


func test_IR222_T1_each_hit_keeps_its_own_start_time_two_causes_two_starts() -> void:
	var r: Dictionary = _plan()
	var starts: Dictionary = {}
	for h in P.steps_of(r.steps, "hit"):
		starts[(h.s as Dictionary).cell] = float(h.t)
	var xs: Array = []
	for x in range(1, 7):
		xs.append(starts.get(Vector2i(x, 4), -1.0))
	for k in range(1, xs.size()):
		assert_gt(float(xs[k]), float(xs[k - 1]) + 0.01, "the hit at x=%d starts later than the one before it (the beam arrives later), not at the same time" % (k + 1))


# ---------------------------------------------------------------- 2
func test_IR222_T2_the_fall_starts_at_its_own_time_and_the_step_after_it_waits_for_the_landing_not_the_effects() -> void:
	var r: Dictionary = _plan()
	var falls: Array[Dictionary] = P.falling_pieces(r.steps)
	assert_gt(falls.size(), 0, "cells fall")
	var first_fall: float = INF
	var fall_end: float = 0.0
	var st: Array[float] = R3.starts(r.steps)
	for i in range(r.steps.size()):
		var ty: String = String(r.steps[i].type)
		if ty == "fall" or ty == "spawn":
			fall_end = maxf(fall_end, st[i] + float(r.steps[i].get("duration", 0.0)))
	for f in falls:
		first_fall = minf(first_fall, float(f.start))
	var last_hit: float = -INF
	for h in P.steps_of(r.steps, "hit"):
		last_hit = maxf(last_hit, float(h.t))
	assert_lt(first_fall, last_hit - 0.05, "the fall starts before the sixth hit effect has even started (it does not wait for them): fall %.3f, last hit %.3f" % [first_fall, last_hit])
	assert_lte(first_fall, P.pop_start(r.steps, ROCKET) + FRAME + EPS, "the first fall starts with the first pop")
	assert_lte(PA.plan_end(r.steps) - fall_end, 0.3 + EPS, "the plan ends at most 0.3 s after the fall has landed (the hit effects add no more)")
	# no hit step sits between the fall and the step that follows it: every hit or cleared step starts before the fall ends
	for h in P.steps_of(r.steps, "hit") + P.steps_of(r.steps, "obstacle_cleared"):
		assert_lte(float(h.t), fall_end + EPS, "a hit effect is not queued after the fall")


# ---------------------------------------------------------------- 3
func test_IR222_T3_the_hit_effects_add_at_most_0_3_s_to_the_same_move_on_a_plain_board() -> void:
	var with_goo: Dictionary = _plan()
	var plain: Dictionary = _plain_plan()
	var a: float = PA.plan_end(with_goo.steps)
	var b: float = PA.plan_end(plain.steps)
	assert_lte(a - b, 0.3 + EPS, "OQ-308 (a) (owner decision): planned length %.3f s against %.3f s on a plain board (at most 0.3 s more)" % [a, b])
	assert_lte(a, 3.0, "the whole move stays within 3.0 s (IR-171)")


# ---------------------------------------------------------------- 4
func test_IR222_T4_a_2x2_pillar_covered_in_two_cells_by_one_rocket_shows_one_effect_at_the_earlier_cell_time() -> void:
	var build: Callable = func() -> BoardModel:
		var b: BoardModel = R3.board({"R-": [[0, 4]]})
		b.add_content("OB06", 4, 3, 2, 2, 2)
		return b
	var r: Dictionary = R3.check_events(self, build, R3.tap_move(ROCKET), "row Rocket over a 2x2 pillar")
	var hits: Array[Dictionary] = P.steps_of(r.steps, "hit", "OB06")
	assert_eq(hits.size(), 1, "one hit effect for the pillar (IR-10), not one per covered cell")
	if hits.size() != 1:
		return
	# the beam's contact time of column x, read from the clear step of the plain cells in the same row
	var t0: float = P.pop_start(r.steps, Vector2i(0, 4))
	var t8: float = P.pop_start(r.steps, Vector2i(8, 4))
	var per: float = (t8 - t0) / 8.0
	assert_gt(per, 0.0, "the beam has a contact time per column")
	assert_almost_eq(float(hits[0].t), t0 + 4.0 * per, FRAME + EPS, "the effect starts at the earlier covered cell's contact time (column 4), not column 5 (got %.3f, want %.3f)" % [float(hits[0].t), t0 + 4.0 * per])
	assert_false(bool(hits[0].s.get("blocks", true)), "and holds nothing back")


# ---------------------------------------------------------------- 5
func test_IR222_T5_events_board_and_goals_equal_the_logic_only_result() -> void:
	var r: Dictionary = _plan()
	assert_gt(R3.of_type(r.events, "hit").size(), 0, "the move has hit events")
	assert_eq(R3.of_type(r.events, "hit").size(), 6, "six hits")


func test_IR222_a_match_clear_starts_its_hit_with_the_pop_too() -> void:
	# goo under a plain 3-match: the hit effect starts with the match's pop, the same rule for matches
	var build: Callable = func() -> BoardModel:
		var b: BoardModel = R3.board({"R": [[2, 5], [3, 5], [4, 6]]})
		b.set_overlay(3, 5, "OB03", 1)
		return b
	var r: Dictionary = R3.check_events(self, build, R3.swap_move(Vector2i(4, 6), Vector2i(4, 5)), "match over goo")
	var hits: Array[Dictionary] = P.steps_of(r.steps, "hit")
	assert_eq(hits.size(), 1, "one hit")
	if hits.size() == 1:
		assert_almost_eq(float(hits[0].t), P.pop_start(r.steps, Vector2i(3, 5)), FRAME + EPS, "the hit starts at the pop of its cell")
		assert_false(bool(hits[0].s.get("blocks", true)), "and blocks nothing")
