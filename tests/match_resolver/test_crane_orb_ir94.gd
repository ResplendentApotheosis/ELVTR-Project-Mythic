# GUT tests for IR-94 (Paper Crane + Jade Orb combo, 4 Dec 2026): the Crane carries the Orb to its usual target; there the
# Orb turns every uncovered plain piece of the most common colour into Paper Cranes, each its own special (GDD row 129).
# Coordinates are (x, y). Basic setup: Crane (4,4), Orb (4,5); swap (4,5)->(4,4) puts the Orb on (4,4), the Crane on (4,5).
# API assumed (tests/API_CONTRACT.md has no event for it yet): the Orb's conversion is ONE `orb_fire` event with `color`
# and `cells` = the converted cells, and NO `clear` event with source "orb". Check: run the GUT suite.
# No test here depends on OQ-130 (when specials set off by a converted Crane fire); the spec says none does.
extends "res://tests/helpers/goal_test_base.gd"

const COUNTS: Dictionary = {"R": 21, "Y": 20, "B": 18, "G": 18}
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


## The basic board: bramble(s) with `layers` at (0,0) and (8,0), 77 plain pieces.
func _basic(layers: int = 1) -> BoardModel:
	var board: BoardModel = _board(COUNTS, {Vector2i(0, 0): ".", Vector2i(8, 0): "."})
	board.add_content("OB02", 0, 0, layers)
	board.add_content("OB02", 8, 0, layers)
	board.goals = ["OB02"]
	track(board, [obstacle_goal("OB02", 2)])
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


func test_IR94_basic_combo() -> void:
	var board: BoardModel = _basic()
	var reds: Array[Vector2i] = BB.find_color(board, "R")
	assert_eq(reds.size(), 21, "precondition")
	var events: Array[BoardEvent] = _swap(board)
	assert_eq(EV.count(events, "invalid_swap"), 0, "accepted")
	assert_eq(board.moves, 9, "one move")
	var targets: Array = EV.cells_of(events, "crane_target")
	var takeoffs: Array = EV.cells_of(events, "crane_takeoff")
	assert_eq(_at(targets, 0), Vector2i(0, 0), "distance tie with (8,0): left-most")
	assert_eq(_at(takeoffs, 0), Vector2i(4, 5), "carried Crane takes off from its cell after the swap")
	assert_eq(_at(EV.cells_of(events, "crane_landing"), 0), Vector2i(0, 0))
	var conv: Array = EV.of_type(events, "orb_fire")
	assert_eq(conv.size(), 1, "one Orb conversion event")
	if conv.size() == 1:
		assert_eq(conv[0].color, "R")
		assert_true(EV.same_set(EV.to_set(conv[0].cells), EV.to_set(reds)), "the 21 R cells")
		assert_true(EV.index_of(events, "crane_landing") < EV.index_of(events, "orb_fire"), "landing before the conversion")
	assert_eq(EV.index_of_clear(events, "orb"), -1, "no Orb colour clear")
	assert_eq(EV.count(events, "crane_landing"), 22, "1 carried + 21 converted")
	assert_eq(targets.size(), 22)
	assert_eq(_at(targets, 1), Vector2i(8, 0), "only the 1st converted Crane aims at (8,0)")
	assert_eq(takeoffs.slice(1), _flight_order(reds), "converted Cranes take off lowest then left-most")
	assert_eq(board.content_hp(0, 0), 0)
	assert_eq(board.content_hp(8, 0), 0)
	assert_eq(EV.count(events, "goal_done"), 1)
	assert_eq(EV.count(events, "win"), 1)
	assert_true(EV.index_of(events, "win") > EV.index_of(events, "crane_landing", 21), "win after the board settles")
	assert_eq(EV.count(events, "rocket_fire") + EV.count(events, "blast"), 0, "no Rocket or Firecracker event")


