# GUT tests for IR-167 (owner round 8 item 1): a swap demo (idle hint, teaching swap, first_move hand, level 1 hint) slides the REAL two board pictures,
# makes no copy, leaves nothing drawn under them, snaps back at the loop's reset (OQ-253 default A) and commits nothing.
# NEW API (tests/API_CONTRACT.md section 47.1), on the real GreyboxBoardView node (no scene needed):
#   start_swap_demo(a: Vector2i, b: Vector2i) -> void     takes the two picture nodes already on the cells and slides them (loop 1.15 s: slide 0.35, hold 0.8)
#   swap_demo_running() -> bool;  swap_demo_time() -> float (seconds into the current loop, 0..1.15);  swap_demo_tick(delta: float) -> void (what _process calls)
#   stop_swap_demo() -> void                              both pictures to their own cell centres in the same frame, scale (1,1), rotation 0, no tween
#   piece_picture_count() -> int                          every piece picture node of the view
#   cell_picture(cell: Vector2i) -> Node2D                the picture node standing on the cell (null when none)
#   board_pictures_at(cell: Vector2i) -> Array            the visible piece pictures whose centre is inside the cell's square (a sliding piece counts where it is)
#   play_step(step) of a real "swap" step ends a running demo first (same frame).
#   TutorialHand.show_swap no longer adds picture copies: copies_visible() is false and the parent gets no new child.
# Every check also compares the BoardModel hash (cells, obstacles, goals, moves, coins, random state) before, during and after.
# Check: run the GUT suite on res://tests/presentation.
extends GutTest

const R8 := preload("res://tests/helpers/round8.gd")
const NA := preload("res://tests/helpers/new_api.gd")
const FRAME: float = 1.0 / 60.0
const LOOP: float = 1.15
const SLIDE: float = 0.35
const NEED: Array[String] = ["start_swap_demo", "swap_demo_running", "swap_demo_time", "swap_demo_tick", "stop_swap_demo", "piece_picture_count", "cell_picture", "board_pictures_at"]


func _view(board: BoardModel) -> GreyboxBoardView:
	var view: GreyboxBoardView = GreyboxBoardView.new()
	add_child_autofree(view)
	view.setup(board)
	view.set_process(false)   # the test drives the demo clock itself
	for fn in NEED:
		if not view.has_method(fn):
			fail_test("missing API: GreyboxBoardView.%s (tests/API_CONTRACT.md section 47.1)" % fn)
			return null
	return view


## The level's board and the two cells its swap hint names (HintFinder.find, the same call the idle hint makes).
func _setup(level: int) -> Dictionary:
	var att: LevelAttempt = LevelLoader.load_file("res://levels/level_%03d.json" % level, {"seed": 11})
	var hint: Dictionary = HintFinder.find(att.board, att.level)
	var cells: Array = hint.get("cells", [])
	if String(hint.get("kind", "")) != "swap" or cells.size() != 2:
		fail_test("level %d: expected a swap hint, got %s" % [level, hint])
		return {}
	var view: GreyboxBoardView = _view(att.board)
	if view == null:
		return {}
	return {"board": att.board, "view": view, "a": cells[0], "b": cells[1]}


func _centre_of(view: GreyboxBoardView, c: Vector2i) -> Vector2:
	return (view.cell_picture(c) as Node2D).position


