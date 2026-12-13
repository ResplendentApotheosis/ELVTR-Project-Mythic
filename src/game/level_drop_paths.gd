# Validator check IR-100: a drop item entering any column (from its top playable cell) must be able to reach
# an exit cell (bottom playable cell of an exit column) by falling, sliding diagonally or being swapped sideways.
# Obstacles never block (provisional P1); bad exit_columns entries are rejected (P4). Used by LevelValidator.
# Check: tests/level_loader/test_validator_drop_paths_ir100.gd.
class_name LevelDropPaths
extends RefCounted


## Adds "IR-100: ..." errors to `errors`. Call only when the board shape is valid.
static func check(level: Dictionary, errors: Array) -> void:
	var drops: Variant = LevelLoader.dict_of(level.get("spawn")).get("drop_items")
	if not drops is Dictionary:
		return
	var board: BoardModel = LevelLoader.build_layers(level, 1)
	var before: int = errors.size()
	var exits: Array[int] = _exit_columns(drops as Dictionary, board.width, errors)
	if errors.size() > before:
		return   # the list itself was bad; one error is enough
	var exit_cells: Dictionary = {}   # Vector2i -> true
	for x in range(board.width):
		if exits.is_empty() or exits.has(x):
			var y: int = board.bottom_playable_y(x)
			if y >= 0:
				exit_cells[Vector2i(x, y)] = true
	var stuck: Array[int] = []
	for x in range(board.width):
		var top: int = _top_playable_y(board, x)
		if top >= 0 and not _reaches_exit(board, Vector2i(x, top), exit_cells):
			stuck.append(x)
	if not stuck.is_empty():
		errors.append("IR-100: a drop item entering column(s) %s can't reach an exit cell (exit_columns %s)" % [stuck, exits])


## The cleaned exit column list ([] = every column collects). Adds an error and returns [] if any entry is bad.
static func _exit_columns(drops: Dictionary, width: int, errors: Array) -> Array[int]:
	var out: Array[int] = []
	var raw: Variant = drops.get("exit_columns")
	if raw == null:
		return out
	if not raw is Array:
		errors.append("IR-100: exit_columns must be a list of column numbers, found %s" % [raw])
		return out
	for c in (raw as Array):
		var whole: bool = c is int or (c is float and float(c) == floorf(float(c)))
		var col: int = int(c) if whole else -1
		if not whole or col < 0 or col >= width:
			errors.append("IR-100: exit_columns entry %s is not a column number 0-%d" % [c, width - 1])
			return [] as Array[int]
		if not out.has(col):
			out.append(col)
	return out


## Highest playable row of a column, or -1 if the column has none.
static func _top_playable_y(board: BoardModel, x: int) -> int:
	for y in range(board.height):
		if board.is_playable(x, y):
			return y
	return -1


## Search from `start`: straight down to the next playable cell, diagonally down, or sideways (never up).
static func _reaches_exit(board: BoardModel, start: Vector2i, exit_cells: Dictionary) -> bool:
	var seen: Dictionary = {start: true}
	var todo: Array[Vector2i] = [start]
	while not todo.is_empty():
		var c: Vector2i = todo.pop_back()
		if exit_cells.has(c):
			return true
		var next: Array[Vector2i] = [Vector2i(c.x - 1, c.y), Vector2i(c.x + 1, c.y),
			Vector2i(c.x - 1, c.y + 1), Vector2i(c.x + 1, c.y + 1)]
		for y in range(c.y + 1, board.height):   # falls pass through "." cells to the next playable one
			if board.is_playable(c.x, y):
				next.append(Vector2i(c.x, y))
				break
		for n in next:
			if board.is_playable(n.x, n.y) and not seen.has(n):
				seen[n] = true
				todo.append(n)
	return false
