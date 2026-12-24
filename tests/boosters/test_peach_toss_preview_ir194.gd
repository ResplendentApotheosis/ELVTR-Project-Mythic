# GUT tests for IR-194 (owner round 10 item 8, 24 Dec 2026; look PROVISIONAL, OQ-275): when the Peach Toss pop-up opens over a tapped cell the board shows its 4 lines (row, column, "\" and "/" diagonals) as
# highlighted arrows over exactly the cells each would hit, with an arrowhead at each end; the preview is made by the SAME function as the use (BoosterService.peach_line_cells) and goes away in the
# frame the pop-up closes. Presentation only: no spending, no move, no model change.
# NEW API (tests/API_CONTRACT.md section 49.8), on GreyboxBoardView (scenes/greybox/greybox_board_view.gd):
#   show_line_preview(cell: Vector2i)       draws the 4 lines through `cell` from BoosterService.peach_line_cells(board, cell, line) (reuses nodes, none made during play)
#   hide_line_preview()                     removes / hides them in that call
#   line_preview() -> Dictionary            {} when hidden; else {line: {"cells": Array[Vector2i], "arrows": [first_cell, last_cell], "bright": bool}} for each of BoosterService.PEACH_LINES; "tapped": cell is also stored under key "tapped"
#   set_line_pressed(line: String)          that line's preview gets "bright": true (all others false); "" clears
#   line_preview_node_count() -> int        nodes the preview owns (0 when hidden)
#   GreyboxScene._show_line_popup() shows the preview when the pop-up opens and hides it when it closes; a refusal for coins that keeps the pop-up open keeps the preview.
# Check: run res://tests/boosters/test_peach_toss_preview_ir194.gd.
extends GutTest

const R8 := preload("res://tests/helpers/round8.gd")
const R9 := preload("res://tests/helpers/round9.gd")
const BB := preload("res://tests/helpers/board_builder.gd")
const TAP: Vector2i = Vector2i(2, 3)


func _view(board: BoardModel) -> GreyboxBoardView:
	var view: GreyboxBoardView = GreyboxBoardView.new()
	add_child_autofree(view)
	view.setup(board)
	return view


func _have(view: GreyboxBoardView, fn: String) -> bool:
	return R9.need_method(self, view, fn, "GreyboxBoardView")


func _cells(list: Array) -> Array:
	var out: Array = []
	for p in list:
		out.append(Vector2i(int(p[0]), int(p[1])))
	return out


func test_IR194_T1_four_lines_with_the_cells_of_ir_99_and_arrowheads_at_both_ends() -> void:
	var board: BoardModel = BB.blank()
	var view: GreyboxBoardView = _view(board)
	if not _have(view, "show_line_preview") or not _have(view, "line_preview"):
		return
	view.show_line_preview(TAP)
	var p: Dictionary = view.line_preview()
	for line in BoosterService.PEACH_LINES:
		assert_true(p.has(line), "%s is drawn" % line)
	if not p.has("row"):
		return
	assert_eq((p.row.cells as Array).size(), 9, "row 3: (0,3) to (8,3)")
	assert_eq((p.col.cells as Array).size(), 9, "column 2: (2,0) to (2,8)")
	assert_eq((p.diag_down_right.cells as Array).size(), 8, "\\ through (2,3): 8 cells")
	assert_eq((p.diag_down_left.cells as Array).size(), 6, "/ through (2,3): 6 cells")
	for line in BoosterService.PEACH_LINES:
		var want: Array[Vector2i] = BoosterService.peach_line_cells(board, TAP, line)
		var got: Array = p[line].cells
		assert_eq(got.size(), want.size(), "%s: the same number of cells as the use" % line)
		for c in want:
			assert_true(got.has(c), "%s: %s is previewed" % [line, c])
		assert_true(got.has(TAP), "%s: the tapped cell is on every line" % line)
		var arrows: Array = p[line].arrows
		assert_eq(arrows.size(), 2, "%s: an arrowhead at each end" % line)
		if arrows.size() == 2 and not want.is_empty():
			assert_true(arrows.has(want[0]) and arrows.has(want[want.size() - 1]), "%s: at the first and the last covered cell" % line)
	assert_eq(p.get("tapped"), TAP, "the tapped cell is marked")


