# GUT tests for IR-93 (Paper Crane + Rocket combo, 4 Dec 2026): the Crane carries the Rocket to its usual target and the
# Rocket fires its own line (row or column, as it was) through the landing cell. API: tests/API_CONTRACT.md.
# Coordinates are (x, y). Basic setup: Crane (2,6), row Rocket (2,7); swap (2,7)->(2,6) puts the Rocket on (2,6) and the
# Crane on (2,7). Refills use a 12-colour palette so no cascade forms. Check: run the GUT suite.
# API assumed: rocket_fire.cell is the LANDING cell for this combo (the line goes through it).
extends "res://tests/helpers/goal_test_base.gd"

const SWAP_FROM: Vector2i = Vector2i(2, 7)
const SWAP_TO: Vector2i = Vector2i(2, 6)
const ORDER: Array = ["crane_target", "crane_takeoff", "crane_landing", "goal_done", "rocket_fire", "fall", "refill", "win"]


func _board(moves: int, rocket: String = "Y-") -> BoardModel:
	var board: BoardModel = BB.blank()
	board.palette = BB.spread_palette()
	board.moves = moves
	BB.put(board, "RC", [[2, 6]])
	BB.put(board, rocket, [[2, 7]])
	return board


func _bramble_board(moves: int = 10, layers: int = 1, rocket: String = "Y-") -> BoardModel:
	var board: BoardModel = _board(moves, rocket)
	board.add_content("OB02", 6, 2, layers)
	board.goals = ["OB02"]
	track(board, [obstacle_goal("OB02", 1)])
	return board


func _swap(board: BoardModel, from: Vector2i = SWAP_FROM, to: Vector2i = SWAP_TO) -> Array[BoardEvent]:
	return MatchResolver.swap(board, from, to)


func test_IR93_basic_combo_event_order_and_one_move() -> void:
	var board: BoardModel = _bramble_board()
	var events: Array[BoardEvent] = _swap(board)
	assert_eq(EV.count(events, "invalid_swap"), 0, "accepted")
	assert_eq(board.moves, 9, "one move")
	assert_eq(EV.cells_of(events, "crane_target"), [Vector2i(6, 2)])
	assert_eq(EV.cells_of(events, "crane_takeoff"), [Vector2i(2, 7)], "take-off from the Crane's cell after the swap")
	assert_eq(EV.cells_of(events, "crane_landing"), [Vector2i(6, 2)])
	assert_eq(board.content_hp(6, 2), 0, "bramble removed by the landing")
	assert_eq(EV.sequence(events, ORDER), ORDER, "IR-93 event order")
	assert_eq(EV.count(events, "rocket_fire"), 1, "exactly one Rocket fire: none along row 6 or row 7")
	assert_eq(EV.count(events, "crane_target"), 1, "the Crane flies once")
	var fire: BoardEvent = EV.of_type(events, "rocket_fire")[0]
	assert_eq(fire.cell, Vector2i(6, 2), "the line goes through the landing cell")
	assert_true(EV.same_set(EV.to_set(fire.cells), EV.to_set(EV.row_cells(2))), "row 2")
	var cleared: Dictionary = EV.cleared(events)
	for x in range(9):
		if x != 6:
			assert_true(cleared.has(Vector2i(x, 2)), "(%d,2) cleared by the line" % x)


func test_IR93_last_move_wins_no_fail_no_finale_rockets() -> void:
	var board: BoardModel = _bramble_board(1)
	var events: Array[BoardEvent] = _swap(board)
	assert_eq(board.moves, 0)
	assert_eq(EV.count(events, "win"), 1)
	assert_eq(EV.count(events, "fail"), 0, "no fail event")
	assert_eq(MatchResolver.fire_finale(board).size(), 0, "0 finale Rockets")


func test_IR93_dragging_the_crane_gives_the_same_result() -> void:
	var a: BoardModel = _bramble_board()
	var ea: Array[BoardEvent] = _swap(a)
	var b: BoardModel = _bramble_board()
	var eb: Array[BoardEvent] = _swap(b, SWAP_TO, SWAP_FROM)
	assert_eq(EV.sequence(eb, ORDER), EV.sequence(ea, ORDER), "same event list")
	assert_eq(EV.cells_of(eb, "crane_takeoff"), [Vector2i(2, 7)], "same positions after the swap")
	assert_eq(EV.cells_of(eb, "rocket_fire"), [Vector2i(6, 2)])
	assert_eq(b.moves, 9)


