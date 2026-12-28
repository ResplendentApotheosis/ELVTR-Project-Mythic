# Test seams for IR-231 (a fall stage is one overlapping flow): hand-built `fall` events (one per gravity pass) run through AnimationSteps.build, and the stage numbers read from the plan.
# Check: run res://tests/presentation/test_fall_stage_ir231.gd.
extends RefCounted

const P := preload("res://tests/helpers/p2p4.gd")
const R3 := preload("res://tests/helpers/round3.gd")
const FRAME: float = 1.0 / 60.0
const EPS: float = 0.0005


## A plan for `passes` (Array of Array of {"from": Vector2i, "to": Vector2i}); `pieces` are the cells that hold a piece before the first pass. No clears: the passes are one stage.
static func plan(passes: Array, pieces: Array, trailing: Array[BoardEvent] = []) -> Dictionary:
	var board: BoardModel = BoardModel.new(9, 9, 1)
	board.auto_shuffle = false
	board.palette = ["R", "Y", "B", "G"]
	var before: Dictionary = {}
	for c in pieces:
		before[c] = {"kind": "plain", "color": "RYBG"[(c.x + c.y * 2) % 4], "item": ""}
	var final: Dictionary = before.duplicate()   # the logic board after the passes: every move takes its piece to its target
	for p in passes:
		var taken: Dictionary = {}
		for m in p:
			taken[m["to"]] = final.get(m["from"], {})
			final.erase(m["from"])
		for c in taken:
			final[c] = taken[c]
	for c in final:
		board.set_piece(c.x, c.y, "plain", String(final[c].color))
	var events: Array[BoardEvent] = []
	for p in passes:
		var e: BoardEvent = BoardEvent.new("fall")
		e.data = {"moves": (p as Array).duplicate(true)}
		events.append(e)
	events.append_array(trailing)
	var steps: Array[Dictionary] = AnimationSteps.build(events, before, board)
	return {"steps": steps, "events": events, "before": before, "board": board, "final": final}


## The staircase of the L6 clip: three one-piece passes `6,2>7,3`, `6,1>7,2`, `6,0>6,1` (Vector2i(x, y), x = COLUMN, y = ROW, as the timing probe prints them; (row, column) form (2,6)>(3,7), (1,6)>(2,7), (0,6)>(1,6); OQ-313 h).
static func staircase() -> Dictionary:
	var passes: Array = [
		[{"from": Vector2i(6, 2), "to": Vector2i(7, 3)}],
		[{"from": Vector2i(6, 1), "to": Vector2i(7, 2)}],
		[{"from": Vector2i(6, 0), "to": Vector2i(6, 1)}],
	]
	return plan(passes, [Vector2i(6, 2), Vector2i(6, 1), Vector2i(6, 0)])


## `n` one-piece passes along a serpentine of 9 cells per row: pass k moves the piece one step along the path, last piece first (n pieces, one hole at the end).
static func serpentine(n: int) -> Dictionary:
	var path: Array[Vector2i] = []
	for y in range(9):
		for i in range(9):
			path.append(Vector2i(i if y % 2 == 0 else 8 - i, y))
	var passes: Array = []
	var pieces: Array = []
	for k in range(n):
		pieces.append(path[k])
		passes.append([{"from": path[n - 1 - k], "to": path[n - k]}])
	return plan(passes, pieces)


## The pieces of every fall step of the plan with {"start", "land", "from", "to", "path", "what"}.
static func pieces(steps: Array) -> Array[Dictionary]:
	return P.falling_pieces(steps)


## First start to last landing of all fall pieces of the plan (the stage), or 0.0.
static func stage_length(steps: Array) -> float:
	var first: float = INF
	var last: float = -INF
	for pc in pieces(steps):
		if String(pc.what).begins_with("fall"):
			first = minf(first, float(pc.start))
			last = maxf(last, float(pc.land))
	return 0.0 if first == INF else last - first


## Number of squash cells in the plan (each cell of a `squash` step is one landing squash).
static func squashes(steps: Array) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for s in steps:
		if String(s.type) == "squash":
			for c in s.get("cells", []):
				out.append(c)
	return out


## The cells where a piece comes to rest: the `to` of a move that is not the `from` of a later move.
static func resting_cells(passes: Array) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for k in range(passes.size()):
		for m in passes[k]:
			var moves_again: bool = false
			for j in range(k + 1, passes.size()):
				for m2 in passes[j]:
					if m2["from"] == m["to"]:
						moves_again = true
			if not moves_again:
				out.append(m["to"])
	return out
