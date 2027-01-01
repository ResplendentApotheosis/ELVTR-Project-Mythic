# GUT tests for IR-297 (NEW 28 Dec 2026, owner playtest 28 Dec 2026 section 4, "The cart still does not roll away") and IR-291 test 3: a finished cart rolls away EVERY time, at every position,
# on a winning move, under Skip and the snap, with two carts in one move, and leaves no cart or wheel node behind after a restart or a quit mid-roll. PRESENTATION ONLY.
# CHANGED 29 Dec 2026 (IR-243 (iv), IR-297 (6), (7), tests 2, 2a): the roll no longer holds the move. The gate is open from the roll's start (block 0 s, never more than 0.5 s) and the roll goes on as an independent CartFx (kind "free")
#   while the next move plays; its nodes are freed when it ends (<= 1.15 s), on Skip, on abort_playback(), on board setup; a leftover roll never survives into a new attempt.
# NEW API (tests/API_CONTRACT.md section 70.4 and 70.7): CartFx.is_cart_roll() -> bool, CartFx.kind() -> "roll" (the move owns it) | "free" (independent), CartFx.wheel_rotation() -> float, CartFx.center_x() -> float;
#   AnimationSteps.cart_block(steps) -> float (seconds the cart holds the gate after the roll's start: 0.0, at most 0.5). AnimationSteps.compress_plan keeps the `cart_roll_off` step.
# Check: run res://tests/presentation/test_cart_roll_ir297.gd.
extends "res://tests/helpers/cart_test_base.gd"

const CG := preload("res://tests/helpers/crane_group.gd")
const R10 := preload("res://tests/helpers/round10.gd")
const NA := preload("res://tests/helpers/new_api.gd")
const FRAME: float = 1.0 / 60.0
const CELL: float = 64.0


## A cart at (x, 3) needing three red pieces, and the 3-match along row 5 that frees them (the swap returned by `_move`).
func _board(x: int, goal: bool = false) -> BoardModel:
	var board: BoardModel = cart_board({"R": 3}, x, 3)
	var x0: int = clampi(x - 1, 0, 6)
	BB.put(board, "R", [[x0, 5], [x0 + 1, 5], [x0 + 2, 6]])
	if goal:
		cart_goal(board, 1)
	return board


func _move(x: int) -> Callable:
	var x0: int = clampi(x - 1, 0, 6)
	return func(b: BoardModel) -> Array[BoardEvent]: return MatchResolver.swap(b, Vector2i(x0 + 2, 6), Vector2i(x0 + 2, 5))


func _roll(steps: Array) -> Dictionary:
	for s in steps:
		if String(s.type) == "cart_roll_off":
			return s
	return {}


func _rolls(view: Node) -> Array[Node]:
	var out: Array[Node] = []
	var todo: Array[Node] = [view]
	while not todo.is_empty():
		var n: Node = todo.pop_back()
		for c in n.get_children():
			todo.append(c)
		if n is CartFx and not n.is_queued_for_deletion() and n.has_method("is_cart_roll") and bool(n.call("is_cart_roll")):
			out.append(n)
	return out


func _all_cart_fx(view: Node) -> int:
	var n: int = 0
	var todo: Array[Node] = [view]
	while not todo.is_empty():
		var c: Node = todo.pop_back()
		for k in c.get_children():
			todo.append(k)
		if c is CartFx and not c.is_queued_for_deletion():
			n += 1
	return n


