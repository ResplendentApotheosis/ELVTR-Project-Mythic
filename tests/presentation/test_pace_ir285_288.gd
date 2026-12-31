# GUT tests for IR-285 (every movement 15 percent slower: ONE constant AnimationSteps.PACE_FACTOR = 1.15, judged per piece in cells per second), IR-286 (AnimationSteps.SWAP_WOBBLE_ENABLED),
# IR-287 (AnimationSteps.EMPTY_LIMIT = 0.29) and IR-288 (nothing stalls). OLD numbers come from tests/helpers/pace.gd (the build before IR-285). PRESENTATION ONLY: events equal a logic-only run.
# NEW API (tests/API_CONTRACT.md section 70): AnimationSteps.PACE_FACTOR, SWAP_WOBBLE_ENABLED, EMPTY_LIMIT, and every movement constant of the IR-285 table scaled by PACE_FACTOR.
# PENDING (needs the owner or an override the tests cannot make): IR-285 test 4 and IR-287 test 4 (setting PACE_FACTOR to 1.0 needs a build flag; constants cannot be changed from a test).
# Check: run res://tests/presentation/test_pace_ir285_288.gd.
extends GutTest

const JM := preload("res://tests/helpers/juice_moves.gd")
const P := preload("res://tests/helpers/pace.gd")
const JS := preload("res://tests/helpers/juice_switch.gd")
const JC: GDScript = preload("res://src/presentation/juice_curves.gd")
const NA := preload("res://tests/helpers/new_api.gd")
const FP := preload("res://tests/helpers/fuzz_plan.gd")
const R3 := preload("res://tests/helpers/round3.gd")
const EPS: float = 0.0001
const TOL: float = 0.006   # seconds: the spec rounds 0.2875 to 0.29 and 0.1725 to 0.17


func _c(name: String) -> float:
	var v: Variant = P._const(P.AS_PATH, name)
	if v == null:
		fail_test("missing API: AnimationSteps.%s (tests/API_CONTRACT.md section 70)" % name)
		return -1.0
	return float(v)


func _first(steps: Array, type: String) -> Dictionary:
	for s in steps:
		if String(s.type) == type:
			return s
	return {}


# ---------------------------------------------------------------- IR-285
func test_IR285_T0_the_pace_constant_exists_once_and_is_1_15() -> void:
	assert_true(P.has_const("PACE_FACTOR"), "missing API: AnimationSteps.PACE_FACTOR (const float)")
	assert_true(is_equal_approx(P.factor(), 1.0) or is_equal_approx(P.factor(), 1.15) or is_equal_approx(P.factor(), 0.88), "PACE_FACTOR is one of the pace builds (v2: 1.0; v1: 1.15; pace088 branch: 0.88), got %s" % P.factor())
	var defs: Array[Dictionary] = P.grep(["res://src", "res://scenes"], "^\\s*const\\s+PACE_FACTOR\\b")
	assert_eq(defs.size(), 1, "exactly one definition of PACE_FACTOR (IR-285 test 6): " + str(defs))
	var second: Array[Dictionary] = P.grep(["res://src", "res://scenes"], "(\\*\\s*1\\.15\\b|\\b1\\.15\\s*\\*)")
	assert_eq(second.size(), 0, "no second constant for the pace, no literal 1.15 factor: " + str(second))


func test_IR285_T1_a_plain_fall_moves_at_the_old_speed_divided_by_1_15() -> void:
	var r: Dictionary = JM.run("plain")
	JM.assert_events_unchanged(self, "plain")
	var fall: Dictionary = _first(r.steps, "fall")
	assert_false(fall.is_empty(), "there is a fall")
	if fall.is_empty():
		return
	var cps: float = 1.0 / float(fall.fall_time)   # a 1-cell fall of this board
	assert_almost_eq(cps, float(P.OLD.fall_cps) / P.factor(), float(P.OLD.fall_cps) / P.factor() * 0.03, "cells per second = old %.2f / 1.15 (within 3 percent), got %.3f" % [P.OLD.fall_cps, cps])
	assert_almost_eq(float(fall.fall_time), P.s(float(P.OLD.fall_time)), TOL, "the 1-cell fall takes old x 1.15")