func test_IR94_dragging_the_crane_gives_the_same_result() -> void:
	var a: BoardModel = _basic()
	var ea: Array[BoardEvent] = _swap(a)
	var b: BoardModel = _basic()
	var eb: Array[BoardEvent] = _swap(b, SWAP_TO, SWAP_FROM)
	var types: Array = ["crane_target", "crane_takeoff", "crane_landing", "orb_fire", "goal_done", "win"]
	assert_eq(EV.sequence(eb, types), EV.sequence(ea, types))
	assert_eq(EV.cells_of(eb, "crane_takeoff"), EV.cells_of(ea, "crane_takeoff"))
	assert_eq(EV.cells_of(eb, "crane_landing"), EV.cells_of(ea, "crane_landing"))
	assert_eq(b.moves, 9)


func test_IR94_colour_is_counted_as_the_landing_leaves_the_board() -> void:
	var board: BoardModel = BB.with_counts({"R": 19, "Y": 20, "B": 20, "G": 19},
			{Vector2i(6, 2): "R", Vector2i(6, 6): "O", Vector2i(6, 5): "GC"})
	board.palette = BB.spread_palette()
	board.moves = 5
	var ys: Array[Vector2i] = BB.find_color(board, "Y")
	var bare: Array = [Vector2i(6, 2)]
	for y in range(9):
		bare.append(Vector2i(0, y))
	assert_eq(BB.dew_level(board, bare), 71, "precondition")
	board.goals = ["OB04"]
	var t: Variant = track_dew(board, [obstacle_goal("OB04", 72)])
	if t == null:
		return
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(6, 6), Vector2i(6, 5))
	assert_eq(_at(EV.cells_of(events, "crane_target"), 0), Vector2i(6, 2), "distance 4")
	assert_true(BB.has_dew(board, 6, 2))
	assert_true(t.is_goal_done(0), "72/72")
	var conv: Array = EV.of_type(events, "orb_fire")
	assert_eq(conv.size(), 1)
	if conv.size() == 1:
		assert_eq(conv[0].color, "Y", "after the R is cleared: 19 R, 20 Y, 20 B, 19 G; Y and B tie, Y first (IR-47)")
		assert_eq(conv[0].cells.size(), 20, "all 20 Y")
		for c in conv[0].cells:
			assert_eq(board_color_before(ys, c), true, "%s held a Y" % c)
	assert_eq(units(t, 0), 72, "dew progress stays 72/72 (IR-61)")
	assert_eq(EV.count(events, "win"), 1)


func board_color_before(ys: Array[Vector2i], c: Vector2i) -> bool:
	return ys.has(c)


func test_IR94_covered_pieces_and_specials_are_not_converted() -> void:
	var reserved: Dictionary = {Vector2i(8, 8): ".", Vector2i(0, 8): "R", Vector2i(2, 8): "R", Vector2i(4, 8): "R",
			Vector2i(6, 8): "RF", Vector2i(1, 7): "RF"}
	var board: BoardModel = _board({"R": 17, "Y": 18, "B": 16, "G": 16}, reserved)
	board.add_content("OB02", 8, 8, 1)
	board.goals = ["OB02"]
	for c in [Vector2i(0, 8), Vector2i(2, 8), Vector2i(4, 8)]:
		board.set_overlay(c.x, c.y, "OB03", 1)
	track(board, [obstacle_goal("OB02", 1)])
	var events: Array[BoardEvent] = _swap(board)
	assert_eq(_at(EV.cells_of(events, "crane_target"), 0), Vector2i(8, 8))
	var conv: Array = EV.of_type(events, "orb_fire")
	assert_eq(conv.size(), 1)
	if conv.size() == 1:
		assert_eq(conv[0].color, "Y", "only 17 uncovered R count; Y has 18")
		for c in [Vector2i(0, 8), Vector2i(2, 8), Vector2i(4, 8), Vector2i(6, 8), Vector2i(1, 7)]:
			assert_false(conv[0].cells.has(c), "%s is not converted" % c)
		assert_eq(conv[0].cells.size(), 18)


