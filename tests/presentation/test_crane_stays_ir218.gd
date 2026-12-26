# GUT tests for IR-218 (26 Dec 2026, plan P1a): a Paper Crane never leaves the screen between its swap, bump or hit and its flight; the logic emptying its cell,
# and a piece falling into that cell, do not remove its picture. PRESENTATION ONLY. The take-off start time is NOT tested (OQ-306 (a)).
# NEW API (tests/API_CONTRACT.md section 55): PictureTimeline.all_pictures_at, GreyboxBoardView.picture_states (layers standing / waiting / moving / flying).
# Check: run res://tests/presentation/test_crane_stays_ir218.gd
extends GutTest

const SF := preload("res://tests/helpers/specials_frames.gd")
const MS := preload("res://tests/helpers/made_special.gd")
const R3 := preload("res://tests/helpers/round3.gd")
const PA := preload("res://tests/helpers/picture_api.gd")
const JM := preload("res://tests/helpers/juice_moves.gd")
const FRAME: float = 1.0 / 60.0
const GAP_LIMIT: float = 0.05


func _crane_orb_plan() -> Dictionary:
	return R3.play(func() -> BoardModel: return MS.crane_orb(), R3.swap_move(Vector2i(2, 6), Vector2i(2, 7)))


## Stretches of the plan from 0 to the Crane's first flying frame (or to `until` when given) where no Crane picture is on screen.
func _assert_no_gap(r: Dictionary, label: String, until_name: String = "") -> Array[Dictionary]:
	var frames: Array[Dictionary] = SF.plan_frames(r.steps, r.before)
	var fly: float = SF.first_layer(frames, "crane", "flying")
	assert_lt(fly, INF, "%s: a Crane flies" % label)
	var to_t: float = fly if fly < INF else SF.step_start(r.steps, "fire", "crane_takeoff")
	if until_name != "":
		to_t = maxf(to_t, SF.step_start(r.steps, "fire", until_name))
	var worst: float = SF.longest_without(frames, "crane", 0.0, to_t)
	assert_lte(worst, GAP_LIMIT, "%s: the longest stretch with no Crane picture is %.3f s (limit 0.05 s, target 0)" % [label, worst])
	return frames


# ---------------------------------------------------------------- 1
func test_IR218_T1_crane_swapped_into_a_made_orb_has_no_gap_and_its_lifted_copy_survives_the_fall() -> void:
	var r: Dictionary = _crane_orb_plan()
	if not SF.need_plan(self, "all_pictures_at"):
		return
	var frames: Array[Dictionary] = SF.plan_frames(r.steps, r.before)
	var landing: float = SF.step_start(r.steps, "fire", "crane_landing")
	assert_gte(landing, 0.0, "the plan has the Crane's landing")
	var worst: float = SF.longest_without(frames, "crane", 0.0, landing)
	assert_lte(worst, GAP_LIMIT, "the longest stretch from the swap to the landing with no Crane picture is %.3f s (expected 0)" % worst)
	var take: float = SF.first_layer(frames, "crane", "flying")
	assert_lt(take, INF, "the Crane flies")
	# the lifted copy: one picture, the same id in every frame from its first appearance to the take-off, across the fall (2,6)->(2,7)
	var ids: Dictionary = {}
	var first_wait: float = SF.first_layer(frames, "crane", "waiting")
	assert_lt(first_wait, INF, "the Crane has a lifted copy (layer 'waiting')")
	for f in frames:
		if float(f.t) < first_wait - SF.EPS or float(f.t) >= take - SF.EPS:
			continue
		var waiting: int = 0
		for p in f.pics:
			if String(p.kind) == "crane" and String(p.layer) == "waiting":
				ids[p.id] = true
				waiting += 1
		assert_eq(waiting, 1, "t=%.3f: exactly one lifted Crane copy until its take-off" % float(f.t))
		if get_fail_count() > 5:
			return
	assert_eq(ids.size(), 1, "the lifted copy keeps one picture id from the swap to the take-off (the fall frees no Crane picture): ids %s" % str(ids.keys()))
	var fall_i: int = -1
	for i in range(r.steps.size()):
		if r.steps[i].type == "fall":
			for m in r.steps[i].moves:
				if m["from"] == Vector2i(2, 6) and m["to"] == Vector2i(2, 7):
					fall_i = i
	assert_gte(fall_i, 0, "the plan has the Orb's fall (2,6)->(2,7)")


func test_IR218_T1_view_the_built_scene_shows_a_crane_in_every_frame_until_its_flight() -> void:
	var rec: Dictionary = await SF.record_view(self, MS.crane_orb(), R3.swap_move(Vector2i(2, 6), Vector2i(2, 7)))
	if rec.is_empty():
		return
	var take: float = SF.first_layer(rec.frames, "crane", "flying")
	assert_lt(take, INF, "a Crane flies in the real view")
	var worst: float = SF.longest_without(rec.frames, "crane", 0.0, minf(take, 6.0))
	assert_lte(worst, GAP_LIMIT, "real view: longest stretch with no Crane picture before the flight is %.3f s" % worst)


