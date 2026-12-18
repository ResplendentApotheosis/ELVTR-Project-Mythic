# Two specials swapped together (IR-22..IR-27, IR-46, IR-91, IR-93, IR-94). Rocket/Firecracker combos are
# centred on the swap's target cell; a swapped two-special combo is one special for the one-hit rules (IR-45). A Crane
# carries a Firecracker or Rocket to its target (IR-91, IR-93); Crane + Jade Orb turns the most common colour
# into Cranes (IR-94); Crane + Crane flies 3 Cranes (IR-27). Check: test_combos.gd and test_crane_*_ir9N.gd in tests/match_resolver/.
class_name ComboFiring
extends RefCounted


## `target` = the cell the player moved into, `start` = the other cell. The swap is already done.
static func fire(board: BoardModel, start: Vector2i, target: Vector2i, events: Array[BoardEvent]) -> void:
	var k_t: String = board.get_kind(target.x, target.y)
	var k_s: String = board.get_kind(start.x, start.y)
	if k_t == "crane" and k_s == "crane":
		_crane_crane(board, start, target, events)
		return
	if (k_t == "crane" and k_s == "orb") or (k_t == "orb" and k_s == "crane"):
		_orb_makes_cranes(board, [target, start] as Array[Vector2i], events)
		return
	if k_t == "crane":
		_crane_carries(board, target, start, events)
		return
	if k_s == "crane":
		_crane_carries(board, start, target, events)
		return
	var pair: Array[String] = [_family(k_t), _family(k_s)]
	pair.sort()
	var own: Array[Vector2i] = [target, start]
	for c in own:
		board.clear_piece(c.x, c.y)
	var waiting: Array[FireOrder] = []   # specials the combo sets off (IR-41)
	var hitset: Dictionary = {}
	BoardDamage.set_dew_start(board, hitset, own)   # either swapped cell may be the dew start (IR-53), measured once
	match "%s+%s" % [pair[0], pair[1]]:
		"rocket+rocket":
			var cells: Array[Vector2i] = _union([SpecialFiring.row_cells(board, target.y), SpecialFiring.col_cells(board, target.x)])
			_combo_event(events, target, cells, "rocket_rocket")
			SpecialFiring.cover(board, cells, hitset, "combo", waiting, events, own)
		"firecracker+rocket":
			var bands: Array = []
			for d in [-1, 0, 1]:
				bands.append(SpecialFiring.row_cells(board, target.y + d))
				bands.append(SpecialFiring.col_cells(board, target.x + d))
			var cells2: Array[Vector2i] = _union(bands)
			_combo_event(events, target, cells2, "rocket_firecracker")
			SpecialFiring.cover(board, cells2, hitset, "combo", waiting, events, own)
		"firecracker+firecracker":
			var area: Array[Vector2i] = SpecialFiring.rect_cells(board, target, 2)
			_combo_event(events, target, area, "firecracker_firecracker")
			SpecialFiring.blast(board, area, target, hitset, "combo", waiting, events, own)
		"orb+orb":
			_orb_orb(board, target, own, hitset, events)
		"orb+rocket", "firecracker+orb":
			var special_kind: String = k_t if k_t != "orb" else k_s
			_orb_special(board, target, special_kind, own, waiting, events)
	SpecialFiring.fire_set_offs(board, waiting, events)


static func _family(kind: String) -> String:
	if kind == "rocket_row" or kind == "rocket_col":
		return "rocket"
	return kind



## The Crane carries the other special (GDD rows 122, 125): that special's cell is emptied with no hit and
## refills; the Crane aims (IR-49), takes off from its own cell and does its full normal landing (row 123).
## Then the carried special goes off at the landing cell. The take-off, the landing and the carried
## special's effect share one hit list and one dew "before" (IR-45, IR-53). Set-off specials fire last (IR-41).
## Only Firecracker and Rocket are carried; Crane + Jade Orb carries nothing (IR-94, _orb_makes_cranes).
static func _crane_carries(board: BoardModel, crane_cell: Vector2i, carried_cell: Vector2i, events: Array[BoardEvent]) -> void:
	var carried_kind: String = board.get_kind(carried_cell.x, carried_cell.y)
	var carried_color: String = board.get_color(carried_cell.x, carried_cell.y)
	var hitset: Dictionary = {}
	BoardDamage.set_dew_start(board, hitset, [crane_cell] as Array[Vector2i])   # only the Crane's take-off cell counts (IR-53)
	var waiting: Array[FireOrder] = []   # specials the combo sets off (IR-41)
	var crane: FireOrder = FireOrder.new("crane", board.get_color(crane_cell.x, crane_cell.y), crane_cell, true)
	var landing: Vector2i = SpecialFiring.fire_crane(board, crane, waiting, events, hitset, carried_cell, [] as Array[Vector2i], carried_kind)
	if landing.x >= 0:
		match carried_kind:
			"firecracker":
				# IR-91: the one blast on the 3x3 around the landing cell.
				var area: Array[Vector2i] = SpecialFiring.rect_cells(board, landing, 1)
				SpecialFiring.blast(board, area, landing, hitset, "combo", waiting, events, [] as Array[Vector2i])
			"rocket_row", "rocket_col":
				# IR-93: the Rocket fires its own line (row or column, as it was made) through the landing cell.
				var rocket: FireOrder = FireOrder.new(carried_kind, carried_color, landing, false)
				var line: Array[Vector2i] = SpecialFiring.row_cells(board, landing.y) if carried_kind == "rocket_row" else SpecialFiring.col_cells(board, landing.x)
				SpecialFiring.fire_rocket_line(board, rocket, line, hitset, "combo", waiting, events)
	SpecialFiring.fire_set_offs(board, waiting, events)


