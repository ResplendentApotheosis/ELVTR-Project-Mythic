# GUT tests for IR-03..IR-08, IR-40, IR-42, IR-43, IR-50 (specials have no colour and are never matched, OQ-131) (match detection, special creation).
# API: tests/API_CONTRACT.md. Cascade matches are made with MatchResolver.settle(board).
# IR-40 placement follows GDD round 10 (28 Nov 2026): all four swap-made specials go on a swapped cell.
extends GutTest

const BB := preload("res://tests/helpers/board_builder.gd")
const EV := preload("res://tests/helpers/event_utils.gd")


func _created(events: Array[BoardEvent]) -> Array:
	return EV.of_type(events, "special_created")

func _kinds(events: Array[BoardEvent]) -> Array:
	var out: Array = []
	for e in _created(events):
		out.append(e.kind)
	return out


func _colors(events: Array[BoardEvent]) -> Array:
	var out: Array = []
	for e in _created(events):
		out.append(e.color)
	return out



## `color` is only the label of the match that made the special (5 Dec 2026, OQ-131): a special has no colour,
## so the event must report "" whatever the label says (the Orb never had one).
func _assert_created_one(events: Array[BoardEvent], kind: String, _made_from: String, cell: Vector2i) -> void:
	var made: Array = _created(events)
	assert_eq(made.size(), 1, "exactly one special created")
	if made.size() == 1:
		assert_eq(made[0].kind, kind)
		assert_eq(made[0].color, "", "IR-50: no special has a colour")
		assert_eq(made[0].cell, cell)


# ---------------------------------------------------------------- IR-03

func test_ir03_a_special_in_the_line_breaks_it_no_match() -> void:
	# Added 5 Dec 2026 (OQ-131): R at (1,2),(2,2); row Rocket at (3,2); R at (4,2),(5,2).
	var board: BoardModel = BB.blank()
	board.palette = BB.spread_palette()
	BB.put(board, "R", [[1, 2], [2, 2], [4, 2], [5, 2]])
	BB.put(board, "R-", [[3, 2]])
	var events: Array[BoardEvent] = MatchResolver.settle(board)
	assert_eq(EV.count(events, "match"), 0, "the Rocket breaks the line")
	assert_eq(EV.count(events, "clear"), 0, "nothing clears")
	assert_eq(board.get_kind(3, 2), "rocket_row")


func test_ir03_horizontal_three_clears() -> void:
	var board: BoardModel = BB.blank()
	BB.put(board, "R", [[1, 2], [2, 2], [3, 3]])
	BB.put(board, "Y", [[3, 2]])
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(3, 3), Vector2i(3, 2))
	var matched: Dictionary = EV.matched(events)
	for c in [Vector2i(1, 2), Vector2i(2, 2), Vector2i(3, 2)]:
		assert_true(matched.has(c))


func test_ir03_vertical_three_clears() -> void:
	var board: BoardModel = BB.blank()
	BB.put(board, "R", [[5, 1], [5, 2], [6, 3]])
	BB.put(board, "Y", [[5, 3]])
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(6, 3), Vector2i(5, 3))
	var matched: Dictionary = EV.matched(events)
	for c in [Vector2i(5, 1), Vector2i(5, 2), Vector2i(5, 3)]:
		assert_true(matched.has(c))


func test_ir03_two_in_line_plus_a_stray_is_not_a_match() -> void:
	var board: BoardModel = BB.blank()
	board.moves = 10
	BB.put(board, "R", [[1, 2], [2, 2], [3, 3]])
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(3, 3), Vector2i(4, 3))
	assert_eq(EV.count(events, "invalid_swap"), 1)
	assert_eq(board.moves, 10)


# ---------------------------------------------------------------- IR-04

func test_ir04_two_by_two_square_makes_a_crane() -> void:
	var board: BoardModel = BB.blank()
	BB.put(board, "R", [[2, 2], [3, 2], [3, 3], [1, 3]])
	BB.put(board, "Y", [[2, 3]])
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(1, 3), Vector2i(2, 3))
	var matched: Dictionary = EV.matched(events)
	for c in [Vector2i(2, 2), Vector2i(3, 2), Vector2i(2, 3), Vector2i(3, 3)]:
		assert_true(matched.has(c))
	_assert_created_one(events, "crane", "R", Vector2i(2, 3))


# ---------------------------------------------------------------- IR-05