func test_IR194_T2_a_corner_cell_still_shows_all_four_lines_one_of_them_a_single_cell() -> void:
	var view: GreyboxBoardView = _view(BB.blank())
	if not _have(view, "show_line_preview"):
		return
	view.show_line_preview(Vector2i(8, 8))
	var p: Dictionary = view.line_preview()
	for line in BoosterService.PEACH_LINES:
		assert_true(p.has(line), "%s present at the corner" % line)
	if p.has("diag_down_left"):
		assert_eq((p.diag_down_left.cells as Array).size(), 1, "the / line covers only (8,8)")
		assert_eq((p.diag_down_right.cells as Array).size(), 9, "the \\ line covers the whole diagonal")
		assert_true(p.diag_down_left.has("arrows"), "a marked cell without a body (still has its entry)")


func test_IR194_T3_a_board_with_a_void_block_skips_the_voids_and_equals_the_use() -> void:
	var att: LevelAttempt = LevelLoader.load_file("res://levels/level_018.json", {"seed": 2})
	var view: GreyboxBoardView = _view(att.board)
	if not _have(view, "show_line_preview"):
		return
	var tap: Vector2i = Vector2i(-1, -1)
	for y in range(att.board.height):
		for x in range(att.board.width):
			if tap.x < 0 and att.board.is_playable(x, y) and BoosterService.peach_line_cells(att.board, Vector2i(x, y), "row").size() < att.board.width:
				tap = Vector2i(x, y)
	assert_ne(tap, Vector2i(-1, -1), "level 18 has a row with a void in it")
	view.show_line_preview(tap)
	var p: Dictionary = view.line_preview()
	var voids: int = 0
	for line in BoosterService.PEACH_LINES:
		if not p.has(line):
			fail_test("%s missing" % line)
			continue
		var use: Array[BoardEvent] = BoosterService.peach_toss(att.board.copy(), tap, line)
		var used: Array = []
		for e in use:
			if e.type == "booster":
				used = e.cells
		assert_eq((p[line].cells as Array).size(), used.size(), "%s: the preview and the use cover the same number of cells" % line)
		for c in p[line].cells:
			assert_true(att.board.is_playable(c.x, c.y), "%s: %s is a playable cell (voids skipped)" % [line, c])
			assert_true(used.has(c), "%s: %s is hit by the use" % [line, c])
			voids += 0
	assert_lt((p.row.cells as Array).size(), att.board.width, "the row preview is shorter than the board width (the notch is skipped)")


func test_IR194_T4_hiding_leaves_no_node_and_the_model_hash_never_changes() -> void:
	var board: BoardModel = BB.blank()
	var view: GreyboxBoardView = _view(board)
	if not _have(view, "show_line_preview") or not _have(view, "hide_line_preview") or not _have(view, "line_preview_node_count"):
		return
	var baseline: int = R9.subtree(view)
	var hash_before: int = R8.model_hash(board)
	assert_eq(view.line_preview_node_count(), 0, "nothing before")
	view.show_line_preview(TAP)
	assert_gt(view.line_preview_node_count(), 0, "the preview owns nodes while shown")
	view.hide_line_preview()
	assert_eq(view.line_preview(), {}, "hidden in the same call")
	assert_eq(view.line_preview_node_count(), 0, "no leftover after the use")
	assert_lte(R9.subtree(view), baseline + 8, "the node count is back to the baseline (reused nodes may stay hidden, at most a few)")
	var again: int = R9.subtree(view)
	view.show_line_preview(Vector2i(5, 5))
	view.hide_line_preview()
	view.show_line_preview(TAP)
	view.hide_line_preview()
	assert_lte(R9.subtree(view), again, "showing and hiding again makes no new nodes (pooled / reused, IR-173)")
	assert_eq(R8.model_hash(board), hash_before, "the model state hash is equal before and after")


func test_IR194_T5_the_pressed_line_is_brighter() -> void:
	var view: GreyboxBoardView = _view(BB.blank())
	if not _have(view, "show_line_preview") or not _have(view, "set_line_pressed"):
		return
	view.show_line_preview(TAP)
	view.set_line_pressed("diag_down_right")
	var p: Dictionary = view.line_preview()
	for line in BoosterService.PEACH_LINES:
		assert_eq(bool(p[line].bright), line == "diag_down_right", "%s bright only when pressed" % line)
	view.set_line_pressed("")
	for line in BoosterService.PEACH_LINES:
		assert_false(bool(view.line_preview()[line].bright))


func _scene_29(coins: int) -> Dictionary:
	var extra: Dictionary = {"coins": coins, "hero_unlocked": ["hoof_tap", "tail_slam", "peach_toss"], "booster_uses": {"hoof_tap": 2, "tail_slam": 2, "peach_toss": 0},
		"booster_tutorial_done": ["hoof_tap", "tail_slam", "peach_toss"]}
	return await R9.open_scene(self, 29, Vector2(1080, 1920), extra)


