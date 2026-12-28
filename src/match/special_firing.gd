# Fires single specials: Rocket line (IR-16), Firecracker single 3x3 blast (IR-17), Jade Orb colour
# clear (IR-18, IR-19), Paper Crane flight (IR-20, IR-48). Specials they cover are lifted and fire
# afterwards (IR-41). Covered cells lose their piece and take one top-layer hit (IR-09). Check: test_special_effects.gd.
class_name SpecialFiring
extends RefCounted

# Engine safety guard against an endless loop, not a game rule (OQ-117 A: the rules have no cap).
const MAX_FIRES: int = 500
const LanternShrine: GDScript = preload("res://src/obstacles/ob05_lantern_shrine.gd")
const HealingDew: GDScript = preload("res://src/obstacles/ob04_healing_dew.gd")


## Fires each order in turn; after each one, the specials it set off fire (IR-41).
static func run(board: BoardModel, queue: Array[FireOrder], events: Array[BoardEvent]) -> void:
	for order in queue:
		var waiting: Array[FireOrder] = []
		fire(board, order, waiting, events)
		fire_set_offs(board, waiting, events)


## Owner decision OQ-27: set-off specials were lifted off the board when hit. Once the special
## that hit them has finished, pieces fall, then they fire one at a time from the cell where they
## were hit, lowest first then left-most, each finishing (and falling) before the next. Owner
## decision OQ-47 (chat 27 Nov 2026, trial, revisit after playtest): specials they set off join the
## same waiting list, so the lowest, then left-most waiting special always fires next. Owner
## decision OQ-44 (chat 27 Nov 2026): pieces fall and refill before each one fires; cascade
## matches wait until every waiting special has fired.
static func fire_set_offs(board: BoardModel, waiting: Array[FireOrder], events: Array[BoardEvent]) -> void:
	var fired: int = 0
	while not waiting.is_empty() and fired < MAX_FIRES:
		BoardGravity.apply(board, events)
		var next: FireOrder = pop_lowest(waiting)
		fire(board, next, waiting, events)
		fired += 1


static func fire(board: BoardModel, order: FireOrder, waiting: Array[FireOrder], events: Array[BoardEvent]) -> void:
	if order.on_board and board.get_kind(order.cell.x, order.cell.y) != order.kind:
		return   # already gone (set off earlier in this resolve)
	match order.kind:
		"rocket_row", "rocket_col":
			_fire_rocket(board, order, waiting, events)
		"firecracker":
			_fire_firecracker(board, order, waiting, events)
		"orb":
			if order.set_off:
				# IR-41 (GDD rows 04, 27): a set-off Orb fires like a tapped one, counted after the fall
				# and refill (done in fire_set_offs), its own cell left out of count and clear.
				# IR-41, OQ-114: with no plain piece left it clears nothing and the chain goes on.
				fire_orb(board, order, most_common_color(board, order.cell), waiting, events, order.cell)
			else:
				fire_orb(board, order, most_common_color(board), waiting, events)
		"crane":
			fire_crane(board, order, waiting, events)


# ---------------------------------------------------------------- the four specials

static func _fire_rocket(board: BoardModel, order: FireOrder, waiting: Array[FireOrder], events: Array[BoardEvent]) -> void:
	var own: Array[Vector2i] = take_off_board(board, order)
	if order.launch == "edge":   # IR-16: flies in from outside the board along `line`, replaces nothing
		var edge_cells: Array[Vector2i] = row_cells(board, order.line) if order.kind == "rocket_row" else col_cells(board, order.line)
		fire_rocket_line(board, order, edge_cells, {}, "special", waiting, events, own)
		return
	var cells: Array[Vector2i] = row_cells(board, order.cell.y) if order.kind == "rocket_row" else col_cells(board, order.cell.x)
	fire_rocket_line(board, order, cells, BoardDamage.new_hitset(board, order.cell), "special", waiting, events, own)


