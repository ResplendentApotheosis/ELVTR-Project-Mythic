# GUT tests for the paper-screen lantern OB08 (IR-74, debut level 22) and its OB08 lines in IR-49 (Crane aim),
# IR-61 (goal unit), IR-35/IR-36 (boosters), IR-93 (Crane + Rocket). API: tests/API_CONTRACT.md section 19.
# NEW API assumed: event `lantern_lit` (cell = lantern cell, color = its colour); add_content("OB08", x, y, 0) = an
# OPEN lantern that stays on the board until lit (helper BB.add_lantern). Check: run the GUT suite.
extends "res://tests/helpers/goal_test_base.gd"

const LIT: String = "lantern_lit"


func _board(moves: int = 10) -> BoardModel:
	var board: BoardModel = BB.blank()
	board.palette = BB.spread_palette()
	board.moves = moves
	return board


## A lantern board with the tracker attached (only goal OB08 `count`). Returns [board, tracker].
func _lantern_board(x: int, y: int, hp: int, count: int = 1) -> Array:
	var board: BoardModel = _board()
	BB.add_lantern(board, x, y, hp, "R")
	board.goals = ["OB08"]
	var t: Variant = track(board, [obstacle_goal("OB08", count)])
	return [board, t]


## Makes a 3-match of `color` on (x0,y),(x0+1,y),(x0+2,y) by swapping (x0+2,y+1)->(x0+2,y). Returns the events.
func _match_row(board: BoardModel, color: String, x0: int, y: int) -> Array[BoardEvent]:
	BB.put(board, color, [[x0, y], [x0 + 1, y], [x0 + 2, y + 1]])
	board.set_piece(x0 + 2, y, "plain", "zz_swap")
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(x0 + 2, y + 1), Vector2i(x0 + 2, y))
	assert_true(EV.matched(events).has(Vector2i(x0, y)), "precondition: the %s match at (%d,%d)-(%d,%d) happened" % [color, x0, y, x0 + 2, y])
	return events


func _assert_open(board: BoardModel, x: int, y: int, msg: String) -> void:
	assert_eq(board.content_id(x, y), "OB08", msg + ": the lantern is still there")
	assert_eq(board.content_hp(x, y), 0, msg + ": screen hp 0 (open)")
	assert_eq(board.get_kind(x, y), "", msg + ": its cell holds no piece")


func _assert_lit_once_at(events: Array[BoardEvent], cell: Vector2i) -> void:
	assert_eq(EV.cells_of(events, LIT), [cell], "one lantern_lit event at %s" % cell)


func _assert_removed(board: BoardModel, x: int, y: int) -> void:
	assert_eq(board.content_id(x, y), "", "the lit lantern is removed")
	assert_eq(board.get_kind(x, y), "plain", "its cell is filled by falling")
	assert_eq(BB.empty_cells(board).size(), 0, "no playable cell left empty")


func _crane_tap(board: BoardModel, cell: Vector2i = Vector2i(0, 7)) -> Array[BoardEvent]:
	BB.put(board, "GC", [[cell.x, cell.y]])
	return MatchResolver.tap(board, cell)


# ---------------------------------------------------------------- IR-74 test 1: matches open the screen

func test_IR74_any_colour_match_next_to_a_closed_lantern_hits_the_screen() -> void:
	var pair: Array = _lantern_board(4, 3, 2)
	var board: BoardModel = pair[0]
	var t: Variant = pair[1]
	if t == null:
		return
	var e1: Array[BoardEvent] = _match_row(board, "G", 3, 4)
	assert_eq(board.content_id(4, 3), "OB08", "still a lantern")
	assert_eq(board.content_hp(4, 3), 1, "G match -> screen hp 1")
	assert_eq(EV.count(e1, LIT), 0, "not lit")
	assert_eq(units(t, 0), 0, "goal 0/1")
	var e2: Array[BoardEvent] = _match_row(board, "B", 3, 4)
	_assert_open(board, 4, 3, "after the B match")
	assert_eq(EV.count(e2, LIT), 0, "a B match does not light a red lantern")
	assert_eq(units(t, 0), 0, "goal still 0/1")


