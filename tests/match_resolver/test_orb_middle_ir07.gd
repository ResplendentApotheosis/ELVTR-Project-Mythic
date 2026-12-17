# GUT tests for the Jade Orb placement rule (CHANGED 17 Dec 2026, OQ-200 option B): IR-07, IR-08, IR-40, IR-42, IR-43.
# The Orb goes on the MIDDLE cell of its line (even line: the lower, then left-most of the two middle cells).
# End-cell and perpendicular cases inject the post-swap state: they call MatchResolver._resolve_matches directly
# (a settled board cannot reach them by a real swap). Check: run the GUT command in CLAUDE.md.
# Crossing lines of 5+ (OQ-200 sub-question 6, answer 6a, 17 Dec 2026): tested by cascade at the end of the IR-07 section.
extends GutTest

const BB := preload("res://tests/helpers/board_builder.gd")
const EV := preload("res://tests/helpers/event_utils.gd")


func _created(events: Array[BoardEvent]) -> Array:
	return EV.of_type(events, "special_created")


func _one_orb_at(events: Array[BoardEvent], cell: Vector2i) -> void:
	var made: Array = _created(events)
	assert_eq(made.size(), 1, "exactly one special created")
	if made.size() == 1:
		assert_eq(made[0].kind, "orb")
		assert_eq(made[0].cell, cell)


## Resolves the matches of an already-lined-up board as if the player had just swapped `start` -> `target`.
func _inject(board: BoardModel, start: Vector2i, target: Vector2i) -> Array[BoardEvent]:
	var events: Array[BoardEvent] = []
	var groups: Array[MatchGroup] = MatchFinder.find_groups(board)
	assert_eq(groups.size(), 1, "one match on the injected board")
	MatchResolver._resolve_matches(board, groups, start, target, [] as Array[FireOrder], events)
	return events


# ---------------------------------------------------------------- IR-07 swaps

func test_IR07_swap_into_the_middle_horizontal() -> void:
	var board: BoardModel = BB.blank()
	BB.put(board, "R", [[0, 6], [1, 6], [3, 6], [4, 6], [2, 7]])
	BB.put(board, "Y", [[2, 6]])
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(2, 7), Vector2i(2, 6))
	assert_eq(EV.matched(events).size(), 5)
	_one_orb_at(events, Vector2i(2, 6))


func test_IR07_swap_into_the_middle_vertical() -> void:
	var board: BoardModel = BB.blank()
	BB.put(board, "R", [[6, 1], [6, 2], [6, 4], [6, 5], [7, 3]])
	BB.put(board, "Y", [[6, 3]])
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(7, 3), Vector2i(6, 3))
	assert_eq(EV.matched(events).size(), 5)
	_one_orb_at(events, Vector2i(6, 3))


# ---------------------------------------------------------------- IR-07 injected end-cell cases

func test_IR07_target_is_left_end_cell_horizontal_orb_still_in_middle() -> void:
	var board: BoardModel = BB.blank()
	BB.put(board, "R", [[0, 6], [1, 6], [2, 6], [3, 6], [4, 6]])
	_one_orb_at(_inject(board, Vector2i(1, 6), Vector2i(0, 6)), Vector2i(2, 6))


func test_IR07_target_is_right_end_cell_horizontal_orb_still_in_middle() -> void:
	var board: BoardModel = BB.blank()
	BB.put(board, "R", [[0, 6], [1, 6], [2, 6], [3, 6], [4, 6]])
	_one_orb_at(_inject(board, Vector2i(3, 6), Vector2i(4, 6)), Vector2i(2, 6))


func test_IR07_target_is_top_end_cell_vertical_orb_still_in_middle() -> void:
	var board: BoardModel = BB.blank()
	BB.put(board, "R", [[6, 1], [6, 2], [6, 3], [6, 4], [6, 5]])
	_one_orb_at(_inject(board, Vector2i(6, 2), Vector2i(6, 1)), Vector2i(6, 3))


func test_IR07_target_is_bottom_end_cell_vertical_orb_still_in_middle() -> void:
	var board: BoardModel = BB.blank()
	BB.put(board, "R", [[6, 1], [6, 2], [6, 3], [6, 4], [6, 5]])
	_one_orb_at(_inject(board, Vector2i(6, 4), Vector2i(6, 5)), Vector2i(6, 3))


func test_IR07_perpendicular_swap_into_an_end_cell_orb_in_middle() -> void:
	# The R in (0,6) came from (0,7): start (0,7), target (0,6).
	var board: BoardModel = BB.blank()
	BB.put(board, "R", [[0, 6], [1, 6], [2, 6], [3, 6], [4, 6]])
	var events: Array[BoardEvent] = _inject(board, Vector2i(0, 7), Vector2i(0, 6))
	_one_orb_at(events, Vector2i(2, 6))
	assert_ne(_created(events)[0].cell, Vector2i(0, 7), "not the start cell")


# ---------------------------------------------------------------- IR-07 cascades

func test_IR07_cascade_5_horizontal_orb_in_middle() -> void:
	var board: BoardModel = BB.blank()
	BB.put(board, "R", [[0, 6], [1, 6], [2, 6], [3, 6], [4, 6]])
	_one_orb_at(MatchResolver.settle(board), Vector2i(2, 6))


func test_IR07_cascade_6_horizontal_orb_on_left_middle_cell() -> void:
	var board: BoardModel = BB.blank()
	BB.put(board, "R", [[0, 6], [1, 6], [2, 6], [3, 6], [4, 6], [5, 6]])
	var events: Array[BoardEvent] = MatchResolver.settle(board)
	assert_eq(EV.matched(events).size(), 6)
	_one_orb_at(events, Vector2i(2, 6))


