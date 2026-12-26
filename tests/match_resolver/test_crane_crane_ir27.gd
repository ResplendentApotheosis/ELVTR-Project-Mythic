# GUT tests for IR-27 (13 Dec 2026, OQ-160, GDD row 160): Crane + Crane is a combo. One move; 3 Paper Cranes fly one after
# another, all from the launch cell L = the swap's target cell (the dragged Crane's cell after the swap); each Crane is its
# own special (own take-off hit, own full landing, own hits); each takes a different target when there are enough.
# Test numbers (T1 ...) are the numbered test cases of IR-27 in spec/interaction_rules.md.
# PROVISIONAL rules waiting on the owner are tested as written and carry the OQ number in the test name:
#   OQ-174 (the other swapped cell is emptied with no hit), OQ-175 (a special set off by a flight waits for the 3rd Crane),
#   OQ-176 (how "a different target" is read; used by T1-T4, T7 and T10).
# Coordinates are (x, y). Refills use a 12-colour palette so no cascade forms. Check: run the GUT suite.
extends "res://tests/helpers/goal_test_base.gd"

const SWAP_FROM: Vector2i = Vector2i(4, 5)
const SWAP_TO: Vector2i = Vector2i(4, 4)


## 9x9, Cranes at (4,4) and (4,5), `goals` ids for the Crane, tracker attached to `tracker_goals`.
func _board(moves: int = 10) -> BoardModel:
	var board: BoardModel = BB.blank()
	board.palette = BB.spread_palette()
	board.moves = moves
	BB.put(board, "RC", [[4, 4]])
	BB.put(board, "YC", [[4, 5]])
	return board


func _three_brambles(moves: int = 10) -> BoardModel:
	var board: BoardModel = _board(moves)
	for c in [[0, 0], [8, 0], [8, 8]]:
		board.add_content("OB02", c[0], c[1], 1)
	board.goals = ["OB02"]
	track(board, [obstacle_goal("OB02", 3)])
	return board


func _swap(board: BoardModel, from: Vector2i = SWAP_FROM, to: Vector2i = SWAP_TO) -> Array[BoardEvent]:
	return MatchResolver.swap(board, from, to)


func _flights_ok(events: Array, launch: Vector2i, targets: Array) -> void:
	assert_eq(EV.cells_of(events, "crane_target"), targets, "targets in flight order")
	assert_eq(EV.cells_of(events, "crane_takeoff"), [launch, launch, launch], "3 take-offs, every one from the launch cell")
	assert_eq(EV.cells_of(events, "crane_landing"), targets, "3 landings on the targets")


# ---------------------------------------------------------------- T1 basic combo and event order

func test_IR27_T1_OQ174_basic_combo_event_order_and_one_move() -> void:
	var board: BoardModel = _three_brambles()
	var events: Array[BoardEvent] = _swap(board)
	assert_eq(EV.count(events, "invalid_swap"), 0, "accepted")
	assert_eq(board.moves, 9, "one move")
	_flights_ok(events, Vector2i(4, 4), [Vector2i(0, 0), Vector2i(8, 0), Vector2i(8, 8)])
	assert_false(EV.cells_of(events, "crane_takeoff").has(Vector2i(4, 5)), "none from the other Crane's cell (4,5)")
	var steps: Array = ["crane_target", "crane_takeoff", "crane_landing", "goal_done", "fall", "refill", "win"]
	assert_eq(EV.sequence(events, steps),
		["crane_target", "crane_takeoff", "crane_landing", "fall", "refill",
		"crane_target", "crane_takeoff", "crane_landing", "fall", "refill",
		"crane_target", "crane_takeoff", "crane_landing", "goal_done", "fall", "refill", "win"],
		"each Crane flies and the board settles before the next; goal done after the 3rd landing")
	assert_eq(EV.count(events, "win"), 1)


