# GUT tests for IR-250 (five stages), IR-253 (the game's own arrow plus hand, nothing else) and IR-254 (stage 4: only the pointed action is accepted).
# NEW API (tests/API_CONTRACT.md section 54.1):
#   GreyboxScene.tutorial_stage() -> int          0 = no tutorial frame, 1 = hero introduces, 2 = pointer alone, 3 = player acting (a move running),
#                                                 4 = second-action pointer, 5 = hero closes
#   GreyboxScene.pointer_info() -> Dictionary     {"visible": bool, "arrow_key": String ("" = no arrow, else a UiArt key), "arrow_rect": Rect2, "hand_rect": Rect2,
#                                                  "hand_key": String ("UI_HAND"), "cells": Array[Vector2i] the cells it points at, "instance_id": int (the
#                                                  pointer node's get_instance_id), "loop_time": float (seconds into the swap loop)}   all rects in view pixels
#   GreyboxScene.tutorial_layer_texture_keys() -> Array[String]   the UiArt key of every texture held by a visible node of the tutorial layer
#   UiArt.arrow_key_for_cells(a: Vector2i, b: Vector2i) -> String   "UI_ARROW_ROW" for horizontal neighbours, "UI_ARROW_COL" for vertical ones
# Check: run this file; every test fails until godot-engineer builds section 54.
extends "res://tests/helpers/tutorial_view_base.gd"

const NA := preload("res://tests/helpers/new_api.gd")
const ARROWS: Array[String] = ["UI_ARROW_ROW", "UI_ARROW_COL", "UI_ARROW_DIAG_UP", "UI_ARROW_DIAG_DOWN"]


func _session(scene: Control) -> LevelSession:
	return scene.get("session") as LevelSession


func _bubble(scene: Control) -> PromptBubble:
	return scene.get("prompt_bubble") as PromptBubble


func _to_first_move(scene: Control) -> void:
	var guard: int = 0
	while showing_id(scene) != "1.first_move" and guard < 6:
		_session(scene).dismiss_tutorial_prompt()
		await frames(scene, 3)
		guard += 1


## True when the sorted cells of the pointer equal `want`.
func _cells_are(p: Dictionary, want: Array) -> bool:
	var got: Array = (p.get("cells", []) as Array).duplicate()
	var a: Array = []
	for c in got:
		a.append(Vector2i(c))
	a.sort()
	var w: Array = want.duplicate()
	w.sort()
	return a == w


# ---------------------------------------------------------------- IR-250

func test_IR250_level_1_stage_order_banner_then_pointer_alone_then_the_swap() -> void:
	var scene: Control = await open_live(1, SIZES[0])
	assert_eq(stage(scene), 1, "level 1 start: stage 1")
	assert_true(_bubble(scene).visible, "stage 1: the hero and banner show")
	await _to_first_move(scene)
	await frames(scene, 20)
	assert_eq(showing_id(scene), "1.first_move")
	assert_eq(stage(scene), 1, "first_move banner: stage 1")
	var before: Dictionary = pointer(scene)
	assert_true(bool(before.get("visible", false)), "stage 1: the pointer is visible already")
	_session(scene).dismiss_tutorial_prompt()
	await frames(scene, 20)
	assert_eq(stage(scene), 2, "after the touch: stage 2")
	assert_false(_bubble(scene).visible, "stage 2: hero and banner are hidden")
	assert_eq(visible_banners(scene).size(), 0, "stage 2: no banner node is visible")
	var after: Dictionary = pointer(scene)
	assert_true(bool(after.get("visible", false)), "stage 2: the pointer is still visible")
	_session(scene).swap(Vector2i(2, 5), Vector2i(3, 5))
	await frames(scene, 3)
	assert_false(bool(pointer(scene).get("visible", false)), "after the player's first swap the pointer is hidden")


func test_IR250_stage_5_never_shows_while_the_stage_2_pointer_waits_for_the_first_action() -> void:
	var scene: Control = await open_live(1, SIZES[0])
	await _to_first_move(scene)
	_session(scene).dismiss_tutorial_prompt()
	for i in range(90):
		await frames(scene, 1)
		assert_ne(stage(scene), 5, "frame %d: no closing hero before the player acted" % i)
		assert_ne(showing_id(scene), "1.after_first_match", "frame %d: the closing line is not due yet" % i)
		if get_fail_count() > 3:
			return


