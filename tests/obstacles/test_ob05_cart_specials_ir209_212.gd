# GUT tests for the harvest cart (OB05, GDD row 176, 25 Dec 2026): IR-209 (a special frees one piece, once per special), IR-210 (a Crane landing frees one;
# Crane + Rocket / Firecracker free two), IR-211 (the last piece finishes the cart), IR-212 (the Crane's aim counts tied pieces left; a cart is one target).
# Replaces the special, Crane and goal parts of the old IR-55 / IR-49 shrine tests. Coordinates are (x, y). Contract: tests/API_CONTRACT.md section 52 (LOGIC).
# PROVISIONAL defaults, accepted by the owner 25 Dec 2026: a plain Orb frees nothing, Orb + Orb frees one (OQ-288); a hero booster that covers the cart frees
# one, the Feather Fan none (OQ-289). Check: run res://tests/obstacles/test_ob05_cart_specials_ir209_212.gd.
extends "res://tests/helpers/cart_test_base.gd"

const CART: Array = [Vector2i(3, 3), Vector2i(4, 3), Vector2i(3, 4), Vector2i(4, 4)]


func _in_cart(c: Vector2i, x: int = 3, y: int = 3) -> bool:
	return c.x >= x and c.x <= x + 1 and c.y >= y and c.y <= y + 1


# ---------------------------------------------------------------- IR-209

func test_IR209_T1_row_rocket_frees_one_piece_of_the_colour_held_most() -> void:
	var board: BoardModel = cart_board({"R": 2, "B": 1})
	BB.put(board, "R-", [[0, 3]])
	var events: Array[BoardEvent] = MatchResolver.tap(board, Vector2i(0, 3))
	assert_eq(freed_colors(events), ["R"], "one piece, an R (held most), although the line covers (3,3) and (4,3)")
	assert_eq(BB.cart_need(board, 3, 3, "R"), 1)
	assert_eq(BB.cart_need(board, 3, 3, "B"), 1)
	assert_eq(EV.count(events, "cart_done"), 0)
	assert_eq(count_any(events, ["hit", "shrine_lit"]), 0, "no hit event")


func _tie_left(seed_value: int) -> String:
	var board: BoardModel = cart_board({"R": 1, "B": 1}, 3, 3, seed_value)
	BB.put(board, "R-", [[0, 3]])
	var events: Array[BoardEvent] = MatchResolver.tap(board, Vector2i(0, 3))
	return "%s|R%d,B%d" % [",".join(freed_colors(events)), BB.cart_need(board, 3, 3, "R"), BB.cart_need(board, 3, 3, "B")]


func test_IR209_T2_tie_is_broken_by_the_seeded_generator_one_of_the_two_colours() -> void:
	var r: String = _tie_left(1)
	assert_true(r == "R|R0,B1" or r == "B|R1,B0", "one piece of one of the tied colours, got %s" % r)


func test_IR209_T2_tie_same_seed_same_result() -> void:
	assert_eq(_tie_left(42), _tie_left(42), "the same level seed gives the same result on every run")


func test_IR209_T2_tie_is_not_a_fixed_order() -> void:
	var seen: Dictionary = {}
	for s in range(1, 25):
		seen[_tie_left(s)] = true
	assert_true(seen.has("R|R0,B1") and seen.has("B|R1,B0"), "across 24 seeds both colours get picked, got %s" % [seen.keys()])


func test_IR209_T3_a_firecracker_covering_two_cart_cells_frees_exactly_one() -> void:
	var board: BoardModel = cart_board({"R": 2, "B": 1})
	BB.put(board, "YF", [[5, 4]])
	var events: Array[BoardEvent] = MatchResolver.tap(board, Vector2i(5, 4))
	assert_eq(freed(events).size(), 1, "the 3x3 covers (4,3) and (4,4): one piece, once per special")
	assert_eq(BB.cart_tied(board, 3, 3), 2)


