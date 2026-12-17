# OB04 healing dew (underlay): never damaged. A match that clears a piece on dew gives dew to every cell it
# clears; a special, combo or booster that clears a piece on dew gives dew to every cell it covers (IR-53, OQ-162).
# Check: tests/match_resolver/test_dew_and_locked_pieces.gd and tests/boosters/test_dew_boosters_ir53_ir36.gd.
extends ObstacleBehaviour


# EXPERIMENT dew option B (throwaway branch). A = false: any cleared dew cell makes a special give dew (GDD row 162).
# B = true: a special gives dew only if its own STARTING cell had dew before it started. Env ZF_DEW_START_ONLY
# ("1" or "0") overrides the constant; it is read once.
const DEW_FROM_SPECIAL_START_ONLY := false
static var _start_only_cache: int = -1   # -1 = not read yet, 0 = A, 1 = B


static func start_only() -> bool:
	if _start_only_cache < 0:
		var env: String = OS.get_environment("ZF_DEW_START_ONLY")
		if env == "1":
			_start_only_cache = 1
		elif env == "0":
			_start_only_cache = 0
		else:
			_start_only_cache = 1 if DEW_FROM_SPECIAL_START_ONLY else 0
	return _start_only_cache == 1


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
static func spread_by_match(board: BoardModel, match_cells: Array[Vector2i], events: Array[BoardEvent]) -> void:
	var any_dew: bool = false
	for c in match_cells:
		if board.has_dew(c.x, c.y):
			any_dew = true
			break
	if not any_dew:
		return
	for c in match_cells:
		_give_unless_goo(board, c, "match", events)


## Special / combo / booster clause (IR-53, GDD row 162, trial): if one of `cleared` (cells whose piece it
## cleared) had dew in `dew_before`, EVERY covered cell gets dew (goo that survived still blocks it).
static func spread_to_covered(board: BoardModel, cleared: Array[Vector2i], covered: Array[Vector2i], dew_before: Dictionary, events: Array[BoardEvent], start: Vector2i = Vector2i(-1, -1)) -> void:
	# EXPERIMENT dew option B: no dew unless the special's starting cell had dew before it started.
	if start_only() and start.x >= 0 and not dew_before.has(start):
		return
	var any_dew: bool = false
	for c in cleared:
		if dew_before.has(c):
			any_dew = true
			break
	if not any_dew:
		return
	for c in covered:
		_give_unless_goo(board, c, "special", events)


## Owner decision OQ-56 (chat 27 Nov 2026): goo blocks dew. A cell whose goo (or any other hittable
## underlay) is still there gets no dew this time.
static func _give_unless_goo(board: BoardModel, c: Vector2i, source: String, events: Array[BoardEvent]) -> void:
	if board.underlay_hp(c.x, c.y) > 0 and not board.has_dew(c.x, c.y):
		return
	give_and_report(board, c, source, events)


## The one place that gives dew AND reports it: a `dew_given` event only if the cell had no dew before
## and is playable (IR-53 report event). `source` is "match", "special" or "gourd". Presentation only.
static func give_and_report(board: BoardModel, c: Vector2i, source: String, events: Array[BoardEvent]) -> void:
	if board.has_dew(c.x, c.y):
		return
	board.give_dew(c.x, c.y)
	if not board.has_dew(c.x, c.y):
		return   # not a playable cell
	var given: BoardEvent = BoardEvent.new("dew_given")
	given.cell = c
	given.data = {"source": source}
	events.append(given)
