# CHANGED 24 Dec 2026 (round 10 item 1, IR-187): the pieces of a match that MAKES a special glide into its cell over 0.15 s instead of popping (clear steps with "glide_to" are skipped below; see test_special_grow_ir187.gd). Plain matches keep this rule.
# GUT tests for IR-146 (playtest round 3, note G): a matched piece dips to about 92% for the first quarter of the pop, grows to 120%
# (the GDD number) and shrinks to nothing, the whole pop at most 0.12 s. Presentation only. Tested on SAMPLED VALUES (IR-148).
# NEW API (tests/API_CONTRACT.md section 42.8):
#   every "clear" step (a match's or a special's clear; not one with "skip_pop") holds "scale_keys": [[0.0, 1.0], [0.25, 0.92], [0.60, 1.20], [1.0, 0.0]]
#   (pairs of [share of the pop time, scale]) and "duration" <= 0.12
#   AnimationSteps.pop_scale(share: float) -> float          the scale at that share of the pop (0 -> 1.0, 0.25 -> 0.92, 0.60 -> 1.20, 1 -> 0.0)
#   AnimationSteps.pop_scale_from(start_scale: float, share: float) -> float    the same pop begun from a scale the piece already has (a landing
#       bounce cut short, IR-147): 0 -> start_scale, never above max(1.20, start_scale), 1 -> 0.0
# Check: run the GUT suite on res://tests/presentation.
extends GutTest

const JM := preload("res://tests/helpers/juice_moves.gd")
const NA := preload("res://tests/helpers/new_api.gd")
const R3 := preload("res://tests/helpers/round3.gd")
const EPS: float = 0.0005
const KEYS: Array = [[0.0, 1.0], [0.25, 0.92], [0.60, 1.20], [1.0, 0.0]]


func _pop(share: float) -> float:
	var v: Variant = NA.call_static(self, R3.AS_PATH, "pop_scale", [share])
	return float(v) if v != null else -999.0


func _from(start: float, share: float) -> float:
	var v: Variant = NA.call_static(self, R3.AS_PATH, "pop_scale_from", [start, share])
	return float(v) if v != null else -999.0


func _keys_ok(keys: Array, label: String) -> void:
	assert_eq(keys.size(), KEYS.size(), "%s: four keys" % label)
	if keys.size() != KEYS.size():
		return
	for i in range(KEYS.size()):
		assert_almost_eq(float(keys[i][0]), float(KEYS[i][0]), EPS, "%s key %d share" % [label, i])
		assert_almost_eq(float(keys[i][1]), float(KEYS[i][1]), EPS, "%s key %d scale" % [label, i])


func test_IR146_a_three_match_clear_holds_the_keys_and_lasts_at_most_0_12_s() -> void:
	var r: Dictionary = JM.run("plain")
	var clears: Array = JM.of_type(r.steps, "clear")
	assert_false(clears.is_empty())
	for c in clears:
		_keys_ok(c.get("scale_keys", []), "plain clear")
		assert_lte(float(c.duration), 0.12 + EPS)


func test_IR146_the_pop_dips_before_it_grows_peaks_at_120_and_ends_at_nothing() -> void:
	if not R3.need(self, "pop_scale"):
		return
	assert_almost_eq(_pop(0.0), 1.0, EPS, "starts at normal size")
	var dip: float = _pop(0.25)
	assert_lt(dip, 1.0, "anticipation: below 1.0 at a quarter of the pop")
	assert_gte(dip, 0.88, "but not below 0.88")
	assert_almost_eq(dip, 0.92, 0.01)
	var best: float = -999.0
	for i in range(101):
		best = maxf(best, _pop(float(i) / 100.0))
	assert_almost_eq(best, 1.20, 0.01, "the largest of 100 samples is 120% (the GDD number)")
	assert_almost_eq(_pop(1.0), 0.0, EPS, "gone at the end")
	assert_gt(_pop(0.45), 1.0, "growing between the dip and the peak")
	assert_lt(_pop(0.85), _pop(0.60), "shrinking after the peak")


func test_IR146_a_pop_never_dips_below_the_anticipation_before_the_peak() -> void:
	if not R3.need(self, "pop_scale"):
		return
	var lowest: float = 999.0
	for i in range(0, 61):
		lowest = minf(lowest, _pop(float(i) / 100.0))
	assert_gte(lowest, 0.88, "no deeper than 88% on the way to the peak")


func test_IR146_every_clear_of_a_special_and_of_a_cascade_uses_the_same_keys() -> void:
	for id in ["cascade", "rocket", "firecracker", "orb_rocket"]:
		var r: Dictionary = JM.run(id)
		var seen: int = 0
		for c in JM.of_type(r.steps, "clear"):
			if bool(c.get("skip_pop", false)) or c.has("glide_to"):   # CHANGED 24 Dec 2026 (IR-187): the pieces of a special-making match glide instead of popping
				continue
			seen += 1
			_keys_ok(c.get("scale_keys", []), "%s clear" % id)
			assert_lte(float(c.duration), 0.12 + EPS, "%s: a pop is at most 0.12 s" % id)
		assert_gt(seen, 0, "%s has clears" % id)


func test_IR146_a_cascade_adds_0_25_to_0_40_s() -> void:
	var extra: float = JM.total(JM.run("cascade").steps) - JM.total(JM.run("plain").steps)
	assert_between(extra, 0.25 * AnimationSteps.PACE_FACTOR - EPS, 0.40 * AnimationSteps.PACE_FACTOR + EPS, "IR-130 x PACE_FACTOR (IR-285): a cascade step adds 0.25 to 0.40 s (CHANGED 26 Dec 2026, OQ-310)")
	JM.assert_events_unchanged(self, "cascade")


func test_IR146_a_piece_cleared_in_its_landing_bounce_pops_from_its_current_scale() -> void:
	if not R3.need(self, "pop_scale"):
		return
	assert_almost_eq(_from(0.90, 0.0), 0.90, EPS, "begins at the scale it has")
	assert_almost_eq(_from(1.06, 0.0), 1.06, EPS)
	var best: float = -999.0
	for i in range(101):
		best = maxf(best, _from(0.90, float(i) / 100.0))
	assert_lte(best, 1.20 + 0.01, "no jump above 120%")
	assert_almost_eq(_from(0.90, 1.0), 0.0, EPS, "and it still ends at nothing")
