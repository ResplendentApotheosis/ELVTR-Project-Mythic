# The board's rules engine: swaps, taps, matches, specials, damage, gravity, refill, cascades and the win finale.
# Everything resolves instantly and returns Array[BoardEvent] for the presentation to play later.
# Check: "$GODOT_BIN" --headless -s addons/gut/gut_cmdln.gd -gdir=res://tests -ginclude_subdirs -gexit
class_name MatchResolver
extends RefCounted

const NO_CELL: Vector2i = Vector2i(-1, -1)
const MAX_CASCADES: int = 200
const LanternShrine: GDScript = preload("res://src/obstacles/ob05_lantern_shrine.gd")
const PaperLantern: GDScript = preload("res://src/obstacles/ob08_paper_screen_lantern.gd")


## The player drags the piece at `from` into `to` (IR-01, IR-18, IR-22..27, IR-39, IR-52).
## With a GoalTracker on the board, the whole move plays out, then ends with `win` if every goal is done;
## a used-up last move that wins nothing ends with `fail` (IR-56, IR-57; see GoalHook).
## `bump` = the player pulled the piece a full cell or more (IR-155, IR-157): a dragged special then sets off its neighbours.
## Left out (false) it is a soft swap, the same as before.
static func swap(board: BoardModel, from: Vector2i, to: Vector2i, bump: bool = false) -> Array[BoardEvent]:
	var events: Array[BoardEvent] = []
	GoalHook.begin(board)
	var accepted: bool = _swap_and_resolve(board, from, to, events, bump)
	GoalHook.finish(board, events, accepted)
	return events


## Does the swap. Returns false if it was refused or snapped back (no move used).
static func _swap_and_resolve(board: BoardModel, from: Vector2i, to: Vector2i, events: Array[BoardEvent], bump: bool = false) -> bool:
	if not can_swap(board, from, to):
		events.append(_invalid(from, to, "refused"))
		return false
	var from_special: bool = board.is_special(from.x, from.y)
	var to_special: bool = board.is_special(to.x, to.y)
	board.swap_pieces(from, to)
	var to_bump: Array[Vector2i] = []   # read now, on the board as the swap leaves it (IR-157 (6))
	if bump and from_special and not (board.get_kind(to.x, to.y) == "orb" and board.get_kind(from.x, from.y) == "orb"):
		to_bump = SpecialBump.pick(board, to, from)   # only the dragged special bumps, from L = to (Orb + Orb never)
	if not from_special and not to_special:
		var groups: Array[MatchGroup] = MatchFinder.find_groups(board)
		if groups.is_empty():
			board.swap_pieces(from, to)   # snap back: nothing changes, no move used (IR-01)
			events.append(_invalid(from, to, "no_match"))
			return false
		_accept(board, from, to, events)
		_resolve_matches(board, groups, from, to, [] as Array[FireOrder], events)
	elif from_special and to_special:
		_accept(board, from, to, events)
		# IR-92 (GDD row 124): every special pair is a combo (Crane + Crane too, IR-27); a combo makes no match.
		# IR-159: a pulled combo also bumps; the bumped specials fire after the combo has finished.
		var bumped: Array[FireOrder] = SpecialBump.lift(board, to, to_bump, events)
		ComboFiring.fire(board, from, to, events)
		_fire_waiting(board, bumped, events)
	else:
		_accept(board, from, to, events)
		_special_with_piece(board, from, to, to if from_special else from, events, to_bump)
	stabilise(board, events)
	return true


## Tapping a special fires it and uses a move; anything else does nothing (IR-02). Owner decision
## OQ-57 (chat 27 Nov 2026): a special locked under an overlay can't be tapped (no event, no move used).
## A tap can end in `win` or `fail` like a swap (IR-56, IR-57).
static func tap(board: BoardModel, cell: Vector2i) -> Array[BoardEvent]:
	var events: Array[BoardEvent] = []
	if not board.is_special(cell.x, cell.y) or board.is_locked(cell.x, cell.y):
		return events
	GoalHook.begin(board)
	board.moves -= 1
	var queue: Array[FireOrder] = [FireOrder.new(board.get_kind(cell.x, cell.y), board.get_color(cell.x, cell.y), cell, true)]
	SpecialFiring.run(board, queue, events)
	stabilise(board, events)
	GoalHook.finish(board, events, true)
	return events


