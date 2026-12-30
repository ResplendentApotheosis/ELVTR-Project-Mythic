# GUT tests for the owner's recording cases A (level 2, Firecracker blast then bare lower rows), B (level 5, Crane then a big refill with gaps) and C (level 15, a Rocket along the bottom row,
# then one cell at col 3, row 7 beside a lantern stays bare for 4 s or more: it looks like an unfillable cell). The owner's seed is unknown, so each case searches the bot's moves of seeds 1..SEEDS
# for moves with the described features and asserts IR-367 (picture-based bare rule, held pictures counted: no cell bare 0.50 s or more, none over 2 frames at 1/60 s) on EVERY move of that kind.
# Case C also counts the dead cells (playable, empty at the end of a move, no obstacle on them) on all moves of level 15, and asserts that each cell that BECOMES dead in a move is drawn as held floor.
# No matching move = PENDING with the search range. Check: run with -gselect=test_owner_cases_ir350b (a few minutes).
extends GutTest

const PB := preload("res://tests/helpers/picture_bare.gd")
const SEEDS: int = 12
const SEEDS_15: int = 30   # level 15 is searched wider: the owner's move is rare
const MAX_MOVES: int = 40
const FRAME: float = 1.0 / 60.0


func _moves(level: int, seeds: int = SEEDS) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for sd in range(1, seeds + 1):
		for m in PB.replay(level, sd, MAX_MOVES):
			if not bool(m.win):
				out.append(m)
	return out


