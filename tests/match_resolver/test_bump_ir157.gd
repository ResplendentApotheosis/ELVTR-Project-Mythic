# GUT tests for IR-157 (22 Dec 2026, OQ-244): a special pulled to 1.0 cell or more (swap flag bump = true) sets off the Rockets,
# Firecrackers and at most one Crane touching its landing cell L; a soft swap (no flag) works alone. Replaces the retired IR-96 tests.
# Test numbers (T1 ...) are the numbered test cases of IR-157. Event `bump`: cells = [L, bumped cell], data.kind = the piece kind.
# Coordinates are (x, y). API: tests/API_CONTRACT.md section 43. Check: run the GUT suite on res://tests/match_resolver.
extends "res://tests/helpers/bump_test_base.gd"

const ROW: String = "rocket_row"


## T1 board: row Rocket (4,4), plain P (5,4), Firecracker (5,5), the Firecracker touching L = (5,4) from below.
func _owner_example(moves: int = 10) -> BoardModel:
	var board: BoardModel = make_board(moves)
	BB.put(board, "R-", [[4, 4]])
	BB.put(board, "Y", [[5, 4]])
	BB.put(board, "BF", [[5, 5]])
	return board


func test_IR157_T1_soft_swap_rocket_fires_alone_firecracker_stays() -> void:
	var board: BoardModel = _owner_example()
	var events: Array[BoardEvent] = soft(board, Vector2i(4, 4), Vector2i(5, 4))
	assert_eq(EV.count(events, "invalid_swap"), 0, "accepted")
	assert_eq(EV.count(events, "bump"), 0, "no bump event")
	assert_eq(EV.cells_of(events, "rocket_fire"), [Vector2i(5, 4)], "the Rocket fires from its new cell")
	assert_true(EV.same_set(EV.to_set(EV.of_type(events, "rocket_fire")[0].cells), EV.to_set(EV.row_cells(4))), "all of row 4")
	assert_eq(EV.count(events, "blast"), 0, "the Firecracker does not blast")
	assert_eq(board.get_kind(5, 5), "firecracker", "the Firecracker is still on the board")
	assert_eq(board.moves, 9)


func test_IR157_T1_pulled_swap_also_sets_off_the_firecracker_once() -> void:
	var board: BoardModel = _owner_example()
	var events: Array[BoardEvent] = pull(board, Vector2i(4, 4), Vector2i(5, 4))
	assert_eq(EV.count(events, "invalid_swap"), 0)
	assert_eq(bumps(events), [[Vector2i(5, 4), Vector2i(5, 5), "firecracker"]], "one bump event (5,4) -> (5,5)")
	assert_eq(EV.cells_of(events, "rocket_fire"), [Vector2i(5, 4)])
	assert_eq(EV.blast_centres(events), [Vector2i(5, 5)], "one blast centred on (5,5), once (IR-17)")
	var blast: BoardEvent = EV.of_type(events, "blast")[0]
	assert_true(EV.same_set(EV.to_set(blast.cells), EV.to_set(EV.rect_cells(4, 4, 6, 6))), "3x3 on x 4-6, y 4-6")
	assert_lt(EV.index_of(events, "swap"), EV.index_of(events, "bump"), "swap first")
	assert_lt(EV.index_of(events, "bump"), EV.index_of(events, "rocket_fire"), "bump, then the dragged special's effect")
	var fall: int = EV.index_after(events, "fall", EV.index_of(events, "rocket_fire"))
	assert_true(fall != -1 and fall < EV.index_of(events, "blast"), "fall (and refill) between the Rocket and the Firecracker")
	assert_eq(board.moves, 9, "a bumped special uses no move")


# ---------------------------------------------------------------- T2 / T3 several touching, no chain

func _crowd() -> BoardModel:
	var board: BoardModel = make_board(10)
	BB.put(board, "BF", [[3, 5]])    # F, dragged up to L = (3,4)
	BB.put(board, "Y", [[3, 4]])
	BB.put(board, "R-", [[2, 4], [1, 4]])
	BB.put(board, "B|", [[4, 4]])
	BB.put(board, "GC", [[3, 3]])
	return board


