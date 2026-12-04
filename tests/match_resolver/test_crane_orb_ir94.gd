# GUT tests for IR-94 (Paper Crane + Jade Orb combo, corrected 4 Dec 2026): like Jade Orb + special (IR-25), the Orb turns
# every uncovered plain piece of the most common colour into a Paper Crane AT THE SWAP; the Orb and the swapped Crane are
# used up (nothing is carried, the swapped Crane never flies); the converted Cranes fly one at a time, each its own special
# (GDD rows 15, 125, 127-130). Coordinates are (x, y). Setup: Crane (4,4), Orb (4,5); swap (4,5)->(4,4).
# API assumed (as before): the conversion is ONE `orb_fire` event with `color` and `cells` = the converted cells, and NO
# `clear` event with source "orb". The refill colours cannot be fixed by a test, so "refill brings only Y" is not set up.
# Test 12 is PROVISIONAL: OQ-132. Check: run the GUT suite.
extends "res://tests/helpers/goal_test_base.gd"

const COUNTS: Dictionary = {"R": 20, "Y": 20, "B": 18, "G": 18}
const SWAP_FROM: Vector2i = Vector2i(4, 5)
const SWAP_TO: Vector2i = Vector2i(4, 4)


## 9x9, Crane (4,4), Orb (4,5), `reserved` extra cells ("." = filler, then add the obstacle yourself), plain counts as given.
func _board(counts: Dictionary, reserved: Dictionary = {}, moves: int = 10) -> BoardModel:
	var res: Dictionary = {Vector2i(4, 4): "GC", Vector2i(4, 5): "O"}
	for k in reserved:
		res[k] = reserved[k]
	var board: BoardModel = BB.with_counts(counts, res)
	board.palette = BB.spread_palette()
	board.moves = moves
	return board


## The basic board: brambles with `layers` at (0,0) and (8,0); 21 R (the lowest, left-most one at (0,8)), 20 Y, 18 B, 18 G.
func _basic(layers: int = 1, moves: int = 10) -> BoardModel:
	var board: BoardModel = _board(COUNTS, {Vector2i(0, 0): ".", Vector2i(8, 0): ".", Vector2i(0, 8): "R"}, moves)
	board.add_content("OB02", 0, 0, layers)
	board.add_content("OB02", 8, 0, layers)
	board.goals = ["OB02"]
	track(board, [obstacle_goal("OB02", 2)])
	return board


## Small board: Orb (4,5), Crane (4,4), R only at (2,1), (2,7), (0,8) (the order is (0,8), (2,7), (2,1)); Y, B, G two each;
## every other cell a unique filler (never matches).
func _lean() -> BoardModel:
	var board: BoardModel = BB.blank()
	board.palette = BB.spread_palette()
	board.moves = 10
	BB.put(board, "O", [[4, 5]])
	BB.put(board, "GC", [[4, 4]])
	BB.put(board, "R", [[2, 1], [2, 7], [0, 8]])
	BB.put(board, "Y", [[0, 0], [8, 0]])
	BB.put(board, "B", [[0, 6], [8, 6]])
	BB.put(board, "G", [[4, 0], [4, 8]])
	return board


## Order-test board: R at (2,1), (6,1), (2,7); every cell not in the plain list holds a bramble (one OB02 goal).
func _bramble_board(keep: Array = []) -> BoardModel:
	var board: BoardModel = BB.blank()
	board.palette = BB.spread_palette()
	board.moves = 10
	BB.put(board, "O", [[4, 5]])
	BB.put(board, "GC", [[4, 4]])
	BB.put(board, "R", [[2, 1], [6, 1], [2, 7]])
	BB.put(board, "Y", [[0, 0], [8, 0]])
	BB.put(board, "B", [[0, 8], [8, 8]])
	BB.put(board, "G", [[4, 0], [4, 8]])
	var plain: Array = [Vector2i(4, 5), Vector2i(4, 4), Vector2i(2, 1), Vector2i(6, 1), Vector2i(2, 7), Vector2i(0, 0),
			Vector2i(8, 0), Vector2i(0, 8), Vector2i(8, 8), Vector2i(4, 0), Vector2i(4, 8)]
	plain.append_array(keep)
	var n: int = 0
	for y in range(9):
		for x in range(9):
			if not plain.has(Vector2i(x, y)):
				board.add_content("OB02", x, y, 1)
				n += 1
	board.goals = ["OB02"]
	track(board, [obstacle_goal("OB02", n)])
	return board


