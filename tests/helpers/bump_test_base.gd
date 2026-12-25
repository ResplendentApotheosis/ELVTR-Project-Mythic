# Base class for the pull-to-bump tests (IR-157 to IR-159): small 9x9 boards, a soft swap (no flag) and a pulled swap (flag true).
# Coordinates are (x, y), y down. Refills use a 12-colour palette so no cascade forms. Check: used by tests/match_resolver/test_bump_*.gd.
extends "res://tests/helpers/goal_test_base.gd"

const BumpApi := preload("res://tests/helpers/bump_api.gd")
const FLIGHT: Array = ["crane_target", "crane_takeoff", "crane_landing"]


## 9x9 blank board with `moves` moves. Brambles (1 layer) on `bramble_cells` make the goal OB02 (none: no goal).
func make_board(moves: int = 10, bramble_cells: Array = []) -> BoardModel:
	var board: BoardModel = BB.blank()
	board.palette = BB.spread_palette()
	board.moves = moves
	for c in bramble_cells:
		board.add_content("OB02", int(c.x), int(c.y), 1)
	if not bramble_cells.is_empty():
		board.goals = ["OB02"]
		track(board, [obstacle_goal("OB02", bramble_cells.size())])
	return board


## The soft swap: the plain 3-argument call, no flag.
func soft(board: BoardModel, from: Vector2i, to: Vector2i) -> Array[BoardEvent]:
	return MatchResolver.swap(board, from, to)


## The pulled swap: bump flag true.
func pull(board: BoardModel, from: Vector2i, to: Vector2i) -> Array[BoardEvent]:
	return BumpApi.swap(board, from, to, true)


func bumps(events: Array) -> Array:
	return BumpApi.pairs(events)


func takeoffs(events: Array) -> Array:
	return EV.cells_of(events, "crane_takeoff")
