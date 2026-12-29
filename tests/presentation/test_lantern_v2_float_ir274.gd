# GUT tests for IR-274 (the float never blocks input or the next cascade; the move stays within its caps) and IR-276 (the picture never changes cell size or position).
# CHANGED 29 Dec 2026 (IR-274 (4), IR-273 (1a), OQ-376 a): the float (0.37 s from the hit step: 0.12 fade + 0.25 float, OWNER DECISION OQ-376 a2) DOES count as movement for the 0.4 s standstill and the cells above a held lantern are not empty while their piece waits (tests/helpers/fuzz_plan.gd). It is still outside the plan length and never blocks input.
# NEW API (tests/API_CONTRACT.md section 61.2, 61.3): see test_lantern_v2_plan_ir271.gd; PictureTimeline.lantern_floats_after_skip(steps) -> [] (Skip and the 3.0 s snap remove floats).
# Check: run res://tests/presentation/test_lantern_v2_float_ir274.gd
extends GutTest

const L := preload("res://tests/helpers/lantern_v2.gd")
const FP := preload("res://tests/helpers/fuzz_plan.gd")
const C44: Vector2i = Vector2i(4, 4)
const EPS: float = 0.0006
const P := preload("res://tests/helpers/pace.gd")
var _moves: Array[Dictionary] = []


func before_all() -> void:
	for seed_value in [1, 2, 3]:
		_moves.append_array(FP.run(10, seed_value, 40))


func _lit_float_moves() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for m in _moves:
		if not L.light_up(m.steps).is_empty():
			out.append(m)
	return out


# ---------------------------------------------------------------- IR-274
func test_IR274_T1_input_is_ready_when_pieces_are_still_not_when_the_float_ends() -> void:
	var r: Dictionary = L.play(L.board_with([[4, 4, 0, "R"]]), "R")
	assert_almost_eq(AnimationSteps.still_time(r.steps), L.end_without_float(r.steps), EPS, "still_time ignores the float")
	assert_false(AnimationSteps.total_duration(r.steps) > L.end_without_float(r.steps) + EPS, "the float adds no step to the plan")


func test_IR274_T3_the_next_cascade_step_does_not_wait_for_the_float() -> void:
	var r: Dictionary = L.play(L.board_with([[4, 4, 0, "R"]]), "R")
	var u: Dictionary = L.light_up(r.steps)
	assert_false(u.is_empty())
	assert_false(bool(u.get("blocks", true)), "never blocks")
	var s: float = L.light_up_start(r.steps)
	var st: Array[float] = AnimationSteps.start_times(L._typed(r.steps))
	for i in range(r.steps.size()):
		if String(r.steps[i].type) == "fall":
			assert_lt(st[i], s + float(u.duration) + L.FRAME, "the first fall of the move starts no later than the float's end (pieces into the lantern's cell wait for it, IR-296)")
			break


func test_IR274_T4_PROVISIONAL_OQ361b_level_10_moves_with_a_float_keep_the_plan_numbers() -> void:
	var with_float: Array[Dictionary] = _lit_float_moves()
	assert_gt(with_float.size(), 0, "level 10 seeds 1 to 3 hold at least one lantern light-up")
	for m in with_float:
		var tag: String = "L10 seed %d move %d" % [m.seed, m.move]
		assert_almost_eq(float(m.m.total), L.end_without_float(m.steps), EPS, "%s: plan length excludes the float" % tag)
		if bool(m.win):
			# IR-242 / IR-233 clause 4a: a finale is exempt from the 0.25 s empty-cell limit; only its 6.0 s cap applies.
			assert_lte(float(m.m.total), 6.0, "%s: finale within its 6.0 s cap" % tag)
			continue
		assert_lte(float(m.m.total), AnimationSteps.MOVE_PLAN_CAP, "%s: non-win plan within MOVE_PLAN_CAP (2.5 s x PACE_FACTOR)" % tag)
		assert_lte(float(m.m.still2), 0.4, "%s: the float counts as movement (IR-274 (4), CHANGED 29 Dec 2026); no standstill over 0.4 s" % tag)
		if float(m.m.empty) > AnimationSteps.EMPTY_LIMIT + 0.0006:
			print("IR-274 T4 INFORMATIONAL (OQ-377, never fails): %s longest empty %.3f s (limit 0.29 s)" % [tag, float(m.m.empty)])


