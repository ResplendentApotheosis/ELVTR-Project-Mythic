# GUT tests for IR-53 (13 Dec 2026, OQ-162; CHANGED 18 Dec 2026, OQ-208, GDD row 162 option B): a special, combo or hero booster gives
# dew only if the cell where it STARTS had dew before it started; then EVERY playable cell it covers gets dew. Matches are unchanged.
# Test numbers (T3, T4 ...) are the numbered test cases of IR-53 in spec/interaction_rules.md. Boosters: tests/boosters/
# test_dew_boosters_ir53_ir36.gd. Crane + Crane dew: tests/match_resolver/test_crane_crane_ir27.gd.
# Pure logic. Check: run the GUT suite; every test here is named after IR-53.
extends "res://tests/helpers/goal_test_base.gd"

const OR := preload("res://tests/helpers/orb_rocket.gd")


func _board() -> BoardModel:
	var board: BoardModel = BB.blank()
	board.palette = BB.spread_palette()
	board.moves = 10
	return board


func _assert_dew_exactly(board: BoardModel, want: Array, why: String) -> void:
	var have: Array[Vector2i] = BB.dew_cells(board)
	assert_eq(have.size(), want.size(), "%s: %d cells have dew, got %s" % [why, want.size(), have])
	for c in want:
		assert_true(BB.has_dew(board, c.x, c.y), "%s: dew at %s" % [why, c])


func _union(lists: Array) -> Array:
	return EV.union(lists).keys()


# CHANGED 18 Dec 2026 (OQ-208, GDD row 162 option B): a special, combo or booster gives dew only if the cell where it STARTS had
# dew before it started; then every playable cell it covers gets dew. Every test below puts dew under the starting cell.
func test_IR53_T3_a_rocket_that_starts_on_dew_gives_its_whole_row_dew() -> void:
	var board: BoardModel = _board()
	BB.set_dew(board, 0, 2)
	BB.put(board, "R-", [[0, 2]])
	MatchResolver.tap(board, Vector2i(0, 2))
	_assert_dew_exactly(board, EV.row_cells(2), "row 2")
	assert_false(BB.has_dew(board, 5, 1) or BB.has_dew(board, 5, 3), "(5,1) and (5,3) are not covered")


func test_IR53_T4_dew_next_to_the_line_not_on_it_gives_no_dew() -> void:
	var board: BoardModel = _board()
	BB.set_dew(board, 5, 1)
	BB.put(board, "R-", [[0, 2]])
	MatchResolver.tap(board, Vector2i(0, 2))
	_assert_dew_exactly(board, [Vector2i(5, 1)], "no new dew")


func test_IR53_T5_starts_on_dew_covered_obstacle_cell_stays_correct() -> void:
	var board: BoardModel = _board()
	board.add_content("OB02", 5, 2, 2)
	BB.set_dew(board, 5, 2)
	BB.set_dew(board, 0, 2)
	BB.put(board, "R-", [[0, 2]])
	MatchResolver.tap(board, Vector2i(0, 2))
	assert_eq(board.content_hp(5, 2), 1, "bramble 1 layer")
	_assert_dew_exactly(board, EV.row_cells(2), "starts on dew: all 9 cells of row 2 (the bramble's cell already had it)")


func test_IR53_T5_without_dew_under_the_rocket_the_bramble_cells_dew_stays_and_nothing_new() -> void:
	var board: BoardModel = _board()
	board.add_content("OB02", 5, 2, 2)
	BB.set_dew(board, 5, 2)
	BB.put(board, "R-", [[0, 2]])
	MatchResolver.tap(board, Vector2i(0, 2))
	assert_eq(board.content_hp(5, 2), 1, "bramble 1 layer")
	_assert_dew_exactly(board, [Vector2i(5, 2)], "the Rocket starts on a bare cell: no new dew; (5,2) keeps its dew")


func test_IR53_T6_obstacle_and_drop_item_cells_in_the_line_get_dew() -> void:
	var board: BoardModel = _board()
	BB.set_dew(board, 0, 2)
	BB.put(board, "R-", [[0, 2]])
	BB.put(board, "H", [[4, 2]])
	board.add_content("OB02", 6, 2, 2)
	MatchResolver.tap(board, Vector2i(0, 2))
	assert_eq(board.content_hp(6, 2), 1, "the bramble takes one hit")
	_assert_dew_exactly(board, EV.row_cells(2), "all 9 cells of row 2, (4,2) and (6,2) included")
	assert_eq(BB.find_drop(board, "OB11"), [Vector2i(4, 2)] as Array[Vector2i], "the hatchling is still at (4,2), not collected")


