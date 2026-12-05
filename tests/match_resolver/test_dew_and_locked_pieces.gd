# GUT tests for IR-53 (healing dew spreads) and IR-54 (pieces under an overlay are locked).
# API: tests/API_CONTRACT.md section 2b (dew targets). Dew is an underlay with id "OB04".
extends GutTest

const BB := preload("res://tests/helpers/board_builder.gd")
const EV := preload("res://tests/helpers/event_utils.gd")


# ---------------------------------------------------------------- IR-53

func test_ir53_match_on_dew_spreads_it_to_every_cell_of_the_match() -> void:
	var board: BoardModel = BB.blank()
	BB.set_dew(board, 3, 5)
	BB.put(board, "R", [[2, 5], [4, 5], [3, 6]])
	MatchResolver.swap(board, Vector2i(3, 6), Vector2i(3, 5))
	var dew: Array[Vector2i] = BB.dew_cells(board)
	assert_eq(dew.size(), 3, "exactly three dew cells")
	for c in [Vector2i(2, 5), Vector2i(3, 5), Vector2i(4, 5)]:
		assert_true(BB.has_dew(board, c.x, c.y), "dew at %s" % c)


func test_ir53_special_spreads_dew_one_ring_not_to_every_cleared_cell() -> void:
	# CHANGED 4 Dec 2026 (GDD row 46): dew under (5,2) only; row Rocket at (0,2) clears all of row 2.
	var board: BoardModel = BB.blank()
	board.palette = BB.spread_palette()
	BB.set_dew(board, 5, 2)
	BB.put(board, "R-", [[0, 2]])
	MatchResolver.tap(board, Vector2i(0, 2))
	var dew: Array[Vector2i] = BB.dew_cells(board)
	assert_eq(dew.size(), 3, "exactly 3 cells have dew")
	for c in [Vector2i(4, 2), Vector2i(5, 2), Vector2i(6, 2)]:
		assert_true(BB.has_dew(board, c.x, c.y), "dew at %s" % c)
	for x in [0, 1, 2, 3, 7, 8]:
		assert_false(BB.has_dew(board, x, 2), "no dew at (%d,2); (3,2) touches (4,2) but that dew is given by this same fire" % x)
	assert_false(BB.has_dew(board, 5, 1), "(5,1) is not covered")
	assert_false(BB.has_dew(board, 5, 3), "(5,3) is not covered")


func test_ir53_match_next_to_dew_does_not_spread_it() -> void:
	var board: BoardModel = BB.blank()
	BB.set_dew(board, 3, 6)
	BB.put(board, "R", [[2, 5], [4, 5], [3, 6]])
	MatchResolver.swap(board, Vector2i(3, 6), Vector2i(3, 5))
	assert_eq(BB.dew_cells(board), [Vector2i(3, 6)] as Array[Vector2i], "only the original dew cell has dew")


func test_ir53_crane_landing_on_the_last_dew_target_gives_it_dew() -> void:
	# 9x9, all 81 cells playable and targets (OQ-66); 80 have dew, (6,2) has none.
	var board: BoardModel = BB.blank()
	BB.put(board, "GC", [[1, 7]])
	BB.dew_level(board, [Vector2i(6, 2)])
	board.goals = ["OB04"]
	var events: Array[BoardEvent] = MatchResolver.tap(board, Vector2i(1, 7))
	assert_eq(EV.cells_of(events, "crane_landing"), [Vector2i(6, 2)], "the Crane lands on (6,2)")
	assert_true(BB.has_dew(board, 6, 2), "(6,2) has dew")
	assert_eq(BB.dew_targets_left(board), 0, "no target cell is left without dew")


func test_ir53_obstacle_drop_item_and_fragment_cells_in_the_ring_get_dew() -> void:
	# Dew under (5,2) only; lost hatchling (OB11) at (4,2); bramble 2 layers at (6,2); row Rocket at (0,2).
	var board: BoardModel = BB.blank()
	board.palette = BB.spread_palette()
	BB.set_dew(board, 5, 2)
	BB.put(board, "R-", [[0, 2]])
	BB.put(board, "H", [[4, 2]])
	board.add_content("OB02", 6, 2, 2)
	MatchResolver.tap(board, Vector2i(0, 2))
	assert_eq(board.content_hp(6, 2), 1, "the bramble takes one hit")
	for x in [4, 5, 6]:
		assert_true(BB.has_dew(board, x, 2), "dew at (%d,2)" % x)
	assert_eq(BB.find_drop(board, "OB11"), [Vector2i(4, 2)] as Array[Vector2i], "hatchling still at (4,2), not collected (IR-28)")
	assert_false(BB.has_dew(board, 7, 2), "(7,2) is not in the ring")


