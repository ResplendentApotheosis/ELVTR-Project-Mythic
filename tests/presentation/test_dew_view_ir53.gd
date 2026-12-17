# GUT tests for applying dew steps to the board view's obstacle snapshot (IR-53 presentation).
# API: tests/API_CONTRACT.md section 35: BoardSnapshot.apply_step(obstacles, step, board = null), and
# GreyboxBoardView.play_step({"type": "dew_given", ...}) puts dew into its _obstacles snapshot.
# Check: run the GUT suite on res://tests/presentation.
extends GutTest

const API := preload("res://tests/helpers/anim_api.gd")
const BB := preload("res://tests/helpers/board_builder.gd")
const VIEW_PATH: String = "res://scenes/greybox/greybox_board_view.gd"


func _apply(obstacles: Dictionary, step: Dictionary, board: BoardModel = null) -> bool:
	if not API.has_fn(API.SNAPSHOT, "apply_step"):
		fail_test("BoardSnapshot.apply_step(obstacles, step, board = null) is missing (API section 35)")
		return false
	API.call_fn(API.SNAPSHOT, "apply_step", [obstacles, step, board])
	return true


func _dew_step(cell: Vector2i, source: String = "match") -> Dictionary:
	return {"type": "dew_given", "cell": cell, "source": source, "duration": 0.2}


func test_IR53_apply_step_dew_given_puts_dew_at_the_cell() -> void:
	var board: BoardModel = BB.blank(4, 4)
	var obs: Dictionary = BoardSnapshot.obstacle_grid(board)
	if not _apply(obs, _dew_step(Vector2i(2, 1))):
		return
	assert_true(obs.underlay.has(Vector2i(2, 1)))
	assert_eq(String(obs.underlay[Vector2i(2, 1)].id), "OB04")
	assert_true(int(obs.underlay[Vector2i(2, 1)].hp) > 0)
	assert_eq(obs.underlay.size(), 1, "only that cell")


func test_IR53_apply_step_dew_given_every_source() -> void:
	var obs: Dictionary = BoardSnapshot.obstacle_grid(BB.blank(4, 4))
	for src in ["match", "special", "gourd"]:
		if not _apply(obs, _dew_step(Vector2i(["match", "special", "gourd"].find(src), 0), src)):
			return
	assert_eq(API.dew_cells(obs).size(), 3)


func test_IR53_apply_step_dew_given_twice_is_harmless() -> void:
	var obs: Dictionary = BoardSnapshot.obstacle_grid(BB.blank(4, 4))
	if not _apply(obs, _dew_step(Vector2i(1, 1))):
		return
	_apply(obs, _dew_step(Vector2i(1, 1)))
	assert_eq(API.dew_cells(obs).size(), 1)


func test_IR53_apply_step_dew_replaces_cleared_goo_not_before() -> void:
	# A goo cell that gets dew: the model emits obstacle_cleared for the goo first, then dew_given.
	var board: BoardModel = BB.blank(4, 4)
	board.set_underlay(1, 1, "OB10", 1)
	var obs: Dictionary = BoardSnapshot.obstacle_grid(board)
	if not _apply(obs, {"type": "obstacle_cleared", "cell": Vector2i(1, 1), "id": "OB10", "duration": 0.1}):
		return
	_apply(obs, _dew_step(Vector2i(1, 1)))
	assert_eq(String(obs.underlay[Vector2i(1, 1)].id), "OB04")


func test_IR53_apply_step_still_handles_hit_and_cleared() -> void:
	var board: BoardModel = BB.blank(4, 4)
	board.set_underlay(0, 0, "OB10", 2)
	var obs: Dictionary = BoardSnapshot.obstacle_grid(board)
	if not _apply(obs, {"type": "hit", "cell": Vector2i(0, 0), "layer": "underlay", "id": "OB10", "hp": 1, "duration": 0.1}):
		return
	assert_eq(int(obs.underlay[Vector2i(0, 0)].hp), 1)
	_apply(obs, {"type": "obstacle_cleared", "cell": Vector2i(0, 0), "id": "OB10", "duration": 0.1})
	assert_false(obs.underlay.has(Vector2i(0, 0)))


func test_IR53_apply_step_ignores_other_step_types() -> void:
	var obs: Dictionary = BoardSnapshot.obstacle_grid(BB.blank(4, 4))
	var copy: Dictionary = obs.duplicate(true)
	for t in ["swap", "clear", "fall", "spawn", "fire", "wait", "goal_done", "outcome", "gourd_opened"]:
		if not _apply(obs, {"type": t, "cell": Vector2i(0, 0), "duration": 0.0}):
			return
	assert_eq(obs, copy)


func test_IR56_apply_step_sync_makes_the_snapshot_equal_the_board() -> void:
	var board: BoardModel = BB.blank(4, 4)
	board.give_dew(0, 0)
	board.give_dew(3, 3)
	board.give_dew(2, 1)
	var obs: Dictionary = BoardSnapshot.obstacle_grid(BB.blank(4, 4))
	if not _apply(obs, _dew_step(Vector2i(0, 0))):
		return
	_apply(obs, {"type": "sync", "duration": 0.0}, board)
	assert_eq(obs, BoardSnapshot.obstacle_grid(board), "after sync the picture equals the model")
	assert_eq(API.dew_cells(obs).size(), 3)


# --- scene seam: a bare view (no scene file) ---

func test_IR53_view_play_step_dew_given_adds_dew_to_its_snapshot() -> void:
	var view: Node2D = (load(VIEW_PATH) as Script).new() as Node2D
	add_child_autofree(view)
	var board: BoardModel = BB.blank(4, 4)
	view.set("board", board)
	view.set("_obstacles", BoardSnapshot.obstacle_grid(board))
	view.call("play_step", _dew_step(Vector2i(2, 3), "special"))
	var obs: Dictionary = view.get("_obstacles")
	assert_true(API.dew_cells(obs).has(Vector2i(2, 3)), "the view draws dew from the dew_given step")
	view.call("play_step", _dew_step(Vector2i(0, 1), "gourd"))
	assert_eq(API.dew_cells(view.get("_obstacles")).size(), 2)


func test_IR105_view_play_step_gourd_opened_does_not_crash_and_adds_no_dew() -> void:
	var view: Node2D = (load(VIEW_PATH) as Script).new() as Node2D
	add_child_autofree(view)
	var board: BoardModel = BB.blank(4, 4)
	view.set("board", board)
	view.set("_obstacles", BoardSnapshot.obstacle_grid(board))
	view.call("play_step", {"type": "gourd_opened", "cell": Vector2i(1, 1), "duration": 0.1})
	assert_eq(API.dew_cells(view.get("_obstacles")).size(), 0, "the opening itself gives no dew; the dew_given steps do")