# ---------------------------------------------------------------- plan level: every position, ten times
func test_IR297_T1_every_cart_position_has_a_roll_off_step_that_rolls_to_the_nearer_side() -> void:
	var want: Dictionary = {0: "left", 1: "left", 3: "left", 4: "right", 6: "right", 7: "right"}   # left edge, left, centre (OQ-323 (a): left on the centre column), right, right edge
	for x in want:
		var b: BoardModel = _board(int(x))
		var before: Dictionary = BoardSnapshot.piece_grid(b)
		var events: Array[BoardEvent] = _move(int(x)).call(b)
		var steps: Array[Dictionary] = AnimationSteps.build(events, before, b)
		var roll: Dictionary = _roll(steps)
		assert_false(roll.is_empty(), "cart at column %d: a cart_roll_off step exists (the model removed the cart)" % x)
		if roll.is_empty():
			continue
		assert_eq(String(roll.roll_to), String(want[x]), "cart at column %d rolls %s" % [x, want[x]])
		assert_lte(float(roll.duration), AnimationSteps.PACE_FACTOR + 0.0005, "cart at column %d: at most 1.15 s (IR-297 (6))" % x)
		var frame_a: Dictionary = CartView.roll_frame(Rect2(float(x) * CELL, 3.0 * CELL, 2.0 * CELL, 2.0 * CELL), Rect2(0, 0, 9.0 * CELL, 9.0 * CELL), String(roll.roll_to), 0.0)
		var frame_z: Dictionary = CartView.roll_frame(Rect2(float(x) * CELL, 3.0 * CELL, 2.0 * CELL, 2.0 * CELL), Rect2(0, 0, 9.0 * CELL, 9.0 * CELL), String(roll.roll_to), float(roll.duration))
		assert_almost_eq(float(frame_z.alpha), 0.0, 0.001, "cart at column %d: gone at the end of the step" % x)
		var dx: float = float(frame_z.center_x) - float(frame_a.center_x)
		assert_true(dx < 0.0 if String(want[x]) == "left" else dx > 0.0, "cart at column %d: the centre moves %s" % [x, want[x]])


func test_IR297_T1_ten_runs_of_the_cart_at_columns_1_2_are_identical_and_always_roll() -> void:
	var logs: Array[Dictionary] = []
	var first: String = ""
	for run in range(10):
		var b: BoardModel = _board(1)
		var before: Dictionary = BoardSnapshot.piece_grid(b)
		var events: Array[BoardEvent] = _move(1).call(b)
		var steps: Array[Dictionary] = AnimationSteps.build(events, before, b)
		var roll: Dictionary = _roll(steps)
		assert_false(roll.is_empty(), "run %d: the roll-off step exists" % (run + 1))
		var sig: String = CG.plan_signature(steps)
		if run == 0:
			first = sig
		else:
			assert_eq(sig, first, "run %d: the plan differs from run 1 (IR-291 test 3)" % (run + 1))
		var a: Dictionary = CartView.roll_frame(Rect2(CELL, 3.0 * CELL, 2.0 * CELL, 2.0 * CELL), Rect2(0, 0, 9.0 * CELL, 9.0 * CELL), "left", 0.0)
		var z: Dictionary = CartView.roll_frame(Rect2(CELL, 3.0 * CELL, 2.0 * CELL, 2.0 * CELL), Rect2(0, 0, 9.0 * CELL, 9.0 * CELL), "left", float(roll.get("duration", 1.0)) * 0.7)
		assert_lt(float(z.center_x), float(a.center_x), "run %d: the cart's x decreases" % (run + 1))
		assert_ne(snappedf(float(z.wheel_rotation), 0.001), snappedf(float(a.wheel_rotation), 0.001), "run %d: the wheel rotation changes" % (run + 1))
		logs.append({"steps": steps})
	assert_eq(logs.size(), 10)


func test_IR297_T4_two_carts_finished_in_one_move_give_two_roll_offs() -> void:
	var b: BoardModel = cart_board({"R": 1}, 0, 3)
	BB.add_cart(b, 3, 3, {"R": 1})
	BB.put(b, "R", [[1, 5], [2, 5], [3, 6]])
	var before: Dictionary = BoardSnapshot.piece_grid(b)
	var events: Array[BoardEvent] = MatchResolver.swap(b, Vector2i(3, 6), Vector2i(3, 5))
	var steps: Array[Dictionary] = AnimationSteps.build(events, before, b)
	var rolls: int = 0
	for s in steps:
		if String(s.type) == "cart_roll_off":
			rolls += 1
	assert_eq(rolls, 2, "two carts finished in one move: two roll-offs, neither skipped (IR-297 (5))")
	assert_eq(count_any(events, ["cart_done", "obstacle_cleared"]), 2, "precondition: the model removed both carts")