func test_IR27_T1_last_move_wins_no_fail_no_finale_rockets() -> void:
	var board: BoardModel = _three_brambles(1)
	var events: Array[BoardEvent] = _swap(board)
	assert_eq(board.moves, 0)
	assert_eq(EV.count(events, "win"), 1, "a win event")
	assert_eq(EV.count(events, "fail"), 0, "no fail event (IR-57)")
	assert_eq(MatchResolver.fire_finale(board).size(), 0, "0 finale Rockets (IR-56)")


# ---------------------------------------------------------------- T2 the drag direction matters

func test_IR27_T2_dragging_the_other_way_moves_the_launch_cell() -> void:
	var board: BoardModel = _three_brambles()
	var events: Array[BoardEvent] = _swap(board, Vector2i(4, 4), Vector2i(4, 5))
	assert_eq(board.moves, 9)
	_flights_ok(events, Vector2i(4, 5), [Vector2i(8, 8), Vector2i(0, 0), Vector2i(8, 0)])
	assert_false(EV.cells_of(events, "crane_takeoff").has(Vector2i(4, 4)), "none from the emptied cell (4,4)")


# ---------------------------------------------------------------- T3 own special: different cells of one obstacle

func test_IR27_T3_each_crane_is_its_own_special_three_cells_of_one_pillar() -> void:
	var board: BoardModel = _board()
	board.add_content("OB06", 7, 0, 3, 2, 2)
	board.goals = ["OB06"]
	track(board, [obstacle_goal("OB06", 1)])
	var events: Array[BoardEvent] = _swap(board)
	assert_eq(EV.cells_of(events, "crane_landing"), [Vector2i(7, 1), Vector2i(7, 0), Vector2i(8, 1)],
		"three landings on three different pillar cells, nearest first, ties top-most")
	assert_eq(board.content_hp(7, 0), 0, "hp 3 -> 2 -> 1 -> 0: one hit per Crane, none took two")
	assert_eq(EV.count(events, "goal_done"), 1)
	assert_eq(EV.count(events, "win"), 1)


# ---------------------------------------------------------------- T4 fewer targets than Cranes: they share

func test_IR27_T4_one_obstacle_all_three_cranes_land_on_it() -> void:
	var board: BoardModel = _board()
	board.add_content("OB02", 6, 2, 3)
	board.goals = ["OB02"]
	track(board, [obstacle_goal("OB02", 1)])
	var events: Array[BoardEvent] = _swap(board)
	assert_eq(EV.cells_of(events, "crane_landing"), [Vector2i(6, 2), Vector2i(6, 2), Vector2i(6, 2)], "all three share (6,2)")
	assert_eq(board.content_hp(6, 2), 0, "layers 2, then 1, then removed")
	assert_eq(EV.count(events, "goal_done"), 1, "goal done after the 3rd landing")
	assert_eq(EV.count(events, "win"), 1)


func test_IR27_T4_two_obstacles_the_third_crane_shares() -> void:
	var board: BoardModel = _board()
	board.add_content("OB02", 6, 2, 3)
	board.add_content("OB02", 0, 0, 1)
	board.goals = ["OB02"]
	track(board, [obstacle_goal("OB02", 2)])
	var events: Array[BoardEvent] = _swap(board)
	assert_eq(EV.cells_of(events, "crane_landing"), [Vector2i(6, 2), Vector2i(0, 0), Vector2i(6, 2)],
		"Crane 1 (6,2) nearest, Crane 2 leaves it out and takes (0,0), Crane 3 shares (6,2)")
	assert_eq(board.content_hp(6, 2), 1, "3 layers -> 2 -> (untouched by Crane 2) -> 1")
	assert_eq(board.content_hp(0, 0), 0, "(0,0) removed by Crane 2")


# ---------------------------------------------------------------- T5 every take-off hits the launch cell

func test_IR27_T5_three_takeoffs_hit_the_launch_cell_three_times() -> void:
	var board: BoardModel = _board()
	board.add_content("OB02", 6, 2, 3)
	board.set_underlay(4, 4, "OB10", 3)
	board.goals = ["OB02"]
	track(board, [obstacle_goal("OB02", 1)])
	var events: Array[BoardEvent] = _swap(board)
	assert_eq(EV.count(events, "crane_takeoff"), 3)
	assert_eq(board.underlay_hp(4, 4), 0, "goo hp 3 removed by three take-off hits")
	assert_eq(board.content_hp(6, 2), 0, "bramble removed by the three landings")


