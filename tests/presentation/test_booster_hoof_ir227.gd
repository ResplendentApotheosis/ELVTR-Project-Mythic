# GUT tests for IR-227 (26 Dec 2026, owner instruction and art handoff section 31): Hoof Tap. After the announcement the pictures hoof_1 to hoof_4 are drawn in place on the tapped cell with the hoof's flat-cut top never
# visible mid-air; the cell's pop starts when frame 3 starts and a shockwave ring spreads from that cell for 0.15 s from the same frame. OQ-309 (d) ANSWERED (both entry and fade); (e) PROVISIONAL.
# NEW API (tests/API_CONTRACT.md section 56.4): the `booster` step of hoof_tap has frames[k] {key, start, duration, cell, scale, flat_top_row (float, row units, < 0 = above the board's top edge; frame 1 and 2 slide down), top_fade {alpha_top 0.0, rise_share <= 0.25}} (same cell and scale in all four), "shockwave" {key "shockwave", start, duration, cell, from_cells, to_cells},
#   AnimationSteps.hoof_top_visible(step: Dictionary, frame_index: int) -> bool (true when the flat cut would show opaque over a board cell).
# Check: run res://tests/presentation/test_booster_hoof_ir227.gd
extends GutTest

const R3 := preload("res://tests/helpers/round3.gd")
const P := preload("res://tests/helpers/p2p4.gd")
const PA := preload("res://tests/helpers/picture_api.gd")
const FRAME: float = 1.0 / 60.0
const EPS: float = 0.0005


func _plan(cell: Vector2i, tokens: Dictionary = {"R": [[3, 6]]}) -> Dictionary:
	var r: Dictionary = R3.check_events(self, R3.builder(tokens), R3.hoof_move(cell), "Hoof Tap at %s" % cell)
	r["step"] = P.booster_step(r.steps)
	return r


func test_IR227_T1_four_frames_in_place_the_pop_at_frame_3_and_the_ring_in_the_same_frame() -> void:
	var cell: Vector2i = Vector2i(3, 6)   # (row 6, column 3) as Vector2i(x = column, y = row)
	var r: Dictionary = _plan(cell, {"R": [[3, 6]]})
	var s: Dictionary = r.step
	assert_false(s.is_empty(), "a booster step")
	if s.is_empty():
		return
	var keys: Array = []
	for f in s.frames:
		keys.append(String(f.key))
		assert_eq(f.cell, cell, "%s is drawn at the tapped cell (the same anchor)" % f.key)
		assert_almost_eq(float(f.scale), float(s.frames[0].scale), 0.0001, "%s: the same scale in all four frames" % f.key)
	assert_eq(keys, ["hoof_1", "hoof_2", "hoof_3", "hoof_4"], "keys in order")
	var f3: float = float(s._t) + float(s.frames[2].start)
	var pop: float = P.pop_start(r.steps, cell)
	assert_almost_eq(pop, f3, FRAME + EPS, "the piece pops at the first frame of hoof_3 (%.3f), got %.3f" % [f3, pop])
	assert_gte(pop, f3 - EPS, "and not before")
	var w: Dictionary = s.get("shockwave", {})
	assert_eq(String(w.get("key", "")), "shockwave", "a shockwave ring")
	assert_almost_eq(float(s._t) + float(w.get("start", -1.0)), f3, EPS, "it starts in the same frame as hoof_3")
	assert_almost_eq(float(w.get("duration", 0.0)), 0.15, 0.005, "and is gone 0.15 s later")
	assert_eq(w.get("cell"), cell, "centred on the cell")
	assert_almost_eq(float(w.get("from_cells", 0.0)), 1.0, 0.1, "PROVISIONAL OQ-309 (e): grows from about one cell")
	assert_almost_eq(float(w.get("to_cells", 0.0)), 3.0, 0.2, "to about three cells")


