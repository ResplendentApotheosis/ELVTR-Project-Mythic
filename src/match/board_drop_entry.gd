# Drop items entering during play (IR-75 second half, IR-102): after a refill, owed items replace the new
# piece at the top of a column that just got one. Called by BoardGravity, so every collection route shares it.
# Check: tests/match_resolver/test_drop_items_entering_ir75.gd and test_fragment_drop_item_enters_ir102.gd.
class_name BoardDropEntry
extends RefCounted


## How many items must still enter: min(room on the board, items not yet spawned).
static func owed(board: BoardModel) -> int:
	var on_board: int = 0
	for y in range(board.height):
		for x in range(board.width):
			if board.get_kind(x, y) == "drop":
				on_board += 1
	return maxi(0, mini(board.drop_max_on_board - on_board, board.drop_total - board.drop_spawned))


## Columns whose top playable cell is one of the refilled cells.
static func eligible_columns(board: BoardModel, filled: Array[Vector2i]) -> Array[int]:
	var cols: Array[int] = []
	for x in range(board.width):
		for y in range(board.height):
			if board.is_playable(x, y):
				if filled.has(Vector2i(x, y)):
					cols.append(x)
				break
	return cols


## Puts the owed items into the refilled cells and appends one `drop_enter` event each (left to right).
static func enter(board: BoardModel, filled: Array[Vector2i], events: Array[BoardEvent]) -> void:
	var count: int = owed(board)
	if count <= 0:
		return
	var eligible: Array[int] = eligible_columns(board, filled)
	var chosen: Array[int] = []
	while chosen.size() < count and chosen.size() < eligible.size():
		chosen.append(_draw(board, eligible, chosen))
	chosen.sort()
	for x in chosen:
		var cell: Vector2i = Vector2i(x, _top_playable_y(board, x))
		var number: int = board.drop_spawned + 1
		var item: String = "fragment" if number == board.drop_fragment_item else "OB11"
		board.set_drop_item(cell.x, cell.y, item)
		board.drop_spawned = number
		var e: BoardEvent = BoardEvent.new("drop_enter")
		e.cell = cell
		e.cells = [cell]
		e.data = {"item": item, "number": number}
		events.append(e)


## Next column: the first usable test-seam entry, else a seeded pick among the free eligible columns.
static func _draw(board: BoardModel, eligible: Array[int], chosen: Array[int]) -> int:
	while not board.stub_drop_columns.is_empty():
		var x: int = int(board.stub_drop_columns.pop_front())
		if eligible.has(x) and not chosen.has(x):
			return x
	var free: Array[int] = []
	for x in eligible:
		if not chosen.has(x):
			free.append(x)
	return free[board.rng.randi_range(0, free.size() - 1)]


static func _top_playable_y(board: BoardModel, x: int) -> int:
	for y in range(board.height):
		if board.is_playable(x, y):
			return y
	return 0