func test_IR53_T7_goo_and_moss_in_the_line() -> void:
	var board: BoardModel = _board()
	BB.set_dew(board, 0, 2)
	BB.put(board, "R-", [[0, 2]])
	board.set_underlay(1, 2, "OB10", 1)
	board.set_overlay(2, 2, "OB03", 1)
	board.set_underlay(2, 2, "OB10", 1)
	board.set_underlay(4, 2, "OB10", 1)
	board.set_underlay(6, 2, "OB10", 2)
	board.set_overlay(7, 2, "OB03", 1)
	MatchResolver.tap(board, Vector2i(0, 2))
	_assert_dew_exactly(board, [Vector2i(0, 2), Vector2i(1, 2), Vector2i(3, 2), Vector2i(4, 2), Vector2i(5, 2), Vector2i(7, 2), Vector2i(8, 2)], "7 cells")
	assert_eq(board.overlay_hp(2, 2), 0, "(2,2): moss removed")
	assert_eq(board.underlay_id(2, 2), "OB10", "(2,2): goo untouched (IR-09)")
	assert_eq(board.underlay_hp(2, 2), 1, "(2,2): goo still hp 1")
	assert_eq(board.underlay_id(6, 2), "OB10", "(6,2): goo survives")
	assert_eq(board.underlay_hp(6, 2), 1, "(6,2): goo hp 2 -> 1")
	assert_eq(board.overlay_hp(7, 2), 0, "(7,2): moss removed")


func test_IR53_T8_jade_orb_tap_on_dew_gives_dew_to_every_cell_it_clears() -> void:
	var board: BoardModel = _board()
	BB.put(board, "O", [[0, 0]])
	BB.put(board, "R", [[4, 4], [4, 5], [7, 7]])
	BB.put(board, "Y", [[4, 3], [5, 4]])
	BB.set_dew(board, 0, 0)
	MatchResolver.tap(board, Vector2i(0, 0))
	_assert_dew_exactly(board, [Vector2i(0, 0), Vector2i(4, 4), Vector2i(4, 5), Vector2i(7, 7)], "the Orb's cell and every cell that held an R")
	assert_false(BB.has_dew(board, 4, 3) or BB.has_dew(board, 5, 4), "cells that held Y have none")


func test_IR53_T9_orb_plus_orb_either_swapped_cell_gives_the_whole_board_dew() -> void:
	# Dew under (1,8) only (dragged from), then (0,8) only (moved into): both give all 81; dew under (4,4) only gives none.
	for dew_cell in [Vector2i(1, 8), Vector2i(0, 8)]:
		var board: BoardModel = _board()
		BB.put(board, "O", [[0, 8], [1, 8]])
		BB.set_dew(board, dew_cell.x, dew_cell.y)
		MatchResolver.swap(board, Vector2i(1, 8), Vector2i(0, 8))
		assert_eq(BB.dew_cells(board).size(), 81, "dew under %s: all 81 cells have dew" % dew_cell)
	var other: BoardModel = _board()
	BB.put(other, "O", [[0, 8], [1, 8]])
	BB.set_dew(other, 4, 4)
	MatchResolver.swap(other, Vector2i(1, 8), Vector2i(0, 8))
	_assert_dew_exactly(other, [Vector2i(4, 4)], "dew under a cleared cell that is not a swapped cell: no new dew")


func test_IR53_T10_rocket_plus_rocket_either_swapped_cell_gives_row_and_column_dew() -> void:
	var seventeen: Array = _union([EV.row_cells(4), EV.col_cells(4)])
	for dew_cell in [Vector2i(4, 5), Vector2i(4, 4)]:
		var board: BoardModel = _board()
		BB.set_dew(board, dew_cell.x, dew_cell.y)
		BB.put(board, "R-", [[4, 4]])
		BB.put(board, "R|", [[4, 5]])
		MatchResolver.swap(board, Vector2i(4, 5), Vector2i(4, 4))
		_assert_dew_exactly(board, seventeen, "dew under %s: the 17 cells of row 4 and column 4" % dew_cell)
	var off: BoardModel = _board()
	BB.set_dew(off, 6, 4)
	BB.put(off, "R-", [[4, 4]])
	BB.put(off, "R|", [[4, 5]])
	MatchResolver.swap(off, Vector2i(4, 5), Vector2i(4, 4))
	_assert_dew_exactly(off, [Vector2i(6, 4)], "dew under (6,4), on the column but not a swapped cell: no new dew")


func test_IR53_T11_chain_the_set_off_special_uses_the_dew_made_before_its_turn() -> void:
	var board: BoardModel = _board()
	BB.set_dew(board, 0, 4)
	BB.put(board, "R-", [[0, 4]])
	BB.put(board, "B|", [[3, 4]])
	MatchResolver.tap(board, Vector2i(0, 4))
	_assert_dew_exactly(board, _union([EV.row_cells(4), EV.col_cells(3)]), "row 4 and column 3: 17 cells")