func test_IR209_T4a_rocket_plus_rocket_is_one_special_one_piece() -> void:
	var board: BoardModel = cart_board({"R": 2, "B": 1})
	BB.put(board, "R-", [[4, 5]])
	BB.put(board, "R|", [[4, 6]])
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(4, 6), Vector2i(4, 5))
	assert_eq(freed(events).size(), 1, "column 4 covers (4,3),(4,4): one piece for the combo")
	assert_eq(BB.cart_tied(board, 3, 3), 2)


func test_IR209_T4b_each_special_of_a_chain_is_its_own_special() -> void:
	var board: BoardModel = cart_board({"R": 3})
	BB.put(board, "R-", [[0, 3]])
	BB.put(board, "YF", [[5, 3]])
	var events: Array[BoardEvent] = MatchResolver.tap(board, Vector2i(0, 3))
	assert_eq(EV.count(events, "blast"), 1, "the Firecracker was set off by the Rocket's line")
	assert_eq(freed(events).size(), 2, "the Rocket frees one, the Firecracker one more")
	assert_eq(BB.cart_tied(board, 3, 3), 1)


func test_IR209_T5_the_last_piece_finishes_the_cart_with_no_second_freeing() -> void:
	var board: BoardModel = cart_board({"R": 1})
	var t: Variant = cart_goal(board)
	BB.put(board, "R-", [[0, 3]])
	var events: Array[BoardEvent] = MatchResolver.tap(board, Vector2i(0, 3))
	assert_eq(freed(events).size(), 1, "one freeing although the line also covered (4,3)")
	assert_eq(EV.count(events, "cart_done"), 1)
	assert_eq(board.content_id(3, 3), "")
	if t != null:
		assert_eq(units(t, 0), 1)


func test_IR209_T6_plain_orb_frees_nothing_orb_plus_orb_frees_one() -> void:
	var tap_board: BoardModel = cart_board({"R": 1, "B": 1})
	BB.put(tap_board, "O", [[1, 6]])
	BB.put(tap_board, "R", [[2, 6], [6, 1], [7, 7]])
	var events: Array[BoardEvent] = MatchResolver.swap(tap_board, Vector2i(1, 6), Vector2i(2, 6))
	assert_eq(EV.count(events, "invalid_swap"), 0, "the Orb swap was accepted")
	assert_eq(freed(events).size(), 0, "a plain Orb clears pieces only; a cart cell holds none (OQ-288)")
	assert_eq(BB.cart_tied(tap_board, 3, 3), 2)
	var board: BoardModel = cart_board({"R": 1, "B": 1})
	BB.put(board, "O", [[6, 6], [6, 7]])
	var combo: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(6, 7), Vector2i(6, 6))
	assert_eq(EV.count(combo, "invalid_swap"), 0)
	assert_eq(freed(combo).size(), 1, "Orb + Orb hits the top layer of every cell: one piece freed (OQ-288)")


func test_IR209_T7_a_special_over_the_cart_leaves_a_fragment_drop_item_alone() -> void:
	var board: BoardModel = cart_board({"R": 2})
	BB.put(board, "Q", [[6, 3]])
	BB.put(board, "R-", [[0, 3]])
	MatchResolver.tap(board, Vector2i(0, 3))
	assert_eq(BB.find_drop(board, "fragment").size(), 1, "the fragment is never cleared by a special (IR-28)")


# ---- hero boosters (OQ-289 default: one piece each; the Feather Fan never hits, IR-35)

func test_IR209_hoof_tap_on_a_cart_cell_frees_one_piece() -> void:
	var board: BoardModel = cart_board({"R": 2, "B": 1})
	var events: Variant = booster("hoof_tap", [board, Vector2i(3, 3)])
	if events == null:
		return
	assert_eq(freed(events).size(), 1, "Hoof Tap counts as one special (OQ-289)")
	assert_eq(BB.cart_tied(board, 3, 3), 2)
	assert_eq(board.moves, 10, "no move used (IR-62)")


func test_IR209_tail_slam_covering_the_cart_frees_one_piece() -> void:
	var board: BoardModel = cart_board({"R": 2, "B": 1})
	var events: Variant = booster("tail_slam", [board, Vector2i(5, 3)])
	if events == null:
		return
	assert_eq(freed(events).size(), 1, "the 3x3 covers (4,2..4): one piece, once")


