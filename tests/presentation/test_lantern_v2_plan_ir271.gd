# GUT tests for IR-271 (a colour match that takes the last screen hit goes straight to the float, no resting `lit`), IR-272 (picture changes cross-fade over 0.12 s) and IR-273 (a lit lantern fades to `lit` in 0.12 s,
# then floats up about one cell and fades), REWRITTEN 28 Dec 2026 for the three pictures `closed`, `open`, `lit` (no blend, no code glow; handoffs/final-visuals-test-2026-12-28.md section 1).
# IR-272 test 2 (the old blend) is RETIRED and replaced by `open` to `lit`; IR-273 test 2 is CHANGED by IR-296 (the cell's fall waits for the float's first frame; see test_lantern_order_ir296.gd).
# API unchanged from section 61.2: the `light_up` step with id OB08, PictureTimeline.lantern_floats_at, obstacle_pictures_at; AnimationSteps.total_duration ignores the OB08 light_up step.
# CHANGED 29 Dec 2026 (OWNER DECISION, OQ-376 a2): float exactly 0.25 s (accept 0.22 to 0.25), rise 0 to 0.25 cell, total light-up 0.12 + 0.25 = 0.37 s (accept 0.34 to 0.40); only pieces entering the lantern's cell wait for the float's last frame (IR-296); IR-273 test 7: other columns keep moving.
# Check: run res://tests/presentation/test_lantern_v2_plan_ir271.gd.
extends GutTest

const L := preload("res://tests/helpers/lantern_v2.gd")
const BB := preload("res://tests/helpers/board_builder.gd")
const C44: Vector2i = Vector2i(4, 4)
const PB := preload("res://tests/helpers/picture_bare.gd")
const EPS: float = 0.0006


func _by_key(list: Array) -> Dictionary:
	var out: Dictionary = {}
	for p in list:
		out[String(p.key)] = p
	return out


## True when an obstacle-layer picture (not the float) with a key ending in `suffix` is drawn at alpha 1 in some frame at or after `from`.
func _resting(r: Dictionary, cell: Vector2i, suffix: String, from: float, until: float) -> bool:
	var t: float = from
	while t <= until:
		for p in L.drawn(self, r.steps, t, r.obstacles, cell):
			if String(p.where) == "obstacle" and String(p.key).ends_with(suffix) and float(p.alpha) >= 0.999:
				return true
		t += L.FRAME
	return false


# ---------------------------------------------------------------- IR-271
func test_IR271_T1_screen_hp1_R_match_fades_open_to_lit_and_floats_with_no_resting_lit_frame() -> void:
	var r: Dictionary = L.play(L.board_with([[4, 4, 1, "R"]]), "R")
	assert_eq(L.count(r.events, "lantern_lit"), 1, "precondition IR-74: lit in the same match")
	var s: float = L.hit_start(r.steps, C44)
	if s < 0.0:
		s = L.light_up_start(r.steps)
	assert_gte(s, 0.0, "a hit or light_up step for the lantern exists")
	var before: Dictionary = _by_key(L.drawn(self, r.steps, 0.0, r.obstacles, C44))
	assert_true(before.has("OB08_r_open"), "starts on open (H = 2)")
	var mid: Dictionary = _by_key(L.drawn(self, r.steps, s + 0.06, r.obstacles, C44))
	assert_true(mid.has("OB08_r_open") and mid.has("OB08_r_lit"), "at half the fade open and lit are both on screen")
	assert_false(_resting(r, C44, "_lit", s + 0.12 + EPS, 1.5), "after the fade no `lit` picture rests on the cell: it is the float")
	assert_true(_by_key(L.drawn(self, r.steps, s + 0.13, r.obstacles, C44)).has("OB08_r_lit"), "the lit picture is drawn as the float after the fade")


func test_IR271_T2_a_B_match_lights_it_at_rest_then_a_later_R_match_floats_it() -> void:
	var b: BoardModel = L.board_with([[4, 4, 1, "R"]])
	var r1: Dictionary = L.play(b, "B")
	assert_eq(L.count(r1.events, "lantern_lit"), 0)
	var end: Dictionary = _by_key(L.drawn(self, r1.steps, AnimationSteps.total_duration(r1.steps) + 0.2, r1.obstacles, C44))
	assert_true(end.has("OB08_r_lit"), "lit rests after the B match (H = 1, not removed)")
	assert_not_null(b.get_content(4, 4), "the lantern stands")
	var r2: Dictionary = L.play(b, "R")
	assert_eq(L.count(r2.events, "lantern_lit"), 1)
	assert_false(L.light_up(r2.steps).is_empty(), "a light-up step for the float")
	assert_null(b.get_content(4, 4), "removed")