## IR-94 (corrected 4 Dec 2026): like Jade Orb + special (IR-25). At the swap the Orb turns every uncovered plain
## piece of the most common colour (ties IR-47; specials, incl. the swapped Crane, not counted) into a Paper
## Crane. The Orb and the swapped Crane are used up and never fly. No uncovered plain piece: nothing converts.
## The converted pieces leave at once and all cells refill; then each Crane flies from its converted cell,
## lowest then left-most, picking its target at its own turn (row 128) and finishing before the next. Each is
## its own special: fresh hit list and own dew "before" (row 129). Set-off specials wait for the last (row 130).
static func _orb_makes_cranes(board: BoardModel, own: Array[Vector2i], events: Array[BoardEvent]) -> void:
	var color: String = SpecialFiring.most_common_color(board)
	var converted: Array[Vector2i] = []
	if color != "":
		converted = SpecialFiring.plain_cells_of(board, color)
	SpecialFiring.sort_lowest_first(converted)
	var e: BoardEvent = BoardEvent.new("orb_fire")
	e.cell = own[0]
	e.color = color
	e.cells = converted
	e.data = {"converts_to": "crane"}
	events.append(e)
	# Owner decision OQ-132 A (GDD row 132, chat 4 Dec 2026): the used-up Orb and Crane cells take no hit;
	# they are just emptied and refill in the first fall.
	var gone_cells: Array[Vector2i] = own.duplicate()
	gone_cells.append_array(converted)
	for c in gone_cells:
		board.clear_piece(c.x, c.y)   # used up or turned into Cranes: no hit, no dew
	var gone: BoardEvent = BoardEvent.new("clear")
	gone.cells = gone_cells
	gone.source = "combo"
	events.append(gone)
	BoardGravity.apply(board, events)
	var waiting: Array[FireOrder] = []   # specials the converted Cranes set off (IR-41)
	for c in converted:
		var crane: FireOrder = FireOrder.new("crane", color, c, false)
		SpecialFiring.fire_crane(board, crane, waiting, events, {})   # fresh hit list and its own dew start (its cell)
		BoardGravity.apply(board, events)
	# Owner decision OQ-130 A (GDD row 130, trial, chat 4 Dec 2026): specials set off by any converted Crane
	# fire only after the last converted Crane has landed.
	SpecialFiring.fire_set_offs(board, waiting, events)


## IR-27 (OQ-160): Crane + Crane. 3 Cranes fly one after another, all from L = the swap's target cell
## (where the dragged Crane sits), each its own special: own take-off hit, own landing, own hit list.
## PROVISIONAL OQ-174: the other swapped cell is just emptied (no take-off, no hit, no dew); it refills in the first fall.
## PROVISIONAL OQ-175: specials set off by the flights wait until the 3rd Crane has landed.
## PROVISIONAL OQ-176: Crane 2 and 3 leave out the cells earlier Cranes targeted (they share if nothing is left).
static func _crane_crane(board: BoardModel, start: Vector2i, target: Vector2i, events: Array[BoardEvent]) -> void:
	var color: String = board.get_color(target.x, target.y)
	board.clear_piece(start.x, start.y)
	_clear_cells(events, [start] as Array[Vector2i])
	var waiting: Array[FireOrder] = []
	var targeted: Array[Vector2i] = []
	for i in range(3):
		var crane: FireOrder = FireOrder.new("crane", color, target, i == 0)   # only the 1st Crane is still on the board
		var landing: Vector2i = SpecialFiring.fire_crane(board, crane, waiting, events, {}, Vector2i(-1, -1), targeted)
		targeted.append(landing)
		if i < 2:
			BoardGravity.apply(board, events)   # the board settles before the next Crane picks its target
	SpecialFiring.fire_set_offs(board, waiting, events)