func _swap(board: BoardModel, from: Vector2i = SWAP_FROM, to: Vector2i = SWAP_TO) -> Array[BoardEvent]:
	return MatchResolver.swap(board, from, to)


## arr[i], or (-99,-99) when the event is missing (so a missing flight fails the test instead of crashing it).
func _at(arr: Array, i: int) -> Vector2i:
	return arr[i] if i < arr.size() else Vector2i(-99, -99)


## Lowest (largest y) then left-most.
func _flight_order(cells: Array) -> Array:
	var out: Array = cells.duplicate()
	out.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.y > b.y or (a.y == b.y and a.x < b.x))
	return out


## The type of the event right after the `swap` event ("" when missing).
func _type_after_swap(events: Array) -> String:
	var i: int = EV.index_of(events, "swap")
	if i < 0 or i + 1 >= events.size():
		return ""
	return String(events[i + 1].type)


func _assert_swapped_cells_never_fly(events: Array) -> void:
	assert_false(EV.cells_of(events, "crane_takeoff").has(Vector2i(4, 4)), "no take-off at (4,4)")
	assert_false(EV.cells_of(events, "crane_takeoff").has(Vector2i(4, 5)), "no take-off at (4,5)")


# 1
func test_IR94_basic_combo() -> void:
	var board: BoardModel = _basic()
	var reds: Array[Vector2i] = BB.find_color(board, "R")
	assert_eq(reds.size(), 21, "precondition")
	var events: Array[BoardEvent] = _swap(board)
	assert_eq(EV.count(events, "invalid_swap"), 0, "accepted")
	assert_eq(board.moves, 9, "one move")
	assert_eq(_type_after_swap(events), "orb_fire", "the first event after the swap is the conversion")
	var conv: Array = EV.of_type(events, "orb_fire")
	assert_eq(conv.size(), 1, "one Orb conversion event")
	if conv.size() == 1:
		assert_eq(conv[0].color, "R")
		assert_true(EV.same_set(EV.to_set(conv[0].cells), EV.to_set(reds)), "the 21 R cells")
	assert_eq(EV.index_of_clear(events, "orb"), -1, "no Orb colour clear")
	var targets: Array = EV.cells_of(events, "crane_target")
	var takeoffs: Array = EV.cells_of(events, "crane_takeoff")
	var lands: Array = EV.cells_of(events, "crane_landing")
	assert_eq(takeoffs.size(), 21, "exactly 21 take-offs")
	assert_eq(lands.size(), 21, "exactly 21 landings")
	assert_eq(takeoffs, _flight_order(reds), "converted Cranes take off lowest then left-most")
	assert_eq(_at(takeoffs, 0), Vector2i(0, 8))
	assert_eq(_at(targets, 0), Vector2i(0, 0), "distance 8; (8,0) is 11.31")
	assert_eq(_at(lands, 0), Vector2i(0, 0), "1st removes (0,0): goal 1/2")
	assert_eq(_at(targets, 1), Vector2i(8, 0), "2nd: the only goal cell left")
	assert_eq(_at(lands, 1), Vector2i(8, 0))
	assert_eq(board.content_hp(0, 0), 0)
	assert_eq(board.content_hp(8, 0), 0)
	assert_eq(EV.count(events, "goal_done"), 1)
	assert_eq(EV.count(events, "win"), 1)
	assert_true(EV.index_of(events, "win") > EV.index_of(events, "crane_landing", 20), "win after the board settles")
	assert_eq(EV.count(events, "rocket_fire") + EV.count(events, "blast"), 0, "no Rocket or Firecracker event")
	_assert_swapped_cells_never_fly(events)