## One Rocket's fire event and its line (also used for Rockets made by Orb + Rocket).
static func fire_rocket_line(board: BoardModel, order: FireOrder, cells: Array[Vector2i], hitset: Dictionary, source: String,
		waiting: Array[FireOrder], events: Array[BoardEvent], own: Array[Vector2i] = []) -> void:
	var e: BoardEvent = BoardEvent.new("rocket_fire")
	e.cell = order.cell
	e.kind = order.kind
	e.color = order.color
	e.cells = cells
	if order.launch != "":
		e.data = {"launch": order.launch, "line": order.line}
		if order.finale_index > 0:
			e.data["finale_index"] = order.finale_index
	events.append(e)
	cover(board, cells, hitset, source, waiting, events, own)


static func _fire_firecracker(board: BoardModel, order: FireOrder, waiting: Array[FireOrder], events: Array[BoardEvent]) -> void:
	var own: Array[Vector2i] = take_off_board(board, order)
	blast(board, rect_cells(board, order.cell, 1), order.cell, BoardDamage.new_hitset(board, order.cell), "special", waiting, events, own)


## One blast on `area` around `centre`, once (IR-17, IR-24, OQ-158, OQ-159). Nothing resolves
## between the blast and the fall: specials it covers join `waiting` and fire later (IR-41).
static func blast(board: BoardModel, area: Array[Vector2i], centre: Vector2i, hitset: Dictionary, source: String,
		waiting: Array[FireOrder], events: Array[BoardEvent], own: Array[Vector2i]) -> void:
	var e: BoardEvent = BoardEvent.new("blast")
	e.cell = centre
	e.cells = area
	e.data = {"index": 1}
	events.append(e)
	cover(board, area, hitset, source, waiting, events, own)


## Clears every plain piece of `color` (IR-18, IR-19). Owner decisions: only plain pieces are
## cleared, specials are left alone (OQ-33); plain pieces under an overlay are ignored,
## so neither they nor their overlay are touched (OQ-42, chat 27 Nov 2026).
static func fire_orb(board: BoardModel, order: FireOrder, color: String, waiting: Array[FireOrder], events: Array[BoardEvent], skip: Vector2i = Vector2i(-1, -1)) -> void:
	var own: Array[Vector2i] = take_off_board(board, order)
	var cells: Array[Vector2i] = plain_cells_of(board, color, skip)
	var e: BoardEvent = BoardEvent.new("orb_fire")
	e.cell = order.cell
	e.color = color
	e.cells = cells
	events.append(e)
	cover(board, cells, BoardDamage.new_hitset(board, order.cell), "orb", waiting, events, own)


