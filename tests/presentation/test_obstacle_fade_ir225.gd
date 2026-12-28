# GUT tests for IR-225 (26 Dec 2026, plan P3): when a hit changes the picture key of an obstacle that stays, the old picture fades out (alpha 1 to 0) while the new one fades in over 0.12 s at the same size, the cell pops
# 1.0 to 1.08 to 1.0, cells that change in the same frame start 30 ms apart in reading order, and a pillar's blocks start 30 ms apart, first block first. The last hit (removal) is not cross-faded.
# CHANGES IR-201 "no frame after that step starts shows the previous stage" (the previous picture fades out) and IR-200 test 4 ("never fresh after the first hit", read at the end of the fade). The stagger cap is the owner's (OQ-308 (b), 26 Dec 2026): 0.03 s per cell up to 7 cells, then 0.2/(n - 1) s.
# NEW API (tests/API_CONTRACT.md section 56.3): ObstacleFade (src/presentation/obstacle_fade.gd, static: DURATION 0.12, STAGGER 0.03, PEAK 1.08, alpha_old(t, s), alpha_new(t, s), scale_at(t, s), starts(cause_times: Dictionary) -> Dictionary);
#   PictureTimeline.obstacle_pictures_at(steps, t, obstacles_before) -> Array[Dictionary] {cell, key, alpha, scale, role "old" | "new" | "only"}; GreyboxBoardView.obstacle_pictures() -> same shape.
# Check: run res://tests/presentation/test_obstacle_fade_ir225.gd
extends GutTest

const R3 := preload("res://tests/helpers/round3.gd")
const P := preload("res://tests/helpers/p2p4.gd")
const PA := preload("res://tests/helpers/picture_api.gd")
const BB := preload("res://tests/helpers/board_builder.gd")
const R10 := preload("res://tests/helpers/round10.gd")
const OF: String = "res://src/presentation/obstacle_fade.gd"
const PT: String = "res://src/presentation/picture_timeline.gd"
const VIEW: String = "res://scenes/greybox/greybox_board_view.gd"
const FRAME: float = 1.0 / 60.0
const STEP: float = 1.0 / 480.0
const EPS: float = 0.0005


func _of(fn: String, args: Array) -> Variant:
	return P.NA.call_static(self, OF, fn, args)


func _pics(steps: Array, t: float, obstacles: Dictionary, cell: Vector2i) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var all: Array = P.NA.script(PT).call("obstacle_pictures_at", steps, t, obstacles)
	for p in all:
		if (p.cell as Vector2i) == cell:
			out.append(p)
	return out


func _keys(list: Array) -> Array:
	var out: Array = []
	for p in list:
		out.append(String(p.key))
	out.sort()
	return out


# ---------------------------------------------------------------- 1 the function
func test_IR225_T1_the_fade_function_values() -> void:
	if not P.need(self, OF, "alpha_old") or not P.need(self, OF, "alpha_new") or not P.need(self, OF, "scale_at"):
		return
	assert_almost_eq(float(_of("alpha_old", [0.0, 0.0])), 1.0, 0.0001, "alpha_old(0) = 1")
	assert_almost_eq(float(_of("alpha_new", [0.0, 0.0])), 0.0, 0.0001, "alpha_new(0) = 0")
	assert_almost_eq(float(_of("alpha_old", [0.06, 0.0])), 0.5, 0.0001, "half way: old 0.5")
	assert_almost_eq(float(_of("alpha_new", [0.06, 0.0])), 0.5, 0.0001, "half way: new 0.5")
	assert_almost_eq(float(_of("scale_at", [0.06, 0.0])), 1.08, 0.0001, "scale 1.08 at s + 0.06")
	assert_almost_eq(float(_of("alpha_new", [0.12, 0.0])), 1.0, 0.0001, "alpha_new(0.12) = 1")
	assert_almost_eq(float(_of("alpha_old", [0.12, 0.0])), 0.0, 0.0001, "alpha_old(0.12) = 0")
	assert_almost_eq(float(_of("scale_at", [0.12, 0.0])), 1.0, 0.0001, "scale 1.0 at s + 0.12")
	assert_almost_eq(float(_of("scale_at", [0.0, 0.0])), 1.0, 0.0001, "scale 1.0 at s")
	for t in [0.0, 0.03, 0.06, 0.09, 0.12]:
		assert_almost_eq(float(_of("alpha_old", [t, 0.0])) + float(_of("alpha_new", [t, 0.0])), 1.0, 0.0001, "the two alphas add to 1 at t=%.2f" % t)
	var k: int = 0
	while k <= 40:
		assert_lte(float(_of("scale_at", [float(k) * 0.005, 0.0])), 1.08 + 0.0001, "scale never above 1.08")
		k += 1
	assert_almost_eq(float(_of("alpha_new", [0.5, 0.2])), 1.0, 0.0001, "after its end the new picture stays at 1")
	assert_almost_eq(float(_of("alpha_old", [-0.1, 0.0])), 1.0, 0.0001, "before its start the old picture is whole")