func test_IR250_level_23_second_action_pointer_moves_to_the_target_cell_and_the_hero_is_not_shown_in_between() -> void:
	var scene: Control = await open_live(23, SIZES[0])
	assert_eq(stage(scene), 1, "23.unlock: stage 1")
	assert_eq((pointer(scene).get("cells", []) as Array).size(), 0, "the button target has no cell")
	_session(scene).dismiss_tutorial_prompt()
	await frames(scene, 20)
	assert_eq(stage(scene), 2, "stage 2: the pointer alone on the button")
	assert_true(bool(pointer(scene).get("visible", false)))
	scene.call("_on_hero_button", "tail_slam")
	await frames(scene, 20)
	assert_eq(stage(scene), 4, "after the button tap: stage 4")
	assert_eq(visible_banners(scene).size(), 0, "stage 4: the hero is not visible in between")
	var p: Dictionary = pointer(scene)
	assert_true(bool(p.get("visible", false)), "the pointer shows the target cell")
	assert_eq((p.get("cells", []) as Array).size(), 1, "it points at one suggested cell")
	assert_eq(String(p.get("arrow_key", "x")), "", "a one-cell target has the hand only, no arrow")


func test_IR250_level_36_has_no_second_action_so_no_stage_4_frame_exists() -> void:
	var scene: Control = await open_live(36, SIZES[0])
	_session(scene).dismiss_tutorial_prompt()
	await frames(scene, 20)
	assert_eq(stage(scene), 2, "stage 2 on the Feather Fan button")
	scene.call("_on_hero_button", "feather_fan")
	for i in range(120):
		await frames(scene, 1)
		assert_ne(stage(scene), 4, "frame %d: Feather Fan has no stage 4" % i)
		if get_fail_count() > 3:
			return


func test_IR250_a_prompt_with_target_none_has_only_stages_1_and_5() -> void:
	var scene: Control = await open_live(23, SIZES[0])
	_session(scene).dismiss_tutorial_prompt()
	scene.call("_on_hero_button", "tail_slam")
	await frames(scene, 5)
	await tap_cell(scene, Vector2i(int((pointer(scene).get("cells", [Vector2i(3, 3)]) as Array)[0].x), int((pointer(scene).get("cells", [Vector2i(3, 3)]) as Array)[0].y)))
	assert_true(await until(scene, func() -> bool: return showing_id(scene) == "23.after_first_use", 1200), "23.after_first_use (target none) shows")
	await frames(scene, 20)
	assert_eq(stage(scene), 5, "a target-none closing banner is stage 5")
	assert_false(bool(pointer(scene).get("visible", false)), "no pointer on a target-none banner")


# ---------------------------------------------------------------- IR-253

func test_IR253_level_1_swap_pointer_is_the_hand_alone_no_arrow_since_28_dec() -> void:   # CHANGED 28 Dec 2026 (IR-298): the red swap arrow is removed
	var scene: Control = await open_live(1, SIZES[0])
	await _to_first_move(scene)
	await frames(scene, 6)
	var p: Dictionary = pointer(scene)
	assert_eq(String(p.get("arrow_key", "x")), "", "IR-298: no arrow on a tile-match swap")
	assert_eq(String(p.get("hand_key", "")), "UI_HAND", "the hand is ui_hand.png")
	var r: Rect2 = p.get("arrow_rect", Rect2())
	assert_lte(r.size.x * r.size.y, 0.0, "no arrow rectangle")


func test_IR253_a_vertical_pair_uses_the_column_arrow_and_a_horizontal_pair_the_row_arrow() -> void:
	pending("IR-298 (28 Dec 2026): the swap arrow is no longer drawn in tile-match tutorials; UiArt.arrow_key_for_cells has no tutorial use any more (the engineer may delete it)")
	return
	var f: Variant = NA.call_static(self, "res://src/theme/ui_art.gd", "arrow_key_for_cells", [Vector2i(2, 5), Vector2i(2, 6)])
	assert_eq(f, "UI_ARROW_COL", "vertical neighbours")
	assert_eq(NA.call_static(self, "res://src/theme/ui_art.gd", "arrow_key_for_cells", [Vector2i(3, 5), Vector2i(2, 5)]), "UI_ARROW_ROW", "horizontal neighbours, either order")
	assert_eq(NA.call_static(self, "res://src/theme/ui_art.gd", "arrow_key_for_cells", [Vector2i(2, 6), Vector2i(2, 5)]), "UI_ARROW_COL", "vertical, either order")