func test_ir05_horizontal_four_makes_column_rocket() -> void:
	var board: BoardModel = BB.blank()
	BB.put(board, "R", [[1, 4], [2, 4], [4, 4], [3, 5]])
	BB.put(board, "Y", [[3, 4]])
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(3, 5), Vector2i(3, 4))
	assert_eq(EV.matched(events).size(), 4)
	_assert_created_one(events, "rocket_col", "R", Vector2i(3, 4))


func test_ir05_vertical_four_makes_row_rocket() -> void:
	var board: BoardModel = BB.blank()
	BB.put(board, "R", [[5, 1], [5, 2], [5, 4], [4, 3]])
	BB.put(board, "Y", [[5, 3]])
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(4, 3), Vector2i(5, 3))
	assert_eq(EV.matched(events).size(), 4)
	_assert_created_one(events, "rocket_row", "R", Vector2i(5, 3))


func test_ir05_cascade_horizontal_four_makes_column_rocket() -> void:
	var board: BoardModel = BB.blank()
	BB.put(board, "B", [[0, 8], [1, 8], [2, 8], [3, 8]])
	var events: Array[BoardEvent] = MatchResolver.settle(board)
	_assert_created_one(events, "rocket_col", "B", Vector2i(0, 8))


func test_ir05_cascade_vertical_four_makes_row_rocket() -> void:
	var board: BoardModel = BB.blank()
	BB.put(board, "B", [[7, 1], [7, 2], [7, 3], [7, 4]])
	var events: Array[BoardEvent] = MatchResolver.settle(board)
	_assert_created_one(events, "rocket_row", "B", Vector2i(7, 4))


# ---------------------------------------------------------------- IR-06

func test_ir06_l_shape_by_swap_makes_firecracker() -> void:
	var board: BoardModel = BB.blank()
	BB.put(board, "R", [[2, 2], [2, 3], [3, 4], [4, 4], [1, 4]])
	BB.put(board, "Y", [[2, 4]])
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(1, 4), Vector2i(2, 4))
	assert_eq(EV.matched(events).size(), 5)
	_assert_created_one(events, "firecracker", "R", Vector2i(2, 4))


func test_ir06_t_shape_by_cascade_makes_firecracker_on_crossing_cell() -> void:
	var board: BoardModel = BB.blank()
	BB.put(board, "R", [[2, 2], [3, 2], [4, 2], [3, 3], [3, 4]])
	var events: Array[BoardEvent] = MatchResolver.settle(board)
	assert_eq(EV.matched(events).size(), 5)
	_assert_created_one(events, "firecracker", "R", Vector2i(3, 2))


func test_ir06_plus_shape_by_cascade_makes_one_firecracker_on_the_crossing_cell() -> void:
	var board: BoardModel = BB.blank()
	BB.put(board, "R", [[3, 1], [2, 2], [3, 2], [4, 2], [3, 3]])
	var events: Array[BoardEvent] = MatchResolver.settle(board)
	assert_eq(EV.matched(events).size(), 5)
	_assert_created_one(events, "firecracker", "R", Vector2i(3, 2))


# ---------------------------------------------------------------- IR-07

func test_ir07_five_in_a_line_by_swap_makes_jade_orb() -> void:
	var board: BoardModel = BB.blank()
	BB.put(board, "R", [[0, 6], [1, 6], [3, 6], [4, 6], [2, 7]])
	BB.put(board, "Y", [[2, 6]])
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(2, 7), Vector2i(2, 6))
	assert_eq(EV.matched(events).size(), 5)
	_assert_created_one(events, "orb", "", Vector2i(2, 6))


func test_ir07_six_in_a_line_by_cascade_makes_one_orb_at_left_middle_cell() -> void:
	var board: BoardModel = BB.blank()
	BB.put(board, "R", [[0, 6], [1, 6], [2, 6], [3, 6], [4, 6], [5, 6]])
	var events: Array[BoardEvent] = MatchResolver.settle(board)
	assert_eq(EV.matched(events).size(), 6)
	_assert_created_one(events, "orb", "", Vector2i(2, 6))   # CHANGED 17 Dec 2026 (OQ-200): middle, was (0,6)


func test_ir07_seven_in_a_line_by_cascade_makes_one_orb() -> void:
	var board: BoardModel = BB.blank()
	BB.put(board, "R", [[0, 6], [1, 6], [2, 6], [3, 6], [4, 6], [5, 6], [6, 6]])
	var events: Array[BoardEvent] = MatchResolver.settle(board)
	assert_eq(EV.matched(events).size(), 7)
	assert_eq(_created(events).size(), 1)
	assert_eq(_kinds(events), ["orb"])


