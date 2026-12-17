# GUT tests for IR-103 (water gourd, working ID OB17; owner decisions 15-16 Dec 2026, GDD rows 170-172): a one-cell
# content obstacle with 1 hit; matches never damage it; a special hit opens it. Test numbers (T1 ...) are the numbered
# test cases of IR-103 in spec/interaction_rules.md; T9 (validator) is in tests/level_loader/test_gourd_level_files.gd.
# What happens after it opens (the dew diamond) is IR-105: tests/obstacles/test_ir105_gourd_opening.gd.
# PROVISIONAL readings written to the spec's default (each test names its OQ): OQ-186 / OQ-193 (Jade Orb), OQ-187 (boosters).
# API: tests/API_CONTRACT.md section 31 (event `gourd_opened`, content id from src/obstacles/ob17_water_gourd.gd).
# Check: run the obstacle tests.
extends "res://tests/helpers/gourd_test_base.gd"

const OR := preload("res://tests/helpers/orb_rocket.gd")


func test_IR103_T1_matches_never_damage_it_even_cascade_matches_touching_it() -> void:
	# Gourd (4,4). R at (3,3), (3,5), (2,4); G at (3,4), (1,4), (3,1). Swap (2,4)->(3,4): R 3-match (3,3),(3,4),(3,5) next to
	# the gourd. Column 3 falls by 3 so the G from (3,1) lands on (3,4): the cascade G 3-match (1,4),(2,4),(3,4) touches it too.
	var board: BoardModel = gourd_board()
	BB.put(board, "R", [[3, 3], [3, 5], [2, 4]])
	BB.put(board, "G", [[3, 4], [1, 4], [3, 1]])
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(2, 4), Vector2i(3, 4))
	assert_eq(EV.count(events, "invalid_swap"), 0, "the swap is accepted")
	assert_gte(EV.count(events, "match"), 2, "the R match and the cascade G match both happened")
	assert_true(is_closed(board, 4, 4), "the gourd still has 1 hit left and is closed")
	assert_eq(EV.count(events, "gourd_opened"), 0, "no opened event")
	assert_eq(BB.dew_cells(board).size(), 0, "no cell has dew")


func test_IR103_T2_a_rocket_opens_it_and_no_piece_is_cleared_in_its_cell() -> void:
	var board: BoardModel = gourd_board()
	BB.put(board, "R-", [[0, 4]])
	var events: Array[BoardEvent] = MatchResolver.tap(board, Vector2i(0, 4))
	assert_eq(EV.count(events, "rocket_fire"), 1, "row 4 is fired (IR-16)")
	assert_eq(opened_cells(events), [Vector2i(4, 4)], "one `gourd_opened` event at (4,4)")
	assert_true(is_open(board, 4, 4), "the gourd is open (gone)")
	var cleared: Dictionary = EV.cleared(events)
	assert_false(cleared.has(Vector2i(4, 4)), "no piece is cleared in (4,4): it held none")
	for x in [0, 1, 2, 3, 5, 6, 7, 8]:
		assert_true(cleared.has(Vector2i(x, 4)), "(%d,4) cleared" % x)


func test_IR103_T3_a_firecracker_opens_it_only_when_its_3x3_covers_the_cell() -> void:
	var far: BoardModel = gourd_board()
	BB.put(far, "RF", [[4, 6]])
	var e1: Array[BoardEvent] = MatchResolver.tap(far, Vector2i(4, 6))
	assert_eq(EV.count(e1, "blast"), 1)
	assert_true(is_closed(far, 4, 4), "Firecracker at (4,6): its 3x3 (x 3-5, y 5-7) does not cover (4,4)")
	assert_eq(EV.count(e1, "gourd_opened"), 0)
	var near: BoardModel = gourd_board()
	BB.put(near, "RF", [[4, 5]])
	var e2: Array[BoardEvent] = MatchResolver.tap(near, Vector2i(4, 5))
	assert_true(is_open(near, 4, 4), "Firecracker at (4,5): its 3x3 (x 3-5, y 4-6) covers (4,4)")
	assert_eq(opened_cells(e2), [Vector2i(4, 4)])


