# Two specials swapped together (IR-22..IR-27, IR-46, IR-91). Rocket/Firecracker combos are centred on the
# swap's target cell; a whole combo is one special for the one-hit rules (IR-45). Crane + Firecracker:
# the Crane carries the Firecracker to its target (IR-91). A Crane with a Rocket, Orb or Crane makes no
# combo: the other fires first, then the Crane (IR-27). Check: test_combos.gd, test_crane_firecracker_ir91.gd.
class_name ComboFiring
extends RefCounted


## `target` = the cell the player moved into, `start` = the other cell. The swap is already done.
static func fire(board: BoardModel, start: Vector2i, target: Vector2i, events: Array[BoardEvent]) -> void:
	var k_t: String = board.get_kind(target.x, target.y)
	var k_s: String = board.get_kind(start.x, start.y)
	if k_t == "crane" and k_s == "firecracker":
		_crane_firecracker(board, target, start, events)
		return
	if k_s == "crane" and k_t == "firecracker":
		_crane_firecracker(board, start, target, events)
		return
	if k_t == "crane" or k_s == "crane":
		_crane_with_special(board, start, target, events)
		return
	var pair: Array[String] = [_family(k_t), _family(k_s)]
	pair.sort()
	var own: Array[Vector2i] = [target, start]
	for c in own:
		board.clear_piece(c.x, c.y)
	var waiting: Array[FireOrder] = []   # specials the combo sets off (IR-41)
	var hitset: Dictionary = {}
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
			SpecialFiring.double_blast(board, area, target, hitset, "combo", waiting, events, own)
		"orb+orb":
			_orb_orb(board, target, own, events)
		"orb+rocket", "firecracker+orb":
			var special_kind: String = k_t if k_t != "orb" else k_s
			_orb_special(board, target, special_kind, own, waiting, events)
	SpecialFiring.fire_set_offs(board, waiting, events)


static func _family(kind: String) -> String:
	if kind == "rocket_row" or kind == "rocket_col":
		return "rocket"
	return kind


## True if these two special kinds make a combo when swapped (IR-22..IR-26, IR-91). A Crane with a
## Rocket, a Jade Orb or another Crane does not (IR-27), so a match that swap lines up resolves first (IR-92).
static func is_combo(kind_a: String, kind_b: String) -> bool:
	if kind_a == "crane" or kind_b == "crane":
		return (kind_a == "crane" and kind_b == "firecracker") or (kind_a == "firecracker" and kind_b == "crane")
	return true


## IR-91: the Crane picks up the Firecracker (its cell is emptied with no hit and refills, GDD row 122),
## takes off from its own cell, does its full normal landing (row 123), then the Firecracker's double
## blast goes off on the 3x3 around the landing cell. One special for the hit rules and one dew "before"
## (IR-45, IR-53): every part shares one hitset. Specials it sets off fire after (IR-41).
static func _crane_firecracker(board: BoardModel, crane_cell: Vector2i, fire_cell: Vector2i, events: Array[BoardEvent]) -> void:
	var hitset: Dictionary = {}
	BoardDamage.remember_dew_before(board, hitset)   # before anything leaves the board
	_combo_event(events, fire_cell, [fire_cell] as Array[Vector2i], "crane_firecracker")
	board.clear_piece(fire_cell.x, fire_cell.y)   # picked up: no hit, no dew, just emptied
	var picked: BoardEvent = BoardEvent.new("clear")
	picked.cells = [fire_cell] as Array[Vector2i]
	picked.source = "combo"
	events.append(picked)
	var waiting: Array[FireOrder] = []   # specials the combo sets off (IR-41)
	var crane: FireOrder = FireOrder.new("crane", board.get_color(crane_cell.x, crane_cell.y), crane_cell, true)
	var landing: Vector2i = SpecialFiring.fire_crane(board, crane, waiting, events, hitset)
	if landing.x >= 0:
		var area: Array[Vector2i] = SpecialFiring.rect_cells(board, landing, 1)
		SpecialFiring.double_blast(board, area, landing, hitset, "combo", waiting, events, [] as Array[Vector2i])
	SpecialFiring.fire_set_offs(board, waiting, events)


