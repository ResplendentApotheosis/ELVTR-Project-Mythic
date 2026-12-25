# Copies what the screen needs from a BoardModel into plain Dictionaries (pieces and obstacle layers),
# and updates an obstacle copy when a "hit" or "obstacle_cleared" event is played. Pure data: no nodes.
# The views draw from these copies, because the real board is already at the end of the move when animation starts.
# Check: GUT tests for BoardSnapshot (test-engineer); the greybox scene draws from it (F5).
class_name BoardSnapshot
extends RefCounted


## One look per cell that holds something that can move: {cell: {"kind", "color", "item"}}.
## "item" is the drop item ("OB11" or "fragment") for kind "drop", else "".
static func piece_grid(board: BoardModel) -> Dictionary:
	var grid: Dictionary = {}
	for y in range(board.height):
		for x in range(board.width):
			if board.get_kind(x, y) != "":
				grid[Vector2i(x, y)] = look_at(board, Vector2i(x, y))
	return grid


## The look of one cell: {"kind", "color", "item"}; kind "" when the cell holds nothing that moves.
static func look_at(board: BoardModel, cell: Vector2i) -> Dictionary:
	return {
		"kind": board.get_kind(cell.x, cell.y),
		"color": board.get_color(cell.x, cell.y),
		"item": board.get_drop_item(cell.x, cell.y),
	}


## The obstacle layers: {"underlay": {cell: {"id", "hp"}}, "overlay": {cell: {"id", "hp"}},
## "content": {top_left_cell: {"id", "hp", "rect", "fragment", "needs", "needs_total", "color", "slots" (a cart only: tied piece letters, "" = freed)}}}.
## A multi-cell obstacle (pillar, shrine) is one "content" entry keyed by its top-left cell.
static func obstacle_grid(board: BoardModel) -> Dictionary:
	var under: Dictionary = {}
	var over: Dictionary = {}
	for y in range(board.height):
		for x in range(board.width):
			if board.underlay_id(x, y) != "" and board.underlay_hp(x, y) > 0:
				under[Vector2i(x, y)] = {"id": board.underlay_id(x, y), "hp": board.underlay_hp(x, y)}
			if board.overlay_id(x, y) != "" and board.overlay_hp(x, y) > 0:
				over[Vector2i(x, y)] = {"id": board.overlay_id(x, y), "hp": board.overlay_hp(x, y)}
	var content: Dictionary = {}
	for c in board.all_contents():
		content[c.rect.position] = {
			"id": c.id, "hp": c.hp, "hp_start": c.hp_start, "rect": c.rect, "fragment": c.fragment,
			"needs": c.needs.duplicate(), "needs_total": c.needs_total.duplicate(), "color": c.color,
		}
		if c.id == "OB05":
			content[c.rect.position]["slots"] = board.cart_compartments(c.rect.position.x, c.rect.position.y)   # IR-214: the cart's compartments
	return {"underlay": under, "overlay": over, "content": content}


## Applies one animation step to an obstacle copy, in place: "hit", "obstacle_cleared", "dew_given" (dew appears
## at the cell) and "sync" (copy everything from `board`, which must be given). Other step types change nothing.
static func apply_step(obstacles: Dictionary, step: Dictionary, board: BoardModel = null) -> void:
	match String(step.get("type", "")):
		"hit":
			if String(step.id) == "OB06" and String(step.layer) == "content" and int(step.hp) <= 0:
				# IR-201: the last hit leaves the crumbling pillar standing; its collapse step (obstacle_cleared) removes it
				var key: Variant = content_key_at(obstacles, step.cell)
				if key != null:
					obstacles.content[key].hp = 0
			else:
				apply_hit(obstacles, String(step.layer), step.cell, String(step.id), int(step.hp))
		"obstacle_cleared", "light_up", "cart_roll_off":   # a lit lantern or a rolled-off cart leaves the copy like a cleared obstacle (IR-121, IR-214)
			apply_cleared(obstacles, step.cell, String(step.id))
		"cart_free":   # IR-214: that compartment is empty from now on (the cart stays while a piece is tied)
			var cart: Variant = content_key_at(obstacles, step.cell)
			if cart != null and obstacles.content[cart].has("slots"):
				var slots: Array = obstacles.content[cart].slots
				if int(step.slot) >= 0 and int(step.slot) < slots.size():
					slots[int(step.slot)] = ""
		"dew_given":
			(obstacles.underlay as Dictionary)[step.cell] = {"id": "OB04", "hp": 1}
		"sync":
			if board != null:
				var fresh: Dictionary = obstacle_grid(board)
				obstacles.underlay = fresh.underlay
				obstacles.overlay = fresh.overlay
				obstacles.content = fresh.content


## Applies one "hit" event (layer "overlay", "content" or "underlay"; hp = hp left) to an obstacle copy.
## hp 0 removes that layer from the cell.
static func apply_hit(obstacles: Dictionary, layer: String, cell: Vector2i, id: String, hp: int) -> void:
	if layer == "content":
		var key: Variant = content_key_at(obstacles, cell)
		if key == null:
			return
		if hp <= 0 and id != "OB08":   # an open paper-screen lantern (hp 0) stays until lit (IR-74)
			(obstacles.content as Dictionary).erase(key)
		else:
			obstacles.content[key].hp = maxi(hp, 0)
		return
	if not obstacles.has(layer):
		return
	var cells: Dictionary = obstacles[layer]
	# A dew splash can already be drawn on this cell (it plays together with the clear), so a hit on the
	# goo that was there must not wipe the dew: only remove an entry that has the same id.
	if cells.has(cell) and id != "" and String(cells[cell].id) != id:
		return
	if hp <= 0:
		cells.erase(cell)
	elif cells.has(cell):
		cells[cell].hp = hp
	else:
		cells[cell] = {"id": id, "hp": hp}


## Applies one "obstacle_cleared" event: removes the layer with that id at that cell.
static func apply_cleared(obstacles: Dictionary, cell: Vector2i, id: String) -> void:
	for layer in ["overlay", "underlay"]:
		var cells: Dictionary = obstacles[layer]
		if cells.has(cell) and String(cells[cell].id) == id:
			cells.erase(cell)
	var key: Variant = content_key_at(obstacles, cell)
	if key != null and String(obstacles.content[key].id) == id:
		(obstacles.content as Dictionary).erase(key)


## The "content" key (top-left cell) of the obstacle covering `cell`, or null if none covers it.
static func content_key_at(obstacles: Dictionary, cell: Vector2i) -> Variant:
	for key in obstacles.content:
		var rect: Rect2i = obstacles.content[key].rect
		if rect.has_point(cell):
			return key
	return null
