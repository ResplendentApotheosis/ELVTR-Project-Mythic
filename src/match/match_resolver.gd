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
static func swap(board: BoardModel, from: Vector2i, to: Vector2i) -> Array[BoardEvent]:
	var events: Array[BoardEvent] = []
	GoalHook.begin(board)
	var accepted: bool = _swap_and_resolve(board, from, to, events)
	GoalHook.finish(board, events, accepted)
	return events


## Does the swap. Returns false if it was refused or snapped back (no move used).
static func _swap_and_resolve(board: BoardModel, from: Vector2i, to: Vector2i, events: Array[BoardEvent]) -> bool:
	if not _can_swap(board, from, to):
		events.append(_invalid(from, to, "refused"))
		return false
	var from_special: bool = board.is_special(from.x, from.y)
	var to_special: bool = board.is_special(to.x, to.y)
	board.swap_pieces(from, to)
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
		var groups2: Array[MatchGroup] = MatchFinder.find_groups(board)
		if ComboFiring.is_combo(board.get_kind(from.x, from.y), board.get_kind(to.x, to.y)) or groups2.is_empty():
			# IR-92 (GDD row 124): a combo swap makes no match; the combo wins.
			# IR-96: a swapped Crane bumps first; the bumped Cranes fly after the combo has finished.
			var bumped: Array[FireOrder] = CraneBump.run(board, _crane_cells(board, from, to), events)
			ComboFiring.fire(board, from, to, events)
			_fire_waiting(board, bumped, events)
		else:
			_no_combo_with_match(board, from, to, groups2, events)
	else:
		_accept(board, from, to, events)
		_special_with_piece(board, from, to, to if from_special else from, events)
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


## Win finale (IR-16, IR-05): each leftover move becomes one Bamboo Rocket, fired one after another;
## board.moves ends at 0. Owner decisions OQ-40 and OQ-53 (chat 27 Nov 2026): each Rocket's
## direction is an independent 50/50 pick, the FIRST board.rng draw of that Rocket, unless
## `directions[i]` ("rocket_row" / "rocket_col") overrides it (a test seam). Owner decision OQ-58
## (chat 27 Nov 2026): it then replaces a random uncovered plain piece (the second draw);
## `cells[i]` (a Vector2i) overrides that cell (a test seam). Owner decision, chat 27 Nov 2026 ›
## OQ-60 (b): one Rocket at a time; each fully resolves (fall, refill, cascades) before the next draws.
static func fire_finale(board: BoardModel, directions: Array = [], cells: Array = []) -> Array[BoardEvent]:
	var events: Array[BoardEvent] = []
	GoalHook.begin(board)   # the level is already won, so the tracker only watches here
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
		board.moves -= 1
		index += 1
		var order: FireOrder = _place_finale_rocket(board, kind, stub, events)
		# IR-16 / IR-56 (OQ-72): the winning move already settled the board, so Rocket 1 needs no
		# fall first; each later Rocket finds the board settled by the cascade below.
		SpecialFiring.run(board, [order] as Array[FireOrder], events)
		cascade(board, events)
	GoalHook.finish(board, events, false)
	return events


## Owner decision OQ-58 (chat 27 Nov 2026): the Rocket replaces a seeded random uncovered plain piece.
## With no such piece it appears on a seeded random playable cell (OQ-58). Owner decision, chat
## 27 Nov 2026 › OQ-60 (a): there it replaces nothing; whatever is in that cell is hit as IR-09 says
## (piece cleared, special set off, fragment or drop item stays, top layer hit).
## `stub` (not NO_CELL) replaces the drawn cell in either case (test seam).
static func _place_finale_rocket(board: BoardModel, kind: String, stub: Vector2i, events: Array[BoardEvent]) -> FireOrder:
	var options: Array[Vector2i] = []
	var playable: Array[Vector2i] = []
	for y in range(board.height):
		for x in range(board.width):
			if board.is_playable(x, y):
				playable.append(Vector2i(x, y))
			if board.get_kind(x, y) == "plain" and not board.is_locked(x, y):
				options.append(Vector2i(x, y))
	if options.is_empty():
		if stub != NO_CELL:
			return FireOrder.new(kind, "", stub, false)
		if playable.is_empty():
			return FireOrder.new(kind, "", Vector2i(board.width / 2, board.height / 2), false)
		return FireOrder.new(kind, "", playable[board.rng.randi_range(0, playable.size() - 1)], false)
	var cell: Vector2i = stub
	if cell == NO_CELL:
		cell = options[board.rng.randi_range(0, options.size() - 1)]
	board.set_piece(cell.x, cell.y, kind, "")
	var made: BoardEvent = BoardEvent.new("special_created")
	made.cell = cell
	made.kind = kind
	made.data = {"finale": true}
	events.append(made)
	return FireOrder.new(kind, "", cell, true)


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
				if not _can_swap(board, a, b):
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
static func _can_swap(board: BoardModel, from: Vector2i, to: Vector2i) -> bool:
	if absi(from.x - to.x) + absi(from.y - to.y) != 1:
		return false
	if board.is_locked(from.x, from.y) or board.is_locked(to.x, to.y):
		return false
	return board.has_item(from.x, from.y) and board.has_item(to.x, to.y)


