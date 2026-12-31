# GUT tests for the visuals-v2 experiments: v2-3 cosmetic plan keys (tilt_deg on special_bounce, impact_scale / crouch_scale on crane_react, switch COSMETIC_KEYS_ENABLED)
# and v2-4 early input (AnimationSteps.input_open_time(), switch INPUT_EARLY_ENABLED; the IR-176 moving-tile guard stays). v2-1 and v2-2 numbers are tested in
# test_land_bounce_ir147, test_juice_switches_ir359 and test_pace_ir285_288. Pure logic. Check: run with -gselect=test_v2_experiments.
extends GutTest

const JM := preload("res://tests/helpers/juice_moves.gd")
const R3 := preload("res://tests/helpers/round3.gd")

var _cos: bool = true
var _early: bool = true


func before_each() -> void:
	_cos = AnimationSteps.COSMETIC_KEYS_ENABLED
	_early = AnimationSteps.INPUT_EARLY_ENABLED


func after_each() -> void:
	AnimationSteps.COSMETIC_KEYS_ENABLED = _cos
	AnimationSteps.INPUT_EARLY_ENABLED = _early
	JuiceCurves.latch_cosmetic()


func _bounce(source: Vector2i, cell: Vector2i) -> Dictionary:
	var steps: Array[Dictionary] = [{"type": "fire", "name": "rocket_fire", "cell": source, "duration": 0.2}]
	return AnimationSteps._bounce_step(steps, cell, "rocket_row", 0, 0.1, -1)


# ---------------------------------------------------------------- v2-3 cosmetic keys
func test_V2_3_tilt_is_15_degrees_signed_by_direction_away_from_the_blast() -> void:
	assert_almost_eq(float(_bounce(Vector2i(4, 4), Vector2i(5, 4)).tilt_deg), 15.0, 0.0001, "touched cell right of the source: +15")
	assert_almost_eq(float(_bounce(Vector2i(4, 4), Vector2i(3, 4)).tilt_deg), -15.0, 0.0001, "left: -15")
	assert_almost_eq(float(_bounce(Vector2i(4, 4), Vector2i(4, 5)).tilt_deg), 15.0, 0.0001, "below: +15")
	assert_almost_eq(float(_bounce(Vector2i(4, 4), Vector2i(4, 3)).tilt_deg), -15.0, 0.0001, "above: -15")
	assert_almost_eq(AnimationSteps.TILT_DEG, 15.0, 0.0001)


func test_V2_3_every_special_bounce_in_real_plans_carries_a_tilt_of_15_degrees() -> void:
	var seen: int = 0
	var plans: Array = [
		R3.check_events(self, R3.builder({"R-": [[2, 4]], "RC": [[6, 4]]}), R3.tap_move(Vector2i(2, 4)), "rocket over a crane"),
		R3.check_events(self, R3.builder({"R-": [[7, 4]], "RC": [[3, 4]]}), R3.tap_move(Vector2i(7, 4)), "rocket from the right"),
		R3.check_events(self, R3.builder({"R|": [[4, 2]], "RC": [[4, 6]]}), R3.tap_move(Vector2i(4, 2)), "column rocket"),
	]
	for p in plans:
		for s in JM.of_type(p.steps, "special_bounce"):
			seen += 1
			assert_true(s.has("tilt_deg"), "special_bounce has tilt_deg")
			assert_almost_eq(absf(float(s.tilt_deg)), 15.0, 0.0001)
			var d: Vector2 = s.dir
			if d.x != 0.0:
				assert_eq(signf(float(s.tilt_deg)), signf(d.x), "signed by the blast direction")
			else:
				assert_eq(signf(float(s.tilt_deg)), -signf(d.y) if d.y < 0.0 else 1.0, "vertical: up is negative, down positive")
	assert_gt(seen, 0, "the scripted boards produce at least one special_bounce")


func test_V2_3_crane_react_carries_impact_and_crouch_scale() -> void:
	var seen: int = 0
	for id in ["crane_crane", "orb_crane", "crane"]:
		for s in JM.of_type(JM.run(id).steps, "crane_react"):
			seen += 1
			assert_eq(s.get("impact_scale"), [1.10, 0.90], "%s: impact scale" % id)
			assert_eq(s.get("crouch_scale"), [1.05, 0.94], "%s: crouch scale" % id)
			assert_eq(s.get("flap_scale"), [1.0, 1.25, 1.0], "the flap keys are unchanged")
			assert_eq(s.get("hit_texture"), "crane_fly_hit")
	assert_gt(seen, 0, "at least one crane_react in the scripted boards")