func test_IR93_column_rocket_fires_along_its_column() -> void:
	var board: BoardModel = _bramble_board(10, 1, "Y|")
	var events: Array[BoardEvent] = _swap(board)
	var fires: Array = EV.of_type(events, "rocket_fire")
	assert_eq(fires.size(), 1)
	if fires.size() == 1:
		assert_true(EV.same_set(EV.to_set(fires[0].cells), EV.to_set(EV.col_cells(6))), "column 6, through (6,2)")
	var cleared: Dictionary = EV.cleared(events)
	for y in range(9):
		if y != 2:
			assert_true(cleared.has(Vector2i(6, y)), "(6,%d) cleared" % y)
	assert_false(cleared.has(Vector2i(0, 2)), "no other cell of row 2 is touched")
	assert_false(cleared.has(Vector2i(8, 2)), "no other cell of row 2 is touched")


func test_IR93_one_hit_for_the_whole_combo() -> void:
	var board: BoardModel = _board(10)
	board.add_content("OB02", 6, 2, 3)
	board.set_underlay(4, 2, "OB10", 2)
	board.set_overlay(8, 2, "OB03", 2)
	board.goals = ["OB02"]
	track(board, [obstacle_goal("OB02", 1)])
	var events: Array[BoardEvent] = _swap(board)
	assert_eq(EV.cells_of(events, "crane_target"), [Vector2i(6, 2)])
	assert_eq(board.content_hp(6, 2), 2, "bramble: the landing's hit only, the line adds none")
	assert_eq(board.underlay_hp(4, 2), 1, "goo hp 2 -> 1")
	assert_eq(board.overlay_hp(8, 2), 1, "moss hp 2 -> 1")
	assert_true(EV.cleared(events).has(Vector2i(8, 2)), "the piece under the moss is cleared (IR-09)")


func test_IR93_takeoff_cell_and_pickup_cell_on_the_line() -> void:
	var board: BoardModel = BB.blank()
	board.palette = BB.spread_palette()
	board.moves = 10
	BB.put(board, "Y|", [[6, 6]])
	BB.put(board, "RC", [[6, 5]])
	board.add_content("OB02", 6, 2, 1)
	board.set_underlay(6, 6, "OB10", 2)
	board.set_underlay(6, 5, "OB10", 1)
	board.goals = ["OB02"]
	track(board, [obstacle_goal("OB02", 1)])
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(6, 6), Vector2i(6, 5))
	assert_eq(EV.cells_of(events, "crane_target"), [Vector2i(6, 2)], "distance 4")
	assert_eq(EV.cells_of(events, "crane_takeoff"), [Vector2i(6, 6)])
	assert_eq(board.underlay_hp(6, 6), 1, "take-off hit only; the line covering it adds none")
	assert_eq(board.underlay_hp(6, 5), 0, "pick-up cell: no hit at the pick-up, but the line covers it (row 126)")
	assert_eq(board.content_hp(6, 2), 0)


func test_IR93_rockets_cell_is_not_hit_when_picked_up() -> void:
	var board: BoardModel = _bramble_board()
	board.set_underlay(2, 6, "OB10", 1)
	board.set_underlay(2, 7, "OB10", 1)
	var events: Array[BoardEvent] = _swap(board)
	assert_eq(board.underlay_hp(2, 6), 1, "the Rocket's cell is not hit (row 125)")
	assert_eq(board.get_kind(2, 6), "plain", "it holds a refilled piece")
	assert_eq(board.underlay_hp(2, 7), 0, "the Crane's take-off cell takes a hit")
	assert_eq(EV.count(events, "win"), 1)


func test_IR93_specials_on_the_line_are_set_off_after_the_combo() -> void:
	var board: BoardModel = _bramble_board()
	BB.put(board, "GF", [[8, 2]])
	var events: Array[BoardEvent] = _swap(board)
	assert_eq(EV.sequence(events, ["crane_landing", "goal_done", "rocket_fire", "fall", "refill", "blast", "win"]),
			["crane_landing", "goal_done", "rocket_fire", "fall", "refill", "blast", "fall", "refill", "win"])
	assert_eq(EV.blast_centres(events, 1), [Vector2i(8, 2)], "the Firecracker fires from where it was hit")


