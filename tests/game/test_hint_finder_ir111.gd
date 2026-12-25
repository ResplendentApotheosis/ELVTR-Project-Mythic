# GUT tests for IR-111 (which swap the hint shows): the level's teaching swap while it is still legal, otherwise the hint finder.
# New API (tests/API_CONTRACT.md, section "IR-108 to IR-115"): class HintFinder, src/game/hint_finder.gd, static
# find(board: BoardModel, level: Dictionary = {}) -> Array[Vector2i]: [] when no legal swap, else the two cells (left/top first
# for a finder pick; hint_cells order for a teaching swap). It works on board.copy() and never touches the board or its rng.
# Boards: 9x9 unique fillers, so only the swaps the test builds are legal. match_at(x, y) puts three of a colour so that the
# swap (x+2, y) <-> (x+2, y+1) makes a row of 3 at (x..x+2, y). Check: run the GUT suite on res://tests/game.
extends "res://tests/helpers/goal_test_base.gd"

const NA := preload("res://tests/helpers/new_api.gd")
const PATH: String = "res://src/game/hint_finder.gd"


func _board() -> BoardModel:
	var board: BoardModel = BB.blank()
	board.palette = BB.spread_palette()
	return board


## Prepares a 3-match by one swap; returns that swap as [a, b].
func _match_at(board: BoardModel, x: int, y: int, tok: String = "R") -> Array:
	BB.put(board, tok, [[x, y], [x + 1, y], [x + 2, y + 1]])
	return [Vector2i(x + 2, y), Vector2i(x + 2, y + 1)]


func _bramble(board: BoardModel, cells: Array) -> void:
	for c in cells:
		board.add_content("OB02", int(c[0]), int(c[1]), 1)


func _goal(board: BoardModel, n: int = 6) -> void:
	board.goals = ["OB02"]
	track(board, [obstacle_goal("OB02", n)])


## CHANGED 21 Dec 2026: HintFinder.find returns {"kind": "swap"|"tap"|"none", "cells": [...]}. _find gives the cells of a swap hint.
func _find_full(board: BoardModel, level: Dictionary = {}) -> Dictionary:
	var r: Variant = NA.call_static(self, PATH, "find", [board, level])
	return r if r is Dictionary else {}


func _find(board: BoardModel, level: Dictionary = {}) -> Array:
	var r: Dictionary = _find_full(board, level)
	return r.get("cells", []) if r.get("kind", "") == "swap" else []


func _same_pair(got: Array, want: Array) -> bool:
	return got.size() == 2 and ((got[0] == want[0] and got[1] == want[1]) or (got[0] == want[1] and got[1] == want[0]))


func _expect(got: Array, want: Array, msg: String) -> void:
	assert_true(_same_pair(got, want), "%s: got %s, want %s" % [msg, got, want])


func _tut(teach: String, a: Array, b: Array) -> Dictionary:
	return {"tutorial": {"teach": teach, "hint_cells": [a, b]}}


# ---------------------------------------------------------------- the teaching swap

func test_IR111_tutorial_hint_cells_are_used_while_legal_even_if_a_higher_swap_exists() -> void:
	var board: BoardModel = _board()
	var high: Array = _match_at(board, 1, 1, "Y")
	var low: Array = _match_at(board, 1, 6, "R")
	var got: Array = _find(board, _tut("crane", [low[0].x, low[0].y], [low[1].x, low[1].y]))
	_expect(got, low, "the teaching swap, not the top-most one (%s)" % [high])


func test_IR111_tutorial_hint_not_legal_any_more_falls_back_to_the_finder() -> void:
	var board: BoardModel = _board()
	var high: Array = _match_at(board, 1, 2, "Y")
	_match_at(board, 1, 6, "R")
	var got: Array = _find(board, _tut("rocket", [0, 8], [1, 8]))   # two fillers: that swap makes nothing
	_expect(got, high, "the finder's top-most swap")


func test_IR111_tutorial_cells_under_moss_are_not_legal_so_the_finder_is_used() -> void:
	var board: BoardModel = _board()
	var top: Array = _match_at(board, 1, 2, "Y")
	var low: Array = _match_at(board, 1, 6, "R")
	board.set_overlay(top[0].x, top[0].y, "OB03", 1)
	var got: Array = _find(board, _tut("match", [top[0].x, top[0].y], [top[1].x, top[1].y]))
	_expect(got, low, "the locked swap is not shown; the finder uses the other one")
	assert_false(got.has(top[0]), "the hand never shows on a locked cell")


func test_IR111_crane_flag_comes_first_when_the_tutorial_swap_is_gone() -> void:
	var board: BoardModel = _board()
	_match_at(board, 1, 2, "Y")                        # a plain match, higher on the board
	BB.put(board, "R", [[4, 6], [5, 6], [4, 7], [5, 8]])   # swap (5,7)<->(5,8) makes a 2x2 and a Crane
	var got: Array = _find(board, _tut("crane", [0, 8], [1, 8]))
	_expect(got, [Vector2i(5, 7), Vector2i(5, 8)], "the swap that makes a Crane")