func test_IR53_T12_firecracker_next_to_dew_not_on_it_gives_no_dew() -> void:
	var board: BoardModel = _board()
	BB.set_dew(board, 4, 2)
	BB.put(board, "RF", [[4, 4]])
	var events: Array[BoardEvent] = MatchResolver.tap(board, Vector2i(4, 4))
	assert_eq(EV.count(events, "match"), 0, "no match forms")
	_assert_dew_exactly(board, [Vector2i(4, 2)], "FC next to dew")


func test_IR53_T13_firecracker_on_dew_gives_the_whole_3x3() -> void:
	var board: BoardModel = _board()
	BB.set_dew(board, 4, 4)
	BB.put(board, "RF", [[4, 4]])
	var events: Array[BoardEvent] = MatchResolver.tap(board, Vector2i(4, 4))
	assert_eq(EV.count(events, "blast"), 1, "one blast")
	assert_eq(EV.count(events, "match"), 0, "no match forms")
	_assert_dew_exactly(board, EV.rect_cells(3, 3, 5, 5), "the 9 cells (3-5, 3-5)")
	assert_false(BB.has_dew(board, 6, 4) or BB.has_dew(board, 5, 2), "(6,4) and (5,2) are not covered")


func test_IR53_T14_firecracker_then_a_cascade_match_on_dew() -> void:
	var board: BoardModel = _board()
	BB.set_dew(board, 4, 4)
	BB.put(board, "RF", [[4, 4]])
	BB.put(board, "R", [[6, 4], [7, 4], [5, 1]])
	var events: Array[BoardEvent] = MatchResolver.tap(board, Vector2i(4, 4))
	var want: Array = EV.rect_cells(3, 3, 5, 5)
	want.append(Vector2i(6, 4))
	want.append(Vector2i(7, 4))
	_assert_dew_exactly(board, want, "the 3x3 from the blast plus (6,4), (7,4) from the cascade match")
	assert_eq(EV.sequence(events, ["blast", "match", "fall", "refill"]),
		["blast", "fall", "refill", "match", "fall", "refill"], "events: blast, fall, refill, match, fall, refill (clear events not compared)")


func test_IR53_T15_firecracker_plus_firecracker_either_swapped_cell_gives_the_whole_5x5() -> void:
	for dew_cell in [Vector2i(4, 5), Vector2i(4, 4)]:
		var board: BoardModel = _board()
		BB.set_dew(board, dew_cell.x, dew_cell.y)
		BB.put(board, "RF", [[4, 4], [4, 5]])
		MatchResolver.swap(board, Vector2i(4, 5), Vector2i(4, 4))
		_assert_dew_exactly(board, EV.rect_cells(2, 2, 6, 6), "dew under %s: the 25 cells (2-6, 2-6)" % dew_cell)
		assert_false(BB.has_dew(board, 7, 6) or BB.has_dew(board, 6, 7), "(7,6) and (6,7) are not covered")
	var off: BoardModel = _board()
	BB.set_dew(off, 6, 6)
	BB.put(off, "RF", [[4, 4], [4, 5]])
	MatchResolver.swap(off, Vector2i(4, 5), Vector2i(4, 4))
	_assert_dew_exactly(off, [Vector2i(6, 6)], "dew under (6,6), inside the blast but not a swapped cell: no new dew")


func test_IR53_T16_orb_plus_rocket_each_converted_rocket_has_its_own_start_cell() -> void:
	var board: BoardModel = _board()
	BB.set_dew(board, 0, 3)
	BB.set_dew(board, 1, 2)
	BB.put(board, "O", [[8, 0]])
	BB.put(board, "R-", [[7, 0]])
	BB.put(board, "R", [[2, 0], [0, 2], [0, 3], [1, 5], [3, 5], [5, 6], [7, 6], [2, 7], [4, 8]])
	# CHANGED 17 Dec 2026 (OQ-202): directions are drawn, not copied; draws stubbed to row for all.
	assert_true(OR.stub(board, OR.all_of(OR.ROW)), "stub hook exists (API_CONTRACT section 32)")
	MatchResolver.swap(board, Vector2i(7, 0), Vector2i(8, 0))
	# The row 3 Rocket starts on (0,3), a dew cell: row 3 gets dew. The row 2 Rocket starts on (0,2), bare: none, although (1,2) has dew.
	_assert_dew_exactly(board, _union([EV.row_cells(3), [Vector2i(1, 2)]]), "the 9 cells of row 3 and (1,2): 10 cells")