func test_ir53_fragment_drop_item_in_the_ring_is_not_destroyed_and_gets_dew() -> void:
	var board: BoardModel = BB.blank()
	board.palette = BB.spread_palette()
	BB.set_dew(board, 5, 2)
	BB.put(board, "R-", [[0, 2]])
	BB.put(board, "Q", [[6, 2]])
	MatchResolver.tap(board, Vector2i(0, 2))
	assert_true(BB.has_dew(board, 6, 2), "dew under the fragment's cell, which touches (5,2)")
	assert_eq(BB.find_drop(board, "fragment").size(), 1, "fragment not destroyed")


func test_ir53_dew_outside_the_area_still_counts_as_touching() -> void:
	# Dew under (5,2) and (2,1); (2,2) touches (2,1), above the row.
	var board: BoardModel = BB.blank()
	board.palette = BB.spread_palette()
	BB.set_dew(board, 5, 2)
	BB.set_dew(board, 2, 1)
	BB.put(board, "R-", [[0, 2]])
	MatchResolver.tap(board, Vector2i(0, 2))
	for c in [Vector2i(2, 2), Vector2i(4, 2), Vector2i(5, 2), Vector2i(6, 2), Vector2i(2, 1)]:
		assert_true(BB.has_dew(board, c.x, c.y), "dew at %s" % c)
	assert_eq(BB.dew_cells(board).size(), 5, "5 cells with dew in total")


func test_ir53_special_that_clears_no_piece_on_dew_gives_no_dew() -> void:
	# Dew under (5,1) only; (5,2) touches it but the Rocket cleared no piece on a dew cell.
	var board: BoardModel = BB.blank()
	board.palette = BB.spread_palette()
	BB.set_dew(board, 5, 1)
	BB.put(board, "R-", [[0, 2]])
	MatchResolver.tap(board, Vector2i(0, 2))
	assert_eq(BB.dew_cells(board), [Vector2i(5, 1)] as Array[Vector2i], "no new dew")


func test_ir53_dew_under_a_bramble_only_gives_no_dew() -> void:
	# The bramble cell is covered but holds no piece, so nothing spreads although (4,2), (6,2) touch it.
	var board: BoardModel = BB.blank()
	board.palette = BB.spread_palette()
	board.add_content("OB02", 5, 2, 2)
	BB.set_dew(board, 5, 2)
	BB.put(board, "R-", [[0, 2]])
	MatchResolver.tap(board, Vector2i(0, 2))
	assert_eq(board.content_hp(5, 2), 1, "bramble 1 layer")
	assert_eq(BB.dew_cells(board), [Vector2i(5, 2)] as Array[Vector2i], "no new dew")


func test_ir53_orb_tap_spreads_one_ring_over_the_cells_it_clears() -> void:
	# Dew under (4,4), which holds R; R is most common; other R at (4,5) and (7,7); Y at (4,3) and (5,4); Orb at (0,0).
	var board: BoardModel = BB.blank()
	board.palette = BB.spread_palette()
	board.moves = 10
	BB.put(board, "O", [[0, 0]])
	BB.put(board, "R", [[4, 4], [4, 5], [7, 7]])
	BB.put(board, "Y", [[4, 3], [5, 4]])
	BB.set_dew(board, 4, 4)
	MatchResolver.tap(board, Vector2i(0, 0))
	assert_true(BB.has_dew(board, 4, 4), "dew at (4,4)")
	assert_true(BB.has_dew(board, 4, 5), "dew at (4,5), which touches (4,4)")
	assert_false(BB.has_dew(board, 7, 7), "no dew at (7,7): it touches no dew")
	assert_false(BB.has_dew(board, 4, 3), "(4,3) not covered: the Orb clears only R")
	assert_false(BB.has_dew(board, 5, 4), "(5,4) not covered")


func test_ir53_orb_orb_spreads_one_ring_over_the_whole_board() -> void:
	var board: BoardModel = BB.blank()
	board.palette = BB.spread_palette()
	board.moves = 10
	BB.put(board, "O", [[0, 8], [1, 8]])
	BB.set_dew(board, 4, 4)
	MatchResolver.swap(board, Vector2i(1, 8), Vector2i(0, 8))
	var want: Array[Vector2i] = [Vector2i(4, 4), Vector2i(3, 4), Vector2i(5, 4), Vector2i(4, 3), Vector2i(4, 5)]
	assert_eq(BB.dew_cells(board).size(), 5, "exactly 5 cells have dew")
	for c in want:
		assert_true(BB.has_dew(board, c.x, c.y), "dew at %s" % c)