func test_IR27_T5_goo_with_four_hit_points_keeps_exactly_one() -> void:
	var board: BoardModel = _board()
	board.add_content("OB02", 6, 2, 3)
	board.set_underlay(4, 4, "OB10", 4)
	board.goals = ["OB02"]
	track(board, [obstacle_goal("OB02", 1)])
	_swap(board)
	assert_eq(board.underlay_hp(4, 4), 1, "exactly three take-off hits: 4 -> 1")


func test_IR27_T5_goo_with_one_hit_point_is_removed_by_the_first_takeoff() -> void:
	var board: BoardModel = _board()
	board.add_content("OB02", 6, 2, 3)
	board.set_underlay(4, 4, "OB10", 1)
	board.goals = ["OB02"]
	track(board, [obstacle_goal("OB02", 1)])
	_swap(board)
	assert_eq(board.underlay_hp(4, 4), 0, "removed; take-offs 2 and 3 clear a piece and hit nothing")
	assert_eq(board.content_hp(6, 2), 0)


# ---------------------------------------------------------------- T6 the other swapped cell takes no hit (PROVISIONAL, OQ-174)

func test_IR27_T6_OQ174_provisional_the_other_cranes_cell_is_emptied_with_no_hit() -> void:
	var board: BoardModel = _three_brambles()
	board.set_underlay(4, 5, "OB10", 1)
	var events: Array[BoardEvent] = _swap(board)
	assert_eq(board.underlay_hp(4, 5), 1, "goo at (4,5) untouched (OQ-174: no take-off, no hit there)")
	assert_eq(board.get_kind(4, 5), "plain", "(4,5) holds a refilled piece")
	for e in events:
		if e.type == "hit":
			assert_ne(e.cell, Vector2i(4, 5), "no hit event on (4,5)")


func test_IR27_T6_goo_under_the_launch_cell_is_removed_by_take_off_one() -> void:
	var board: BoardModel = _three_brambles()
	board.set_underlay(4, 4, "OB10", 1)
	_swap(board)
	assert_eq(board.underlay_hp(4, 4), 0, "removed by take-off 1")


# ---------------------------------------------------------------- T7 cart: three landings free one piece each (CHANGED 25 Dec 2026, IR-210: the shrine is the harvest cart, no hp)

func test_IR27_T7_cart_three_landings_finish_it() -> void:
	var board: BoardModel = _board()
	BB.add_cart(board, 5, 1, {"R": 3})
	board.goals = ["OB05"]
	track(board, [obstacle_goal("OB05", 1)])
	var events: Array[BoardEvent] = _swap(board)
	assert_eq(EV.cells_of(events, "crane_landing"), [Vector2i(5, 2), Vector2i(6, 2), Vector2i(5, 1)], "three different cart cells")
	assert_eq(EV.count(events, "cart_piece_freed"), 3, "one piece per landing")
	assert_eq(EV.count(events, "cart_done"), 1, "the 3rd landing finishes it")
	assert_eq(board.content_id(5, 1), "", "the cart is removed (IR-211)")


func test_IR27_T7_cart_landings_free_one_each_and_there_is_no_hp_to_lose() -> void:
	var board: BoardModel = _board()
	BB.add_cart(board, 5, 1, {"R": 4}, 3)
	board.goals = ["OB05"]
	track(board, [obstacle_goal("OB05", 1)])
	var events: Array[BoardEvent] = _swap(board)
	assert_eq(EV.count(events, "crane_landing"), 3)
	assert_eq(BB.cart_need(board, 5, 1, "R"), 1, "4 - 3 landings = 1 R")
	assert_eq(EV.count(events, "cart_done"), 0)


# ---------------------------------------------------------------- T8 last goal done by the 2nd Crane: the 3rd still flies