func test_IR94_basic_combo_with_one_move_left_wins_with_no_fail() -> void:
	var board: BoardModel = _basic(1, 1)
	var events: Array[BoardEvent] = _swap(board)
	assert_eq(board.moves, 0)
	assert_eq(EV.count(events, "win"), 1)
	assert_eq(EV.count(events, "fail"), 0, "no fail event")
	for e in EV.of_type(events, "win"):
		assert_eq(int(e.data.get("moves_left", 0)), 0, "0 finale Rockets")


# 2
func test_IR94_swapped_crane_never_flies_in_either_drag_direction() -> void:
	var a: BoardModel = _basic()
	var ea: Array[BoardEvent] = _swap(a)
	var b: BoardModel = _basic()
	var eb: Array[BoardEvent] = _swap(b, SWAP_TO, SWAP_FROM)
	assert_eq(_type_after_swap(ea), "orb_fire")
	assert_eq(_type_after_swap(eb), "orb_fire")
	var types: Array = ["crane_target", "crane_takeoff", "crane_landing", "orb_fire", "goal_done", "win"]
	assert_eq(EV.sequence(eb, types), EV.sequence(ea, types), "same event list")
	assert_eq(EV.cells_of(eb, "crane_takeoff"), EV.cells_of(ea, "crane_takeoff"))
	assert_eq(EV.cells_of(eb, "crane_landing"), EV.cells_of(ea, "crane_landing"))
	assert_eq(b.moves, 9)
	_assert_swapped_cells_never_fly(ea)
	_assert_swapped_cells_never_fly(eb)
	# nothing flies before the conversion
	assert_true(EV.index_of(ea, "crane_takeoff") > EV.index_of(ea, "orb_fire"))
	assert_true(EV.index_of(eb, "crane_takeoff") > EV.index_of(eb, "orb_fire"))


# 3
func test_IR94_colour_is_counted_at_the_swap_and_the_yellow_crane_is_not_counted() -> void:
	var board: BoardModel = BB.with_counts({"R": 20, "Y": 20, "B": 20, "G": 18},
			{Vector2i(4, 4): "O", Vector2i(4, 5): "YC", Vector2i(8, 8): "."})
	board.palette = BB.spread_palette()
	board.moves = 10
	board.add_content("OB02", 8, 8, 1)
	board.goals = ["OB02"]
	track(board, [obstacle_goal("OB02", 1)])
	var reds: Array[Vector2i] = BB.find_color(board, "R")
	assert_eq(reds.size(), 20, "precondition")
	var events: Array[BoardEvent] = _swap(board)
	assert_eq(_type_after_swap(events), "orb_fire")
	var conv: Array = EV.of_type(events, "orb_fire")
	assert_eq(conv.size(), 1)
	if conv.size() == 1:
		assert_eq(conv[0].color, "R", "R, Y, B tie at 20 (IR-47); the yellow Crane is a special, not counted")
		assert_true(EV.same_set(EV.to_set(conv[0].cells), EV.to_set(reds)), "exactly the 20 R cells on the board at the swap")
	assert_eq(EV.count(events, "crane_takeoff"), 20, "exactly 20 converted Cranes fly")
	_assert_swapped_cells_never_fly(events)


# 4
func test_IR94_covered_pieces_and_specials_are_not_converted() -> void:
	var reserved: Dictionary = {Vector2i(8, 8): ".", Vector2i(0, 8): "R", Vector2i(2, 8): "R", Vector2i(4, 8): "R",
			Vector2i(6, 8): "RF", Vector2i(1, 7): "RF"}
	var board: BoardModel = _board({"R": 17, "Y": 18, "B": 16, "G": 16}, reserved)
	board.add_content("OB02", 8, 8, 1)
	board.goals = ["OB02"]
	for c in [Vector2i(0, 8), Vector2i(2, 8), Vector2i(4, 8)]:
		board.set_overlay(c.x, c.y, "OB03", 1)
	track(board, [obstacle_goal("OB02", 1)])
	var ys: Array[Vector2i] = BB.find_color(board, "Y")
	assert_eq(ys.size(), 18, "precondition")
	var events: Array[BoardEvent] = _swap(board)
	assert_eq(_type_after_swap(events), "orb_fire")
	var conv: Array = EV.of_type(events, "orb_fire")
	assert_eq(conv.size(), 1)
	if conv.size() == 1:
		assert_eq(conv[0].color, "Y", "only 17 uncovered R count; Y has 18")
		assert_true(EV.same_set(EV.to_set(conv[0].cells), EV.to_set(ys)), "exactly the 18 uncovered Y cells")
		for c in [Vector2i(0, 8), Vector2i(2, 8), Vector2i(4, 8), Vector2i(6, 8), Vector2i(1, 7)]:
			assert_false(conv[0].cells.has(c), "%s is not converted" % c)
	assert_eq(EV.count(events, "crane_takeoff"), 18, "18 converted Cranes fly")


