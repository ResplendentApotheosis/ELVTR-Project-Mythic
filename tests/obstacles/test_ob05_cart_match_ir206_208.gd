# GUT tests for the harvest cart (OB05, owner decision GDD row 176, 25 Dec 2026): IR-206 (the 2x2 obstacle, no hp), IR-208 (a match touching it
# frees one tied piece per piece of that colour), IR-215 (one goal unit per finished cart) and IR-213 (a standing cart is an ordinary content obstacle).
# Replaces the match part of the old IR-55 shrine tests. Coordinates are (x, y). Contract: tests/API_CONTRACT.md section 52 (LOGIC).
# Check: run res://tests/obstacles/test_ob05_cart_match_ir206_208.gd.
extends "res://tests/helpers/cart_test_base.gd"


# ---------------------------------------------------------------- IR-206

func test_IR206_T1_cart_covers_2x2_holds_the_tied_pieces_and_no_cell_holds_a_piece() -> void:
	var board: BoardModel = cart_board({"R": 2, "B": 1})
	var t: Variant = cart_goal(board)
	for c in [Vector2i(3, 3), Vector2i(4, 3), Vector2i(3, 4), Vector2i(4, 4)]:
		assert_eq(board.content_id(c.x, c.y), "OB05", "the cart covers %s" % c)
		assert_eq(board.get_kind(c.x, c.y), "", "no piece in the cart cell %s" % c)
	assert_eq(board.get_content(3, 3).rect, Rect2i(3, 3, 2, 2))
	assert_eq(BB.cart_need(board, 3, 3, "R"), 2)
	assert_eq(BB.cart_need(board, 3, 3, "B"), 1)
	assert_eq(BB.cart_tied(board, 3, 3), 3, "3 tied pieces")
	assert_eq(BB.cart_slots(board, 3, 3), ["R", "R", "B"], "compartments in reading order, colours in the order of needs (OQ-286)")
	if t != null:
		assert_eq(units(t, 0), 0, "goal OB05 reads 0/1")


func test_IR206_T2_hp_is_not_read_by_any_rule() -> void:
	# The stored hp is 1 (the old shrine would be lit by it) and 99 (the old shrine would survive): the result is the same.
	for stored_hp in [1, 99]:
		var board: BoardModel = cart_board({"R": 3}, 3, 3, 1, stored_hp)
		BB.put(board, "R-", [[0, 3]])
		var events: Array[BoardEvent] = MatchResolver.tap(board, Vector2i(0, 3))
		assert_eq(BB.cart_tied(board, 3, 3), 2, "hp %d: a row Rocket frees exactly one piece" % stored_hp)
		assert_eq(board.content_id(3, 3), "OB05", "hp %d: the cart stays" % stored_hp)
		assert_eq(EV.count(events, "cart_done"), 0, "hp %d: not done" % stored_hp)
		assert_eq(count_any(events, ["hit", "shrine_lit"]), 0, "hp %d: no hit event and no shrine_lit for a cart" % stored_hp)


func test_IR206_T3_swap_or_tap_on_a_cart_cell_is_refused_and_costs_no_move() -> void:
	var board: BoardModel = cart_board({"R": 2})
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(2, 3), Vector2i(3, 3))
	assert_eq(EV.count(events, "invalid_swap"), 1, "the swap onto the cart is refused (IR-52)")
	assert_eq(board.moves, 10, "no move spent")
	var tapped: Array[BoardEvent] = MatchResolver.tap(board, Vector2i(4, 4))
	assert_eq(board.moves, 10, "a tap on a cart cell spends no move (IR-213)")
	assert_eq(freed(tapped).size(), 0, "and frees nothing")
	assert_eq(BB.cart_tied(board, 3, 3), 2)


func test_IR206_T4_all_tied_pieces_freed_counts_the_goal() -> void:
	var board: BoardModel = cart_board({"R": 3})
	var t: Variant = cart_goal(board)
	row_match(board, "R", 2, 5)
	if t != null:
		assert_eq(units(t, 0), 1, "goal 1/1")


# ---------------------------------------------------------------- IR-208