## The swapped cells that hold a Paper Crane after the swap (IR-96).
static func _crane_cells(board: BoardModel, from: Vector2i, to: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for c in [from, to]:
		if board.get_kind(c.x, c.y) == "crane":
			out.append(c)
	return out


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
static func _special_with_piece(board: BoardModel, from: Vector2i, to: Vector2i, special_cell: Vector2i, events: Array[BoardEvent]) -> void:
	var other: Vector2i = from if special_cell == to else to
	var kind: String = board.get_kind(special_cell.x, special_cell.y)
	var order: FireOrder = FireOrder.new(kind, board.get_color(special_cell.x, special_cell.y), special_cell, true)
	if kind == "orb":
		var color: String = board.get_color(other.x, other.y)
		if board.get_kind(other.x, other.y) != "plain":
			color = SpecialFiring.most_common_color(board)
		var waiting: Array[FireOrder] = []
		SpecialFiring.fire_orb(board, order, color, waiting, events)
		SpecialFiring.fire_set_offs(board, waiting, events)
		return
	var bump_cells: Array[Vector2i] = [special_cell] as Array[Vector2i] if kind == "crane" else ([] as Array[Vector2i])   # read before a match lifts it (IR-96)
	var groups: Array[MatchGroup] = MatchFinder.find_groups(board)
	if not groups.is_empty():   # a special is never in a match (IR-50), so any match here is the plain piece's
		board.clear_piece(special_cell.x, special_cell.y)   # lifted (OQ-54): no fall, no hits
		order.on_board = false
	_resolve_matches(board, groups, from, to, [order] as Array[FireOrder], events, null, bump_cells)


## IR-27 with a match (IR-92 contrast, GDD row 26): Crane + Crane is the only special pair that makes
## no combo, so the match the swap lined up resolves first. Both Cranes are lifted (OQ-54, IR-50) and
## then fly from their cells after the swap in IR-27 order: the dragged Crane first.
static func _no_combo_with_match(board: BoardModel, from: Vector2i, to: Vector2i, groups: Array[MatchGroup], events: Array[BoardEvent]) -> void:
	var bump_cells: Array[Vector2i] = _crane_cells(board, from, to)   # read before the match lifts them (IR-96)
	var extra: Array[FireOrder] = []
	for c in ComboFiring.crane_fire_order(board, from, to):
		extra.append(FireOrder.new(board.get_kind(c.x, c.y), board.get_color(c.x, c.y), c, false))
	for o in extra:
		board.clear_piece(o.cell.x, o.cell.y)   # lifted: no fall, no hits; the match still counts its cell
	_resolve_matches(board, groups, from, to, extra, events, null, bump_cells)


## Clears each match, gives its hits, fills lantern shrines next to it, places its special, then
## fires the `extra` specials (swapped specials lifted by the swap, IR-21, IR-39, IR-55).
## `from`/`to` are the swap cells, or NO_CELL in cascades.
## IR-50 (owner decision OQ-131, 5 Dec 2026): specials have no colour, so a match holds only plain pieces.
static func _resolve_matches(board: BoardModel, groups: Array[MatchGroup], from: Vector2i, to: Vector2i,
		extra: Array[FireOrder], events: Array[BoardEvent], defer_to: Variant = null, bump_from: Array[Vector2i] = []) -> void:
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
			var made: BoardEvent = BoardEvent.new("special_created")
			made.cell = cell
			made.kind = kind
			made.color = ""
			events.append(made)
	if not bump_from.is_empty():
		# IR-96: after the swap's match, a swapped Crane bumps its neighbours; they fly after the swapped ones.
		queue.append_array(CraneBump.run(board, bump_from, events))
	if defer_to == null:
		_fire_waiting(board, queue, events)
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
static func _fire_waiting(board: BoardModel, queue: Array[FireOrder], events: Array[BoardEvent]) -> void:
	var scanned: int = events.size()
	for order in queue:
		BoardGravity.apply(board, events)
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
## 28 Nov 2026 (OQ-100 provisional A): a swap-made Rocket or Orb uses the target cell if it is in the
## match, else the start cell; Firecracker and Crane keep the old rule (target, else cascade cell).
static func _special_cell(g: MatchGroup, from: Vector2i, to: Vector2i, kind: String) -> Vector2i:
	if to != NO_CELL and g.has_cell(to):
		return to
	if from != NO_CELL and g.has_cell(from):
		return from
	return g.cascade_cell()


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