# 5
func test_IR94_converted_cranes_fly_lowest_then_leftmost() -> void:
	var board: BoardModel = _bramble_board()
	var events: Array[BoardEvent] = _swap(board)
	assert_eq(_type_after_swap(events), "orb_fire", "the conversion is the first event")
	var conv: Array = EV.of_type(events, "orb_fire")
	assert_eq(conv.size(), 1)
	if conv.size() == 1:
		assert_eq(conv[0].color, "R")
		assert_eq(conv[0].cells.size(), 3)
	assert_eq(EV.cells_of(events, "crane_takeoff"), [Vector2i(2, 7), Vector2i(2, 1), Vector2i(6, 1)])
	assert_eq(EV.count(events, "crane_target"), 3, "each picks its target at its own turn")
	_assert_swapped_cells_never_fly(events)


# 6
func test_IR94_a_special_set_off_by_a_converted_crane_waits_for_the_last_one() -> void:
	var board: BoardModel = _bramble_board([Vector2i(2, 6)])
	BB.put(board, "B-", [[2, 6]])
	var events: Array[BoardEvent] = _swap(board)
	assert_eq(EV.cells_of(events, "crane_takeoff"), [Vector2i(2, 7), Vector2i(2, 1), Vector2i(6, 1)], "three converted Cranes (the blue Rocket is not counted)")
	var fires: Array = EV.of_type(events, "rocket_fire")
	assert_eq(fires.size(), 1, "the Rocket fires once")
	if fires.size() == 1:
		assert_eq(fires[0].cell, Vector2i(2, 7), "it fell into (2,7) and was set off there")
		assert_eq(fires[0].kind, "rocket_row")
		assert_true(EV.same_set(EV.to_set(fires[0].cells), EV.to_set(EV.row_cells(7))), "along row 7")
	assert_true(EV.index_of(events, "rocket_fire") > EV.index_of(events, "crane_landing", 2), "after the last Crane has landed")
	assert_true(EV.index_of(events, "crane_takeoff", 1) < EV.index_of(events, "rocket_fire"), "the 2nd Crane took off before the Rocket fired")


# 7
func test_IR94_each_converted_crane_is_its_own_special() -> void:
	var board: BoardModel = _board({"R": 22, "Y": 20, "B": 18, "G": 18}, {Vector2i(8, 0): "."})
	board.add_content("OB02", 8, 0, 3)
	board.goals = ["OB02"]
	track(board, [obstacle_goal("OB02", 1)])
	var events: Array[BoardEvent] = _swap(board)
	var lands: Array = EV.cells_of(events, "crane_landing")
	assert_eq(lands.size(), 22, "22 converted Cranes, nothing carried")
	assert_eq(lands.slice(0, 3), [Vector2i(8, 0), Vector2i(8, 0), Vector2i(8, 0)], "the first three all land on the bramble")
	assert_eq(EV.cells_of(events, "crane_target").slice(0, 3), [Vector2i(8, 0), Vector2i(8, 0), Vector2i(8, 0)])
	assert_eq(board.content_hp(8, 0), 0, "removed by the 3rd")
	assert_eq(EV.count(events, "goal_done"), 1)
	var i_done: int = EV.index_of(events, "goal_done")
	assert_true(i_done > EV.index_of(events, "crane_landing", 2), "goal done at the 3rd landing")
	assert_true(i_done < EV.index_of(events, "crane_landing", 3), "not before it: no single Crane took two layers")
	assert_eq(EV.count(events, "win"), 1)
	assert_eq(board.moves, 9)