func test_IR93_drop_item_target_is_collected_before_the_line() -> void:
	var board: BoardModel = _board(10)
	BB.put(board, "H", [[6, 2]])
	board.goals = ["OB11"]
	track(board, [obstacle_goal("OB11", 1)])
	var events: Array[BoardEvent] = _swap(board)
	assert_eq(EV.cells_of(events, "crane_target"), [Vector2i(6, 2)])
	assert_eq(board.collected_count("OB11"), 1)
	assert_true(EV.index_of(events, "goal_done") < EV.index_of(events, "rocket_fire"), "goal done before the line fires")
	assert_eq(EV.count(events, "rocket_fire"), 1)
	assert_eq(EV.count(events, "win"), 1)


func test_IR93_fragment_target_is_collected_not_destroyed() -> void:
	var board: BoardModel = _board(10)
	board.goals = ["fragment", "OB02"]
	BB.put(board, "Q", [[6, 2]])
	board.add_content("OB02", 0, 0, 1)
	track(board, [obstacle_goal("OB11", 1, true), obstacle_goal("OB02", 1)])
	var events: Array[BoardEvent] = _swap(board)
	assert_eq(EV.cells_of(events, "crane_target"), [Vector2i(6, 2)], "the unfreed fragment first (IR-49)")
	assert_eq(board.collected_count("fragment"), 1)
	assert_true(EV.index_of(events, "collected") < EV.index_of(events, "rocket_fire"), "collected before the line")
	assert_eq(board.content_hp(0, 0), 1, "row 2 does not reach (0,0)")


func test_IR93_OQ177_provisional_lantern_shrine_landing_fills_one_and_the_line_fills_one_and_lowers_hp_once() -> void:
	var board: BoardModel = _board(10)
	board.goals = ["OB05"]
	BB.add_shrine(board, 5, 1, {"R": 3}, 2, 2, 3)
	track(board, [obstacle_goal("OB05", 1)])
	var events: Array[BoardEvent] = _swap(board)
	assert_eq(EV.cells_of(events, "crane_target"), [Vector2i(5, 2)], "shrine cell closest to the Crane at (2,7)")
	# PROVISIONAL (OQ-177, IR-55): the landing fills 1 R and the line, as a special, fills 1 more: needs 1 R (the alternative is 2).
	assert_eq(BB.shrine_need(board, 5, 1, "R"), 1, "landing 1 R + the line 1 R: needs 1 R left (OQ-177 default)")
	assert_eq(board.content_hp(5, 1), 2, "the line lowers hp by 1, once (IR-55)")
	assert_eq(EV.count(events, "shrine_lit"), 0, "not lit")


## IR-93 dew board (9x9, dew goal 81, bramble at (6,2)); `dew_on` = the only cells that have dew. Returns [board, tracker].
func _dew_line_board(dew_on: Array) -> Array:
	var board: BoardModel = _board(10)
	board.goals = ["OB04", "OB02"]
	board.add_content("OB02", 6, 2, 1)
	var bare: Array = []
	for y in range(9):
		for x in range(9):
			if not dew_on.has(Vector2i(x, y)):
				bare.append(Vector2i(x, y))
	BB.dew_level(board, bare)
	var t: Variant = track_dew(board, [obstacle_goal("OB04", 81), obstacle_goal("OB02", 1)])
	return [board, t]