func test_IR227_T2_the_flat_cut_top_is_never_visible_over_a_board_cell_at_top_middle_and_bottom() -> void:
	if not P.need(self, R3.AS_PATH, "hoof_top_visible"):
		return
	for cell in [Vector2i(4, 0), Vector2i(4, 4), Vector2i(4, 8), Vector2i(0, 4), Vector2i(8, 4)]:
		var s: Dictionary = _plan(cell, {}).step
		assert_false(s.is_empty(), "a booster step at %s" % cell)
		if s.is_empty():
			continue
		for k in range(4):
			assert_false(bool(P.NA.script(R3.AS_PATH).call("hoof_top_visible", s, k)), "Hoof Tap at %s: frame %d shows no opaque flat cut over a board cell (above the edge or the top is faded)" % [cell, k + 1])
		# CHANGED 26 Dec 2026 (owner decision OQ-309 d: BOTH): the hoof enters from above the board edge AND every frame has the top-fade mask
		assert_lt(float(s.frames[0].get("flat_top_row", 0.0)), 0.0, "Hoof Tap at %s: frame 1 has its flat-top edge above the board's top edge (row < 0)" % cell)
		assert_lte(float(s.frames[0].get("flat_top_row", 0.0)), float(s.frames[1].get("flat_top_row", 0.0)) + 0.0001, "the hoof slides down: the flat-top edge of frame 2 is not higher than frame 1's")
		for k in range(4):
			var fade: Dictionary = s.frames[k].get("top_fade", {})
			assert_false(fade.is_empty(), "Hoof Tap at %s: frame %d carries the top-fade mask" % [cell, k + 1])
			assert_almost_eq(float(fade.get("alpha_top", -1.0)), 0.0, 0.001, "frame %d: alpha 0 at the top row of the picture" % [k + 1])
			assert_between(float(fade.get("rise_share", 9.0)), 0.001, 0.25 + 0.0001, "frame %d: rising to 1 within the top quarter" % [k + 1])


func test_IR227_T3_a_fragment_on_a_drop_item_is_collected_never_popped_and_the_hoof_still_plays() -> void:
	var cell: Vector2i = Vector2i(2, 7)   # (row 7, column 2)
	var r: Dictionary = _plan(cell, {"Q": [[2, 7]]})
	assert_gt(R3.of_type(r.events, "collected").size(), 0, "the fragment is collected")
	assert_eq(P.pop_start(r.steps, cell), INF, "it is not popped as a destroyed piece (no clear lists its cell)")
	assert_false(r.step.is_empty(), "the hoof frames play as usual")
	if not r.step.is_empty():
		assert_eq(r.step.frames.size(), 4, "four frames")
		assert_false((r.step.get("shockwave", {}) as Dictionary).is_empty(), "and the ring")


func test_IR227_T4_hoof_tap_on_an_orb_clears_the_cell_at_contact_then_fall_refill_then_orb_fire_no_shake() -> void:
	var r: Dictionary = _plan(Vector2i(4, 4), {"O": [[4, 4]], "R": [[1, 1], [6, 6], [2, 7]]})
	assert_false(r.step.is_empty(), "a booster step")
	var order: Array[String] = []
	for s in r.steps:
		var ty: String = String(s.type)
		if ty == "fire" and String(s.get("name", "")) == "orb_fire":
			ty = "orb_fire"
		if ["booster", "clear", "fall", "spawn", "orb_fire", "shake"].has(ty):
			order.append(ty)
	assert_eq(order.slice(0, 2), ["booster", "clear"], "the booster step, then the clear at contact: %s" % [order])
	assert_true(order.find("orb_fire") > order.find("fall"), "orb_fire comes after the fall and refill (IR-36): %s" % [order])
	assert_false(order.has("shake"), "no shake")
	if not r.step.is_empty():
		assert_almost_eq(P.clear_start(r.steps, Vector2i(4, 4)), float(r.step._t) + float(r.step.frames[2].start), FRAME + EPS, "the Orb's cell clears at contact")


func test_IR227_T5_events_and_board_equal_the_logic_only_result() -> void:
	_plan(Vector2i(3, 6))
	pass_test("R3.check_events compared the events and the finished board with a logic-only run")