func test_IR194_T6_the_scene_shows_the_preview_with_the_popup_and_removes_it_on_cancel() -> void:
	var made: Dictionary = await _scene_29(1000)
	var scene: Control = made.scene
	var session: LevelSession = scene.get("session")
	var grid: GreyboxBoardView = scene.get("board_grid")
	if not R9.need_method(self, grid, "line_preview", "GreyboxBoardView"):
		R9.cleanup(made.path)
		return
	assert_true(session.arm_hero_booster("peach_toss"), "Peach Toss is armed")
	var cell: Vector2i = Vector2i(2, 3)
	for y in range(session.board().height):
		for x in range(session.board().width):
			if cell == Vector2i(2, 3) and not session.board().is_playable(2, 3) and session.board().is_playable(x, y):
				cell = Vector2i(x, y)
	session.use_hero_booster(cell)
	assert_eq(session.line_choice_cell(), cell, "the pop-up is open")
	scene.call("_show_line_popup")
	var p: Dictionary = grid.line_preview()
	assert_eq(p.keys().size() >= 4, true, "the 4 lines are drawn in the frame the pop-up opens")
	for line in BoosterService.PEACH_LINES:
		if p.has(line):
			var want: Array[Vector2i] = BoosterService.peach_line_cells(session.board(), cell, line)
			assert_eq((p[line].cells as Array).size(), want.size(), "%s equals the use" % line)
	var hash_open: int = R8.model_hash(session.board())
	# cancel
	session.cancel_hero_booster()
	scene.call("_show_line_popup")
	assert_eq(grid.line_preview(), {}, "no preview left after the cancel")
	assert_eq(R8.model_hash(session.board()), hash_open, "nothing was spent and the model did not change")
	R9.cleanup(made.path)


func test_IR194_T7_a_refusal_for_coins_keeps_both_the_popup_and_the_preview() -> void:
	var made: Dictionary = await _scene_29(0)
	var scene: Control = made.scene
	var session: LevelSession = scene.get("session")
	var grid: GreyboxBoardView = scene.get("board_grid")
	if not R9.need_method(self, grid, "line_preview", "GreyboxBoardView"):
		R9.cleanup(made.path)
		return
	session.arm_hero_booster("peach_toss")
	var cell: Vector2i = Vector2i(2, 3)
	session.use_hero_booster(cell)
	scene.call("_show_line_popup")
	assert_gte(grid.line_preview().keys().size(), 4, "preview shown")
	scene.call("_on_pick_line", "row")
	scene.call("_show_line_popup")
	assert_eq(session.line_choice_cell(), cell, "the pop-up stays open after the refusal (IR-99 (c))")
	assert_gte(grid.line_preview().keys().size(), 4, "and so does the preview")
	R9.cleanup(made.path)


func test_IR194_T8_picking_a_line_clears_exactly_the_previewed_cells_and_the_preview_goes_in_the_same_frame() -> void:
	var made: Dictionary = await _scene_29(1000)
	var scene: Control = made.scene
	var session: LevelSession = scene.get("session")
	var grid: GreyboxBoardView = scene.get("board_grid")
	if not R9.need_method(self, grid, "line_preview", "GreyboxBoardView"):
		R9.cleanup(made.path)
		return
	session.arm_hero_booster("peach_toss")
	var cell: Vector2i = Vector2i(2, 3)
	session.use_hero_booster(cell)
	scene.call("_show_line_popup")
	var previewed: Array = (grid.line_preview().get("diag_down_right", {}) as Dictionary).get("cells", [])
	assert_gt(previewed.size(), 0, "the \\ line was previewed")
	var coins_before: int = session.board().goal_tracker.coins if session.board().goal_tracker != null else 0
	var hit_cells: Array = []
	var logic: BoardModel = session.board().copy()
	for e in BoosterService.peach_toss(logic, cell, "diag_down_right"):
		if e.type == "booster":
			hit_cells = e.cells
	scene.call("_on_pick_line", "diag_down_right")
	scene.call("_show_line_popup")
	assert_eq(grid.line_preview(), {}, "the preview is gone in the same frame as the pick")
	assert_eq(grid.line_preview_node_count(), 0, "no node left")
	assert_eq(previewed.size(), hit_cells.size(), "the use covers exactly the previewed cells")
	for c in previewed:
		assert_true(hit_cells.has(c), "%s is hit" % c)
	R9.cleanup(made.path)