# ---------------------------------------------------------------- IR-74 test 2: specials open, never light

func test_IR74_firecracker_single_blast_is_one_screen_hit() -> void:
	var board: BoardModel = _board()
	BB.add_lantern(board, 4, 4, 2, "R")
	BB.put(board, "YF", [[4, 5]])
	var events: Array[BoardEvent] = MatchResolver.tap(board, Vector2i(4, 5))
	assert_eq(EV.count(events, "blast"), 1, "precondition: the one blast fired")
	assert_eq(board.content_id(4, 4), "OB08", "still a lantern")
	assert_eq(board.content_hp(4, 4), 1, "the blast covers (4,4) and gives one hit")
	assert_eq(EV.count(events, LIT), 0)


func test_IR74_row_rocket_opens_a_screen_hp_1_lantern_but_does_not_light_it() -> void:
	var board: BoardModel = _board()
	BB.add_lantern(board, 4, 3, 1, "R")
	BB.put(board, "R-", [[0, 3]])
	var events: Array[BoardEvent] = MatchResolver.tap(board, Vector2i(0, 3))
	_assert_open(board, 4, 3, "after the row Rocket")
	assert_eq(board.content_color(4, 3), "R", "keeps its colour")
	assert_eq(EV.count(events, LIT), 0, "a special never opens and lights in the same special")


# ---------------------------------------------------------------- IR-74 test 3: open lantern, colour matters

func test_IR74_open_lantern_ignores_other_colours_and_is_lit_by_its_colour() -> void:
	var pair: Array = _lantern_board(4, 3, 0)
	var board: BoardModel = pair[0]
	var t: Variant = pair[1]
	if t == null:
		return
	var e1: Array[BoardEvent] = _match_row(board, "B", 3, 4)
	assert_eq(EV.count(e1, LIT), 0, "B match next to an open red lantern does nothing")
	_assert_open(board, 4, 3, "after the B match")
	assert_eq(units(t, 0), 0, "goal 0/1")
	var e2: Array[BoardEvent] = _match_row(board, "R", 3, 4)
	_assert_lit_once_at(e2, Vector2i(4, 3))
	var lit: Array = EV.of_type(e2, LIT)
	if lit.size() == 1:
		assert_eq(lit[0].color, "R", "lantern_lit.color is the lantern's colour")
	assert_eq(units(t, 0), 1, "goal 1/1")
	var i: int = EV.index_of(e2, LIT)
	assert_eq(EV.index_of(e2, "goal_done"), i + 1, "goal_done right after lantern_lit (API 10.9)")


# ---------------------------------------------------------------- IR-74 test 4: diagonal does not count

func test_IR74_match_touching_only_diagonally_does_not_light() -> void:
	var board: BoardModel = _board()
	BB.add_lantern(board, 4, 3, 0, "R")
	var events: Array[BoardEvent] = _match_row(board, "R", 5, 4)
	assert_eq(EV.count(events, LIT), 0, "(5,4) touches (4,3) only diagonally")
	_assert_open(board, 4, 3, "after the diagonal R match")


# ---------------------------------------------------------------- IR-74 test 5: last hit + own colour lights at once

func test_IR74_own_colour_match_that_takes_the_last_screen_hit_also_lights() -> void:
	var pair: Array = _lantern_board(4, 3, 1)
	var board: BoardModel = pair[0]
	var t: Variant = pair[1]
	if t == null:
		return
	var events: Array[BoardEvent] = _match_row(board, "R", 3, 4)
	_assert_lit_once_at(events, Vector2i(4, 3))
	assert_true(EV.index_of(events, LIT) < EV.index_of(events, "fall"), "lit in the same match, before its fall")
	assert_eq(units(t, 0), 1, "goal 1/1")
	assert_eq(board.content_id(4, 3), "", "removed")


func test_IR74_other_colour_match_that_takes_the_last_screen_hit_only_opens() -> void:
	var pair: Array = _lantern_board(4, 3, 1)
	var board: BoardModel = pair[0]
	var t: Variant = pair[1]
	if t == null:
		return
	var events: Array[BoardEvent] = _match_row(board, "B", 3, 4)
	_assert_open(board, 4, 3, "after the B match")
	assert_eq(EV.count(events, LIT), 0)
	assert_eq(units(t, 0), 0, "goal 0/1")