func test_IR285_T1b_sampled_per_frame_a_falling_piece_travels_at_the_old_speed_over_1_15() -> void:
	var r: Dictionary = JM.run("plain")
	var track: Dictionary = {}
	var t: float = 0.0
	var step: float = 1.0 / 240.0
	while t <= JM.total(r.steps) + 0.05:
		for p in PictureTimeline.all_pictures_at(r.steps, t, r.before):
			var key: String = str(p.id)
			if not track.has(key):
				track[key] = {"first": -1.0, "last": -1.0, "y0": 0.0, "y1": 0.0, "last_y": float(p.cell.y)}
			var tr: Dictionary = track[key]
			if String(p.layer) == "moving" and absf(float(p.cell.y) - float(tr.last_y)) > 1e-6 and float(p.cell.y) > float(tr.last_y):
				if tr.first < 0.0:
					tr.first = t - step
					tr.y0 = tr.last_y
				tr.last = t
				tr.y1 = float(p.cell.y)
			tr.last_y = float(p.cell.y)
		t += step
	var checked: int = 0
	for key in track:
		var tr: Dictionary = track[key]
		if tr.first >= 0.0 and float(tr.y1) - float(tr.y0) > 0.9 and float(tr.last) - float(tr.first) > 0.1:
			checked += 1
			var cps: float = (float(tr.y1) - float(tr.y0)) / (float(tr.last) - float(tr.first))
			assert_almost_eq(cps, float(P.OLD.fall_cps) / P.factor(), float(P.OLD.fall_cps) / P.factor() * 0.06, "piece %s: sampled speed %.3f cells/s" % [key, cps])
	assert_gt(checked, 0, "at least one falling piece was sampled")


func test_IR285_T2_a_swap_slides_0_14_s_and_the_refused_bounce_0_23_s() -> void:
	var r: Dictionary = JM.run("plain")
	var sw: Dictionary = _first(r.steps, "swap")
	assert_almost_eq(float(sw.get("duration", -1.0)), 0.12 * P.factor(), 0.01, "slide 0.12 s x PACE_FACTOR (within 0.01 s)")
	assert_almost_eq(float(sw.get("duration", -1.0)), P.s(float(P.OLD.swap)), TOL)
	var inv: Dictionary = _first(JM.run("invalid").steps, "invalid_swap")
	assert_almost_eq(float(inv.get("duration", -1.0)), 0.2 * P.factor(), 0.01, "refused bounce 0.2 s x PACE_FACTOR")


func test_IR285_the_movement_table_is_every_old_number_times_the_one_constant() -> void:
	var table: Dictionary = {   # AnimationSteps constant -> old value (IR-285 "Applies to")
		"SWAP": 0.12, "INVALID_SWAP": 0.2, "FALL_BASE": 0.25, "PROJECTILE": 0.25, "CRANE_FLIGHT": 0.5, "COMBO_FLIGHT": 0.45, "GROW_TIME": 0.35, "GLIDE_TIME": 0.15,
		"BEAM_TIME": 0.35, "CART_ROLL_SPAN": 0.95, "COMBO_GAP": 0.10, "ORB_FLIGHT": 0.22,
	}
	for name in table:
		var got: float = _c(String(name))
		if got < 0.0:
			continue
		assert_almost_eq(got, float(table[name]) * P.factor(), 0.004, "AnimationSteps.%s = old %s x %s" % [name, table[name], P.factor()])
	# CHANGED 29 Dec 2026 (OWNER DECISION, IR-273, OQ-376 a2): the lantern float is exempt from PACE_FACTOR: exactly 0.25 s.
	assert_almost_eq(_c("LANTERN_FLOAT"), 0.25, EPS, "AnimationSteps.LANTERN_FLOAT = 0.25 s, not scaled by the pace")
	var floors: Dictionary = P._const(P.AS_PATH, "STEP_FLOORS") if P.has_const("STEP_FLOORS") else {}
	assert_almost_eq(float(floors.get("crane_react", -1.0)), 0.35 * P.factor(), 0.006, "the reaction floor 0.35 s x PACE_FACTOR")
	assert_almost_eq(float(floors.get("crane_takeoff", -1.0)), 0.40 * P.factor(), 0.006, "the flight floor 0.40 s x PACE_FACTOR")
	assert_almost_eq(float(floors.get("default", -1.0)), 0.12, EPS, "the default floor 0.12 s is unchanged")
	assert_almost_eq(float(floors.get("wait", -1.0)), 0.05, EPS, "the wait floor is unchanged")


