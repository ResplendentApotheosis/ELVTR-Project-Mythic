# GUT tests for IR-148 (playtest round 3 note G, extended in round 4): bounce is a presentation layer. The ease-out-back swap, the pop anticipation, the
# landing motion, the spawn growth, the hops, the Crane reactions and the Crane landing thuds add no time to any plan, change no event, can be stripped,
# and the board view uses the plan's curves. NEW API (tests/API_CONTRACT.md section 42.10):
#   AnimationSteps.without_bounce(steps: Array[Dictionary]) -> Array[Dictionary]
#       the same plan with "ease" (swap, invalid_swap), "scale_ease" (spawn), "overshoot", "scale_keys", "land", the spawn growth fields (scale_from, scale_to, scale_ease, grow_time) and the
#       "special_bounce", "crane_react" and "crane_thud" STEPS removed; every other field and every start time stays (a fall's "ease" goes back to "in";
#       "crane_knock" steps become the old "wait" steps)
#   AnimationSteps.tween_curve(name: String) -> Dictionary {"trans": Tween.TransitionType, "ease": Tween.EaseType}
#       "back" -> TRANS_BACK + EASE_OUT, "in" -> TRANS_QUAD + EASE_IN, "quad_in" -> TRANS_QUAD + EASE_IN, "bounce" -> TRANS_BOUNCE + EASE_OUT,
#       "elastic" -> TRANS_ELASTIC + EASE_OUT
#   scenes/greybox/greybox_board_view.gd: _slide and _drop read the plan's ease through AnimationSteps.tween_curve (no hard-coded curve); the thud uses "back" (CHANGED 22 Dec 2026, IR-152 / IR-166: was "elastic")
# Check: run the GUT suite on res://tests/presentation.
extends GutTest

const JM := preload("res://tests/helpers/juice_moves.gd")
const NA := preload("res://tests/helpers/new_api.gd")
const R3 := preload("res://tests/helpers/round3.gd")
const EPS: float = 0.0005
const VIEW: String = "res://scenes/greybox/greybox_board_view.gd"
const IDS: Array[String] = ["plain", "cascade", "invalid", "rocket", "firecracker", "crane", "orb_rocket", "orb_firecracker", "orb_crane", "orb_orb", "crane_crane"]


func _stripped(steps: Array) -> Array:
	var v: Variant = NA.call_static(self, R3.AS_PATH, "without_bounce", [steps])
	return v if v is Array else []


func test_IR148_every_timing_table_plan_ends_at_the_same_time_with_and_without_bounce() -> void:
	for id in IDS:
		var r: Dictionary = JM.run(id)
		var plain: Array = _stripped(r.steps)
		if plain.is_empty():
			return
		assert_almost_eq(JM.total(r.steps), JM.total(plain), EPS, "%s: bounce adds no time" % id)
		var removed: int = R3.without_types(r.steps, ["special_bounce", "crane_react", "crane_thud"]).size()
		assert_eq(plain.size(), removed, "%s: only hops, Crane reactions and thuds are removed; every other step stays" % id)


func test_IR148_the_caps_of_ir128_and_ir130_hold_with_bounce_on() -> void:
	for id in IDS:
		var r: Dictionary = JM.run(id)
		var total: float = JM.total(r.steps)
		if id == "plain":
			assert_lte(total, 1.0 + EPS, "plain 3-match at most 1.0 s")
		elif id == "cascade":
			assert_lte(total, 1.5 + EPS, "cascade at most 1.5 s")
		elif id.begins_with("orb") or id.contains("crane") or id == "rocket" or id == "firecracker":
			assert_lte(total, 3.0 * AnimationSteps.PACE_FACTOR + EPS, "%s: combo at most 3.0 s x1.15 = 3.45 s (IR-171 / IR-285)" % id)
		for s in JM.of_type(r.steps, "swap"):
			assert_lte(float(s.duration), 0.15 + EPS, "%s: swap at most 0.15 s (0.12 s since IR-145 round 4)" % id)
		for s in JM.of_type(r.steps, "clear"):
			assert_lte(float(s.duration), 0.12 + EPS, "%s: pop at most 0.12 s" % id)
		for s in JM.of_type(r.steps, "invalid_swap"):
			assert_almost_eq(float(s.duration), 0.2 * AnimationSteps.PACE_FACTOR, EPS, "%s: invalid swap stays 0.2 s x1.15 = 0.23 s (IR-285)" % id)


func test_IR148_no_event_changes_in_any_timing_table_plan() -> void:
	for id in IDS:
		JM.assert_events_unchanged(self, id)


func test_IR148_without_bounce_strips_the_swap_curve_but_keeps_from_and_to() -> void:
	var r: Dictionary = JM.run("plain")
	var plain: Array = _stripped(r.steps)
	if plain.is_empty():
		return
	var with_swap: Array = JM.of_type(r.steps, "swap")
	var without: Array = JM.of_type(plain, "swap")
	assert_eq(without.size(), 1)
	if with_swap.is_empty() or without.is_empty():
		return
	assert_false(without[0].has("ease"), "no ease on the stripped swap")
	assert_false(without[0].has("overshoot"), "no overshoot")
	assert_eq(without[0].from, with_swap[0].from)
	assert_eq(without[0].to, with_swap[0].to)
	assert_eq(without[0].duration, with_swap[0].duration)
	for s in plain:
		assert_false(s.has("scale_keys"), "no pop keys left")
		assert_false(s.has("land"), "no landing bounce left")
		assert_ne(String(s.type), "special_bounce", "no hop left")
	for s in JM.of_type(plain, "fall"):
		assert_eq(s.get("ease", ""), "in", "a fall keeps its old ease-in")


