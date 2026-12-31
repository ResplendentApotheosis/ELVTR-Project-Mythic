# Decides where a tutorial banner and its hero go (IR-369): banner on top when the demo item is low, at the bottom when it is high; hero on the opposite side.
# Pure and static: numbers in, a small dictionary out. Looks only.
# Check: run tests/greybox/test_tutorial_banner_place_ir369.gd in GUT (the "pure decision" tests).
class_name TutorialBannerLayout
extends RefCounted

const MIDDLE: float = 5.0          # row 5 counts as high, column 5 counts as right (OQ-395 b defaults)


## `demo_cells` are board cells (0-based); `extra_points` are view points (a must-tap booster button's centre), used only when there are no cells.
## Returns {"place": "top" | "bottom", "hero_side": "left" | "right", "mean_row": float (1-based from the top), "mean_col": float (1-based from the left)}.
## No demo item at all: bottom banner, hero on the left.
static func choose(board: Rect2, _rows: int, cols: int, demo_cells: Array[Vector2i], extra_points: Array[Vector2]) -> Dictionary:
	var sum_row: float = 0.0
	var sum_col: float = 0.0
	var count: int = 0
	if not demo_cells.is_empty():
		for c in demo_cells:
			sum_row += float(c.y + 1)
			sum_col += float(c.x + 1)
		count = demo_cells.size()
	else:
		var cell: float = board.size.x / float(maxi(cols, 1))
		for p in extra_points:
			sum_row += (p.y - board.position.y) / cell + 0.5
			sum_col += (p.x - board.position.x) / cell + 0.5
		count = extra_points.size()
	if count == 0:
		return {"place": "bottom", "hero_side": "left", "mean_row": NAN, "mean_col": NAN}
	var mean_row: float = sum_row / float(count)
	var mean_col: float = sum_col / float(count)
	return {
		"place": "top" if mean_row > MIDDLE else "bottom",
		"hero_side": "right" if mean_col < MIDDLE else "left",
		"mean_row": mean_row,
		"mean_col": mean_col,
	}
