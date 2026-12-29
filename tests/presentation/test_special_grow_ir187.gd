# GUT tests for IR-187 (owner round 10 item 1, 24 Dec 2026; numbers other than the owner's PROVISIONAL, OQ-274): a NEW special (4-line Rocket, L/T/+ Firecracker, 2x2 Crane, 5-line Orb, and the
# specials of Orb + Rocket / Firecracker / Crane and Crane + Crane's extra Crane) appears at scale 0.4 and grows to 1.0 in 0.35 s with ONE ease-out tween (peak at most 1.04), the other pieces of the
# match GLIDE into its cell over 0.15 s (no pop to 120%), fx_spark glows once (at most 0.35 s), and for 0.5 s after it appears there is no idle pulse, squash or bounce. Finale Rockets are not grown.
# NEW API (tests/API_CONTRACT.md section 49.1):
#   AnimationSteps.GROW_FROM = 0.4, GROW_TIME = 0.35, GROW_PEAK_MAX = 1.04, GLIDE_TIME = 0.15, QUIET_TIME = 0.5
#   AnimationSteps.grow_scale(t) -> float, AnimationSteps.grow_scale_cut(t, cut_at) -> float, AnimationSteps.glide_pos(from: Vector2i, to: Vector2i, t) -> Vector2
#   plan: a match-made "special" step starts WITH its clear step and holds "grow" {"from", "duration", "peak"}, "quiet_until" 0.5; the clear step holds "glide_to", "glide_cells", no "scale_keys", duration 0.15;
#   one "spark" step per special; a converted special's fire step holds "grow" and idle_pulse.starts_after 0.5; PictureTimeline.moving_at lists "glide:<cell>" with "pos".
# Check: run res://tests/presentation/test_special_grow_ir187.gd.
extends GutTest

const R3 := preload("res://tests/helpers/round3.gd")
const R10 := preload("res://tests/helpers/round10.gd")
const PA := preload("res://tests/helpers/picture_api.gd")
const JM := preload("res://tests/helpers/juice_moves.gd")
const NA := preload("res://tests/helpers/new_api.gd")
const P := preload("res://tests/helpers/pace.gd")   # CHANGED 28 Dec 2026 (IR-285): growth 0.35 s is read 0.40 s, glide 0.15 s is read 0.17 s
const BB := preload("res://tests/helpers/board_builder.gd")
const FRAME: float = 1.0 / 60.0
const EPS: float = 0.0005


func _grow(t: float) -> float:
	if not R3.need(self, "grow_scale"):
		return -999.0
	return float(NA.call_static(self, R3.AS_PATH, "grow_scale", [t]))


func _const(name: String) -> float:
	var m: Dictionary = NA.script(R3.AS_PATH).get_script_constant_map()
	if not m.has(name):
		fail_test("missing API: AnimationSteps.%s (tests/API_CONTRACT.md section 49.1)" % name)
		return -999.0
	return float(m[name])


## The match-made special step of a plan and the clear step before it (both indexes), or [-1, -1].
func _pair(steps: Array) -> Array[int]:
	for i in range(steps.size()):
		if steps[i].type == "special" and not bool(steps[i].get("finale", false)):
			for j in range(i - 1, -1, -1):
				if steps[j].type == "clear":
					return [j, i]
	return [-1, -1]


func test_IR187_the_numbers_and_the_curve_are_the_owners() -> void:
	assert_almost_eq(_const("GROW_FROM"), 0.4, EPS)
	assert_almost_eq(_const("GROW_TIME"), P.s(0.35), 0.004)
	assert_lte(_const("GROW_PEAK_MAX"), 1.04 + EPS)
	assert_almost_eq(_const("GLIDE_TIME"), P.s(0.15), 0.004)
	assert_almost_eq(_const("QUIET_TIME"), 0.5, EPS)
	assert_almost_eq(_grow(0.0), 0.4, 0.02, "starts at 0.4")
	assert_gte(_grow(0.175), 0.70, "at half time it is at least 0.70")
	assert_almost_eq(_grow(P.s(0.35)), 1.0, 0.005, "1.0 at 0.40 s (IR-285)")
	assert_almost_eq(_grow(0.5), 1.0, EPS, "and stays 1.0")
	var peak: float = 0.0
	var prev: float = _grow(0.0)
	var drops: int = 0
	var t: float = 0.0
	while t <= P.s(0.35) + 0.0001:
		var v: float = _grow(t)
		peak = maxf(peak, v)
		if v < prev - 0.0001:
			drops += 1
		prev = v
		t += 0.005
	assert_lte(peak, 1.04 + EPS, "one small overshoot at most (4%)")
	assert_lte(drops, 40, "the only decrease is the single overshoot settling back (no wobble)")
	var ups_after_peak: int = 0
	var going_down: bool = false
	prev = _grow(0.0)
	t = 0.005
	while t <= P.s(0.35) + 0.0001:
		var v2: float = _grow(t)
		if v2 < prev - 0.0001:
			going_down = true
		elif going_down and v2 > prev + 0.0001:
			ups_after_peak += 1
		prev = v2
		t += 0.005
	assert_eq(ups_after_peak, 0, "no second overshoot: once it settles down it never rises again")