# CHANGED 24 Dec 2026 (IR-196, narrowed to carried specials): the carried row Rocket now picks by targets. With dew under (4,2) or (2,6) many rows tie at 9 targets, so the test no longer names the landing cell: it checks that the combo gives no dew and that the landing cell (the crane_target) is the one other cell with dew.
# The dew rules are unchanged: the combo gives no dew, only the landing does.
func test_IR93_IR53_dew_on_the_line_or_pickup_cell_only_gives_none_but_the_landing_dew() -> void:
	# IR-93 dew negatives (NEW 18 Dec 2026, OQ-208, owner answer 2): dew under (4,2) only (on the line, not the take-off cell) ->
	# the combo gives none; only the landing gives (6,2) dew: 2 cells, goal 2/81. Dew under (2,6) only (the pick-up cell) -> same.
	for dew_cell in [Vector2i(4, 2), Vector2i(2, 6)]:
		var pair: Array = _dew_line_board([dew_cell])
		var board: BoardModel = pair[0]
		var t: Variant = pair[1]
		if t == null:
			return
		var swap_events: Array[BoardEvent] = _swap(board)
		var lands: Array = EV.cells_of(swap_events, "crane_target")
		assert_eq(lands.size(), 1, "one landing")
		var landing: Vector2i = lands[0] if lands.size() == 1 else Vector2i(-9, -9)
		var dew: Array[Vector2i] = BB.dew_cells(board)
		assert_eq(dew.size(), 2, "2 cells have dew with dew under %s, got %s" % [dew_cell, dew])
		assert_true(dew.has(dew_cell) and dew.has(landing), "the dew cell and the landing cell %s only (CHANGED 24 Dec 2026: the landing is no longer named)" % landing)
		assert_eq(units(t, 0), 2, "dew goal 2/81")


# CHANGED 24 Dec 2026 (IR-196): the landing is (2,2), not (6,2); row 2 and the take-off cell still get dew.
func test_IR93_IR53_dew_the_whole_line_for_the_whole_combo() -> void:
	# IR-93 dew test (CHANGED 18 Dec 2026, OQ-208): dew under (2,7) only, the Crane's take-off cell. The combo starts on dew, so
	# the 9 cells of row 2 and the take-off cell (2,7) get dew: exactly 10 cells.
	var pair: Array = _dew_line_board([Vector2i(2, 7)])
	var board: BoardModel = pair[0]
	var t: Variant = pair[1]
	if t == null:
		return
	var events: Array[BoardEvent] = _swap(board)
	assert_eq(EV.cells_of(events, "crane_target"), [Vector2i(2, 2)], "CHANGED 24 Dec 2026 (IR-196): the dew goal (80 hits) beats the bramble (1); row 2 holds 10 targets (9 dew + the bramble), (2,2) is nearest; old rule: (6,2)")
	var dew: Array[Vector2i] = BB.dew_cells(board)
	assert_eq(dew.size(), 10, "exactly 10 cells have dew: row 2 and the take-off cell (2,7)")
	for c in EV.row_cells(2):
		assert_true(dew.has(c), "dew at %s" % c)
	assert_true(dew.has(Vector2i(2, 7)), "dew on the take-off cell")
	for c in [Vector2i(2, 6), Vector2i(4, 1), Vector2i(4, 3)]:
		assert_false(dew.has(c), "no dew at %s (not covered; the pick-up cell too)" % c)
	assert_eq(units(t, 0), 10, "dew goal 10/81 (17 Dec 2026: the count is the playable cells, IR-61)")


func test_IR93_not_a_combo_when_a_rocket_sets_both_off() -> void:
	var board: BoardModel = BB.blank()
	board.palette = BB.spread_palette()
	board.moves = 10
	BB.put(board, "R-", [[0, 4]])
	BB.put(board, "GC", [[3, 4]])
	BB.put(board, "Y|", [[6, 4]])
	board.add_content("OB02", 1, 1, 3)
	board.goals = ["OB02"]
	var events: Array[BoardEvent] = MatchResolver.tap(board, Vector2i(0, 4))
	var fires: Array = EV.of_type(events, "rocket_fire")
	assert_eq(fires.size(), 2)
	if fires.size() == 2:
		assert_eq(fires[1].cell, Vector2i(6, 4), "the column Rocket fires from its own cell")
		assert_true(EV.same_set(EV.to_set(fires[1].cells), EV.to_set(EV.col_cells(6))), "column 6, not through the landing")
	assert_eq(EV.cells_of(events, "crane_takeoff"), [Vector2i(3, 4)])
	assert_eq(EV.cells_of(events, "crane_landing"), [Vector2i(1, 1)])
	assert_true(EV.index_of(events, "crane_takeoff") < EV.index_of(events, "rocket_fire", 1), "Crane (left-most) first, then the column Rocket")