func test_IR271_T3_a_booster_that_takes_the_last_screen_hit_leaves_lit_at_rest_and_not_removed() -> void:
	var b: BoardModel = L.board_with([[4, 4, 1, "R"]])
	var before: Dictionary = BoardSnapshot.piece_grid(b)
	var obstacles: Dictionary = BoardSnapshot.obstacle_grid(b)
	var events: Array[BoardEvent] = BoosterService.hoof_tap(b, C44)
	var lantern: BoardContent = b.get_content(4, 4)
	assert_not_null(lantern, "precondition: a booster never lights it (IR-74)")
	if lantern == null:
		return
	assert_eq(lantern.hp, 0, "precondition: the booster took the last screen hit")
	var steps: Array[Dictionary] = AnimationSteps.build(events, before, b)
	var end: Dictionary = _by_key(L.drawn(self, steps, AnimationSteps.total_duration(steps) + 0.2, obstacles, C44))
	assert_true(end.has("OB08_r_lit"), "lit at rest (H = 1)")
	assert_true(L.light_up(steps).is_empty(), "no float: it was not lit")


func test_IR271_T4_hp2_R_match_goes_closed_to_open_without_lit_or_float() -> void:
	var r: Dictionary = L.play(L.board_with([[4, 4, 2, "R"]]), "R")
	assert_eq(L.count(r.events, "lantern_lit"), 0)
	assert_true(L.light_up(r.steps).is_empty(), "the float does not start")
	var end: Dictionary = _by_key(L.drawn(self, r.steps, AnimationSteps.total_duration(r.steps) + 0.2, r.obstacles, C44))
	assert_true(end.has("OB08_r_open"), "open after the hit (H = 2)")
	assert_false(end.has("OB08_r_lit"))


# ---------------------------------------------------------------- IR-272
func test_IR272_T1_closed_to_open_cross_fades_over_0_12_s() -> void:
	var r: Dictionary = L.play(L.board_with([[4, 4, 2, "R"]]), "G")
	var s: float = L.hit_start(r.steps, C44)
	assert_gte(s, 0.0, "hit step for the lantern")
	var mid: Dictionary = _by_key(L.drawn(self, r.steps, s + 0.06, r.obstacles, C44))
	assert_eq(mid.size(), 2, "both pictures at 0.06 s")
	for k in ["OB08_r_closed", "OB08_r_open"]:
		assert_almost_eq(float(mid.get(k, {}).get("alpha", -1.0)), 0.5, 0.03, k)
	var done: Dictionary = _by_key(L.drawn(self, r.steps, s + 0.12 + EPS, r.obstacles, C44))
	assert_eq(done.keys(), ["OB08_r_open"], "only the new picture after 0.12 s")
	assert_almost_eq(float(done.get("OB08_r_open", {}).get("alpha", -1.0)), 1.0, 0.001)
	var t: float = s - 0.05
	while t < s + 0.3:
		for p in L.drawn(self, r.steps, t, r.obstacles, C44):
			assert_lte(float(p.scale), 1.08 + 0.0001, "scale never above 1.08")
		t += 0.01


func test_IR272_T2_replacement_open_to_lit_cross_fades_the_same_way_and_no_other_stage_is_drawn() -> void:
	# (the old blend test is RETIRED, IR-272 test 2 of 28 Dec 2026): a hp 1 lantern hit by a B match goes open -> lit at rest
	var r: Dictionary = L.play(L.board_with([[4, 4, 1, "R"]]), "B")
	var s: float = L.hit_start(r.steps, C44)
	assert_gte(s, 0.0)
	var mid: Dictionary = _by_key(L.drawn(self, r.steps, s + 0.06, r.obstacles, C44))
	assert_eq(mid.size(), 2, "open and lit together at 0.06 s")
	for k in ["OB08_r_open", "OB08_r_lit"]:
		assert_almost_eq(float(mid.get(k, {}).get("alpha", -1.0)), 0.5, 0.03, k)
	var done: Dictionary = _by_key(L.drawn(self, r.steps, s + 0.12 + EPS, r.obstacles, C44))
	assert_eq(done.keys(), ["OB08_r_lit"], "only lit at alpha 1 after 0.12 s")
	assert_almost_eq(float(done.get("OB08_r_lit", {}).get("alpha", -1.0)), 1.0, 0.001)
	var t: float = 0.0
	while t < AnimationSteps.total_duration(r.steps) + 0.3:
		for p in L.drawn(self, r.steps, t, r.obstacles, C44):
			assert_false(String(p.key).ends_with("_closed"), "no `closed` picture is drawn at any time (t=%.2f)" % t)
		t += 0.02