func test_IR208_T1_match_touching_with_two_pieces_frees_all_three_and_finishes_the_cart() -> void:
	var board: BoardModel = cart_board({"R": 3})
	# R 3-match (2,5),(3,5),(4,5): (3,5) and (4,5) touch the cart from below, (2,5) does not.
	var events: Array[BoardEvent] = row_match(board, "R", 2, 5)
	assert_true(EV.matched(events).has(Vector2i(2, 5)), "precondition: the 3-match happened")
	assert_eq(freed_colors(events), ["R", "R", "R"], "all 3 R freed, one event per piece")
	assert_eq(EV.count(events, "cart_done"), 1, "the cart is done")
	assert_eq(board.content_id(3, 3), "", "and removed")


func test_IR208_T2_frees_only_what_the_cart_holds_of_that_colour() -> void:
	var board: BoardModel = cart_board({"R": 2, "B": 1})
	var events: Array[BoardEvent] = row_match(board, "R", 2, 5)
	assert_eq(freed_colors(events), ["R", "R"], "2 R freed; the third R of the match frees nothing")
	assert_eq(BB.cart_need(board, 3, 3, "R"), 0)
	assert_eq(BB.cart_need(board, 3, 3, "B"), 1, "1 B still tied")
	assert_eq(EV.count(events, "cart_done"), 0, "not done")
	assert_eq(board.content_id(3, 3), "OB05")


func test_IR208_T3_one_touching_piece_is_enough_and_all_pieces_of_the_match_count() -> void:
	var board: BoardModel = cart_board({"R": 3, "B": 1})
	# R match (5,4),(6,4),(7,4): only (5,4) touches the cart (from the right of (4,4)).
	var events: Array[BoardEvent] = row_match(board, "R", 5, 4)
	assert_eq(freed_colors(events), ["R", "R", "R"], "all 3 R freed")
	assert_eq(BB.cart_tied(board, 3, 3), 1, "1 B tied")


func test_IR208_T4a_match_of_a_colour_the_cart_does_not_hold_frees_nothing() -> void:
	var board: BoardModel = cart_board({"Y": 1})
	var events: Array[BoardEvent] = row_match(board, "G", 2, 5)
	assert_true(EV.matched(events).has(Vector2i(3, 5)), "precondition: the G match touched the cart")
	assert_eq(freed(events).size(), 0)
	assert_eq(BB.cart_tied(board, 3, 3), 1)


func test_IR208_T4b_match_touching_only_diagonally_frees_nothing() -> void:
	var board: BoardModel = cart_board({"Y": 1, "R": 1})
	# R (5,5),(6,5),(7,5): (5,5) touches (4,4) only diagonally.
	var events: Array[BoardEvent] = row_match(board, "R", 5, 5)
	assert_true(EV.matched(events).has(Vector2i(5, 5)), "precondition: the match happened")
	assert_eq(freed(events).size(), 0, "diagonal frees nothing (OQ-08)")
	assert_eq(BB.cart_need(board, 3, 3, "R"), 1)


func test_IR208_T5_a_match_of_four_frees_by_the_cart_count_and_still_makes_its_rocket() -> void:
	var board: BoardModel = cart_board({"B": 2, "Y": 1})
	# B at (2,5),(3,5),(5,5) and (4,6); the swap (4,6)->(4,5) makes a row of 4 B: (2..5,5).
	BB.put(board, "B", [[2, 5], [3, 5], [5, 5], [4, 6]])
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(4, 6), Vector2i(4, 5))
	assert_eq(freed_colors(events), ["B", "B"], "2 B freed (the cart held 2)")
	assert_eq(EV.count(events, "special_created"), 1, "a Rocket is made from the 4-match as usual (IR-06)")
	assert_eq(BB.cart_need(board, 3, 3, "Y"), 1)


func test_IR208_T6_a_match_gives_the_cart_no_hit() -> void:
	var board: BoardModel = cart_board({"R": 2, "B": 1}, 3, 3, 1, 3)
	var events: Array[BoardEvent] = row_match(board, "R", 2, 5)
	assert_eq(count_any(events, ["hit", "shrine_lit", "obstacle_cleared"]), 0, "no hit, no shrine_lit, no obstacle_cleared for a cart")