## Resolves a board as it stands, using no move: falls, refills and cascade matches until stable,
## then a free shuffle if there is no possible move and board.auto_shuffle is on (IR-32, IR-33).
## It can end in `win` but never in `fail` (it uses no move).
static func settle(board: BoardModel) -> Array[BoardEvent]:
	var events: Array[BoardEvent] = []
	GoalHook.begin(board)
	stabilise(board, events)
	GoalHook.finish(board, events, false)
	return events


## Win finale (IR-16, IR-05, IR-183): each leftover move becomes one Bamboo Rocket; board.moves ends at 0.
## Owner decision, 23 Dec 2026 (OQ-262 Option A): ALL N Rockets are drawn first, in order 1 to N, on the board the winning move
## left settled. Each Rocket's direction is an independent 50/50 pick, the FIRST board.rng draw of that Rocket, unless
## `directions[i]` ("rocket_row" / "rocket_col") overrides it (a test seam). It then replaces a random uncovered plain piece (the
## second draw; `cells[i]` overrides that cell); a Rocket already placed is no longer plain, so later draws never pick its cell.
## With NO such piece it replaces nothing and launches from outside the board edge along a random row or column
## (the second draw; `lines[i]` overrides it). Then all N fire in draw order inside ONE resolve (a Rocket an earlier line set off
## fires once, from the shared waiting list of IR-41, no fall between), and ONE settle (fall, refill, cascades) follows.
## Event order: every `special_created`, then the fires and blasts, then the first fall.
static func fire_finale(board: BoardModel, directions: Array = [], cells: Array = [], lines: Array = []) -> Array[BoardEvent]:
	var events: Array[BoardEvent] = []
	GoalHook.begin(board)   # the level is already won, so the tracker only watches here
	var orders: Array[FireOrder] = []
	var index: int = 0
	while board.moves > 0:
		var kind: String = ""
		if index < directions.size():
			kind = String(directions[index])
		else:
			kind = "rocket_row" if board.rng.randi_range(0, 1) == 0 else "rocket_col"   # first draw
		var stub: Vector2i = NO_CELL
		if index < cells.size():
			stub = cells[index]
		var line_stub: int = -1
		if index < lines.size():
			line_stub = int(lines[index])
		board.moves -= 1
		index += 1
		orders.append(_place_finale_rocket(board, kind, stub, line_stub, events, index))
	var waiting: Array[FireOrder] = []
	for order in orders:   # one resolve: every line in draw order, no fall between them
		SpecialFiring.fire(board, order, waiting, events)
	var guard: int = 0
	while not waiting.is_empty() and guard < SpecialFiring.MAX_FIRES:   # the specials the lines set off, lowest then left-most (IR-41)
		SpecialFiring.fire(board, SpecialFiring.pop_lowest(waiting), waiting, events)
		guard += 1
	cascade(board, events)   # one settle
	GoalHook.finish(board, events, false)
	return events


## IR-16: the Rocket replaces a seeded random uncovered plain piece (never a special, fragment, drop
## item, hatchling, obstacle or covered cell). With none it launches from the board edge (OQ-249).
static func _place_finale_rocket(board: BoardModel, kind: String, stub: Vector2i, line_stub: int, events: Array[BoardEvent], finale_index: int = 0) -> FireOrder:
	var options: Array[Vector2i] = []
	for y in range(board.height):
		for x in range(board.width):
			if board.get_kind(x, y) == "plain" and not board.is_locked(x, y):
				options.append(Vector2i(x, y))
	if options.is_empty():
		var size: int = board.height if kind == "rocket_row" else board.width
		var line: int = line_stub
		if line < 0:
			line = board.rng.randi_range(0, size - 1)   # second draw
		var edge: FireOrder = FireOrder.new(kind, "", Vector2i(-1, -1), false)
		edge.launch = "edge"
		edge.line = line
		edge.finale_index = finale_index
		return edge
	var cell: Vector2i = stub
	if cell == NO_CELL:
		cell = options[board.rng.randi_range(0, options.size() - 1)]
	board.set_piece(cell.x, cell.y, kind, "")
	var made: BoardEvent = BoardEvent.new("special_created")
	made.cell = cell
	made.kind = kind
	made.data = {"finale": true, "finale_index": finale_index}
	events.append(made)
	var order: FireOrder = FireOrder.new(kind, "", cell, true)
	order.launch = "cell"
	order.finale_index = finale_index
	return order


