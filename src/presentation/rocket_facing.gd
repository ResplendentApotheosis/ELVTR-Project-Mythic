# Which way a Rocket icon points (IR-106): column Rockets point down in the top half and up in the bottom half,
# row Rockets point right in the left half and left in the right half. Looks only; never changes any rule.
# Check: run tests/presentation/test_rocket_facing_ir106.gd in GUT.
class_name RocketFacing
extends RefCounted


## "down"/"up" for "rocket_col", "right"/"left" for "rocket_row", "" for any other kind. Middle line: down / right.
static func facing(kind: String, cell: Vector2i, width: int, height: int) -> String:
	if kind == "rocket_col":
		return "up" if 2 * cell.y > height - 1 else "down"
	if kind == "rocket_row":
		return "left" if 2 * cell.x > width - 1 else "right"
	return ""


## What the icon should show: while the piece moves (resting_cell is null) it keeps current_shown; once it rests on a
## cell it turns to that cell's facing (IR-106: a Rocket turns only when it lands).
static func shown_facing(kind: String, current_shown: String, resting_cell: Variant, width: int, height: int) -> String:
	if resting_cell == null:
		return current_shown
	return facing(kind, resting_cell as Vector2i, width, height)