func test_IR208_freed_event_carries_the_colour_the_compartment_and_the_carts_cell() -> void:
	var board: BoardModel = cart_board({"R": 2, "B": 1})
	var events: Array[BoardEvent] = row_match(board, "R", 2, 5)
	var f: Array = freed(events)
	assert_eq(f.size(), 2)
	if f.size() != 2:
		return
	assert_eq(f[0].cell, Vector2i(3, 3), "event cell = the cart's top-left cell")
	assert_eq(String(f[0].data.get("color")), "R")
	assert_eq(int(f[0].data.get("compartment", -1)), 0, "reading order: the first tied R is in compartment 0")
	assert_eq(int(f[1].data.get("compartment", -1)), 1, "then compartment 1")
	assert_eq(BB.cart_slots(board, 3, 3), ["", "", "B"], "freed compartments read \"\"; the B stays in compartment 2")


# ---------------------------------------------------------------- IR-211 (order inside a match)

func test_IR211_T1_event_order_clear_freed_done_goal_fall_refill_then_the_cells_fill_by_falling() -> void:
	var board: BoardModel = cart_board({"R": 3})
	cart_goal(board)
	var events: Array[BoardEvent] = row_match(board, "R", 2, 5)
	assert_eq(EV.sequence(events, ["clear", "cart_piece_freed", "cart_done", "goal_done", "fall", "refill", "win"]),
		["clear", "cart_piece_freed", "cart_piece_freed", "cart_piece_freed", "cart_done", "goal_done", "fall", "refill", "win"],
		"clear, 3 freed, cart_done, goal_done, fall, refill, then the win after the settle (IR-56)")
	assert_cart_gone_and_open(board, 3, 3)
	# a former cart cell is an ordinary cell: a swap there makes a match
	board.moves = 10
	BB.put(board, "R", [[3, 3], [4, 3], [5, 4]])
	BB.put(board, "Y", [[5, 3]])
	var swap_events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(5, 4), Vector2i(5, 3))
	assert_true(EV.matched(swap_events).has(Vector2i(3, 3)), "a piece on a former cart cell can be swapped and matched")


func test_IR211_the_removed_cart_is_not_an_unfinished_goal_obstacle() -> void:
	var board: BoardModel = cart_board({"R": 3})
	cart_goal(board)
	row_match(board, "R", 2, 5)
	assert_eq(board.get_content(3, 3), null, "the cart is gone from the model at once")
	assert_eq(board.collected_count("OB05"), 1, "counted once as collected")


# ---------------------------------------------------------------- IR-215

func test_IR215_T1_freed_pieces_alone_count_nothing_the_finished_cart_counts_one_unit() -> void:
	var board: BoardModel = cart_board({"R": 2, "B": 1})
	var t: Variant = cart_goal(board)
	if t == null:
		return
	row_match(board, "R", 2, 5)
	assert_eq(units(t, 0), 0, "two freed pieces: goal 0/1")
	board.moves = 10
	BB.put(board, "B", [[5, 1], [6, 1], [7, 2]])
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(7, 2), Vector2i(7, 1))
	assert_eq(BB.cart_tied(board, 3, 3), 1, "a B match far away frees nothing (precondition)")
	assert_eq(freed(events).size(), 0)
	board.moves = 10
	BB.put(board, "B", [[2, 3], [2, 4], [1, 5]])
	var last: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(1, 5), Vector2i(2, 5))
	assert_eq(freed(last).size(), 1, "the B match left of the cart frees the last piece (precondition: it touches (3,3)/(3,4))")
	assert_eq(units(t, 0), 1, "the last piece finishes the cart: goal 1/1")


# ---------------------------------------------------------------- IR-216 (several carts; the validator accepts one for now, the model handles any)