## True if some swap would be accepted (makes a match or involves a special) or a special can be tapped.
## Owner decision OQ-57 (chat 27 Nov 2026): a special locked under an overlay doesn't count.
static func has_possible_move(board: BoardModel) -> bool:
	for y in range(board.height):
		for x in range(board.width):
			if board.is_special(x, y) and not board.is_locked(x, y):
				return true
	for y in range(board.height):
		for x in range(board.width):
			var a: Vector2i = Vector2i(x, y)
			for b in [a + Vector2i.RIGHT, a + Vector2i.DOWN]:
				if not can_swap(board, a, b):
					continue
				board.swap_pieces(a, b)
				var ok: bool = MatchFinder.has_match_at(board, a) or MatchFinder.has_match_at(board, b)
				board.swap_pieces(a, b)
				if ok:
					return true
	return false


# ---------------------------------------------------------------- internals

## IR-52: two orthogonally adjacent cells, each holding a piece, a special or a drop item. Owner
## decision OQ-29: a piece under an overlay is locked and can't be swapped (IR-54).
static func can_swap(board: BoardModel, from: Vector2i, to: Vector2i) -> bool:
	if absi(from.x - to.x) + absi(from.y - to.y) != 1:
		return false
	if board.is_locked(from.x, from.y) or board.is_locked(to.x, to.y):
		return false
	return board.has_item(from.x, from.y) and board.has_item(to.x, to.y)




static func _accept(board: BoardModel, from: Vector2i, to: Vector2i, events: Array[BoardEvent]) -> void:
	board.moves -= 1
	var e: BoardEvent = BoardEvent.new("swap")
	e.cells = [from, to] as Array[Vector2i]
	events.append(e)


static func _invalid(from: Vector2i, to: Vector2i, reason: String) -> BoardEvent:
	var e: BoardEvent = BoardEvent.new("invalid_swap")
	e.cells = [from, to] as Array[Vector2i]
	e.data = {"reason": reason}
	return e


## A single special swapped with a plain piece or drop item (IR-18, IR-39). The swap is done.
## Owner decision OQ-26: matches made by the swap resolve first, then the special fires from the
## cell it now sits in. Owner decision OQ-30: an Orb swapped with a drop item acts as a tap.
## Owner decision OQ-44 (chat 27 Nov 2026): pieces fall and refill between the swap's match and
## the special firing; new matches from that fall wait until it has fired. Owner decision OQ-54
## (chat 27 Nov 2026): if the swap made a match, the special is lifted off the board as the match
## clears (its cell refills in the fall) and fires from the cell it sat in right after the swap.
static func _special_with_piece(board: BoardModel, from: Vector2i, to: Vector2i, special_cell: Vector2i, events: Array[BoardEvent],
		to_bump: Array[Vector2i] = []) -> void:
	var other: Vector2i = from if special_cell == to else to
	var kind: String = board.get_kind(special_cell.x, special_cell.y)
	var order: FireOrder = FireOrder.new(kind, board.get_color(special_cell.x, special_cell.y), special_cell, true)
	if kind == "orb":
		var color: String = board.get_color(other.x, other.y)
		if board.get_kind(other.x, other.y) != "plain":
			color = SpecialFiring.most_common_color(board)
		var waiting: Array[FireOrder] = []
		var orb_bumped: Array[FireOrder] = SpecialBump.lift(board, to, to_bump, events)
		SpecialFiring.fire_orb(board, order, color, waiting, events)
		SpecialFiring.fire_set_offs(board, waiting, events)
		_fire_waiting(board, orb_bumped, events)
		return
	var groups: Array[MatchGroup] = MatchFinder.find_groups(board)
	if not groups.is_empty():   # a special is never in a match (IR-50), so any match here is the plain piece's
		board.clear_piece(special_cell.x, special_cell.y)   # lifted (OQ-54): no fall, no hits
		order.on_board = false
	_resolve_matches(board, groups, from, to, [order] as Array[FireOrder], events, null, to_bump)