## Target shown, take-off, landing (IR-48). Owner decision OQ-34: take-off counts as a special
## covering the Crane's own cell: a piece that fell in is cleared, a special there is set off, the
## top layer takes one hit. Landing: collects a drop item, gives an uncovered dew target dew, puts
## one tied piece out of a harvest cart, or else hits the cell. Owner decision OQ-49 (chat 27 Nov 2026):
## a dew landing clears the piece there like any special AND gives the cell dew. Owner decision
## IR-210: a cart landing frees one tied piece of the colour held most.
## `hitset`: pass one in to share the one-hit rule and dew snapshot with more effects (Crane combos,
## IR-91, IR-93, IR-94). `pick_up`: the cell of the special a Crane combo carries; it is emptied right
## after the take-off event with no hit and no dew (GDD rows 122, 125). `avoid`: cells earlier Cranes of a
## Crane + Crane combo targeted (IR-27, OQ-176). Returns the landing cell
## (x < 0 if the Crane found no target). `carried`: the Rocket or Firecracker kind the Crane carries; the landing
## cell is then picked by blast value, once, before take-off (IR-49, IR-20).
static func fire_crane(board: BoardModel, order: FireOrder, waiting: Array[FireOrder], events: Array[BoardEvent],
		hitset: Dictionary = {}, pick_up: Vector2i = Vector2i(-1, -1), avoid: Array[Vector2i] = [], carried: String = "") -> Vector2i:
	BoardDamage.set_dew_start(board, hitset, [order.cell] as Array[Vector2i])   # the take-off cell is where a Crane starts (IR-53)
	var own_cell: Array[Vector2i] = [order.cell] as Array[Vector2i]
	if board.is_made(order.cell.x, order.cell.y):
		own_cell = [] as Array[Vector2i]   # IR-217, OQ-305 (b): a special made this move there is no reason to skip the cell as a target
	var aim: Dictionary = CraneTargeting.plan(board, order.cell, own_cell, avoid, carried)
	var target: Vector2i = CraneTargeting.choose_from(board, order.cell, own_cell, avoid, carried, aim)
	var e_target: BoardEvent = BoardEvent.new("crane_target")
	e_target.cell = target
	e_target.color = order.color
	# IR-192 / IR-196 log fields (read by TargetLog only; the view ignores them)
	e_target.data = {"goal": aim.goal, "hits_left": aim.hits_left, "value": aim.value, "goal_scores": aim.goal_scores,
		"tie": aim.tie, "old_rule_pick": aim.old_rule_pick, "carried": carried}
	events.append(e_target)
	var e_off: BoardEvent = BoardEvent.new("crane_takeoff")
	e_off.cell = order.cell
	e_off.data = {"carried": carried}   # IR-108: "rocket_row", "rocket_col", "firecracker" or "" (the view shows what it carries)
	events.append(e_off)
	if pick_up.x >= 0:
		board.clear_piece(pick_up.x, pick_up.y)   # carried away: no hit, no dew, the cell just refills
		_clear_event(events, [pick_up] as Array[Vector2i], "combo")
	var own: Array[Vector2i] = take_off_board(board, order)
	cover(board, [order.cell] as Array[Vector2i], hitset, "crane", waiting, events, own)
	var e_land: BoardEvent = BoardEvent.new("crane_landing")
	e_land.cell = target
	events.append(e_land)
	if target.x < 0:
		return target
	var content: BoardContent = board.get_content(target.x, target.y)
	if board.get_drop_item(target.x, target.y) != "":
		BoardGravity.collect_drop(board, target, events)
	elif board.is_uncovered_dew_target(target.x, target.y):
		cover(board, [target] as Array[Vector2i], hitset, "crane", waiting, events)
		# OQ-49: clear the piece, then give dew; OQ-56: not if goo there survived the hit.
		if board.underlay_hp(target.x, target.y) <= 0 or board.has_dew(target.x, target.y):
			HealingDew.give_and_report(board, target, "special", events)
			GoalHook.announce(board, events)
	elif content != null and content.id == "OB05" and not content.needs.is_empty():
		LanternShrine.take_one_piece(board, content, events)
	else:
		cover(board, [target] as Array[Vector2i], hitset, "crane", waiting, events)
	return target


# ---------------------------------------------------------------- shared helpers

## Clears the piece in every covered cell (never drop items, IR-28) and gives each cell one hit to
## its top layer (IR-09). Covered specials are lifted off the board and added to `waiting` (IR-41).
## `own` = cells of the firing special(s), already removed, listed in the clear.
## `no_chain` = cells whose specials are cleared without firing (Orb + Orb).
static func cover(board: BoardModel, cells: Array[Vector2i], hitset: Dictionary, source: String,
		waiting: Array[FireOrder], events: Array[BoardEvent], own: Array[Vector2i] = [], no_chain: Dictionary = {}) -> void:
	var cleared: Array[Vector2i] = own.duplicate()
	for c in cells:
		var kind: String = board.get_kind(c.x, c.y)
		if kind == "" or kind == "drop":
			continue
		if board.is_made(c.x, c.y):
			continue   # IR-217: a special made this move keeps its piece; the cell still takes its hit and dew below
		if BoardModel.SPECIAL_KINDS.has(kind) and not no_chain.has(c):
			var lifted: FireOrder = FireOrder.new(kind, board.get_color(c.x, c.y), c, false)
			lifted.set_off = true
			waiting.append(lifted)
		board.clear_piece(c.x, c.y)
		cleared.append(c)
	_clear_event(events, cleared, source)
	GoalHook.hold(board)   # goals finished by these hits are announced together (IR-56)
	for c in cells:
		BoardDamage.hit_top_layer(board, c, hitset, events)
	GoalHook.release(board, events)
	var covered: Array[Vector2i] = cells.duplicate()   # only cells the special covers; the Orb's own cell is not one (IR-53)
	BoardDamage.give_dew_to_covered(board, covered, hitset, events)   # after the hits: goo blocks dew (OQ-56)


