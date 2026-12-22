# Tension look (IR-156): where the dragged piece is drawn (rubber band), and which specials glow because a lift now would bump them.
# Pure functions, no scenes. Check: tests/input/test_tension_ir156.gd
class_name TensionView
extends RefCounted

const MAX_OFFSET: float = 1.1   # cells


## How far (in cells) to draw the piece for a finger distance `d`: 1:1 up to 0.5, then half speed, capped at 1.1.
static func stretch_offset(d: float) -> float:
	var shown: float = d if d <= 0.5 else 0.5 + 0.5 * (d - 0.5)
	return minf(shown, MAX_OFFSET)


## The cells of the specials a lift now would bump; [] under 1.0, for a plain piece, a refused swap or two Jade Orbs.
## Reads the board only. The cells next to the landing cell are the same before and after the swap (except the start cell).
static func armed_cells(board: BoardModel, from: Vector2i, to: Vector2i, d: float) -> Array[Vector2i]:
	if d < DragRules.BUMP_FROM or not MatchResolver.can_swap(board, from, to):
		return [] as Array[Vector2i]
	if not board.is_special(from.x, from.y):
		return [] as Array[Vector2i]
	if board.get_kind(from.x, from.y) == "orb" and board.get_kind(to.x, to.y) == "orb":
		return [] as Array[Vector2i]
	return SpecialBump.pick(board, to, from)