func test_IR187_T1_a_four_line_rocket_plan_grows_with_its_clear_and_nothing_pops() -> void:
	var m: Dictionary = R10.making("rocket")
	var r: Dictionary = R3.check_events(self, m.build, m.move, "4-line")
	var p: Array[int] = _pair(r.steps)
	assert_ne(p[0], -1, "a clear step and a special step")
	if p[0] < 0:
		return
	var st: Array[float] = R3.starts(r.steps)
	var sp: Dictionary = r.steps[p[1]]
	assert_almost_eq(st[p[1]], st[p[0]], FRAME, "the special's picture appears in the frame the match starts to clear (t0)")
	var grow: Dictionary = sp.get("grow", {})
	assert_almost_eq(float(grow.get("from", -1.0)), 0.4, EPS, "grows from 0.4")
	assert_almost_eq(float(grow.get("duration", -1.0)), P.s(0.35), 0.004, "in 0.40 s (IR-285)")
	assert_lte(float(grow.get("peak", 9.0)), 1.04 + EPS, "peak at most 1.04")
	assert_almost_eq(float(sp.get("quiet_until", -1.0)), 0.5, EPS, "quiet until 0.5 s after it appears")
	assert_gte(R10.first_of(r.steps, "spark"), 0, "an fx_spark step")
	assert_gte(PA.plan_end(r.steps), st[p[0]] + P.s(0.35) - 0.004, "the plan ends no earlier than t0 + 0.40 s")
	assert_lte(PA.plan_end(r.steps), 3.0 + EPS)


func test_IR187_T2_the_other_pieces_glide_in_0_15_s_without_a_pop_and_go_at_t0_plus_0_15() -> void:
	var m: Dictionary = R10.making("rocket")
	var r: Dictionary = R3.play(m.build, m.move)
	var p: Array[int] = _pair(r.steps)
	if p[0] < 0:
		fail_test("no clear / special pair")
		return
	var clear: Dictionary = r.steps[p[0]]
	var special_cell: Vector2i = R10.made_cell(r.events)
	assert_eq(clear.get("glide_to", Vector2i(-9, -9)), special_cell, "the clear step glides to the special's cell")
	assert_false(clear.has("scale_keys"), "no pop to 120% (CHANGED 27 Dec 2026: the shrink of the last 0.05 s is the `glide_fade` key, not scale_keys)")
	var fade: Dictionary = clear.get("glide_fade", {})
	assert_false(fade.is_empty(), "the clear step holds `glide_fade` (IR-187 (3), OQ313)")
	assert_almost_eq(float(fade.get("start", -1.0)), 0.10, EPS, "the fade starts at 0.10 s of the glide (the last 0.05 s)")
	assert_almost_eq(float(fade.get("duration", -1.0)), 0.05, EPS, "and lasts 0.05 s")
	assert_almost_eq(float(fade.get("scale_to", -1.0)), 0.6, EPS, "scale 1.0 to 0.6")
	assert_almost_eq(float(fade.get("alpha_to", -1.0)), 0.0, EPS, "alpha 1 to 0")
	assert_almost_eq(float(clear.duration), P.s(0.15), 0.004, "removed at t0 + 0.17 s (IR-285)")
	var glide: Array = clear.get("glide_cells", [])
	var want: Array = []
	for c in clear.cells:
		if c != special_cell:
			want.append(c)
	assert_eq(glide.size(), want.size(), "the 3 other pieces glide")
	for c in want:
		assert_true(glide.has(c), "%s glides" % c)
	if not R3.need(self, "glide_pos"):
		return
	var from: Vector2i = want[0]
	var prev_d: float = 99.0
	var t: float = 0.0
	while t <= 0.15 + 0.0001:
		var pos: Vector2 = NA.call_static(self, R3.AS_PATH, "glide_pos", [from, special_cell, t])
		var d: float = pos.distance_to(Vector2(special_cell))
		assert_lte(d, prev_d + 0.0001, "the glide never moves away from the cell (no overshoot)")
		prev_d = d
		t += 0.005
	assert_eq(NA.call_static(self, R3.AS_PATH, "glide_pos", [from, special_cell, 0.0]), Vector2(from), "starts on its own cell")
	assert_lt((NA.call_static(self, R3.AS_PATH, "glide_pos", [from, special_cell, P.s(0.15)]) as Vector2).distance_to(Vector2(special_cell)), 0.02, "ends on the special's cell")
	# the timeline: gliders are moving copies with scale 1.0 until t0 + 0.15 s, then gone
	if not PA.need(self, "moving_at"):
		return
	var t0: float = R3.starts(r.steps)[p[0]]
	var mid: Array = PA.moving_at(r.steps, t0 + 0.07, r.before)
	var gliders: int = 0
	for mv in mid:
		if String(mv.get("id", "")).begins_with("glide:"):
			gliders += 1
			assert_almost_eq(float(mv.get("scale", 0.0)), 1.0, EPS, "a gliding piece keeps scale 1.0 (no pop)")
			assert_true(mv.has("pos"), "and reports its position")
	assert_eq(gliders, want.size(), "the 3 gliders are moving copies at t0 + 0.07 s")
	for mv in PA.moving_at(r.steps, t0 + P.s(0.15) + 0.01, r.before):
		assert_false(String(mv.get("id", "")).begins_with("glide:"), "none after t0 + 0.15 s")