func _fires(m: Dictionary, name: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for s in (m.steps as Array):
		if String(s.type) == "fire" and String(s.get("name", "")) == name:
			out.append(s)
	return out


func _spawn_pieces(m: Dictionary) -> int:
	var n: int = 0
	for s in (m.steps as Array):
		if String(s.type) == "spawn":
			n += (s.pieces as Array).size()
	return n


## IR-367 on one move; prints the longest bare run. Returns the bare seconds.
func _check(m: Dictionary, label: String) -> float:
	var r: Dictionary = PB.of_move(m)
	var bad: Array[String] = []
	for run in PB.failing_runs(r):
		bad.append("%s bare %d frames (%.2f s) from %.2f s why=%s" % [str(run.cell), int(run.frames), float(run.len), float(run.from), run.why])
	assert_eq(bad.size(), 0, "%s %s: IR-367 breaches: %s" % [label, PB.tag(m), "; ".join(bad.slice(0, 4))])
	return float(r.worst)


func _run_case(label: String, level: int, matched: Array[Dictionary], searched: String) -> Dictionary:
	if matched.is_empty():
		pending("%s PENDING: no matching move in %s (the bot never makes the described move)" % [label, searched])
		return {"n": 0, "worst": 0.0}
	var worst: float = 0.0
	var where: String = ""
	var moves: Array[String] = []
	for m in matched:
		var w: float = _check(m, label)
		moves.append("s%d/m%d" % [int(m.seed), int(m.move)])
		if w > worst:
			worst = w
			where = PB.tag(m)
	print("IR350b %s: %d matching moves in %s; longest bare %.2f s (%s); moves: %s" % [label, matched.size(), searched, worst, where, ", ".join(moves.slice(0, 12))])
	return {"n": matched.size(), "worst": worst}


func test_IR350b_R06_level_2_firecracker_blast_then_bare_lower_rows() -> void:
	var all: Array[Dictionary] = _moves(2)
	var lower: Array[Dictionary] = []
	var exact: Array[Dictionary] = []
	for m in all:
		var bl: Array[Dictionary] = _fires(m, "blast")
		if bl.is_empty():
			continue
		for b in bl:
			if (b.cell as Vector2i).y >= 4:
				lower.append(m)
				break
		if int(m.move) == 26 - 6:
			exact.append(m)
	print("IR350b R06: blast moves with the blast in row 4 or lower: %d; moves numbered 20 with a blast: %d (of %d level-2 moves, seeds 1..%d)" % [lower.size(), exact.size(), all.size(), SEEDS])
	_run_case("R06", 2, lower, "level 2 seeds 1..%d, %d moves each" % [SEEDS, MAX_MOVES])


func test_IR350b_R07_level_5_crane_then_a_big_refill_with_gaps() -> void:
	var big: Array[Dictionary] = []
	for m in _moves(5):
		if not _fires(m, "crane_takeoff").is_empty() and _spawn_pieces(m) >= 5:
			big.append(m)
	_run_case("R07", 5, big, "level 5 seeds 1..%d, %d moves each (a Crane take-off and a refill of 5 or more spawned pieces)" % [SEEDS, MAX_MOVES])


func _lantern_near_bottom(board: BoardModel) -> bool:
	for y in range(maxi(board.height - 4, 0), board.height):
		for x in range(board.width):
			if board.content_id(x, y) == "OB08" or board.overlay_id(x, y) == "OB08" or board.underlay_id(x, y) == "OB08":
				return true
	return false


## Playable cells with nothing on them and no obstacle (the logic leaves them empty).
func _dead_cells(board: BoardModel) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for y in range(board.height):
		for x in range(board.width):
			if board.is_playable(x, y) and board.get_kind(x, y) == "" and board.get_content(x, y) == null and board.overlay_id(x, y) == "" and board.underlay_id(x, y) == "":
				out.append(Vector2i(x, y))
	return out


func _floors_ever(m: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	var total: float = AnimationSteps.total_duration(m.steps)
	var t: float = 0.0
	while t <= total + 0.2:
		for h in PB.held_at(m.steps, t, m.before):
			if String(h.kind) == "floor":
				out[h.cell] = true
		t += 0.1
	return out


## Seconds the cell is undrawn (no live and no held picture) counted back from the end of the plan.
func _bare_tail(m: Dictionary, c: Vector2i) -> float:
	var total: float = AnimationSteps.total_duration(m.steps)
	var i: int = int(ceil(total / FRAME))
	var n: int = 0
	while i >= 0:
		if (PB.drawn_at(m.steps, float(i) * FRAME, m.before).all as Dictionary).has(c):
			break
		n += 1
		i -= 1
	return float(n) * FRAME


func test_IR350b_R08_level_15_rocket_on_the_bottom_row_and_dead_cells() -> void:
	var all: Array[Dictionary] = _moves(15, SEEDS_15)
	var matched: Array[Dictionary] = []
	var exact: Array[String] = []
	for m in all:
		for f in _fires(m, "rocket_fire"):
			if String(f.get("direction", "")) == "row" and (f.cell as Vector2i).y == 8 and _lantern_near_bottom(m.after_board):
				matched.append(m)
				if int(m.move) == 28 - 20:
					exact.append(PB.tag(m))
				break
	var row8_any: int = 0
	var lantern_moves: int = 0
	for m in all:
		for f in _fires(m, "rocket_fire"):
			if String(f.get("direction", "")) == "row" and (f.cell as Vector2i).y == 8:
				row8_any += 1
				break
		if _lantern_near_bottom(m.after_board):
			lantern_moves += 1
	print("IR350b R08: %d of %d moves fire a row Rocket on row 8 (any lantern state); %d moves end with a lantern in rows 5..8" % [row8_any, all.size(), lantern_moves])
	print("IR350b R08: bottom-row Rocket moves with a lantern in the bottom 4 rows: %d; of those numbered 8: %s" % [matched.size(), exact])
	var res: Dictionary = _run_case("R08", 15, matched, "level 15 seeds 1..%d, %d moves each (a row Rocket firing on row 8, a lantern OB08 in rows 5..8)" % [SEEDS_15, MAX_MOVES])
	# Dead cells at the end of every move of level 15 (the owner's col 3, row 7 beside the lanterns at (3,6) and the lantern file's (3,7)).
	var dead_moves: int = 0
	var dead_total: int = 0
	var worst_count: int = 0
	var cells_seen: Dictionary = {}
	var new_dead: int = 0
	var no_floor: Array[String] = []
	var tails: Array[float] = []
	var dead_bare: Array[String] = []
	for m in all:
		var dead: Array[Vector2i] = _dead_cells(m.after_board)
		if dead.is_empty():
			continue
		dead_moves += 1
		dead_total += dead.size()
		worst_count = maxi(worst_count, dead.size())
		var pm: Dictionary = PB.of_move(m)
		var floors: Dictionary = _floors_ever(m)
		var touched: Dictionary = {}
		for s in (m.steps as Array):
			if ["hit", "obstacle_cleared", "light_up"].has(String(s.type)):
				if s.get("cell", null) is Vector2i:
					touched[s.cell] = true
				for c in s.get("cells", []):
					touched[c] = true
		for c in dead:
			cells_seen[c] = int(cells_seen.get(c, 0)) + 1
			if PB.bare_of(pm, c) > 0.0:
				dead_bare.append("%s %s bare %.2f s" % [PB.tag(m), str(c), PB.bare_of(pm, c)])
			if m.before.has(c) or touched.has(c):
				new_dead += 1
				tails.append(_bare_tail(m, c))
				if not floors.has(c):
					no_floor.append("%s %s (lantern neighbour above: %s)" % [PB.tag(m), str(c), str(Vector2i(c.x, c.y - 1))])
	print("IR350b R08 dead cells: %d of %d level-15 moves end with at least one dead cell (%d cell-moves, at most %d at once, %d newly dead); cells: %s" % [dead_moves, all.size(), dead_total, worst_count, new_dead, str(cells_seen)])
	tails.sort()
	print("IR350b R08 newly dead cells: undrawn from the last drawn frame to the plan end: max %.2f s, median %.2f s over %d cells (it then stays undrawn for the rest of the level)" % [tails.back() if not tails.is_empty() else 0.0, tails[tails.size() / 2] if not tails.is_empty() else 0.0, tails.size()])
	print("IR350b R08 owner cell (3,7) dead at the end of %d moves" % int(cells_seen.get(Vector2i(3, 7), 0)))
	if not no_floor.is_empty():
		print("IR350b R08 newly dead cells NOT drawn as held floor (%d): %s" % [no_floor.size(), no_floor.slice(0, 8)])
	assert_eq(dead_bare.size(), 0, "a dead cell is never bare: %s" % [dead_bare.slice(0, 5)])
	assert_eq(no_floor.size(), 0, "every cell that becomes dead in a move is drawn as held floor (dim tint): %s" % [no_floor.slice(0, 5)])
	if int(res.n) == 0 and dead_moves == 0:
		pending("R08: no dead cell and no matching Rocket move in seeds 1..%d (bot)" % SEEDS)