func test_IR225_T3_same_frame_cells_start_0_03_s_apart_in_reading_order() -> void:
	if not P.need(self, OF, "starts"):
		return
	var cells: Array[Vector2i] = [Vector2i(6, 4), Vector2i(2, 4), Vector2i(5, 3), Vector2i(3, 4)]
	var cause: Dictionary = {}
	for c in cells:
		cause[c] = 1.0   # the test seam: the same rendered frame
	var st: Dictionary = _of("starts", [cause])
	var order: Array[Vector2i] = [Vector2i(5, 3), Vector2i(2, 4), Vector2i(3, 4), Vector2i(6, 4)]   # smaller row number y first, then smaller x
	for k in range(order.size()):
		assert_almost_eq(float(st.get(order[k], -1.0)), 1.0 + 0.03 * k, 0.0005, "%s starts %d x 30 ms after the first" % [order[k], k])


## CHANGED 26 Dec 2026 (owner decision OQ-308 (b)): spacing 0.03 s up to 7 cells, 0.2/(n - 1) s above 7; the last start is at most 0.2 s after the first.
func _spread(n: int) -> Array[float]:
	var cause: Dictionary = {}
	for i in range(n):
		cause[Vector2i(i / 9, i % 9)] = 2.0   # one rendered frame
	var st: Dictionary = _of("starts", [cause])
	var out: Array[float] = []
	for c in st:
		out.append(float(st[c]))
	out.sort()
	return out


func test_IR225_T3_seven_cells_keep_the_30_ms_spacing_and_eight_cells_use_0_2_over_n_minus_1() -> void:
	if not P.need(self, OF, "starts"):
		return
	var seven: Array[float] = _spread(7)
	assert_eq(seven.size(), 7, "seven starts")
	for k in range(seven.size()):
		assert_almost_eq(seven[k] - seven[0], 0.03 * k, 0.0005, "7 cells: start %d at %d x 30 ms" % [k, k])
	var eight: Array[float] = _spread(8)
	assert_eq(eight.size(), 8, "eight starts")
	for k in range(eight.size()):
		assert_almost_eq(eight[k] - eight[0], 0.2 / 7.0 * k, 0.0005, "8 cells: spacing 0.2/7 = 0.0286 s")


func test_IR225_T3_twenty_cells_at_one_frame_start_from_0_to_0_2_s() -> void:
	if not P.need(self, OF, "starts"):
		return
	var s: Array[float] = _spread(20)
	assert_eq(s.size(), 20, "twenty starts")
	assert_almost_eq(s[0], 2.0, 0.0005, "the first starts at the cause time")
	assert_almost_eq(s[19] - s[0], 0.2, 0.001, "the last starts 0.2 s after the first (cap, owner decision)")
	assert_almost_eq(s[1] - s[0], 0.2 / 19.0, 0.0005, "spacing 0.2/19 = 0.0105 s")
	assert_lt(s[19] - s[0], 0.4, "IR-222 (2): the stagger never reaches the 0.4 s group cap")


