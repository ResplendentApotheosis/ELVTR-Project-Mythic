# OB04 healing dew (underlay): never damaged. A match that clears a piece on dew gives dew to every
# cell it clears; a special, combo or booster that clears a piece on dew spreads it ONE step (IR-53).
# Check: tests/match_resolver/test_dew_one_step.gd and test_dew_and_locked_pieces.gd (IR-53).
extends ObstacleBehaviour


func takes_hits() -> bool:
	return false


func takes_adjacent_match_hits() -> bool:
	return false


## The cells that have dew right now, as a set (Dictionary of Vector2i -> true). A special, combo or
## booster takes this once, just before its effect starts (IR-53, owner decision OQ-118 A).
static func snapshot(board: BoardModel) -> Dictionary:
	var out: Dictionary = {}
	for y in range(board.height):
		for x in range(board.width):
			if board.has_dew(x, y):
				out[Vector2i(x, y)] = true
	return out


## Match clause (IR-53): if any matched cell has dew, every matched cell gets dew.
## Call it after the hits: a cell whose goo survived gets no dew (owner decision OQ-56).
static func spread_by_match(board: BoardModel, match_cells: Array[Vector2i]) -> void:
	var any_dew: bool = false
	for c in match_cells:
		if board.has_dew(c.x, c.y):
			any_dew = true
			break
	if not any_dew:
		return
	for c in match_cells:
		_give_unless_goo(board, c)


## Special / combo / booster clause (IR-53, GDD rows 31, 46, 118, 120; trial): only if one of `cleared`
## (cells whose piece it cleared) had dew in `dew_before`, each `covered` cell that touches (up, down,
## left, right) a cell of `dew_before` gets dew. Dew given since `dew_before` never extends the ring.
static func spread_one_step(board: BoardModel, cleared: Array[Vector2i], covered: Array[Vector2i], dew_before: Dictionary) -> void:
	var any_dew: bool = false
	for c in cleared:
		if dew_before.has(c):
			any_dew = true
			break
	if not any_dew:
		return
	for c in covered:
		if dew_before.has(c) or _touches(c, dew_before):
			_give_unless_goo(board, c)


static func _touches(c: Vector2i, cells: Dictionary) -> bool:
	for n in [c + Vector2i.UP, c + Vector2i.DOWN, c + Vector2i.LEFT, c + Vector2i.RIGHT]:
		if cells.has(n):
			return true
	return false


## Owner decision OQ-56 (chat 27 Nov 2026): goo blocks dew. A cell whose goo (or any other hittable
## underlay) is still there gets no dew this time.
static func _give_unless_goo(board: BoardModel, c: Vector2i) -> void:
	if board.underlay_hp(c.x, c.y) > 0 and not board.has_dew(c.x, c.y):
		return
	board.give_dew(c.x, c.y)