func test_IR253_every_shipped_level_teaching_swap_maps_to_the_right_arrow() -> void:
	pending("IR-298 (28 Dec 2026): see the previous test")
	return
	var checked: int = 0
	for n in range(1, 51):
		var path: String = "res://levels/level_%03d.json" % n
		if not FileAccess.file_exists(path):
			continue
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if not data is Dictionary:
			continue
		var cells: Array = ((data as Dictionary).get("tutorial", {}) as Dictionary).get("hint_cells", [])
		if cells.size() != 2 or cells[0] == cells[1]:
			continue
		var a: Vector2i = Vector2i(int(cells[0][0]), int(cells[0][1]))
		var b: Vector2i = Vector2i(int(cells[1][0]), int(cells[1][1]))
		var want: String = "UI_ARROW_ROW" if a.y == b.y else "UI_ARROW_COL"
		assert_eq(NA.call_static(self, "res://src/theme/ui_art.gd", "arrow_key_for_cells", [a, b]), want, "level %d: %s to %s" % [n, a, b])
		checked += 1
	assert_gt(checked, 0, "at least one level file has a teaching swap")


func test_IR253_the_diagonal_line_arrows_are_the_game_ones() -> void:
	assert_eq(UiArt.arrow_key("diag_down_right"), "UI_ARROW_DIAG_DOWN")
	assert_eq(UiArt.arrow_key("diag_down_left"), "UI_ARROW_DIAG_UP")


func test_IR253_level_29_pick_line_step_points_with_one_of_the_game_arrows() -> void:
	var scene: Control = await open_level(29, SIZES[0], ["29.unlock", "29.tap_piece"], boosters_for(29, false))
	scene.call("_on_hero_button", "peach_toss")
	await frames(scene, 6)
	await tap_cell(scene, Vector2i(3, 3))
	await frames(scene, 20)
	assert_ne(_session(scene).line_choice_cell(), LevelSession.NO_CELL, "the line pop-up is open")
	assert_eq(stage(scene), 4, "the line choice is stage 4 of the Peach Toss step")
	var p: Dictionary = pointer(scene)
	assert_true(bool(p.get("visible", false)), "the pointer shows the line choice")
	assert_true(ARROWS.has(String(p.get("arrow_key", ""))), "its arrow is one of the kit's four (got '%s')" % p.get("arrow_key", ""))


func test_IR253_only_the_kit_pictures_are_in_the_tutorial_layer_and_no_arrow_is_drawn_in_code() -> void:
	var scene: Control = await open_live(1, SIZES[0])
	await _to_first_move(scene)
	await frames(scene, 6)
	if not scene.has_method("tutorial_layer_texture_keys"):
		fail_test("missing API: GreyboxScene.tutorial_layer_texture_keys() (API_CONTRACT.md section 54.1)")
	else:
		for key in scene.call("tutorial_layer_texture_keys"):
			assert_true(String(key) == "UI_HAND" or ARROWS.has(String(key)), "tutorial layer texture '%s' is the hand or a kit arrow" % key)
	for path in ["res://scenes/greybox/tutorial_hand.gd", "res://scenes/greybox/prompt_bubble.gd", "res://scenes/greybox/greybox.gd"]:
		var src: String = FileAccess.get_file_as_string(path)
		assert_false(src.contains("draw_polygon") and src.contains("arrow"), "%s draws no arrow in code (draw_polygon)" % path)


func test_IR253_the_pointer_node_is_the_same_instance_and_keeps_its_loop_time_when_the_hero_leaves() -> void:
	var scene: Control = await open_live(1, SIZES[0])
	await _to_first_move(scene)
	await frames(scene, 30)
	var before: Dictionary = pointer(scene)
	_session(scene).dismiss_tutorial_prompt()
	await frames(scene, 1)
	var after: Dictionary = pointer(scene)
	assert_eq(int(after.get("instance_id", -1)), int(before.get("instance_id", -2)), "the same pointer node")
	assert_gt(int(before.get("instance_id", 0)), 0, "the pointer node exists")
	var t0: float = float(before.get("loop_time", 0.0))
	var t1: float = float(after.get("loop_time", 0.0))
	var loop: float = TutorialHand.loop_length()
	var moved: float = fposmod(t1 - t0, loop)
	assert_true(moved < 0.2 or loop - moved < 0.05, "the loop time went on (%.3f -> %.3f), it did not restart" % [t0, t1])


