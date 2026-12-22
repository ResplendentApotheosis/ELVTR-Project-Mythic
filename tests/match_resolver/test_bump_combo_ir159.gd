# GUT tests for IR-159 (22 Dec 2026, OQ-246 default), the combos other than Crane + Crane (those are in test_crane_crane_ir27.gd):
# a pulled combo swap bumps the specials touching L after the combo has finished; a soft one is the plain combo. Test numbers are IR-159's.
# Coordinates are (x, y). API: tests/API_CONTRACT.md section 43. Check: run the GUT suite on res://tests/match_resolver.
extends "res://tests/helpers/bump_test_base.gd"


func _crane_firecracker(rocket_at: Array) -> BoardModel:
	var board: BoardModel = make_board(10, [Vector2i(7, 8)])
	BB.put(board, "GC", [[2, 6]])
	BB.put(board, "RF", [[2, 7]])
	BB.put(board, "B-", [rocket_at])
	return board


func test_IR159_T5_crane_plus_firecracker_pulled_bumps_only_what_touches_L() -> void:
	var diagonal: BoardModel = _crane_firecracker([1, 7])   # diagonal to L = (2,6)
	var e1: Array[BoardEvent] = pull(diagonal, Vector2i(2, 7), Vector2i(2, 6))
	assert_eq(EV.count(e1, "bump"), 0, "the Rocket at (1,7) is diagonal to L: no bump")
	var touching: BoardModel = _crane_firecracker([1, 6])
	var e2: Array[BoardEvent] = pull(touching, Vector2i(2, 7), Vector2i(2, 6))
	assert_eq(touching.moves, 9)
	assert_eq(bumps(e2), [[Vector2i(2, 6), Vector2i(1, 6), "rocket_row"]], "the Rocket at (1,6) is bumped")
	assert_eq(EV.count(e2, "blast"), 1, "the combo's one blast (IR-17, IR-91)")
	assert_gt(EV.index_of(e2, "rocket_fire"), EV.index_of(e2, "blast"), "the Rocket fires from the list after the combo")
	assert_eq(EV.cells_of(e2, "rocket_fire"), [Vector2i(1, 6)])
	var soft_board: BoardModel = _crane_firecracker([1, 6])
	var e3: Array[BoardEvent] = soft(soft_board, Vector2i(2, 7), Vector2i(2, 6))
	assert_eq(EV.count(e3, "bump"), 0, "soft: the plain combo")
	assert_eq(soft_board.get_kind(1, 6), "rocket_row", "the Rocket stays")


func test_IR159_T6_crane_plus_jade_orb_pulled_extra_crane_flies_after_the_last_converted_one() -> void:
	var board: BoardModel = make_board(10, [Vector2i(8, 0)])
	BB.put(board, "R", [[0, 8], [2, 7], [2, 1], [6, 1]])
	BB.put(board, "Y", [[0, 0], [8, 6]])
	BB.put(board, "B", [[0, 6], [8, 3]])
	BB.put(board, "G", [[4, 0], [4, 8]])
	BB.put(board, "O", [[4, 5]])
	BB.put(board, "RC", [[4, 4]])   # C, dragged onto the Orb: L = (4,5)
	BB.put(board, "BC", [[3, 5]])   # E touches L
	var events: Array[BoardEvent] = pull(board, Vector2i(4, 4), Vector2i(4, 5))
	assert_eq(board.moves, 9)
	assert_eq(bumps(events), [[Vector2i(4, 5), Vector2i(3, 5), "crane"]])
	var orb: BoardEvent = EV.of_type(events, "orb_fire")[0]
	assert_eq(EV.count(events, "crane_takeoff"), orb.cells.size() + 1, "converted Cranes + E; C and the Orb are used up")
	var offs: Array = takeoffs(events)
	assert_eq(offs[offs.size() - 1], Vector2i(3, 5), "E flies last")
	assert_gt(EV.index_of(events, "crane_target", orb.cells.size()), EV.index_of(events, "crane_landing", orb.cells.size() - 1), "E starts after the last converted Crane has landed")


func test_IR159_T7_orb_plus_orb_pulled_next_to_a_rocket_does_not_bump() -> void:
	var board: BoardModel = make_board(10)
	BB.put(board, "O", [[4, 4], [4, 5]])
	BB.put(board, "R-", [[3, 4]])
	var events: Array[BoardEvent] = pull(board, Vector2i(4, 5), Vector2i(4, 4))
	assert_eq(EV.count(events, "invalid_swap"), 0)
	assert_eq(EV.count(events, "bump"), 0, "IR-26 as before: no bump")
	assert_eq(EV.count(events, "rocket_fire"), 0, "the Rocket is cleared, not fired (IR-26)")
	assert_eq(board.moves, 9)


func test_IR159_rocket_plus_firecracker_pulled_bumps_a_touching_crane_after_the_combo() -> void:
	var board: BoardModel = make_board(10)
	BB.put(board, "R-", [[4, 4]])
	BB.put(board, "BF", [[4, 5]])
	BB.put(board, "GC", [[3, 4]])
	var events: Array[BoardEvent] = pull(board, Vector2i(4, 5), Vector2i(4, 4))   # the Firecracker is the dragged piece, L = (4,4)
	assert_eq(EV.count(events, "invalid_swap"), 0)
	assert_eq(BumpApi.cells(events), [Vector2i(3, 4)], "the Crane touching L is bumped (a combo that bumps)")
	assert_eq(board.moves, 9)