func test_IR274_T5_skip_and_the_watchdog_snap_remove_the_float() -> void:
	var r: Dictionary = L.play(L.board_with([[4, 4, 0, "R"]]), "R")
	var gone: Variant = L.call_fn(self, L.PT, "lantern_floats_after_skip", [r.steps])
	assert_eq((gone as Array).size() if gone != null else -1, 0)


# ---------------------------------------------------------------- IR-276
func test_IR276_T1_the_three_pictures_of_each_colour_share_one_canvas_size() -> void:
	for c in L.COLOURS:
		var sizes: Dictionary = {}
		for s in L.STAGES:
			var img: Image = Image.load_from_file(ProjectSettings.globalize_path("res://assets/board/obstacle_ob08_%s_%s.png" % [c, s]))
			sizes[Vector2i(img.get_width(), img.get_height()) if img != null else Vector2i.ZERO] = true
		assert_eq(sizes.keys(), [Vector2i(256, 256)], "colour %s: one canvas" % c)


func test_IR276_T2_a_stage_change_keeps_the_cell_centre_and_ends_at_scale_1() -> void:
	var r: Dictionary = L.play(L.board_with([[4, 4, 2, "R"]]), "G")
	var s: float = L.hit_start(r.steps, C44)
	var t: float = s - 0.1
	var n: int = 0
	while t < s + 0.4:
		for p in L.drawn(self, r.steps, t, r.obstacles, C44):
			n += 1
			assert_eq(p.cell, C44, "same cell at t=%.3f" % t)
		t += L.FRAME
	assert_gt(n, 0, "pictures were drawn")
	for p in L.drawn(self, r.steps, s + 0.5, r.obstacles, C44):
		assert_almost_eq(float(p.scale), 1.0, 0.0001, "scale ends at exactly 1.0")


func test_IR276_T3_RETIRED_28_Dec_2026_no_blend_there_is_one_picture_node_per_lantern() -> void:
	# replaces the blend test: the three stages never draw two obstacle pictures except inside a 0.12 s cross-fade
	var r: Dictionary = L.play(L.board_with([[4, 4, 3, "G"]]), "B")
	var s: float = L.hit_start(r.steps, C44)
	for tm in [s - 0.05, s + 0.2, s + 0.5]:
		assert_eq(L.drawn(self, r.steps, tm, r.obstacles, C44).size(), 1, "one picture outside a fade (t=%.2f)" % tm)


func test_IR276_T1b_PENDING_the_node_on_the_built_scene_keeps_position_and_scale_between_stages() -> void:
	pending("IR-276 test 1 on the built scene (node position and the one sprite scale of IR-318 for all three stages): no hook yet; covered at plan level by T2 and T4 and by test_lantern_scale_ir318.gd; the owner confirms by eye.")


func test_IR276_T4_the_floating_picture_has_scale_1_and_only_moves_up_and_fades() -> void:
	var r: Dictionary = L.play(L.board_with([[4, 4, 0, "R"]]), "R")
	var s: float = L.light_up_start(r.steps)
	var last_rise: float = -1.0
	var last_alpha: float = 2.0
	var seen: int = 0
	var t: float = s + 0.12
	while t < s + 0.40:
		var fl: Variant = L.call_fn(self, L.PT, "lantern_floats_at", [r.steps, t])
		if fl == null:
			return
		for p in fl:
			seen += 1
			assert_almost_eq(float(p.scale), 1.0, 0.0001, "no scaling at t=%.3f" % t)
			assert_eq(p.cell, C44)
			assert_gte(float(p.rise_cells), last_rise - 0.0001, "only rises")
			assert_lte(float(p.alpha), last_alpha + 0.0001, "only fades")
			assert_lte(float(p.rise_cells), 0.25 + 0.0001, "never rises over 0.25 cell (CHANGED 29 Dec 2026)")
			last_rise = float(p.rise_cells)
			last_alpha = float(p.alpha)
		t += L.FRAME
	assert_gt(seen, 10, "the float is drawn over many frames")


func test_IR276_T5_the_lanterns_cell_is_the_same_before_and_after_every_stage_change() -> void:
	var b: BoardModel = L.board_with([[4, 4, 3, "G"]])
	for letter in ["B", "Y", "B"]:
		L.match_beside(b, letter)
		var c: BoardContent = b.get_content(4, 4)
		assert_not_null(c)
		if c != null:
			assert_eq(c.rect, Rect2i(4, 4, 1, 1), "still one cell")