func test_IR148_tween_curve_maps_the_plan_names_to_godot_curves() -> void:
	var back: Variant = NA.call_static(self, R3.AS_PATH, "tween_curve", ["back"])
	var fall_in: Variant = NA.call_static(self, R3.AS_PATH, "tween_curve", ["in"])
	var bounce: Variant = NA.call_static(self, R3.AS_PATH, "tween_curve", ["bounce"])
	if back is Dictionary:
		assert_eq(int(back.trans), int(Tween.TRANS_BACK))
		assert_eq(int(back.ease), int(Tween.EASE_OUT))
	if fall_in is Dictionary:
		assert_eq(int(fall_in.trans), int(Tween.TRANS_QUAD))
		assert_eq(int(fall_in.ease), int(Tween.EASE_IN))
	if bounce is Dictionary:
		assert_eq(int(bounce.trans), int(Tween.TRANS_BOUNCE))
		assert_eq(int(bounce.ease), int(Tween.EASE_OUT))
	assert_true(back is Dictionary and fall_in is Dictionary and bounce is Dictionary, "all three names are known")


func _body(source: String, name: String) -> String:
	var at: int = source.find("func %s(" % name)
	if at < 0:
		return ""
	var next: int = source.find("\nfunc ", at + 5)
	return source.substr(at, (next if next > 0 else source.length()) - at)


func test_IR148_the_board_view_slides_and_drops_with_the_curve_of_the_plan() -> void:
	var source: String = FileAccess.get_file_as_string(VIEW)
	assert_ne(source, "", "the board view file is readable")
	for fn in ["_slide", "_drop"]:
		var body: String = _body(source, fn)
		assert_ne(body, "", "%s exists" % fn)
		assert_true(body.contains("tween_curve"), "%s reads the plan's ease through AnimationSteps.tween_curve" % fn)
	assert_false(_body(source, "_slide").contains("TRANS_SINE"), "_slide has no hard-coded sine curve")


func test_IR148_without_bounce_strips_the_round_4_layers_and_keeps_every_other_step_in_place() -> void:
	# a Crane tap: reaction-free here, but its landing has a thud; a Rocket over a Crane has a reaction as well
	var cases: Array = [
		["crane tap", R3.builder({"RC": [[4, 4]]}), R3.tap_move(Vector2i(4, 4))],
		["rocket over crane", R3.builder({"R-": [[1, 4]], "RC": [[6, 4]]}), R3.tap_move(Vector2i(1, 4))],
		["refill growth", R3.builder({"R": [[2, 4], [3, 4], [4, 5]]}), R3.swap_move(Vector2i(4, 5), Vector2i(4, 4))],
	]
	for c in cases:
		var r: Dictionary = R3.check_events(self, c[1], c[2], String(c[0]))
		var plain: Array = _stripped(r.steps)
		if plain.is_empty():
			return
		assert_almost_eq(JM.total(r.steps), JM.total(plain), EPS, "%s: the layers add no time" % c[0])
		for s in plain:
			assert_ne(String(s.type), "crane_thud", "%s: no thud left" % c[0])
			assert_ne(String(s.type), "crane_react", "%s: no reaction left" % c[0])
			assert_false(s.has("grow_time"), "%s: no spawn growth left" % c[0])
			assert_false(s.has("scale_from"), "%s: no spawn growth left" % c[0])
		var kept: Array[Dictionary] = R3.without_types(r.steps, ["special_bounce", "crane_react", "crane_thud"])
		var st_with: Array[float] = R3.starts(kept)
		var st_without: Array[float] = R3.starts(plain)
		for i in range(mini(kept.size(), plain.size())):
			assert_eq(String(plain[i].type), String(kept[i].type), "%s: step %d keeps its type" % [c[0], i])
			assert_almost_eq(st_with[i], st_without[i], 0.0005, "%s: step %d starts at the same time" % [c[0], i])


func test_IR148_tween_curve_knows_quad_in_and_elastic() -> void:
	var quad: Variant = NA.call_static(self, R3.AS_PATH, "tween_curve", ["quad_in"])
	var elastic: Variant = NA.call_static(self, R3.AS_PATH, "tween_curve", ["elastic"])
	assert_true(quad is Dictionary and elastic is Dictionary, "both names are known")
	if quad is Dictionary:
		assert_eq(int(quad.trans), int(Tween.TRANS_QUAD))
		assert_eq(int(quad.ease), int(Tween.EASE_IN))
	if elastic is Dictionary:
		assert_eq(int(elastic.trans), int(Tween.TRANS_ELASTIC), "the Crane thud's neighbours spring back with TRANS_ELASTIC (IR-152)")
		assert_eq(int(elastic.ease), int(Tween.EASE_OUT))


func test_IR148_the_board_view_draws_the_thud_through_a_named_curve() -> void:
	var source: String = FileAccess.get_file_as_string(VIEW)
	assert_true(source.contains("tween_curve") or source.contains("\"back\"") or source.contains("TRANS_BACK"), "the view draws the thud through a named curve (IR-152: back)")