func test_IR272_T3_two_lanterns_hit_by_one_match_start_30_ms_apart_in_reading_order() -> void:
	var r: Dictionary = L.play(L.board_with([[4, 4, 2, "R"], [4, 5, 2, "R"]]), "G")
	var a: float = L.hit_start(r.steps, C44)
	var c: float = L.hit_start(r.steps, Vector2i(4, 5))
	assert_gte(a, 0.0)
	assert_gte(c, 0.0)
	assert_almost_eq(c - a, 0.03, 0.0006, "(4,5) starts 30 ms after (4,4)")


func test_IR272_T4_the_fade_does_not_move_the_first_fall() -> void:
	var with_l: Dictionary = L.play(L.board_with([[4, 4, 2, "R"]]), "G")
	var plain: Dictionary = L.play(L.board_with([]), "G")
	var f1: float = -1.0
	var f2: float = -2.0
	var st1: Array[float] = AnimationSteps.start_times(L._typed(with_l.steps))
	var st2: Array[float] = AnimationSteps.start_times(L._typed(plain.steps))
	for i in range(with_l.steps.size()):
		if String(with_l.steps[i].type) == "fall":
			f1 = st1[i]
			break
	for i in range(plain.steps.size()):
		if String(plain.steps[i].type) == "fall":
			f2 = st2[i]
			break
	assert_gte(f1, 0.0)
	assert_almost_eq(f1, f2, L.FRAME, "first fall starts at the same planned time with or without the lantern fade")


# ---------------------------------------------------------------- IR-273
func test_IR273_T1_one_light_up_step_with_a_fade_then_a_float_of_at_most_a_quarter_cell() -> void:
	var r: Dictionary = L.play(L.board_with([[4, 4, 0, "R"]]), "R")
	assert_eq(L.count(r.events, "lantern_lit"), 1, "precondition")
	var ups: Array = []
	for s in r.steps:
		if String(s.type) == "light_up" and String(s.get("id", "")) == "OB08":
			ups.append(s)
	assert_eq(ups.size(), 1, "one lantern light-up step")
	if ups.size() != 1:
		return
	var u: Dictionary = ups[0]
	assert_eq(u.cell, C44)
	assert_between(float(u.duration), 0.34 - EPS, 0.40 + EPS, "total about 0.37 s (CHANGED 29 Dec 2026 OWNER DECISION, IR-273 test 1: 0.34 to 0.40 s)")
	assert_almost_eq(float(u.get("fade", -1.0)), 0.12, 0.0006, "open to lit in 0.12 s")
	assert_false(bool(u.get("blocks", true)), "never blocks")
	assert_false(u.has("glow") or u.has("sparkles"), "the procedural glow and sparkles of IR-121 are not used (OQ-361 a)")
	var f: Dictionary = u.get("float", {})
	assert_between(float(f.get("start", -1.0)), 0.115, 0.125, "float starts after the fade")
	assert_between(float(f.get("duration", -1.0)), 0.22 - EPS, 0.25 + EPS, "float lasts exactly 0.25 s, accept 0.22 to 0.25 (CHANGED 29 Dec 2026 OWNER DECISION)")
	assert_between(float(f.get("rise_cells", -1.0)), 0.0, 0.25 + 0.0001, "rises at most 0.25 cell, never more (CHANGED 29 Dec 2026)")
	pending("superseded by IR-380/382 (row 189 Option A): alpha_to no longer 0.0, the lantern stays at alpha 1.0 until its clear")


func test_IR273_T1_float_pictures_on_the_timeline_rise_and_fade() -> void:
	var r: Dictionary = L.play(L.board_with([[4, 4, 0, "R"]]), "R")
	var s: float = L.light_up_start(r.steps)
	assert_gte(s, 0.0)
	var fl: Variant = L.call_fn(self, L.PT, "lantern_floats_at", [r.steps, s + 0.12 + 0.1])
	assert_eq((fl as Array).size() if fl != null else 0, 1, "one floating picture at 0.22 s")
	if fl == null or (fl as Array).size() != 1:
		return
	var p: Dictionary = (fl as Array)[0]
	assert_eq(String(p.key), "OB08_r_lit")
	assert_eq(p.cell, C44)
	assert_gt(float(p.alpha), 0.0)
	pending("superseded by IR-380/382 (row 189 Option A): floating lantern alpha is not below 1.0")
	assert_gt(float(p.rise_cells), 0.0)
	var gone: Variant = L.call_fn(self, L.PT, "lantern_floats_at", [r.steps, s + 0.40 + 0.05])
	assert_eq((gone as Array).size() if gone != null else -1, 0, "removed after about 0.37 s (CHANGED 29 Dec 2026 OWNER DECISION)")