# ---------------------------------------------------------------- IR-74 test 6: a special lights an open lantern

func test_IR74_row_rocket_lights_an_open_lantern() -> void:
	var pair: Array = _lantern_board(4, 3, 0)
	var board: BoardModel = pair[0]
	var t: Variant = pair[1]
	if t == null:
		return
	BB.put(board, "B-", [[0, 3]])
	var events: Array[BoardEvent] = MatchResolver.tap(board, Vector2i(0, 3))
	_assert_lit_once_at(events, Vector2i(4, 3))
	assert_eq(units(t, 0), 1, "goal +1")
	_assert_removed(board, 4, 3)


# ---------------------------------------------------------------- IR-74 test 7: Firecracker opens, never lights

func test_IR74_firecracker_opens_a_screen_hp_1_lantern_and_does_not_light_it() -> void:
	var pair: Array = _lantern_board(4, 4, 1)
	var board: BoardModel = pair[0]
	var t: Variant = pair[1]
	if t == null:
		return
	BB.put(board, "RF", [[4, 5]])
	var events: Array[BoardEvent] = MatchResolver.tap(board, Vector2i(4, 5))
	assert_eq(EV.count(events, "blast"), 1, "precondition: the one blast fired")
	_assert_open(board, 4, 4, "after the blast")
	assert_eq(EV.count(events, LIT), 0, "opening and lighting in one special never happens (IR-45)")
	assert_eq(units(t, 0), 0, "goal 0/1")


# ---------------------------------------------------------------- IR-74 test 8: a lit lantern is removed

func test_IR74_lit_lantern_is_removed_and_its_cell_is_an_ordinary_cell() -> void:
	var board: BoardModel = _board()
	BB.add_lantern(board, 4, 3, 0, "R")
	var events: Array[BoardEvent] = _match_row(board, "R", 3, 4)
	_assert_lit_once_at(events, Vector2i(4, 3))
	_assert_removed(board, 4, 3)
	for y in range(board.height):
		for x in range(board.width):
			assert_ne(board.content_id(x, y), "OB08", "no lantern left at (%d,%d)" % [x, y])
	board.moves = 10
	BB.put(board, "R", [[3, 3], [4, 3], [5, 4]])
	board.set_piece(5, 3, "plain", "zz_swap")
	var swap_events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(5, 4), Vector2i(5, 3))
	assert_true(EV.matched(swap_events).has(Vector2i(4, 3)), "a piece on the old lantern cell can be matched")


# ---------------------------------------------------------------- IR-74 test 9: Orb + Orb, Hoof Tap, Feather Fan

func test_IR74_orb_orb_lights_an_open_lantern() -> void:
	var board: BoardModel = _board()
	BB.add_lantern(board, 6, 6, 0, "R")
	BB.put(board, "O", [[4, 4], [4, 5]])
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(4, 5), Vector2i(4, 4))
	_assert_lit_once_at(events, Vector2i(6, 6))
	assert_eq(board.content_id(6, 6), "", "removed")


func test_IR74_IR36_hoof_tap_lights_an_open_lantern() -> void:
	var board: BoardModel = _board()
	BB.add_lantern(board, 6, 6, 0, "R")
	var events: Variant = booster("hoof_tap", [board, Vector2i(6, 6)])
	if events == null:
		return
	_assert_lit_once_at(events, Vector2i(6, 6))
	assert_eq(board.content_id(6, 6), "", "removed")


func test_IR74_IR36_hoof_tap_opens_a_closed_lantern_without_lighting_it() -> void:
	var board: BoardModel = _board()
	BB.add_lantern(board, 6, 6, 1, "R")
	var events: Variant = booster("hoof_tap", [board, Vector2i(6, 6)])
	if events == null:
		return
	_assert_open(board, 6, 6, "after the Hoof Tap")
	assert_eq(EV.count(events, LIT), 0, "a booster hits like a special: opens, never lights in the same hit")


