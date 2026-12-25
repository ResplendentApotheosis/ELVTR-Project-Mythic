# Test helper for the picture rules of round 7 (IR-162, IR-163, IR-164): asks PictureTimeline (src/presentation/picture_timeline.gd, NEW,
# written by godot-engineer) what the plan shows on every cell at a given time, and builds the plans the tests sample.
# A missing function fails ONE test with a clear message. Pure logic, no scenes. Contract: tests/API_CONTRACT.md section 46.
# Check: used by tests/presentation/test_finale_pictures_ir162.gd, test_crane_carry_ir163.gd, test_no_stale_pictures_ir164.gd.
extends RefCounted

const NA := preload("res://tests/helpers/new_api.gd")
const R3 := preload("res://tests/helpers/round3.gd")
const JM := preload("res://tests/helpers/juice_moves.gd")
const PATH: String = "res://src/presentation/picture_timeline.gd"
const FRAME: float = 1.0 / 60.0
const NO_CELL: Vector2i = Vector2i(-1, -1)


## True when PictureTimeline has `fn`; otherwise fails the test ONCE and returns false (call before a sampling loop).
static func need(t: GutTest, fn: String) -> bool:
	if NA.has_fn(PATH, fn):
		return true
	t.fail_test("missing API: PictureTimeline.%s (tests/API_CONTRACT.md section 46)" % fn)
	return false


## Board pictures standing on `cell` at plan time t: Array of {"kind", "color", "item", "scale", "z"} (a picture that is only a moving copy is not listed).
static func pictures_at(steps: Array, cell: Vector2i, t: float, before: Dictionary) -> Array:
	return NA.script(PATH).call("pictures_at", steps, cell, t, before)


## Every standing picture at time t: {cell: Array of the same dictionaries}. Cells with no picture are absent.
static func board_at(steps: Array, t: float, before: Dictionary) -> Dictionary:
	return NA.script(PATH).call("board_at", steps, t, before)


## Moving copies at time t (a falling piece, a flying Crane, a carried special, a travelling mark): Array of {"kind", "color", "item", "id"}.
static func moving_at(steps: Array, t: float, before: Dictionary) -> Array:
	return NA.script(PATH).call("moving_at", steps, t, before)


## What the logic says the board shows at time t, in the same shape as board_at.
static func expected_board_at(events: Array, t: float, steps: Array, before: Dictionary) -> Dictionary:
	return NA.script(PATH).call("expected_board_at", events, t, steps, before)


## The pictures after Skip (IR-154): the same shape as board_at.
static func board_after_skip(steps: Array, before: Dictionary) -> Dictionary:
	return NA.script(PATH).call("board_after_skip", steps, before)


## Number of pictures (standing + moving) whose kind is `kind` at time t.
static func count_kind(steps: Array, kind: String, t: float, before: Dictionary) -> int:
	var n: int = 0
	var board: Dictionary = board_at(steps, t, before)
	for c in board:
		for p in board[c]:
			if String(p.kind) == kind:
				n += 1
	for p in moving_at(steps, t, before):
		if String(p.kind) == kind:
			n += 1
	return n


## Sorted "kind:color" strings of a cell's pictures, for comparing.
static func keys(pictures: Array) -> Array:
	var out: Array = []
	for p in pictures:
		out.append("%s:%s" % [p.get("kind", ""), p.get("color", "")])
	out.sort()
	return out


## "cell -> sorted keys" of a board_at result, for comparing two of them.
static func flatten(board: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for c in board:
		var k: Array = keys(board[c])
		if not k.is_empty():
			out[c] = k
	return out


## The logic board as the same shape (kind:color per cell that holds something).
static func logic_flat(board: BoardModel) -> Dictionary:
	var out: Dictionary = {}
	var grid: Dictionary = BoardSnapshot.piece_grid(board)
	for c in grid:
		out[c] = ["%s:%s" % [grid[c].kind, grid[c].color]]
	return out


## The first differing cell of two flattened boards as text, or "" when equal.
static func first_diff(a: Dictionary, b: Dictionary) -> String:
	var cells: Dictionary = {}
	for c in a:
		cells[c] = true
	for c in b:
		cells[c] = true
	var sorted: Array = cells.keys()
	sorted.sort()
	for c in sorted:
		if a.get(c, []) != b.get(c, []):
			return "cell %s: %s vs %s" % [c, a.get(c, []), b.get(c, [])]
	return ""


## Plays a finale on the board from `build` and builds the retimed plan. {"events", "steps", "board", "before"}.
static func finale_plan(build: Callable, directions: Array = [], cells: Array = [], lines: Array = []) -> Dictionary:
	var board: BoardModel = build.call()
	var before: Dictionary = BoardSnapshot.piece_grid(board)
	var script: GDScript = load("res://src/match/match_resolver.gd")
	var events: Array[BoardEvent] = []
	var arg_count: int = 3
	for m in script.get_script_method_list():
		if String(m.name) == "fire_finale":
			arg_count = (m.args as Array).size()
	var raw: Array
	if not lines.is_empty() and arg_count >= 4:
		raw = script.call("fire_finale", board, directions, cells, lines)
	elif not cells.is_empty():
		raw = script.call("fire_finale", board, directions, cells)
	else:
		raw = script.call("fire_finale", board, directions)
	for e in raw:
		events.append(e)
	var steps: Array[Dictionary] = AnimationSteps.build(events, before, board)
	var has_intro: bool = false
	for s in steps:
		if String(s.type) == "finale_intro":
			has_intro = true
	if not has_intro:
		AnimationSteps.retime_finale(steps)
	return {"events": events, "steps": steps, "board": board, "before": before}


## Index of the n-th step of this type (and fire name when given), or -1.
static func step_index(steps: Array, type: String, name: String = "", nth: int = 0) -> int:
	var seen: int = 0
	for i in range(steps.size()):
		if steps[i].type == type and (name == "" or steps[i].get("name", "") == name):
			if seen == nth:
				return i
			seen += 1
	return -1


## The plan's end for sampling: the end of the last step that is not debris.
static func plan_end(steps: Array) -> float:
	return AnimationSteps.still_time(JM._typed(steps))


## Crane + Firecracker (IR-91 board): Crane (2,6), Firecracker (2,7), bramble goal at (6,2); swap (2,7)->(2,6). The Firecracker ends on (2,6).
static func crane_firecracker() -> Dictionary:
	return R3.play(func() -> BoardModel:
		var b: BoardModel = R3.board({"RC": [[2, 6]], "YF": [[2, 7]]})
		b.add_content("OB02", 6, 2, 1)
		b.goals = ["OB02"]
		return b, R3.swap_move(Vector2i(2, 7), Vector2i(2, 6)))


## Crane + column Rocket (IR-93 board shape): same cells, a column Rocket instead of the Firecracker.
static func crane_rocket() -> Dictionary:
	return R3.play(func() -> BoardModel:
		var b: BoardModel = R3.board({"RC": [[2, 6]], "Y|": [[2, 7]]})
		b.add_content("OB02", 6, 2, 1)
		b.goals = ["OB02"]
		return b, R3.swap_move(Vector2i(2, 7), Vector2i(2, 6)))