func test_IR94_converted_cranes_fly_lowest_then_leftmost() -> void:
	var board: BoardModel = BB.blank()
	board.palette = BB.spread_palette()
	board.moves = 10
	BB.put(board, "O", [[4, 5]])
	BB.put(board, "GC", [[4, 4]])
	BB.put(board, "R", [[2, 1], [6, 1], [2, 7]])
	BB.put(board, "Y", [[0, 0], [8, 0]])
	BB.put(board, "B", [[0, 8], [8, 8]])
	BB.put(board, "G", [[4, 0], [4, 8]])
	var plain: Array = [Vector2i(4, 5), Vector2i(4, 4), Vector2i(2, 1), Vector2i(6, 1), Vector2i(2, 7), Vector2i(0, 0), Vector2i(8, 0),
			Vector2i(0, 8), Vector2i(8, 8), Vector2i(4, 0), Vector2i(4, 8)]
	var n: int = 0
	for y in range(9):
		for x in range(9):
			if not plain.has(Vector2i(x, y)):
				board.add_content("OB02", x, y, 1)
				n += 1
	board.goals = ["OB02"]
	track(board, [obstacle_goal("OB02", n)])
	var events: Array[BoardEvent] = _swap(board)
	assert_eq(EV.cells_of(events, "crane_takeoff").slice(1, 4), [Vector2i(2, 7), Vector2i(2, 1), Vector2i(6, 1)])
	var conv: Array = EV.of_type(events, "orb_fire")
	assert_eq(conv.size(), 1)
	if conv.size() == 1:
		assert_eq(conv[0].color, "R")
		assert_eq(conv[0].cells.size(), 3)


func test_IR94_each_converted_crane_is_its_own_special() -> void:
	var board: BoardModel = _board({"R": 22, "Y": 20, "B": 18, "G": 18}, {Vector2i(8, 0): "."})
	board.add_content("OB02", 8, 0, 3)
	board.goals = ["OB02"]
	track(board, [obstacle_goal("OB02", 1)])
	var events: Array[BoardEvent] = _swap(board)
	var lands: Array = EV.cells_of(events, "crane_landing")
	assert_eq(lands.size(), 23, "1 carried + 22 converted")
	assert_eq(lands.slice(0, 3), [Vector2i(8, 0), Vector2i(8, 0), Vector2i(8, 0)], "carried, 1st and 2nd converted all hit the bramble")
	assert_eq(EV.cells_of(events, "crane_target").slice(0, 3), [Vector2i(8, 0), Vector2i(8, 0), Vector2i(8, 0)])
	assert_eq(board.content_hp(8, 0), 0)
	assert_eq(EV.count(events, "goal_done"), 1)
	var i_done: int = EV.index_of(events, "goal_done")
	assert_true(i_done > EV.index_of(events, "crane_landing", 2), "goal done at the 3rd landing")
	assert_true(i_done < EV.index_of(events, "crane_landing", 3), "not before it: no single Crane took two layers")
	assert_eq(EV.count(events, "win"), 1)
	assert_eq(board.moves, 9)


func test_IR94_multicell_pillar_takes_one_hit_per_crane() -> void:
	var board: BoardModel = _board({"R": 22, "Y": 18, "B": 18, "G": 17}, {Vector2i(7, 0): ".", Vector2i(8, 0): ".", Vector2i(7, 1): ".", Vector2i(8, 1): "."})
	board.add_content("OB06", 7, 0, 3, 2, 2)
	board.goals = ["OB06"]
	track(board, [obstacle_goal("OB06", 1)])
	var events: Array[BoardEvent] = _swap(board)
	assert_eq(board.content_hp(7, 0), 0, "pillar gone")
	assert_eq(EV.count(events, "goal_done"), 1)
	var i_done: int = EV.index_of(events, "goal_done")
	assert_true(i_done > EV.index_of(events, "crane_landing", 2), "carried, 1st and 2nd converted: one hp each")
	assert_true(i_done < EV.index_of(events, "crane_landing", 3), "no Crane took more than one hp")