func test_IR07_cascade_6_vertical_orb_on_lower_middle_cell() -> void:
	var board: BoardModel = BB.blank()
	BB.put(board, "R", [[4, 0], [4, 1], [4, 2], [4, 3], [4, 4], [4, 5]])
	var events: Array[BoardEvent] = MatchResolver.settle(board)
	assert_eq(EV.matched(events).size(), 6)
	_one_orb_at(events, Vector2i(4, 3))


func test_IR07_cascade_7_horizontal_orb_on_exact_middle() -> void:
	var board: BoardModel = BB.blank()
	BB.put(board, "R", [[0, 6], [1, 6], [2, 6], [3, 6], [4, 6], [5, 6], [6, 6]])
	var events: Array[BoardEvent] = MatchResolver.settle(board)
	assert_eq(EV.matched(events).size(), 7)
	_one_orb_at(events, Vector2i(3, 6))


func test_IR07_cascade_7_vertical_orb_on_exact_middle() -> void:
	var board: BoardModel = BB.blank()
	BB.put(board, "R", [[4, 0], [4, 1], [4, 2], [4, 3], [4, 4], [4, 5], [4, 6]])
	var events: Array[BoardEvent] = MatchResolver.settle(board)
	assert_eq(EV.matched(events).size(), 7)
	_one_orb_at(events, Vector2i(4, 3))


# ---------------------------------------------------------------- IR-42

func test_IR42_cascade_vertical_5_orb_in_middle() -> void:
	var board: BoardModel = BB.blank()
	BB.put(board, "G", [[4, 2], [4, 3], [4, 4], [4, 5], [4, 6]])
	_one_orb_at(MatchResolver.settle(board), Vector2i(4, 4))


func test_IR42_cascade_horizontal_5_orb_in_middle() -> void:
	var board: BoardModel = BB.blank()
	BB.put(board, "G", [[1, 3], [2, 3], [3, 3], [4, 3], [5, 3]])
	_one_orb_at(MatchResolver.settle(board), Vector2i(3, 3))


# ---------------------------------------------------------------- IR-40 / IR-43

func test_IR40_orb_and_a_second_match_in_the_same_swap() -> void:
	var board: BoardModel = BB.blank()
	board.moves = 10
	BB.put(board, "R", [[0, 6], [1, 6], [3, 6], [4, 6], [2, 7]])
	BB.put(board, "Y", [[2, 6], [0, 7], [1, 7], [3, 7]])
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(2, 7), Vector2i(2, 6))
	assert_eq(EV.matched(events).size(), 9, "R 5-line and Y 4-line both clear")
	var made: Dictionary = {}
	for e in _created(events):
		made["%s||%d,%d" % [e.kind, e.cell.x, e.cell.y]] = true
	assert_eq(_created(events).size(), 2, "exactly two specials")
	assert_true(made.has("orb||2,6"), "Jade Orb in the middle (2,6)")
	assert_true(made.has("rocket_col||2,7"), "yellow column Rocket on the start cell (2,7)")
	assert_eq(board.moves, 9)


func test_IR40_orb_in_a_covered_middle_cell_is_locked_under_the_moss() -> void:
	var board: BoardModel = BB.blank()
	BB.put(board, "R", [[0, 6], [1, 6], [2, 6], [3, 6], [4, 6]])
	board.set_overlay(2, 6, "OB03", 2)
	var events: Array[BoardEvent] = MatchResolver.settle(board)
	assert_eq(EV.matched(events).size(), 5)
	_one_orb_at(events, Vector2i(2, 6))
	assert_eq(board.overlay_hp(2, 6), 1, "moss hit once")
	assert_eq(board.get_kind(2, 6), "orb", "the Orb sits under the moss")


# ---------------------------------------------------------------- IR-08

func test_IR08_five_line_plus_t_orb_on_middle_of_the_line() -> void:
	var board: BoardModel = BB.blank()
	BB.put(board, "R", [[2, 4], [3, 4], [4, 4], [5, 4], [6, 4], [4, 3], [4, 2]])
	var events: Array[BoardEvent] = MatchResolver.settle(board)
	_one_orb_at(events, Vector2i(4, 4))


# ---------------------------------------------------------------- IR-07 crossing lines (17 Dec 2026, answer 6a)

func test_IR07_two_crossing_5_lines_equal_length_make_one_orb_on_the_horizontal_middle() -> void:
	var board: BoardModel = BB.blank()
	BB.put(board, "R", [[0, 4], [1, 4], [2, 4], [3, 4], [4, 4], [2, 2], [2, 3], [2, 5], [2, 6]])
	var events: Array[BoardEvent] = MatchResolver.settle(board)
	assert_eq(EV.matched(events).size(), 9, "9 pieces clear")
	_one_orb_at(events, Vector2i(2, 4))


func test_IR07_two_crossing_lines_unequal_make_one_orb_on_the_middle_of_the_longer_line() -> void:
	var board: BoardModel = BB.blank()
	BB.put(board, "R", [[2, 1], [3, 1], [4, 1], [5, 1], [6, 1], [4, 0], [4, 2], [4, 3], [4, 4], [4, 5]])
	var events: Array[BoardEvent] = MatchResolver.settle(board)
	assert_eq(EV.matched(events).size(), 10, "10 pieces clear")
	_one_orb_at(events, Vector2i(4, 3))