func test_IR225_T3_cells_with_different_cause_times_use_their_own_times_no_extra_stagger() -> void:
	if not P.need(self, OF, "starts"):
		return
	var st: Dictionary = _of("starts", [{Vector2i(2, 4): 1.0, Vector2i(3, 4): 1.05, Vector2i(5, 4): 1.2}])
	assert_almost_eq(float(st[Vector2i(2, 4)]), 1.0, 0.0005, "own time")
	assert_almost_eq(float(st[Vector2i(3, 4)]), 1.05, 0.0005, "own time, not 1.03")
	assert_almost_eq(float(st[Vector2i(5, 4)]), 1.2, 0.0005, "own time")


# ---------------------------------------------------------------- 2 / 7 one obstacle, one hit
## A row Rocket at (0,4) hits the obstacle at (4,4); the hit changes its picture key `old_key` to `new_key` and it stays.
func _one_hit(label: String, setup: Callable, old_key: String, new_key: String) -> void:
	if not P.need(self, PT, "obstacle_pictures_at"):
		return
	var build: Callable = func() -> BoardModel:
		var b: BoardModel = R3.board({"R-": [[0, 4]]})
		setup.call(b)
		return b
	var r: Dictionary = R3.check_events(self, build, R3.tap_move(Vector2i(0, 4)), label)
	var obstacles: Dictionary = BoardSnapshot.obstacle_grid(build.call())
	var hits: Array[Dictionary] = P.steps_of(r.steps, "hit")
	assert_eq(hits.size(), 1, "%s: one hit" % label)
	if hits.size() != 1:
		return
	var s: float = float(hits[0].t)
	var cell: Vector2i = (hits[0].s as Dictionary).cell
	assert_eq(_keys(_pics(r.steps, s - 0.02, obstacles, cell)), [old_key], "%s: before the hit only the old picture" % label)
	var at0: Array[Dictionary] = _pics(r.steps, s, obstacles, cell)
	assert_eq(_keys(at0), [new_key, old_key] if new_key < old_key else [old_key, new_key], "%s: at the start both pictures are drawn (no hard swap)" % label)
	for p in at0:
		if String(p.key) == old_key:
			assert_almost_eq(float(p.alpha), 1.0, 0.01, "%s: old at alpha 1 at s" % label)
		else:
			assert_almost_eq(float(p.alpha), 0.0, 0.01, "%s: new at alpha 0 at s" % label)
	var first_after: Array[Dictionary] = _pics(r.steps, s + FRAME, obstacles, cell)
	assert_eq(_keys(first_after), [new_key, old_key] if new_key < old_key else [old_key, new_key], "%s: at the first frame after the hit the draw list names both keys" % label)
	var mid: Array[Dictionary] = _pics(r.steps, s + 0.06, obstacles, cell)
	for p in mid:
		assert_almost_eq(float(p.alpha), 0.5, 0.02, "%s: half way both are at 0.5" % label)
		assert_almost_eq(float(p.scale), 1.08, 0.01, "%s: and the cell is at 1.08" % label)
	var done: Array[Dictionary] = _pics(r.steps, s + 0.13, obstacles, cell)
	assert_eq(_keys(done), [new_key], "%s: after 0.12 s only the new picture" % label)
	for p in done:
		assert_almost_eq(float(p.alpha), 1.0, 0.001, "%s: whole" % label)
		assert_almost_eq(float(p.scale), 1.0, 0.001, "%s: at scale 1" % label)
	# the final picture equals the board snapshot's obstacle grid, cell by cell
	var end_pics: Array = P.NA.script(PT).call("obstacle_pictures_at", r.steps, PA.plan_end(r.steps), obstacles)
	var final: Dictionary = BoardSnapshot.obstacle_grid(r.board)
	var want: Array = []
	for pos in final.content:
		for k in ObstacleTheme.content_keys(final.content[pos], Rect2(0, 0, 64, 64)):
			want.append("%s@%s" % [k, pos])
	for pos in final.overlay:
		var key: String = ObstacleTheme.art_key(String(final.overlay[pos].id), int(final.overlay[pos].hp))
		if key != "":
			want.append("%s@%s" % [key, pos])
	var got: Array = []
	for p in end_pics:
		if String(p.key).begins_with("OB0") and (String(p.key).begins_with(old_key.substr(0, 4))):
			got.append("%s@%s" % [p.key, p.cell])
	want.sort()
	got.sort()
	assert_eq(got, want, "%s: the picture at the plan's end equals the snapshot's obstacle grid" % label)


