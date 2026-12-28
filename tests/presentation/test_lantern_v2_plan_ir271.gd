# GUT tests for IR-271 (last screen hit by a colour match goes straight to `lit`, no `open`), IR-272 (0.12 s cross-fade of lantern pictures, blend included)
# and IR-273 (lit lantern: fade to `lit` in 0.12 s, then the picture floats up about one cell and fades over about 0.4 s, outside the chain-step limit).
# REPLACE the lantern part of IR-121 (glow, sparkles, 0.6 s; OQ-361 (a) option A) - test_light_up_ir121.gd lantern test 2 is changed to match.
# NEW API (tests/API_CONTRACT.md section 61.2): the `light_up` step with id OB08 = {"type","id":"OB08","cell","duration" 0.47..0.57,"fade":0.12,
#   "float": {"start" 0.12,"duration" 0.35..0.45,"rise_cells" 0.9..1.1,"alpha_from":1.0,"alpha_to":0.0}, "blocks": false} and NO "glow"/"sparkles" keys;
#   PictureTimeline.lantern_floats_at(steps, t) -> Array[{"cell","key","alpha","scale","rise_cells"}]; PictureTimeline.obstacle_pictures_at lists the lantern
#   pictures (old/new during a fade, blend pairs as two entries); AnimationSteps.total_duration and still_time ignore the OB08 light_up step.
# Check: run res://tests/presentation/test_lantern_v2_plan_ir271.gd
extends GutTest

const L := preload("res://tests/helpers/lantern_v2.gd")
const BB := preload("res://tests/helpers/board_builder.gd")
const C44: Vector2i = Vector2i(4, 4)
const EPS: float = 0.0006


func _by_key(list: Array) -> Dictionary:
	var out: Dictionary = {}
	for p in list:
		out[String(p.key)] = p
	return out


func _any_key_ends(r: Dictionary, cell: Vector2i, suffix: String, until: float) -> bool:
	var t: float = 0.0
	while t <= until:
		for p in L.drawn(self, r.steps, t, r.obstacles, cell):
			if String(p.key).ends_with(suffix):
				return true
		t += L.FRAME
	return false


# ---------------------------------------------------------------- IR-271
func test_IR271_T1_screen_hp1_R_match_goes_torn_to_lit_with_no_open_frame() -> void:
	var r: Dictionary = L.play(L.board_with([[4, 4, 1, "R"]]), "R")
	assert_eq(L.count(r.events, "lantern_lit"), 1, "precondition IR-74: lit in the same match")
	var s: float = L.hit_start(r.steps, C44)
	if s < 0.0:
		s = L.light_up_start(r.steps)
	assert_gte(s, 0.0, "a hit or light_up step for the lantern exists")
	var before: Dictionary = _by_key(L.drawn(self, r.steps, 0.0, r.obstacles, C44))
	assert_true(before.has("OB08_r_torn"), "starts on torn")
	assert_false(_any_key_ends(r, C44, "_open", 1.2), "`open` is drawn in no frame")
	var mid: Dictionary = _by_key(L.drawn(self, r.steps, s + 0.06, r.obstacles, C44))
	assert_true(mid.has("OB08_r_torn") and mid.has("OB08_r_lit"), "at half the fade torn and lit are both on screen")
	assert_true(_by_key(L.drawn(self, r.steps, s + 0.13, r.obstacles, C44)).has("OB08_r_lit"), "lit after the fade")


func test_IR271_T2_B_match_opens_it_then_a_later_R_match_fades_open_to_lit() -> void:
	var b: BoardModel = L.board_with([[4, 4, 1, "R"]])
	var r1: Dictionary = L.play(b, "B")
	assert_eq(L.count(r1.events, "lantern_lit"), 0)
	var end: Dictionary = _by_key(L.drawn(self, r1.steps, AnimationSteps.total_duration(r1.steps) + 0.2, r1.obstacles, C44))
	assert_true(end.has("OB08_r_open"), "open after the B match")
	assert_false(end.has("OB08_r_lit"), "not lit")
	var r2: Dictionary = L.play(b, "R")
	assert_eq(L.count(r2.events, "lantern_lit"), 1)
	var s: float = L.light_up_start(r2.steps)
	var mid: Dictionary = _by_key(L.drawn(self, r2.steps, s + 0.06, r2.obstacles, C44))
	assert_true(mid.has("OB08_r_open") and mid.has("OB08_r_lit"), "open fades to lit")