static func _clear_cells(events: Array[BoardEvent], cells: Array[Vector2i]) -> void:
	var e: BoardEvent = BoardEvent.new("clear")
	e.cells = cells
	e.source = "combo"
	events.append(e)


## IR-26: clears every piece, collects every drop item, hits every obstacle once.
## Owner decisions: other specials are cleared without firing (OQ-27); only the top layer of each
## cell is hit, so goo under moss is untouched (OQ-37).
static func _orb_orb(board: BoardModel, target: Vector2i, own: Array[Vector2i], hitset: Dictionary, events: Array[BoardEvent]) -> void:
	var all_cells: Array[Vector2i] = []
	for y in range(board.height):
		for x in range(board.width):
			if board.is_playable(x, y):
				all_cells.append(Vector2i(x, y))
	_combo_event(events, target, all_cells, "orb_orb")
	for c in all_cells:
		if board.get_drop_item(c.x, c.y) != "":
			BoardGravity.collect_drop(board, c, events)
	var no_chain: Dictionary = {}
	for c in all_cells:
		no_chain[c] = true
	var none: Array[FireOrder] = []
	SpecialFiring.cover(board, all_cells, hitset, "combo", none, events, own, no_chain)


## IR-25: every plain piece of the most common colour becomes the swapped special; they fire one
## after another, lowest first then left-most. Each converted special is its own special with its own
## hit list and its own dew "before" (IR-45, IR-53, OQ-163); the swap itself hits nothing. Owner decisions:
## converted Rockets each draw their own direction (IR-25, OQ-202), firing order (OQ-27), only plain
## pieces are counted and converted (OQ-33), plain pieces under an overlay are ignored (OQ-42).
## Owner decision OQ-48 (chat 27 Nov 2026, trial, revisit after playtest): the converted pieces
## leave the board at once; pieces fall and refill before the first fires and between each one
## (OQ-44), and each fires from the cell it was converted in.
static func _orb_special(board: BoardModel, target: Vector2i, kind: String, own: Array[Vector2i],
		waiting: Array[FireOrder], events: Array[BoardEvent]) -> void:
	var color: String = SpecialFiring.most_common_color(board)
	var converted: Array[Vector2i] = SpecialFiring.plain_cells_of(board, color)
	SpecialFiring.sort_lowest_first(converted)
	# IR-25: each converted Rocket draws its own direction, all before the first fall
	var directions: Array[String] = []
	if kind != "firecracker":
		for c in converted:
			directions.append(draw_rocket_direction(board))
	_combo_event(events, target, converted, "orb_" + _family(kind))
	if kind != "firecracker":
		events[events.size() - 1].data["directions"] = directions.duplicate()
	var lifted: Array[Vector2i] = own.duplicate()
	for c in converted:
		board.clear_piece(c.x, c.y)
		lifted.append(c)
	_clear_cells(events, lifted)   # used up or converted: no hit, no dew
	for i in converted.size():
		var c: Vector2i = converted[i]
		BoardGravity.apply(board, events)
		var piece_kind: String = kind if kind == "firecracker" else directions[i]
		var order: FireOrder = FireOrder.new(piece_kind, color, c, false)
		if kind == "firecracker":
			SpecialFiring.blast(board, SpecialFiring.rect_cells(board, c, 1), c, BoardDamage.new_hitset(board, c), "combo", waiting, events, [] as Array[Vector2i])
		else:
			var line: Array[Vector2i] = SpecialFiring.row_cells(board, c.y) if piece_kind == "rocket_row" else SpecialFiring.col_cells(board, c.x)
			SpecialFiring.fire_rocket_line(board, order, line, BoardDamage.new_hitset(board, c), "combo", waiting, events)


## IR-25: one 50/50 row-or-column draw (same expression as the win finale). A stubbed draw skips the rng.
static func draw_rocket_direction(board: BoardModel) -> String:
	var kind: String = ""
	if not board.stub_rocket_directions.is_empty():
		kind = String(board.stub_rocket_directions.pop_front())
	else:
		kind = "rocket_row" if board.rng.randi_range(0, 1) == 0 else "rocket_col"
	board.rocket_direction_draws.append(kind)
	return kind


static func _combo_event(events: Array[BoardEvent], target: Vector2i, cells: Array[Vector2i], name: String) -> void:
	var e: BoardEvent = BoardEvent.new("combo")
	e.cell = target
	e.cells = cells
	e.data = {"name": name}
	events.append(e)


static func _union(lists: Array) -> Array[Vector2i]:
	var seen: Dictionary = {}
	var out: Array[Vector2i] = []
	for l in lists:
		for c in l:
			if not seen.has(c):
				seen[c] = true
				out.append(c)
	return out