# 8
func test_IR94_multicell_pillar_takes_one_hit_per_crane() -> void:
	var board: BoardModel = _board({"R": 22, "Y": 18, "B": 18, "G": 17}, {Vector2i(7, 0): ".", Vector2i(8, 0): ".", Vector2i(7, 1): ".", Vector2i(8, 1): "."})
	board.add_content("OB06", 7, 0, 3, 2, 2)
	board.goals = ["OB06"]
	track(board, [obstacle_goal("OB06", 1)])
	var events: Array[BoardEvent] = _swap(board)
	assert_eq(board.content_hp(7, 0), 0, "pillar gone")
	assert_eq(EV.count(events, "goal_done"), 1)
	var i_done: int = EV.index_of(events, "goal_done")
	assert_true(i_done > EV.index_of(events, "crane_landing", 2), "3rd Crane takes the last hp")
	assert_true(i_done < EV.index_of(events, "crane_landing", 3), "no single Crane took more than one hp")


# 9
func test_IR94_a_converted_cranes_takeoff_is_its_own_hit() -> void:
	var board: BoardModel = _basic()
	board.set_underlay(0, 8, "OB10", 1)
	var events: Array[BoardEvent] = _swap(board)
	assert_eq(_at(EV.cells_of(events, "crane_takeoff"), 0), Vector2i(0, 8), "lowest then left-most R")
	assert_eq(board.underlay_hp(0, 8), 0, "the goo is removed by the take-off")
	assert_eq(_at(EV.cells_of(events, "crane_target"), 0), Vector2i(0, 0))
	assert_eq(_at(EV.cells_of(events, "crane_landing"), 0), Vector2i(0, 0), "then it lands on (0,0)")
	assert_eq(board.content_hp(0, 0), 0)


# 10
func test_IR94_drop_item_target_is_collected_by_a_converted_crane() -> void:
	var board: BoardModel = _lean()
	BB.put(board, "H", [[6, 2]])
	board.goals = ["OB11"]
	track(board, [obstacle_goal("OB11", 1)])
	var events: Array[BoardEvent] = _swap(board)
	assert_eq(_type_after_swap(events), "orb_fire")
	assert_eq(_at(EV.cells_of(events, "crane_target"), 0), Vector2i(6, 2), "the 1st converted Crane aims at it")
	assert_eq(board.collected_count("OB11"), 1, "collected, never destroyed")
	assert_eq(EV.count(events, "goal_done"), 1)
	assert_eq(EV.count(events, "crane_takeoff"), 3, "the other converted Cranes still fly")
	assert_eq(EV.count(events, "win"), 1)
	assert_true(EV.index_of(events, "win") > EV.index_of(events, "crane_landing", 2), "win after the settle")


func test_IR94_fragment_target_is_collected_and_never_destroyed() -> void:
	var board: BoardModel = _lean()
	BB.put(board, "Q", [[6, 2]])
	board.add_content("OB02", 0, 0, 1)
	board.goals = ["fragment", "OB02"]
	track(board, [obstacle_goal("OB11", 1, true), obstacle_goal("OB02", 1)])
	var events: Array[BoardEvent] = _swap(board)
	var targets: Array = EV.cells_of(events, "crane_target")
	assert_eq(_at(targets, 0), Vector2i(6, 2), "the unfreed fragment first, whatever the distance (IR-49)")
	assert_eq(board.collected_count("fragment"), 1)
	assert_eq(_at(targets, 1), Vector2i(0, 0), "the 2nd aims at the only goal left")
	assert_eq(board.content_hp(0, 0), 0)
	assert_false(EV.cleared(events).has(Vector2i(6, 2)), "the fragment is in no clear event (IR-28)")
	assert_eq(EV.count(events, "win"), 1)