func test_IR103_T4_a_crane_landing_opens_it_and_finishes_the_dew_goal() -> void:
	# 9x9, all playable; only goal OB04 count 81; the harness gives dew to every cell except (4,4), the gourd's cell (80/81).
	var board: BoardModel = gourd_board()
	BB.dew_level(board, [Vector2i(4, 4)])
	BB.put(board, "GC", [[0, 0]])
	board.goals = ["OB04"]
	var t: Variant = track_dew(board, [obstacle_goal("OB04", 81)])
	if t == null:
		return
	assert_eq(units(t, 0), 80, "80/81 before the Crane flies")
	var events: Array[BoardEvent] = MatchResolver.tap(board, Vector2i(0, 0))
	assert_eq(EV.cells_of(events, "crane_target"), [Vector2i(4, 4)], "the only uncovered dew target is the closed gourd's cell (IR-49)")
	assert_eq(EV.cells_of(events, "crane_landing"), [Vector2i(4, 4)])
	assert_eq(opened_cells(events), [Vector2i(4, 4)], "the landing hits the gourd: open")
	assert_true(BB.has_dew(board, 4, 4), "(4,4) gets dew (IR-105)")
	assert_eq(units(t, 0), 81, "goal 81/81")
	assert_eq(EV.count(events, "win"), 1, "a win once the board settles (IR-56)")
	assert_eq(events.back().type, "win", "win is the last event")


func test_IR103_T5_every_special_a_combo_makes_opens_it_once() -> void:
	# Gourd (2,4). Jade Orb (8,8), row Rocket (7,8). R is the most common colour; one R in row 4, at (6,4), none in column 2.
	var board: BoardModel = gourd_board([Vector2i(2, 4)])
	BB.put(board, "O", [[8, 8]])
	BB.put(board, "R-", [[7, 8]])
	BB.put(board, "R", [[6, 4], [7, 0], [1, 6]])
	# CHANGED 17 Dec 2026 (OQ-202): directions are drawn, not copied; draws stubbed to row for all.
	assert_true(OR.stub(board, OR.all_of(OR.ROW)), "stub hook exists (API_CONTRACT section 32)")
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(7, 8), Vector2i(8, 8))
	assert_eq(EV.count(events, "invalid_swap"), 0, "the combo swap is accepted")
	assert_gte(EV.count(events, "rocket_fire"), 3, "every R became a row Rocket and fired (IR-25, IR-41)")
	assert_eq(opened_cells(events), [Vector2i(2, 4)], "the row 4 Rocket covers (2,4): the gourd opens once")
	assert_true(is_open(board, 2, 4))


func test_IR103_T6_orb_plain_does_not_double_does_PROVISIONAL_OQ186_OQ193() -> void:
	# PROVISIONAL (OQ-186, OQ-193), written to the spec's default: a plain Jade Orb (tap or Orb + plain piece) clears
	# only cells whose piece it clears and a gourd cell holds none (IR-09), so it doesn't open; Orb + Orb hits every cell's
	# top layer (IR-26), so it does.
	var tap_board: BoardModel = gourd_board()
	BB.put(tap_board, "O", [[0, 0]])
	BB.put(tap_board, "R", [[1, 1], [7, 2], [2, 7]])
	var e1: Array[BoardEvent] = MatchResolver.tap(tap_board, Vector2i(0, 0))
	assert_eq(EV.count(e1, "orb_fire"), 1, "the Orb fired")
	assert_eq(String(EV.of_type(e1, "orb_fire")[0].color), "R", "the most common colour was cleared")
	assert_true(is_closed(tap_board, 4, 4), "a tapped Orb does not open the gourd (OQ-186)")
	var swap_board: BoardModel = gourd_board()
	BB.put(swap_board, "O", [[0, 0]])
	BB.put(swap_board, "R", [[1, 0], [5, 2], [7, 6], [2, 7]])
	var e2: Array[BoardEvent] = MatchResolver.swap(swap_board, Vector2i(0, 0), Vector2i(1, 0))
	assert_eq(EV.count(e2, "orb_fire"), 1, "Orb + plain piece fired")
	assert_true(is_closed(swap_board, 4, 4), "Orb + plain piece does not open it (OQ-186)")
	var double_board: BoardModel = gourd_board()
	BB.put(double_board, "O", [[0, 0], [1, 0]])
	var e3: Array[BoardEvent] = MatchResolver.swap(double_board, Vector2i(0, 0), Vector2i(1, 0))
	assert_eq(EV.count(e3, "invalid_swap"), 0)
	assert_true(is_open(double_board, 4, 4), "Orb + Orb opens it (OQ-193)")
	assert_eq(opened_cells(e3), [Vector2i(4, 4)])