## Runs the checks of IR-167 cases 1 to 4 (and 6) for one level: 3 loops at 1/60 s.
func _run_level(level: int) -> void:
	var s: Dictionary = _setup(level)
	if s.is_empty():
		return
	var view: GreyboxBoardView = s.view
	var board: BoardModel = s.board
	var a: Vector2i = s.a
	var b: Vector2i = s.b
	var na: Node2D = view.cell_picture(a)
	var nb: Node2D = view.cell_picture(b)
	assert_not_null(na, "level %d: a picture stands on %s" % [level, a])
	assert_not_null(nb, "level %d: a picture stands on %s" % [level, b])
	if na == null or nb == null:
		return
	var home_a: Vector2 = na.position
	var home_b: Vector2 = nb.position
	var count0: int = view.piece_picture_count()
	var hash0: int = R8.model_hash(board)
	var others: Dictionary = {}
	for y in range(board.height):
		for x in range(board.width):
			var c: Vector2i = Vector2i(x, y)
			if c != a and c != b and view.cell_picture(c) != null:
				others[c] = (view.cell_picture(c) as Node2D).position
	view.start_swap_demo(a, b)
	assert_true(view.swap_demo_running(), "level %d: the demo runs" % level)
	var wraps: int = 0
	var prev_t: float = -1.0
	for k in range(int(3.0 * LOOP / FRAME) + 2):
		var t: float = view.swap_demo_time()
		var tag: String = "level %d frame %d (t=%.3f)" % [level, k, t]
		if t < prev_t - 0.0001:
			wraps += 1
			assert_lt(na.position.distance_to(home_a), 0.001, "%s: at the loop reset the real picture is home in the same frame" % tag)
			assert_lt(nb.position.distance_to(home_b), 0.001, "%s: ... both pictures" % tag)
			assert_eq(na.scale, Vector2.ONE, "%s: scale 1" % tag)
			assert_almost_eq(na.rotation, 0.0, 0.0001, "%s: rotation 0" % tag)
		prev_t = t
		assert_eq(view.piece_picture_count(), count0, "%s: the same number of piece pictures (no copy, no extra node)" % tag)
		assert_eq(R8.model_hash(board), hash0, "%s: the model is unchanged" % tag)
		assert_true(view.cell_picture(a) == na or view.cell_picture(a) == null or view.cell_picture(a) == nb, "%s: no new node stands on the origin cell" % tag)
		for c in [a, b]:
			for node in view.board_pictures_at(c):
				assert_true(node == na or node == nb, "%s: only a sliding real piece shows on %s (no ghost)" % [tag, c])
		if t < 0.0001:
			assert_eq(view.board_pictures_at(a), [na], "%s: at the start each cell holds only its own piece" % tag)
			assert_eq(view.board_pictures_at(b), [nb], "%s" % tag)
		elif t >= SLIDE + 0.001:
			assert_eq(view.board_pictures_at(a), [nb], "%s: at the slide's end the cell holds the other piece" % tag)
			assert_eq(view.board_pictures_at(b), [na], "%s" % tag)
			assert_lt(na.position.distance_to(home_b), 0.001, "%s: held exactly (no frame between)" % tag)
		for c in others:
			assert_lt((view.cell_picture(c) as Node2D).position.distance_to(others[c]), 0.001, "%s: cell %s untouched" % [tag, c])
		if get_fail_count() > 12:
			return
		view.swap_demo_tick(FRAME)
	assert_gte(wraps, 2, "level %d: three loops show at least two resets" % level)
	view.stop_swap_demo()
	assert_false(view.swap_demo_running())
	assert_eq(view.piece_picture_count(), count0, "level %d: the same piece pictures after the demo" % level)
	assert_eq(R8.model_hash(board), hash0, "level %d: the model is unchanged after the demo" % level)
	assert_eq(view.cell_picture(a), na, "level %d: the same node is back on its own cell" % level)
	assert_lt(na.position.distance_to(home_a), 0.001)


func test_IR167_level_1_real_pieces_no_copy_no_ghost_model_unchanged_for_three_loops() -> void:
	_run_level(1)


func test_IR167_level_5_teaching_swap_the_same_generic_rule() -> void:
	_run_level(5)


func test_IR167_level_9_idle_hint_the_same_generic_rule() -> void:
	_run_level(9)


func test_IR167_the_sliding_nodes_are_the_nodes_cell_picture_returned_before() -> void:
	var s: Dictionary = _setup(1)
	if s.is_empty():
		return
	var view: GreyboxBoardView = s.view
	var na: Node2D = view.cell_picture(s.a)
	var nb: Node2D = view.cell_picture(s.b)
	view.start_swap_demo(s.a, s.b)
	for t in [0.0, 0.1, 0.35, 0.5, 1.1]:
		while view.swap_demo_time() + 0.0001 < t:
			view.swap_demo_tick(0.05 if t - view.swap_demo_time() > 0.05 else maxf(t - view.swap_demo_time(), 0.001))
		var in_play: Array = []
		for c in [s.a, s.b]:
			for n in view.board_pictures_at(c):
				if not in_play.has(n):
					in_play.append(n)
		for n in in_play:
			assert_true(n == na or n == nb, "t=%.2f: every picture on the two cells is one of the two original nodes" % t)
	assert_not_null(na.get_parent(), "the original nodes are still in the view")