# ---------------------------------------------------------------- IR-08

func test_ir08_five_line_that_is_also_a_t_makes_only_an_orb() -> void:
	var board: BoardModel = BB.blank()
	BB.put(board, "R", [[2, 4], [3, 4], [4, 4], [5, 4], [6, 4], [4, 3], [4, 2]])
	var events: Array[BoardEvent] = MatchResolver.settle(board)
	var made: Array = _created(events)
	assert_eq(made.size(), 1, "one special only")
	assert_eq(_kinds(events), ["orb"])


func test_ir08_four_line_that_is_also_an_l_makes_only_a_firecracker() -> void:
	var board: BoardModel = BB.blank()
	BB.put(board, "R", [[2, 4], [3, 4], [4, 4], [5, 4], [2, 3], [2, 2]])
	var events: Array[BoardEvent] = MatchResolver.settle(board)
	var made: Array = _created(events)
	assert_eq(made.size(), 1)
	assert_eq(_kinds(events), ["firecracker"])


func test_ir08_four_line_that_contains_a_square_makes_only_a_rocket() -> void:
	var board: BoardModel = BB.blank()
	BB.put(board, "R", [[2, 4], [3, 4], [4, 4], [5, 4], [2, 3], [3, 3]])
	var events: Array[BoardEvent] = MatchResolver.settle(board)
	var made: Array = _created(events)
	assert_eq(made.size(), 1)
	assert_eq(_kinds(events), ["rocket_col"])


# ---------------------------------------------------------------- IR-40

func test_ir40_swap_special_appears_on_the_target_cell() -> void:
	var board: BoardModel = BB.blank()
	BB.put(board, "R", [[1, 4], [2, 4], [4, 4], [3, 5]])
	BB.put(board, "Y", [[3, 4]])
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(3, 5), Vector2i(3, 4))
	_assert_created_one(events, "rocket_col", "R", Vector2i(3, 4))


func test_ir40_swap_special_is_on_target_cell_not_the_lowest_cell() -> void:
	var board: BoardModel = BB.blank()
	BB.put(board, "R", [[6, 2], [6, 3], [6, 5], [5, 4]])
	BB.put(board, "Y", [[6, 4]])
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(5, 4), Vector2i(6, 4))
	_assert_created_one(events, "rocket_row", "R", Vector2i(6, 4))


func test_ir40_cascade_column_rocket_on_leftmost_cell() -> void:
	var board: BoardModel = BB.blank()
	BB.put(board, "R", [[2, 6], [3, 6], [4, 6], [5, 6]])
	var events: Array[BoardEvent] = MatchResolver.settle(board)
	_assert_created_one(events, "rocket_col", "R", Vector2i(2, 6))


func test_ir40_cascade_row_rocket_on_lowest_cell() -> void:
	var board: BoardModel = BB.blank()
	BB.put(board, "R", [[7, 1], [7, 2], [7, 3], [7, 4]])
	var events: Array[BoardEvent] = MatchResolver.settle(board)
	_assert_created_one(events, "rocket_row", "R", Vector2i(7, 4))


func test_ir40_cascade_square_crane_on_lowest_then_leftmost_cell() -> void:
	var board: BoardModel = BB.blank()
	BB.put(board, "Y", [[5, 2], [6, 2], [5, 3], [6, 3]])
	var events: Array[BoardEvent] = MatchResolver.settle(board)
	_assert_created_one(events, "crane", "Y", Vector2i(5, 3))


func _created_set(events: Array[BoardEvent]) -> Dictionary:
	var out: Dictionary = {}
	for e in _created(events):
		assert_eq(e.color, "", "IR-50: no special has a colour")
		out["%s||%d,%d" % [e.kind, e.cell.x, e.cell.y]] = true
	return out


func test_ir40_start_cell_match_vertical_rocket_is_on_the_start_cell() -> void:
	var board: BoardModel = BB.blank()
	BB.put(board, "R", [[4, 1], [4, 2], [4, 4], [3, 3]])
	BB.put(board, "Y", [[3, 1], [3, 2], [3, 4], [4, 3]])
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(3, 3), Vector2i(4, 3))
	var made: Dictionary = _created_set(events)
	assert_eq(_created(events).size(), 2, "exactly two specials")
	assert_true(made.has("rocket_row||4,3"), "red row Rocket on the target cell (4,3)")
	assert_true(made.has("rocket_row||3,3"), "yellow row Rocket on the start cell (3,3), not the lowest cell (3,4) (IR-40, 28 Nov)")


