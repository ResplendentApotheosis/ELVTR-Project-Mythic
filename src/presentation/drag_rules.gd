# Drag rules (IR-155): how far the finger moved, in cells, decides the swap. Under 0.5 snap back, 0.5 to under 1.0 soft swap,
# 1.0 or more a swap that bumps. Pure maths, no scenes. Check: tests/input/test_drag_rules_ir155.gd
class_name DragRules
extends RefCounted

const SOFT_FROM: float = 0.5   # PROVISIONAL (OQ-244, OQ-247)
const BUMP_FROM: float = 1.0   # PROVISIONAL


## &"snap_back", &"soft" or &"bump" for a drag distance in cells.
static func classify(d: float) -> StringName:
	if d >= BUMP_FROM:
		return &"bump"
	if d >= SOFT_FROM:
		return &"soft"
	return &"snap_back"


## The larger-axis movement in cells (never negative, never clamped by the board).
static func distance(delta: Vector2, cell_size: float) -> float:
	if cell_size <= 0.0:
		return 0.0
	return maxf(absf(delta.x), absf(delta.y)) / cell_size


## What a lift-off at `delta` (finger now minus touch-down, pixels) means for the piece at `from`.
## {"action": "none" or "swap", "from", "to" (the neighbour on the longer axis, may be off the board), "d", "class", "bump"}
static func resolve(from: Vector2i, delta: Vector2, cell_size: float) -> Dictionary:
	var d: float = distance(delta, cell_size)
	var kind: StringName = classify(d)
	var to: Vector2i = from
	if absf(delta.x) >= absf(delta.y):
		to = from + Vector2i(1 if delta.x > 0.0 else -1, 0)
	else:
		to = from + Vector2i(0, 1 if delta.y > 0.0 else -1)
	if kind == &"snap_back":   # the "to" is still the neighbour: the view stretches the piece toward it while the finger is down
		return {"action": "none", "from": from, "to": to, "d": d, "class": kind, "bump": false}
	return {"action": "swap", "from": from, "to": to, "d": d, "class": kind, "bump": kind == &"bump"}
