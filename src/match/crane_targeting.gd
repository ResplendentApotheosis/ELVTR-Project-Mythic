# Chooses the Paper Crane's target cell (IR-49): an unfreed fragment first, else the goal with the
# fewest hits left; ties go to the closest cell (straight-line), then top-most, then left-most. No goal
# left: the nearest obstacle or uncovered dew target; none: a piece picked with board.rng. A Crane carrying a Rocket or
# Firecracker picks its goal the same way, then lands where the carried special hits most targets (CraneBlastValue).
# Check: test_special_effects.gd IR-20, IR-49; test_crane_blast_value_ir49.gd.
class_name CraneTargeting
extends RefCounted

const LanternShrine: GDScript = preload("res://src/obstacles/ob05_lantern_shrine.gd")


## `start` is the Crane's cell (used for distance); `exclude` cells are never chosen. `avoid` (Crane + Crane,
## IR-27, PROVISIONAL OQ-176): cells earlier Cranes of the combo targeted; they are left out within each stage,
## and if that leaves the stage empty the Crane shares (picks over all of the stage's candidates).
## `carried` ("rocket_row", "rocket_col", "firecracker" or "") is the special the Crane carries (IR-91, IR-93).
static func choose(board: BoardModel, start: Vector2i, exclude: Array[Vector2i], avoid: Array[Vector2i] = [], carried: String = "") -> Vector2i:
	var both: Array[Vector2i] = exclude.duplicate()
	both.append_array(avoid)
	for stage in [1, 2, 3]:
		var cells: Array[Vector2i] = _stage_cells(board, stage, both, start, carried != "")
		if cells.is_empty():
			cells = _stage_cells(board, stage, exclude, start, carried != "")
		if not cells.is_empty():
			if carried != "" and stage < 3:
				var winner: Vector2i = _best_blast_value(board, cells, start, carried)
				if board.debug_trace:
					_write_trace(board, start, carried, stage, cells, winner)
				return winner
			return _closest(cells, start)
	# 4. No obstacle left: a seeded random piece.
	var pieces: Array[Vector2i] = _piece_cells(board, both)
	if pieces.is_empty():
		pieces = _piece_cells(board, exclude)
	if pieces.is_empty():
		return Vector2i(-1, -1)
	return pieces[board.rng.randi_range(0, pieces.size() - 1)]


## The candidate cells of one stage: 1 = an unfreed fragment, 2 = the goal(s) with the fewest hits left,
## 3 = no goal left: any remaining obstacle or uncovered dew target (owner decisions OQ-38, OQ-59 (c)).
## `one_goal`: a carried special keeps one goal when goals tie on hits left: the one holding the nearest cell (OQ-182).
static func _stage_cells(board: BoardModel, stage: int, exclude: Array[Vector2i], start: Vector2i = Vector2i.ZERO, one_goal: bool = false) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if stage == 1:
		if board.goals.has("fragment"):
			out = _goal_cells(board, "fragment", exclude)
	elif stage == 2:
		var best_hits: int = -1
		for g in board.goals:
			var goal: String = String(g)
			if goal == "fragment":
				continue
			var cells: Array[Vector2i] = _goal_cells(board, goal, exclude)
			if cells.is_empty():
				continue
			var hits: int = _hits_left(board, goal)
			if best_hits < 0 or hits < best_hits:
				best_hits = hits
				out = cells
			elif hits == best_hits:
				if not one_goal:
					out.append_array(cells)
				elif _closest_is_nearer(cells, out, start):
					out = cells
	else:
		for y in range(board.height):
			for x in range(board.width):
				var c: Vector2i = Vector2i(x, y)
				if exclude.has(c):
					continue
				var hittable_underlay: bool = board.underlay_hp(x, y) > 0 and not board.has_dew(x, y)
				var content: BoardContent = board.get_content(x, y)
				var live_content: bool = content != null and not content.lit
				if board.overlay_hp(x, y) > 0 or live_content or hittable_underlay \
						or board.is_uncovered_dew_target(x, y):
					out.append(c)
	return out


static func _piece_cells(board: BoardModel, exclude: Array[Vector2i]) -> Array[Vector2i]:
	var pieces: Array[Vector2i] = []
	for y in range(board.height):
		for x in range(board.width):
			var c: Vector2i = Vector2i(x, y)
			var kind: String = board.get_kind(x, y)
			if kind != "" and kind != "drop" and not exclude.has(c):
				pieces.append(c)
	return pieces


## Cells still holding something of this goal: uncovered target cells for dew ("OB04"), a cocoon
## with a fragment or a fragment drop item for "fragment", a drop item for "OB11", else obstacles with that id.
static func _goal_cells(board: BoardModel, goal: String, exclude: Array[Vector2i]) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for y in range(board.height):
		for x in range(board.width):
			var c: Vector2i = Vector2i(x, y)
			if exclude.has(c) or not board.is_playable(x, y):
				continue
			var content: BoardContent = board.get_content(x, y)
			var hit: bool = false
			if goal == "OB04":
				hit = board.is_uncovered_dew_target(x, y)
			elif goal == "fragment":
				hit = (content != null and content.fragment) or board.get_drop_item(x, y) == "fragment"
			elif board.get_drop_item(x, y) == goal:
				hit = true
			elif content != null and content.id == goal and not content.lit:
				hit = true
			elif board.overlay_id(x, y) == goal or board.underlay_id(x, y) == goal:
				hit = true
			if hit:
				out.append(c)
	return out