func test_ir40_start_cell_match_horizontal_rocket_is_on_the_start_cell() -> void:
	var board: BoardModel = BB.blank()
	BB.put(board, "R", [[2, 3], [3, 3], [5, 3], [4, 4]])
	BB.put(board, "Y", [[2, 4], [3, 4], [5, 4], [4, 3]])
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(4, 4), Vector2i(4, 3))
	var made: Dictionary = _created_set(events)
	assert_eq(_created(events).size(), 2, "exactly two specials")
	assert_true(made.has("rocket_col||4,3"), "red column Rocket on the target cell (4,3)")
	assert_true(made.has("rocket_col||4,4"), "yellow column Rocket on the start cell (4,4), not the left-most cell (2,4) (IR-40, 28 Nov)")


func test_ir40_orb_from_a_swap_appears_on_the_start_cell_when_only_it_is_in_the_match() -> void:
	var board: BoardModel = BB.blank()
	BB.put(board, "Y", [[0, 5], [1, 5], [3, 5], [4, 5], [2, 6]])
	BB.put(board, "R", [[2, 5]])
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(2, 5), Vector2i(2, 6))
	assert_eq(EV.matched(events).size(), 5, "Y at (0,5)-(4,5) clear")
	_assert_created_one(events, "orb", "", Vector2i(2, 5))


func test_ir40_single_match_with_only_the_start_cell_puts_the_row_rocket_on_it() -> void:
	var board: BoardModel = BB.blank()
	BB.put(board, "Y", [[6, 1], [6, 2], [6, 4], [7, 3]])
	BB.put(board, "R", [[6, 3]])
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(6, 3), Vector2i(7, 3))
	assert_eq(EV.matched(events).size(), 4)
	_assert_created_one(events, "rocket_row", "Y", Vector2i(6, 3))


func test_ir40_cascade_orb_goes_on_the_middle_cell() -> void:
	var board: BoardModel = BB.blank()
	BB.put(board, "R", [[0, 6], [1, 6], [2, 6], [3, 6], [4, 6]])
	var events: Array[BoardEvent] = MatchResolver.settle(board)
	_assert_created_one(events, "orb", "", Vector2i(2, 6))   # CHANGED 17 Dec 2026 (OQ-200): middle, was (0,6)

func test_ir40_firecracker_l_with_the_target_cell_is_on_the_target_not_the_crossing_cell() -> void:
	# R at (2,5),(3,5),(3,6),(3,7); Y at (1,5); R at (1,4). Swap (1,4)->(1,5): L (1,5),(2,5),(3,5) + (3,5),(3,6),(3,7).
	var board: BoardModel = BB.blank()
	board.moves = 10
	BB.put(board, "R", [[2, 5], [3, 5], [3, 6], [3, 7], [1, 4]])
	BB.put(board, "Y", [[1, 5]])
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(1, 4), Vector2i(1, 5))
	assert_eq(EV.matched(events).size(), 5)
	_assert_created_one(events, "firecracker", "R", Vector2i(1, 5))
	assert_eq(board.moves, 9)


func test_ir40_firecracker_t_with_only_the_start_cell_is_on_the_start_cell() -> void:
	# R at (2,3),(3,3),(4,3),(3,4); Y at (3,5); R at (4,5). Swap (3,5)->(4,5): R lands on (3,5), completing the T.
	var board: BoardModel = BB.blank()
	board.moves = 10
	BB.put(board, "R", [[2, 3], [3, 3], [4, 3], [3, 4], [4, 5]])
	BB.put(board, "Y", [[3, 5]])
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(3, 5), Vector2i(4, 5))
	assert_eq(EV.matched(events).size(), 5)
	_assert_created_one(events, "firecracker", "R", Vector2i(3, 5))
	assert_eq(board.moves, 9)