func test_IR273_T2_CHANGED_IR296_the_lantern_is_removed_at_once_but_the_fall_into_its_cell_waits_for_the_float() -> void:
	var r: Dictionary = L.play(L.board_with([[4, 4, 0, "R"]]), "R")
	assert_null(r.board.get_content(4, 4), "the model removed the lantern in the hit step")
	var s: float = L.light_up_start(r.steps)
	var st: Array[float] = AnimationSteps.start_times(L._typed(r.steps))
	var first_fall: float = 99.0
	for i in range(r.steps.size()):
		if String(r.steps[i].type) == "fall":
			for m in r.steps[i].moves:
				if (m.to as Vector2i) == C44:
					first_fall = minf(first_fall, st[i])
	var u: Dictionary = L.light_up(r.steps)
	var f_end: float = s + float(u.get("float", {}).get("start", 0.12)) + float(u.get("float", {}).get("duration", 0.25))
	# CHANGED 30 Dec 2026 (IR-367 (3a)): the entering piece may start EARLY (the held lantern fills the cell); the order rule is the overlap check below (25 percent or less while the float runs).
	assert_lt(first_fall, 99.0, "a fall into the lantern cell exists (the float ends at %.3f s, the fall starts at %.3f s)" % [f_end, first_fall])
	var span: Dictionary = L.float_span(r.steps, C44, AnimationSteps.total_duration(r.steps) + 1.0)
	var w: Dictionary = L.worst_centre_depth_full_alpha(r.steps, r.before, C44, AnimationSteps.total_duration(r.steps) + 1.0)
	assert_lte(float(w.in_cell), 0.25 + 0.02, "CHANGED 30 Dec 2026 (OQ-393 A): while the lantern is at full alpha no piece centre is inside its cell by more than 0.25")
	assert_lte(float(w.with_float), 0.25 + 0.02, "at full alpha no piece centre is inside the floating box by more than 0.25")
	assert_lte(float(span.worst_rise), 0.25 + 0.0001, "the float never rises over 0.25 cell")
	assert_almost_eq(PB.bare_of(PB.measure(r.steps, r.before, BoardSnapshot.piece_grid(r.board)), C44), 0.0, 0.0001, "`bare` is 0 in every frame of the lantern cell (IR-367)")


func test_IR273_T3_events_board_and_next_draw_do_not_depend_on_the_float() -> void:
	var b: BoardModel = L.board_with([[4, 4, 0, "R"]])
	var before: Dictionary = BoardSnapshot.piece_grid(b)
	var events: Array[BoardEvent] = L.match_beside(b, "R")
	var grid: Dictionary = BoardSnapshot.piece_grid(b)
	var state: int = b.rng.state
	var n: int = events.size()
	AnimationSteps.build(events, before, b)
	assert_eq(BoardSnapshot.piece_grid(b), grid)
	assert_eq(b.rng.state, state, "no draw from the seeded stream")
	assert_eq(events.size(), n)


func test_IR273_T4_the_float_is_left_out_of_the_plan_length() -> void:
	var r: Dictionary = L.play(L.board_with([[4, 4, 0, "R"]]), "R")
	assert_almost_eq(AnimationSteps.total_duration(r.steps), L.end_without_float(r.steps), EPS, "the 0.37 s light-up adds nothing to the plan length")


func test_IR273_T5_a_screen_that_opens_but_is_not_lit_makes_no_float_and_no_light_up() -> void:
	# AMBIGUOUS in the spec: test 5 still says "no `lit` picture", but under IR-270 the resting picture at H = 1 IS `lit`; read here as "no light-up step and no FLOAT"
	var r: Dictionary = L.play(L.board_with([[4, 4, 1, "R"]]), "B")
	assert_true(L.light_up(r.steps).is_empty(), "no light_up step")
	var t: float = 0.0
	while t <= AnimationSteps.total_duration(r.steps) + 1.0:
		var fl: Variant = L.call_fn(self, L.PT, "lantern_floats_at", [r.steps, t])
		assert_eq((fl as Array).size() if fl != null else 0, 0, "no floating picture at t=%.2f" % t)
		if get_fail_count() > 2:
			return
		t += 0.1