func test_IR271_T3_a_booster_that_takes_the_last_screen_hit_goes_to_open_not_lit() -> void:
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
	var r: Dictionary = {"steps": steps, "obstacles": obstacles}
	assert_false(_any_key_ends(r, C44, "_lit", AnimationSteps.total_duration(steps) + 1.0), "lit is never drawn")
	var end: Dictionary = _by_key(L.drawn(self, steps, AnimationSteps.total_duration(steps) + 0.2, obstacles, C44))
	assert_true(end.has("OB08_r_open"))


func test_IR271_T4_hp2_R_match_goes_closed_to_torn_without_lit() -> void:
	var r: Dictionary = L.play(L.board_with([[4, 4, 2, "R"]]), "R")
	assert_eq(L.count(r.events, "lantern_lit"), 0)
	assert_false(_any_key_ends(r, C44, "_lit", 1.5))
	var end: Dictionary = _by_key(L.drawn(self, r.steps, AnimationSteps.total_duration(r.steps) + 0.2, r.obstacles, C44))
	assert_true(end.has("OB08_r_torn"))


# ---------------------------------------------------------------- IR-272
func test_IR272_T1_closed_to_torn_cross_fades_over_0_12_s() -> void:
	var r: Dictionary = L.play(L.board_with([[4, 4, 2, "R"]]), "G")
	var s: float = L.hit_start(r.steps, C44)
	assert_gte(s, 0.0, "hit step for the lantern")
	var mid: Dictionary = _by_key(L.drawn(self, r.steps, s + 0.06, r.obstacles, C44))
	assert_eq(mid.size(), 2, "both pictures at 0.06 s")
	for k in ["OB08_r_closed", "OB08_r_torn"]:
		assert_almost_eq(float(mid.get(k, {}).get("alpha", -1.0)), 0.5, 0.03, k)
	var done: Dictionary = _by_key(L.drawn(self, r.steps, s + 0.12 + EPS, r.obstacles, C44))
	assert_eq(done.keys(), ["OB08_r_torn"])
	assert_almost_eq(float(done.get("OB08_r_torn", {}).get("alpha", -1.0)), 1.0, 0.001)
	var t: float = s - 0.05
	while t < s + 0.3:
		for p in L.drawn(self, r.steps, t, r.obstacles, C44):
			assert_lte(float(p.scale), 1.08 + 0.0001, "scale never above 1.08")
		t += 0.01


func test_IR272_T2_PROVISIONAL_OQ363a_hp3_lantern_blend_then_torn() -> void:
	var b: BoardModel = L.board_with([[4, 4, 3, "G"]])
	var r: Dictionary = L.play(b, "B")
	var s: float = L.hit_start(r.steps, C44)
	assert_gte(s, 0.0)
	var start: Dictionary = _by_key(L.drawn(self, r.steps, s, r.obstacles, C44))
	assert_almost_eq(float(start.get("OB08_g_closed", {}).get("alpha", -1.0)), 1.0, 0.001, "closed whole at the start of the fade")
	var done: Dictionary = _by_key(L.drawn(self, r.steps, s + 0.12 + EPS, r.obstacles, C44))
	assert_eq(done.size(), 2, "the blend pair after 0.12 s")
	for k in ["OB08_g_closed", "OB08_g_torn"]:
		assert_almost_eq(float(done.get(k, {}).get("alpha", -1.0)), 0.5, 0.001, k)
	var r2: Dictionary = L.play(b, "Y")
	var s2: float = L.hit_start(r2.steps, C44)
	var done2: Dictionary = _by_key(L.drawn(self, r2.steps, s2 + 0.12 + EPS, r2.obstacles, C44))
	assert_eq(done2.keys(), ["OB08_g_torn"], "out of the blend: torn alone")
	assert_almost_eq(float(done2.get("OB08_g_torn", {}).get("alpha", -1.0)), 1.0, 0.001)


