# GUT tests for IR-223 (26 Dec 2026, plan P2b): a dying picture (a pop, a glide into a made special, a collection) is drawn on a fade layer that lies above the board background and below every live piece,
# so it never covers a live piece; it is freed when its fade ends; the fade layer is empty at the move's end, after Skip and after the watchdog.
# NEW API (tests/API_CONTRACT.md section 56.2): picture_states() / all_pictures_at() entries carry "on_fade_layer": bool and "draw_order": int (larger = drawn later); in the plan the fade z is below every live z;
# GreyboxBoardView.fade_layer_count() -> int (children of the fade layer); dying pictures are in the group "dying_pictures", not in "piece_pictures".
# Check: run res://tests/presentation/test_fade_layer_ir223.gd
extends GutTest

const SF := preload("res://tests/helpers/specials_frames.gd")
const R3 := preload("res://tests/helpers/round3.gd")
const R10 := preload("res://tests/helpers/round10.gd")
const P := preload("res://tests/helpers/p2p4.gd")
const PA := preload("res://tests/helpers/picture_api.gd")
const VIEW: String = "res://scenes/greybox/greybox_board_view.gd"
const EPS: float = 0.0005


func _three_match() -> Dictionary:
	return {"build": R3.builder({"R": [[2, 5], [3, 5], [4, 6]]}), "move": R3.swap_move(Vector2i(4, 6), Vector2i(4, 5))}


## Plan frames problem list: every on_fade_layer picture has a z below every live (not on_fade_layer) picture of the same frame. Returns the first problem or "".
func _plan_order_problem(frames: Array) -> String:
	for f in frames:
		var lowest_live: int = 1 << 30
		var highest_fade: int = -(1 << 30)
		var any_fade: bool = false
		for p in f.pics:
			if bool(p.get("on_fade_layer", false)):
				any_fade = true
				highest_fade = maxi(highest_fade, int(p.z))
			else:
				lowest_live = mini(lowest_live, int(p.z))
		if any_fade and highest_fade >= lowest_live:
			return "t=%.3f: a dying picture has z %d, a live picture z %d" % [float(f.t), highest_fade, lowest_live]
	return ""


# ---------------------------------------------------------------- 1
func test_IR223_T1_plan_the_three_matched_pictures_are_on_the_fade_layer_below_every_live_piece() -> void:
	if not SF.need_plan(self, "all_pictures_at"):
		return
	var m: Dictionary = _three_match()
	var r: Dictionary = R3.check_events(self, m.build, m.move, "plain 3-match")
	var frames: Array[Dictionary] = SF.plan_frames(r.steps, r.before)
	var pop: float = INF
	for c in [Vector2i(2, 5), Vector2i(3, 5), Vector2i(4, 5)]:
		pop = minf(pop, P.pop_start(r.steps, c))
	var most: int = 0
	for f in frames:
		if float(f.t) < pop - EPS:
			continue
		var n: int = 0
		for p in f.pics:
			if bool(p.get("on_fade_layer", false)):
				n += 1
		most = maxi(most, n)
	assert_gte(most, 3, "from the first frame of the pop the 3 matched pictures are on the fade layer (saw at most %d)" % most)
	assert_eq(_plan_order_problem(frames), "", "no live piece is under a dying picture: " + _plan_order_problem(frames))


func test_IR223_T1_view_dying_pictures_have_the_fade_layer_as_parent_and_a_draw_order_below_every_live_piece() -> void:
	var m: Dictionary = _three_match()
	var rec: Dictionary = await SF.record_view(self, m.build.call(), m.move)
	if rec.is_empty():
		return
	var worst: String = ""
	var most: int = 0
	for f in rec.frames:
		var low_live: int = 1 << 30
		var high_fade: int = -(1 << 30)
		var n: int = 0
		for p in f.pics:
			if String(p.layer) == "fading" and String(p.kind) == "plain":
				assert_true(bool(p.get("on_fade_layer", false)), "t=%.3f: a popping picture is on the fade layer" % float(f.t))
			if bool(p.get("on_fade_layer", false)):
				n += 1
				high_fade = maxi(high_fade, int(p.get("draw_order", 0)))
			elif bool(p.get("visible", true)):
				low_live = mini(low_live, int(p.get("draw_order", 0)))
		most = maxi(most, n)
		if n > 0 and high_fade >= low_live and worst == "":
			worst = "t=%.3f: dying draw order %d, live %d" % [float(f.t), high_fade, low_live]
	assert_gte(most, 3, "the 3 popping pictures were on the fade layer in some frame (saw %d)" % most)
	assert_eq(worst, "", "no live piece is drawn under a dying picture: " + worst)


