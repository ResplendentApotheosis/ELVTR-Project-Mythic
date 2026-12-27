# GUT tests for IR-258 (the idle hint picks only a move that helps an unfinished goal; the non-goal top-most, left-most swap is used only when none helps)
# and the IR-259 finder part (no legal swap: kind "none"). Pure logic: HintFinder.find on small boards (9x9 unique fillers, only the swaps built here are legal).
# API read as it is: HintFinder.find(board, level) -> {"kind", "cells"}; GoalTracker via goal_test_base. No new API; a goal marked done pokes the tracker's `_done`.
# Check: run the GUT suite on res://tests/game.
extends "res://tests/helpers/goal_test_base.gd"


func _board() -> BoardModel:
	var board: BoardModel = BB.blank()
	board.palette = BB.spread_palette()
	return board


## A swap that makes a row of 3 at (x..x+2, y); returns the swap [a, b].
func _match_at(board: BoardModel, x: int, y: int, tok: String = "R") -> Array:
	BB.put(board, tok, [[x, y], [x + 1, y], [x + 2, y + 1]])
	return [Vector2i(x + 2, y), Vector2i(x + 2, y + 1)]


func _find(board: BoardModel) -> Dictionary:
	return HintFinder.find(board, {})


func _same(got: Dictionary, want: Array, msg: String) -> void:
	var cells: Array = got.get("cells", [])
	var ok: bool = cells.size() == 2 and ((cells[0] == want[0] and cells[1] == want[1]) or (cells[0] == want[1] and cells[1] == want[0]))
	assert_true(ok, "%s: got %s, want %s" % [msg, cells, want])


func _finish_goal(tracker: Variant, index: int) -> void:
	var done: Array = tracker.get("_done")
	done[index] = int(tracker.goal_units_total(index))


func test_IR258_a_swap_that_hits_a_goal_obstacle_beats_a_higher_swap_that_hits_none() -> void:
	var board: BoardModel = _board()
	_match_at(board, 1, 2, "Y")                  # higher, touches nothing
	var low: Array = _match_at(board, 1, 6, "R") # touches the bramble at (1,5)
	board.add_content("OB02", 1, 5, 1)
	board.goals = ["OB02"]
	track(board, [obstacle_goal("OB02", 3)])
	_same(_find(board), low, "the helping swap wins although it is lower")


func test_IR258_goals_bramble_and_moss_a_swap_that_hits_only_moss_loses_to_one_that_hits_a_bramble() -> void:
	var board: BoardModel = _board()
	var moss_swap: Array = _match_at(board, 1, 2, "Y")   # higher: touches only moss at (1,1)
	var bramble_swap: Array = _match_at(board, 1, 6, "R")
	board.add_content("OB03", 1, 1, 1)
	board.add_content("OB02", 1, 5, 1)
	board.goals = ["OB02"]
	track(board, [obstacle_goal("OB02", 6)])   # the goal is brambles only, so moss does not help
	_same(_find(board), bramble_swap, "bramble swap")
	assert_ne(moss_swap, bramble_swap)


func test_IR258_a_finished_goals_obstacles_do_not_help_another_unfinished_goal_does() -> void:
	var board: BoardModel = _board()
	var bramble_only: Array = _match_at(board, 1, 2, "Y")   # higher: hits only a bramble of the FINISHED goal
	var moss_swap: Array = _match_at(board, 1, 6, "R")      # hits moss of the unfinished goal
	board.add_content("OB02", 1, 1, 1)
	board.add_content("OB03", 1, 5, 1)
	board.goals = ["OB02", "OB03"]
	var t: Variant = track(board, [obstacle_goal("OB02", 2), obstacle_goal("OB03", 2)])
	if t == null:
		return
	_finish_goal(t, 0)
	assert_true(t.is_goal_done(0), "the OB02 goal is finished")
	_same(_find(board), moss_swap, "the OB03 swap")
	assert_ne(bramble_only, moss_swap)


func test_IR258_when_no_swap_helps_the_top_most_left_most_legal_swap_is_used_and_helping_swaps_win_again_later() -> void:
	var board: BoardModel = _board()
	var top: Array = _match_at(board, 5, 3, "Y")
	_match_at(board, 1, 6, "R")
	board.add_content("OB02", 8, 8, 1)   # a bramble no swap touches
	board.goals = ["OB02"]
	track(board, [obstacle_goal("OB02", 1)])
	_same(_find(board), top, "nothing helps: the top-most swap")
	# now a bramble sits next to the lower match: only helping swaps are chosen
	board.add_content("OB02", 1, 5, 1)
	var found: Dictionary = _find(board)
	_same(found, [Vector2i(3, 6), Vector2i(3, 7)], "a helping swap exists again: it is chosen")


func test_IR258_two_helping_swaps_tie_on_hits_top_most_then_left_most() -> void:
	var board: BoardModel = _board()
	var upper: Array = _match_at(board, 4, 2, "Y")
	var lower: Array = _match_at(board, 1, 6, "R")
	board.add_content("OB02", 4, 1, 1)
	board.add_content("OB02", 1, 5, 1)
	board.goals = ["OB02"]
	track(board, [obstacle_goal("OB02", 6)])
	_same(_find(board), upper, "equal hits: the top-most")
	assert_ne(upper, lower)


func test_IR258_the_finder_draws_nothing_from_the_seeded_stream_and_leaves_the_board_unchanged() -> void:
	var board: BoardModel = _board()
	_match_at(board, 1, 6, "R")
	board.add_content("OB02", 1, 5, 1)
	board.goals = ["OB02"]
	track(board, [obstacle_goal("OB02", 3)])
	var grid: Dictionary = BoardSnapshot.piece_grid(board)
	var state: Variant = board.rng.state
	var moves: int = board.moves
	_find(board)
	assert_eq(BoardSnapshot.piece_grid(board), grid, "the board is unchanged")
	assert_eq(board.rng.state, state, "no seeded draw")
	assert_eq(board.moves, moves, "no move used")


func test_IR259_no_legal_swap_gives_kind_none_and_no_cells() -> void:
	var board: BoardModel = _board()
	var found: Dictionary = _find(board)
	assert_eq(String(found.get("kind", "")), "none")
	assert_eq((found.get("cells", []) as Array).size(), 0)


func test_IR259_locked_pieces_that_refuse_every_swap_count_as_no_legal_swap() -> void:
	var board: BoardModel = _board()
	_match_at(board, 1, 6, "R")
	for c in [[1, 6], [2, 6], [3, 6], [3, 7], [0, 6], [4, 6], [1, 5], [2, 5], [3, 5], [1, 7], [2, 7], [4, 7]]:
		board.add_content("OB03", int(c[0]), int(c[1]), 3)   # moss locks the pieces under it (IR-52)
	var found: Dictionary = _find(board)
	assert_eq(String(found.get("kind", "")), "none", "every swap that would make the match touches a locked piece")