func test_IR157_T2_several_touching_all_bumped_lowest_then_left_most_two_cells_away_not() -> void:
	var board: BoardModel = _crowd()
	var events: Array[BoardEvent] = pull(board, Vector2i(3, 5), Vector2i(3, 4))
	assert_eq(EV.count(events, "invalid_swap"), 0)
	assert_eq(BumpApi.cells(events), [Vector2i(2, 4), Vector2i(4, 4), Vector2i(3, 3)], "bump events: lowest, then left-most")
	assert_eq(bumps(events).map(func(p): return p[2]), [ROW, "rocket_col", "crane"])
	assert_false(BumpApi.cells(events).has(Vector2i(1, 4)), "the Rocket two cells away is not bumped")
	assert_eq(EV.blast_centres(events).slice(0, 1), [Vector2i(3, 4)], "F blasts first")
	assert_lt(EV.index_of(events, "blast"), EV.index_of(events, "rocket_fire"), "then the waiting list")
	assert_eq(EV.cells_of(events, "rocket_fire")[0], Vector2i(2, 4), "the first waiting special is the (2,4) Rocket")
	assert_eq(EV.count(events, "crane_takeoff"), 1, "the Crane flies")
	assert_eq(board.moves, 9)


func test_IR157_T3_a_bumped_special_does_not_bump_others() -> void:
	var board: BoardModel = _crowd()
	BB.put(board, "YF", [[4, 3]])    # touches the (4,4) Rocket, diagonal to L; covered by F's blast x 2-4, y 3-5
	var events: Array[BoardEvent] = pull(board, Vector2i(3, 5), Vector2i(3, 4))
	assert_eq(BumpApi.cells(events), [Vector2i(2, 4), Vector2i(4, 4), Vector2i(3, 3)], "no bump event for (4,3)")
	assert_gte(EV.count(events, "blast"), 2, "(4,3) still fires, as a set-off special (IR-41)")


# ---------------------------------------------------------------- T4 Jade Orb immune

func test_IR157_T4_jade_orb_touching_L_is_never_bumped() -> void:
	var board: BoardModel = make_board(10)
	BB.put(board, "R-", [[4, 4]])
	BB.put(board, "Y", [[5, 4]])
	BB.put(board, "O", [[5, 5]])
	var events: Array[BoardEvent] = pull(board, Vector2i(4, 4), Vector2i(5, 4))
	assert_eq(EV.count(events, "bump"), 0, "no bump event for the Orb")
	assert_eq(EV.count(events, "orb_fire"), 0)
	assert_eq(board.get_kind(5, 5), "orb", "the Orb stays on the board")


func test_IR157_T4_an_orb_in_the_line_is_set_off_by_the_line_not_the_bump() -> void:
	var board: BoardModel = make_board(10)
	BB.put(board, "R-", [[4, 4]])
	BB.put(board, "Y", [[5, 4]])
	BB.put(board, "O", [[1, 4]])
	var events: Array[BoardEvent] = pull(board, Vector2i(4, 4), Vector2i(5, 4))
	assert_eq(EV.count(events, "bump"), 0)
	assert_eq(EV.count(events, "orb_fire"), 1, "the row covers the Orb: set off as today (IR-41)")


# ---------------------------------------------------------------- T5 covered

func test_IR157_T5_a_special_under_moss_is_not_bumped() -> void:
	var board: BoardModel = _owner_example()
	board.set_overlay(5, 5, "OB03", 1)
	var events: Array[BoardEvent] = pull(board, Vector2i(4, 4), Vector2i(5, 4))
	assert_eq(EV.count(events, "bump"), 0, "covered: not bumped")
	assert_eq(board.get_kind(5, 5), "firecracker", "stays locked")
	assert_eq(board.overlay_hp(5, 5), 1, "the moss takes no hit from the bump")
	assert_eq(EV.count(events, "blast"), 0)