func test_IR187_T3_one_fx_spark_per_special_at_most_0_35_s_pooled_and_it_delays_nothing() -> void:
	for kind in ["rocket", "firecracker", "crane", "orb"]:
		var m: Dictionary = R10.making(kind)
		var r: Dictionary = R3.check_events(self, m.build, m.move, kind)
		var made: Vector2i = R10.made_cell(r.events)
		assert_ne(made, Vector2i(-1, -1), "%s: a special is made" % kind)
		var sparks: Array = R3.of_type(r.steps, "spark")
		assert_eq(sparks.size(), 1, "%s: one spark step" % kind)
		if sparks.size() == 1:
			var s: Dictionary = sparks[0]
			assert_eq(s.get("cell", Vector2i(-9, -9)), made, "%s: on the special's cell" % kind)
			assert_lte(float(s.get("duration", 9.0)), P.s(0.35) + 0.004, "%s: at most 0.40 s (IR-285)" % kind)
			assert_eq(String(s.get("art", "")), "fx_spark", "%s: the fx_spark picture from assets/fx" % kind)
			assert_false(bool(s.get("blocks", true)), "%s: an effect, it holds nothing back" % kind)
			var p: Array[int] = _pair(r.steps)
			assert_almost_eq(R3.starts(r.steps)[R3.idx(r.steps, "spark")[0]], R3.starts(r.steps)[p[1]], FRAME, "%s: starts at t0" % kind)
		var made_steps: int = 0
		for s2 in r.steps:
			if s2.type == "special":
				made_steps += 1
				assert_true(s2.has("grow"), "%s: the special step grows" % kind)
		assert_eq(made_steps, 1, "%s: one special step" % kind)


func test_IR187_T4_no_squash_or_bounce_on_the_special_cell_during_the_first_half_second() -> void:
	for kind in ["rocket", "firecracker", "crane", "orb"]:
		var m: Dictionary = R10.making(kind)
		var r: Dictionary = R3.play(m.build, m.move)
		var p: Array[int] = _pair(r.steps)
		var made: Vector2i = R10.made_cell(r.events)
		if p[0] < 0:
			fail_test("%s: no pair" % kind)
			continue
		var st: Array[float] = R3.starts(r.steps)
		var t0: float = st[p[1]]
		for i in range(r.steps.size()):
			var s: Dictionary = r.steps[i]
			if st[i] < t0 + 0.5 - EPS and (s.type == "squash" or s.type == "thud" or s.type == "bounce" or s.type == "hint_wiggle"):
				var cells: Array = s.get("cells", [])
				if s.has("cell"):
					cells = cells + [s.cell]
				assert_false(cells.has(made), "%s: no %s step on the special's cell before t0 + 0.5 s (step %d starts at %.2f)" % [kind, s.type, i, st[i] - t0])
		for s3 in r.steps:
			if s3.type == "fall":
				for mv in s3.moves:
					assert_ne(mv.to, made, "%s: nothing falls onto the special's cell" % kind)