func test_IR167_the_pictures_cross_and_trade_places_during_the_slide() -> void:
	var s: Dictionary = _setup(1)
	if s.is_empty():
		return
	var view: GreyboxBoardView = s.view
	var na: Node2D = view.cell_picture(s.a)
	var nb: Node2D = view.cell_picture(s.b)
	var home_a: Vector2 = na.position
	var home_b: Vector2 = nb.position
	view.start_swap_demo(s.a, s.b)
	for i in range(12):   # 0.2 s into the slide
		view.swap_demo_tick(FRAME)
	assert_gt(na.position.distance_to(home_a), 1.0, "mid-slide the piece has left its cell")
	assert_gt(nb.position.distance_to(home_b), 1.0)
	for i in range(30):
		view.swap_demo_tick(FRAME)   # now in the hold
	assert_lt(na.position.distance_to(home_b), 0.001, "after the slide the pieces have traded places")
	assert_lt(nb.position.distance_to(home_a), 0.001)


func test_IR167_a_touch_in_the_middle_of_a_slide_snaps_both_pictures_home_in_that_frame() -> void:
	var s: Dictionary = _setup(1)
	if s.is_empty():
		return
	var view: GreyboxBoardView = s.view
	var board: BoardModel = s.board
	var na: Node2D = view.cell_picture(s.a)
	var nb: Node2D = view.cell_picture(s.b)
	var home_a: Vector2 = na.position
	var home_b: Vector2 = nb.position
	var hash0: int = R8.model_hash(board)
	view.start_swap_demo(s.a, s.b)
	for i in range(12):
		view.swap_demo_tick(FRAME)
	assert_gt(na.position.distance_to(home_a), 1.0, "precondition: the piece is mid-slide at 0.2 s")
	view.stop_swap_demo()
	assert_false(view.swap_demo_running())
	for n in [na, nb]:
		assert_eq((n as Node2D).scale, Vector2.ONE, "scale 1.0 at once")
		assert_almost_eq((n as Node2D).rotation, 0.0, 0.0001)
	assert_lt(na.position.distance_to(home_a), 0.001, "home in the same frame, no tween")
	assert_lt(nb.position.distance_to(home_b), 0.001)
	assert_eq(R8.model_hash(board), hash0)
	view.swap_demo_tick(1.0)   # a stopped demo does not move anything any more
	assert_lt(na.position.distance_to(home_a), 0.001, "nothing moves after the stop")


func test_IR167_a_real_swap_during_a_demo_snaps_back_first_then_plays_from_rest() -> void:
	var s: Dictionary = _setup(1)
	if s.is_empty():
		return
	var view: GreyboxBoardView = s.view
	var na: Node2D = view.cell_picture(s.a)
	var home_a: Vector2 = na.position
	view.start_swap_demo(s.a, s.b)
	for i in range(12):
		view.swap_demo_tick(FRAME)
	assert_gt(na.position.distance_to(home_a), 1.0, "precondition: mid-slide")
	var p: Vector2i = Vector2i(7, 7)
	var q: Vector2i = Vector2i(7, 8)
	view.play_step({"type": "swap", "from": p, "to": q, "duration": 0.12, "ease": "back", "overshoot": 0.10})
	assert_false(view.swap_demo_running(), "the real swap ends the demo")
	assert_lt(na.position.distance_to(home_a), 0.001, "the demo picture is back home in the same frame as the touch")
	assert_eq(na.scale, Vector2.ONE)


func test_IR167_the_hand_adds_no_picture_copies_and_the_scene_starts_the_demo_on_the_board_view() -> void:
	var hand: TutorialHand = TutorialHand.new()
	var parent: Node2D = Node2D.new()
	add_child_autofree(parent)
	parent.add_child(hand)
	var before: int = parent.get_child_count()
	hand.show_swap(Vector2i(3, 5), Vector2i(2, 5), 100.0)
	assert_eq(parent.get_child_count(), before, "show_swap adds no picture to its parent")
	assert_false(hand.copies_visible(), "no copies are drawn")
	hand.stop()
	assert_eq(parent.get_child_count(), before)
	var source: String = FileAccess.get_file_as_string("res://scenes/greybox/greybox.gd")
	# IR-257 (27 Dec 2026): the idle hint is a wiggle and no longer starts a demo; only the first_move prompt does.
	assert_gte(source.count("start_swap_demo("), 1, "the first_move prompt starts the demo on the board view (the idle hint no longer does, IR-257)")
	var hand_src: String = FileAccess.get_file_as_string("res://scenes/greybox/tutorial_hand.gd")
	assert_false(hand_src.contains("GreyboxPieceTile.new()"), "the hand no longer builds piece copies")