func test_ir40_crane_with_only_the_start_cell_is_on_the_start_cell() -> void:
	# Y at (1,2),(2,2),(1,3); R at (2,3); Y at (2,4). Swap (2,3)->(2,4): 2x2 (1,2),(2,2),(1,3),(2,3).
	var board: BoardModel = BB.blank()
	BB.put(board, "Y", [[1, 2], [2, 2], [1, 3], [2, 4]])
	BB.put(board, "R", [[2, 3]])
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(2, 3), Vector2i(2, 4))
	assert_eq(EV.matched(events).size(), 4)
	_assert_created_one(events, "crane", "Y", Vector2i(2, 3))


func test_ir40_the_same_t_formed_by_a_fall_puts_the_firecracker_on_the_crossing_cell() -> void:
	var board: BoardModel = BB.blank()
	BB.put(board, "R", [[2, 3], [3, 3], [4, 3], [3, 4], [3, 5]])
	var events: Array[BoardEvent] = MatchResolver.settle(board)
	assert_eq(EV.matched(events).size(), 5)
	_assert_created_one(events, "firecracker", "R", Vector2i(3, 3))


func test_ir40_the_same_square_formed_by_a_fall_puts_the_crane_on_the_lowest_leftmost_cell() -> void:
	var board: BoardModel = BB.blank()
	BB.put(board, "Y", [[1, 2], [2, 2], [1, 3], [2, 3]])
	var events: Array[BoardEvent] = MatchResolver.settle(board)
	_assert_created_one(events, "crane", "Y", Vector2i(1, 3))


# Win-finale Rockets are not match specials; see test_finale_rockets.gd (IR-16).

# ---------------------------------------------------------------- IR-42

func test_ir42_fall_that_lines_up_four_makes_a_rocket_without_a_move() -> void:
	var board: BoardModel = BB.blank()
	board.moves = 10
	BB.put(board, "B", [[0, 7], [1, 7], [2, 7], [3, 7]])
	BB.put(board, "X", [[0, 8], [1, 8], [2, 8], [3, 8]])
	var events: Array[BoardEvent] = MatchResolver.settle(board)
	_assert_created_one(events, "rocket_col", "B", Vector2i(0, 8))
	assert_eq(board.moves, 10, "cascades use no move")


func test_ir42_cascade_vertical_four_makes_a_row_rocket_without_a_move() -> void:
	var board: BoardModel = BB.blank()
	board.moves = 10
	BB.put(board, "B", [[7, 1], [7, 2], [7, 3], [7, 4]])
	var events: Array[BoardEvent] = MatchResolver.settle(board)
	_assert_created_one(events, "rocket_row", "B", Vector2i(7, 4))
	assert_eq(board.moves, 10, "cascades use no move")


func test_ir42_vertical_five_by_cascade_makes_an_orb_in_the_middle() -> void:
	var board: BoardModel = BB.blank()
	BB.put(board, "G", [[4, 2], [4, 3], [4, 4], [4, 5], [4, 6]])
	var events: Array[BoardEvent] = MatchResolver.settle(board)
	_assert_created_one(events, "orb", "", Vector2i(4, 4))   # CHANGED 17 Dec 2026 (OQ-200): middle, was (4,6)


# ---------------------------------------------------------------- IR-43

func test_ir43_one_swap_two_matches_both_clear_and_first_special_on_target() -> void:
	var board: BoardModel = BB.blank()
	board.moves = 10
	BB.put(board, "R", [[3, 3], [4, 1], [4, 2], [4, 4]])
	BB.put(board, "Y", [[4, 3], [3, 4], [3, 5]])
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(3, 3), Vector2i(4, 3))
	var matched: Dictionary = EV.matched(events)
	for c in [Vector2i(4, 1), Vector2i(4, 2), Vector2i(4, 3), Vector2i(4, 4), Vector2i(3, 3), Vector2i(3, 4), Vector2i(3, 5)]:
		assert_true(matched.has(c), "cell %s should be in a match" % c)
	_assert_created_one(events, "rocket_row", "R", Vector2i(4, 3))
	assert_eq(board.moves, 9)


func test_ir43_two_four_lines_clear_eight_and_make_two_rockets() -> void:
	var board: BoardModel = BB.blank()
	board.moves = 10
	BB.put(board, "R", [[4, 1], [4, 2], [4, 4], [3, 3]])
	BB.put(board, "Y", [[3, 1], [3, 2], [3, 4], [4, 3]])
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(3, 3), Vector2i(4, 3))
	assert_eq(EV.matched(events).size(), 8, "8 pieces in two matches")
	var made: Dictionary = _created_set(events)
	assert_eq(_created(events).size(), 2, "exactly two specials")
	assert_true(made.has("rocket_row||4,3"), "red row Rocket at (4,3)")
	assert_true(made.has("rocket_row||3,3"), "yellow row Rocket at (3,3): the start cell (IR-40, 28 Nov; not (3,4))")
	assert_eq(board.moves, 9)