func test_IR27_T8_third_crane_still_flies_after_the_last_goal() -> void:
	var board: BoardModel = _board(1)
	board.add_content("OB02", 0, 0, 1)
	board.add_content("OB02", 8, 8, 1)
	board.goals = ["OB02"]
	track(board, [obstacle_goal("OB02", 2)])
	var events: Array[BoardEvent] = _swap(board)
	assert_eq(EV.cells_of(events, "crane_landing").slice(0, 2), [Vector2i(0, 0), Vector2i(8, 8)], "Crane 1 and 2 clear the brambles")
	assert_eq(EV.count(events, "crane_takeoff"), 3, "the 3rd Crane still takes off")
	assert_eq(EV.count(events, "crane_landing"), 3, "and lands (a seeded random piece, IR-49)")
	assert_eq(board.moves, 0)
	assert_eq(EV.count(events, "win"), 1, "a win event")
	assert_gt(EV.index_of(events, "win"), EV.index_of(events, "crane_landing", 2), "after the 3rd landing and the settle")
	assert_eq(EV.count(events, "fail"), 0)
	assert_eq(MatchResolver.fire_finale(board).size(), 0, "0 finale Rockets")


# ---------------------------------------------------------------- T9 a special set off during the flights waits (PROVISIONAL, OQ-175)

func test_IR27_T9_OQ175_provisional_a_set_off_special_fires_after_the_third_crane() -> void:
	var board: BoardModel = _three_brambles()
	BB.put(board, "B-", [[4, 2]])
	var events: Array[BoardEvent] = _swap(board)
	assert_eq(EV.count(events, "crane_landing"), 3)
	assert_eq(EV.cells_of(events, "rocket_fire"), [Vector2i(4, 4)], "the Rocket fell to (4,4), was lifted by take-off 2 and fires from (4,4)")
	if EV.count(events, "rocket_fire") != 1:
		fail_test("the Rocket must fire exactly once, got %d" % EV.count(events, "rocket_fire"))
		return
	assert_gt(EV.index_of(events, "rocket_fire"), EV.index_of(events, "crane_landing", 2), "only after the 3rd Crane has landed")
	var fire: BoardEvent = EV.of_type(events, "rocket_fire")[0]
	assert_true(EV.same_set(EV.to_set(fire.cells), EV.to_set(EV.row_cells(4))), "along row 4")


# ---------------------------------------------------------------- T10 dew (IR-53 test 27)

func test_IR27_T10_IR53_each_landing_gives_its_target_dew() -> void:
	var board: BoardModel = BB.blank()
	board.palette = BB.spread_palette()
	board.moves = 5
	BB.put(board, "Y", [[6, 2]])
	var bare: Array = [Vector2i(6, 2)]
	for y in range(9):
		bare.append(Vector2i(0, y))
	assert_eq(BB.dew_level(board, bare), 71, "precondition: 71 cells have dew")
	BB.put(board, "GC", [[4, 4]])
	BB.put(board, "YC", [[4, 5]])
	board.goals = ["OB04"]
	var t: Variant = track_dew(board, [obstacle_goal("OB04", 81)])   # 17 Dec 2026: the count is the playable cells (IR-61)
	if t == null:
		return
	assert_eq(units(t, 0), 71, "71/81 before the swap")
	var events: Array[BoardEvent] = _swap(board)
	assert_eq(EV.cells_of(events, "crane_landing"), [Vector2i(6, 2), Vector2i(0, 4), Vector2i(0, 3)],
		"Crane 1 the goal target, Crane 2 and 3 the nearest cells still without dew: (0,4) 4.00, then (0,3) 4.12 (top-most of the tie)")
	assert_eq(BB.dew_cells(board).size(), 74, "74 cells have dew")
	assert_true(BB.has_dew(board, 6, 2) and BB.has_dew(board, 0, 4) and BB.has_dew(board, 0, 3), "each landing target has dew")
	assert_eq(units(t, 0), 74, "the goal shows 74/81 (IR-53 test 27)")
	assert_false(t.is_goal_done(0), "not done: 7 cells still lack dew")
	assert_eq(EV.count(events, "win"), 0, "not won")