func test_IR93_not_a_combo_for_a_hoof_tap_on_the_crane() -> void:
	var board: BoardModel = BB.blank()
	board.palette = BB.spread_palette()
	board.moves = 10
	BB.put(board, "GC", [[4, 4]])
	BB.put(board, "R-", [[5, 4]])
	board.add_content("OB02", 7, 7, 1)
	board.goals = ["OB02"]
	var events: Variant = booster("hoof_tap", [board, Vector2i(4, 4)])
	if events == null:
		return
	assert_eq(EV.count(events, "crane_target"), 1, "the Crane flies alone")
	assert_eq(EV.count(events, "rocket_fire"), 0, "no Rocket fires (IR-36: a booster never makes a combo)")


func test_IR93_rocket_keeps_the_direction_it_was_made_with() -> void:
	# A column Rocket (as a horizontal 4 / cascade makes it, IR-05, IR-42) carried by the Crane lands on (1,1): column 1, not row 1.
	var board: BoardModel = BB.blank()
	board.palette = BB.spread_palette()
	board.moves = 10
	BB.put(board, "G|", [[5, 6]])
	BB.put(board, "RC", [[4, 6]])
	board.add_content("OB02", 1, 1, 3)
	board.goals = ["OB02"]
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(5, 6), Vector2i(4, 6))
	var fires: Array = EV.of_type(events, "rocket_fire")
	assert_eq(fires.size(), 1)
	if fires.size() == 1:
		assert_true(EV.same_set(EV.to_set(fires[0].cells), EV.to_set(EV.col_cells(1))), "column 1")


# ---------------------------------------------------------------- 14 Dec 2026, row 168 / OQ-179: landing by blast value
# Written before the code (CS = the numbered cases in IR-49). The first five fail until the Crane picks its landing cell
# by blast value; the plain-Crane test and the fragment and tie-on-column tests keep passing (old and new rule agree).

## Brambles with 1 layer at (5,6), (1,2), (4,2), (7,2); Crane (2,6), Rocket (2,7) (swap (2,7)->(2,6) puts the Crane on (2,7)).
func _blast_board(rocket: String) -> Array:
	var board: BoardModel = _board(10, rocket)
	for c in [[5, 6], [1, 2], [4, 2], [7, 2]]:
		board.add_content("OB02", int(c[0]), int(c[1]), 1)
	board.goals = ["OB02"]
	var t: Variant = track(board, [obstacle_goal("OB02", 4)])
	return [board, t]


## Crane at (3,4), Rocket at (4,4); swap (4,4)->(3,4) puts the Crane on (4,4) and the Rocket on (3,4).
func _tie_board(rocket: String, bramble_cells: Array) -> Array:
	var board: BoardModel = BB.blank()
	board.palette = BB.spread_palette()
	board.moves = 10
	BB.put(board, "RC", [[3, 4]])
	BB.put(board, rocket, [[4, 4]])
	for c in bramble_cells:
		board.add_content("OB02", int(c[0]), int(c[1]), 1)
	board.goals = ["OB02"]
	var t: Variant = track(board, [obstacle_goal("OB02", bramble_cells.size())])
	return [board, t]


func test_IR93_IR49_row_rocket_lands_by_blast_value_not_distance() -> void:
	var pair: Array = _blast_board("Y-")
	var board: BoardModel = pair[0]
	var events: Array[BoardEvent] = _swap(board)
	assert_eq(board.moves, 9, "one move")
	assert_eq(EV.cells_of(events, "crane_target"), [Vector2i(1, 2)], "row 2 holds 3 targets; (5,6) only 1 (old rule: (5,6))")
	assert_eq(EV.cells_of(events, "crane_takeoff"), [Vector2i(2, 7)])
	assert_eq(EV.cells_of(events, "crane_landing"), [Vector2i(1, 2)])
	assert_eq(EV.sequence(events, ["crane_target", "crane_takeoff", "crane_landing", "rocket_fire", "fall", "refill"]),
			["crane_target", "crane_takeoff", "crane_landing", "rocket_fire", "fall", "refill"])
	var fires: Array = EV.of_type(events, "rocket_fire")
	assert_eq(fires.size(), 1)
	if fires.size() == 1:
		assert_eq(fires[0].cell, Vector2i(1, 2), "the line goes through the landing cell")
		assert_true(EV.same_set(EV.to_set(fires[0].cells), EV.to_set(EV.row_cells(2))), "row 2")
	for c in [Vector2i(1, 2), Vector2i(4, 2), Vector2i(7, 2)]:
		assert_eq(board.content_hp(c.x, c.y), 0, "bramble at %s removed" % c)
	assert_eq(board.content_hp(5, 6), 1, "(5,6) untouched")
	assert_eq(units(pair[1], 0), 3, "goal 3/4")
	assert_eq(EV.count(events, "win"), 0)


