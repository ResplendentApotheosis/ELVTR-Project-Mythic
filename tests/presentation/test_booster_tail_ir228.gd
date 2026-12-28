# GUT tests for IR-228 (26 Dec 2026, owner instruction and art handoff section 31): Tail Slam. The pictures tail_1 to tail_4 cover the 3x3 block around the event's cell, the shockwave starts at frame 3 (the sweep is complete),
# and the covered pieces pop from the centre outward 0.02 s apart from that frame (sides +0.02 s, corners +0.04 s). One hit per multi-cell obstacle, fragments collected, no shake. Tint, scale and debris PROVISIONAL (OQ-309 e).
# NEW API (tests/API_CONTRACT.md section 56.4): the `booster` step of tail_slam has frames[k] {key, start, duration, cell (the centre), scale, size_cells (>= 3.0, same in all four)}, "shockwave" {key, start, duration, cell, from_cells, to_cells (>= 3.0)}.
# Check: run res://tests/presentation/test_booster_tail_ir228.gd
extends GutTest

const R3 := preload("res://tests/helpers/round3.gd")
const P := preload("res://tests/helpers/p2p4.gd")
const PA := preload("res://tests/helpers/picture_api.gd")
const FRAME: float = 1.0 / 60.0
const EPS: float = 0.0005


func _plan(center: Vector2i, build: Callable = R3.builder({})) -> Dictionary:
	var r: Dictionary = R3.check_events(self, build, P.tail_move(center), "Tail Slam at %s" % center)
	r["step"] = P.booster_step(r.steps)
	return r


func _frame3(r: Dictionary) -> float:
	return float(r.step._t) + float(r.step.frames[2].start)


func test_IR228_T1_nine_pieces_pop_centre_then_sides_then_corners_from_frame_3() -> void:
	var r: Dictionary = _plan(Vector2i(4, 4))
	assert_false(r.step.is_empty(), "the plan holds a booster step for tail_slam (before: none)")
	if r.step.is_empty():
		return
	var keys: Array = []
	for f in r.step.frames:
		keys.append(String(f.key))
		assert_eq(f.cell, Vector2i(4, 4), "%s is drawn over the 3x3 block centred on (4,4)" % f.key)
		assert_gte(float(f.get("size_cells", 0.0)), 3.0, "%s: the canvas covers the 3x3 block" % f.key)
		assert_almost_eq(float(f.scale), float(r.step.frames[0].scale), 0.0001, "the same scale in all four")
	assert_eq(keys, ["tail_1", "tail_2", "tail_3", "tail_4"], "keys in order")
	var f3: float = _frame3(r)
	assert_almost_eq(P.pop_start(r.steps, Vector2i(4, 4)), f3, FRAME + EPS, "the centre pops at the first frame of tail_3")
	for c in [Vector2i(3, 4), Vector2i(5, 4), Vector2i(4, 3), Vector2i(4, 5)]:
		assert_almost_eq(P.pop_start(r.steps, c), f3 + 0.02, FRAME + EPS, "side %s pops 0.02 s later" % c)
	for c in [Vector2i(3, 3), Vector2i(5, 3), Vector2i(3, 5), Vector2i(5, 5)]:
		assert_almost_eq(P.pop_start(r.steps, c), f3 + 0.04, FRAME + EPS, "corner %s pops 0.04 s after the centre" % c)
	var earliest: float = INF
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			earliest = minf(earliest, P.pop_start(r.steps, Vector2i(4 + dx, 4 + dy)))
	assert_gte(earliest, f3 - EPS, "no pop earlier than frame 3")
	var w: Dictionary = r.step.get("shockwave", {})
	assert_almost_eq(float(r.step._t) + float(w.get("start", -1.0)), f3, EPS, "the shockwave starts in tail_3's first frame")
	assert_almost_eq(float(w.get("duration", 0.0)), 0.15, 0.005, "it grows for 0.15 s")
	assert_gte(float(w.get("to_cells", 0.0)), 3.0, "to cover the 3x3 block")