# ---------------------------------------------------------------- the finder (no tutorial)

func test_IR111_finder_prefers_the_swap_that_hits_more_goal_obstacles() -> void:
	var board: BoardModel = _board()
	var f: Array = _match_at(board, 1, 2, "Y")   # higher, hits 1 bramble
	var e: Array = _match_at(board, 1, 6, "R")   # lower, hits 2
	_bramble(board, [[1, 1], [1, 5], [2, 5]])
	_goal(board)
	_expect(_find(board), e, "E (2 hits) beats F (1 hit) (%s)" % [f])


func test_IR111_tie_on_hits_picks_the_top_most() -> void:
	var board: BoardModel = _board()
	var g: Array = _match_at(board, 1, 2, "Y")
	_match_at(board, 1, 6, "R")
	_bramble(board, [[1, 1], [2, 1], [1, 5], [2, 5]])
	_goal(board)
	_expect(_find(board), g, "2 and 2: the top-most")


func test_IR111_tie_on_hits_and_row_picks_the_left_most() -> void:
	var board: BoardModel = _board()
	var left: Array = _match_at(board, 1, 2, "Y")
	_match_at(board, 5, 2, "R")
	_bramble(board, [[1, 1], [2, 1], [5, 1], [6, 1]])
	_goal(board)
	_expect(_find(board), left, "same y: the left-most")


func test_IR111_no_swap_hits_a_goal_obstacle_picks_the_top_most_left_most_legal_swap() -> void:
	var board: BoardModel = _board()
	var top: Array = _match_at(board, 5, 3, "Y")
	_match_at(board, 1, 6, "R")
	_bramble(board, [[8, 8]])
	_goal(board, 1)
	_expect(_find(board), top, "nothing hits the goal: top-most")


func test_IR111_level_1_style_match_next_to_a_bramble_beats_a_match_in_the_middle() -> void:
	var board: BoardModel = _board()
	_match_at(board, 1, 2, "Y")                  # touches nothing, higher
	var c: Array = _match_at(board, 1, 6, "R")   # touches the bramble at (1,5)
	_bramble(board, [[1, 5]])
	_goal(board, 1)
	_expect(_find(board, _tut("match", [0, 8], [1, 8])), c, "C is shown")


func test_IR111_two_bramble_swaps_with_one_hit_each_top_most_wins() -> void:
	var board: BoardModel = _board()
	var upper: Array = _match_at(board, 1, 4, "R")
	_match_at(board, 1, 6, "Y")
	_bramble(board, [[1, 3], [1, 5]])
	_goal(board, 2)
	_expect(_find(board, _tut("match", [0, 8], [1, 8])), upper, "C' has the smaller y")


func test_IR111_same_board_same_answer_and_nothing_changes() -> void:
	var board: BoardModel = _board()
	_match_at(board, 1, 2, "Y")
	_match_at(board, 1, 6, "R")
	_bramble(board, [[1, 1], [1, 5]])
	_goal(board, 2)
	var grid: Dictionary = BoardSnapshot.piece_grid(board)
	var state: int = board.rng.state
	var moves: int = board.moves
	var a: Array = _find(board)
	var b: Array = _find(board)
	assert_eq(a, b, "deterministic")
	assert_eq(BoardSnapshot.piece_grid(board), grid, "the board is untouched (the finder runs on a copy)")
	assert_eq(board.rng.state, state, "no seeded draw used")
	assert_eq(board.moves, moves, "no move used")
	assert_eq(board.content_hp(1, 1), 1, "the bramble is untouched")


func test_IR111_no_legal_swap_gives_an_empty_answer() -> void:
	var board: BoardModel = _board()
	assert_eq(_find(board).size(), 0)


# ---------------------------------------------------------------- the real level files

func _attempt(id: int) -> LevelAttempt:
	var a: LevelAttempt = LevelLoader.load_file(LevelLoader.level_path(id), {"seed": 7})
	assert_not_null(a, "level %d loads" % id)
	return a


func _events_of(board: BoardModel, pair: Array) -> Array:
	if pair.size() != 2:
		return []
	var copy: BoardModel = board.copy()
	return MatchResolver.swap(copy, pair[0], pair[1])


func _count(events: Array, type: String, id: String = "") -> int:
	var n: int = 0
	for e in events:
		if e.type == type and (id == "" or String(e.data.get("id", "")) == id):
			n += 1
	return n


func _hint_pair(level: Dictionary) -> Array:
	var cells: Array = (level.get("tutorial", {}) as Dictionary).get("hint_cells", [])
	var out: Array = []
	for c in cells:
		out.append(Vector2i(int(c[0]), int(c[1])))
	return out


