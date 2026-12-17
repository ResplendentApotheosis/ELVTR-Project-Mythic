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
