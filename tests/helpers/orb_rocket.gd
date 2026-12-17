# Test helper for Jade Orb + Rocket directions (IR-25, OQ-202 to OQ-204, 17 Dec 2026): the direction stub, the draw log and the
# shared 6-Rocket board of the spec. Hook the engineer must add: tests/API_CONTRACT.md section 32.
# Check: run tests/match_resolver/test_orb_rocket_directions_ir25.gd.
extends RefCounted

const BB := preload("res://tests/helpers/board_builder.gd")

const ROW: String = "rocket_row"
const COL: String = "rocket_col"

## The IR-25 board: R (the most common colour) only at these six cells, in the spec's reading order (lowest first, then left-most).
const SIX_CELLS: Array = [[0, 8], [2, 7], [6, 5], [7, 5], [1, 2], [5, 2]]
const SIX_STUB: Array = [ROW, COL, COL, ROW, ROW, COL]


## True when the board has the hook (BoardModel.stub_rocket_directions, section 32). Set through set()/get() so a missing field
## makes the test fail, not the script.
static func has_hook(board: BoardModel) -> bool:
	return "stub_rocket_directions" in board and "rocket_direction_draws" in board


## Queue the directions the next Orb + Rocket draws will return, front first. Returns false if the hook is missing.
static func stub(board: BoardModel, dirs: Array) -> bool:
	if not has_hook(board):
		return false
	board.set("stub_rocket_directions", dirs.duplicate())
	return true


## `n` copies of one direction (enough entries for any swap in the test).
static func all_of(kind: String, n: int = 60) -> Array:
	var out: Array = []
	for i in range(n):
		out.append(kind)
	return out


## Every direction drawn by Orb + Rocket so far (stubbed or random), in draw order. [] if the hook is missing.
static func draws(board: BoardModel) -> Array:
	if not has_hook(board):
		return []
	return board.get("rocket_direction_draws")


## `rocket_fire` kinds in event order.
static func fire_kinds(events: Array) -> Array:
	var out: Array = []
	for e in events:
		if e.type == "rocket_fire":
			out.append(e.kind)
	return out


## `rocket_fire` origin cells in event order.
static func fire_cells(events: Array) -> Array:
	var out: Array = []
	for e in events:
		if e.type == "rocket_fire":
			out.append(e.cell)
	return out


## The directions the swap's `combo` event reports (data.directions), in draw order; [] if absent.
static func combo_directions(events: Array) -> Array:
	for e in events:
		if e.type == "combo":
			return e.data.get("directions", [])
	return []


## 9x9 board of unique fillers, Jade Orb at (4,4), a Rocket of `swapped_kind` at (4,5), and R only on `cells` (x, y pairs).
## Refill colours are spread so no match forms. Swap (4,5) -> (4,4).
static func board_with_r(cells: Array, swapped_kind: String = COL, seed_value: int = 1) -> BoardModel:
	var board: BoardModel = BB.blank(9, 9, seed_value)
	board.palette = BB.spread_palette()
	board.moves = 10
	BB.put(board, "R", cells)
	BB.put(board, "O", [[4, 4]])
	BB.put(board, "z|" if swapped_kind == COL else "z-", [[4, 5]])
	return board
