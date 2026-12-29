# GUT tests for IR-145 (playtest round 3 note G, round 4 number): a swap slides in 0.12 s with an ease-out-back overshoot of about 10%.
# Presentation only. The curve is tested on SAMPLED VALUES, not only on durations (IR-148). NEW API (tests/API_CONTRACT.md section 42.7):
#   the "swap" step holds "ease": "back", "overshoot": 0.08..0.12, "duration" 0.12; the "invalid_swap" step (0.2 s) holds the same "ease" and "overshoot"
#   AnimationSteps.swap_ease(t: float, overshoot: float = 0.10) -> float   share of the distance covered at share t of the slide:
#       0 at t = 0, exactly 1 at t = 1 (and for t > 1), at most 1 + overshoot, with a maximum above 1.0 inside; t < 0 gives 0.
# Check: run the GUT suite on res://tests/presentation.
extends GutTest

const JM := preload("res://tests/helpers/juice_moves.gd")
const NA := preload("res://tests/helpers/new_api.gd")
const P := preload("res://tests/helpers/pace.gd")   # CHANGED 28 Dec 2026 (IR-285): movement times are read x PACE_FACTOR
const R3 := preload("res://tests/helpers/round3.gd")
const EPS: float = 0.0005


func _ease(t: float, overshoot: float = 0.10) -> float:
	var v: Variant = NA.call_static(self, R3.AS_PATH, "swap_ease", [t, overshoot])
	return float(v) if v != null else -999.0


func _max_over_100(overshoot: float) -> float:
	var best: float = -999.0
	for i in range(101):
		best = maxf(best, _ease(float(i) / 100.0, overshoot))
	return best


func test_IR145_the_swap_step_names_the_back_curve_and_lasts_0_12_s() -> void:
	var r: Dictionary = JM.run("plain")
	var swaps: Array = JM.of_type(r.steps, "swap")
	assert_eq(swaps.size(), 1)
	if swaps.is_empty():
		return
	var s: Dictionary = swaps[0]
	assert_eq(s.get("ease", ""), "back" if P.wobble_on() else s.get("ease", ""), "ease-out-back (wobble on)")
	if P.wobble_on():   # IR-286: with SWAP_WOBBLE_ENABLED false the step has no overshoot (tested in test_pace_ir285_288.gd)
		assert_between(float(s.get("overshoot", 0.0)), 0.08 - EPS, 0.12 + EPS, "overshoot 8 to 12%")
	assert_almost_eq(float(s.duration), P.s(0.12), 0.004, "0.12 s x PACE_FACTOR = 0.14 s (IR-285; the GDD cap 0.15 s still holds)")


func test_IR145_swap_ease_starts_at_0_and_ends_exactly_on_1() -> void:
	if not R3.need(self, "swap_ease"):
		return
	assert_almost_eq(_ease(0.0), 0.0, EPS)
	assert_eq(_ease(1.0), 1.0, "settles exactly on the destination")
	assert_eq(_ease(1.5), 1.0, "and stays there")
	assert_almost_eq(_ease(-0.5), 0.0, EPS)


func test_IR145_the_curve_passes_its_destination_by_8_to_12_percent() -> void:
	if not R3.need(self, "swap_ease"):
		return
	var peak: float = _max_over_100(0.10)
	assert_between(peak, 1.08, 1.12, "the largest of 100 samples (a linear or sine ease-out never exceeds 1.0)")
	assert_lt(_ease(0.95), peak - 0.001, "after the peak it settles back")
	assert_gte(_ease(0.95), 1.0 - EPS, "but never goes under the destination again")


func test_IR145_it_is_an_ease_out_not_a_linear_slide() -> void:
	if not R3.need(self, "swap_ease"):
		return
	assert_gt(_ease(0.25), 0.25 + 0.2, "most of the distance is covered early")
	var rising: bool = true
	var prev: float = 0.0
	for i in range(1, 31):
		var v: float = _ease(float(i) / 100.0)
		if v < prev - EPS:
			rising = false
		prev = v
	assert_true(rising, "it rises without a dip to the peak (first 30% of the time)")


func test_IR145_the_overshoot_argument_sets_the_peak() -> void:
	if not R3.need(self, "swap_ease"):
		return
	for o in [0.08, 0.12]:
		assert_between(_max_over_100(o), 1.0 + o - 0.02, 1.0 + o + 0.005, "overshoot %s" % o)
	assert_lte(_max_over_100(0.0), 1.0 + EPS, "no overshoot asked, none given")


func test_IR145_an_invalid_swap_bounces_back_in_0_2_s_with_the_same_ease() -> void:
	var r: Dictionary = JM.run("invalid")
	var inv: Array = JM.of_type(r.steps, "invalid_swap")
	assert_eq(inv.size(), 1)
	if inv.is_empty():
		return
	assert_almost_eq(float(inv[0].duration), P.s(0.2), 0.004, "0.2 s x PACE_FACTOR = 0.23 s (IR-285)")
	assert_eq(inv[0].get("ease", ""), "back" if P.wobble_on() else inv[0].get("ease", ""), "its return uses the same curve")
	if P.wobble_on():
		assert_between(float(inv[0].get("overshoot", 0.0)), 0.08 - EPS, 0.12 + EPS)


func test_IR145_a_plain_three_match_swap_is_still_at_most_1_s_and_the_events_are_unchanged() -> void:
	JM.assert_events_unchanged(self, "plain")
	assert_lte(JM.total(JM.run("plain").steps), 1.0 + EPS)
