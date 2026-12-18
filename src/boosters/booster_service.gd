# Hero boosters: Hoof Tap (one cell), Tail Slam (3x3), Peach Toss (a row, column or diagonal), Feather Fan (reshuffle).
# They use no move, collect drop items and fragments they cover, hit everything else like a special, then
# the board settles; they can win but never fail (IR-34, IR-35, IR-36, IR-62). Check: test_moves_counting.gd.
class_name BoosterService
extends RefCounted


## Clears the piece in one cell and gives its top layer one hit; collects a drop item there (IR-34, IR-36).
static func hoof_tap(board: BoardModel, cell: Vector2i) -> Array[BoardEvent]:
	var cells: Array[Vector2i] = []
	if board.is_playable(cell.x, cell.y):
		cells.append(cell)
	if board.is_playable(cell.x, cell.y) and board.get_kind(cell.x, cell.y) == "orb":
		return _hoof_tap_orb(board, cell)
	return _hit_cells(board, "hoof_tap", cell, cells)


## Hoof Tap on a Jade Orb acts as an Orb tap (OQ-107 B): the booster's one hit and clear of the cell,
## fall, refill, then the most common colour is counted on the new board (OQ-112 B) and cleared, the
## Orb's own cell left out (OQ-113 A). With no such piece orb_fire is still sent, empty (OQ-111 A).
static func _hoof_tap_orb(board: BoardModel, cell: Vector2i) -> Array[BoardEvent]:
	var events: Array[BoardEvent] = []
	GoalHook.begin(board)
	var cells: Array[Vector2i] = [cell]
	events.append(_booster_event("hoof_tap", cell, cells))
	var waiting: Array[FireOrder] = []
	SpecialFiring.cover(board, cells, BoardDamage.new_hitset(board, cell), "booster", waiting, events)
	waiting.clear()   # the tapped Orb itself is already removed and has no second effect
	BoardGravity.apply(board, events)   # fall and refill first (OQ-112 B)
	# Count on the refilled board; the Orb's own cell is left out (OQ-113 A).
	var color: String = SpecialFiring.most_common_color(board, cell)
	var targets: Array[Vector2i] = SpecialFiring.plain_cells_of(board, color, cell)
	var e: BoardEvent = BoardEvent.new("orb_fire")   # sent even with no target (OQ-111 A)
	e.cell = cell
	e.color = color
	e.cells = targets
	events.append(e)
	if not targets.is_empty():
		SpecialFiring.cover(board, targets, BoardDamage.new_hitset(board, cell), "orb", waiting, events)   # the Orb starts on its own cell (IR-53)
	SpecialFiring.fire_set_offs(board, waiting, events)
	MatchResolver.stabilise(board, events)
	GoalHook.finish(board, events, false)   # a booster never causes a fail (IR-62)
	return events


## One hit to every cell of the 3x3 square around `center` (IR-36).
static func tail_slam(board: BoardModel, center: Vector2i) -> Array[BoardEvent]:
	return _hit_cells(board, "tail_slam", center, SpecialFiring.rect_cells(board, center, 1))


## The 4 lines Peach Toss can fire along, in the order the pop-up offers them (IR-99).
const PEACH_LINES: Array[String] = ["row", "col", "diag_down_right", "diag_down_left"]


## One hit to every playable cell of one line through the tapped `cell` (IR-99, IR-36): its row, its
## column, the "\" diagonal (x+k, y+k) or the "/" diagonal (x-k, y+k). Holes are skipped, cells beyond
## them still covered. An unknown `line` does nothing and returns no events.
static func peach_toss(board: BoardModel, cell: Vector2i, line: String) -> Array[BoardEvent]:
	if not PEACH_LINES.has(line):
		return [] as Array[BoardEvent]
	var cells: Array[Vector2i] = peach_line_cells(board, cell, line)
	var events: Array[BoardEvent] = _hit_cells(board, "peach_toss", cell, cells)
	events[0].data["line"] = line   # the first event is the booster event (default (e))
	return events


## The playable cells Peach Toss would cover; the grey box also uses it to highlight a choice.
static func peach_line_cells(board: BoardModel, cell: Vector2i, line: String) -> Array[Vector2i]:
	match line:
		"row":
			return SpecialFiring.row_cells(board, cell.y)
		"col":
			return SpecialFiring.col_cells(board, cell.x)
		"diag_down_right":
			return SpecialFiring.diag_cells(board, cell, 1)
		"diag_down_left":
			return SpecialFiring.diag_cells(board, cell, -1)
	return [] as Array[Vector2i]


## Reshuffles the pieces; drop items and fragments stay where they are (IR-35).
static func feather_fan(board: BoardModel) -> Array[BoardEvent]:
	var events: Array[BoardEvent] = []
	var shuffled: Array[BoardEvent] = []
	if not BoardShuffle.shuffle(board, shuffled, true):
		return events   # no arrangement gives a possible move: nothing changes, no events (OQ-171 A)
	GoalHook.begin(board)
	events.append(_booster_event("feather_fan", Vector2i(-1, -1), [] as Array[Vector2i]))
	events.append_array(shuffled)
	MatchResolver.stabilise(board, events)
	GoalHook.finish(board, events, false)   # a booster never causes a fail (IR-62)
	return events


## Shared by the three hitting boosters: collect drop items, then act like a special on every cell
## (one hit per obstacle per use, IR-36), fire any specials it set off (IR-41), then settle (IR-62).
static func _hit_cells(board: BoardModel, name: String, cell: Vector2i, cells: Array[Vector2i]) -> Array[BoardEvent]:
	var events: Array[BoardEvent] = []
	GoalHook.begin(board)
	events.append(_booster_event(name, cell, cells))
	for c in cells:
		BoardGravity.collect_drop(board, c, events)   # collected, never deleted (IR-34)
	var waiting: Array[FireOrder] = []
	SpecialFiring.cover(board, cells, BoardDamage.new_hitset(board, cell), "booster", waiting, events)
	SpecialFiring.fire_set_offs(board, waiting, events)
	MatchResolver.stabilise(board, events)
	GoalHook.finish(board, events, false)   # a booster never causes a fail (IR-62)
	return events


## A `booster` event so the presentation can show which booster was used and where.
static func _booster_event(name: String, cell: Vector2i, cells: Array[Vector2i]) -> BoardEvent:
	var e: BoardEvent = BoardEvent.new("booster")
	e.cell = cell
	e.cells = cells
	e.data = {"name": name}
	return e