func test_IR74_IR35_feather_fan_leaves_an_open_lantern_unchanged() -> void:
	var board: BoardModel = _board()
	BB.add_lantern(board, 6, 6, 0, "R")
	var events: Variant = booster("feather_fan", [board])
	if events == null:
		return
	_assert_open(board, 6, 6, "after the Feather Fan")
	assert_eq(board.content_color(6, 6), "R")
	assert_eq(EV.count(events, LIT), 0)


# ---------------------------------------------------------------- IR-74 test 10: three Crane landings

func test_IR74_crane_landings_hit_the_screen_then_light_the_open_lantern() -> void:
	var pair: Array = _lantern_board(6, 2, 2)
	var board: BoardModel = pair[0]
	var t: Variant = pair[1]
	if t == null:
		return
	var e1: Array[BoardEvent] = _crane_tap(board)
	assert_eq(EV.cells_of(e1, "crane_landing"), [Vector2i(6, 2)], "lands on the lantern")
	assert_eq(board.content_hp(6, 2), 1, "1st landing -> screen hp 1")
	assert_eq(EV.count(e1, LIT), 0)
	var e2: Array[BoardEvent] = _crane_tap(board)
	assert_eq(EV.cells_of(e2, "crane_landing"), [Vector2i(6, 2)], "an open lantern is still a goal target")
	_assert_open(board, 6, 2, "after the 2nd landing")
	assert_eq(EV.count(e2, LIT), 0)
	assert_eq(units(t, 0), 0, "goal 0/1")
	var e3: Array[BoardEvent] = _crane_tap(board)
	assert_eq(EV.cells_of(e3, "crane_landing"), [Vector2i(6, 2)])
	_assert_lit_once_at(e3, Vector2i(6, 2))
	assert_eq(units(t, 0), 1, "goal 1/1")


# ---------------------------------------------------------------- IR-61: one unit = one lantern lit (counted once)

func test_IR61_lantern_counts_one_unit_only_when_lit() -> void:
	var pair: Array = _lantern_board(4, 3, 1)
	var board: BoardModel = pair[0]
	var t: Variant = pair[1]
	if t == null:
		return
	BB.put(board, "B-", [[0, 3]])
	MatchResolver.tap(board, Vector2i(0, 3))
	_assert_open(board, 4, 3, "after the Rocket")
	assert_eq(units(t, 0), 0, "open is not a unit: goal 0/1")
	var events: Array[BoardEvent] = _match_row(board, "R", 3, 4)
	_assert_lit_once_at(events, Vector2i(4, 3))
	assert_eq(units(t, 0), 1, "lit: goal 1/1")


func test_IR61_a_lit_lantern_is_counted_once_not_twice() -> void:
	var pair: Array = _lantern_board(4, 3, 0, 2)
	var board: BoardModel = pair[0]
	var t: Variant = pair[1]
	if t == null:
		return
	var events: Array[BoardEvent] = _match_row(board, "R", 3, 4)
	_assert_lit_once_at(events, Vector2i(4, 3))
	assert_eq(units(t, 0), 1, "lantern_lit counts once; no obstacle_cleared for OB08 as well")


# ---------------------------------------------------------------- IR-49: Crane aim with lantern goals

# CHANGED 24 Dec 2026 (IR-196): was "lanterns 4 < brambles 5: the lantern (4,1)". Hits left are still screen hp + 1 per unlit lantern (2 + 1 + 0 + 1 = 4), but the MOST hits left now wins the tie of equal blast values:
# brambles 5 > lanterns 4; (0,0) and (8,0) are both 5.66 away: top-most equal, left-most (0,0), hp 3 -> 2.
func test_IR49_lantern_hits_left_are_screen_hp_plus_one_per_unlit_lantern_ir196() -> void:
	var board: BoardModel = _board()
	BB.add_lantern(board, 4, 1, 2, "R")
	BB.add_lantern(board, 8, 8, 0, "R")
	board.add_content("OB02", 0, 0, 3)
	board.add_content("OB02", 8, 0, 2)
	board.goals = ["OB08", "OB02"]
	var events: Array[BoardEvent] = _crane_tap(board, Vector2i(4, 4))
	assert_eq(EV.cells_of(events, "crane_target"), [Vector2i(0, 0)], "lanterns 2+1+0+1 = 4 < brambles 5: the brambles; (0,0) and (8,0) tie at 5.66: left-most (0,0)")
	assert_eq(board.content_hp(4, 1), 2, "the lantern is untouched")
	assert_eq(board.content_hp(0, 0), 2, "bramble hp 3 -> 2")
	assert_eq(EV.count(events, LIT), 0, "not lit")
	assert_eq(board.content_id(8, 8), "OB08", "the other lantern is untouched")