func test_IR187_T5_orb_combos_grow_each_converted_special_from_its_own_landing() -> void:
	var tokens: Dictionary = {"O": [[4, 4]], "R|": [[5, 4]], "R": [[1, 6], [4, 3], [7, 2]]}
	var r: Dictionary = R3.check_events(self, R3.builder(tokens), R3.swap_move(Vector2i(4, 4), Vector2i(5, 4)), "orb + rocket x3")
	var st: Array[float] = R3.starts(r.steps)
	var fires: Array[int] = R3.idx(r.steps, "fire", "rocket_fire")
	assert_eq(fires.size(), 3)
	var last_growth_end: float = 0.0
	for i in fires:
		var s: Dictionary = r.steps[i]
		var grow: Dictionary = s.get("grow", {})
		assert_false(s.has("pop_in"), "no 1.2 pop-in any more")
		assert_almost_eq(float(grow.get("from", -1.0)), 0.4, EPS, "rocket at %s grows from 0.4" % s.cell)
		assert_almost_eq(float(grow.get("duration", -1.0)), P.s(0.35), 0.004, "in 0.40 s (IR-285)")
		assert_lte(float(grow.get("peak", 9.0)), 1.04 + EPS, "no 1.2 peak")
		assert_gte(float(s.get("idle_pulse", {}).get("starts_after", -1.0)), 0.5 - EPS, "no pulse for 0.5 s after its own landing")
		last_growth_end = maxf(last_growth_end, float(s.get("visible_from", 0.0)) + P.s(0.35))
	if not fires.is_empty():
		assert_gte(st[fires[0]], last_growth_end - 0.002, "the first fire starts at or after the last growth's end")
	assert_lte(JM.total(r.steps), P.s(3.0) + EPS, "the whole plan is at most 3.45 s (IR-285)")
	# Orb + Crane: converted Cranes grow too; Crane + Crane's extra Crane grows
	var oc: Dictionary = JM.run("orb_crane")
	var takeoffs: Array = []
	for s in JM.of_type(oc.steps, "fire"):
		if bool(s.get("from_slot", false)):
			takeoffs.append(s)
	var plain_cranes: int = 0
	for s in takeoffs:
		if not (s as Dictionary).has("grow"):
			plain_cranes += 1
	assert_eq(plain_cranes, 0, "Orb + Crane: every converted Crane grows (%d of %d do not)" % [plain_cranes, takeoffs.size()])
	assert_gt(takeoffs.size(), 0, "Orb + Crane has converted Cranes")
	var cc: Dictionary = JM.run("crane_crane")
	var extras: Array = JM.of_type(cc.steps, "special")
	assert_gt(extras.size(), 0, "Crane + Crane makes an extra Crane (a special step)")
	for s in extras:
		assert_true((s as Dictionary).has("grow"), "Crane + Crane: the extra Crane grows")


# CHANGED 26 Dec 2026 (OQ-304, IR-217): in a real move no beam can reach a special made in the same move; this test is a hand-built plan (grow_scale_cut) for the view only and stays valid unchanged.
func test_IR187_T6_a_hit_inside_the_growth_ends_it_in_that_frame() -> void:
	if not R3.need(self, "grow_scale_cut"):
		return
	for cut in [0.1, 0.2, 0.3]:
		var before: float = float(NA.call_static(self, R3.AS_PATH, "grow_scale_cut", [cut - 0.01, cut]))
		assert_almost_eq(before, _grow(cut - 0.01), EPS, "before the contact the curve is unchanged")
		assert_almost_eq(float(NA.call_static(self, R3.AS_PATH, "grow_scale_cut", [cut, cut])), 1.0, EPS, "from the contact frame the scale is exactly 1.0")
		assert_almost_eq(float(NA.call_static(self, R3.AS_PATH, "grow_scale_cut", [cut + 0.2, cut])), 1.0, EPS, "and stays")


func test_IR187_T7_plain_matches_still_pop_and_finale_rockets_do_not_grow() -> void:
	var plain: Dictionary = JM.run("plain")
	for c in JM.of_type(plain.steps, "clear"):
		assert_eq((c.get("scale_keys", []) as Array).size(), 4, "a plain 3-match keeps the 120% pop (IR-146)")
		assert_lte(float(c.duration), 0.12 + EPS)
		assert_false(c.has("glide_to"), "and no glide")
	var dirs: Array = ["rocket_row", "rocket_col"]
	var cells: Array = [Vector2i(0, 0), Vector2i(1, 1)]
	var f: Dictionary = PA.finale_plan(func() -> BoardModel:
		var b: BoardModel = BB.blank(9, 9, 1)
		b.palette = BB.spread_palette()
		b.moves = 2
		return b, dirs, cells)
	var n: int = 0
	for s in f.steps:
		if s.type == "special" and bool(s.get("finale", false)):
			n += 1
			assert_false(s.has("grow"), "a finale Rocket appears at 1.0 with no growth (IR-183)")
	assert_eq(n, 2)


