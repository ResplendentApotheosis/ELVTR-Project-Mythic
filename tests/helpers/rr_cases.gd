# Helper for IR-371 and IR-372 (31 Dec 2026): builds Rocket + Rocket swap cases on a plain 9x9 board and on level 36 (the board with the 3x3 void block at x 3..5, y 3..5), seeded,
# plays the swap with the real MatchResolver and builds the plan with AnimationSteps (as tools/timing/level36_rr.gd does). Pure logic, no scene.
# Check: used by tests/presentation/test_rocket_rocket_ir371.gd and test_void_pictures_ir372.gd.
extends RefCounted

const BB := preload("res://tests/helpers/board_builder.gd")
const FRAME: float = 1.0 / 60.0
const LEVEL36: String = "res://levels/level_036.json"
## The ten swap pairs of tools/timing/level36_rr.gd (the Rocket from the first cell is swapped into the second; the second is the swap's target).
const PAIRS: Array = [
	[Vector2i(1, 1), Vector2i(2, 1)], [Vector2i(2, 2), Vector2i(3, 2)], [Vector2i(2, 4), Vector2i(2, 3)], [Vector2i(3, 2), Vector2i(3, 1)], [Vector2i(4, 2), Vector2i(5, 2)],
	[Vector2i(2, 3), Vector2i(2, 4)], [Vector2i(4, 6), Vector2i(5, 6)], [Vector2i(1, 4), Vector2i(2, 4)], [Vector2i(0, 0), Vector2i(1, 0)], [Vector2i(6, 3), Vector2i(6, 4)],
]


static func _play(b: BoardModel, a: Vector2i, t: Vector2i) -> Dictionary:
	b.auto_shuffle = false
	var before: Dictionary = BoardSnapshot.piece_grid(b)
	var ev: Array[BoardEvent] = MatchResolver.swap(b, a, t)
	var steps: Array[Dictionary] = AnimationSteps.build(ev, before, b)
	return {"board": b, "before": before, "events": ev, "steps": steps, "a": a, "t": t}


## Level 36 with Rockets (row, then column) on both cells of `pair`, swapped. {} when a cell of the pair is not playable on the board.
static func level36_rr(seed_value: int, pair: Array) -> Dictionary:
	var att: LevelAttempt = LevelLoader.load_file(LEVEL36, {"seed": seed_value})
	var b: BoardModel = att.board
	var a: Vector2i = pair[0]
	var t: Vector2i = pair[1]
	if not b.is_playable(a.x, a.y) or not b.is_playable(t.x, t.y):
		return {}
	b.auto_shuffle = false
	b.set_piece(a.x, a.y, "rocket_row", "R")
	b.set_piece(t.x, t.y, "rocket_col", "B")
	return _play(b, a, t)


## An ORDINARY swap on level 36 (no specials): the swaps the board accepts (MatchResolver.can_swap) are listed in reading order and the (k * 5 + seed) mod count one is played. {} when none is accepted.
static func level36_plain(seed_value: int, k: int) -> Dictionary:
	var att: LevelAttempt = LevelLoader.load_file(LEVEL36, {"seed": seed_value})
	var b: BoardModel = att.board
	b.auto_shuffle = false
	var options: Array = []
	for y in range(b.height):
		for x in range(b.width):
			for d in [Vector2i(1, 0), Vector2i(0, 1)]:
				var o: Vector2i = Vector2i(x, y) + d
				if o.x < b.width and o.y < b.height and b.is_playable(x, y) and b.is_playable(o.x, o.y) and MatchResolver.can_swap(b, Vector2i(x, y), o):
					options.append([Vector2i(x, y), o])
	if options.is_empty():
		return {}
	var pick: Array = options[(k * 5 + seed_value) % options.size()]
	return _play(b, pick[0], pick[1])


## A plain 9x9 board, a Rocket (row) on `a`, a Rocket (column) on `t`, seeded refills, `a` swapped into `t`.
static func plain_rr(seed_value: int, a: Vector2i, t: Vector2i) -> Dictionary:
	var b: BoardModel = BB.blank(9, 9, seed_value)
	b.palette = BB.spread_palette()
	BB.put(b, "R-", [[a.x, a.y]])
	BB.put(b, "Y|", [[t.x, t.y]])
	return _play(b, a, t)


## Every non-playable cell of the board (void cells).
static func voids(b: BoardModel) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for y in range(b.height):
		for x in range(b.width):
			if not b.is_playable(x, y):
				out.append(Vector2i(x, y))
	return out
