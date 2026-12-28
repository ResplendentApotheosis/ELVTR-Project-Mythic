# GUT tests for IR-149 (playtest round 3 note H, owner numbers of round 4): a swap hint shows the two pieces trading places in a loop while the hand
# drags the MOVER (the piece that forms the taught match; a tie goes to the right-hand piece of a pair or the lower piece of a column).
# Level 1: the hand starts on the red peach (3,5) and drags it left onto the blue fan (2,5); cells are (x, y). Presentation only: no move, coin or draw.
# Loop (OQ-243 (j) option A): slide 0.35 s, then the swapped result holds for a 0.8 s pause with the fingertip on the mover, then an instant reset: 1.15 s.
# NEW API (tests/API_CONTRACT.md section 42.11; the rule's swap_preview(t) and fingertip_cell(board) are written as pure statics so no scene is needed):
#   HintFinder.mover(board: BoardModel, a: Vector2i, b: Vector2i, level: Dictionary = {}) -> Vector2i   a or b: the mover, whatever the argument order
#   TutorialHand (scenes/greybox/tutorial_hand.gd), static, positions in board pixels (cell (x, y) is the square at (x*cs, y*cs) of size cs):
#     loop_length() -> float 1.15;  slide_time() -> float 0.35;  pause_time() -> float 0.8
#     swap_preview(mover: Vector2i, other: Vector2i, cell_size: float, t: float) -> Dictionary
#         {"hand": Vector2 (the FINGERTIP), "mover_piece": Vector2, "other_piece": Vector2 (picture centres)}; t wraps every loop_length()
#         slide [0, 0.35): swap-eased slide (ease-out-back family) of hand and both pictures; pause [0.35, 1.15): everything at the end;
#         at t = 1.15 (= 0) everything is back at the start. Start: hand and mover_piece on the mover's centre, other_piece on the other's centre.
#         End: mover_piece on the other's centre, other_piece on the mover's centre, hand on the other's centre.
#     fingertip_cell(hand: Vector2, cell_size: float) -> Vector2i             the cell the fingertip is inside
#   TutorialHand instance: show_swap(mover: Vector2i, other: Vector2i, cell_size: float) starts the loop (the hand and two picture copies show);
#       copies_visible() -> bool; stop() hides the hand and the copies at once.
#   greybox.gd shows every swap hint (the idle hint and the `first_move` prompt) with show_swap, not point().
# Check: run the GUT suite on res://tests/game.
extends GutTest

const NA := preload("res://tests/helpers/new_api.gd")
const BB := preload("res://tests/helpers/board_builder.gd")
const HF: String = "res://src/game/hint_finder.gd"
const HAND: String = "res://scenes/greybox/tutorial_hand.gd"
const CS: float = 100.0
const EPS: float = 0.001


func _mover(board: BoardModel, a: Vector2i, b: Vector2i) -> Variant:
	return NA.call_static(self, HF, "mover", [board, a, b, {}])


func _preview(mover: Vector2i, other: Vector2i, t: float) -> Dictionary:
	var v: Variant = NA.call_static(self, HAND, "swap_preview", [mover, other, CS, t])
	return v if v is Dictionary else {}


func _tip_cell(hand: Vector2) -> Vector2i:
	var v: Variant = NA.call_static(self, HAND, "fingertip_cell", [hand, CS])
	return v if v is Vector2i else Vector2i(-99, -99)


func _centre(c: Vector2i) -> Vector2:
	return Vector2((c.x + 0.5) * CS, (c.y + 0.5) * CS)


func _level(n: int) -> LevelAttempt:
	return LevelLoader.load_file("res://levels/level_%03d.json" % n)


# ---------------------------------------------------------------- who is the mover

func test_IR149_level_1_the_mover_is_the_peach_at_3_5_whatever_the_order() -> void:
	var a: LevelAttempt = _level(1)
	assert_eq(a.board.get_color(3, 5), "R", "the peach (red) is at (3,5)")
	assert_eq(a.board.get_color(2, 5), "B", "the fan (blue) is at (2,5)")
	assert_eq(_mover(a.board, Vector2i(2, 5), Vector2i(3, 5)), Vector2i(3, 5), "hint order [2,5],[3,5]")
	assert_eq(_mover(a.board, Vector2i(3, 5), Vector2i(2, 5)), Vector2i(3, 5), "the hand does not use the order of hint_cells")


func test_IR149_level_5_the_mover_is_the_piece_that_completes_the_square() -> void:
	var a: LevelAttempt = _level(5)
	assert_eq(_mover(a.board, Vector2i(4, 4), Vector2i(5, 4)), Vector2i(5, 4), "the blue at (5,4) completes the 2x2 and the Crane")
	assert_eq(_mover(a.board, Vector2i(5, 4), Vector2i(4, 4)), Vector2i(5, 4))