# 11
func test_IR94_no_uncovered_plain_piece_ends_the_combo_at_the_swap() -> void:
	var board: BoardModel = BB.blank()
	board.palette = BB.spread_palette()
	board.moves = 10
	BB.put(board, "GC", [[4, 4]])
	BB.put(board, "O", [[4, 5]])
	for y in range(9):
		for x in range(9):
			if Vector2i(x, y) not in [Vector2i(4, 4), Vector2i(4, 5), Vector2i(8, 8)]:
				board.set_overlay(x, y, "OB03", 2)
	board.add_content("OB02", 8, 8, 1)
	board.goals = ["OB02"]
	track(board, [obstacle_goal("OB02", 1)])
	var events: Array[BoardEvent] = _swap(board)
	assert_eq(EV.count(events, "invalid_swap"), 0, "accepted")
	assert_eq(EV.count(events, "crane_target") + EV.count(events, "crane_takeoff") + EV.count(events, "crane_landing"), 0, "no crane event at all")
	for e in EV.of_type(events, "orb_fire"):
		assert_eq(e.color, "", "no colour named")
		assert_eq(e.cells.size(), 0, "nothing converted")
	assert_eq(board.moves, 9, "the move is used")
	assert_eq(BB.find_kind(board, "orb").size(), 0, "the Orb is gone")
	assert_eq(BB.find_kind(board, "crane").size(), 0, "the Crane is gone")
	assert_eq(board.content_hp(8, 8), 1, "bramble untouched (goal 0/1)")
	assert_eq(board.overlay_hp(0, 0), 2, "covered pieces untouched")


# 12
func test_IR94_PROVISIONAL_OQ132_used_up_cells_take_no_hit() -> void:
	var board: BoardModel = _bramble_board()
	board.set_underlay(4, 4, "OB10", 1)
	board.set_underlay(4, 5, "OB10", 1)
	var events: Array[BoardEvent] = _swap(board)
	assert_eq(EV.count(events, "crane_takeoff"), 3, "PROVISIONAL: OQ-132 (the bramble goal is never finished, so no Crane targets the goo)")
	assert_eq(board.underlay_hp(4, 4), 1, "PROVISIONAL: OQ-132: the Orb's cell takes no hit")
	assert_eq(board.underlay_hp(4, 5), 1, "PROVISIONAL: OQ-132: the swapped Crane's cell takes no hit")


# 13
func test_IR94_not_a_combo_when_a_rocket_sets_off_the_crane_and_the_orb() -> void:
	var board: BoardModel = BB.with_counts({"R": 21, "Y": 20, "B": 18, "G": 18},
			{Vector2i(0, 4): "B-", Vector2i(3, 4): "GC", Vector2i(6, 4): "O", Vector2i(7, 7): "."})
	board.palette = BB.spread_palette()
	board.moves = 10
	board.add_content("OB02", 7, 7, 3)
	board.goals = ["OB02"]
	var events: Array[BoardEvent] = MatchResolver.tap(board, Vector2i(0, 4))
	assert_eq(EV.count(events, "combo"), 0, "not a combo")
	assert_eq(EV.cells_of(events, "crane_takeoff"), [Vector2i(3, 4)], "the Crane flies alone: left-most first")
	assert_eq(EV.count(events, "crane_landing"), 1)
	var conv: Array = EV.of_type(events, "orb_fire")
	assert_eq(conv.size(), 1, "the set-off Orb fires on its own")
	if conv.size() == 1:
		assert_ne(conv[0].color, "", "it clears the most common colour")
	assert_true(EV.index_of_clear(events, "orb") >= 0, "a colour clear")
	assert_true(EV.index_of(events, "crane_landing") < EV.index_of(events, "orb_fire"), "the Crane first, then the Orb")


func test_IR94_not_a_combo_for_a_hoof_tap_on_the_crane() -> void:
	var board: BoardModel = BB.blank()
	board.palette = BB.spread_palette()
	board.moves = 10
	BB.put(board, "GC", [[4, 4]])
	BB.put(board, "O", [[4, 5]])
	board.add_content("OB02", 7, 7, 1)
	board.goals = ["OB02"]
	var events: Variant = booster("hoof_tap", [board, Vector2i(4, 4)])
	if events == null:
		return
	assert_eq(EV.count(events, "crane_target"), 1, "the Crane flies alone")
	assert_eq(EV.count(events, "orb_fire"), 0, "the Orb converts nothing (IR-36: a booster never makes a combo)")