func test_IR297_the_step_survives_compression_and_the_snap() -> void:
	var b: BoardModel = _board(1)
	var before: Dictionary = BoardSnapshot.piece_grid(b)
	var events: Array[BoardEvent] = _move(1).call(b)
	var steps: Array[Dictionary] = AnimationSteps.build(events, before, b)
	var long_plan: Array[Dictionary] = []
	for i in range(30):
		long_plan.append({"type": "fire", "name": "crane_takeoff", "n": i, "duration": 0.5})
	long_plan.append_array(steps)
	var packed: Array[Dictionary] = AnimationSteps.compress_plan(long_plan, 3.45)
	var found: int = 0
	for s in packed:
		if String(s.type) == "cart_roll_off":
			found += 1
	assert_eq(found, 1, "the cart_roll_off step is not dropped by compression or the snap (IR-297 (1))")
	var after: Dictionary = PictureTimeline.board_after_skip(packed, before)
	assert_eq(PictureTimeline.obstacle_pictures_at(packed, 99.0, BoardSnapshot.obstacle_grid(_board(1))).size(), 0, "after the plan no cart picture is left (Skip and the snap remove it at once)")
	assert_true(after is Dictionary, "board_after_skip answers")


# ---------------------------------------------------------------- plan level: the gate (IR-243 (iv))
func test_IR243_iv_the_cart_blocks_the_move_gate_at_most_0_5_s_actually_0() -> void:
	if not NA.has_fn("res://src/presentation/animation_steps.gd", "cart_block"):
		fail_test("missing API: AnimationSteps.cart_block(steps) -> float (API_CONTRACT 70.7)")
		return
	for x in [0, 1, 3, 4, 7]:
		var b: BoardModel = _board(x)
		var before: Dictionary = BoardSnapshot.piece_grid(b)
		var events: Array[BoardEvent] = _move(x).call(b)
		var steps: Array[Dictionary] = AnimationSteps.build(events, before, b)
		var blk: float = float(NA.script("res://src/presentation/animation_steps.gd").call("cart_block", steps))
		assert_lte(blk, 0.5 + 0.0005, "cart at column %d: the gate's cart block is 0.5 s at most" % x)
		assert_almost_eq(blk, 0.0, 0.0005, "cart at column %d: actual block is 0 s, input accepted from the roll's start" % x)
		var ri: int = -1
		for i in range(steps.size()):
			if String(steps[i].type) == "cart_roll_off":
				ri = i
		var starts: Array[float] = AnimationSteps.start_times(steps)
		assert_gte(ri, 0)
		if ri >= 0:
			assert_lte(AnimationSteps.still_time(steps), starts[ri] + 0.5 + 0.0005, "cart at column %d: the move is still at most 0.5 s after the roll starts" % x)