# ---------------------------------------------------------------- T11 other Crane swaps are not this rule

func test_IR27_T11_crane_plus_firecracker_is_ir91_not_three_cranes() -> void:
	var board: BoardModel = BB.blank()
	board.palette = BB.spread_palette()
	board.moves = 10
	BB.put(board, "GC", [[4, 4]])
	BB.put(board, "RF", [[4, 5]])
	board.add_content("OB02", 7, 7, 1)
	board.goals = ["OB02"]
	var events: Array[BoardEvent] = _swap(board)
	assert_eq(EV.count(events, "crane_takeoff"), 1, "one Crane flight: IR-91, not 3 Cranes")
	assert_eq(EV.count(events, "blast"), 1, "the Firecracker's one blast")


func test_IR27_T11_a_single_crane_swapped_with_a_plain_piece_flies_alone() -> void:
	var board: BoardModel = BB.blank()
	board.palette = BB.spread_palette()
	board.moves = 10
	BB.put(board, "GC", [[4, 4]])
	BB.put(board, "G", [[4, 3]])
	board.add_content("OB02", 7, 7, 1)
	board.goals = ["OB02"]
	var events: Array[BoardEvent] = _swap(board, Vector2i(4, 4), Vector2i(4, 3))
	assert_eq(EV.count(events, "crane_takeoff"), 1)


# ---------------------------------------------------------------- T12 + IR-96 note

func test_IR27_T12_a_crane_crane_swap_is_never_refused() -> void:
	# Cranes with no obstacle, no goal and no neighbours of the same colour: still accepted, one move.
	var board: BoardModel = _board()
	var events: Array[BoardEvent] = _swap(board)
	assert_eq(EV.count(events, "invalid_swap"), 0, "never refused or snapped back")
	assert_eq(board.moves, 9)
	assert_eq(EV.count(events, "crane_takeoff"), 3, "3 Cranes fly")


# ---------------------------------------------------------------- IR-159 (22 Dec 2026, OQ-244, OQ-246 default): a PULLED Crane + Crane also bumps
# The bump flag is the 4th argument of MatchResolver.swap (tests/API_CONTRACT.md section 43). Without the flag everything above is unchanged.

const BumpApi := preload("res://tests/helpers/bump_api.gd")
const FOUR: Array = [Vector2i(0, 0), Vector2i(8, 0), Vector2i(0, 8), Vector2i(8, 8)]


## Cranes at (4,4) and (4,5), a third Crane E at (4,3); four 1-layer brambles in the corners are the goal.
func _four_goals(moves: int = 10) -> BoardModel:
	var board: BoardModel = _board(moves)
	BB.put(board, "BC", [[4, 3]])
	for c in FOUR:
		board.add_content("OB02", c.x, c.y, 1)
	board.goals = ["OB02"]
	track(board, [obstacle_goal("OB02", 4)])
	return board


func test_IR159_T1_pulled_crane_crane_next_to_a_third_crane_gives_4_flights_and_the_win() -> void:
	var board: BoardModel = _four_goals()
	board.set_underlay(4, 5, "OB10", 1)
	var events: Array[BoardEvent] = BumpApi.swap(board, SWAP_FROM, SWAP_TO, true)   # d 1.2: the flag is on
	assert_eq(EV.count(events, "invalid_swap"), 0)
	assert_eq(board.moves, 9, "one move")
	assert_eq(BumpApi.pairs(events), [[Vector2i(4, 4), Vector2i(4, 3), "crane"]], "one bump event (4,4) -> (4,3)")
	assert_eq(EV.cells_of(events, "crane_takeoff"), [Vector2i(4, 4), Vector2i(4, 4), Vector2i(4, 4), Vector2i(4, 3)], "3 at (4,4), 1 at (4,3)")
	assert_eq(EV.cells_of(events, "crane_target"), [Vector2i(0, 0), Vector2i(8, 0), Vector2i(0, 8), Vector2i(8, 8)],
		"all four goals are 5.66 from L: top-most then left-most; E takes the only goal left")
	assert_eq(EV.cells_of(events, "crane_landing"), [Vector2i(0, 0), Vector2i(8, 0), Vector2i(0, 8), Vector2i(8, 8)])
	assert_lt(EV.index_of(events, "bump"), EV.index_of(events, "crane_target", 0), "bump before the flights")
	assert_gt(EV.index_of(events, "crane_target", 3), EV.index_of(events, "crane_landing", 2), "E flies after the combo's 3rd landing")
	assert_eq(EV.count(events, "win"), 1)
	assert_eq(EV.count(events, "fail"), 0)
	assert_eq(board.underlay_hp(4, 5), 1, "the swapped cell (4,5) was emptied with no hit")


