# GUT tests for IR-230 (26 Dec 2026, owner instruction and art handoff section 31): Feather Fan. After the announcement fan_1 to fan_4, scaled to the board's width, play at the top edge, then a sweep crosses the board in 0.3 s;
# each shuffled piece changes picture when the sweep front passes its row; fragments, drop items and obstacles are never moved. Sweep top to bottom and the icon at the board centre are the owner's answer (OQ-309 g, a).
# NEW API (tests/API_CONTRACT.md section 56.4): the `booster` step of feather_fan has frames[k] {key, start, duration, width_cells (= the board width), ...}, "sweep" {start, duration (0.3)}, frames[3] {fade, duration = the sweep};
#   the `shuffle` step that follows has "row_delays": Dictionary row y -> offset in seconds from its start (strictly increasing with y, the last at most 0.3 s) and starts at the booster step's start + sweep.start.
# Check: run res://tests/presentation/test_booster_fan_ir230.gd
extends GutTest

const R3 := preload("res://tests/helpers/round3.gd")
const P := preload("res://tests/helpers/p2p4.gd")
const PA := preload("res://tests/helpers/picture_api.gd")
const FRAME: float = 1.0 / 60.0
const EPS: float = 0.0005


func _plan(build: Callable = P.patterned_builder()) -> Dictionary:
	var r: Dictionary = R3.check_events(self, build, P.fan_move(), "Feather Fan")
	r["step"] = P.booster_step(r.steps)
	return r


func test_IR230_T1_four_frames_scaled_to_the_board_width_then_a_0_3_s_sweep_row_by_row() -> void:
	var r: Dictionary = _plan()
	assert_false(r.step.is_empty(), "a booster step")
	if r.step.is_empty():
		return
	var keys: Array = []
	for f in r.step.frames:
		keys.append(String(f.key))
		assert_almost_eq(float(f.get("width_cells", 0.0)), 9.0, 0.02, "%s: as wide as the board (9 cells)" % f.key)
	assert_eq(keys, ["fan_1", "fan_2", "fan_3", "fan_4"], "keys in order")
	for k in range(3):
		assert_between(float(r.step.frames[k].duration), 0.04, 0.06, "fan_%d about 0.05 s" % (k + 1))
	var sweep: Dictionary = r.step.get("sweep", {})
	assert_almost_eq(float(sweep.get("duration", 0.0)), 0.3, 0.01, "the sweep takes 0.3 s")
	assert_almost_eq(float(r.step.frames[3].duration), float(sweep.get("duration", 0.0)), 0.02, "fan_4 moves with the sweep front for its whole length")
	assert_lte(float(r.step.frames[3].get("fade", 0.0)), 0.1 + EPS, "then fades in at most 0.1 s")
	var shuffles: Array[Dictionary] = P.steps_of(r.steps, "shuffle")
	assert_eq(shuffles.size(), 1, "one shuffle step")
	if shuffles.size() != 1:
		return
	assert_almost_eq(float(shuffles[0].t), float(r.step._t) + float(sweep.get("start", -1.0)), FRAME + EPS, "the shuffle's pictures change during the sweep, not before")
	var rows: Dictionary = shuffles[0].s.get("row_delays", {})
	assert_gte(rows.size(), 9, "a change time for every row")
	var last: float = -1.0
	for y in range(9):
		if not rows.has(y):
			continue
		assert_gt(float(rows[y]), last, "row %d changes after row %d (top to bottom)" % [y, y - 1])
		assert_lte(float(rows[y]), 0.3 + EPS, "inside the 0.3 s sweep")
		last = float(rows[y])
	# the board at the end of the plan equals the logic board (R3.check_events also checks the final sync)
	assert_eq(PA.flatten(PA.board_after_skip(r.steps, r.before)), PA.logic_flat(r.board), "the pictures end equal to the logic board")


func test_IR230_T2_a_fragment_on_a_drop_item_and_a_cocoon_keep_their_cells_and_look_in_every_frame() -> void:
	var build: Callable = P.patterned_builder({"Q": [[3, 3]]}, func(b: BoardModel) -> void: b.add_content("OB07", 5, 5, 1, 1, 1, true))
	var r: Dictionary = _plan(build)
	assert_false(r.step.is_empty(), "a booster step")
	for c in [Vector2i(3, 3), Vector2i(5, 5)]:
		var first: Array = PA.pictures_at(r.steps, c, 0.0, r.before)
		var t: float = 0.0
		var changed: float = -1.0
		while t <= PA.plan_end(r.steps):
			if PA.pictures_at(r.steps, c, t, r.before) != first:
				changed = t
				break
			t += FRAME
		assert_eq(changed, -1.0, "%s keeps its picture in every frame (changed at %.3f)" % [c, changed])
		assert_eq(P.pop_start(r.steps, c), INF, "%s: no pop" % c)
	for sh in P.steps_of(r.steps, "shuffle"):
		for p in (sh.s as Dictionary).get("pieces", []):
			assert_false(p.cell == Vector2i(3, 3) or p.cell == Vector2i(5, 5), "the shuffle step does not list %s" % p.cell)


func test_IR230_T3_no_clear_fall_or_shake_from_the_fan_and_the_total_is_at_most_3_s() -> void:
	var r: Dictionary = _plan()
	for ty in ["clear", "fall", "spawn", "shake"]:
		assert_eq(P.steps_of(r.steps, ty).size(), 0, "no %s step" % ty)
	assert_lte(PA.plan_end(r.steps), 3.0, "announcement plus sweep is at most 3.0 s")


func test_IR230_T4_skip_gives_the_final_shuffled_board_at_once() -> void:
	var r: Dictionary = _plan()
	assert_eq(PA.flatten(PA.board_after_skip(r.steps, r.before)), PA.logic_flat(r.board), "the board after Skip equals the logic board")


func test_IR230_T5_no_shake_and_events_equal_the_logic_only_result() -> void:
	var r: Dictionary = _plan()
	assert_eq(R3.of_type(r.events, "booster").size(), 1, "one booster event")
	assert_eq(P.steps_of(r.steps, "shake").size(), 0, "no shake")
