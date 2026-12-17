# Base class for the water gourd tests (IR-103, IR-105): board builders and checks shared by both files.
# Gourd = a one-cell content obstacle with 1 hit, id from the one constant in src/ (tests/helpers/gourd_ids.gd).
# Contract: tests/API_CONTRACT.md section 31. Check: run tests/obstacles/test_ir103_*.gd and test_ir105_*.gd.
extends "res://tests/helpers/goal_test_base.gd"


func gid() -> String:
	return GourdIds.id()


## A 9x9 board of unique fillers (no match can form), spread refill palette, `gourds` closed gourds, no dew.
func gourd_board(gourds: Array = [Vector2i(4, 4)], moves: int = 10) -> BoardModel:
	var board: BoardModel = BB.blank()
	board.palette = BB.spread_palette()
	board.moves = moves
	for c in gourds:
		board.add_content(gid(), c.x, c.y, 1)
	return board


## Every playable cell of the board (used as the `bare` list of BB.dew_level: all cells are dew targets, none has dew).
func all_cells(board: BoardModel) -> Array:
	var out: Array = []
	for y in range(board.height):
		for x in range(board.width):
			if board.is_playable(x, y):
				out.append(Vector2i(x, y))
	return out


## A 9x9 dew-goal board: every playable cell is a dew target and has NO dew; only goal OB04 with count 81; the
## tracker is attached. Returns [board, tracker] (tracker null when GoalTracker is not usable yet).
func dew_goal_board(gourds: Array = [Vector2i(4, 4)], moves: int = 10) -> Array:
	var board: BoardModel = gourd_board(gourds, moves)
	BB.dew_level(board, all_cells(board))
	board.goals = ["OB04"]
	var t: Variant = track_dew(board, [obstacle_goal("OB04", 81)])
	return [board, t]


func is_closed(board: BoardModel, x: int, y: int) -> bool:
	return board.content_id(x, y) == gid() and board.content_hp(x, y) == 1


func is_open(board: BoardModel, x: int, y: int) -> bool:
	return board.content_id(x, y) == ""


## The diamond of IR-105: playable cells with |dx| + |dy| <= 2 from (cx, cy), the centre included.
func diamond(board: BoardModel, cx: int, cy: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for dy in range(-2, 3):
		for dx in range(-2, 3):
			if absi(dx) + absi(dy) <= 2 and board.is_playable(cx + dx, cy + dy):
				out.append(Vector2i(cx + dx, cy + dy))
	return out


## Fails unless exactly `want` has dew (both ways, with the cells named in the message).
func assert_dew_exactly(board: BoardModel, want: Array, why: String) -> void:
	var have: Array[Vector2i] = BB.dew_cells(board)
	assert_eq(have.size(), want.size(), "%s: %d cells should have dew, got %d: %s" % [why, want.size(), have.size(), have])
	for c in want:
		assert_true(BB.has_dew(board, c.x, c.y), "%s: dew at %s" % [why, c])


func opened_cells(events: Array) -> Array:
	return EV.cells_of(events, "gourd_opened")