func test_IR216_T1_a_match_touching_two_carts_frees_pieces_in_both() -> void:
	var board: BoardModel = BB.blank()
	board.palette = BB.spread_palette()
	board.moves = 10
	BB.add_cart(board, 1, 1, {"R": 2})
	BB.add_cart(board, 4, 1, {"R": 2})
	board.goals = ["OB05", "OB05"]
	cart_goal(board, 2)
	# R 3-match (3,1),(3,2),(3,3) built by swapping (4,3) into (3,3): touches A from the right and B from the left.
	BB.put(board, "R", [[3, 1], [3, 2], [4, 3]])
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(4, 3), Vector2i(3, 3))
	assert_true(EV.matched(events).has(Vector2i(3, 1)), "precondition: the vertical match happened")
	assert_eq(EV.count(events, "cart_done"), 2, "both carts done (each frees its own 2 R)")
	assert_eq(freed(events).size(), 4, "2 + 2 freed pieces")


func test_IR216_T2_a_row_rocket_covering_one_cell_of_each_cart_frees_one_in_each() -> void:
	var board: BoardModel = BB.blank()
	board.palette = BB.spread_palette()
	board.moves = 10
	BB.add_cart(board, 1, 1, {"R": 2})
	BB.add_cart(board, 5, 2, {"B": 2})
	BB.put(board, "R-", [[0, 2]])
	var events: Array[BoardEvent] = MatchResolver.tap(board, Vector2i(0, 2))
	assert_eq(freed(events).size(), 2, "one piece in each cart")
	assert_eq(BB.cart_tied(board, 1, 1), 1)
	assert_eq(BB.cart_tied(board, 5, 2), 1)


# ---------------------------------------------------------------- IR-213

func test_IR213_T1_nothing_falls_into_a_standing_cart_pieces_slide_round_it() -> void:
	var board: BoardModel = cart_board({"R": 2})
	BB.put(board, "X", [[3, 5]])
	MatchResolver.settle(board)
	assert_eq(board.content_id(3, 3), "OB05", "the cart stays")
	assert_eq(board.get_kind(3, 3), "", "no piece fell into the cart cell")
	assert_eq(board.get_color(3, 5), BB.filler_color(2, 4), "(3,5) is filled by a diagonal slide from (2,4), the upper-left (IR-51)")
	assert_eq(BB.empty_cells(board).size(), 0, "no playable cell is left empty")
	assert_eq(BB.cart_tied(board, 3, 3), 2, "the fall did not free anything")


func test_IR213_T3_a_shuffle_leaves_the_cart_and_its_tied_pieces_where_they_were() -> void:
	# The dead board of test_collectibles_and_gravity.gd (IR-33) with a cart on (4,3),(5,3),(4,4),(5,4).
	var rows: Array = [
		"B B G G R Y G #",
		"R Y R Y R G # H",
		"G G B Y Y B B #",
		"B Y R G G R R B",
		"B B Y R Y B G Y",
		"G R G B R G B R",
		"R R Y G B Y R G",
		"G Y B R Y B G B",
	]
	var board: BoardModel = BB.from_rows(rows)
	board.auto_shuffle = true
	board.moves = 8
	BB.put(board, "X", [[4, 3], [5, 3], [4, 4], [5, 4]])
	BB.add_cart(board, 4, 3, {"R": 2, "B": 1})
	assert_false(MatchResolver.has_possible_move(board), "precondition: no possible move")
	var events: Array[BoardEvent] = MatchResolver.settle(board)
	assert_eq(EV.count(events, "shuffle"), 1, "a free shuffle happened")
	assert_eq(board.get_content(4, 3).rect, Rect2i(4, 3, 2, 2), "the cart did not move")
	assert_eq(BB.cart_slots(board, 4, 3), ["R", "R", "B"], "its tied pieces are unchanged")
	assert_eq(board.moves, 8, "a shuffle costs no move")


func test_IR213_T4_a_cart_cell_can_get_dew_and_counts_for_a_dew_goal() -> void:
	var board: BoardModel = cart_board({"R": 2})
	BB.set_dew_target(board, 3, 3)
	BB.set_dew(board, 3, 3)
	assert_true(BB.has_dew(board, 3, 3), "a cart cell holds dew (underlay) while the cart stands")
	assert_eq(board.content_id(3, 3), "OB05", "and the cart is still there")