func test_V2_3_the_plan_is_the_same_with_the_switch_on_or_off_and_the_view_reads_the_switch() -> void:
	AnimationSteps.COSMETIC_KEYS_ENABLED = true
	var on: Dictionary = JM.run("crane_crane")
	AnimationSteps.COSMETIC_KEYS_ENABLED = false
	var off: Dictionary = JM.run("crane_crane")
	assert_eq(off.steps, on.steps, "the plan always carries the keys; only the view reads the switch")
	JuiceCurves._latched_cosmetic = -1
	assert_false(JuiceCurves.cosmetic_keys_on(), "OFF: the view does not draw tilt / crouch (v1 look)")
	AnimationSteps.COSMETIC_KEYS_ENABLED = true
	assert_true(JuiceCurves.cosmetic_keys_on())
	JuiceCurves.latch_cosmetic()
	AnimationSteps.COSMETIC_KEYS_ENABLED = false
	assert_true(JuiceCurves.cosmetic_keys_on(), "a tick during a move changes the next move only (latched)")
	JuiceCurves.latch_cosmetic()
	assert_false(JuiceCurves.cosmetic_keys_on())


# ---------------------------------------------------------------- v2-4 early input
func test_V2_4_effect_only_tail_does_not_hold_input_but_still_plays() -> void:
	var steps: Array[Dictionary] = [{"type": "swap", "duration": 0.12}, {"type": "fall", "duration": 0.3}, {"type": "squash", "duration": 0.3, "cells": []}]
	AnimationSteps.INPUT_EARLY_ENABLED = true
	assert_almost_eq(AnimationSteps.input_open_time(steps), 0.42, 0.0001, "input opens when the pieces have landed")
	assert_almost_eq(AnimationSteps.still_time(steps), 0.72, 0.0001, "the whole plan still plays to its end")
	for t in ["spark", "ally_free"]:
		var s2: Array[Dictionary] = [{"type": "fall", "duration": 0.3}, {"type": t, "duration": 0.5}]
		assert_almost_eq(AnimationSteps.input_open_time(s2), 0.3, 0.0001, "%s never holds input" % t)


func test_V2_4_a_move_with_an_outcome_step_keeps_its_whole_plan() -> void:
	var steps: Array[Dictionary] = [{"type": "fall", "duration": 0.3}, {"type": "squash", "duration": 0.3, "cells": []}, {"type": "outcome", "name": "level_won", "duration": 0.0}]
	AnimationSteps.INPUT_EARLY_ENABLED = true
	assert_almost_eq(AnimationSteps.input_open_time(steps), AnimationSteps.still_time(steps), 0.0001, "win or loss: input_open_time == still_time")
	assert_almost_eq(AnimationSteps.input_open_time(steps), 0.6, 0.0001)


func test_V2_4_a_converted_specials_growth_still_holds_input() -> void:
	var steps: Array[Dictionary] = [{"type": "clear", "duration": 0.12}, {"type": "pop_in", "duration": 0.35, "cells": []}, {"type": "squash", "duration": 0.5, "cells": []}]
	AnimationSteps.INPUT_EARLY_ENABLED = true
	assert_almost_eq(AnimationSteps.input_open_time(steps), 0.47, 0.0001, "the growing special holds input until it has grown")
	var r: Dictionary = JM.run("plain")
	assert_lte(AnimationSteps.input_open_time(r.steps), AnimationSteps.still_time(r.steps) + 0.0001, "never later than still_time")


func test_V2_4_debris_and_the_cart_roll_never_hold_input_either_way() -> void:
	var steps: Array[Dictionary] = [{"type": "fall", "duration": 0.3}, {"type": "debris", "duration": 1.0}, {"type": "cart_roll_off", "duration": 1.0}]
	for flag in [true, false]:
		AnimationSteps.INPUT_EARLY_ENABLED = flag
		assert_almost_eq(AnimationSteps.input_open_time(steps), 0.3, 0.0001, "IR-133 / IR-243 hold regardless of the switch")


func test_V2_4_with_the_switch_off_input_opens_at_still_time_v1() -> void:
	AnimationSteps.INPUT_EARLY_ENABLED = false
	var steps: Array[Dictionary] = [{"type": "fall", "duration": 0.3}, {"type": "squash", "duration": 0.5, "cells": []}]
	assert_almost_eq(AnimationSteps.input_open_time(steps), AnimationSteps.still_time(steps), 0.0001)
	assert_almost_eq(AnimationSteps.input_open_time(steps), 0.8, 0.0001)


func test_V2_4_the_queue_uses_input_open_time_and_keeps_the_moving_tile_guard() -> void:
	var q: String = FileAccess.get_file_as_string("res://src/presentation/animation_queue.gd")
	assert_true(q.contains("AnimationSteps.input_open_time("), "the queue reads input_open_time")
	assert_true(FileAccess.get_file_as_string("res://scenes/greybox/greybox_board_view.gd").contains("IR-176"), "the IR-176 guard text is still in the view")
