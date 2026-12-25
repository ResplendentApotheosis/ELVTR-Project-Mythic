# GUT tests for IR-157 (was IR-96; retired 22 Dec 2026) / GDD rows 137-144, owner playtest report: a Crane that is only made next to an existing Crane
# (or only has a match beside it) must NOT set that Crane off. Only a PULLED swap (bump flag true) of a special bumps; here no flag is passed, so none does.
# Coordinates are (x, y). Check: run the GUT suite; every test here must pass.
extends "res://tests/helpers/goal_test_base.gd"

const BumpApi := preload("res://tests/helpers/bump_api.gd")

const CRANE_EVENTS: Array = ["crane_bump", "bump", "crane_target", "crane_takeoff", "crane_landing"]


func _board() -> BoardModel:
	var board: BoardModel = BB.blank()
	board.palette = BB.spread_palette()
	board.moves = 10
	return board


func _crane_count(board: BoardModel) -> int:
	return BB.find_kind(board, "crane").size()


## Fails (with the crane events listed) if any crane event happened; checks the crane count.
func _expect_quiet(board: BoardModel, events: Array, cranes_before: int, cranes_made: int, label: String) -> void:
	var seen: Array = []
	for e in events:
		if CRANE_EVENTS.has(e.type):
			seen.append("%s@%s" % [e.type, str(e.cell)])
	assert_eq(seen, [], "%s: no crane event expected, got %s" % [label, str(seen)])
	assert_eq(_crane_count(board), cranes_before + cranes_made, "%s: crane count (before %d, made %d)" % [label, cranes_before, cranes_made])


## 2x2 R block at x3-4, y3-4 made by a plain swap. variant 0: R comes from (5,4) into (4,4) (new Crane on the target);
## 1: R comes from (4,5) up into (4,4); 2: filler on (4,4) swaps right with the R on (5,4), so the R lands on the
## start cell (4,4) and the Crane is placed on the start cell (OQ-100).
func _block_swap(board: BoardModel, variant: int) -> Array[BoardEvent]:
	BB.put(board, "R", [[3, 3], [4, 3], [3, 4]])
	match variant:
		0:
			BB.put(board, "R", [[5, 4]])
			return MatchResolver.swap(board, Vector2i(5, 4), Vector2i(4, 4))
		1:
			BB.put(board, "R", [[4, 5]])
			return MatchResolver.swap(board, Vector2i(4, 5), Vector2i(4, 4))
		_:
			BB.put(board, "R", [[5, 4]])
			return MatchResolver.swap(board, Vector2i(4, 4), Vector2i(5, 4))


const RING: Array = [Vector2i(2, 3), Vector2i(2, 4), Vector2i(5, 3), Vector2i(5, 4), Vector2i(3, 2), Vector2i(4, 2), Vector2i(3, 5), Vector2i(4, 5)]
const SWAPPED: Array = [[Vector2i(5, 4), Vector2i(4, 4)], [Vector2i(4, 5), Vector2i(4, 4)], [Vector2i(4, 4), Vector2i(5, 4)]]


## (1) and (2): every edge-neighbour of the new 2x2, in all three swap directions.
func test_IR96_plain_swap_2x2_crane_leaves_existing_crane_alone() -> void:
	for variant in range(3):
		for ring_cell in RING:
			if SWAPPED[variant].has(ring_cell):
				continue   # that cell holds a swapped plain piece
			var board: BoardModel = _board()
			BB.put(board, "RC", [[ring_cell.x, ring_cell.y]])
			var events: Array[BoardEvent] = _block_swap(board, variant)
			assert_eq(EV.count(events, "special_created"), 1, "precondition v%d %s: a Crane is made" % [variant, str(ring_cell)])
			_expect_quiet(board, events, 1, 1, "variant %d, existing Crane at %s" % [variant, str(ring_cell)])


## (4) the existing Crane touching the new one has a third Crane behind it.
func test_IR96_new_crane_next_to_a_chain_of_cranes_sets_none_off() -> void:
	for variant in range(3):
		var board: BoardModel = _board()
		BB.put(board, "RC", [[2, 3], [1, 3], [0, 3], [2, 4], [2, 5]])
		var events: Array[BoardEvent] = _block_swap(board, variant)
		_expect_quiet(board, events, 5, 1, "chain, variant %d" % variant)


## (3) cascade: a vertical Y match clears column 4, the R pieces above fall into a 2x2 on x3-4, y5-6, next to a Crane.
func test_IR96_cascade_made_crane_leaves_neighbouring_crane_alone() -> void:
	for crane_cell in [Vector2i(2, 5), Vector2i(2, 6), Vector2i(5, 5), Vector2i(3, 4), Vector2i(3, 7), Vector2i(4, 7)]:
		var board: BoardModel = _board()
		BB.put(board, "Y", [[4, 4], [4, 5], [5, 6]])
		BB.put(board, "R", [[3, 5], [3, 6], [4, 2], [4, 3]])
		BB.put(board, "RC", [[crane_cell.x, crane_cell.y]])
		var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(5, 6), Vector2i(4, 6))
		assert_eq(EV.count(events, "special_created"), 1, "precondition %s: the cascade makes a Crane" % str(crane_cell))
		_expect_quiet(board, events, 1, 1, "cascade, existing Crane at %s" % str(crane_cell))