func test_IR225_T2_a_pangolin_wrap_3_to_2_cross_fades() -> void:
	_one_hit("pangolin", func(b: BoardModel) -> void: b.add_content("OB07", 4, 4, 3), "OB07_3", "OB07_2")


func test_IR225_T7_goo_layer_3_to_2_cross_fades() -> void:
	_one_hit("goo", func(b: BoardModel) -> void: b.set_overlay(4, 4, "OB03", 3), "OB03_3", "OB03_2")


func test_IR225_T7_bramble_layer_3_to_2_cross_fades() -> void:
	_one_hit("bramble", func(b: BoardModel) -> void: b.add_content("OB02", 4, 4, 3), "OB02_3", "OB02_2")


# ---------------------------------------------------------------- 3 lanterns by contact time
func test_IR225_T3_four_lanterns_in_a_row_start_at_their_own_beam_contact_times() -> void:
	if not P.need(self, PT, "obstacle_pictures_at"):
		return
	var xs: Array[int] = [2, 3, 5, 6]
	var build: Callable = func() -> BoardModel:
		var b: BoardModel = R3.board({"R-": [[0, 4]]})
		for x in xs:
			BB.add_lantern(b, x, 4, 2, "R")
		return b
	var r: Dictionary = R3.check_events(self, build, R3.tap_move(Vector2i(0, 4)), "row Rocket over 4 lanterns")
	var obstacles: Dictionary = BoardSnapshot.obstacle_grid(build.call())
	var hits: Array[Dictionary] = P.steps_of(r.steps, "hit")
	assert_eq(hits.size(), 4, "four hits")
	for h in hits:
		var cell: Vector2i = (h.s as Dictionary).cell
		var first: float = INF
		var t: float = float(h.t) - 0.05
		while t < float(h.t) + 0.3:
			for p in _pics(r.steps, t, obstacles, cell):
				if String(p.role) == "new" and float(p.alpha) > 0.001:
					first = minf(first, t)
			t += STEP
		assert_almost_eq(first, float(h.t), FRAME + EPS, "lantern at %s fades from its own contact time %.3f (got %.3f), no extra stagger" % [cell, float(h.t), first])


# ---------------------------------------------------------------- 4 pillar blocks
func _pillar_plan(hp: int) -> Dictionary:
	var build: Callable = func() -> BoardModel:
		var b: BoardModel = R3.board({"R|": [[4, 8]]})
		b.add_content("OB06", 4, 0, 3, 1, 4)
		b.get_content(4, 0).hp = hp
		return b
	var r: Dictionary = R3.check_events(self, build, R3.tap_move(Vector2i(4, 8)), "column Rocket hits a 1x4 pillar (hp %d)" % hp)
	r["obstacles"] = BoardSnapshot.obstacle_grid(build.call())
	return r