func test_ir43_each_match_special_is_on_the_swapped_cell_in_its_own_match_rocket_and_crane() -> void:
	# Swap (3,3)->(4,3). R column 4 (4,1),(4,2),(4,3),(4,4) gets its Rocket on the target (4,3);
	# Y 2x2 (2,3),(3,3),(2,4),(3,4) gets its Crane on the start cell (3,3), not its lowest cell.
	var board: BoardModel = BB.blank()
	board.moves = 10
	BB.put(board, "R", [[4, 1], [4, 2], [4, 4], [3, 3]])
	BB.put(board, "Y", [[2, 3], [2, 4], [3, 4], [4, 3]])
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(3, 3), Vector2i(4, 3))
	var made: Dictionary = _created_set(events)
	assert_eq(_created(events).size(), 2, "exactly two specials")
	assert_true(made.has("rocket_row||4,3"), "red row Rocket on the target cell (4,3)")
	assert_true(made.has("crane||3,3"), "yellow Crane on the start cell (3,3)")
	assert_eq(board.moves, 9)


# ---------------------------------------------------------------- IR-50

func test_ir50_jade_orb_is_never_part_of_a_match() -> void:
	var board: BoardModel = BB.blank()
	BB.put(board, "R", [[1, 4], [2, 4], [4, 4], [5, 4]])
	BB.put(board, "O", [[3, 4]])
	var events: Array[BoardEvent] = MatchResolver.settle(board)
	assert_eq(EV.matched(events).size(), 0)
	assert_eq(board.get_kind(3, 4), "orb", "the Orb stays")


func test_ir50_rocket_firecracker_or_crane_between_same_colour_pieces_breaks_the_line() -> void:
	for token in ["R-", "R|", "RF", "RC", "YF", "BC"]:
		var board: BoardModel = BB.blank()
		board.palette = BB.spread_palette()
		BB.put(board, "R", [[1, 4], [2, 4], [4, 4], [5, 4]])
		BB.put(board, token, [[3, 4]])
		var kind: String = board.get_kind(3, 4)
		var events: Array[BoardEvent] = MatchResolver.settle(board)
		assert_eq(EV.count(events, "match"), 0, "%s: no match through (3,4)" % token)
		assert_eq(EV.count(events, "clear"), 0, "%s: nothing clears" % token)
		assert_eq(board.get_kind(3, 4), kind, "%s: the special stays" % token)
		assert_eq(EV.count(events, "rocket_fire") + EV.count(events, "blast") + EV.count(events, "crane_takeoff"), 0, "%s: it does not fire" % token)
		for x in [1, 2, 4, 5]:
			assert_eq(board.get_color(x, 4), "R", "%s: R at (%d,4) untouched" % [token, x])


func test_ir50_swap_next_to_a_special_with_only_two_plain_r_snaps_back() -> void:
	# R at (1,4); Y at (2,4); row Rocket at (3,4); R at (2,5). Swap (2,5)->(2,4).
	var board: BoardModel = BB.blank()
	board.palette = BB.spread_palette()
	board.moves = 10
	BB.put(board, "R", [[1, 4], [2, 5]])
	BB.put(board, "Y", [[2, 4]])
	BB.put(board, "R-", [[3, 4]])
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(2, 5), Vector2i(2, 4))
	assert_eq(events.size(), 1, "exactly one invalid_swap event")
	if events.size() == 1:
		assert_eq(events[0].type, "invalid_swap")
	assert_eq(EV.count(events, "match"), 0)
	assert_eq(EV.count(events, "rocket_fire"), 0, "the Rocket does not fire")
	assert_eq(board.moves, 10, "moves unchanged")
	assert_eq(board.get_kind(3, 4), "rocket_row")
	assert_eq(board.get_color(2, 5), "R", "snapped back")


func test_ir50_2x2_with_a_special_is_no_match_and_makes_no_crane() -> void:
	var board: BoardModel = BB.blank()
	board.palette = BB.spread_palette()
	BB.put(board, "R", [[2, 2], [3, 2], [2, 3]])
	BB.put(board, "RC", [[3, 3]])
	var events: Array[BoardEvent] = MatchResolver.settle(board)
	assert_eq(EV.count(events, "match"), 0, "no match")
	assert_eq(EV.count(events, "special_created"), 0, "no new Crane")
	assert_eq(EV.count(events, "clear"), 0, "nothing clears")
	assert_eq(board.get_kind(3, 3), "crane")