## Clears each match, gives its hits, fills lantern shrines next to it, places its special, then
## fires the `extra` specials (swapped specials lifted by the swap, IR-21, IR-39, IR-55).
## `from`/`to` are the swap cells, or NO_CELL in cascades.
## IR-50 (owner decision OQ-131, 5 Dec 2026): specials have no colour, so a match holds only plain pieces.
static func _resolve_matches(board: BoardModel, groups: Array[MatchGroup], from: Vector2i, to: Vector2i,
		extra: Array[FireOrder], events: Array[BoardEvent], defer_to: Variant = null, to_bump: Array[Vector2i] = []) -> void:
	var queue: Array[FireOrder] = extra.duplicate()
	for g in groups:
		var m: BoardEvent = BoardEvent.new("match")
		m.cells = g.cells.duplicate()
		m.color = g.color
		m.data = {"shape": g.shape_name()}
		events.append(m)
		var cleared: Array[Vector2i] = []
		for c in g.cells:
			if board.has_item(c.x, c.y):
				cleared.append(c)
			board.clear_piece(c.x, c.y)
		var clear: BoardEvent = BoardEvent.new("clear")
		clear.cells = cleared
		clear.source = "match"
		events.append(clear)
		BoardDamage.hit_by_match(board, g.cells, events)
		LanternShrine.fill_from_match(board, g.cells, g.color, events)   # plain pieces only (OQ-131)
		PaperLantern.hit_by_match(board, g.cells, g.color, events)   # IR-74: screen hit, or lit by its colour
		var kind: String = g.special_kind()
		if kind != "":
			var cell: Vector2i = _special_cell(g, from, to, kind)
			board.set_piece(cell.x, cell.y, kind, "")   # no special has a colour (IR-50, OQ-131)
			board.mark_made(cell.x, cell.y)   # IR-217: nothing in this move may clear or set it off
			var made: BoardEvent = BoardEvent.new("special_created")
			made.cell = cell
			made.kind = kind
			made.color = ""
			events.append(made)
	if not to_bump.is_empty():
		# IR-157: after the swap's match, the pulled special's neighbours are bumped; they fire after it, in list order.
		queue.append_array(SpecialBump.lift(board, to, to_bump, events))
	if defer_to == null:
		_fire_waiting(board, queue, events, not to_bump.is_empty())
	else:
		# IR-17, IR-41 (OQ-115, 3 Dec 2026): inside a Firecracker's blasts, matched specials wait in
		# the shared list; the top-level loop fires them after its second blast, so fires never nest.
		for o in queue:
			o.set_off = true   # fires like any waiting special, from the cell where it was matched
		defer_to.append_array(queue)


## Fires the swapped and matched specials one after another (IR-21, IR-39, IR-50). Owner decision
## OQ-44 (chat 27 Nov 2026): pieces fall and refill before each one fires, and the specials each
## one sets off fire after it (IR-41); cascade matches wait until all have fired.
## Owner decision OQ-54 (chat 27 Nov 2026): swapped and matched specials were lifted, so they fire
## from where they were lifted; only a special still on the board (a tap, or a swap with no match)
## is moved along by falls.
## `first_stays` = the first special is still on the board with its bumped neighbours just lifted: no fall before it fires.
static func _fire_waiting(board: BoardModel, queue: Array[FireOrder], events: Array[BoardEvent], first_stays: bool = false) -> void:
	var scanned: int = events.size()
	var first: bool = true
	for order in queue:
		if not (first and first_stays and order.on_board):
			BoardGravity.apply(board, events)
		first = false
		scanned = _follow_falls(events, scanned, queue)
		var waiting: Array[FireOrder] = []
		SpecialFiring.fire(board, order, waiting, events)
		SpecialFiring.fire_set_offs(board, waiting, events)
		scanned = _follow_falls(events, scanned, queue)