func test_IR209_peach_toss_line_over_the_cart_frees_one_piece() -> void:
	var board: BoardModel = cart_board({"R": 2, "B": 1})
	var events: Variant = dash(board, Vector2i(0, 3), "row")
	if events == null:
		return
	assert_eq(freed(events).size(), 1, "the line covers two cart cells: one piece")


func test_IR209_feather_fan_never_frees_a_piece() -> void:
	var board: BoardModel = cart_board({"R": 2, "B": 1})
	var events: Variant = booster("feather_fan", [board])
	if events == null:
		return
	assert_eq(freed(events).size(), 0)
	assert_eq(BB.cart_tied(board, 3, 3), 3)


# ---------------------------------------------------------------- IR-210

## Crane "GC" at (4,6), cart at (5,1): a tap flies it to the cart (the only goal).
func _crane_cart_board(needs: Dictionary, seed_value: int = 1) -> BoardModel:
	var board: BoardModel = cart_board(needs, 5, 1, seed_value)
	BB.put(board, "GC", [[4, 6]])
	return board


func test_IR210_T1_a_crane_landing_frees_one_piece_and_nothing_else() -> void:
	var board: BoardModel = _crane_cart_board({"R": 3})
	var events: Array[BoardEvent] = MatchResolver.tap(board, Vector2i(4, 6))
	var landing: Array = EV.cells_of(events, "crane_landing")
	assert_eq(landing.size(), 1, "the Crane lands")
	if landing.size() == 1:
		assert_true(_in_cart(landing[0], 5, 1), "on a cart cell, got %s" % landing[0])
	assert_eq(freed_colors(events), ["R"])
	assert_eq(BB.cart_tied(board, 5, 1), 2, "2 R tied")
	assert_eq(count_any(events, ["hit", "shrine_lit"]), 0, "no hit event")


func test_IR210_T2_a_landing_on_the_last_piece_finishes_the_cart() -> void:
	var board: BoardModel = _crane_cart_board({"B": 1})
	var t: Variant = cart_goal(board)
	var events: Array[BoardEvent] = MatchResolver.tap(board, Vector2i(4, 6))
	assert_eq(EV.count(events, "cart_done"), 1)
	assert_eq(EV.sequence(events, ["crane_landing", "cart_piece_freed", "cart_done", "goal_done", "fall", "refill", "win"]),
		["crane_landing", "cart_piece_freed", "cart_done", "goal_done", "fall", "refill", "win"])
	assert_cart_gone_and_open(board, 5, 1)
	if t != null:
		assert_eq(units(t, 0), 1)


func _crane_combo_board(special: String) -> BoardModel:
	var board: BoardModel = cart_board({"R": 3}, 5, 1)
	BB.put(board, "RC", [[2, 6]])
	BB.put(board, special, [[2, 7]])
	return board


func test_IR210_T3_crane_plus_rocket_frees_two_one_for_the_landing_one_for_the_line() -> void:
	var board: BoardModel = _crane_combo_board("Y-")
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(2, 7), Vector2i(2, 6))
	assert_eq(EV.count(events, "invalid_swap"), 0)
	var landing: Array = EV.cells_of(events, "crane_landing")
	assert_eq(landing.size(), 1)
	if landing.size() == 1:
		assert_true(_in_cart(landing[0], 5, 1), "lands on a cart cell, got %s" % landing[0])
	assert_eq(freed(events).size(), 2, "landing 1 + the line 1 (it covers two cart cells but is one special)")
	assert_eq(BB.cart_tied(board, 5, 1), 1, "1 R tied")


func test_IR210_T3b_crane_plus_firecracker_frees_two() -> void:
	var board: BoardModel = _crane_combo_board("YF")
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(2, 7), Vector2i(2, 6))
	assert_eq(EV.count(events, "invalid_swap"), 0)
	assert_eq(freed(events).size(), 2, "landing 1 + the blast 1")
	assert_eq(BB.cart_tied(board, 5, 1), 1)