# ---------------------------------------------------------------- T6 not a pulled swap

func test_IR157_T6_a_tap_fires_alone() -> void:
	var board: BoardModel = _owner_example()
	var events: Array[BoardEvent] = MatchResolver.tap(board, Vector2i(4, 4))
	assert_eq(EV.count(events, "bump"), 0)
	assert_eq(board.get_kind(5, 5), "firecracker", "the Firecracker stays")


func test_IR157_T6_hoof_tap_bumps_nothing() -> void:
	var board: BoardModel = make_board(10)
	BB.put(board, "GC", [[4, 4]])
	BB.put(board, "BF", [[5, 4]])
	var events: Array[BoardEvent] = BoosterService.hoof_tap(board, Vector2i(4, 4))
	assert_eq(EV.count(events, "bump"), 0)
	assert_eq(EV.count(events, "blast"), 0, "no blast: the Crane flies alone (IR-36)")
	assert_eq(board.get_kind(5, 4), "firecracker")


func test_IR157_T6_a_fall_or_a_made_crane_bumps_nothing_even_with_the_flag_on_a_plain_piece() -> void:
	# A Firecracker falls next to a Rocket: R line (2,4), (3,4), (4,4) cleared; the Firecracker above (4,3) drops to (4,4).
	var fall: BoardModel = make_board(10)
	BB.put(fall, "R", [[2, 4], [3, 4], [4, 5]])
	BB.put(fall, "BF", [[4, 3]])
	BB.put(fall, "Y-", [[5, 4]])
	var e1: Array[BoardEvent] = pull(fall, Vector2i(4, 5), Vector2i(4, 4))
	assert_eq(EV.count(e1, "match"), 1)
	assert_eq(EV.count(e1, "bump"), 0, "a fall puts a Firecracker next to a Rocket: no bump")
	assert_eq(EV.count(e1, "blast") + EV.count(e1, "rocket_fire"), 0, "nothing fired")
	# A Crane made by a 2x2 next to a Rocket.
	var made: BoardModel = make_board(10)
	BB.put(made, "Y", [[1, 2], [2, 2], [1, 3], [2, 4]])
	BB.put(made, "R-", [[3, 3]])
	var e2: Array[BoardEvent] = pull(made, Vector2i(2, 4), Vector2i(2, 3))
	assert_eq(EV.of_type(e2, "special_created")[0].kind, "crane", "the 2x2 makes a Crane (IR-40)")
	assert_eq(EV.count(e2, "bump"), 0)
	assert_eq(EV.count(e2, "rocket_fire"), 0, "the Rocket stays")


# ---------------------------------------------------------------- T7 plain piece pulled

func test_IR157_T7_a_pulled_plain_piece_does_not_bump() -> void:
	var board: BoardModel = make_board(10)
	BB.put(board, "Y", [[4, 4]])
	BB.put(board, "R-", [[5, 4]])
	BB.put(board, "BF", [[4, 5]])    # touches A = (4,4)
	var events: Array[BoardEvent] = pull(board, Vector2i(4, 4), Vector2i(5, 4))
	assert_eq(EV.count(events, "invalid_swap"), 0)
	assert_eq(EV.count(events, "bump"), 0, "the dragged piece is plain")
	assert_eq(EV.cells_of(events, "rocket_fire"), [Vector2i(4, 4)], "the Rocket fires from (4,4) by IR-39")
	assert_eq(board.get_kind(4, 5), "firecracker", "the Firecracker is not in row 4 and stays")


# ---------------------------------------------------------------- T8 match first, then bump