func test_IR53_T16_orb_plus_rocket_dew_under_the_orb_or_the_swapped_rocket_cell_gives_none() -> void:
	for dew_cell in [Vector2i(8, 0), Vector2i(7, 0)]:
		var board: BoardModel = _board()
		BB.set_dew(board, dew_cell.x, dew_cell.y)
		BB.put(board, "O", [[8, 0]])
		BB.put(board, "R-", [[7, 0]])
		BB.put(board, "R", [[2, 0], [0, 2], [0, 3], [1, 5], [3, 5], [5, 6], [7, 6], [2, 7], [4, 8]])
		assert_true(OR.stub(board, OR.all_of(OR.ROW)), "stub hook exists (API_CONTRACT section 32)")
		MatchResolver.swap(board, Vector2i(7, 0), Vector2i(8, 0))
		_assert_dew_exactly(board, [dew_cell], "dew under %s (a used-up cell, not a starting cell): no Rocket gives dew" % dew_cell)


func test_IR53_T17_a_special_set_off_by_a_combo_is_separate_and_uses_its_own_start_cell() -> void:
	var board: BoardModel = _board()
	BB.set_dew(board, 4, 5)
	BB.put(board, "R-", [[4, 4]])
	BB.put(board, "R|", [[4, 5]])
	BB.put(board, "B|", [[7, 4]])
	MatchResolver.swap(board, Vector2i(4, 5), Vector2i(4, 4))
	_assert_dew_exactly(board, _union([EV.row_cells(4), EV.col_cells(4), EV.col_cells(7)]), "25 cells: row 4, column 4, column 7")



# ---- dew goal progress, no seed cells (IR-53 tests 28 to 30; rewritten 17 Dec 2026, count = the playable cells)

## 9x9 dew level; the harness gives dew to (1,1), (2,1), (3,1) as an opened gourd would (a level file cannot, IR-65); goal OB04 count 81.
func _seeded_level() -> Array:
	var board: BoardModel = _board()
	var seeds: Array = [Vector2i(1, 1), Vector2i(2, 1), Vector2i(3, 1)]
	var bare: Array = []
	for y in range(9):
		for x in range(9):
			if not seeds.has(Vector2i(x, y)):
				bare.append(Vector2i(x, y))
	BB.dew_level(board, bare)
	var t: Variant = track_dew(board, [obstacle_goal("OB04", 81)])
	return [board, t]


func test_IR53_T28_match_on_a_seed_spreads_to_the_match_and_the_goal_counts_each_cell_once() -> void:
	var pair: Array = _seeded_level()
	var board: BoardModel = pair[0]
	var t: Variant = pair[1]
	if t == null:
		return
	assert_eq(units(t, 0), 3, "3/81 at the start")
	BB.put(board, "R", [[3, 1], [4, 1], [5, 2]])
	MatchResolver.swap(board, Vector2i(5, 2), Vector2i(5, 1))
	assert_true(BB.has_dew(board, 4, 1) and BB.has_dew(board, 5, 1), "(4,1) and (5,1) get dew")
	assert_eq(BB.dew_cells(board).size(), 5, "5 cells have dew")
	assert_eq(units(t, 0), 5, "goal 5/81")


func test_IR53_T29_a_row_rocket_on_a_bare_cell_gives_none_and_on_a_dew_cell_gives_the_whole_row() -> void:
	var pair: Array = _seeded_level()
	var board: BoardModel = pair[0]
	var t: Variant = pair[1]
	if t == null:
		return
	BB.put(board, "R-", [[8, 1]])
	MatchResolver.tap(board, Vector2i(8, 1))
	assert_eq(BB.dew_cells(board).size(), 3, "the Rocket starts on a bare cell (8,1): no dew, although its line crosses (1,1) and (2,1)")
	assert_eq(units(t, 0), 3, "goal still 3/81")


func test_IR53_T29_a_row_rocket_on_a_dew_cell_gives_the_whole_row_dew() -> void:
	var pair: Array = _seeded_level()
	var board: BoardModel = pair[0]
	var t: Variant = pair[1]
	if t == null:
		return
	BB.put(board, "R-", [[3, 1]])
	MatchResolver.tap(board, Vector2i(3, 1))
	_assert_dew_exactly(board, EV.row_cells(1), "all 9 cells of row 1")
	assert_eq(units(t, 0), 9, "goal 9/81")


func test_IR53_T30_a_match_not_on_dew_gives_no_dew() -> void:
	var pair: Array = _seeded_level()
	var board: BoardModel = pair[0]
	var t: Variant = pair[1]
	if t == null:
		return
	BB.put(board, "R", [[5, 4], [6, 4], [7, 5]])
	MatchResolver.swap(board, Vector2i(7, 5), Vector2i(7, 4))
	assert_eq(BB.dew_cells(board).size(), 3, "no new dew")
	assert_eq(units(t, 0), 3, "goal still 3/81")