## IR-27: no combo. The other special fires first (an Orb as if tapped), then the Crane flies once.
## Owner decision OQ-34: in Crane + Crane the Crane the player dragged (now on `target`) flies first.
static func _crane_with_special(board: BoardModel, start: Vector2i, target: Vector2i, events: Array[BoardEvent]) -> void:
	var cells: Array[Vector2i] = crane_fire_order(board, start, target)
	var first_cell: Vector2i = cells[0]
	var last_cell: Vector2i = cells[1]
	var first: FireOrder = FireOrder.new(board.get_kind(first_cell.x, first_cell.y), board.get_color(first_cell.x, first_cell.y), first_cell, true)
	var last: FireOrder = FireOrder.new("crane", board.get_color(last_cell.x, last_cell.y), last_cell, true)
	# Lift the Crane that flies last so the first special can't set it off a second time.
	SpecialFiring.take_off_board(board, last)
	var lifted: BoardEvent = BoardEvent.new("clear")
	lifted.cells = [last_cell] as Array[Vector2i]
	lifted.source = "crane"
	events.append(lifted)
	SpecialFiring.run(board, [first] as Array[FireOrder], events)
	SpecialFiring.run(board, [last] as Array[FireOrder], events)


## IR-27 order for a Crane swapped with a Rocket, Orb or Crane: [cell that fires first, cell that fires
## last]. The other special first, then the Crane; Crane + Crane: the dragged one (now on `target`) first.
static func crane_fire_order(board: BoardModel, start: Vector2i, target: Vector2i) -> Array[Vector2i]:
	if board.get_kind(target.x, target.y) == "crane" and board.get_kind(start.x, start.y) == "crane":
		return [target, start] as Array[Vector2i]
	if board.get_kind(target.x, target.y) == "crane":
		return [start, target] as Array[Vector2i]
	return [target, start] as Array[Vector2i]


## IR-26: clears every piece, collects every drop item, hits every obstacle once.
## Owner decisions: other specials are cleared without firing (OQ-27); only the top layer of each
## cell is hit, so goo under moss is untouched (OQ-37).
static func _orb_orb(board: BoardModel, target: Vector2i, own: Array[Vector2i], events: Array[BoardEvent]) -> void:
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
	SpecialFiring.cover(board, all_cells, {}, "combo", none, events, own, no_chain)


## IR-25: every plain piece of the most common colour becomes the swapped special; they fire one
## after another, lowest first then left-most; the whole combo is one special. Owner decisions:
## converted Rockets copy the swapped Rocket's direction (OQ-24), firing order (OQ-27), only plain
## pieces are counted and converted (OQ-33), plain pieces under an overlay are ignored (OQ-42).
## Owner decision OQ-48 (chat 27 Nov 2026, trial, revisit after playtest): the converted pieces
## leave the board at once; pieces fall and refill before the first fires and between each one
## (OQ-44), and each fires from the cell it was converted in.
static func _orb_special(board: BoardModel, target: Vector2i, kind: String, own: Array[Vector2i],
		waiting: Array[FireOrder], events: Array[BoardEvent]) -> void:
	var color: String = SpecialFiring.most_common_color(board)
	var converted: Array[Vector2i] = SpecialFiring.plain_cells_of(board, color)
	SpecialFiring.sort_lowest_first(converted)
	_combo_event(events, target, converted, "orb_" + _family(kind))
	# IR-53 (OQ-118 A): one "dew before" for the whole combo, taken before the conversion.
	var hitset: Dictionary = {}
	BoardDamage.remember_dew_before(board, hitset)
	var lifted: Array[Vector2i] = own.duplicate()
	for c in converted:
		board.clear_piece(c.x, c.y)
		lifted.append(c)
	var clear: BoardEvent = BoardEvent.new("clear")
	clear.cells = lifted
	clear.source = "combo"
	events.append(clear)
	BoardDamage.note_cleared(board, lifted, lifted, hitset, events)
	for c in converted:
		BoardGravity.apply(board, events)
		var order: FireOrder = FireOrder.new(kind, color, c, false)
		if kind == "firecracker":
			SpecialFiring.double_blast(board, SpecialFiring.rect_cells(board, c, 1), c, hitset, "combo", waiting, events, [] as Array[Vector2i])
		else:
			var line: Array[Vector2i] = SpecialFiring.row_cells(board, c.y) if kind == "rocket_row" else SpecialFiring.col_cells(board, c.x)
			SpecialFiring.fire_rocket_line(board, order, line, hitset, "combo", waiting, events)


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