func test_IR94_a_converted_cranes_takeoff_is_its_own_hit() -> void:
	var board: BoardModel = _board({"R": 20, "Y": 20, "B": 18, "G": 18}, {Vector2i(0, 0): ".", Vector2i(8, 0): ".", Vector2i(0, 8): "R"})
	board.add_content("OB02", 0, 0, 1)
	board.add_content("OB02", 8, 0, 1)
	board.set_underlay(0, 8, "OB10", 1)
	board.goals = ["OB02"]
	track(board, [obstacle_goal("OB02", 2)])
	var events: Array[BoardEvent] = _swap(board)
	assert_eq(_at(EV.cells_of(events, "crane_takeoff"), 1), Vector2i(0, 8), "lowest then left-most R")
	assert_eq(_at(EV.cells_of(events, "crane_target"), 1), Vector2i(8, 0))
	assert_eq(board.underlay_hp(0, 8), 0, "the goo is removed by the take-off")
	assert_eq(board.content_hp(8, 0), 0)
	assert_eq(EV.count(events, "goal_done"), 1)


func test_IR94_drop_item_target_is_collected_before_the_conversion() -> void:
	var board: BoardModel = _board({"R": 22, "Y": 20, "B": 18, "G": 18}, {Vector2i(6, 2): "H"})
	board.goals = ["OB11"]
	track(board, [obstacle_goal("OB11", 1)])
	var events: Array[BoardEvent] = _swap(board)
	assert_eq(_at(EV.cells_of(events, "crane_target"), 0), Vector2i(6, 2))
	assert_eq(board.collected_count("OB11"), 1)
	assert_true(EV.index_of(events, "goal_done") < EV.index_of(events, "orb_fire"), "goal done before the conversion")
	assert_eq(EV.count(events, "win"), 1)


func test_IR94_fragment_target_is_collected_and_never_destroyed() -> void:
	var board: BoardModel = _board(COUNTS, {Vector2i(6, 2): "Q", Vector2i(0, 0): "."})
	board.add_content("OB02", 0, 0, 1)
	board.goals = ["fragment", "OB02"]
	track(board, [obstacle_goal("OB11", 1, true), obstacle_goal("OB02", 1)])
	var events: Array[BoardEvent] = _swap(board)
	var targets: Array = EV.cells_of(events, "crane_target")
	assert_eq(_at(targets, 0), Vector2i(6, 2), "the unfreed fragment first (IR-49)")
	assert_eq(board.collected_count("fragment"), 1)
	assert_eq(_at(targets, 1), Vector2i(0, 0), "the 1st converted Crane aims at the only goal left")
	assert_eq(board.content_hp(0, 0), 0)
	assert_eq(EV.count(events, "win"), 1)


func test_IR94_no_uncovered_plain_piece_ends_the_combo_after_the_landing() -> void:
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
	board.set_underlay(4, 4, "OB10", 1)
	board.set_underlay(4, 5, "OB10", 1)
	var events: Array[BoardEvent] = _swap(board)
	assert_eq(EV.cells_of(events, "crane_target"), [Vector2i(8, 8)])
	assert_eq(EV.cells_of(events, "crane_takeoff"), [Vector2i(4, 5)])
	assert_eq(EV.cells_of(events, "crane_landing"), [Vector2i(8, 8)])
	assert_eq(EV.count(events, "goal_done"), 1)
	for e in EV.of_type(events, "orb_fire"):
		assert_eq(e.color, "", "no colour named")
		assert_eq(e.cells.size(), 0, "nothing converted")
	assert_eq(EV.count(events, "crane_target"), 1, "no further Crane")
	assert_eq(board.moves, 9)
	assert_eq(board.overlay_hp(0, 0), 2, "covered pieces untouched")
	assert_eq(board.underlay_hp(4, 5), 0, "the Crane's take-off cell takes a hit")
	assert_eq(board.underlay_hp(4, 4), 1, "the Orb's cell is not hit when picked up (row 125)")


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