func test_IR159_T2_soft_swap_of_the_same_board_is_the_plain_combo() -> void:
	var board: BoardModel = _four_goals()
	var events: Array[BoardEvent] = _swap(board)   # no flag: d 0.8
	assert_eq(EV.count(events, "bump"), 0)
	assert_eq(EV.count(events, "crane_takeoff"), 3, "3 flights")
	assert_eq(EV.cells_of(events, "crane_takeoff"), [Vector2i(4, 4), Vector2i(4, 4), Vector2i(4, 4)], "all 3 from (4,4)")
	assert_ne(board.get_kind(4, 3), "crane", "(4,3) holds no Crane: E fell")
	assert_eq(board.get_kind(4, 5), "crane", "E fell 2 cells and ends as a Crane at (4,5)")
	assert_eq(EV.cells_of(events, "crane_landing"), [Vector2i(0, 0), Vector2i(8, 0), Vector2i(0, 8)], "landings in the corners")
	assert_eq(units(board.get("goal_tracker"), 0), 3, "goal 3/4")
	assert_eq(board.moves, 9)
	assert_eq(EV.count(events, "win"), 0)
	var explicit: BoardModel = _four_goals()
	var again: Array[BoardEvent] = BumpApi.swap(explicit, SWAP_FROM, SWAP_TO, false)
	assert_eq(again.map(func(e): return e.type), events.map(func(e): return e.type), "flag false = no flag")


func test_IR159_T3_the_drag_direction_decides_which_cranes_touch() -> void:
	var board: BoardModel = _four_goals()
	var events: Array[BoardEvent] = BumpApi.swap(board, SWAP_TO, SWAP_FROM, true)   # the upper Crane dragged down: L = (4,5)
	assert_eq(EV.count(events, "bump"), 0, "E at (4,3) does not touch (4,5)")
	assert_eq(EV.cells_of(events, "crane_takeoff"), [Vector2i(4, 5), Vector2i(4, 5), Vector2i(4, 5), Vector2i(4, 5)],
		"E falls into L (4,5), is set off by IR-41: 4 take-offs, all at (4,5)")
	assert_eq(EV.count(events, "crane_landing"), 4, "4 landings")
	assert_eq(EV.cells_of(events, "crane_landing"), [Vector2i(0, 8), Vector2i(8, 8), Vector2i(0, 0), Vector2i(8, 0)], "corners in IR-49 order from L (4,5): 5.00 ties, then 6.40 ties; E takes the last goal")
	assert_eq(EV.count(events, "goal_done"), 1)
	assert_eq(EV.count(events, "win"), 1, "a win after the settle")
	assert_eq(board.moves, 9)


func test_IR159_T4_several_cranes_touching_L_still_one_extra() -> void:
	var board: BoardModel = _four_goals()
	BB.put(board, "GC", [[3, 4], [5, 4]])
	var events: Array[BoardEvent] = BumpApi.swap(board, SWAP_FROM, SWAP_TO, true)
	assert_eq(BumpApi.cells(events), [Vector2i(4, 3)], "only the Crane straight ahead")
	assert_eq(EV.count(events, "crane_takeoff"), 4, "4 flights, not 6")
	assert_eq(board.get_kind(3, 4), "crane")
	assert_eq(board.get_kind(5, 4), "crane")
