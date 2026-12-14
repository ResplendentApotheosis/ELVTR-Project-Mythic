# Free shuffle when a stable board has no possible move (IR-33). Moves only plain pieces and
# specials (never obstacles, fragments, drop items, or pieces under an overlay) using board.rng,
# until there is a possible move and no ready-made match. Check: test_collectibles_and_gravity.gd IR-33.
class_name BoardShuffle
extends RefCounted

const MAX_TRIES: int = 300
const FAN_TRIES: int = 300   # Feather Fan tries; each one is built without 3-in-a-row, so it is much likelier to work


## Returns true when the final arrangement has no match and a possible move. With `restore_on_fail` (Feather Fan,
## IR-101, OQ-171 A) a failed shuffle puts every piece back and sends no event.
static func shuffle(board: BoardModel, events: Array[BoardEvent], restore_on_fail: bool = false) -> bool:
	var cells: Array[Vector2i] = []
	var kinds: Array[String] = []
	var colors: Array[String] = []
	for y in range(board.height):
		for x in range(board.width):
			var kind: String = board.get_kind(x, y)
			# Owner decision OQ-41 (chat 27 Nov 2026): pieces under an overlay are not shuffled.
			if kind == "" or kind == "drop" or board.overlay_hp(x, y) > 0:
				continue
			cells.append(Vector2i(x, y))
			kinds.append(kind)
			colors.append(board.get_color(x, y))
	if cells.size() < 2:
		return false
	var found: bool = false
	for _try in range(FAN_TRIES if restore_on_fail else MAX_TRIES):
		var order: Array[int] = []
		for i in range(cells.size()):
			order.append(i)
		for i in range(order.size() - 1, 0, -1):
			var j: int = board.rng.randi_range(0, i)
			var t: int = order[i]
			order[i] = order[j]
			order[j] = t
		if restore_on_fail:
			_place_without_runs(board, cells, kinds, colors, order)
		else:
			for i in range(cells.size()):
				board.set_piece(cells[i].x, cells[i].y, kinds[order[i]], colors[order[i]])
		if MatchFinder.find_groups(board).is_empty() and MatchResolver.has_possible_move(board):
			found = true
			break
	if not found and restore_on_fail:
		for i in range(cells.size()):
			board.set_piece(cells[i].x, cells[i].y, kinds[i], colors[i])
		return false
	# If no try succeeded the last arrangement stays; any match in it resolves as a cascade.
	var e: BoardEvent = BoardEvent.new("shuffle")
	e.cells = cells
	events.append(e)
	return found


## Fills `cells` in order from the shuffled pieces, skipping any piece that would make 3 of one colour in a
## row or column with the two cells before it. If none fits, the next free piece is used (the caller checks).
static func _place_without_runs(board: BoardModel, cells: Array[Vector2i], kinds: Array[String], colors: Array[String], order: Array[int]) -> void:
	var left: Array[int] = order.duplicate()
	for cell in cells:
		var pick: int = 0
		for k in range(left.size()):
			var color: String = colors[left[k]]
			if not _makes_run(board, cell, color):
				pick = k
				break
		var piece: int = left[pick]
		left.remove_at(pick)
		board.set_piece(cell.x, cell.y, kinds[piece], colors[piece])


static func _makes_run(board: BoardModel, cell: Vector2i, color: String) -> bool:
	if color == "":
		return false
	if cell.x >= 2 and board.get_color(cell.x - 1, cell.y) == color and board.get_color(cell.x - 2, cell.y) == color:
		return true
	return cell.y >= 2 and board.get_color(cell.x, cell.y - 1) == color and board.get_color(cell.x, cell.y - 2) == color