## (3b) the same with no swap at all: the board settles and a Crane is made next to a Crane.
func test_IR96_settle_made_crane_leaves_neighbouring_crane_alone() -> void:
	for crane_cell in [Vector2i(2, 3), Vector2i(5, 4), Vector2i(3, 5), Vector2i(4, 2)]:
		var board: BoardModel = _board()
		BB.put(board, "R", [[3, 3], [4, 3], [3, 4], [4, 4]])
		BB.put(board, "RC", [[crane_cell.x, crane_cell.y]])
		var events: Array[BoardEvent] = MatchResolver.settle(board)
		_expect_quiet(board, events, 1, 1, "settle, existing Crane at %s" % str(crane_cell))


## (5) a plain piece swapped in beside an existing Crane makes a line that clears the cells under / beside the Crane.
func test_IR96_match_beside_a_crane_does_not_set_it_off() -> void:
	# Row match R at (3..5, 5) under a Crane at (4,4) (the Crane only falls one cell).
	var board: BoardModel = _board()
	BB.put(board, "R", [[3, 5], [5, 5], [4, 6]])
	BB.put(board, "RC", [[4, 4]])
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(4, 6), Vector2i(4, 5))
	assert_eq(EV.count(events, "match"), 1, "precondition: one match")
	_expect_quiet(board, events, 1, 0, "row match under the Crane")
	# Column match: the swapped piece lands right next to the Crane, matched cells are the Crane's neighbours.
	board = _board()
	BB.put(board, "R", [[5, 3], [5, 5], [6, 4]])
	BB.put(board, "RC", [[4, 4]])
	events = MatchResolver.swap(board, Vector2i(6, 4), Vector2i(5, 4))
	assert_eq(EV.count(events, "match"), 1, "precondition: one match")
	_expect_quiet(board, events, 1, 0, "column match beside the Crane")


## (6) the match covers a cell on each of the Crane's four sides (one side per board).
func test_IR96_match_covering_every_side_of_a_crane_does_not_set_it_off() -> void:
	# [cell next to the Crane, the two R cells in line with it, the spare R's start cell]
	var cases: Array = [
		[Vector2i(5, 4), [Vector2i(5, 3), Vector2i(5, 5)], Vector2i(6, 4)],
		[Vector2i(3, 4), [Vector2i(3, 3), Vector2i(3, 5)], Vector2i(2, 4)],
		[Vector2i(4, 3), [Vector2i(3, 3), Vector2i(5, 3)], Vector2i(4, 2)],
		[Vector2i(4, 5), [Vector2i(3, 5), Vector2i(5, 5)], Vector2i(4, 6)],
	]
	for c in cases:
		var n: Vector2i = c[0]
		var board: BoardModel = _board()
		BB.put(board, "RC", [[4, 4]])
		for cell in c[1]:
			BB.put(board, "R", [[cell.x, cell.y]])
		BB.put(board, "R", [[c[2].x, c[2].y]])
		var events: Array[BoardEvent] = MatchResolver.swap(board, c[2], n)
		assert_eq(EV.count(events, "match"), 1, "precondition: the swap into %s makes a match" % str(n))
		_expect_quiet(board, events, 1, 0, "match through %s beside the Crane" % str(n))


## (7) the existing Crane is under moss (OB03 overlay): a new Crane next to it must not release or set it off.
func test_IR96_new_crane_next_to_a_covered_crane_leaves_it_alone() -> void:
	for variant in range(3):
		for hp in [1, 2]:
			var board: BoardModel = _board()
			BB.put(board, "RC", [[2, 4]])
			board.set_overlay(2, 4, "OB03", hp)
			var events: Array[BoardEvent] = _block_swap(board, variant)
			_expect_quiet(board, events, 1, 1, "covered Crane, hp %d, variant %d" % [hp, variant])
			assert_true(board.get_kind(2, 4) == "crane", "covered Crane still on (2,4) (variant %d, hp %d)" % [variant, hp])


## The control: a PULLED Crane swap (bump flag true) DOES bump, so the checks above can fail; the same swap without the flag does not.
func test_IR157_control_pulled_crane_next_to_a_crane_bumps_soft_does_not() -> void:
	var board: BoardModel = _board()
	BB.put(board, "RC", [[2, 4], [4, 4]])
	BB.put(board, "Y", [[3, 4]])
	var events: Array[BoardEvent] = BumpApi.swap(board, Vector2i(4, 4), Vector2i(3, 4), true)
	assert_eq(EV.count(events, "bump"), 1, "a pulled Crane that lands touching a Crane bumps it")
	var soft_board: BoardModel = _board()
	BB.put(soft_board, "RC", [[2, 4], [4, 4]])
	BB.put(soft_board, "Y", [[3, 4]])
	assert_eq(EV.count(MatchResolver.swap(soft_board, Vector2i(4, 4), Vector2i(3, 4)), "bump"), 0, "no flag: soft")