func test_ir53_crane_landing_on_an_uncovered_dew_target_clears_the_piece_and_gives_dew() -> void:
	# OQ-49 B: the only cell without dew is (6,2), holding Y; no other goal.
	var board: BoardModel = BB.blank()
	BB.put(board, "GC", [[1, 7]])
	BB.put(board, "Y", [[6, 2]])
	BB.dew_level(board, [Vector2i(6, 2)])
	board.goals = ["OB04"]
	var events: Array[BoardEvent] = MatchResolver.tap(board, Vector2i(1, 7))
	assert_eq(EV.cells_of(events, "crane_landing"), [Vector2i(6, 2)])
	assert_true(EV.cleared(events).has(Vector2i(6, 2)), "Y is cleared")
	assert_true(BB.has_dew(board, 6, 2), "(6,2) has dew")
	assert_eq(BB.dew_targets_left(board), 0, "dew goal complete")
	assert_eq(board.get_color(6, 2), BB.filler_color(6, 1), "(6,2) refilled by the piece from (6,1)")


func _goo_dew_match_board(goo_hp: int) -> BoardModel:
	# Dew under (3,5); goo under (4,5). The R swap makes the 3-match (2,5),(3,5),(4,5).
	var board: BoardModel = BB.blank()
	board.palette = BB.spread_palette()
	BB.set_dew(board, 3, 5)
	board.set_underlay(4, 5, "OB10", goo_hp)
	BB.put(board, "R", [[2, 5], [4, 5], [3, 6]])
	return board


func test_ir53_goo_that_survives_its_hit_blocks_the_dew() -> void:
	# OQ-56 A: goo hp 2 -> 1, so (4,5) gets no dew this time.
	var board: BoardModel = _goo_dew_match_board(2)
	MatchResolver.swap(board, Vector2i(3, 6), Vector2i(3, 5))
	assert_true(BB.has_dew(board, 2, 5), "dew at (2,5)")
	assert_true(BB.has_dew(board, 3, 5), "dew at (3,5)")
	assert_eq(board.underlay_id(4, 5), "OB10", "(4,5) still holds goo")
	assert_eq(board.underlay_hp(4, 5), 1, "goo hp 2 -> 1")
	assert_false(BB.has_dew(board, 4, 5), "no dew at (4,5)")


func test_ir53_goo_removed_by_the_hit_lets_the_dew_in() -> void:
	var board: BoardModel = _goo_dew_match_board(1)
	MatchResolver.swap(board, Vector2i(3, 6), Vector2i(3, 5))
	assert_true(BB.has_dew(board, 2, 5), "dew at (2,5)")
	assert_true(BB.has_dew(board, 3, 5), "dew at (3,5)")
	assert_true(BB.has_dew(board, 4, 5), "goo at (4,5) removed, so (4,5) has dew")


func test_ir53_rocket_over_goo_moss_and_dew_cells() -> void:
	# CHANGED 4 Dec 2026: ring cells only. Dew under (5,2), (2,1) and (7,3); row Rocket at (0,2).
	var board: BoardModel = BB.blank()
	board.palette = BB.spread_palette()
	for c in [[5, 2], [2, 1], [7, 3]]:
		BB.set_dew(board, c[0], c[1])
	BB.put(board, "R-", [[0, 2]])
	board.set_underlay(1, 2, "OB10", 1)
	board.set_overlay(2, 2, "OB03", 1)
	board.set_underlay(2, 2, "OB10", 1)
	board.set_underlay(4, 2, "OB10", 1)
	board.set_underlay(6, 2, "OB10", 2)
	board.set_overlay(7, 2, "OB03", 1)
	MatchResolver.tap(board, Vector2i(0, 2))
	assert_eq(board.underlay_id(1, 2), "", "(1,2): goo removed")
	assert_false(BB.has_dew(board, 1, 2), "(1,2): no dew (touches none)")
	assert_eq(board.overlay_hp(2, 2), 0, "(2,2): moss removed")
	assert_eq(board.underlay_id(2, 2), "OB10", "(2,2): the goo under the moss is untouched (IR-09)")
	assert_eq(board.underlay_hp(2, 2), 1, "(2,2): goo still hp 1")
	assert_false(BB.has_dew(board, 2, 2), "(2,2): no dew (goo blocks it, although (2,1) touches)")
	assert_false(BB.has_dew(board, 3, 2), "(3,2): no dew")
	assert_true(BB.has_dew(board, 4, 2), "(4,2): goo removed, dew")
	assert_true(BB.has_dew(board, 5, 2), "(5,2): dew as before")
	assert_eq(board.underlay_id(6, 2), "OB10", "(6,2): goo survives")
	assert_eq(board.underlay_hp(6, 2), 1, "(6,2): goo hp 2 -> 1")
	assert_false(BB.has_dew(board, 6, 2), "(6,2): no dew")
	assert_eq(board.overlay_hp(7, 2), 0, "(7,2): moss removed")
	assert_true(BB.has_dew(board, 7, 2), "(7,2): dew, it touches (7,3)")
	assert_false(BB.has_dew(board, 8, 2), "(8,2): no dew")


