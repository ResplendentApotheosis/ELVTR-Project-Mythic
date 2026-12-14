# Shared helpers for the tests of drop items that enter during play (IR-75 second half, IR-102). Test-engineer owned.
# API used (new, tests/API_CONTRACT.md section 25): BoardModel.stub_drop_columns and the `drop_enter` event.
extends "res://tests/helpers/goal_test_base.gd"

const LF := preload("res://tests/level_loader/level_fixtures.gd")


func _drop_level(total: int, max_on_board: int) -> Dictionary:
	var di: Dictionary = {"type": "OB11", "total": total, "max_on_board": max_on_board}
	return LF.level(38, {"spawn": {"drop_items": di, "generators": null}})


func _board(total: int, max_on_board: int, spawned: int, fragment_item: int = 0) -> BoardModel:
	var board: BoardModel = BB.blank()
	board.palette = BB.spread_palette()
	board.moves = 20
	board.drop_total = total
	board.drop_max_on_board = max_on_board
	board.drop_spawned = spawned
	board.drop_fragment_item = fragment_item
	return board


func _items(board: BoardModel) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for y in range(board.height):
		for x in range(board.width):
			if board.get_kind(x, y) == "drop":
				out.append(Vector2i(x, y))
	return out


func _entered(events: Array) -> Array:
	return EV.of_type(events, "drop_enter")


## The one item on the board is put at the bottom of column x and the board settles (it is collected there).
func _deliver(board: BoardModel, x: int, filler_tag: String = "t") -> Array[BoardEvent]:
	var item_type: String = "OB11"
	var found: bool = false
	for c in _items(board):
		if not found:
			item_type = str(board.get_drop_item(c.x, c.y))
			found = true
		board.set_piece(c.x, c.y, "plain", "%s%d_%d" % [filler_tag, c.x, c.y])
	board.set_drop_item(x, 8, item_type)
	return MatchResolver.settle(board)


## Every drop_enter cell sits in a refill event that came before it.
func _enter_follows_a_refill(events: Array) -> bool:
	for i in range(events.size()):
		var e: BoardEvent = events[i]
		if e.type != "drop_enter":
			continue
		var ok: bool = false
		for j in range(i):
			var r: BoardEvent = events[j]
			if r.type == "refill" and r.cells.has(e.cell):
				ok = true
		if not ok:
			return false
	return true