func test_IR272_T3_two_lanterns_hit_by_one_match_start_30_ms_apart_in_reading_order() -> void:
	var r: Dictionary = L.play(L.board_with([[4, 4, 2, "R"], [4, 5, 2, "R"]]), "G")
	var a: float = L.hit_start(r.steps, C44)
	var c: float = L.hit_start(r.steps, Vector2i(4, 5))
	assert_gte(a, 0.0)
	assert_gte(c, 0.0)
	assert_almost_eq(c - a, 0.03, 0.0006, "(4,5) starts 30 ms after (4,4)")


func test_IR272_T4_the_fade_does_not_move_the_first_fall() -> void:
	var with_l: Dictionary = L.play(L.board_with([[4, 4, 2, "R"]]), "G")
	var plain_board: BoardModel = L.board_with([])
	var plain: Dictionary = L.play(plain_board, "G")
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
func test_IR273_T1_one_light_up_step_with_a_fade_then_a_float_of_about_one_cell() -> void:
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
	assert_between(float(u.duration), 0.47, 0.57 + EPS, "total about 0.52 s")
	assert_almost_eq(float(u.get("fade", -1.0)), 0.12, 0.0006, "open to lit in 0.12 s")
	assert_false(bool(u.get("blocks", true)), "never blocks")
	assert_false(u.has("glow") or u.has("sparkles"), "the procedural glow and sparkles of IR-121 are not used (OQ-361 a)")
	var f: Dictionary = u.get("float", {})
	assert_between(float(f.get("start", -1.0)), 0.115, 0.125, "float starts after the fade")
	assert_between(float(f.get("duration", -1.0)), 0.35, 0.45 + EPS, "float lasts about 0.4 s")
	assert_between(float(f.get("rise_cells", -1.0)), 0.9, 1.1, "rises about one cell")
	assert_almost_eq(float(f.get("alpha_to", -1.0)), 0.0, 0.0001, "ends fully transparent")


func test_IR273_T1_float_pictures_on_the_timeline_rise_and_fade() -> void:
	var r: Dictionary = L.play(L.board_with([[4, 4, 0, "R"]]), "R")
	var s: float = L.light_up_start(r.steps)
	assert_gte(s, 0.0)
	var fl: Variant = L.call_fn(self, L.PT, "lantern_floats_at", [r.steps, s + 0.12 + 0.2])
	assert_eq((fl as Array).size() if fl != null else 0, 1, "one floating picture at 0.32 s")
	if fl == null or (fl as Array).size() != 1:
		return
	var p: Dictionary = (fl as Array)[0]
	assert_eq(String(p.key), "OB08_r_lit")
	assert_eq(p.cell, C44)
	assert_gt(float(p.alpha), 0.0)
	assert_lt(float(p.alpha), 1.0)
	assert_gt(float(p.rise_cells), 0.0)
	var gone: Variant = L.call_fn(self, L.PT, "lantern_floats_at", [r.steps, s + 0.52 + 0.05])
	assert_eq((gone as Array).size() if gone != null else -1, 0, "removed after about 0.52 s")


func test_IR273_T2_the_lantern_is_removed_at_once_and_the_fall_does_not_wait_for_the_float() -> void:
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
	assert_lt(first_fall, 99.0, "a piece falls into the lantern's cell")
	assert_lte(first_fall, s + 0.12 + L.FRAME, "it starts without waiting for the float (IR-224)")
	var fl: Variant = L.call_fn(self, L.PT, "lantern_floats_at", [r.steps, first_fall + 0.25])
	assert_gt((fl as Array).size() if fl != null else 0, 0, "the float is still on screen when the fall lands")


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
	assert_almost_eq(AnimationSteps.total_duration(r.steps), L.end_without_float(r.steps), EPS, "the 0.52 s light-up adds nothing to the plan length")


func test_IR273_T5_a_screen_that_opens_but_is_not_lit_makes_no_float_and_no_lit_picture() -> void:
	var r: Dictionary = L.play(L.board_with([[4, 4, 1, "R"]]), "B")
	assert_true(L.light_up(r.steps).is_empty(), "no light_up step")
	assert_false(_any_key_ends(r, C44, "_lit", 1.5), "no lit picture in any frame")