func test_ir50_made_specials_report_no_colour_and_two_cranes_are_the_same_piece() -> void:
	var board: BoardModel = BB.blank()
	BB.put(board, "Y", [[5, 2], [6, 2], [5, 3], [6, 3]])
	BB.put(board, "G", [[1, 6], [2, 6], [1, 7], [2, 7]])
	var events: Array[BoardEvent] = MatchResolver.settle(board)
	assert_eq(_kinds(events), ["crane", "crane"], "a Crane from a Y 2x2 and one from a G 2x2")
	assert_eq(_colors(events), ["", ""], "no colour on either")
	for c in BB.find_kind(board, "crane"):
		assert_eq(board.get_color(c.x, c.y), "", "the board holds no colour for the Crane at %s" % c)
	var rocket_board: BoardModel = BB.blank()
	BB.put(rocket_board, "R", [[1, 4], [2, 4], [3, 4], [4, 4]])
	var rocket_events: Array[BoardEvent] = MatchResolver.settle(rocket_board)
	assert_eq(_kinds(rocket_events), ["rocket_col"])
	assert_eq(_colors(rocket_events), [""], "a Rocket made from an R 4 reports no colour")


func test_ir50_swapped_special_with_a_plain_piece_that_makes_the_match_is_lifted_and_fires_after() -> void:
	# R at (1,4),(2,4); row Rocket at (3,4); R at (3,5). Swap (3,5)->(3,4): R at (3,4), the Rocket at (3,5).
	var board: BoardModel = BB.blank()
	board.palette = BB.spread_palette()
	board.moves = 10
	BB.put(board, "R", [[1, 4], [2, 4], [3, 5]])
	BB.put(board, "R-", [[3, 4]])
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(3, 5), Vector2i(3, 4))
	var i_clear: int = EV.index_of_clear(events, "match")
	assert_true(i_clear >= 0, "a match clear")
	if i_clear >= 0:
		var first: Dictionary = EV.to_set(events[i_clear].cells)
		assert_eq(first.size(), 3, "3 pieces cleared")
		for c in [Vector2i(1, 4), Vector2i(2, 4), Vector2i(3, 4)]:
			assert_true(first.has(c), "the match clears %s" % c)
		assert_false(first.has(Vector2i(3, 5)), "the lifted Rocket is not a cleared piece")
	var seen: Array[String] = []
	for e in events:
		if ["fall", "refill", "rocket_fire"].has(e.type):
			seen.append(e.type)
	assert_eq(seen.slice(0, 3), ["fall", "refill", "rocket_fire"], "match clear, fall, refill, Rocket fire")
	assert_eq(EV.cells_of(events, "rocket_fire"), [Vector2i(3, 5)], "fires from (3,5)")
	var fire: Array = EV.of_type(events, "rocket_fire")
	if fire.size() == 1:
		assert_true(EV.same_set(EV.to_set(fire[0].cells), EV.to_set(EV.row_cells(5))), "along row 5")
	assert_eq(board.moves, 9)


# ---------------------------------------------------------------- IR-40 onto a covered cell (OQ-57 A)

func test_ir40_cascade_special_on_a_covered_cell_appears_there_locked() -> void:
	var board: BoardModel = BB.blank()
	board.palette = BB.spread_palette()
	BB.put(board, "R", [[2, 6], [3, 6], [4, 6], [5, 6]])
	board.set_overlay(2, 6, "OB03", 2)
	var events: Array[BoardEvent] = MatchResolver.settle(board)
	var cleared: Dictionary = EV.cleared(events)
	for x in [2, 3, 4, 5]:
		assert_true(cleared.has(Vector2i(x, 6)), "R at (%d,6) cleared" % x)
	assert_eq(board.overlay_hp(2, 6), 1, "moss hp 2 -> 1")
	_assert_created_one(events, "rocket_col", "R", Vector2i(2, 6))
	assert_eq(board.get_kind(2, 6), "rocket_col", "the Rocket sits at (2,6), under the moss")
	assert_eq(board.get_color(2, 6), "", "IR-50: the Rocket made under the moss has no colour")
