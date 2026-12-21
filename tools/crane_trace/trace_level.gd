# Debug tool (IR-115): loads a level on a fresh board for seeds 1..20, puts a Crane next to a Rocket in the open top
# channel, swaps them, and prints how the Crane picked its landing cell. Prints Markdown. Does not run in the game.
# Usage: "$GODOT_BIN" --headless -s res://tools/crane_trace/trace_level.gd -- levels/level_023.json
extends SceneTree

const SEEDS: int = 20
const CRANE_CELL: Vector2i = Vector2i(4, 0)
const ROCKET_CELL: Vector2i = Vector2i(4, 1)


func _init() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var path: String = args[0] if not args.is_empty() else "levels/level_023.json"
	if not path.begins_with("res://"):
		path = "res://" + path
	print("# Crane + Rocket landing trace: %s\n" % path)
	print("Fresh board for each seed 1..%d. A Crane is put at %s and a Rocket at %s (odd seeds: column Rocket, even seeds: row Rocket), then the two are swapped. Nothing else is changed.\n" % [SEEDS, CRANE_CELL, ROCKET_CELL])
	var followed: int = 0
	var total: int = 0
	for seed_value in range(1, SEEDS + 1):
		var attempt: LevelAttempt = LevelLoader.load_file(path, {"seed": seed_value})
		if attempt == null:
			print("seed %d: the level did not load" % seed_value)
			continue
		var board: BoardModel = attempt.board
		board.debug_trace = true
		var rocket: String = "rocket_col" if seed_value % 2 == 1 else "rocket_row"
		board.set_piece(CRANE_CELL.x, CRANE_CELL.y, "crane", "")
		board.set_piece(ROCKET_CELL.x, ROCKET_CELL.y, rocket, "")
		var hits_left: String = _hits_left(board)
		var events: Array[BoardEvent] = MatchResolver.swap(board, ROCKET_CELL, CRANE_CELL)
		var landing: Vector2i = Vector2i(-1, -1)
		for e in events:
			if e.type == "crane_landing":
				landing = e.cell
		print("## Seed %d (%s)" % [seed_value, rocket])
		print("Goals, hits left: %s" % hits_left)
		if board.crane_trace.is_empty():
			print("No trace: the swap made no Crane flight carrying a Rocket.\n")
			continue
		var rec: Dictionary = board.crane_trace[0]
		print("Crane at %s, carries %s. Goal chosen: %s (%s)." % [rec.from, rec.carried, rec.goal, rec.reason])
		for c in rec.candidates:
			print("- candidate %s: value %d, distance %d%s" % [c.cell, c.value, c.distance, "  <- winner" if c.cell == rec.winner else ""])
		var ok: bool = _follows_row_168(rec) and landing == rec.winner
		total += 1
		followed += 1 if ok else 0
		print("Winner %s decided by \"%s\"; the Crane really landed on %s. Follows GDD row 168: %s\n" % [rec.winner, rec.tie_break, landing, "yes" if ok else "NO"])
	print("**Summary: %d of %d flights follow GDD row 168.**" % [followed, total])
	quit(0)


## GDD row 168, checked on its own: the winner has the highest value; among equal values the closest wins (squared
## straight-line distance, as the game does), then the top-most, then the left-most.
func _follows_row_168(rec: Dictionary) -> bool:
	var best: Dictionary = {}
	for c in rec.candidates:
		if best.is_empty() or _beats(c, best):
			best = c
	return best.cell == rec.winner


func _beats(a: Dictionary, b: Dictionary) -> bool:
	if a.value != b.value:
		return a.value > b.value
	if a.distance_sq != b.distance_sq:
		return a.distance_sq < b.distance_sq
	if a.cell.y != b.cell.y:
		return a.cell.y < b.cell.y
	return a.cell.x < b.cell.x


func _hits_left(board: BoardModel) -> String:
	var parts: Array[String] = []
	for g in board.goals:
		parts.append("%s %d" % [g, CraneTargeting._hits_left(board, String(g))])
	return ", ".join(parts)