func test_IR149_when_both_pieces_form_lines_the_right_hand_piece_moves() -> void:
	var b: BoardModel = BB.blank()
	BB.put(b, "Y", [[2, 3], [3, 3], [5, 3]])
	BB.put(b, "B", [[4, 3], [6, 3], [7, 3]])
	assert_eq(_mover(b, Vector2i(4, 3), Vector2i(5, 3)), Vector2i(5, 3), "both make a line: the right-hand piece")
	assert_eq(_mover(b, Vector2i(5, 3), Vector2i(4, 3)), Vector2i(5, 3))


func test_IR149_when_both_pieces_form_lines_in_a_column_the_lower_piece_moves() -> void:
	var b: BoardModel = BB.blank()
	BB.put(b, "Y", [[3, 2], [3, 3], [3, 5]])
	BB.put(b, "B", [[3, 4], [3, 6], [3, 7]])
	assert_eq(_mover(b, Vector2i(3, 4), Vector2i(3, 5)), Vector2i(3, 5), "the lower piece")
	assert_eq(_mover(b, Vector2i(3, 5), Vector2i(3, 4)), Vector2i(3, 5))


func test_IR149_when_only_the_left_piece_forms_the_line_it_is_the_mover() -> void:
	var b: BoardModel = BB.blank()
	BB.put(b, "B", [[4, 3], [6, 3], [7, 3]])
	BB.put(b, "Y", [[5, 3]])
	assert_eq(_mover(b, Vector2i(4, 3), Vector2i(5, 3)), Vector2i(4, 3), "the piece that forms the match, not simply the right-hand one")


# ---------------------------------------------------------------- the loop (owner numbers, round 4: slide 0.35 s, pause 0.8 s, loop 1.15 s)

func test_IR149_the_loop_is_1_15_s_long_a_0_35_s_slide_then_a_0_8_s_pause() -> void:
	var v: Variant = NA.call_static(self, HAND, "loop_length", [])
	assert_almost_eq(float(v) if v != null else -1.0, 1.15, EPS)
	var s: Variant = NA.call_static(self, HAND, "slide_time", [])
	var p: Variant = NA.call_static(self, HAND, "pause_time", [])
	assert_almost_eq(float(s) if s != null else -1.0, 0.35, EPS, "the slide lasts 0.35 s (its own demo speed, not the 0.12 s of a real swap)")
	assert_almost_eq(float(p) if p != null else -1.0, 0.8, EPS, "the pause lasts 0.8 s")


func test_IR149_level_1_the_fingertip_starts_in_cell_3_5_the_slide_ends_in_cell_2_5_and_the_result_holds() -> void:
	var m: Vector2i = Vector2i(3, 5)
	var o: Vector2i = Vector2i(2, 5)
	var start: Dictionary = _preview(m, o, 0.0)
	if start.is_empty():
		return
	assert_eq(_tip_cell(start.hand), m, "at the loop start the fingertip is inside the peach's cell (3,5)")
	assert_almost_eq(start.mover_piece.distance_to(_centre(m)), 0.0, EPS, "the peach picture is on (3,5)")
	assert_almost_eq(start.other_piece.distance_to(_centre(o)), 0.0, EPS, "the fan picture is on (2,5)")
	var end: Dictionary = _preview(m, o, 0.35)
	assert_eq(_tip_cell(end.hand), o, "at the slide end (0.35 s) the fingertip is inside the fan's cell (2,5)")
	assert_almost_eq(end.mover_piece.distance_to(_centre(o)), 0.0, EPS, "the peach picture is at (2,5)")
	assert_almost_eq(end.other_piece.distance_to(_centre(m)), 0.0, EPS, "and the fan picture at (3,5)")
	for t in [0.5, 0.8, 1.14]:
		var hold: Dictionary = _preview(m, o, t)
		assert_almost_eq(hold.mover_piece.distance_to(_centre(o)), 0.0, EPS, "the result holds at %s s (the 0.8 s pause)" % t)
		assert_almost_eq(hold.other_piece.distance_to(_centre(m)), 0.0, EPS)
		assert_eq(_tip_cell(hold.hand), o, "the fingertip stays on the mover")