func test_IR103_T7_hero_boosters_open_it_feather_fan_does_not_PROVISIONAL_OQ187() -> void:
	# PROVISIONAL (OQ-187), spec default: a booster that hits cells counts like a special hit; the Feather Fan never hits.
	var hoof: BoardModel = gourd_board()
	var e1: Variant = booster("hoof_tap", [hoof, Vector2i(4, 4)])
	if e1 == null:
		return
	assert_true(is_open(hoof, 4, 4), "Hoof Tap on the gourd's cell opens it")
	assert_eq(opened_cells(e1), [Vector2i(4, 4)])
	var slam_in: BoardModel = gourd_board()
	booster("tail_slam", [slam_in, Vector2i(3, 3)])
	assert_true(is_open(slam_in, 4, 4), "Tail Slam centred on (3,3) (x 2-4, y 2-4) covers (4,4)")
	var slam_out: BoardModel = gourd_board()
	booster("tail_slam", [slam_out, Vector2i(6, 6)])
	assert_true(is_closed(slam_out, 4, 4), "Tail Slam centred on (6,6) does not")
	var peach: BoardModel = gourd_board()
	dash(peach, Vector2i(0, 4), "row")   # Peach Toss along row 4 (the code identifier is still bamboo_dash, OQ-199)
	assert_true(is_open(peach, 4, 4), "Peach Toss along row 4 opens it")
	var fan: BoardModel = gourd_board()
	booster("feather_fan", [fan])
	assert_true(is_closed(fan, 4, 4), "the Feather Fan never hits, so it never opens a gourd (IR-35)")


func test_IR103_T8_it_blocks_falling_and_after_it_opens_its_cell_fills() -> void:
	# Gourd (4,4), plain pieces elsewhere. The piece at (4,5) is emptied directly: the piece at (4,3) does not fall through
	# the gourd; (4,5) is filled by a diagonal slide (IR-51); (4,4) still holds the gourd and no piece.
	var board: BoardModel = gourd_board()
	board.set_piece(4, 5, "", "")
	MatchResolver.settle(board)
	assert_true(is_closed(board, 4, 4), "the gourd is still there")
	assert_eq(board.get_kind(4, 4), "", "and its cell holds no piece")
	assert_eq(board.get_color(4, 3), BB.filler_color(4, 3), "the piece at (4,3) did not fall through the gourd")
	assert_eq(board.get_kind(4, 5), "plain", "(4,5) was filled by a diagonal slide")
	assert_eq(BB.empty_cells(board).size(), 0, "nothing playable is left empty")
	# After the gourd opens, (4,4) is filled by normal falling or refill (IR-105).
	BB.put(board, "R-", [[0, 4]])
	var events: Array[BoardEvent] = MatchResolver.tap(board, Vector2i(0, 4))
	assert_eq(opened_cells(events), [Vector2i(4, 4)], "the Rocket opens it")
	assert_true(is_open(board, 4, 4))
	assert_eq(board.get_kind(4, 4), "plain", "(4,4) holds a piece once the move settles")
	assert_eq(BB.empty_cells(board).size(), 0)