# ---------------------------------------------------------------- IR-54

func test_ir54_covered_piece_is_locked_for_swaps() -> void:
	var board: BoardModel = BB.blank()
	board.moves = 10
	BB.put(board, "R", [[4, 4]])
	BB.put(board, "Y", [[4, 5]])
	board.set_overlay(4, 4, "OB03", 1)
	var before: String = BB.snapshot(board)
	var e1: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(4, 5), Vector2i(4, 4))
	var e2: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(4, 4), Vector2i(4, 5))
	assert_eq(BB.snapshot(board), before, "board unchanged")
	assert_eq(board.moves, 10, "no move used")
	assert_eq(EV.count(e1, "invalid_swap"), 1)
	assert_eq(EV.count(e2, "invalid_swap"), 1)


func test_ir54_cell_under_a_surviving_overlay_refills_and_the_new_piece_is_locked() -> void:
	var board: BoardModel = BB.blank()
	board.moves = 10
	BB.put(board, "R-", [[0, 3]])
	BB.put(board, "Y", [[6, 3]])
	board.set_overlay(6, 3, "OB03", 2)
	MatchResolver.tap(board, Vector2i(0, 3))
	assert_eq(board.moves, 9)
	assert_eq(board.overlay_hp(6, 3), 1, "moss hp 2 -> 1")
	assert_eq(board.get_color(6, 3), BB.filler_color(6, 2), "(6,3) now holds the piece that was at (6,2)")
	var before: String = BB.snapshot(board)
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(6, 3), Vector2i(6, 4))
	assert_eq(BB.snapshot(board), before, "the piece that fell in is covered too, so it can't be swapped")
	assert_eq(EV.count(events, "invalid_swap"), 1)


func test_ir54_covered_piece_does_not_fall() -> void:
	var board: BoardModel = BB.blank()
	BB.put(board, "G", [[4, 3]])
	board.set_overlay(4, 3, "OB03", 2)
	BB.put(board, "X", [[4, 6], [4, 7], [4, 8]])
	MatchResolver.settle(board)
	assert_eq(board.get_color(4, 3), "G", "G is still at (4,3)")
	assert_eq(board.overlay_hp(4, 3), 2, "under moss hp 2")




func test_ir54_match_through_a_covered_piece_hits_the_overlay_once_and_the_cell_refills_covered() -> void:
	var board: BoardModel = BB.blank()
	board.moves = 10
	BB.put(board, "R", [[2, 4], [3, 4], [4, 5]])
	BB.put(board, "Y", [[4, 4]])
	board.set_overlay(3, 4, "OB03", 2)
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(4, 5), Vector2i(4, 4))
	var cleared: Dictionary = EV.cleared(events)
	for c in [Vector2i(2, 4), Vector2i(3, 4), Vector2i(4, 4)]:
		assert_true(cleared.has(c), "match cell %s cleared" % c)
	assert_eq(board.overlay_hp(3, 4), 1, "one hit on the moss, although (2,4) and (4,4) also touch it")
	assert_eq(board.get_color(3, 4), BB.filler_color(3, 3), "(3,4) holds the piece that was at (3,3), under moss hp 1")


func test_ir54_cell_below_a_locked_piece_is_filled_by_a_diagonal_slide() -> void:
	var board: BoardModel = BB.blank()
	BB.put(board, "G", [[4, 3]])
	board.set_overlay(4, 3, "OB03", 2)
	BB.put(board, "X", [[4, 4]])
	MatchResolver.settle(board)
	assert_eq(board.get_color(4, 3), "G", "G is still at (4,3)")
	assert_eq(board.overlay_hp(4, 3), 2, "under moss hp 2")
	assert_eq(board.get_color(4, 4), BB.filler_color(3, 3), "(4,4) is filled from (3,3) by a diagonal slide")
	assert_eq(BB.empty_cells(board).size(), 0, "no playable cell is empty")


