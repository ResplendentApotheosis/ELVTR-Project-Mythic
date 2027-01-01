# Splits the win finale's ONE settle into one fall-and-refill stage after each Rocket's clears (IR-241): the logic fires every finale Rocket on the same
# board with no fall between and settles once at the end; the PLAN draws it as fire, clear, fall, refill, then the next Rocket. Works on copies of the events
# (MatchResolver's own list is never touched) and only keeps the result when its last stage ends on exactly the logic's board, else it hands back the events as they were.
# Pieces are followed by identity: a Rocket that clears "row 4" clears the very pieces the logic cleared, wherever the earlier falls have put them; a piece that
# entered after an earlier fire and stands on the Rocket's line pops with it (the picture would be wrong otherwise) and the refill makes up for it.
# Presentation only. Check: run res://tests/presentation/test_finale_order_ir240.gd (fall stage between two finale fires, same final board).
class_name FinaleStages
extends RefCounted

static var limit: int = 1   # the stages a build may use: ONE since IR-384 (all finale Rockets fire together, one settle); the splitting code below stays for a later rule change
const MAX_STAGES: int = 1        # IR-384: one stage = every finale Rocket fires in one frame (was 6 fall stages of IR-241)
const ROW: int = 1000            # a piece's id = y * ROW + x; new pieces count up from NEW_BASE
const NEW_BASE: int = 1000000
const ODD_EVENTS: Array[String] = ["collected", "shuffle", "drop_enter", "combo", "bump"]
const HEADS: Array[String] = ["rocket_fire", "blast", "orb_fire", "crane_target"]   # the events that start one special's fire
const MOVED: Array[String] = ["crane_target", "crane_takeoff", "crane_landing", "orb_fire"]   # events whose cell and cells are drawn where the pieces stand now


## The events with a fall stage between the finale fires, or `events` itself when there is nothing to split (one Rocket, an edge launch, slides, drop items...).
static func stage(events: Array[BoardEvent], before: Dictionary, width: int, height: int) -> Array[BoardEvent]:
	var fires: Array[int] = []
	for i in range(events.size()):
		if events[i].type == "rocket_fire" and events[i].data.has("finale_index"):
			fires.append(i)
	if fires.size() < 2 or limit < 2:   # IR-384: one stage = the logic's own list (every Rocket fires, one settle)
		return events
	var last_fire: int = fires[fires.size() - 1]
	var block_start: int = -1
	for i in range(last_fire + 1, events.size()):
		var t: String = events[i].type
		if t == "fall" or t == "refill":
			block_start = i
			break
		if t == "match" or t == "swap" or t == "win":
			break
	if block_start < 0:
		return events
	var block_end: int = block_start
	var real_moves: Array = []
	var real_refill: BoardEvent = null
	var falls: int = 0
	var refills: int = 0
	while block_end < events.size() and (events[block_end].type == "fall" or events[block_end].type == "refill"):
		if events[block_end].type == "fall":
			falls += 1
			real_moves = events[block_end].data.get("moves", []) as Array
		else:
			refills += 1
			real_refill = events[block_end]
		block_end += 1
	if falls > 1 or refills > 1:
		return events
	if block_end < events.size() and ODD_EVENTS.has(events[block_end].type):
		return events
	for m in real_moves:
		if (m["from"] as Vector2i).x != (m["to"] as Vector2i).x:
			return events   # a slide round an obstacle: leave it as one stage
	for i in range(fires[0], block_start):
		var ev: BoardEvent = events[i]
		if ODD_EVENTS.has(ev.type) or (ev.type == "rocket_fire" and ev.data.has("finale_index") and String(ev.data.get("launch", "")) != "cell"):
			return events
	# the groups: finale Rocket k (in the order they are listed) belongs to group k * S / N. A Rocket set off by an earlier one fires in the group of the first Rocket
	# whose clear took it (it fires where it was hit), so a stage holds a Rocket's whole chain; one nothing took goes in the last group.
	var n: int = fires.size()
	var stages: int = mini(n, limit)
	var seg_starts: Array[int] = []
	for i in range(fires[0], block_start):
		if HEADS.has(events[i].type):
			seg_starts.append(i)
	seg_starts.append(block_start)
	var groups: Array = []
	for g in range(stages):
		groups.append([] as Array[BoardEvent])
	var taken_in: Dictionary = {}   # cell -> the group of the first segment whose clear took the piece there
	var ordinal: int = 0
	for s in range(seg_starts.size() - 1):
		var head: BoardEvent = events[seg_starts[s]]
		var g: int = stages - 1
		if head.type == "rocket_fire" and head.data.has("finale_index"):
			g = ordinal * stages / n
			ordinal += 1
		else:
			var own: Vector2i = head.cell
			if head.type == "crane_target" and seg_starts[s] + 1 < block_start and events[seg_starts[s] + 1].type == "crane_takeoff":
				own = events[seg_starts[s] + 1].cell   # a Crane's target is where it lands; the special that was hit is where it takes off
			if taken_in.has(own):
				g = int(taken_in[own])
		for i in range(seg_starts[s], seg_starts[s + 1]):
			(groups[g] as Array[BoardEvent]).append(events[i])
			if events[i].type == "clear":
				for c in events[i].cells:
					if not taken_in.has(c):
						taken_in[c] = g
	# which cells hold a piece when the first Rocket fires
	var occupied: Dictionary = before.duplicate()
	for i in range(fires[0]):
		_track(occupied, events[i])
	for c in occupied:
		var cell: Vector2i = c
		if cell.x < 0 or cell.y < 0 or cell.x >= width or cell.y >= height:
			return events
	var sim: Sim = Sim.new(occupied, width, height)
	var plan: Array[Dictionary] = []   # per stage: {"events": the group drawn where the pieces stand, "moves", "refill_ids", "refill_cells"}
	for g in range(stages):
		plan.append(sim.run_group(groups[g] as Array[BoardEvent]))
	if not sim.matches_real(events, fires[0], block_start, real_moves, real_refill):
		return events
	# colours: a new piece that is still there takes the colour the logic gave its final cell; one that popped on a later Rocket's line gets a stand-in colour
	var colors_at: Dictionary = {}
	var stand_ins: Array = []
	if real_refill != null:
		var listed: Array = real_refill.data.get("colors", []) as Array
		if listed.size() != real_refill.cells.size():
			return events
		for k in range(real_refill.cells.size()):
			colors_at[real_refill.cells[k]] = String(listed[k])
		stand_ins = listed
	var out: Array[BoardEvent] = []
	for i in range(fires[0]):
		out.append(events[i])
	var spare: int = 0
	for g in range(plan.size()):
		for ev in plan[g].events:
			out.append(ev)
		var moves: Array = plan[g].moves
		if not moves.is_empty():
			var fall: BoardEvent = BoardEvent.new("fall")
			fall.data = {"moves": moves}
			out.append(fall)
		var ids: Array = plan[g].refill_ids
		if not ids.is_empty():
			var refill: BoardEvent = BoardEvent.new("refill")
			var colors: Array = []
			for id in ids:
				var final_cell: Variant = sim.final_cell(int(id))
				if final_cell != null and colors_at.has(final_cell):
					colors.append(String(colors_at[final_cell]))
				elif stand_ins.is_empty():
					return events
				else:
					colors.append(String(stand_ins[spare % stand_ins.size()]))
					spare += 1
			refill.cells.assign(plan[g].refill_cells)
			refill.data = {"colors": colors}
			out.append(refill)
	for i in range(block_end, events.size()):
		out.append(events[i])
	return out