func test_IR210_T4_crane_plus_crane_three_landings_free_one_each_and_the_third_finishes() -> void:
	var board: BoardModel = cart_board({"R": 3}, 5, 1)
	BB.put(board, "RC", [[4, 4]])
	BB.put(board, "YC", [[4, 5]])
	var t: Variant = cart_goal(board)
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(4, 5), Vector2i(4, 4))
	var landings: Array = EV.cells_of(events, "crane_landing")
	assert_eq(landings.size(), 3, "three landings")
	for c in landings:
		assert_true(_in_cart(c, 5, 1), "each lands on a cart cell, got %s" % c)
	assert_eq(freed(events).size(), 3, "one piece each")
	assert_eq(EV.count(events, "cart_done"), 1, "the third finishes the cart")
	if t != null:
		assert_eq(units(t, 0), 1)


func test_IR210_T4b_three_landings_on_five_tied_pieces_leave_two() -> void:
	# The old IR-27 T7 check: with more tied pieces than landings the cart stays; there is no hp to lose.
	var board: BoardModel = cart_board({"R": 4}, 5, 1, 1, 3)
	BB.put(board, "RC", [[4, 4]])
	BB.put(board, "YC", [[4, 5]])
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(4, 5), Vector2i(4, 4))
	assert_eq(EV.count(events, "crane_landing"), 3)
	assert_eq(BB.cart_tied(board, 5, 1), 1, "4 - 3 landings = 1 R")
	assert_eq(EV.count(events, "cart_done"), 0)
	assert_eq(board.content_id(5, 1), "OB05")


func _landing_tie(seed_value: int) -> String:
	var board: BoardModel = _crane_cart_board({"R": 1, "B": 1}, seed_value)
	var events: Array[BoardEvent] = MatchResolver.tap(board, Vector2i(4, 6))
	return "%s|R%d,B%d" % [",".join(freed_colors(events)), BB.cart_need(board, 5, 1, "R"), BB.cart_need(board, 5, 1, "B")]


func test_IR210_T5_landing_tie_takes_one_of_the_two_colours_seeded() -> void:
	var r: String = _landing_tie(1)
	assert_true(r == "R|R0,B1" or r == "B|R1,B0", "one of the two tied colours, got %s" % r)
	assert_eq(_landing_tie(42), _landing_tie(42), "same seed, same pick")
	var seen: Dictionary = {}
	for s in range(1, 25):
		seen[_landing_tie(s)] = true
	assert_true(seen.has("R|R0,B1") and seen.has("B|R1,B0"), "across 24 seeds both colours get picked, got %s" % [seen.keys()])


# ---------------------------------------------------------------- IR-211

func test_IR211_T2_cart_done_comes_after_the_second_freeing_not_the_first() -> void:
	var board: BoardModel = cart_board({"R": 1, "B": 1})
	var t: Variant = cart_goal(board)
	BB.put(board, "R-", [[0, 3]])
	BB.put(board, "YF", [[5, 3]])
	var events: Array[BoardEvent] = MatchResolver.tap(board, Vector2i(0, 3))
	assert_eq(EV.sequence(events, ["cart_piece_freed", "cart_done"]), ["cart_piece_freed", "cart_piece_freed", "cart_done"],
		"two freed (one per special), then done")
	assert_eq(EV.count(events, "cart_done"), 1)
	var colors: Array = freed_colors(events)
	assert_eq(colors.size(), 2)
	if colors.size() == 2:
		assert_ne(colors[0], colors[1], "one R and one B")
	if t != null:
		assert_eq(units(t, 0), 1)


func test_IR211_T4_a_crane_later_in_the_move_never_aims_at_a_finished_cart() -> void:
	var board: BoardModel = cart_board({"R": 1})
	BB.put(board, "R-", [[0, 3]])
	BB.put(board, "GC", [[5, 3]])
	board.add_content("OB02", 7, 7, 2)
	board.goals = ["OB05", "OB02"]
	track(board, [obstacle_goal("OB05", 1), obstacle_goal("OB02", 1)])
	var events: Array[BoardEvent] = MatchResolver.tap(board, Vector2i(0, 3))
	assert_eq(EV.count(events, "cart_done"), 1, "the Rocket finished the cart")
	assert_eq(EV.cells_of(events, "crane_target"), [Vector2i(7, 7)], "the Crane set off by the line targets the bramble")
	assert_eq(board.content_hp(7, 7), 1, "the bramble took the landing")