# ---------------------------------------------------------------- IR-254

func test_IR254_level_23_after_the_button_only_the_pointed_cell_is_accepted() -> void:
	var scene: Control = await open_live(23, SIZES[0])
	var session: LevelSession = _session(scene)
	session.dismiss_tutorial_prompt()
	scene.call("_on_hero_button", "tail_slam")
	await frames(scene, 20)
	var cells: Array = pointer(scene).get("cells", [])
	assert_eq(cells.size(), 1, "stage 4 points at one cell")
	if cells.is_empty():
		return
	var target: Vector2i = Vector2i(cells[0])
	var other: Vector2i = Vector2i(0, 8) if target != Vector2i(0, 8) else Vector2i(8, 8)
	var moves: int = session.moves_left()
	var coins: int = session.coins()
	var grid: Dictionary = BoardSnapshot.piece_grid(session.board())
	var armed: String = session.armed_hero_booster()
	await tap_cell(scene, other)
	await frames(scene, 10)
	assert_eq(session.moves_left(), moves, "a tap elsewhere spends no move")
	assert_eq(session.coins(), coins, "no coins change")
	assert_eq(BoardSnapshot.piece_grid(session.board()), grid, "the board is unchanged")
	assert_eq(session.armed_hero_booster(), armed, "Tail Slam is still armed")
	assert_eq(stage(scene), 4, "still stage 4")
	await tap_cell(scene, target)
	await frames(scene, 6)
	assert_eq(session.armed_hero_booster(), "", "the tap on the target fired Tail Slam")
	assert_false(bool(pointer(scene).get("visible", false)), "the pointer is gone")


func test_IR254_a_swap_is_refused_during_stage_4() -> void:
	var scene: Control = await open_live(23, SIZES[0])
	var session: LevelSession = _session(scene)
	session.dismiss_tutorial_prompt()
	scene.call("_on_hero_button", "tail_slam")
	await frames(scene, 20)
	var moves: int = session.moves_left()
	var grid: Dictionary = BoardSnapshot.piece_grid(session.board())
	# a drag across two cells, as the player would swipe
	var a: Vector2 = cell_centre(scene, Vector2i(0, 8))
	var b: Vector2 = cell_centre(scene, Vector2i(1, 8))
	var down: InputEventMouseButton = InputEventMouseButton.new()
	down.button_index = MOUSE_BUTTON_LEFT
	down.pressed = true
	down.position = a
	scene.call("_unhandled_input", down)
	var up: InputEventMouseButton = InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_LEFT
	up.pressed = false
	up.position = b
	scene.call("_unhandled_input", up)
	await frames(scene, 20)
	assert_eq(session.moves_left(), moves, "no move spent")
	assert_eq(BoardSnapshot.piece_grid(session.board()), grid, "no change")


func test_IR254_cancel_returns_to_stage_2_on_the_button() -> void:
	var scene: Control = await open_live(23, SIZES[0])
	var session: LevelSession = _session(scene)
	session.dismiss_tutorial_prompt()
	scene.call("_on_hero_button", "tail_slam")
	await frames(scene, 20)
	assert_eq(stage(scene), 4)
	session.cancel_hero_booster()
	await frames(scene, 20)
	assert_eq(stage(scene), 2, "after Cancel the pointer is back on the button (stage 2)")
	assert_true(bool(pointer(scene).get("visible", false)))


func test_IR254_level_29_a_touch_outside_the_popup_does_nothing_while_the_line_choice_is_pending() -> void:
	var scene: Control = await open_level(29, SIZES[0], ["29.unlock", "29.tap_piece"], boosters_for(29, false))
	var session: LevelSession = _session(scene)
	scene.call("_on_hero_button", "peach_toss")
	await frames(scene, 6)
	await tap_cell(scene, Vector2i(3, 3))
	await frames(scene, 10)
	var cell: Vector2i = session.line_choice_cell()
	assert_ne(cell, LevelSession.NO_CELL, "the line pop-up is open")
	var moves: int = session.moves_left()
	var grid: Dictionary = BoardSnapshot.piece_grid(session.board())
	await tap_cell(scene, Vector2i(6, 6))
	await frames(scene, 10)
	assert_eq(session.line_choice_cell(), cell, "the pop-up stays open")
	assert_eq(session.moves_left(), moves, "no move spent")
	assert_eq(BoardSnapshot.piece_grid(session.board()), grid, "no change")