func test_IR111_level_1_hint_makes_a_match_that_hits_a_bramble() -> void:
	var a: LevelAttempt = _attempt(1)
	if a == null:
		return
	var got: Array = _find(a.board, a.level)
	assert_eq(got.size(), 2, "level 1 has a hint")
	if got.size() != 2:
		return
	var ev: Array = _events_of(a.board, got)
	assert_eq(_count(ev, "invalid_swap"), 0, "a legal swap")
	assert_gte(_count(ev, "hit", "OB02") + _count(ev, "obstacle_cleared", "OB02"), 1, "it hits a bramble")
	var tut: Array = _hint_pair(a.level)
	if tut.size() == 2 and _count(_events_of(a.board, tut), "invalid_swap") == 0:
		_expect(got, tut, "the file's hint cells are legal now, so they are shown")


func test_IR111_level_1_finder_alone_also_picks_a_bramble_swap() -> void:
	var a: LevelAttempt = _attempt(1)
	if a == null:
		return
	var level: Dictionary = a.level.duplicate(true)
	level.erase("tutorial")
	var got: Array = _find(a.board, level)
	assert_eq(got.size(), 2)
	if got.size() == 2:
		var ev: Array = _events_of(a.board, got)
		assert_gte(_count(ev, "hit", "OB02") + _count(ev, "obstacle_cleared", "OB02"), 1)


# ---------------------------------------------------------------- level 31 (was 4; the gourd tutorial moved, IR-198): a tap hint (CHANGED 21 Dec 2026, IR-111 "Tap hint")

func _tap_level(cells: Array = [[4, 4]]) -> Dictionary:
	return {"tutorial": {"teach": "tap_special", "hint_cells": cells}}


func test_IR111_level_31_file_gives_a_tap_hint_on_the_pinned_rocket() -> void:
	var a: LevelAttempt = _attempt(31)
	if a == null:
		return
	var r: Dictionary = _find_full(a.board, a.level)
	assert_eq(String(r.get("kind", "")), "tap", "level 31 teaches a tap (the file's teach is tap_special)")
	assert_eq(r.get("cells", []), [Vector2i(4, 4)], "one cell: the pinned Rocket")
	var copy: BoardModel = a.board.copy()
	var ev: Array = MatchResolver.tap(copy, Vector2i(4, 4))
	assert_gte(_count(ev, "gourd_opened"), 1, "tapping it opens a gourd")
	assert_eq(a.board.moves, 26, "the finder spent no move on the real board")


func test_IR111_tap_hint_while_the_cell_holds_a_special_on_a_synthetic_board() -> void:
	var board: BoardModel = _board()
	BB.put(board, "R", [[4, 4]])
	board.set_piece(4, 4, "rocket_row", "R")
	_match_at(board, 1, 6, "Y")
	var r: Dictionary = _find_full(board, _tap_level())
	assert_eq(String(r.get("kind", "")), "tap")
	assert_eq(r.get("cells", []), [Vector2i(4, 4)])


func test_IR111_tap_hint_falls_back_to_the_swap_finder_when_the_cell_no_longer_holds_a_special() -> void:
	var board: BoardModel = _board()
	var swap: Array = _match_at(board, 1, 6, "Y")   # (4,4) is a plain filler here
	var r: Dictionary = _find_full(board, _tap_level())
	assert_eq(String(r.get("kind", "")), "swap", "no special at (4,4): a swap hint")
	_expect(r.get("cells", []), swap, "the finder's swap")


func test_IR111_a_swap_hint_result_has_kind_swap_and_two_cells() -> void:
	var board: BoardModel = _board()
	var swap: Array = _match_at(board, 1, 6, "Y")
	var r: Dictionary = _find_full(board)
	assert_eq(String(r.get("kind", "")), "swap")
	_expect(r.get("cells", []), swap, "the only legal swap")


func test_IR111_no_legal_swap_gives_kind_none_with_no_cells() -> void:
	var r: Dictionary = _find_full(_board())
	assert_eq(String(r.get("kind", "")), "none")
	assert_eq((r.get("cells", []) as Array).size(), 0)


func test_IR111_level_31_without_usable_tap_cell_the_finder_picks_a_swap_that_opens_a_gourd() -> void:
	var a: LevelAttempt = _attempt(31)
	if a == null:
		return
	var level: Dictionary = a.level.duplicate(true)
	level["tutorial"] = {"teach": "rocket", "hint_cells": [[0, 0], [1, 0]]}   # corner cells: not a legal swap
	var got: Array = _find(a.board, level)
	assert_eq(got.size(), 2)
	if got.size() == 2:
		assert_gte(_count(_events_of(a.board, got), "gourd_opened"), 1, "a Rocket whose line passes a gourd")
