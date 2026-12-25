# Test helper for the juice pass (IR-128 to IR-134): builds the same real boards as tools/timing/measure_moves.gd,
# plays the move with the real MatchResolver, builds the AnimationSteps plan, and offers small plan queries.
# Pure logic, no scene, no waiting. Check: used by tests/presentation/test_*_ir128 to _ir134.
extends RefCounted

const COLORS: Array[String] = ["R", "Y", "B", "G"]
const EPS: float = 0.0001


## A board like the timing tool's. id: plain, cascade, rocket, firecracker, crane, orb_rocket, orb_firecracker,
## orb_crane, orb_orb, crane_crane.
static func board_for(id: String, seed_value: int = 1) -> BoardModel:
	var board: BoardModel = BoardModel.new(9, 9, seed_value)
	board.auto_shuffle = false
	if id == "plain" or id == "cascade" or id == "invalid":
		board.palette = ["R", "Y", "B", "G", "P"]
		for y in range(9):
			for x in range(9):
				board.set_piece(x, y, "plain", "f%d_%d" % [x, y])
		if id == "invalid":
			return board
		for c in [Vector2i(2, 5), Vector2i(3, 5), Vector2i(4, 6)]:
			board.set_piece(c.x, c.y, "plain", "R")
		if id == "cascade":
			for c in [Vector2i(0, 5), Vector2i(1, 5), Vector2i(2, 4)]:
				board.set_piece(c.x, c.y, "plain", "Y")
		return board
	board.palette = COLORS.duplicate()
	for y in range(9):
		for x in range(9):
			board.set_piece(x, y, "plain", COLORS[(x + 2 * y) % 4])
	match id:
		"rocket":
			board.set_piece(4, 4, "rocket_row", "")
		"firecracker":
			board.set_piece(4, 4, "firecracker", "")
		"crane":
			board.set_piece(4, 4, "crane", "")
		"orb_rocket":
			board.set_piece(4, 4, "orb", "")
			board.set_piece(5, 4, "rocket_col", "")
		"orb_firecracker":
			board.set_piece(4, 4, "orb", "")
			board.set_piece(5, 4, "firecracker", "")
		"orb_crane":
			board.set_piece(4, 4, "orb", "")
			board.set_piece(5, 4, "crane", "")
		"orb_orb":
			board.set_piece(4, 4, "orb", "")
			board.set_piece(5, 4, "orb", "")
		"crane_crane":
			board.set_piece(4, 4, "crane", "")
			board.set_piece(5, 4, "crane", "")
	return board


## Plays the move of `id` on `board`. Returns {"events", "before", "board", "steps", "sig"}.
static func play(id: String, board: BoardModel) -> Dictionary:
	var before: Dictionary = BoardSnapshot.piece_grid(board)
	var events: Array[BoardEvent]
	match id:
		"plain", "cascade":
			events = MatchResolver.swap(board, Vector2i(4, 5), Vector2i(4, 6))
		"invalid":
			events = MatchResolver.swap(board, Vector2i(0, 0), Vector2i(1, 0))
		"rocket", "firecracker", "crane":
			events = MatchResolver.tap(board, Vector2i(4, 4))
		_:
			events = MatchResolver.swap(board, Vector2i(4, 4), Vector2i(5, 4))
	var sig_before: String = sig(events)
	var steps: Array[Dictionary] = AnimationSteps.build(events, before, board)
	return {"events": events, "before": before, "board": board, "steps": steps, "sig": sig_before, "sig_after_build": sig(events)}


static func run(id: String, seed_value: int = 1) -> Dictionary:
	return play(id, board_for(id, seed_value))


## A text fingerprint of an event list: type, cell, cells, color, kind, source and data of every event.
static func sig(events: Array) -> String:
	var parts: PackedStringArray = []
	for e in events:
		parts.append("%s|%s|%s|%s|%s|%s|%s" % [e.type, e.cell, e.cells, e.color, e.kind, e.source, var_to_str(e.data)])
	return "\n".join(parts)


## IR-128 to IR-134 are presentation only: the MatchResolver events of the same move on the same seeded board
## must be identical to a plain logic run, and building the plan must not change them.
static func assert_events_unchanged(t: GutTest, id: String, seed_value: int = 1) -> void:
	var logic_only_board: BoardModel = board_for(id, seed_value)
	var logic_only: Array[BoardEvent]
	match id:
		"plain", "cascade":
			logic_only = MatchResolver.swap(logic_only_board, Vector2i(4, 5), Vector2i(4, 6))
		"invalid":
			logic_only = MatchResolver.swap(logic_only_board, Vector2i(0, 0), Vector2i(1, 0))
		"rocket", "firecracker", "crane":
			logic_only = MatchResolver.tap(logic_only_board, Vector2i(4, 4))
		_:
			logic_only = MatchResolver.swap(logic_only_board, Vector2i(4, 4), Vector2i(5, 4))
	var r: Dictionary = run(id, seed_value)
	t.assert_eq(r.sig, sig(logic_only), "events equal a logic-only run (%s)" % id)
	t.assert_eq(r.sig_after_build, r.sig, "building the plan does not change the events (%s)" % id)
	t.assert_eq(BoardSnapshot.piece_grid(r.board), BoardSnapshot.piece_grid(logic_only_board), "same final board (%s)" % id)


static func of_type(steps: Array, type: String) -> Array:
	var out: Array = []
	for s in steps:
		if s.type == type:
			out.append(s)
	return out


## Indexes of the "fire" steps of this name.
static func fire_indexes(steps: Array, name: String) -> Array[int]:
	var out: Array[int] = []
	for i in range(steps.size()):
		if steps[i].type == "fire" and steps[i].name == name:
			out.append(i)
	return out


static func starts(steps: Array, indexes: Array[int]) -> Array[float]:
	var all: Array[float] = AnimationSteps.start_times(_typed(steps))
	var out: Array[float] = []
	for i in indexes:
		out.append(all[i])
	return out


static func _typed(steps: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for s in steps:
		out.append(s)
	return out


## The plan without the debris layer (IR-133: particles never count towards the move's length).
static func without_debris(steps: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for s in steps:
		if s.type == "debris":
			var empty: Dictionary = s.duplicate()   # kept in place so that "with" indexes stay right
			empty["duration"] = 0.0
			empty["lead"] = 0.0
			out.append(empty)
		else:
			out.append(s)
	return out


## Largest time between the start of one step in `indexes` and the start of the next one (sorted by start).
static func max_start_gap(steps: Array, indexes: Array[int]) -> float:
	var s: Array[float] = starts(steps, indexes)
	s.sort()
	var worst: float = 0.0
	for k in range(1, s.size()):
		worst = maxf(worst, s[k] - s[k - 1])
	return worst


## The longest stretch where no step with a duration is running (waits do not count as moving), like the timing tool.
static func longest_idle(steps: Array) -> float:
	var typed: Array[Dictionary] = without_debris(steps)
	var st: Array[float] = AnimationSteps.start_times(typed)
	var spans: Array[Vector2] = []
	var end_all: float = AnimationSteps.total_duration(typed)
	for i in range(typed.size()):
		var d: float = float(typed[i].get("duration", 0.0))
		if d > 0.0 and String(typed[i].type) != "wait":
			spans.append(Vector2(st[i], st[i] + d))
	spans.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	var worst: float = 0.0
	var covered: float = 0.0
	for s in spans:
		worst = maxf(worst, s.x - covered)
		covered = maxf(covered, s.y)
	return maxf(worst, end_all - covered)


static func total(steps: Array) -> float:
	return AnimationSteps.total_duration(without_debris(steps))