# ---------------------------------------------------------------- IR-212

func _crane_aim_board(needs: Dictionary, bramble_hp: int) -> BoardModel:
	var board: BoardModel = BB.blank()
	board.palette = BB.spread_palette()
	board.moves = 10
	BB.add_cart(board, 3, 2, needs, 9)
	board.add_content("OB02", 7, 7, bramble_hp)
	BB.put(board, "GC", [[4, 6]])
	board.goals = ["OB05", "OB02"]
	return board


func test_IR212_T1_plain_crane_goes_to_a_cart_with_fewer_tied_pieces_than_bramble_hits() -> void:
	var board: BoardModel = _crane_aim_board({"R": 2}, 5)
	var events: Array[BoardEvent] = MatchResolver.tap(board, Vector2i(4, 6))
	var target: Array = EV.cells_of(events, "crane_target")
	assert_eq(target.size(), 1)
	if target.size() == 1:
		assert_true(_in_cart(target[0], 3, 2), "a cart cell (2 tied against 5 hits), got %s" % target[0])
	assert_eq(BB.cart_tied(board, 3, 2), 1, "afterwards 1 piece is tied")
	assert_eq(board.content_hp(7, 7), 5, "the bramble is untouched")


func test_IR212_T2_plain_crane_goes_to_the_bramble_when_the_cart_holds_more() -> void:
	var board: BoardModel = _crane_aim_board({"R": 2, "B": 2}, 3)
	var events: Array[BoardEvent] = MatchResolver.tap(board, Vector2i(4, 6))
	assert_eq(EV.cells_of(events, "crane_target"), [Vector2i(7, 7)], "4 tied against 3 hits: the bramble")
	assert_eq(BB.cart_tied(board, 3, 2), 4)
	assert_eq(board.content_hp(7, 7), 2)


func test_IR212_T3_a_cart_is_one_target_for_blast_value() -> void:
	# Cart (3,1)-(4,2); a carried row Rocket landing on (3,2) covers row 2: 2 cart cells and the bramble at (7,2): V = 2, not 3.
	var board: BoardModel = BB.blank()
	board.palette = BB.spread_palette()
	BB.add_cart(board, 3, 1, {"R": 2})
	board.add_content("OB02", 7, 2, 2)
	board.goals = ["OB05", "OB02"]
	var script: Script = load("res://src/match/crane_blast_value.gd") as Script
	if not script.has_script_method("value"):
		fail_test("missing API: CraneBlastValue.value (tests/API_CONTRACT.md section 50.1)")
		return
	assert_eq(int(script.call("value", board, Vector2i(3, 2), "rocket_row")), 2, "the cart once + the bramble once")


func test_IR212_T4_the_target_log_reports_tied_pieces_left_not_hp() -> void:
	var board: BoardModel = cart_board({"R": 3}, 3, 2, 1, 7)
	BB.put(board, "GC", [[4, 6]])
	var events: Array[BoardEvent] = MatchResolver.tap(board, Vector2i(4, 6))
	var script: Script = load("res://src/game/target_log.gd") as Script
	if not script.has_script_method("lines_for"):
		fail_test("missing API: TargetLog.lines_for (tests/API_CONTRACT.md section 49.6)")
		return
	var lines: Array = script.call("lines_for", board, events, 13, 1)
	assert_eq(lines.size(), 1, "one TARGET line for one Crane")
	if lines.size() == 1:
		assert_true(String(lines[0]).contains("goal=OB05"), String(lines[0]))
		assert_true(String(lines[0]).contains("hits_left=3"), "3 tied pieces at the aim (the stored hp 7 is not used): %s" % lines[0])