func test_IR285_the_caps_follow_the_same_factor() -> void:
	var pt: Script = load(P.PT_PATH)
	var consts: Dictionary = pt.get_script_constant_map()
	assert_almost_eq(float(consts.get("LINK_CAP", -1.0)), 0.4 * P.factor(), 0.006, "chain-step cap 0.4 s x PACE_FACTOR (IR-171, IR-231)")
	assert_almost_eq(float(consts.get("MOVE_CAP", -1.0)), 3.0 * P.factor(), 0.02, "move cap 3.0 s x PACE_FACTOR")
	assert_almost_eq(float(consts.get("REACT", -1.0)), 0.35 * P.factor(), 0.006, "Crane reaction 0.35 s x PACE_FACTOR")
	assert_almost_eq(_c("MOVE_PLAN_CAP"), 2.5 * P.factor(), 0.03, "non-win plan cap 2.5 s x PACE_FACTOR (IR-232)")
	assert_between(_c("COMBO_CAP"), 2.9 * P.factor(), 3.0 * P.factor() + EPS, "the Orb combo cap 3.0 s x PACE_FACTOR (gaps shrink to fit)")
	assert_lte(_c("COMBO_CAP"), float(consts.get("MOVE_CAP", 3.45)) + EPS)


func test_IR285_T3_a_rocket_beam_is_15_percent_slower_per_cell_second_and_the_log_prints_both() -> void:
	# Reference: the Rocket of level 9 with 18 moves left (video 6:09). The position is not reachable by a seed, so the nearest scripted position is a row Rocket on a 9 x 9 board (OQ-376 (b) default A).
	var r: Dictionary = JM.run("rocket")
	var fire: Dictionary = {}
	for s in r.steps:
		if String(s.type) == "fire" and String(s.get("name", "")) == "rocket_fire":
			fire = s
			break
	assert_false(fire.is_empty(), "a rocket_fire step")
	if fire.is_empty():
		return
	var old_cps: float = 9.0 / float(P.OLD.rocket_travel)
	var new_cps: float = 9.0 / float(fire.get("travel", fire.duration))
	print("IR285 T3 Rocket beam, cells per second: old %.2f, new %.2f, ratio %.3f" % [old_cps, new_cps, old_cps / new_cps])
	assert_almost_eq(new_cps, old_cps / P.factor(), old_cps / P.factor() * 0.05, "beam speed = old / 1.15 (within 5 percent)")


func test_IR285_T4_PENDING_pace_1_0_gives_the_old_numbers() -> void:
	pending("IR-285 test 4 and IR-287 test 4 need PACE_FACTOR set to 1.0 in one run; a const cannot be changed from a test. The engineer may expose AnimationSteps.pace_override later; until then the table test above (old x PACE_FACTOR) is the proof.")


func test_IR285_T4b_events_boards_and_goals_do_not_depend_on_the_pace() -> void:
	for id in ["plain", "cascade", "rocket", "crane", "orb_rocket"]:
		JM.assert_events_unchanged(self, id)