func test_IR225_T4_a_pillar_hit_once_changes_its_blocks_0_03_s_apart_first_block_first() -> void:
	if not P.need(self, PT, "obstacle_pictures_at"):
		return
	var r: Dictionary = _pillar_plan(3)
	var hits: Array[Dictionary] = P.steps_of(r.steps, "hit", "OB06")
	assert_eq(hits.size(), 1, "one pillar hit")
	if hits.size() != 1:
		return
	var s: float = float(hits[0].t)
	var cell: Vector2i = Vector2i(4, 0)
	var first_change: Dictionary = {}
	var t: float = s - 0.05
	while t < s + 0.4:
		var list: Array[Dictionary] = _pics(r.steps, t, r.obstacles, cell)
		for p in list:
			var key: String = String(p.key)
			var slot: String = "cap" if key.contains("_cap") else ("mid" if key.contains("_mid") else "base")
			if String(p.role) == "old" and float(p.alpha) < 0.999 and not first_change.has(slot):
				first_change[slot] = t
		t += STEP
	assert_eq(first_change.size(), 3, "cap, mid and base all change: %s" % first_change)
	if first_change.size() == 3:
		assert_almost_eq(float(first_change.cap), s, 0.006, "cap starts at s")
		assert_almost_eq(float(first_change.mid), s + 0.03, 0.006, "the mid block starts fading out 30 ms later")
		assert_almost_eq(float(first_change.base), s + 0.06, 0.006, "the base starts 60 ms after the cap")
	var late: Array[Dictionary] = _pics(r.steps, s + 0.19, r.obstacles, cell)
	var keys: Array = _keys(late)
	assert_eq(keys, ["OB06_base_cracked", "OB06_cap_cracked"], "after s + 0.18 s only the cracked cap and base remain")
	for p in late:
		assert_almost_eq(float(p.alpha), 1.0, 0.001, "whole")
	var early: Array = _keys(_pics(r.steps, s - 0.02, r.obstacles, cell))
	assert_eq(early, ["OB06_base", "OB06_cap", "OB06_mid"], "before the hit the fresh column")


# ---------------------------------------------------------------- 5 last hit
func test_IR225_T5_the_pillars_last_hit_is_not_cross_faded_and_collapses() -> void:
	if not P.need(self, PT, "obstacle_pictures_at"):
		return
	var r: Dictionary = _pillar_plan(1)
	var gone: Array[Dictionary] = P.steps_of(r.steps, "obstacle_cleared", "OB06")
	assert_eq(gone.size(), 1, "the pillar is cleared")
	if gone.size() == 1:
		assert_true((gone[0].s as Dictionary).has("collapse"), "the collapse of IR-201 plays")
	var t: float = 0.0
	var faded: bool = false
	while t <= PA.plan_end(r.steps):
		for p in _pics(r.steps, t, r.obstacles, Vector2i(4, 0)):
			if String(p.role) == "old" or String(p.role) == "new":
				faded = true
		t += FRAME
	assert_false(faded, "no old/new cross-fade pair is ever drawn for the last hit")


# ---------------------------------------------------------------- 6 skip
func test_IR225_T6_skip_in_the_middle_of_a_fade_shows_only_the_new_picture_at_scale_1() -> void:
	if not P.need(self, VIEW, "obstacle_pictures"):
		return
	var build: Callable = func() -> BoardModel:
		var b: BoardModel = R3.board({"R-": [[0, 4]]})
		b.add_content("OB07", 4, 4, 3)
		return b
	var r: Dictionary = R3.play(build, R3.tap_move(Vector2i(0, 4)))
	var hits: Array[Dictionary] = P.steps_of(r.steps, "hit")
	assert_eq(hits.size(), 1)
	if hits.size() != 1:
		return
	var s: Dictionary = R10.scene_on(self, build.call())
	var view: GreyboxBoardView = s.view
	var q: AnimationQueue = s.q
	var board: BoardModel = s.board
	var before: Dictionary = BoardSnapshot.piece_grid(board)
	var events: Array[BoardEvent] = R3.tap_move(Vector2i(0, 4)).call(board)
	q.play(events, before, board)
	var t0: int = Time.get_ticks_usec()
	var target: float = float(hits[0].t) + 0.05
	while float(Time.get_ticks_usec() - t0) / 1000000.0 < target and q.is_playing():
		await get_tree().process_frame
	q.skip()
	await get_tree().process_frame
	var list: Array[Dictionary] = []
	for p in view.obstacle_pictures():
		if (p.cell as Vector2i) == Vector2i(4, 4):
			list.append(p)
	assert_eq(_keys(list), ["OB07_2"], "the frame after Skip draws only the new key")
	for p in list:
		assert_almost_eq(float(p.scale), 1.0, 0.001, "at scale 1.0")
		assert_almost_eq(float(p.alpha), 1.0, 0.001, "and alpha 1")