func test_IR187_T8_events_boards_and_coins_equal_the_logic_only_result() -> void:
	for kind in ["rocket", "firecracker", "crane", "orb"]:
		var m: Dictionary = R10.making(kind)
		R3.check_events(self, m.build, m.move, "%s made" % kind)
	for id in ["orb_rocket", "orb_firecracker", "orb_crane", "crane_crane"]:
		JM.assert_events_unchanged(self, id)


# ---------------------------------------------------------------- the built board view (frames recorded on the screen)

func test_IR187_T9_on_the_screen_the_rocket_grows_0_4_to_1_0_the_others_glide_and_nothing_pulses_for_half_a_second() -> void:
	var m: Dictionary = R10.making("rocket")
	var s: Dictionary = R10.scene_on(self, m.build.call())
	var rec: Dictionary = await R10.play_recorded(self, s, m.move, 3.0)
	var made: Vector2i = R10.made_cell(rec.events)
	assert_ne(made, Vector2i(-1, -1))
	var view: GreyboxBoardView = s.view
	var centre: Vector2 = BoardInput.cell_center(made, view.cell_size)
	var series: Array[Vector2] = []   # (time, scale) of the Rocket picture
	var node: Node2D = null
	for f in rec.frames:
		for id in f.pics:
			var pic: Dictionary = f.pics[id]
			if String(pic.kind).begins_with("rocket") and (pic.pos as Vector2).distance_to(centre) < 1.0 and bool(pic.visible):
				series.append(Vector2(f.t, pic.scale))
				node = pic.node
	assert_gt(series.size(), 10, "the Rocket picture is on its cell (%s)" % made)
	if series.size() < 10:
		return
	var t_a: float = series[0].x
	assert_almost_eq(series[0].y, 0.4, 0.08, "in the first frame it is at about 0.4 (got %.2f)" % series[0].y)
	var peak: float = 0.0
	var prev: float = series[0].y
	var after_peak_rise: int = 0
	var past: bool = false
	for p in series:
		peak = maxf(peak, p.y)
		if p.y < prev - 0.0005:
			past = true
		elif past and p.y > prev + 0.0005 and p.x - t_a < 0.4:
			after_peak_rise += 1
		prev = p.y
		var rel: float = p.x - t_a
		if rel >= 0.20 and rel <= 0.22:
			assert_gte(p.y, 0.70, "at about 0.21 s (half the 0.40 s growth, IR-285) the scale is at least 0.70")
		if rel >= 0.42 and rel <= 0.47:
			assert_almost_eq(p.y, 1.0, 0.002, "from 0.35 s to 0.5 s the scale is exactly 1.0 (no pulse yet), t=%.3f" % rel)
		if rel > 0.5 and rel <= 1.0:
			assert_between(p.y, 0.999, 1.031, "after 0.5 s the pulse stays within 1.00 to 1.03")
	assert_lte(peak, 1.04 + 0.005, "the largest scale is at most 1.04 (got %.3f)" % peak)
	assert_eq(after_peak_rise, 0, "no wobble in the growth")
	# gliders (CHANGED 26 Dec 2026, IR-223 (2)): the three other R pictures are DYING pictures, read from the group dying_pictures (frame.dying), scale 1.0 while they move to the special's cell, gone after 0.15 s
	var glide_ids: Dictionary = {}
	for f in rec.frames:
		if float(f.t) < t_a - 0.001:
			continue
		for id in f.dying:
			var pic: Dictionary = f.dying[id]
			if String(pic.kind) == "plain" and String(pic.color) == "R" and bool(pic.visible):
				glide_ids[id] = true
	var min_dist: Dictionary = {}
	var max_scale: Dictionary = {}
	for f in rec.frames:
		if float(f.t) > t_a + AnimationSteps.GLIDE_TIME - 0.01:
			break
		for id in glide_ids:
			if f.dying.has(id):
				var pic2: Dictionary = f.dying[id]
				min_dist[id] = minf(float(min_dist.get(id, 9999.0)), (pic2.pos as Vector2).distance_to(centre))
				max_scale[id] = maxf(float(max_scale.get(id, 0.0)), float(pic2.scale))
	var arrived: int = 0
	for id in min_dist:
		if float(min_dist[id]) < view.cell_size * 0.25:
			arrived += 1
		assert_lte(float(max_scale[id]), 1.001, "a gliding piece never pops above 1.0")
	assert_gte(arrived, 3, "the three other pieces reach the special's cell")
	# CHANGED 27 Dec 2026 (IR-187 (3b), OQ-313 i, frame tolerance): a glider is freed only in the first rendered frame at or after t0 + 0.15 s (on the linear fade its alpha there is at most 0.05 and its scale at most 0.7,
	# so a freeing frame at or after t0 + 0.15 s is never above either); the last rendered frame before has alpha at most 0.34 (one 1/60 s frame of the 0.05 s fade). No 0.05 bound on that last frame.
	var last_seen: Dictionary = {}
	var last_idx: Dictionary = {}
	for k in range(rec.frames.size()):
		var f: Dictionary = rec.frames[k]
		var rel_t: float = float(f.t) - t_a
		for id in glide_ids:
			if f.dying.has(id) and bool(f.dying[id].visible):
				last_seen[id] = f.dying[id]
				last_idx[id] = k
				if rel_t >= 0.0 and rel_t <= 0.09:
					assert_almost_eq(float(f.dying[id].scale), 1.0, 0.002, "a glider keeps scale 1.0 until the last 0.05 s (t0 + %.3f)" % rel_t)
					assert_almost_eq(float(f.dying[id].alpha), 1.0, 0.002, "and alpha 1 (t0 + %.3f)" % rel_t)
	for id in last_seen:
		var k2: int = int(last_idx[id])
		var seen_t: float = float(rec.frames[k2].t)
		assert_lte(float(last_seen[id].alpha), 0.34 + 1e-4, "the last rendered frame of a glider has alpha at most 0.34 (got %.3f)" % float(last_seen[id].alpha))
		assert_lt(seen_t, t_a + P.s(0.15) + 0.004, "the last frame showing the glider is before t0 + 0.15 s (t0 + %.4f)" % (seen_t - t_a))
		if k2 + 1 < rec.frames.size():
			var free_t: float = float(rec.frames[k2 + 1].t)
			assert_gte(free_t, t_a + P.s(0.15) - 0.004, "the glider is freed in the first frame at or after t0 + 0.15 s, never earlier (freed at t0 + %.4f)" % (free_t - t_a))
			var alpha_free: float = clampf(1.0 - (free_t - t_a - 0.10) / 0.05, 0.0, 1.0)
			var scale_free: float = 1.0 - 0.4 * (1.0 - alpha_free)
			assert_lte(alpha_free, 0.05 + 1e-4, "nothing is freed above alpha 0.05 (fade value in the freeing frame %.3f)" % alpha_free)
			assert_lte(scale_free, 0.7 + 1e-4, "nor above scale 0.7 (%.3f)" % scale_free)
	for f in rec.frames:
		if float(f.t) < t_a + P.s(0.15) + 0.045:
			continue
		var left: int = 0
		for id in f.dying:
			if String(f.dying[id].kind) == "plain" and String(f.dying[id].color) == "R" and bool(f.dying[id].visible):
				left += 1
		assert_eq(left, 0, "t=%.3f: the dying_pictures group holds no glider after t0 + 0.15 s" % float(f.t))
	# the gliding pictures sit below every live piece and the special is above them (the fade layer lies under the live layer)
	var checked_order: int = 0
	for f in rec.frames:
		if float(f.t) > t_a + AnimationSteps.GLIDE_TIME - 0.01:
			break
		for gid in f.dying:
			var g: Dictionary = f.dying[gid]
			if String(g.kind) != "plain" or not bool(g.visible):
				continue
			for lid in f.pics:
				var l: Dictionary = f.pics[lid]
				if bool(l.visible) and String(l.kind).begins_with("rocket") and (l.pos as Vector2).distance_to(centre) < 1.0:
					checked_order += 1
					assert_true(int(g.z) < int(l.z) or (int(g.z) == int(l.z) and int(g.index) < int(l.index)), "t=%.3f: a glider is drawn below the special" % float(f.t))
	assert_gt(checked_order, 0, "some frame shows a glider and the special together")
	if node != null and is_instance_valid(node):
		assert_lte(MotionRegistry.active_count(node, &"scale"), 1, "one tween per property")