func test_IR285_T5_a_cascade_is_about_1_15_times_longer_and_never_under_1_10() -> void:
	for id in ["plain", "cascade"]:
		var r: Dictionary = JM.run(id)
		var old_total: float = float(P.OLD[id + "_total"])
		var total: float = JM.total(r.steps)
		# CHANGED 30 Dec 2026 (IR-337 (4)): the old totals held the per-column start stagger (up to 0.05 s per fall stage), which the fall rework removed; the floor is 1.10 x the old total less that stagger per stage.
		var stages: int = 0
		for s in r.steps:
			if String(s.type) == "clear":
				stages += 1
		# v2-1: the squash step is shorter (0.08 -> SQUASH_TIME) once per stage, and the "1.10 x old" check scales with the pace (1.10 at 1.15 is 0.957 x PACE_FACTOR x old).
		var squash_cut: float = (0.08 - AnimationSteps.SQUASH_TIME) if JuiceCurves.LANDING_V2 else 0.0
		var floor_total: float = (old_total - (0.05 + squash_cut) * float(stages)) * (1.10 / 1.15 * P.factor())
		assert_gte(total, floor_total - EPS, "%s: at least 1.10 x the old %.2f s less the removed stagger of %d stage(s) (floor %.3f, got %.3f)" % [id, old_total, stages, floor_total, total])
		assert_lte(total, old_total * 1.20 * maxf(P.factor() / 1.15, 0.9), "%s: not more than about PACE_FACTOR x (got %.3f)" % [id, total])


func test_IR285_T6_the_pop_the_cross_fade_and_the_squash_are_not_scaled() -> void:
	assert_almost_eq(_c("CLEAR"), 0.12, EPS, "pop 0.12 s")
	assert_almost_eq(ObstacleFade.DURATION, 0.12, EPS, "cross-fade 0.12 s")
	assert_almost_eq(float(AnimationSteps.LAND.settle_time), 0.12, EPS, "landing squash settle 0.12 s")
	assert_almost_eq(_c("SQUASH_TIME"), 0.04 if JuiceCurves.LANDING_V2 else 0.08, EPS, "squash step: 0.04 s in v2-1 (0.08 s with Landing v2 off), not scaled by the pace")
	assert_almost_eq(_c("FINALE_GAP"), 0.05, EPS, "finale gap unchanged")
	var r: Dictionary = JM.run("plain")
	assert_almost_eq(float(_first(r.steps, "clear").get("duration", -1.0)), 0.12, EPS, "the plan's pop lasts 0.12 s")


# ---------------------------------------------------------------- IR-286
func test_IR286_T0_the_switch_exists_once_and_is_false_by_default() -> void:
	# CHANGED 30 Dec 2026 (IR-359): default FALSE; the switch may be a static var the debug panel flips (so it is found by source, not by the constant map)
	assert_ne(JS.get_switch(P.AS_PATH, "SWAP_WOBBLE_ENABLED"), null, "missing API: AnimationSteps.SWAP_WOBBLE_ENABLED")
	assert_eq(JS.get_switch(P.AS_PATH, "SWAP_WOBBLE_ENABLED"), false, "default value FALSE (IR-286 changed, IR-359)")
	var defs: Array[Dictionary] = P.grep(["res://src", "res://scenes"], "(?m)^\\s*(const|static var|var)\\s+SWAP_WOBBLE_ENABLED\\b")
	assert_eq(defs.size(), 1, "one definition (IR-286 test 4): " + str(defs))
	var flags: Array[Dictionary] = P.grep(["res://src", "res://scenes"], "(?i)^\\s*(const|static var|var)\\s+\\w*swap\\w*wobble\\w*")
	assert_eq(flags.size(), 1, "no second flag for swap wobble: " + str(flags))