# ---------------------------------------------------------------- 2
func test_IR223_T2_a_falling_piece_may_stand_in_a_cell_with_a_dying_picture_and_the_audit_finds_nothing_to_repair() -> void:
	var m: Dictionary = _three_match()
	var rec: Dictionary = await SF.record_view(self, m.build.call(), m.move)
	if rec.is_empty():
		return
	var shared: bool = false
	for f in rec.frames:
		for d in f.pics:
			if not bool(d.get("on_fade_layer", false)):
				continue
			for l in f.pics:
				if not bool(l.get("on_fade_layer", false)) and bool(l.get("visible", true)) and (l.cell as Vector2).distance_to(d.cell as Vector2) < 0.999:   # picture BOXES overlap (IR-188 (2)); was 0.6 cell, but the x1.15 fall (IR-285) is still above that distance when the 0.12 s pop ends
					shared = true
	assert_true(shared, "for some frames a live piece shares a cell with a dying picture (the fall starts with the pop, IR-224)")
	ViewAudit.reset_counters()
	var view: GreyboxBoardView = GreyboxBoardView.new()
	add_child_autofree(view)
	var board: BoardModel = m.build.call()
	view.setup(board)
	var q: AnimationQueue = AnimationQueue.new()
	q.stage = view
	add_child_autofree(q)
	var before: Dictionary = BoardSnapshot.piece_grid(board)
	var events: Array[BoardEvent] = (m.move as Callable).call(board)
	q.play(events, before, board)
	q.skip()
	await get_tree().process_frame
	await get_tree().process_frame
	var audit: Dictionary = ViewAudit.run(view)
	assert_eq(int(audit.extra) + int(audit.missing), 0, "the live pieces equal the occupied cells, no repair (a dying picture is not a live piece)")
	assert_eq(ViewAudit.repair_count, 0, "zero repairs")


# ---------------------------------------------------------------- 3
func test_IR223_T3_pieces_gliding_into_a_made_rocket_are_on_the_fade_layer_and_the_rocket_is_live_and_visible() -> void:
	if not SF.need_plan(self, "all_pictures_at"):
		return
	var mk: Dictionary = R10.making("rocket")
	var r: Dictionary = R3.check_events(self, mk.build, mk.move, "4-line makes a Rocket")
	var frames: Array[Dictionary] = SF.plan_frames(r.steps, r.before)
	var glide_seen: int = 0
	for f in frames:
		var fade_n: int = 0
		for p in f.pics:
			if bool(p.get("on_fade_layer", false)):
				fade_n += 1
		glide_seen = maxi(glide_seen, fade_n)
		for p in SF.seen(f.pics, String(mk.kind)):
			assert_false(bool(p.get("on_fade_layer", false)), "t=%.3f: the made Rocket is on the live layer" % float(f.t))
	assert_gte(glide_seen, 3, "the three gliding pictures are on the fade layer (saw %d)" % glide_seen)
	assert_eq(_plan_order_problem(frames), "", _plan_order_problem(frames))
	var rocket_frames: int = 0
	for f in frames:
		if not SF.seen(f.pics, String(mk.kind)).is_empty():
			rocket_frames += 1
	assert_gt(rocket_frames, 10, "the made Rocket is visible on the live layer from its growth to the end (IR-221)")


# ---------------------------------------------------------------- 4
func test_IR223_T4_a_fragment_on_a_drop_item_collected_by_a_peach_toss_flies_on_the_fade_layer_and_is_not_popped() -> void:
	if not SF.need_plan(self, "all_pictures_at"):
		return
	var build: Callable = P.patterned_builder({"Q": [[7, 2]]})
	var r: Dictionary = R3.check_events(self, build, P.peach_move(Vector2i(4, 2), "row"), "peach toss over a fragment drop item")
	assert_gt(R3.of_type(r.events, "collected").size(), 0, "the goal counts it: a `collected` event")
	var frames: Array[Dictionary] = SF.plan_frames(r.steps, r.before)
	var flew_on_fade: bool = false
	var popped: bool = false
	for f in frames:
		for p in f.pics:
			if String(p.kind) == "drop" and String(p.get("item", "fragment")) in ["fragment", ""]:
				if bool(p.get("on_fade_layer", false)):
					flew_on_fade = true
				if float(p.scale) > 1.001:
					popped = true
	assert_true(flew_on_fade, "the fragment's picture is on the fade layer while it flies to the goal")
	assert_false(popped, "it is never popped up as a destroyed piece (scale never above 1.0)")


# ---------------------------------------------------------------- 5
func test_IR223_T5_the_fade_layer_is_empty_at_the_move_s_end_and_after_skip() -> void:
	if not P.need(self, VIEW, "fade_layer_count"):
		return
	var m: Dictionary = _three_match()
	var s: Dictionary = R10.scene_on(self, R3.board({"R": [[2, 5], [3, 5], [4, 6]]}))
	var view: GreyboxBoardView = s.view
	await R10.play_recorded(self, s, m.move, 5.0)
	await get_tree().process_frame
	assert_eq(view.fade_layer_count(), 0, "after the move the fade layer holds no picture")
	assert_eq(get_tree().get_nodes_in_group("dying_pictures").filter(func(n: Node) -> bool: return view.is_ancestor_of(n)).size(), 0, "and the group dying_pictures is empty")
	# Skip in the middle of a pop
	var s2: Dictionary = R10.scene_on(self, R3.board({"R": [[2, 5], [3, 5], [4, 6]]}))
	var v2: GreyboxBoardView = s2.view
	var q2: AnimationQueue = s2.q
	var board: BoardModel = s2.board
	var before: Dictionary = BoardSnapshot.piece_grid(board)
	var events: Array[BoardEvent] = (m.move as Callable).call(board)
	q2.play(events, before, board)
	var t0: int = Time.get_ticks_usec()
	while float(Time.get_ticks_usec() - t0) / 1000000.0 < 0.06 and q2.is_playing():
		await get_tree().process_frame
	q2.skip()
	await get_tree().process_frame
	await get_tree().process_frame
	assert_eq(v2.fade_layer_count(), 0, "after Skip the fade layer holds no picture")
	assert_eq(v2.picture_states().size(), BoardSnapshot.piece_grid(board).size(), "and the live pieces equal the occupied cells")