func test_IR93_IR49_column_rocket_counts_its_column_all_tie_so_nearest_wins() -> void:
	var pair: Array = _blast_board("Y|")
	var board: BoardModel = pair[0]
	var events: Array[BoardEvent] = _swap(board)
	assert_eq(EV.cells_of(events, "crane_target"), [Vector2i(5, 6)], "every column holds 1 target: all tie, nearest (3.16) wins")
	var fires: Array = EV.of_type(events, "rocket_fire")
	assert_eq(fires.size(), 1)
	if fires.size() == 1:
		assert_true(EV.same_set(EV.to_set(fires[0].cells), EV.to_set(EV.col_cells(5))), "column 5 fires (the direction it was made with)")
	assert_eq(board.content_hp(1, 2), 1, "(1,2) untouched")
	assert_eq(board.content_hp(4, 2), 1, "(4,2) untouched")
	assert_eq(board.content_hp(7, 2), 1, "(7,2) untouched")
	assert_eq(units(pair[1], 0), 1, "goal 1/4")


func test_IR93_IR49_ties_fall_back_to_nearest_then_topmost_then_leftmost() -> void:
	# Column Rocket, brambles (4,1) and (4,7): column 4 holds both (value 2 each), both 3.00 away -> top-most.
	var a: Array = _tie_board("Y|", [[4, 1], [4, 7]])
	var ea: Array[BoardEvent] = MatchResolver.swap(a[0], Vector2i(4, 4), Vector2i(3, 4))
	assert_eq(EV.cells_of(ea, "crane_target"), [Vector2i(4, 1)], "top-most")
	assert_eq(units(a[1], 0), 2, "column 4 fires: goal 2/2")
	# Row Rocket, brambles (1,4) and (7,4): row 4 holds both, 3.00 away, same row -> left-most.
	var b: Array = _tie_board("Y-", [[1, 4], [7, 4]])
	var eb: Array[BoardEvent] = MatchResolver.swap(b[0], Vector2i(4, 4), Vector2i(3, 4))
	assert_eq(EV.cells_of(eb, "crane_target"), [Vector2i(1, 4)], "left-most")
	assert_eq(units(b[1], 0), 2, "row 4 fires: goal 2/2")


func test_IR93_IR49_value_tie_nearest_among_three_on_one_column() -> void:
	# Brambles on column 6 at (6,0), (6,1), (6,8), column Rocket, Crane on (4,4) after the swap: value 3 each,
	# distances 4.47, 3.61, 4.47 -> (6,1).
	var board: BoardModel = BB.blank()
	board.palette = BB.spread_palette()
	board.moves = 10
	BB.put(board, "RC", [[4, 3]])
	BB.put(board, "Y|", [[4, 4]])
	for c in [[6, 0], [6, 1], [6, 8]]:
		board.add_content("OB02", int(c[0]), int(c[1]), 1)
	board.goals = ["OB02"]
	track(board, [obstacle_goal("OB02", 3)])
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(4, 4), Vector2i(4, 3))
	assert_eq(EV.cells_of(events, "crane_takeoff"), [Vector2i(4, 4)])
	assert_eq(EV.cells_of(events, "crane_target"), [Vector2i(6, 1)], "nearest of the three tied cells")
	assert_eq(EV.count(events, "win"), 1, "column 6 fires: all three removed")