# ---------------------------------------------------------------- scene level
## Plays `move` and records, in seconds since play(): when a roll node is first seen, when the queue is free, when the roll nodes are gone, and the roll's x and wheel angle per frame.
## Runs until the queue is free AND no roll node is left (8 s cap). `watch` is called every frame with (queue, view).
func _play(s: Dictionary, move: Callable, watch: Callable = Callable()) -> Dictionary:
	var board: BoardModel = s.board
	var q: AnimationQueue = s.q
	var before: Dictionary = BoardSnapshot.piece_grid(board)
	var events: Array[BoardEvent] = move.call(board)
	var seen: int = 0
	var xs: Array[float] = []
	var spins: Array[float] = []
	var t_seen: float = -1.0
	var t_free: float = -1.0
	var t_gone: float = -1.0
	var alive_at_free: bool = false
	var kinds: Array[String] = []
	q.play(events, before, board)
	var t0: int = Time.get_ticks_usec()
	while float(Time.get_ticks_usec() - t0) / 1e6 < 8.0:
		await get_tree().process_frame
		var now: float = float(Time.get_ticks_usec() - t0) / 1e6
		var nodes: Array[Node] = _rolls(s.view)
		seen = maxi(seen, nodes.size())
		if not nodes.is_empty() and t_seen < 0.0:
			t_seen = now
		for n in nodes:
			xs.append(float(n.call("center_x")))
			spins.append(float(n.call("wheel_rotation")))
			var k: String = String(n.call("kind"))
			if not kinds.has(k):
				kinds.append(k)
		if t_free < 0.0 and not q.is_playing():
			t_free = now
			alive_at_free = not nodes.is_empty()
		if t_seen >= 0.0 and nodes.is_empty() and t_gone < 0.0:
			t_gone = now
		if watch.is_valid():
			watch.call(q, s.view)
		if not q.is_playing() and nodes.is_empty() and (t_seen >= 0.0 or now > 3.0):
			break
	return {"events": events, "seen": seen, "xs": xs, "spins": spins, "t_seen": t_seen, "t_free": t_free, "t_gone": t_gone, "alive_at_free": alive_at_free, "kinds": kinds}


func _api_ok() -> bool:
	for fn in ["kind", "wheel_rotation", "center_x", "is_cart_roll"]:
		if not NA.has_fn("res://scenes/greybox/cart_fx.gd", fn):
			fail_test("missing API: CartFx.%s() (tests/API_CONTRACT.md section 70.4)" % fn)
			return false
	return true


## Adds a second, valid move far from the cart (three blues along row 8) and returns it.
func _add_second_move(board: BoardModel) -> Callable:
	BB.put(board, "B", [[5, 8], [6, 8], [8, 7]])
	return func(b: BoardModel) -> Array[BoardEvent]: return MatchResolver.swap(b, Vector2i(7, 8), Vector2i(7, 7))


## Plays the first move until the roll node is alive, returns the time (since play()) of its first frame, or -1.
func _until_roll(s: Dictionary, t0: int, until_free: bool) -> float:
	var q: AnimationQueue = s.q
	var t_roll: float = -1.0
	while float(Time.get_ticks_usec() - t0) / 1e6 < 6.0:
		await get_tree().process_frame
		if t_roll < 0.0 and not _rolls(s.view).is_empty():
			t_roll = float(Time.get_ticks_usec() - t0) / 1e6
		if t_roll >= 0.0 and (not until_free or not q.is_playing()):
			break
	return t_roll


func test_IR297_T1_scene_the_cart_node_rolls_left_turns_its_wheels_and_is_gone_at_the_end() -> void:
	if not _api_ok():
		return
	var s: Dictionary = R10.scene_on(self, _board(1))
	var r: Dictionary = await _play(s, _move(1))
	assert_gte(int(r.seen), 1, "a rolling cart node existed while the roll played")
	var xs: Array = r.xs
	if xs.size() >= 2:
		assert_lt(float(xs[xs.size() - 1]), float(xs[0]), "the cart's x decreased")
		assert_ne(snappedf(float((r.spins as Array)[(r.spins as Array).size() - 1]), 0.001), snappedf(float((r.spins as Array)[0]), 0.001), "the wheel rotation changed")
	assert_gte(float(r.t_gone), 0.0, "the roll's nodes were freed")
	assert_lte(float(r.t_gone) - float(r.t_seen), AnimationSteps.PACE_FACTOR + 0.2, "the roll's nodes are freed within 1.15 s of its start (plus a frame or two of slack)")
	assert_eq(_all_cart_fx(s.view), 0, "no cart or wheel node is left in the scene at the end (IR-297 (4))")


