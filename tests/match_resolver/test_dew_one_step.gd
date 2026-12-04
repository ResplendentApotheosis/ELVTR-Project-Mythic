# GUT tests for IR-53 (4 Dec 2026): a special or combo spreads dew ONE step from the dew present before it
# started (GDD rows 46 and 118): chain of set-off specials, Firecracker, 5x5, Orb + Rocket, Rocket + Rocket.
# Pure logic. Check: run the GUT suite; every test here is named after IR-53.
extends GutTest

const BB := preload("res://tests/helpers/board_builder.gd")
const EV := preload("res://tests/helpers/event_utils.gd")

const CROSS_4_4: Array[Vector2i] = [Vector2i(4, 4), Vector2i(3, 4), Vector2i(5, 4), Vector2i(4, 3), Vector2i(4, 5)]


func _board() -> BoardModel:
	var board: BoardModel = BB.blank()
	board.palette = BB.spread_palette()
	board.moves = 10
	return board


func _assert_dew_exactly(board: BoardModel, want: Array[Vector2i], why: String) -> void:
	var have: Array[Vector2i] = BB.dew_cells(board)
	assert_eq(have.size(), want.size(), "%s: %d cells have dew, got %s" % [why, want.size(), have])
	for c in want:
		assert_true(BB.has_dew(board, c.x, c.y), "%s: dew at %s" % [why, c])


func test_ir53_set_off_special_uses_the_dew_made_before_its_own_turn() -> void:
	var board: BoardModel = _board()
	BB.set_dew(board, 2, 4)
	BB.put(board, "R-", [[0, 4]])
	BB.put(board, "B|", [[3, 4]])
	MatchResolver.tap(board, Vector2i(0, 4))
	_assert_dew_exactly(board, [Vector2i(1, 4), Vector2i(2, 4), Vector2i(3, 4), Vector2i(3, 3), Vector2i(3, 5)], "chain")
	assert_false(BB.has_dew(board, 0, 4), "(0,4) has none")


func test_ir53_firecracker_next_to_dew_not_on_it_gives_no_dew() -> void:
	var board: BoardModel = _board()
	BB.set_dew(board, 4, 2)
	BB.put(board, "RF", [[4, 4]])
	MatchResolver.tap(board, Vector2i(4, 4))
	_assert_dew_exactly(board, [Vector2i(4, 2)], "FC next to dew")


func test_ir53_firecracker_on_dew_one_ring_for_both_blasts() -> void:
	var board: BoardModel = _board()
	BB.set_dew(board, 4, 4)
	BB.put(board, "RF", [[4, 4]])
	var events: Array[BoardEvent] = MatchResolver.tap(board, Vector2i(4, 4))
	assert_eq(EV.count(events, "blast"), 2, "two blasts")
	assert_eq(EV.count(events, "match"), 0, "no match forms")
	_assert_dew_exactly(board, CROSS_4_4, "FC on dew")
	for c in [Vector2i(3, 3), Vector2i(5, 3), Vector2i(3, 5), Vector2i(5, 5)]:
		assert_false(BB.has_dew(board, c.x, c.y), "corner %s has none: blast 2 does not build on blast 1's dew" % c)


func test_ir53_firecracker_dew_from_a_between_blast_match_does_not_feed_blast_2() -> void:
	var board: BoardModel = _board()
	BB.set_dew(board, 4, 4)
	BB.put(board, "RF", [[4, 4]])
	BB.put(board, "R", [[6, 4], [7, 4], [5, 1]])
	BB.put(board, "Y", [[5, 4]])
	var events: Array[BoardEvent] = MatchResolver.tap(board, Vector2i(4, 4))
	var want: Array[Vector2i] = [Vector2i(4, 4), Vector2i(3, 4), Vector2i(5, 4), Vector2i(4, 3), Vector2i(4, 5), Vector2i(6, 4), Vector2i(7, 4)]
	_assert_dew_exactly(board, want, "between-blast match")
	var i_b1: int = EV.index_of(events, "blast", 0)
	var i_match: int = EV.index_of(events, "match")
	var i_b2: int = EV.index_of(events, "blast", 1)
	assert_true(i_b1 >= 0 and i_match > i_b1 and i_b2 > i_match, "events: blast 1, then the cascade match, then blast 2")


func test_ir53_firecracker_plus_firecracker_one_ring_for_the_5x5() -> void:
	var board: BoardModel = _board()
	BB.set_dew(board, 6, 6)
	BB.put(board, "RF", [[4, 4], [4, 5]])
	MatchResolver.swap(board, Vector2i(4, 5), Vector2i(4, 4))
	_assert_dew_exactly(board, [Vector2i(6, 6), Vector2i(5, 6), Vector2i(6, 5)], "FC + FC")
	for c in [Vector2i(4, 6), Vector2i(5, 5), Vector2i(6, 4), Vector2i(7, 6), Vector2i(6, 7)]:
		assert_false(BB.has_dew(board, c.x, c.y), "no dew at %s" % c)


func test_ir53_orb_plus_rocket_one_before_for_all_converted_rockets() -> void:
	var board: BoardModel = _board()
	BB.set_dew(board, 5, 3)
	BB.set_dew(board, 1, 2)
	BB.put(board, "O", [[8, 0]])
	BB.put(board, "R-", [[7, 0]])
	BB.put(board, "R", [[2, 0], [0, 2], [0, 3], [1, 5], [3, 5], [5, 6], [7, 6], [2, 7], [4, 8]])
	MatchResolver.swap(board, Vector2i(7, 0), Vector2i(8, 0))
	var want: Array[Vector2i] = [Vector2i(1, 3), Vector2i(4, 3), Vector2i(5, 3), Vector2i(6, 3),
			Vector2i(0, 2), Vector2i(1, 2), Vector2i(2, 2), Vector2i(5, 2)]
	_assert_dew_exactly(board, want, "Orb + Rocket")
	for x in [4, 6]:
		assert_false(BB.has_dew(board, x, 2), "(%d,2) touches dew the row 3 Rocket of this same combo gave" % x)


func test_ir53_rocket_plus_rocket_one_ring_for_the_whole_combo() -> void:
	var board: BoardModel = _board()
	BB.set_dew(board, 6, 4)
	BB.put(board, "R-", [[4, 4]])
	BB.put(board, "R|", [[4, 5]])
	MatchResolver.swap(board, Vector2i(4, 5), Vector2i(4, 4))
	_assert_dew_exactly(board, [Vector2i(5, 4), Vector2i(6, 4), Vector2i(7, 4)], "Rocket + Rocket")
	assert_false(BB.has_dew(board, 4, 4), "(4,4) touches (5,4), which had no dew before the combo fired")


func test_ir53_special_set_off_by_a_combo_is_separate() -> void:
	var board: BoardModel = _board()
	BB.set_dew(board, 6, 4)
	BB.put(board, "R-", [[4, 4]])
	BB.put(board, "R|", [[4, 5]])
	BB.put(board, "B|", [[7, 4]])
	MatchResolver.swap(board, Vector2i(4, 5), Vector2i(4, 4))
	_assert_dew_exactly(board, [Vector2i(5, 4), Vector2i(6, 4), Vector2i(7, 4), Vector2i(7, 3), Vector2i(7, 5)], "set-off by combo")