func test_ir54_special_under_an_overlay_is_locked_no_swap_no_tap_no_fall() -> void:
	# OQ-57 A. Red row Rocket under moss hp 1 at (2,6); Y at (3,6).
	var board: BoardModel = BB.blank()
	board.palette = BB.spread_palette()
	board.moves = 10
	BB.put(board, "R-", [[2, 6]])
	BB.put(board, "Y", [[3, 6]])
	board.set_overlay(2, 6, "OB03", 1)
	var before: String = BB.snapshot(board)
	var e1: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(3, 6), Vector2i(2, 6))
	assert_eq(EV.count(e1, "invalid_swap"), 1, "swap refused")
	var e2: Array[BoardEvent] = MatchResolver.tap(board, Vector2i(2, 6))
	assert_eq(EV.count(e2, "rocket_fire"), 0, "tap does nothing")
	assert_eq(BB.snapshot(board), before, "board unchanged")
	assert_eq(board.moves, 10)
	BB.put(board, "X", [[2, 7]])
	MatchResolver.settle(board)
	assert_eq(board.get_kind(2, 6), "rocket_row", "the Rocket does not fall")
	assert_eq(board.overlay_hp(2, 6), 1)


func test_ir54_covered_special_is_set_off_by_another_special() -> void:
	# OQ-57 A. Red row Rocket under moss hp 1 at (2,6); a column Rocket tapped at (2,0).
	var board: BoardModel = BB.blank()
	board.palette = BB.spread_palette()
	board.moves = 10
	BB.put(board, "R-", [[2, 6]])
	BB.put(board, "B|", [[2, 0]])
	board.set_overlay(2, 6, "OB03", 1)
	var events: Array[BoardEvent] = MatchResolver.tap(board, Vector2i(2, 0))
	assert_eq(board.overlay_hp(2, 6), 0, "the moss at (2,6) is removed by the column Rocket")
	var fires: Array = EV.of_type(events, "rocket_fire")
	assert_eq(fires.size(), 2, "the column Rocket, then the set-off red Rocket")
	if fires.size() == 2:
		assert_eq(fires[0].kind, "rocket_col")
		assert_eq(fires[1].kind, "rocket_row")
		assert_eq(fires[1].cell, Vector2i(2, 6), "fires from (2,6)")
		assert_true(EV.same_set(EV.to_set(fires[1].cells), EV.to_set(EV.row_cells(6))), "along row 6")


func test_ir54_covered_special_is_not_matched_by_colour() -> void:
	# Replaces (5 Dec 2026, OQ-131) "covered special can be matched by colour and fires from its cell".
	# Row Rocket under moss hp 2 at (2,6); R at (1,6),(3,6); Y at (4,6); R at (4,7). Swap (4,7)->(4,6).
	var board: BoardModel = BB.blank()
	board.palette = BB.spread_palette()
	board.moves = 10
	BB.put(board, "R-", [[2, 6]])
	BB.put(board, "R", [[1, 6], [3, 6], [4, 7]])
	BB.put(board, "Y", [[4, 6]])
	board.set_overlay(2, 6, "OB03", 2)
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(4, 7), Vector2i(4, 6))
	assert_eq(events.size(), 1, "no match through (2,6): one invalid_swap event")
	if events.size() == 1:
		assert_eq(events[0].type, "invalid_swap")
	assert_eq(board.moves, 10, "moves unchanged")
	assert_eq(board.get_kind(2, 6), "rocket_row", "the Rocket stays")
	assert_eq(board.overlay_hp(2, 6), 2, "moss hp 2 unchanged")


func test_ir54_adjacent_match_hits_the_moss_but_does_not_set_off_the_covered_special() -> void:
	# Row Rocket under moss hp 1 at (2,6); G at (1,5),(3,5); Y at (2,5); G at (2,4). Swap (2,4)->(2,5).
	var board: BoardModel = BB.blank()
	board.palette = BB.spread_palette()
	board.moves = 10
	BB.put(board, "R-", [[2, 6]])
	BB.put(board, "G", [[1, 5], [3, 5], [2, 4]])
	BB.put(board, "Y", [[2, 5]])
	board.set_overlay(2, 6, "OB03", 1)
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(2, 4), Vector2i(2, 5))
	assert_eq(EV.count(events, "match"), 1, "the G 3-match")
	assert_eq(board.overlay_hp(2, 6), 0, "the moss at (2,6) is removed by the adjacent match (IR-14)")
	assert_eq(board.get_kind(2, 6), "rocket_row", "the Rocket is not set off and stays, now uncovered")
	assert_eq(EV.count(events, "rocket_fire"), 0, "no Rocket fire")
	var swap2: Array[BoardEvent] = MatchResolver.tap(board, Vector2i(2, 6))
	assert_eq(EV.count(swap2, "rocket_fire"), 1, "uncovered, it can be tapped")