func test_IR149_at_1_15_s_everything_is_back_at_the_start_and_the_loop_repeats() -> void:
	var m: Vector2i = Vector2i(3, 5)
	var o: Vector2i = Vector2i(2, 5)
	var back: Dictionary = _preview(m, o, 1.15)
	if back.is_empty():
		return
	assert_eq(_tip_cell(back.hand), m, "a new loop starts on the mover again")
	assert_almost_eq(back.mover_piece.distance_to(_centre(m)), 0.0, EPS, "the pictures are reset")
	assert_almost_eq(back.other_piece.distance_to(_centre(o)), 0.0, EPS)
	for t in [0.05, 0.2, 0.35, 0.6, 1.1]:
		var a: Dictionary = _preview(m, o, t)
		var b: Dictionary = _preview(m, o, t + 1.15)
		assert_almost_eq(a.hand.distance_to(b.hand), 0.0, EPS, "t=%s repeats one loop later" % t)
		assert_almost_eq(a.mover_piece.distance_to(b.mover_piece), 0.0, EPS)
		assert_almost_eq(a.other_piece.distance_to(b.other_piece), 0.0, EPS)


func test_IR149_the_fingertip_is_never_in_a_third_cell_during_the_slide() -> void:
	for pair in [[Vector2i(3, 5), Vector2i(2, 5)], [Vector2i(5, 4), Vector2i(4, 4)], [Vector2i(3, 5), Vector2i(3, 4)]]:
		var bad: int = 0
		for i in range(0, 201):
			var t: float = 0.35 * float(i) / 200.0
			var p: Dictionary = _preview(pair[0], pair[1], t)
			if p.is_empty():
				return
			var c: Vector2i = _tip_cell(p.hand)
			if c != pair[0] and c != pair[1]:
				bad += 1
		assert_eq(bad, 0, "the fingertip stays in one of the two cells %s" % [pair])


func test_IR149_the_pictures_slide_past_each_other_with_the_swap_ease_and_trade_places() -> void:
	var m: Vector2i = Vector2i(3, 5)
	var o: Vector2i = Vector2i(2, 5)
	var mid: Dictionary = _preview(m, o, 0.175)
	if mid.is_empty():
		return
	assert_lt(mid.mover_piece.x, _centre(m).x - 0.5 * CS * 0.9, "halfway through the slide the peach is more than half way (ease-out family)")
	assert_almost_eq(mid.mover_piece.y, _centre(m).y, EPS, "along the swap line only")
	assert_almost_eq(mid.other_piece.x + mid.mover_piece.x, _centre(m).x + _centre(o).x, 0.02 * CS, "the two pictures mirror each other")
	assert_almost_eq(mid.hand.x, mid.mover_piece.x, 0.5 * CS, "the hand drags the mover: it stays on the peach picture")


func test_IR149_a_vertical_swap_drags_up() -> void:
	var m: Vector2i = Vector2i(3, 6)
	var o: Vector2i = Vector2i(3, 5)
	var p: Dictionary = _preview(m, o, 0.35)
	if p.is_empty():
		return
	assert_eq(_tip_cell(_preview(m, o, 0.0).hand), m)
	assert_eq(_tip_cell(p.hand), o)


func test_IR149_level_1_hint_cells_in_the_file_are_2_5_and_3_5() -> void:
	var text: String = FileAccess.get_file_as_string("res://levels/level_001.json")
	var data: Variant = JSON.parse_string(text)
	assert_true(data is Dictionary, "level 1 parses")
	if data is Dictionary:
		var cells: Array = ((data as Dictionary).get("tutorial", {}) as Dictionary).get("hint_cells", [])
		assert_eq(cells.size(), 2)
		var as_cells: Array = []
		for c in cells:
			as_cells.append(Vector2i(int(c[0]), int(c[1])))
		as_cells.sort()
		assert_eq(as_cells, [Vector2i(2, 5), Vector2i(3, 5)], "the cells are (x,y): the fan (2,5) and the peach (3,5)")


# ---------------------------------------------------------------- the node

func test_IR149_a_touch_removes_the_hand_and_the_copies_at_once() -> void:
	var s: Script = NA.script(HAND)
	if s == null:
		fail_test("missing TutorialHand")
		return
	var hand: Node = s.new() as Node
	add_child_autofree(hand)
	if not hand.has_method("show_swap") or not hand.has_method("copies_visible"):
		fail_test("missing API: TutorialHand.show_swap / copies_visible (API_CONTRACT.md section 42.11)")
		return
	hand.call("show_swap", Vector2i(3, 5), Vector2i(2, 5), CS)
	assert_false(bool(hand.call("copies_visible")), "CHANGED 23 Dec 2026 (IR-167): the hand draws no picture copies; the board view slides the real pieces")
	assert_true((hand as CanvasItem).visible, "the hand shows")
	hand.call("stop")
	assert_false(bool(hand.call("copies_visible")), "a touch leaves no copies")
	assert_false((hand as CanvasItem).visible, "and the hand")


