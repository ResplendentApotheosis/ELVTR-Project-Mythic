# GUT tests for IR-45 (13 Dec 2026, OQ-163, GDD row 163): a swapped two-special combo counts as ONE special (one hit per cell
# and per obstacle), but every special a combo converts or flies is its own special with its own fresh hit list.
# Test numbers (T4 ...) are the numbered test cases of IR-45. T1-T3 are in test_damage_and_obstacles.gd (test_ir45_*),
# T5 in test_combos.gd, T6 in test_crane_orb_ir94.gd, T7 in test_crane_crane_ir27.gd, T8 in test_crane_firecracker_ir91.gd.
# Pure logic. Check: run the GUT suite.
extends GutTest

const BB := preload("res://tests/helpers/board_builder.gd")
const EV := preload("res://tests/helpers/event_utils.gd")
const OR := preload("res://tests/helpers/orb_rocket.gd")


func test_IR45_T4_orb_plus_rocket_each_converted_rocket_is_its_own_special() -> void:
	# 9x9; Jade Orb (4,4), column Rocket (4,5); R only at (2,1), (2,7), (6,1) (R is the most common); Y (0,0), (8,8);
	# B (0,8); G (8,0); bramble with 3 layers at (2,4); every other cell holds a piece under moss hp 2 (not counted, not converted).
	var board: BoardModel = BB.blank()
	board.moves = 10
	board.palette = BB.spread_palette()
	BB.put(board, "R", [[2, 1], [2, 7], [6, 1]])
	BB.put(board, "Y", [[0, 0], [8, 8]])
	BB.put(board, "B", [[0, 8]])
	BB.put(board, "G", [[8, 0]])
	BB.put(board, "O", [[4, 4]])
	BB.put(board, "z|", [[4, 5]])
	board.add_content("OB02", 2, 4, 3)
	var keep: Dictionary = EV.to_set([Vector2i(2, 1), Vector2i(2, 7), Vector2i(6, 1), Vector2i(0, 0), Vector2i(8, 8), Vector2i(0, 8),
		Vector2i(8, 0), Vector2i(4, 4), Vector2i(4, 5), Vector2i(2, 4)])
	for y in range(9):
		for x in range(9):
			if not keep.has(Vector2i(x, y)):
				board.set_overlay(x, y, "OB03", 2)
	# CHANGED 17 Dec 2026 (OQ-202): directions are drawn, not copied; the stub (column for all 3) keeps the hit list below.
	assert_true(OR.stub(board, OR.all_of(OR.COL, 3)), "stub hook exists (API_CONTRACT section 32)")
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(4, 5), Vector2i(4, 4))
	var fires: Array = EV.of_type(events, "rocket_fire")
	assert_eq(EV.cells_of(events, "rocket_fire"), [Vector2i(2, 7), Vector2i(2, 1), Vector2i(6, 1)], "fire order (2,7), (2,1), (6,1)")
	for f in fires:
		assert_eq(f.kind, "rocket_col", "stubbed column draws")
	assert_eq(OR.draws(board), OR.all_of(OR.COL, 3), "one draw per converted Rocket")
	assert_eq(board.content_hp(2, 4), 1, "the two column-2 Rockets each hit the bramble once: 3 layers -> 1 (old rule: 2)")


func test_IR45_T1_rocket_rocket_crossing_cell_goo_is_hit_once() -> void:
	var board: BoardModel = BB.blank()
	board.moves = 10
	BB.put(board, "R-", [[4, 4]])
	BB.put(board, "R|", [[4, 5]])
	board.set_underlay(4, 4, "OB10", 2)
	MatchResolver.swap(board, Vector2i(4, 5), Vector2i(4, 4))
	assert_eq(board.underlay_hp(4, 4), 1, "covered by both lines, one hit for the combo")


func test_IR45_T2_firecracker_firecracker_hits_a_bramble_once() -> void:
	var board: BoardModel = BB.blank()
	board.moves = 10
	BB.put(board, "RF", [[4, 4], [4, 5]])
	board.add_content("OB02", 3, 3, 3)
	MatchResolver.swap(board, Vector2i(4, 5), Vector2i(4, 4))
	assert_eq(board.content_hp(3, 3), 2)


func test_IR45_T3_rocket_firecracker_hits_a_square_pillar_once() -> void:
	var board: BoardModel = BB.blank()
	board.moves = 10
	BB.put(board, "R-", [[5, 6]])
	BB.put(board, "RF", [[5, 5]])
	board.add_content("OB06", 3, 3, 3, 2, 2)
	MatchResolver.swap(board, Vector2i(5, 6), Vector2i(5, 5))
	assert_eq(board.content_hp(3, 3), 2)