## Moves the cell of every still-on-board order along the `fall` events after index `start`, so
## each special fires from where it landed. Returns the new end index.
static func _follow_falls(events: Array[BoardEvent], start: int, queue: Array[FireOrder]) -> int:
	for i in range(start, events.size()):
		if events[i].type != "fall":
			continue
		for m in events[i].data.get("moves", []):
			for o in queue:
				if o.on_board and o.cell == m["from"]:
					o.cell = m["to"]
					break
	return events.size()


## IR-40: a player's match puts its special on the swap's target cell; a cascade match on its lowest,
## then left-most cell (an L/T/+ on its crossing cell). Owner decision OQ-25: a player match that
## doesn't contain the target cell uses the cascade placement too. Owner decision OQ-57
## (chat 27 Nov 2026): if that cell is covered by an overlay that survived, the special is still placed
## there, locked: no swap, no fall, no tap (IR-54); it can be set off or matched by colour.
## OQ-200 (IR-07): the Orb always appears on the MIDDLE cell of its line of 5+, for swaps and cascades.
## Rocket, Firecracker and Crane use the rule above (target, else start, else cascade cell).
static func _special_cell(g: MatchGroup, from: Vector2i, to: Vector2i, kind: String) -> Vector2i:
	if kind == "orb":
		return _orb_cell(g)
	if to != NO_CELL and g.has_cell(to):
		return to
	if from != NO_CELL and g.has_cell(from):
		return from
	return g.cascade_cell()


## Middle cell of the match's longest line of 5+ (horizontal wins a tie). Odd length: the exact middle.
## Even length: the lower middle cell for a vertical line (stored top to bottom), the left one for a
## horizontal line (stored left to right); both are index n/2 - 1 or n/2 as below.
## OQ-200 sub-question 6 (two crossing lines of 5+) is unanswered: this simple rule stands for now.
static func _orb_cell(g: MatchGroup) -> Vector2i:
	var best: Array = []
	var best_is_h: bool = true
	for run in g.h_runs:
		if (run as Array).size() >= 5 and (run as Array).size() > best.size():
			best = run
	for run in g.v_runs:
		if (run as Array).size() >= 5 and (run as Array).size() > best.size():
			best = run
			best_is_h = false
	var n: int = best.size()
	var index: int = n / 2
	if n % 2 == 0 and best_is_h:
		index = n / 2 - 1   # even horizontal: left middle
	return best[index]


## Falls, refills and cascade matches until nothing matches (IR-32). Also used between a
## Firecracker's two blasts (owner decision OQ-32). Never shuffles. Owner decision OQ-72
## (chat 28 Nov 2026): it keeps going after the last goal is done; `win` comes after (IR-56).
## With `defer_to` (between a Firecracker's blasts, IR-17) matched specials are put on that list, not fired.
static func cascade(board: BoardModel, events: Array[BoardEvent], defer_to: Variant = null) -> void:
	for _guard in range(MAX_CASCADES):
		BoardGravity.apply(board, events)
		var groups: Array[MatchGroup] = MatchFinder.find_groups(board)
		if groups.is_empty():
			return
		_resolve_matches(board, groups, NO_CELL, NO_CELL, [] as Array[FireOrder], events, defer_to)


## Cascades until stable, then the free shuffle if there is no possible move (IR-32, IR-33).
## Also used by BoosterService (IR-62: the board settles after a booster).
static func stabilise(board: BoardModel, events: Array[BoardEvent]) -> void:
	cascade(board, events)
	if board.auto_shuffle and not has_possible_move(board):
		BoardShuffle.shuffle(board, events)