func test_IR149_the_scene_shows_every_swap_hint_with_the_swap_loop() -> void:
	var source: String = FileAccess.get_file_as_string("res://scenes/greybox/greybox.gd")
	# CHANGED 28 Dec 2026 (IR-257): the idle hint is a tile wiggle; only the tutorial prompt (first_move) still calls show_swap / start_swap_demo.
	assert_gte(source.count(".show_swap("), 1, "the first_move prompt calls show_swap")
	var hand_fn: int = source.find("func _update_hand()")
	var hand_end: int = source.find("\nfunc ", hand_fn + 10)
	var hand_src: String = source.substr(hand_fn, hand_end - hand_fn)
	assert_false(hand_src.contains("show_swap(") or hand_src.contains("start_swap_demo("), "IR-257: the idle hint (_update_hand) runs no swap loop and no swap demo")
	assert_false(source.contains("hand.point(BoardInput.cell_center(_hint_cells[0]"), "the old point() slide is not used for the idle hint")


# ---------------------------------------------------------------- level 1 at the first input (owner round 5: exactly one pointer, on the peach swap)

const SCENE: String = "res://scenes/greybox/greybox.tscn"
var _scratch: Array[String] = []


func after_each() -> void:
	for p in _scratch:
		for f in [p, p + ".tmp", p + ".bak"]:
			if FileAccess.file_exists(f):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	_scratch = []


func test_IR149_level_1_first_input_fingertip_cell_is_3_5_or_2_5_never_a_bramble() -> void:
	var mover: Variant = _mover(_level(1).board, Vector2i(2, 5), Vector2i(3, 5))
	if not (mover is Vector2i):
		return
	var other: Vector2i = Vector2i(2, 5) if mover == Vector2i(3, 5) else Vector2i(3, 5)
	var allowed: Array = [Vector2i(3, 5), Vector2i(2, 5)]
	for t in [0.0, 0.1, 0.2, 0.35, 0.6, 1.14]:
		var p: Dictionary = _preview(mover, other, t)
		if p.is_empty():
			return
		var c: Vector2i = _tip_cell(p.hand)
		assert_true(allowed.has(c), "t=%s: the fingertip is in (3,5) or (2,5), not %s" % [t, c])
		assert_ne(_level(1).board.content_id(c.x, c.y), "OB02", "t=%s: never on a bramble cell" % t)


## The real scene: level 1, first input, before any touch -> exactly one visible pointer (the swap hand) and its fingertip is in (3,5) or (2,5).
func test_IR149_level_1_scene_at_first_input_has_exactly_one_pointer_on_the_swap() -> void:
	var scene: Control = (load(SCENE) as PackedScene).instantiate() as Control
	var path: String = "user://zf_ir149_%d.json" % Time.get_ticks_usec()
	_scratch.append(path)
	scene.set("save_path", path)   # before _ready, so the real user://greybox_save.json is never opened
	add_child_autofree(scene)
	var s: SaveService = SaveService.new(path, Callable(scene, "_now"))
	s.debug_set({"next_level": 1, "coins": 0, "lives": 5, "seen_beats": [1, 7, 15], "tutorial_seen": []})
	scene.save = s
	scene.session = LevelSession.new(LevelLoader.level_path(1), s)
	scene.call("show_home")
	await get_tree().process_frame
	var play: Button = (scene.get("home_view") as Node).find_child("PlayButton", true, false) as Button
	if play == null:
		fail_test("no PlayButton on the home view")
		return
	play.pressed.emit()
	for i in range(6):
		await get_tree().process_frame
	var session: LevelSession = scene.get("session") as LevelSession
	assert_eq(session.level_id(), 1)
	assert_eq(session.state, LevelSession.PLAYING, "level 1 is PLAYING")
	var hands: Array[TutorialHand] = []
	for n in scene.find_children("*", "TutorialHand", true, false):
		if (n as TutorialHand).visible:
			hands.append(n as TutorialHand)
	assert_eq(hands.size(), 1, "exactly one pointer is visible at the first input")
	if hands.size() == 1:
		var grid: Node2D = scene.get("board_grid") as Node2D
		var local: Vector2 = grid.get_global_transform().affine_inverse() * hands[0].global_position
		var c: Vector2i = TutorialHand.fingertip_cell(local, float(grid.get("cell_size")))
		assert_true(c == Vector2i(3, 5) or c == Vector2i(2, 5), "the fingertip is in (3,5) or (2,5), not %s" % c)