func test_IR93_IR49_fragment_first_still_lands_on_the_item_row_and_column() -> void:
	for token in ["Y-", "Y|"]:
		var board: BoardModel = _board(10, token)
		board.goals = ["fragment", "OB02"]
		BB.put(board, "Q", [[6, 2]])
		for c in [[0, 5], [4, 5], [8, 5]]:
			board.add_content("OB02", int(c[0]), int(c[1]), 1)
		track(board, [obstacle_goal("OB11", 1, true), obstacle_goal("OB02", 3)])
		var events: Array[BoardEvent] = _swap(board)
		assert_eq(EV.cells_of(events, "crane_target"), [Vector2i(6, 2)], "%s: the fragment, although row 5 holds 3 targets" % token)
		assert_eq(board.collected_count("fragment"), 1, "%s: collected by the landing" % token)
		for c in [Vector2i(0, 5), Vector2i(4, 5), Vector2i(8, 5)]:
			assert_eq(board.content_hp(c.x, c.y), 1, "%s: bramble at %s untouched" % [token, c])


func test_IR93_IR49_dew_every_uncovered_cell_on_the_line_counts() -> void:
	# OQ-181 A. Dew under every cell except (5,6) and the nine cells of row 3. Crane (2,6), row Rocket (2,7).
	var board: BoardModel = _board(10)
	board.goals = ["OB04"]
	var bare: Array = [Vector2i(5, 6)]
	for x in range(9):
		bare.append(Vector2i(x, 3))
	assert_eq(BB.dew_level(board, bare), 71, "precondition")
	var t: Variant = track_dew(board, [obstacle_goal("OB04", 81)])
	if t == null:
		return
	var events: Array[BoardEvent] = _swap(board)
	assert_eq(EV.cells_of(events, "crane_target"), [Vector2i(2, 3)], "row 3 holds 9 uncovered cells; (5,6) only 1 (old rule: (5,6))")
	assert_eq(EV.cells_of(events, "crane_landing"), [Vector2i(2, 3)])
	for c in EV.row_cells(3):
		assert_true(BB.has_dew(board, c.x, c.y), "dew at %s" % c)
	assert_false(BB.has_dew(board, 5, 6), "(5,6) still has none")
	assert_eq(units(t, 0), 80, "dew goal 80/81")


func test_IR93_IR49_plain_crane_is_unchanged_nearest_cell() -> void:
	# The first board's Crane tapped at (2,7), no Rocket: nearest cell (5,6) (3.16), whatever row 2 holds.
	var board: BoardModel = BB.blank()
	board.palette = BB.spread_palette()
	board.moves = 10
	BB.put(board, "RC", [[2, 7]])
	for c in [[5, 6], [1, 2], [4, 2], [7, 2]]:
		board.add_content("OB02", int(c[0]), int(c[1]), 1)
	board.goals = ["OB02"]
	var events: Array[BoardEvent] = MatchResolver.tap(board, Vector2i(2, 7))
	assert_eq(EV.cells_of(events, "crane_target"), [Vector2i(5, 6)])
	assert_eq(EV.cells_of(events, "crane_landing"), [Vector2i(5, 6)])
	assert_eq(board.content_hp(5, 6), 0)
	assert_eq(board.content_hp(1, 2), 1)


func test_IR93_cascade_vertical_four_row_rocket_carried_by_the_crane_fires_along_row_1() -> void:
	# OQ-205: a fall lines up G at (5,3)..(5,6) -> a ROW Rocket at (5,6) (IR-05, IR-42).
	# Swapped with a Crane at (4,6), the Crane lands on (1,1): the Rocket fires along row 1, not column 1.
	var board: BoardModel = BB.blank()
	board.palette = BB.spread_palette()
	board.moves = 10
	BB.put(board, "G", [[5, 3], [5, 4], [5, 5], [5, 6]])
	BB.put(board, "RC", [[4, 6]])
	MatchResolver.settle(board)
	assert_eq(board.get_kind(5, 6), "rocket_row", "the vertical 4 made a row Rocket at (5,6)")
	board.add_content("OB02", 1, 1, 3)
	board.goals = ["OB02"]
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(5, 6), Vector2i(4, 6))
	var fires: Array = EV.of_type(events, "rocket_fire")
	assert_eq(fires.size(), 1)
	if fires.size() == 1:
		assert_true(EV.same_set(EV.to_set(fires[0].cells), EV.to_set(EV.row_cells(1))), "row 1")
