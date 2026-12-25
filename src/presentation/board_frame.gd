# Which sides of the board get a frame line and which cells get a background (IR-184): only playable cells, so a void block
# (Level 18's top-right 4x4) shows the board's real shape. Pure functions; the board view draws exactly this set.
# Check: run res://tests/presentation/test_board_shape_ir184.gd.
class_name BoardFrame
extends RefCounted

const SIDES: Dictionary = {"top": Vector2i(0, -1), "bottom": Vector2i(0, 1), "left": Vector2i(-1, 0), "right": Vector2i(1, 0)}


## True when `cells` (rows of "#" playable and "." void) has a playable cell at x, y.
static func is_playable(cells: Array[String], x: int, y: int) -> bool:
	return y >= 0 and y < cells.size() and x >= 0 and x < cells[y].length() and cells[y][x] == "#"


## One entry per side of a playable cell whose neighbour is void or outside the grid: {"cell": Vector2i, "side": "top" | "bottom" | "left" | "right"}.
static func frame_segments(cells: Array[String]) -> Array:
	var out: Array = []
	for y in range(cells.size()):
		for x in range(cells[y].length()):
			if not is_playable(cells, x, y):
				continue
			for side in SIDES:
				var n: Vector2i = Vector2i(x, y) + (SIDES[side] as Vector2i)
				if not is_playable(cells, n.x, n.y):
					out.append({"cell": Vector2i(x, y), "side": side})
	return out


## The cells that get a background: every playable cell.
static func background_cells(cells: Array[String]) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for y in range(cells.size()):
		for x in range(cells[y].length()):
			if is_playable(cells, x, y):
				out.append(Vector2i(x, y))
	return out


## The same rows read from a board (for the view).
static func rows_of(board: BoardModel) -> Array[String]:
	var rows: Array[String] = []
	for y in range(board.height):
		var row: String = ""
		for x in range(board.width):
			row += "#" if board.is_playable(x, y) else "."
		rows.append(row)
	return rows


## True when every cell is playable (the plain rectangle frame is used).
static func is_full(cells: Array[String]) -> bool:
	for row in cells:
		if row.contains("."):
			return false
	return true
