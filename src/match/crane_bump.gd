# Crane bump (IR-96): a swapped Paper Crane that lands touching other uncovered Cranes sets them off, and the
# bump passes on through the whole connected group. Emits `crane_bump` events and returns the lifted Cranes' orders.
# Check: tests/match_resolver/test_crane_bump_ir96.gd
class_name CraneBump
extends RefCounted

const SIDES: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]


## `swapped` = the cells (after the swap) that hold a swapped Crane. Each bumped Crane is lifted (cell emptied, no hit)
## and one `crane_bump` event is added: cells = [touching Crane's cell, its own cell], data.step = 1, 2, ...
## Returns the bumped Cranes' orders, lowest then left-most (waiting-list order, OQ-141); they fly after the swapped ones.
static func run(board: BoardModel, swapped: Array[Vector2i], events: Array[BoardEvent]) -> Array[FireOrder]:
	var orders: Array[FireOrder] = []
	var seen: Dictionary = {}   # cells that are swapped or already bumped: never bumped (again)
	for c in swapped:
		seen[c] = true
	var frontier: Array[Vector2i] = swapped.duplicate()
	var step: int = 1
	while not frontier.is_empty():
		var found: Array[Vector2i] = []
		var touched_by: Dictionary = {}   # bumped cell -> the Crane that touched it
		for from_cell in frontier:
			for side in SIDES:
				var c: Vector2i = from_cell + side
				if seen.has(c) or not _is_free_crane(board, c):
					continue
				seen[c] = true
				found.append(c)
				touched_by[c] = from_cell
		SpecialFiring.sort_lowest_first(found)
		for c in found:
			var e: BoardEvent = BoardEvent.new("crane_bump")
			e.cells = [touched_by[c], c] as Array[Vector2i]
			e.cell = c
			e.data = {"step": step}
			events.append(e)
			orders.append(FireOrder.new("crane", board.get_color(c.x, c.y), c, false))
		for c in found:
			board.clear_piece(c.x, c.y)   # lifted: no hit, no fall of its own
		frontier = found
		step += 1
	var by_cell: Array[Vector2i] = []
	for o in orders:
		by_cell.append(o.cell)
	SpecialFiring.sort_lowest_first(by_cell)
	var sorted: Array[FireOrder] = []
	for c in by_cell:
		for o in orders:
			if o.cell == c:
				sorted.append(o)
	return sorted


static func _is_free_crane(board: BoardModel, c: Vector2i) -> bool:
	return board.in_bounds(c.x, c.y) and board.get_kind(c.x, c.y) == "crane" and not board.is_locked(c.x, c.y)