func test_IR243_iv_the_gate_opens_from_the_rolls_start_and_the_roll_goes_on_as_a_free_effect() -> void:
	if not _api_ok():
		return
	var s: Dictionary = R10.scene_on(self, _board(1))
	var r: Dictionary = await _play(s, _move(1))
	assert_gte(float(r.t_seen), 0.0, "the roll was seen")
	assert_true(bool(r.alive_at_free), "the queue was free while the roll was still playing (the old 'the move ends when the cart has rolled out' is gone)")
	assert_lte(float(r.t_free) - float(r.t_seen), 0.5 + 0.1, "the gate opens at most 0.5 s after the roll's first frame (actual 0)")
	assert_true((r.kinds as Array).has("free"), "after the move the roll goes on as an independent CartFx of kind 'free'")


func test_IR297_T2a_a_swap_tapped_0_1_s_after_the_roll_starts_is_accepted_and_the_roll_ends_by_1_15_s() -> void:
	if not _api_ok():
		return
	var board: BoardModel = _board(1)
	var second: Callable = _add_second_move(board)
	var s: Dictionary = R10.scene_on(self, board)
	var q: AnimationQueue = s.q
	var before: Dictionary = BoardSnapshot.piece_grid(board)
	q.play(_move(1).call(board), before, board)
	var t0: int = Time.get_ticks_usec()
	var t_roll: float = await _until_roll(s, t0, false)
	assert_gte(t_roll, 0.0, "the roll started")
	if t_roll < 0.0:
		return
	while float(Time.get_ticks_usec() - t0) / 1e6 < t_roll + 0.1:
		await get_tree().process_frame
	assert_false(q.is_playing(), "0.1 s after the roll starts the gate is open: the swap is accepted at once, not queued behind the roll")
	var before2: Dictionary = BoardSnapshot.piece_grid(board)
	var events2: Array[BoardEvent] = second.call(board)
	assert_gt(events2.size(), 0, "precondition: the second swap is a real move")
	q.play(events2, before2, board)
	await get_tree().process_frame
	assert_true(q.is_playing(), "the next move plays")
	assert_false(_rolls(s.view).is_empty(), "the roll is still playing during the next move's first frames")
	while float(Time.get_ticks_usec() - t0) / 1e6 < t_roll + AnimationSteps.PACE_FACTOR + 0.2:
		await get_tree().process_frame
	assert_eq(_rolls(s.view).size(), 0, "the cart node is gone by 1.15 s after its start, while or after the next move")


func test_IR297_T2_a_cart_finished_on_the_winning_move_is_gone_when_the_roll_ends_or_at_abort() -> void:
	if not _api_ok():
		return
	var s: Dictionary = R10.scene_on(self, _board(1, true))
	var r: Dictionary = await _play(s, _move(1))
	var won: bool = false
	for e in r.events:
		if String(e.type) == "win":
			won = true
	assert_true(won, "precondition: the cart was the only goal, so the move wins")
	assert_gte(int(r.seen), 1, "the cart rolled")
	assert_eq(_all_cart_fx(s.view), 0, "no cart node exists once the roll has ended (the winning move has no next move)")
	var s2: Dictionary = R10.scene_on(self, _board(1, true))
	var state: Dictionary = {"cut": false}
	var watch: Callable = func(q: AnimationQueue, view: Node) -> void:
		if not bool(state.cut) and not _rolls(view).is_empty():
			state.cut = true
			q.abort_playback()
	await _play(s2, _move(1), watch)
	await get_tree().process_frame
	assert_true(bool(state.cut))
	assert_eq(_all_cart_fx(s2.view), 0, "the result cuts a roll still playing: no cart node when the win popup shows")