func test_IR228_T2_a_corner_centre_pops_only_the_four_covered_cells_in_order_and_still_draws_the_frames() -> void:
	var r: Dictionary = _plan(Vector2i(0, 0))
	assert_false(r.step.is_empty(), "a booster step")
	if r.step.is_empty():
		return
	assert_eq(r.step.frames.size(), 4, "the frames are still drawn")
	var f3: float = _frame3(r)
	assert_almost_eq(P.pop_start(r.steps, Vector2i(0, 0)), f3, FRAME + EPS, "centre first")
	assert_almost_eq(P.pop_start(r.steps, Vector2i(1, 0)), f3 + 0.02, FRAME + EPS, "side")
	assert_almost_eq(P.pop_start(r.steps, Vector2i(0, 1)), f3 + 0.02, FRAME + EPS, "side")
	assert_almost_eq(P.pop_start(r.steps, Vector2i(1, 1)), f3 + 0.04, FRAME + EPS, "the corner last")
	assert_eq(P.pop_start(r.steps, Vector2i(2, 2)), INF, "a cell that is not covered pops nothing")


func test_IR228_T3_a_2x2_pillar_in_the_block_is_one_hit_effect_with_rock_chunks_at_its_footprint() -> void:
	# CORRECTED 26 Dec 2026: a 2x2 pillar at rows 2-3, columns 3-4; Tail Slam centred at (row 4, column 4): the block is rows 3-5, columns 3-5, so (3,3) and (3,4) (row, column) = 2 pillar cells are covered.
	var build: Callable = func() -> BoardModel:
		var b: BoardModel = R3.board({})
		b.add_content("OB06", 3, 2, 2, 2, 2)   # x = column 3, y = row 2
		return b
	var r: Dictionary = _plan(Vector2i(4, 4), build)
	var hits: Array[Dictionary] = P.steps_of(r.steps, "hit", "OB06")
	assert_eq(hits.size(), 1, "one hit effect for the pillar (IR-222 (5))")
	if hits.size() == 1:
		var burst: Dictionary = hits[0].s.get("burst", {})
		assert_eq(String(burst.get("art", "")), "fx_break_rock", "chunks of fx_break_rock")
		assert_eq(burst.get("cell"), Vector2i(3, 2), "at its footprint (top-left cell, x 3, y 2)")
		assert_false(bool(hits[0].s.get("blocks", true)), "and non-blocking")
	var ev_hits: Array = []
	for e in R3.of_type(r.events, "hit"):
		if String(e.data.get("id", "")) == "OB06":
			ev_hits.append(e)
	assert_eq(ev_hits.size(), 1, "the logic gives one hit")
	if ev_hits.size() == 1:
		assert_eq(int(ev_hits[0].data.get("hp", -1)), 1, "the pillar loses 1 hp (IR-10)")


func test_IR228_T4_a_fragment_inside_the_block_is_collected_never_popped_as_destroyed() -> void:
	var r: Dictionary = _plan(Vector2i(4, 4), R3.builder({"Q": [[5, 3]]}))
	assert_gt(R3.of_type(r.events, "collected").size(), 0, "collected")
	assert_eq(P.pop_start(r.steps, Vector2i(5, 3)), INF, "no pop of its cell")


func test_IR228_T5_no_shake_and_the_events_equal_the_logic_only_result() -> void:
	var r: Dictionary = _plan(Vector2i(4, 4))
	assert_eq(P.steps_of(r.steps, "shake").size(), 0, "no shake step")
	assert_false(r.step.is_empty(), "a booster step for tail_slam")


func test_IR228_T3_a_2x2_pillar_fully_inside_the_block_gives_the_same_one_hit() -> void:
	var build: Callable = func() -> BoardModel:
		var b: BoardModel = R3.board({})
		b.add_content("OB06", 3, 3, 2, 2, 2)   # rows 3-4, columns 3-4: all four cells are inside the block
		return b
	var r: Dictionary = _plan(Vector2i(4, 4), build)
	assert_eq(P.steps_of(r.steps, "hit", "OB06").size(), 1, "one hit effect")
	var n: int = 0
	for e in R3.of_type(r.events, "hit"):
		if String(e.data.get("id", "")) == "OB06":
			n += 1
			assert_eq(int(e.data.get("hp", -1)), 1, "the pillar loses 1 hp")
	assert_eq(n, 1, "one logic hit")