# CHANGED 24 Dec 2026 (IR-196): was "lantern 2 + 1 = 3 hits left > bramble 2: the bramble (8,8)". Now the goal with the MOST hits left wins: the lantern (3 > 2), one screen hit (hp 2 -> 1).
func test_IR49_lantern_goal_with_more_hits_beats_a_bramble_goal_ir196() -> void:
	var board: BoardModel = _board()
	BB.add_lantern(board, 2, 2, 2, "R")
	board.add_content("OB02", 8, 8, 2)
	board.goals = ["OB08", "OB02"]
	var events: Array[BoardEvent] = _crane_tap(board, Vector2i(4, 4))
	assert_eq(EV.cells_of(events, "crane_target"), [Vector2i(2, 2)], "lantern 2 + 1 = 3 hits left > bramble 2: the lantern")
	assert_eq(board.content_hp(2, 2), 1, "one screen hit")
	assert_eq(board.content_hp(8, 8), 2, "the bramble is untouched")


func test_IR49_a_lit_lantern_is_never_a_crane_target() -> void:
	var board: BoardModel = _board()
	BB.add_lantern(board, 4, 5, 0, "R")
	board.add_content("OB02", 4, 8, 1)
	board.goals = ["OB08"]
	var lit_events: Array[BoardEvent] = _match_row(board, "R", 3, 6)
	_assert_lit_once_at(lit_events, Vector2i(4, 5))
	board.moves = 10
	var events: Array[BoardEvent] = _crane_tap(board, Vector2i(4, 4))
	assert_eq(EV.cells_of(events, "crane_target"), [Vector2i(4, 8)], "no goal left: the bramble, never (4,5)")


# ---------------------------------------------------------------- IR-93: Crane + Rocket on a lantern

func _crane_rocket_board(hp: int) -> Array:
	var board: BoardModel = _board()
	BB.put(board, "RC", [[2, 6]])
	BB.put(board, "Y-", [[2, 7]])
	BB.add_lantern(board, 6, 2, hp, "R")
	board.goals = ["OB08"]
	var t: Variant = track(board, [obstacle_goal("OB08", 1)])
	return [board, t]


func test_IR93_crane_rocket_landing_hits_the_screen_once_and_the_line_adds_none() -> void:
	var pair: Array = _crane_rocket_board(2)
	var board: BoardModel = pair[0]
	if pair[1] == null:
		return
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(2, 7), Vector2i(2, 6))
	assert_eq(EV.cells_of(events, "crane_target"), [Vector2i(6, 2)])
	assert_eq(EV.count(events, "rocket_fire"), 1, "precondition: row 2 fired")
	assert_eq(board.content_id(6, 2), "OB08")
	assert_eq(board.content_hp(6, 2), 1, "one hit for the whole combo")
	assert_eq(EV.count(events, LIT), 0, "not lit")


func test_IR93_crane_rocket_landing_lights_an_open_lantern_before_the_rocket_fires() -> void:
	var pair: Array = _crane_rocket_board(0)
	var board: BoardModel = pair[0]
	var t: Variant = pair[1]
	if t == null:
		return
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(2, 7), Vector2i(2, 6))
	assert_eq(EV.cells_of(events, "crane_target"), [Vector2i(6, 2)])
	_assert_lit_once_at(events, Vector2i(6, 2))
	assert_true(EV.index_of(events, LIT) < EV.index_of(events, "rocket_fire"), "the landing lights it before the line")
	assert_eq(units(t, 0), 1, "goal 1/1")
	assert_eq(EV.count(events, "win"), 1)