# ---------------------------------------------------------------- 2
func test_IR218_T2_no_crane_picture_is_freed_full_size_and_opaque_except_in_the_take_off_frame() -> void:
	var r: Dictionary = _crane_orb_plan()
	if not SF.need_plan(self, "all_pictures_at"):
		return
	var frames: Array[Dictionary] = SF.plan_frames(r.steps, r.before)
	for k in range(1, frames.size()):
		var now_ids: Dictionary = {}
		var flying_now: bool = false
		for p in frames[k].pics:
			if String(p.kind) == "crane":
				now_ids[p.id] = true
				if String(p.layer) == "flying":
					flying_now = true
		for p in frames[k - 1].pics:
			if String(p.kind) != "crane" or now_ids.has(p.id):
				continue
			var full: bool = float(p.get("scale", 1.0)) >= 0.9 and float(p.get("alpha", 1.0)) >= 0.999
			if full and not flying_now:
				fail_test("t=%.3f: a Crane picture (%s, layer %s) disappears at full size and opaque with no flying picture in the same frame" % [float(frames[k].t), str(p.id), str(p.layer)])
				return
	pass_test("no Crane picture vanished at full size outside the take-off frame")


# ---------------------------------------------------------------- 3
func test_IR218_T3_crane_swapped_with_a_plain_piece_flies_alone_with_no_gap_and_leaves_only_its_lifted_copy() -> void:
	var r: Dictionary = R3.play(R3.builder({"GC": [[2, 6]]}), R3.swap_move(Vector2i(2, 6), Vector2i(2, 7)))
	if not SF.need_plan(self, "all_pictures_at"):
		return
	var frames: Array[Dictionary] = _assert_no_gap(r, "Crane + plain, no match")
	var take: float = SF.first_layer(frames, "crane", "flying")
	var slide_end: float = SF.step_end(r.steps, "swap")
	for f in frames:
		if float(f.t) < slide_end + SF.EPS or float(f.t) >= take - SF.EPS:
			continue
		for p in f.pics:
			if String(p.kind) == "crane":
				assert_ne(String(p.layer), "standing", "t=%.3f: after the slide the cell the Crane left holds no standing Crane, only its lifted copy" % float(f.t))
		if get_fail_count() > 4:
			return


# ---------------------------------------------------------------- 4
func test_IR218_T4_crane_plus_rocket_combo_keeps_both_specials_and_the_crane_has_no_gap() -> void:
	var p: Dictionary = PA.crane_rocket()
	if not SF.need_plan(self, "all_pictures_at"):
		return
	var frames: Array[Dictionary] = _assert_no_gap(p, "Crane + Rocket")
	var take: float = SF.first_layer(frames, "crane", "flying")
	var worst_rocket: float = SF.longest_without(frames, "rocket_col", 0.0, take)
	assert_lte(worst_rocket, GAP_LIMIT, "the swapped Rocket is on screen until the Crane takes off too (IR-182): longest absence %.3f s" % worst_rocket)


# ---------------------------------------------------------------- 5
func test_IR218_T5_a_rocket_beam_hits_a_crane_then_the_column_falls_into_its_cell_no_gap_to_flight() -> void:
	var r: Dictionary = R3.play(R3.builder({"B|": [[4, 8]], "GC": [[4, 5]]}), R3.tap_move(Vector2i(4, 8)))
	if not SF.need_plan(self, "all_pictures_at"):
		return
	var frames: Array[Dictionary] = _assert_no_gap(r, "Rocket hits a Crane")
	var contact: float = SF.step_start(r.steps, "fire", "rocket_fire")
	var react: float = SF.step_start(r.steps, "fire", "crane_takeoff")
	assert_gte(contact, 0.0, "a Rocket fires")
	assert_gte(react, 0.0, "the hit Crane takes off")
	var worst: float = SF.longest_without(frames, "crane", contact, react)
	assert_lte(worst, GAP_LIMIT, "from the beam's contact to the flight the Crane is on screen (longest absence %.3f s); the lift does not cut the flinch short" % worst)


# ---------------------------------------------------------------- 6
func test_IR218_T6_events_board_and_coins_equal_the_logic_only_result_and_the_move_ends_by_3_s() -> void:
	var cases: Array = [
		["crane + orb made", R3.builder({}), R3.swap_move(Vector2i(2, 6), Vector2i(2, 7))],
		["crane + plain", R3.builder({"GC": [[2, 6]]}), R3.swap_move(Vector2i(2, 6), Vector2i(2, 7))],
		["rocket hits crane", R3.builder({"B|": [[4, 8]], "GC": [[4, 5]]}), R3.tap_move(Vector2i(4, 8))],
	]
	cases[0][1] = func() -> BoardModel: return MS.crane_orb()
	for c in cases:
		var r: Dictionary = R3.check_events(self, c[1], c[2], String(c[0]))
		assert_lte(JM.total(r.steps), 3.0 + SF.EPS, "%s: the plan ends by 3.0 s" % c[0])
