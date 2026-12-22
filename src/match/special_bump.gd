# Pull-to-bump (IR-157, IR-158, IR-159): a special the player pulled a full cell sets off the Rockets, Firecrackers and
# ONE Paper Crane touching its landing cell L. Picks them, then lifts them and adds `bump` events. No chain, Jade Orb immune.
# Check: tests/match_resolver/test_bump_ir157.gd, test_bump_one_crane_ir158.gd, test_bump_combo_ir159.gd
class_name SpecialBump
extends RefCounted

const SIDES: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
const BUMPABLE: Array[String] = ["rocket_row", "rocket_col", "firecracker", "crane"]


## The cells that a pulled swap would bump, lowest then left-most. `l` = where the dragged special sits after the
## swap, `a` = the start cell (the other swapped piece: never bumped). Reads the board only; changes nothing.
static func pick(board: BoardModel, l: Vector2i, a: Vector2i) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	var cranes: Array[Vector2i] = []
	for side in SIDES:
		var c: Vector2i = l + side
		if c == a or not board.in_bounds(c.x, c.y) or board.is_locked(c.x, c.y):
			continue
		var kind: String = board.get_kind(c.x, c.y)
		if kind == "crane":
			cranes.append(c)
		elif BUMPABLE.has(kind):
			found.append(c)
	if not cranes.is_empty():
		var ahead: Vector2i = l + (l - a)
		if cranes.has(ahead):
			found.append(ahead)
		else:
			SpecialFiring.sort_lowest_first(cranes)
			found.append(cranes[0])
	SpecialFiring.sort_lowest_first(found)
	return found


## Lifts each picked special (cell emptied, no hit) and adds one `bump` event per special:
## cells = [l, its cell], cell = its cell, data.kind = its kind. Returns the orders that fire later, in the same order.
static func lift(board: BoardModel, l: Vector2i, picked: Array[Vector2i], events: Array[BoardEvent]) -> Array[FireOrder]:
	var orders: Array[FireOrder] = []
	for c in picked:
		var kind: String = board.get_kind(c.x, c.y)
		var e: BoardEvent = BoardEvent.new("bump")
		e.cells = [l, c] as Array[Vector2i]
		e.cell = c
		e.data = {"kind": kind}
		events.append(e)
		orders.append(FireOrder.new(kind, board.get_color(c.x, c.y), c, false))
	for c in picked:
		board.clear_piece(c.x, c.y)
	return orders
