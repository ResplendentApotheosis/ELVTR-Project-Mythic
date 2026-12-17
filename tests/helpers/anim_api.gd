# Test helper: calls static functions that may not exist yet through load(), so a missing function fails
# one test with a clear message instead of breaking the whole script. Used by the dew-animation tests.
# Check: used by tests/presentation/test_dew_*.gd.
extends RefCounted

const STEPS: String = "res://src/presentation/animation_steps.gd"
const SNAPSHOT: String = "res://src/presentation/board_snapshot.gd"


## True if the script at `path` has a function with this name (static or not).
static func has_fn(path: String, fn: String) -> bool:
	var script: Script = load(path) as Script
	if script == null:
		return false
	for m in script.get_script_method_list():
		if String(m.name) == fn:
			return true
	return false


## Calls the static function; the caller must check has_fn first.
static func call_fn(path: String, fn: String, args: Array) -> Variant:
	var script: Script = load(path) as Script
	return script.callv(fn, args)


## Dew cells of an obstacle snapshot: {cell: true} for every underlay entry that is OB04 with hp left.
static func dew_cells(obstacles: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for cell in obstacles.underlay:
		var u: Dictionary = obstacles.underlay[cell]
		if String(u.id) == "OB04" and int(u.hp) > 0:
			out[cell] = true
	return out


## Dew cells of a model: {cell: true}.
static func model_dew(board: BoardModel) -> Dictionary:
	var out: Dictionary = {}
	for y in range(board.height):
		for x in range(board.width):
			if board.is_playable(x, y) and board.has_dew(x, y):
				out[Vector2i(x, y)] = true
	return out