## What a piece-moving event does to the set of occupied cells (just enough to know the board when the first Rocket fires).
static func _track(occupied: Dictionary, e: BoardEvent) -> void:
	match e.type:
		"clear":
			for c in e.cells:
				occupied.erase(c)
		"collected":
			occupied.erase(e.cell)
		"special_created":
			occupied[e.cell] = {}
		"fall":
			for m in e.data.get("moves", []) as Array:
				var from: Vector2i = m["from"]
				if occupied.has(from):
					var look: Variant = occupied[from]
					occupied.erase(from)
					occupied[m["to"]] = look
		"refill", "shuffle":
			for c in e.cells:
				occupied[c] = {}


## The staged board: where every piece is after each Rocket's clears, fall and refill.
class Sim extends RefCounted:
	var width: int
	var height: int
	var base: Dictionary = {}          # cell -> id of the piece that stood there when the first Rocket fired
	var at: Dictionary = {}            # id -> cell now (alive pieces only)
	var occ: Dictionary = {}           # cell -> id now
	var runs: Dictionary = {}          # column -> Array of [top, bottom]: stretches of occupied rows; only the top one refills
	var next_new: int = FinaleStages.NEW_BASE

	func _init(occupied: Dictionary, w: int, h: int) -> void:
		width = w
		height = h
		for c in occupied:
			var cell: Vector2i = c
			var id: int = cell.y * FinaleStages.ROW + cell.x
			base[cell] = id
			at[id] = cell
			occ[cell] = id
		for x in range(w):
			var list: Array = []
			var top: int = -1
			for y in range(h + 1):
				var filled: bool = y < h and base.has(Vector2i(x, y))
				if filled and top < 0:
					top = y
				elif not filled and top >= 0:
					list.append([top, y - 1])
					top = -1
			runs[x] = list

	## Where the piece that stood on `cell` when the first Rocket fired is now (`cell` itself when it is not a piece we follow).
	func current(cell: Vector2i) -> Vector2i:
		if base.has(cell) and at.has(base[cell]):
			return at[base[cell]]
		return cell

	## One group of the logic's events (its Rockets' fires and clears): returns the group drawn where the pieces stand now, then the fall and refill after it.
	func run_group(group: Array[BoardEvent]) -> Dictionary:
		var shown: Array[BoardEvent] = []
		var remove: Array[int] = []
		var lines: Array[Dictionary] = []   # the finale Rockets' lines at their current place
		for e in group:
			var copy: BoardEvent = _copy(e)
			if e.type == "rocket_fire":
				copy.cell = current(e.cell)
				if e.data.has("finale_index"):
					var row: bool = e.kind == "rocket_row"
					lines.append({"row": row, "at": copy.cell.y if row else copy.cell.x})
				var line: Array[Vector2i] = []
				for c in e.cells:
					line.append(Vector2i(c.x, copy.cell.y) if e.kind == "rocket_row" else Vector2i(copy.cell.x, c.y))
				copy.cells = line
			elif e.type == "blast" or FinaleStages.MOVED.has(e.type):
				copy.cell = current(e.cell)
				copy.cells = _translated(e.cells)
			elif e.type == "clear":
				copy.cells = _translated(e.cells)
				for c in e.cells:
					if base.has(c) and at.has(base[c]):
						remove.append(int(base[c]))
			shown.append(copy)
		# a new piece standing on a Rocket's line pops with it
		var extra: Array[Vector2i] = []
		for id in at:
			if int(id) < FinaleStages.NEW_BASE:
				continue
			var here: Vector2i = at[id]
			for ln in lines:
				if (bool(ln.row) and here.y == int(ln.at)) or (not bool(ln.row) and here.x == int(ln.at)):
					remove.append(int(id))
					extra.append(here)
					break
		if not extra.is_empty():
			var more: BoardEvent = BoardEvent.new("clear")
			more.cells.assign(extra)
			more.source = "special"
			var insert_at: int = shown.size()
			for i in range(shown.size()):
				if shown[i].type == "clear":
					insert_at = i + 1
			shown.insert(insert_at, more)
		var touched: Dictionary = {}
		for id in remove:
			if not at.has(id):
				continue
			var gone: Vector2i = at[id]
			occ.erase(gone)
			at.erase(id)
			touched[gone.x] = true
		var moves: Array = []
		var ids: Array = []
		var cells: Array = []
		for x in touched:
			var run_list: Array = runs[x]
			for r in range(run_list.size()):
				var top: int = run_list[r][0]
				var bottom: int = run_list[r][1]
				var alive: Array[int] = []
				for y in range(top, bottom + 1):
					var spot: Vector2i = Vector2i(x, y)
					if occ.has(spot):
						alive.append(int(occ[spot]))
						occ.erase(spot)
				var holes: int = bottom - top + 1 - alive.size()
				for k in range(alive.size()):
					var to: Vector2i = Vector2i(x, bottom - (alive.size() - 1 - k))
					var from: Vector2i = at[alive[k]]
					occ[to] = alive[k]
					at[alive[k]] = to
					if from != to:
						moves.append({"from": from, "to": to})
				if r == 0:
					for k in range(holes - 1, -1, -1):   # the lowest new piece first, as the logic lists them
						var new_id: int = next_new
						next_new += 1
						var spawn: Vector2i = Vector2i(x, top + k)
						occ[spawn] = new_id
						at[new_id] = spawn
						ids.append(new_id)
						cells.append(spawn)
		moves.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:   # the lowest destination first, so a piece never lands on one that has not moved yet
			var ta: Vector2i = a["to"]
			var tb: Vector2i = b["to"]
			return ta.y > tb.y if ta.y != tb.y else ta.x < tb.x)
		return {"events": shown, "moves": moves, "refill_ids": ids, "refill_cells": cells}

	func _translated(list: Array[Vector2i]) -> Array[Vector2i]:
		var out: Array[Vector2i] = []
		for c in list:
			out.append(current(c))
		return out

	func _copy(e: BoardEvent) -> BoardEvent:
		var c: BoardEvent = BoardEvent.new(e.type)
		c.cell = e.cell
		c.cells = e.cells.duplicate()
		c.color = e.color
		c.kind = e.kind
		c.source = e.source
		c.data = e.data.duplicate()
		return c

	## The cell a new piece ends on (null when it popped before the end).
	func final_cell(id: int) -> Variant:
		if at.has(id):
			return at[id]
		return null

	## True when the staged board ends exactly as the logic's single settle does: same pieces on the same cells (a new piece matches a new piece).
	func matches_real(events: Array[BoardEvent], from_index: int, block_start: int, real_moves: Array, real_refill: BoardEvent) -> bool:
		var real: Dictionary = {}
		for c in base:
			real[c] = base[c]
		for i in range(from_index, block_start):
			if events[i].type == "clear":
				for c in events[i].cells:
					real.erase(c)
		for m in real_moves:
			var from: Vector2i = m["from"]
			if real.has(from):
				var id: Variant = real[from]
				real.erase(from)
				real[m["to"]] = id
		if real_refill != null:
			for c in real_refill.cells:
				real[c] = -1
		if real.size() != occ.size():
			return false
		for c in real:
			if not occ.has(c):
				return false
			var mine: int = int(occ[c])
			var theirs: int = int(real[c])
			if (mine >= FinaleStages.NEW_BASE) != (theirs == -1):
				return false
			if theirs != -1 and mine != theirs:
				return false
		return true