## Hits left for a goal (owner decision OQ-34): dew = uncovered target cells; lantern shrine =
## pieces still needed; paper-screen lantern = screen hp + 1 each; drop items = items still on the board; others = the sum of hp of its
## obstacles (each multi-cell obstacle once).
static func _hits_left(board: BoardModel, goal: String) -> int:
	if goal == "OB04":
		return board.dew_targets_left()
	var total: int = 0
	for content in board.all_contents():
		if content.id == goal:
			if goal == "OB05":
				total += LanternShrine.pieces_needed(content)
			elif goal == "OB08":
				total += content.hp + 1   # IR-49: screen hits left + 1 to light it (an open lantern still counts 1)
			else:
				total += content.hp
	for y in range(board.height):
		for x in range(board.width):
			if board.overlay_id(x, y) == goal:
				total += board.overlay_hp(x, y)
			if board.underlay_id(x, y) == goal:
				total += board.underlay_hp(x, y)
			if board.get_drop_item(x, y) == goal:
				total += 1
	return total


## True when the closest cell of `a` beats the closest cell of `b` (nearer, then top-most, then left-most).
static func _closest_is_nearer(a: Array[Vector2i], b: Array[Vector2i], start: Vector2i) -> bool:
	var pair: Array[Vector2i] = [_closest(a, start), _closest(b, start)]
	return _closest(pair, start) == pair[0] and pair[0] != pair[1]


## The cell with the highest blast value; ties go to the closest, then top-most, then left-most (IR-49).
static func _best_blast_value(board: BoardModel, cells: Array[Vector2i], start: Vector2i, carried: String) -> Vector2i:
	var best_value: int = -1
	var best_cells: Array[Vector2i] = []
	for c in cells:
		var v: int = CraneBlastValue.value(board, c, carried)
		if v > best_value:
			best_value = v
			best_cells = [c] as Array[Vector2i]
		elif v == best_value:
			best_cells.append(c)
	return _closest(best_cells, start)


## Closest cell by straight-line distance (owner decision OQ-34), then top-most, then left-most.
static func _closest(cells: Array[Vector2i], start: Vector2i) -> Vector2i:
	var best: Vector2i = cells[0]
	var best_d: int = _distance_squared(best, start)
	for c in cells:
		var d: int = _distance_squared(c, start)
		if d < best_d or (d == best_d and (c.y < best.y or (c.y == best.y and c.x < best.x))):
			best = c
			best_d = d
	return best


## Squared straight-line distance: compares the same way as the real distance, with whole numbers.
static func _distance_squared(a: Vector2i, b: Vector2i) -> int:
	return (a.x - b.x) * (a.x - b.x) + (a.y - b.y) * (a.y - b.y)


## IR-115 (debug only): writes one record into board.crane_trace saying how a carrying Crane picked its landing cell.
## It only READS the decision (no random draw, no board change). `candidates` hold the Manhattan distance the owner
## reads, plus `distance_sq`, the squared straight-line distance the real tie-break uses.
static func _write_trace(board: BoardModel, start: Vector2i, carried: String, stage: int, cells: Array[Vector2i], winner: Vector2i) -> void:
	var goal: String = "fragment"
	if stage == 2:
		goal = ""
		for g in board.goals:
			if String(g) != "fragment" and _goal_cells(board, String(g), [] as Array[Vector2i]).has(cells[0]):
				goal = String(g)
				break
	var candidates: Array[Dictionary] = []
	var best_value: int = -1
	for c in cells:
		var v: int = CraneBlastValue.value(board, c, carried)
		best_value = maxi(best_value, v)
		candidates.append({
			"cell": c, "value": v,
			"distance": absi(c.x - start.x) + absi(c.y - start.y), "distance_sq": _distance_squared(c, start),
		})
	# Which rule decided: the highest value, else the closest, else the top-most, else the left-most.
	var tied: Array[Dictionary] = candidates.filter(func(d: Dictionary) -> bool: return d.value == best_value)
	var tie_break: String = "most targets"
	if tied.size() > 1:
		var near: int = tied.map(func(d: Dictionary) -> int: return d.distance_sq).min()
		tied = tied.filter(func(d: Dictionary) -> bool: return d.distance_sq == near)
		tie_break = "closest"
		if tied.size() > 1:
			var top: int = tied.map(func(d: Dictionary) -> int: return d.cell.y).min()
			tied = tied.filter(func(d: Dictionary) -> bool: return d.cell.y == top)
			tie_break = "top-most" if tied.size() == 1 else "left-most"
	board.crane_trace.append({
		"from": start, "carried": carried, "goal": goal,
		"reason": "unfreed fragment first" if stage == 1 else "fewest hits left",
		"candidates": candidates, "winner": winner, "tie_break": tie_break,
	})