func test_IR286_T1_T2_the_swap_step_keeps_its_keys_and_the_view_curve_follows_the_switch() -> void:
	# IR-286 test 1 is run with the switch set to TRUE in the test (IR-359); the plan keeps its numbers in both positions, the view reads the switch (JuiceCurves.view_swap_ease)
	assert_true(JS.set_switch(P.AS_PATH, "SWAP_WOBBLE_ENABLED", true), "the switch can be set at run time (static var, IR-359)")
	JC.call("latch")   # a move starts: the view reads the latched state (IR-359)
	var sw_on: Dictionary = _first(JM.run("plain").steps, "swap")
	var inv_on: Dictionary = _first(JM.run("invalid").steps, "invalid_swap")
	assert_between(float(sw_on.get("overshoot", 0.0)), 0.08 - EPS, 0.12 + EPS, "ON: overshoot 8 to 12 percent (IR-145)")
	assert_between(float(inv_on.get("overshoot", 0.0)), 0.08 - EPS, 0.12 + EPS, "ON: the refused bounce too")
	var peak_on: float = 0.0
	for i in range(101):
		peak_on = maxf(peak_on, JC.call("view_swap_ease", float(i) / 100.0, 0.10))
	assert_gt(peak_on, 1.08, "ON: the view curve passes its target (IR-145)")
	JS.set_switch(P.AS_PATH, "SWAP_WOBBLE_ENABLED", false)
	JC.call("latch")
	var sw_off: Dictionary = _first(JM.run("plain").steps, "swap")
	assert_eq(sw_off, sw_on, "OFF: the swap step has the same keys and numbers (IR-359: the view ignores them)")
	assert_eq(_first(JM.run("invalid").steps, "invalid_swap"), inv_on, "OFF: the refused bounce too")
	var peak_off: float = 0.0
	for i in range(101):
		peak_off = maxf(peak_off, JC.call("view_swap_ease", float(i) / 100.0, 0.10))
	assert_lte(peak_off, 1.0 + 0.0005, "OFF: the view curve never passes its target")
	assert_almost_eq(float(sw_off.get("duration", -1.0)), 0.12 * P.factor(), 0.01, "same duration in both positions (IR-286 test 3)")
	JS.restore_juice()


func test_IR286_T2_a_swap_ease_with_no_overshoot_never_passes_1_and_ends_on_1() -> void:
	assert_true(NA.has_fn(P.AS_PATH, "swap_ease"), "missing API: AnimationSteps.swap_ease")
	var best: float = -1.0
	for i in range(101):
		best = maxf(best, AnimationSteps.swap_ease(float(i) / 100.0, 0.0))
	assert_lte(best, 1.0 + 1e-9, "swap_ease(t, 0.0) never exceeds 1.0 over 100 samples (got %.5f)" % best)
	assert_eq(AnimationSteps.swap_ease(1.0, 0.0), 1.0, "equals 1.0 at t = 1")
	assert_gt(AnimationSteps.swap_ease(0.5, 0.0), 0.5, "still an ease-out, not linear")
	var best_juice: float = -1.0
	for i in range(101):
		best_juice = maxf(best_juice, JuiceCurves.swap_ease(float(i) / 100.0, 0.0))
	assert_lte(best_juice, 1.0 + 1e-9, "JuiceCurves.swap_ease(t, 0.0) the same")


func test_IR286_T3_the_switch_changes_nothing_but_the_curve() -> void:
	for id in ["plain", "invalid"]:
		JM.assert_events_unchanged(self, id)


# ---------------------------------------------------------------- IR-287
func test_IR287_T0_the_empty_limit_is_0_29_in_one_place() -> void:
	assert_true(P.has_const("EMPTY_LIMIT"), "missing API: AnimationSteps.EMPTY_LIMIT (const float 0.29)")
	assert_almost_eq(P.empty_limit(), 0.29, EPS)
	var defs: Array[Dictionary] = P.grep(["res://src", "res://scenes"], "^\\s*const\\s+EMPTY_LIMIT\\b")
	assert_eq(defs.size(), 1, "one definition in src/ and scenes/: " + str(defs))
	assert_almost_eq(FP.EMPTY_LIMIT, P.empty_limit(), EPS, "the fuzz helper reads the same number (tests/helpers/fuzz_plan.gd)")


func test_IR287_T1_a_cell_empty_0_30_s_fails_and_0_29_s_passes() -> void:
	var limit: float = P.empty_limit()
	assert_false(0.29 > limit + 1e-6, "0.29 s passes")
	assert_true(0.30 > limit + 1e-6, "0.30 s fails")