func test_IR157_T8_match_first_then_bump() -> void:
	var board: BoardModel = make_board(10)
	BB.put(board, "R", [[2, 4], [3, 4], [4, 5]])
	BB.put(board, "BC", [[4, 4]])
	BB.put(board, "YF", [[5, 5]])
	var events: Array[BoardEvent] = pull(board, Vector2i(4, 4), Vector2i(4, 5))
	assert_eq(board.moves, 9)
	assert_eq(EV.count(events, "match"), 1, "the plain R that went to (4,4) completes the R line")
	assert_eq(bumps(events), [[Vector2i(4, 5), Vector2i(5, 5), "firecracker"]])
	var i_match: int = EV.index_of(events, "match")
	var i_bump: int = EV.index_of(events, "bump")
	var i_flight: int = EV.index_of(events, "crane_target")
	var i_blast: int = EV.index_of(events, "blast")
	assert_true(i_match < i_bump and i_bump < i_flight and i_flight < i_blast, "match, bump, C's flight, then the blast")
	assert_eq(EV.count(events, "crane_takeoff"), 1, "C flies once")


# ---------------------------------------------------------------- T9 edge and holes

func test_IR157_T9_edge_no_wrap_around_neighbour_above_bumped_hole_blocks() -> void:
	var edge: BoardModel = make_board(10)
	BB.put(edge, "R-", [[1, 4]])
	BB.put(edge, "Y", [[0, 4]])
	BB.put(edge, "BF", [[8, 4]])
	var e1: Array[BoardEvent] = pull(edge, Vector2i(1, 4), Vector2i(0, 4))
	assert_eq(EV.count(e1, "bump"), 0, "no wrap-around to (8,4)")
	var up: BoardModel = make_board(10)
	BB.put(up, "R-", [[1, 4]])
	BB.put(up, "Y", [[0, 4]])
	BB.put(up, "BF", [[0, 3]])
	var e2: Array[BoardEvent] = pull(up, Vector2i(1, 4), Vector2i(0, 4))
	assert_eq(bumps(e2), [[Vector2i(0, 4), Vector2i(0, 3), "firecracker"]], "(0,3) touches L: bumped")
	var hole: BoardModel = make_board(10)
	BB.put(hole, "#", [[0, 3]])
	BB.put(hole, "R-", [[1, 4]])
	BB.put(hole, "Y", [[0, 4]])
	BB.put(hole, "BF", [[0, 2]])
	var e3: Array[BoardEvent] = pull(hole, Vector2i(1, 4), Vector2i(0, 4))
	assert_eq(EV.count(e3, "bump"), 0, "nothing beyond a hole is reached")
	assert_eq(EV.count(e3, "blast"), 0)


# ---------------------------------------------------------------- T10 last move

func test_IR157_T10_last_move_win_is_declared_after_the_bumped_firecracker_fired() -> void:
	var board: BoardModel = _owner_example(1)
	board.add_content("OB02", 6, 6, 1)   # inside the Firecracker's 3x3, outside row 4
	board.goals = ["OB02"]
	track(board, [obstacle_goal("OB02", 1)])
	var events: Array[BoardEvent] = pull(board, Vector2i(4, 4), Vector2i(5, 4))
	assert_eq(board.moves, 0)
	assert_eq(EV.count(events, "bump"), 1)
	assert_eq(EV.count(events, "win"), 1)
	assert_eq(EV.count(events, "fail"), 0)
	assert_gt(EV.index_of(events, "win"), EV.index_of(events, "blast"), "win after the Firecracker has fired")
	assert_eq(MatchResolver.fire_finale(board).size(), 0, "0 finale Rockets (IR-57)")


# ---------------------------------------------------------------- T11 not taught, not hinted

func test_IR157_T11_no_tutorial_or_hint_names_the_bump() -> void:
	var dir: DirAccess = DirAccess.open("res://levels")
	var named: Array[String] = []
	if dir != null:
		for f in dir.get_files():
			if f.ends_with(".json") and FileAccess.get_file_as_string("res://levels/" + f).to_lower().contains("bump"):
				named.append(f)
	assert_eq(named, [], "no level file mentions a bump (no tutorial entry names it)")
	var board: BoardModel = _owner_example()
	var hint: Dictionary = HintFinder.find(board)
	for key in hint:
		assert_false(String(key).to_lower().contains("bump") or String(key).to_lower().contains("pull"), "hint key '%s' names no pull" % key)
	assert_false(hint.has("bump"), "the idle hint shows only the swap")
