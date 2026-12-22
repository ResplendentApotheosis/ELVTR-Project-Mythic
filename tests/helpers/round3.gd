# Test helper for the playtest rounds 3 and 4 (IR-139 to IR-154): builds a seeded board, plays one move with the real
# MatchResolver, builds the AnimationSteps plan, and compares the events with a logic-only run (presentation never changes them).
# Pure logic, no scene. Check: used by tests/presentation/test_*_ir139 to _ir154 (and tests/game, tests/greybox for IR-149, IR-150).
extends RefCounted

const JM := preload("res://tests/helpers/juice_moves.gd")
const BB := preload("res://tests/helpers/board_builder.gd")
const NA := preload("res://tests/helpers/new_api.gd")
const BumpApi := preload("res://tests/helpers/bump_api.gd")
const AS_PATH: String = "res://src/presentation/animation_steps.gd"
const EPS: float = 0.0001


## A 9x9 blank board with a 12-colour refill palette; `tokens` maps a board token to cells: {"R": [[1, 2]], "O": [[4, 4]]}.
static func board(tokens: Dictionary = {}, w: int = 9, h: int = 9) -> BoardModel:
	var b: BoardModel = BB.blank(w, h)
	b.palette = BB.spread_palette()
	for tok in tokens:
		BB.put(b, String(tok), tokens[tok])
	return b


## A board builder that can be called again and again (each call returns a fresh equal board).
static func builder(tokens: Dictionary, w: int = 9, h: int = 9) -> Callable:
	return func() -> BoardModel: return board(tokens, w, h)


## `bump` null = the plain 3-argument call (the default, a soft swap); true or false = the flag is passed on purpose (IR-155 (7)).
static func swap_move(a: Vector2i, b: Vector2i, bump: Variant = null) -> Callable:
	if bump == null:
		return func(bd: BoardModel) -> Array[BoardEvent]: return MatchResolver.swap(bd, a, b)
	return func(bd: BoardModel) -> Array[BoardEvent]: return BumpApi.swap(bd, a, b, bool(bump))


static func tap_move(c: Vector2i) -> Callable:
	return func(bd: BoardModel) -> Array[BoardEvent]: return MatchResolver.tap(bd, c)


static func hoof_move(c: Vector2i) -> Callable:
	return func(bd: BoardModel) -> Array[BoardEvent]: return BoosterService.hoof_tap(bd, c)


## Plays `move` on a fresh board from `build` and builds the plan. {"events", "steps", "board", "sig", "sig_after", "before"}.
static func play(build: Callable, move: Callable) -> Dictionary:
	var bd: BoardModel = build.call()
	var before: Dictionary = BoardSnapshot.piece_grid(bd)
	var events: Array[BoardEvent] = move.call(bd)
	var sig_before: String = JM.sig(events)
	var steps: Array[Dictionary] = AnimationSteps.build(events, before, bd)
	return {"events": events, "steps": steps, "board": bd, "sig": sig_before, "sig_after": JM.sig(events), "before": before}


## Every IR of round 3 is presentation only: the events of the move equal a logic-only run, building the plan changes
## nothing, the finished board is the same, and the plan's last "sync" step carries that board.
static func check_events(t: GutTest, build: Callable, move: Callable, label: String) -> Dictionary:
	var logic_board: BoardModel = build.call()
	var logic_events: Array[BoardEvent] = move.call(logic_board)
	var r: Dictionary = play(build, move)
	t.assert_eq(r.sig, JM.sig(logic_events), "%s: the events equal a logic-only run" % label)
	t.assert_eq(r.sig_after, r.sig, "%s: building the plan does not change the events" % label)
	t.assert_eq(BoardSnapshot.piece_grid(r.board), BoardSnapshot.piece_grid(logic_board), "%s: same finished board" % label)
	var last: Dictionary = (r.steps as Array)[(r.steps as Array).size() - 1]
	t.assert_eq(last.type, "sync", "%s: the plan ends with the sync step" % label)
	t.assert_eq(last.get("grid", {}), BoardSnapshot.piece_grid(logic_board), "%s: the sync step carries the logic board" % label)
	return r


## Absolute start time of every step.
static func starts(steps: Array) -> Array[float]:
	return AnimationSteps.start_times(JM._typed(steps))


## Indexes of the steps of this type (and, when `name` is not "", this fire name).
static func idx(steps: Array, type: String, name: String = "") -> Array[int]:
	var out: Array[int] = []
	for i in range(steps.size()):
		if steps[i].type == type and (name == "" or steps[i].get("name", "") == name):
			out.append(i)
	return out


## Every cell that a "clear" event lists, as a sorted Array.
static func cleared(events: Array) -> Array:
	var seen: Dictionary = {}
	for e in events:
		if e.type == "clear":
			for c in e.cells:
				seen[c] = true
	var out: Array = seen.keys()
	out.sort()
	return out


static func cells_of(events: Array, type: String) -> Array:
	var out: Array = []
	for e in events:
		if e.type == type:
			out.append_array(e.cells)
			if e.cells.is_empty() and e.cell != Vector2i(-1, -1):
				out.append(e.cell)
	return out


## All projectiles of a plan as [{"p": Dictionary, "step": int, "at": float (absolute launch), "end": float (absolute landing)}].
static func projectiles(steps: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var st: Array[float] = starts(steps)
	for i in range(steps.size()):
		for p in (steps[i] as Dictionary).get("projectiles", []):
			var pd: Dictionary = p
			out.append({"p": pd, "step": i, "at": st[i] + float(pd.get("start", 0.0)), "end": st[i] + float(pd.get("start", 0.0)) + float(pd.get("duration", 0.0))})
	return out


static func of_type(events: Array, type: String) -> Array:
	return JM.of_type(events, type)


static func set_of(cells: Array) -> Dictionary:
	var out: Dictionary = {}
	for c in cells:
		out[c] = true
	return out


## Distance of point `p` from the straight line through `a` and `b` (cell units).
static func off_line(p: Vector2, a: Vector2, b: Vector2) -> float:
	var d: Vector2 = b - a
	if d.length() < EPS:
		return p.distance_to(a)
	return absf(d.cross(p - a)) / d.length()


## The step list without the steps of these types (a typed copy; the other steps keep their order).
static func without_types(steps: Array, types: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for s in steps:
		if not types.has(String((s as Dictionary).type)):
			out.append(s)
	return out


## True when AnimationSteps has the function `fn`; otherwise fails the test ONCE with a clear message (use before a sampling loop).
static func need(t: GutTest, fn: String, path: String = AS_PATH) -> bool:
	if NA.has_fn(path, fn):
		return true
	t.fail_test("missing API: %s.%s (tests/API_CONTRACT.md section 42)" % [path, fn])
	return false