func test_IR297_T3_skip_during_the_roll_removes_the_cart_in_the_next_frame() -> void:
	if not _api_ok():
		return
	var s: Dictionary = R10.scene_on(self, _board(1))
	var state: Dictionary = {"skipped": false}
	var watch: Callable = func(q: AnimationQueue, view: Node) -> void:
		if not bool(state.skipped) and not _rolls(view).is_empty():
			state.skipped = true
			q.skip()
	await _play(s, _move(1), watch)
	await get_tree().process_frame
	await get_tree().process_frame
	assert_true(bool(state.skipped), "Skip was pressed while the cart rolled")
	assert_eq(_all_cart_fx(s.view), 0, "the cart node is gone the frame after Skip (test 3)")


func test_IR297_T3b_skip_during_the_next_move_frees_the_free_roll_left_over_from_the_move_before() -> void:
	if not _api_ok():
		return
	var board: BoardModel = _board(1)
	var second: Callable = _add_second_move(board)
	var s: Dictionary = R10.scene_on(self, board)
	var q: AnimationQueue = s.q
	q.play(_move(1).call(board), BoardSnapshot.piece_grid(board), board)
	var t0: int = Time.get_ticks_usec()
	await _until_roll(s, t0, true)
	assert_false(_rolls(s.view).is_empty(), "precondition: the free roll is alive after the first move finished")
	if _rolls(s.view).is_empty():
		return
	var before2: Dictionary = BoardSnapshot.piece_grid(board)
	q.play(second.call(board), before2, board)
	await get_tree().process_frame
	q.skip()
	await get_tree().process_frame
	await get_tree().process_frame
	assert_eq(_all_cart_fx(s.view), 0, "Skip frees the leftover free roll too (IR-243 (iv))")


func test_IR297_T5_a_quit_mid_roll_and_a_restart_leave_no_cart_node() -> void:
	if not _api_ok():
		return
	var s: Dictionary = R10.scene_on(self, _board(1))
	var state: Dictionary = {"aborted": false}
	var watch: Callable = func(q: AnimationQueue, view: Node) -> void:
		if not bool(state.aborted) and not _rolls(view).is_empty():
			state.aborted = true
			q.abort_playback()
	await _play(s, _move(1), watch)
	await get_tree().process_frame
	assert_true(bool(state.aborted), "the move was cut off while the cart rolled")
	assert_eq(_all_cart_fx(s.view), 0, "after the quit no cart or wheel node is left (IR-297 (4), test 5)")
	(s.view as GreyboxBoardView).setup(_board(6))
	await get_tree().process_frame
	assert_eq(_all_cart_fx(s.view), 0, "after a restart (setup) no cart node is left for the next attempt")


func test_IR297_T5b_a_free_roll_left_after_the_move_finished_does_not_survive_board_setup() -> void:
	if not _api_ok():
		return
	var s: Dictionary = R10.scene_on(self, _board(1))
	var board: BoardModel = s.board
	(s.q as AnimationQueue).play(_move(1).call(board), BoardSnapshot.piece_grid(board), board)
	await _until_roll(s, Time.get_ticks_usec(), true)
	assert_false(_rolls(s.view).is_empty(), "precondition: the queue is free and the free roll is alive")
	(s.view as GreyboxBoardView).setup(_board(6))
	await get_tree().process_frame
	assert_eq(_all_cart_fx(s.view), 0, "board setup (restart, new level, quit) frees a leftover free roll (IR-297 (7))")


func test_IR297_T5c_abort_playback_after_the_move_finished_frees_the_free_roll() -> void:
	if not _api_ok():
		return
	var s: Dictionary = R10.scene_on(self, _board(1))
	var board: BoardModel = s.board
	var q: AnimationQueue = s.q
	q.play(_move(1).call(board), BoardSnapshot.piece_grid(board), board)
	await _until_roll(s, Time.get_ticks_usec(), true)
	assert_false(_rolls(s.view).is_empty(), "precondition: the free roll is alive")
	q.abort_playback()
	await get_tree().process_frame
	assert_eq(_all_cart_fx(s.view), 0, "abort frees the free roll even when no move is playing")