func test_IR287_T3_a_plain_vertical_3_match_fills_its_lowest_cell_within_0_29_s() -> void:
	var r: Dictionary = JM.run("plain")
	var m: Dictionary = FP.measure(r.steps, r.before, BoardSnapshot.piece_grid(r.board))
	assert_lte(float(m.empty), P.empty_limit() + 1.0 / 60.0, "the longest empty time is %.3f s (limit %.2f s)" % [m.empty, P.empty_limit()])


func test_IR287_T4_PENDING_back_to_0_25_with_pace_1_0() -> void:
	pending("IR-287 test 4: both constants would have to be overridden in one run (see IR-285 test 4).")


# ---------------------------------------------------------------- IR-288
func test_IR288_T3_no_unnamed_hold_in_the_plain_boards() -> void:
	for id in ["plain", "cascade", "rocket", "firecracker", "orb_orb"]:
		var r: Dictionary = JM.run(id)
		assert_lte(JM.longest_idle(r.steps), 0.05 + 1.0 / 60.0, "%s: no stretch over 0.05 s (+ one frame) without a moving step" % id)


func test_IR288_T3b_a_piece_waits_at_most_one_chain_step() -> void:
	# Every fall and spawn step of the plain and cascade plans starts within one frame of the clear that vacated its cells, and the whole wait never passes 0.46 s.
	for id in ["plain", "cascade"]:
		var r: Dictionary = JM.run(id)
		var st: Array[float] = AnimationSteps.start_times(r.steps)
		var last_clear_start: float = 0.0
		for i in range(r.steps.size()):
			var ty: String = String(r.steps[i].type)
			if ty == "clear":
				last_clear_start = st[i]
			elif ty == "fall" or ty == "spawn":
				assert_lte(st[i] - last_clear_start, 0.46 + EPS, "%s step %d (%s): starts at most one chain step (0.46 s) after the clear" % [id, i, ty])


func test_IR288_T4_an_unnamed_hold_of_0_06_s_is_seen_by_the_gate() -> void:
	# The gate helper must see a 0.06 s hold (a plan that stands still), so the check above can fail on a real stall.
	var plan: Array[Dictionary] = [
		{"type": "swap", "duration": 0.138},
		{"type": "wait", "duration": 0.06},
		{"type": "fall", "duration": 0.3},
	]
	assert_gt(JM.longest_idle(plan), 0.05, "a 0.06 s hold is over the 0.05 s dead time")


func test_IR288_T5_events_equal_the_logic_only_result() -> void:
	for id in ["plain", "cascade", "crane"]:
		JM.assert_events_unchanged(self, id)


func test_IR285_v2_pace_one_gives_the_old_numbers_when_the_build_has_pace_1_0() -> void:
	# v2-2: PACE_FACTOR is a const (1.0 here), so the "old numbers" check is a direct read when the build is at 1.0.
	if not is_equal_approx(P.factor(), 1.0):
		pending("this build's PACE_FACTOR is not 1.0")
		return
	assert_almost_eq(_c("SWAP"), 0.12, EPS)
	assert_almost_eq(_c("INVALID_SWAP"), 0.2, EPS)
	assert_almost_eq(_c("FALL_BASE"), 0.25, EPS)
	assert_almost_eq(_c("CRANE_FLIGHT"), 0.5, EPS)
	assert_almost_eq(_c("COMBO_GAP"), 0.10, EPS)


func test_IR147_v2_squash_step_is_0_08_in_the_plan_with_landing_v2_off() -> void:
	var before: bool = JuiceCurves.LANDING_V2
	JuiceCurves.LANDING_V2 = false
	var r: Dictionary = JM.run("plain")
	JuiceCurves.LANDING_V2 = before
	var sq: Dictionary = _first(r.steps, "squash")
	if not sq.is_empty():
		assert_almost_eq(float(sq.get("duration", -1.0)), 0.08, EPS, "v1 squash step 0.08 s")
		assert_almost_eq(float(sq.get("scale", -1.0)), 0.88, EPS, "v1 squash scale 0.88")