## Removes a special that is still on the board before it fires; returns its cell (or nothing).
static func take_off_board(board: BoardModel, order: FireOrder) -> Array[Vector2i]:
	var own: Array[Vector2i] = []
	if order.on_board and board.get_kind(order.cell.x, order.cell.y) == order.kind:
		board.clear_piece(order.cell.x, order.cell.y)
		own.append(order.cell)
	order.on_board = false
	return own


## Sorts cells lowest row first, then left-most (IR-41, IR-25).
static func sort_lowest_first(cells: Array[Vector2i]) -> void:
	cells.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return a.y > b.y or (a.y == b.y and a.x < b.x))


static func pop_lowest(waiting: Array[FireOrder]) -> FireOrder:
	var best: int = 0
	for i in range(waiting.size()):
		var c: Vector2i = waiting[i].cell
		var b: Vector2i = waiting[best].cell
		if c.y > b.y or (c.y == b.y and c.x < b.x):
			best = i
	var order: FireOrder = waiting[best]
	waiting.remove_at(best)
	return order


## Most common colour among plain pieces; ties go R, Y, B, G, then other colours A-Z (IR-19, IR-47).
## Owner decisions: specials are not counted (OQ-33); plain pieces under an overlay are
## not counted (OQ-42, chat 27 Nov 2026).
static func most_common_color(board: BoardModel, skip: Vector2i = Vector2i(-1, -1)) -> String:
	var counts: Dictionary = {}
	for y in range(board.height):
		for x in range(board.width):
			if Vector2i(x, y) != skip and _orb_can_take(board, x, y):
				var c: String = board.get_color(x, y)
				counts[c] = int(counts.get(c, 0)) + 1
	var order: Array[String] = ["R", "Y", "B", "G"]
	var others: Array[String] = []
	for k in counts:
		if not order.has(String(k)):
			others.append(String(k))
	others.sort()
	order.append_array(others)
	var best: String = ""
	var best_n: int = 0
	for c in order:
		var n: int = int(counts.get(c, 0))
		if n > best_n:
			best = c
			best_n = n
	return best


## Cells the Jade Orb clears or converts for this colour: uncovered plain pieces only (OQ-33, OQ-42).
static func plain_cells_of(board: BoardModel, color: String, skip: Vector2i = Vector2i(-1, -1)) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if color == "":
		return out
	for y in range(board.height):
		for x in range(board.width):
			if Vector2i(x, y) != skip and _orb_can_take(board, x, y) and board.get_color(x, y) == color:
				out.append(Vector2i(x, y))
	return out


## A plain piece with no overlay on it: the only kind of piece the Jade Orb counts, clears or
## converts (owner decisions OQ-33, OQ-42 chat 27 Nov 2026).
static func _orb_can_take(board: BoardModel, x: int, y: int) -> bool:
	return board.get_kind(x, y) == "plain" and board.overlay_hp(x, y) <= 0


static func row_cells(board: BoardModel, y: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for x in range(board.width):
		if board.is_playable(x, y):
			out.append(Vector2i(x, y))
	return out


static func col_cells(board: BoardModel, x: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for y in range(board.height):
		if board.is_playable(x, y):
			out.append(Vector2i(x, y))
	return out


## Playable cells of the diagonal through `cell`, edge to edge: dx = 1 is the "\" diagonal (x+k, y+k),
## dx = -1 the "/" diagonal (x-k, y+k). Holes are skipped (Peach Toss, IR-99).
static func diag_cells(board: BoardModel, cell: Vector2i, dx: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for y in range(board.height):
		var x: int = cell.x + dx * (y - cell.y)
		if x >= 0 and x < board.width and board.is_playable(x, y):
			out.append(Vector2i(x, y))
	return out


## Playable cells of the square of half-size `r` around `centre` (r = 1 is 3x3, r = 2 is 5x5).
static func rect_cells(board: BoardModel, centre: Vector2i, r: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for y in range(centre.y - r, centre.y + r + 1):
		for x in range(centre.x - r, centre.x + r + 1):
			if board.is_playable(x, y):
				out.append(Vector2i(x, y))
	return out


static func _clear_event(events: Array[BoardEvent], cells: Array[Vector2i], source: String) -> void:
	if cells.is_empty():
		return
	var e: BoardEvent = BoardEvent.new("clear")
	e.cells = cells
	e.source = source
	events.append(e)