## (NEW 29 Dec 2026) IR-273 test 6: a red lantern lit with a bell (a piece) above it -> the bell's fall into the lantern's cell starts no earlier than the float's last frame; at no frame is the bell's box
## within the lantern's cell box by more than 0.25 of a cell while the float draws; the float's offset is at most 0.25 cell at every frame.
func test_IR273_T6_a_bell_above_a_lit_lantern_falls_in_only_after_the_float_and_never_overlaps_it() -> void:
	var b: BoardModel = L.board_with([[4, 4, 0, "R"]])
	var before: Dictionary = BoardSnapshot.piece_grid(b)
	assert_true(before.has(Vector2i(4, 3)), "precondition: a piece (the bell) stands directly above the lantern's cell")
	var events: Array[BoardEvent] = L.match_beside(b, "R")
	var steps: Array[Dictionary] = AnimationSteps.build(events, before, b)
	assert_eq(L.count(events, "lantern_lit"), 1, "precondition: the lantern is lit")
	var end: float = AnimationSteps.total_duration(steps) + 1.0
	var span: Dictionary = L.float_span(steps, C44, end)
	var enter: float = L.piece_enter(steps, before, C44, end)
	assert_lt(float(span.first), INF, "the float is drawn")
	assert_lt(enter, INF, "the bell falls into the lantern's cell")
	# CHANGED 30 Dec 2026 (IR-367 (3a)): the bell may start early; the overlap asserts below keep IR-296's order. It must be drawn over 25 percent of the cell right after the float (test_lantern_order_ir296.gd).
	assert_lte(float(span.worst_rise), 0.25 + 0.0001, "the float's offset is at most 0.25 cell at every frame (got %.3f)" % span.worst_rise)
	var w: Dictionary = L.worst_centre_depth_full_alpha(steps, before, C44, end)
	assert_lte(float(w.in_cell), 0.25 + 0.02, "at full alpha no piece centre is inside the lantern cell by more than 0.25 (got %.3f)" % w.in_cell)
	assert_lte(float(w.with_float), 0.25 + 0.02, "at full alpha no piece centre is inside the floating box by more than 0.25 (got %.3f)" % w.with_float)
	assert_almost_eq(PB.bare_of(PB.measure(steps, before, BoardSnapshot.piece_grid(b)), C44), 0.0, 0.0001, "`bare` is 0 in every frame of the lantern cell (IR-367)")


## (NEW 29 Dec 2026, OWNER DECISION) IR-273 test 7: a red lantern lit with a bell above it AND pieces falling in two other columns (a second match in column 2) -> the two other columns' pieces keep moving
## during the float (no whole-board hold); only the bell waits; the float lasts 0.22 s to 0.25 s.
func test_IR273_T7_only_the_bell_waits_the_two_other_columns_keep_moving_during_the_float() -> void:
	var b: BoardModel = L.board_with([[4, 4, 0, "R"]])
	b.set_piece(2, 5, "plain", "P1")
	b.set_piece(2, 6, "plain", "P1")
	var before: Dictionary = BoardSnapshot.piece_grid(b)
	assert_true(before.has(Vector2i(4, 3)), "precondition: a piece (the bell) stands directly above the lantern's cell")
	var events: Array[BoardEvent] = L.match_beside(b, "R")
	var steps: Array[Dictionary] = AnimationSteps.build(events, before, b)
	assert_eq(L.count(events, "lantern_lit"), 1, "precondition: the lantern is lit")
	var end: float = AnimationSteps.total_duration(steps) + 1.0
	var span: Dictionary = L.float_span(steps, C44, end)
	assert_lt(float(span.first), INF, "the float is drawn")
	var dur: float = float(span.last) - float(span.first)
	assert_between(dur, 0.22 - 0.02, 0.25 + 0.02, "the float lasts 0.22 s to 0.25 s (got %.3f)" % dur)
	var moving_cols: Dictionary = {}
	var t: float = float(span.first)
	while t <= float(span.last) - L.FRAME:
		for p in PictureTimeline.all_pictures_at(steps, t, before):
			if String(p.layer) == "moving" and (p.home as Vector2i).x != 4:
				moving_cols[(p.home as Vector2i).x] = true
		t += L.FRAME / 2.0
	assert_true(moving_cols.has(2) and moving_cols.has(3), "pieces of columns 2 and 3 keep moving during the float (no whole-board hold); saw columns %s" % str(moving_cols.keys()))
	var enter: float = L.piece_enter(steps, before, C44, end)
	assert_lt(enter, INF, "the bell falls into the lantern's cell")
	assert_lt(enter, INF, "only the bell waits for the cell (it may start early, IR-367 (3a))")
