# GUT tests for IR-91 (Paper Crane + Firecracker combo, 4 Dec 2026; one blast since 13 Dec 2026, OQ-158): the Crane carries the
# Firecracker to its usual target and the 3x3 blast goes off once at the landing. API: tests/API_CONTRACT.md. Check: run the GUT suite.
# Coordinates are (x, y). Basic setup: Crane (2,6), Firecracker (2,7); swap (2,7)->(2,6) puts the Firecracker on
# (2,6) and the Crane on (2,7). Refills use a 12-colour palette so no cascade forms.
extends "res://tests/helpers/goal_test_base.gd"

const SWAP_FROM: Vector2i = Vector2i(2, 7)
const SWAP_TO: Vector2i = Vector2i(2, 6)
const ORDER: Array = ["crane_target", "crane_takeoff", "crane_landing", "goal_done", "blast", "fall", "refill", "win"]


## 9x9 board, Crane (2,6), Firecracker (2,7), tracker attached. Returns null (and fails) if the tracker is missing.
func _board(moves: int, goal_id: String = "OB02", goal_count: int = 1) -> BoardModel:
	var board: BoardModel = BB.blank()
	board.palette = BB.spread_palette()
	board.moves = moves
	BB.put(board, "RC", [[2, 6]])
	BB.put(board, "YF", [[2, 7]])
	board.goals = [goal_id]
	return board


func _bramble_board(moves: int = 10, layers: int = 1) -> BoardModel:
	var board: BoardModel = _board(moves)
	board.add_content("OB02", 6, 2, layers)
	track(board, [obstacle_goal("OB02", 1)])
	return board


func _swap(board: BoardModel, from: Vector2i = SWAP_FROM, to: Vector2i = SWAP_TO) -> Array[BoardEvent]:
	return MatchResolver.swap(board, from, to)


# ---------------------------------------------------------------- basic combo and order

func test_IR91_basic_combo_event_order_and_one_move() -> void:
	var board: BoardModel = _bramble_board()
	var events: Array[BoardEvent] = _swap(board)
	assert_eq(EV.count(events, "invalid_swap"), 0, "accepted")
	assert_eq(board.moves, 9, "one move")
	assert_eq(EV.cells_of(events, "crane_target"), [Vector2i(6, 2)], "the Crane flies once, to the bramble")
	assert_eq(EV.cells_of(events, "crane_takeoff"), [Vector2i(2, 7)], "take-off from the Crane's cell after the swap")
	assert_eq(EV.cells_of(events, "crane_landing"), [Vector2i(6, 2)])
	assert_eq(board.content_hp(6, 2), 0, "bramble removed by the landing")
	assert_eq(EV.blast_centres(events, 1), [Vector2i(6, 2)], "blast 1 is centred on the landing, not on the swap")
	assert_eq(EV.count(events, "blast"), 1, "exactly one blast, none on (2,6) or (2,7)")
	var first_blast: BoardEvent = EV.of_type(events, "blast")[0]
	assert_true(EV.same_set(EV.to_set(first_blast.cells), EV.to_set(EV.rect_cells(5, 1, 7, 3))), "x 5-7, y 1-3")
	assert_eq(EV.sequence(events, ORDER),
			["crane_target", "crane_takeoff", "crane_landing", "goal_done", "blast", "fall", "refill", "win"],
			"IR-91 event order")


func test_IR91_last_move_wins_no_fail_no_finale_rockets() -> void:
	var board: BoardModel = _bramble_board(1)
	var events: Array[BoardEvent] = _swap(board)
	assert_eq(board.moves, 0)
	assert_eq(EV.count(events, "win"), 1)
	assert_eq(EV.count(events, "fail"), 0, "no fail event")
	assert_eq(MatchResolver.fire_finale(board).size(), 0, "0 finale Rockets")


func test_IR91_dragging_the_crane_gives_the_same_result() -> void:
	var a: BoardModel = _bramble_board()
	var ea: Array[BoardEvent] = _swap(a)
	var b: BoardModel = _bramble_board()
	var eb: Array[BoardEvent] = _swap(b, SWAP_TO, SWAP_FROM)
	assert_eq(EV.sequence(eb, ORDER), EV.sequence(ea, ORDER), "same event list")
	assert_eq(EV.cells_of(eb, "crane_takeoff"), [Vector2i(2, 7)], "same positions after the swap")
	assert_eq(EV.blast_centres(eb, 1), [Vector2i(6, 2)], "blast on (6,2), not on the swap target (2,7)")
	assert_eq(b.moves, 9)


func test_IR91_replaces_the_old_fire_separately_behaviour() -> void:
	# The retired IR-27 case: Crane (4,4), Firecracker (4,5), swap (4,5)->(4,4). No blast on (4,4) or (4,5).
	var board: BoardModel = BB.blank()
	board.palette = BB.spread_palette()
	board.moves = 12
	BB.put(board, "GC", [[4, 4]])
	BB.put(board, "RF", [[4, 5]])
	board.add_content("OB02", 7, 7, 1)
	board.goals = ["OB02"]
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(4, 5), Vector2i(4, 4))
	assert_eq(EV.count(events, "invalid_swap"), 0)
	assert_eq(board.moves, 11)
	assert_eq(EV.count(events, "crane_target"), 1)
	assert_eq(EV.blast_centres(events, 1), [Vector2i(7, 7)], "blast on the landing")
	assert_false(EV.cells_of(events, "blast").has(Vector2i(4, 4)), "no blast on (4,4)")
	assert_false(EV.cells_of(events, "blast").has(Vector2i(4, 5)), "no blast on (4,5)")


# ---------------------------------------------------------------- one hit for the whole combo

func test_IR91_one_hit_for_the_whole_combo() -> void:
	var board: BoardModel = _board(10)
	board.add_content("OB02", 6, 2, 3)
	board.set_underlay(5, 2, "OB10", 2)
	board.set_overlay(7, 3, "OB03", 2)
	track(board, [obstacle_goal("OB02", 1)])
	_swap(board)
	assert_eq(board.content_hp(6, 2), 2, "bramble: the landing's hit only")
	assert_eq(board.underlay_hp(5, 2), 1, "goo hp 2 -> 1")
	assert_eq(board.overlay_hp(7, 3), 1, "moss hp 2 -> 1 (the blast hits once)")


func test_IR91_multicell_pillar_takes_one_hit() -> void:
	var board: BoardModel = _board(10, "OB06")
	board.add_content("OB06", 5, 1, 3, 2, 2)
	track(board, [obstacle_goal("OB06", 1)])
	var events: Array[BoardEvent] = _swap(board)
	assert_eq(EV.cells_of(events, "crane_target"), [Vector2i(5, 2)], "pillar cell closest to the Crane at (2,7)")
	assert_eq(board.content_hp(5, 1), 2, "landing and the blast together: one hit")


func test_IR91_takeoff_cell_inside_the_blast() -> void:
	var board: BoardModel = BB.blank()
	board.palette = BB.spread_palette()
	board.moves = 10
	BB.put(board, "RC", [[3, 4]])
	BB.put(board, "YF", [[4, 4]])
	board.add_content("OB02", 5, 4, 2)
	board.set_underlay(4, 4, "OB10", 2)
	board.goals = ["OB02"]
	track(board, [obstacle_goal("OB02", 1)])
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(3, 4), Vector2i(4, 4))
	assert_eq(EV.cells_of(events, "crane_takeoff"), [Vector2i(4, 4)], "the Crane is now on the goo cell")
	assert_eq(EV.cells_of(events, "crane_target"), [Vector2i(5, 4)])
	assert_eq(board.underlay_hp(4, 4), 1, "take-off hit only; the blast covering (4,4) adds none")
	assert_eq(board.content_hp(5, 4), 1, "landing hit only")
	assert_eq(EV.blast_centres(events, 1), [Vector2i(5, 4)])
	var first_blast: BoardEvent = EV.of_type(events, "blast")[0]
	assert_true(EV.same_set(EV.to_set(first_blast.cells), EV.to_set(EV.rect_cells(4, 3, 6, 5))), "x 4-6, y 3-5")
	assert_false(first_blast.cells.has(Vector2i(3, 4)), "(3,4) is outside the 3x3")


func test_IR91_special_in_the_blast_is_set_off_after_the_combo() -> void:
	var board: BoardModel = _bramble_board()
	BB.put(board, "B-", [[7, 3]])
	var events: Array[BoardEvent] = _swap(board)
	var seq: Array = EV.sequence(events, ["crane_landing", "blast", "fall", "refill", "rocket_fire", "win"])
	assert_eq(seq, ["crane_landing", "blast", "fall", "refill", "rocket_fire", "fall", "refill", "win"])
	assert_eq(EV.count(events, "rocket_fire"), 1, "fires once (lifted by the one blast)")
	assert_eq(EV.cells_of(events, "rocket_fire"), [Vector2i(7, 3)])
	var fire: BoardEvent = EV.of_type(events, "rocket_fire")[0]
	assert_true(EV.same_set(EV.to_set(fire.cells), EV.to_set(EV.row_cells(3))), "along row 3")


# ---------------------------------------------------------------- dew

## IR-91 test 7 board (9x9, dew goal 81, bramble goal at (6,6)); `dew_on` = the only cells that have dew. Returns [board, tracker].
func _dew_combo_board(dew_on: Array) -> Array:
	var board: BoardModel = _board(10, "OB04")
	board.goals = ["OB04", "OB02"]
	board.add_content("OB02", 6, 6, 1)
	var bare: Array = []
	for y in range(9):
		for x in range(9):
			if not dew_on.has(Vector2i(x, y)):
				bare.append(Vector2i(x, y))
	BB.dew_level(board, bare)
	var t: Variant = track_dew(board, [obstacle_goal("OB04", 81), obstacle_goal("OB02", 1)])
	return [board, t]


# CHANGED 24 Dec 2026 (IR-196): the carried Firecracker ties at 10 targets and the dew goal (79-80 hits left) wins the tie; with a carried Firecracker the best 3x3 holds the bramble (6,6) and 8 dew targets, and (5,7) is the
# nearest such centre to the take-off cell (2,7) (3.00). So the landing and the blast are on (5,7), not (6,6); dew rules (landing gives dew; the combo gives dew only when it starts on dew) are unchanged.
func test_IR91_IR53_7b_dew_under_the_pickup_cell_and_inside_the_blast_gives_none() -> void:
	# IR-91 test 7b (NEW 18 Dec 2026, OQ-208): dew under (2,6) (pick-up cell) and (5,5) (inside the blast) only; the take-off cell
	# (2,7) has none, so the combo gives none; the landing gives (5,7) dew (CHANGED 24 Dec 2026, IR-196: was (6,6)). Exactly 3 cells: (2,6), (5,5), (5,7); goal 3/81.
	var pair: Array = _dew_combo_board([Vector2i(2, 6), Vector2i(5, 5)])
	var board: BoardModel = pair[0]
	var t: Variant = pair[1]
	if t == null:
		return
	_swap(board)
	var dew: Array[Vector2i] = BB.dew_cells(board)
	assert_eq(dew.size(), 3, "3 cells have dew, got %s" % [dew])
	for c in [Vector2i(2, 6), Vector2i(5, 5), Vector2i(5, 7)]:
		assert_true(dew.has(c), "dew at %s" % c)
	assert_eq(units(t, 0), 3, "dew goal 3/81")


# CHANGED 24 Dec 2026 (IR-196): the landing is (5,7), not (6,6); see test 7b.
func test_IR91_IR53_7c_no_dew_at_all_only_the_landing_gives_dew() -> void:
	# IR-91 test 7c / IR-53 test 49 (NEW 18 Dec 2026): no dew anywhere; the landing on the uncovered dew target (6,6) gives it
	# dew; the 3x3 and the take-off cell get none: exactly 1 cell.
	var pair: Array = _dew_combo_board([])
	var board: BoardModel = pair[0]
	var t: Variant = pair[1]
	if t == null:
		return
	_swap(board)
	assert_eq(BB.dew_cells(board), [Vector2i(5, 7)] as Array[Vector2i], "only (5,7) has dew")
	assert_eq(units(t, 0), 1, "dew goal 1/81")


# CHANGED 24 Dec 2026 (IR-196): the landing is (5,7): the dew goal and the bramble goal both reach 10 targets (9 dew + the bramble) and the dew goal has more hits left, so it wins; the 3x3 around (5,7) holds the bramble (6,6) too. The area is x 4-6, y 6-8.
func test_IR91_IR53_dew_the_whole_area_for_the_whole_combo() -> void:
	# IR-91 test 7 (CHANGED 18 Dec 2026, OQ-208): dew under (2,7) only, the Crane's take-off cell. The combo starts on dew, so
	# the 9 cells (4-6, 6-8) (CHANGED 24 Dec 2026, was 5-7, 5-7) and the take-off cell (2,7) get dew: exactly 10 cells.
	var pair: Array = _dew_combo_board([Vector2i(2, 7)])
	var board: BoardModel = pair[0]
	var t: Variant = pair[1]
	if t == null:
		return
	var events: Array[BoardEvent] = _swap(board)
	assert_eq(EV.cells_of(events, "crane_target"), [Vector2i(5, 7)], "the dew goal: 80 hits left against 1; the 3x3 around (5,7) holds 8 dew targets plus the bramble; old rule: (6,6)")
	assert_eq(board.content_hp(6, 6), 0)
	var dew: Array[Vector2i] = BB.dew_cells(board)
	assert_eq(dew.size(), 10, "exactly 10 cells have dew: the 3x3 and the take-off cell (2,7)")
	for c in EV.rect_cells(4, 6, 6, 8):
		assert_true(dew.has(c), "dew at %s" % c)
	assert_true(dew.has(Vector2i(2, 7)), "dew on the take-off cell")
	for c in [Vector2i(2, 6), Vector2i(4, 5), Vector2i(5, 5)]:
		assert_false(dew.has(c), "no dew at %s (not covered; the pick-up cell too)" % c)
	assert_eq(units(t, 0), 10, "dew goal 10/81 (17 Dec 2026: the count is the playable cells, IR-61)")


func test_IR91_landing_on_a_dew_target_does_not_trigger_the_spread_goal_is_78_of_81_not_won() -> void:
	# IR-91 test 8, rewritten 17 Dec 2026: the dew count is the playable cells (81), so 78/81 is not done and nothing wins.
	var board: BoardModel = BB.blank()
	board.palette = BB.spread_palette()
	board.moves = 5
	BB.put(board, "Y", [[6, 2]])
	# Board redesigned 14 Dec 2026: 77 cells have dew; (6,2), (0,0), (0,4), (0,8) do not; every candidate has value 1.
	var bare: Array = [Vector2i(6, 2), Vector2i(0, 0), Vector2i(0, 4), Vector2i(0, 8)]
	assert_eq(BB.dew_level(board, bare), 77, "precondition")
	BB.put(board, "RC", [[6, 6]])
	BB.put(board, "YF", [[6, 5]])
	board.goals = ["OB04"]
	var t: Variant = track_dew(board, [obstacle_goal("OB04", 81)])
	if t == null:
		return
	assert_eq(units(t, 0), 77, "77/81 before the swap")
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(6, 6), Vector2i(6, 5))
	assert_eq(EV.cells_of(events, "crane_target"), [Vector2i(6, 2)], "distance 3 from the Crane at (6,5); (0,4) is 6.08")
	assert_true(BB.has_dew(board, 6, 2), "(6,2) has dew")
	for c in [Vector2i(0, 0), Vector2i(0, 4), Vector2i(0, 8)]:
		assert_false(BB.has_dew(board, c.x, c.y), "%s stays without dew" % c)
	assert_eq(units(t, 0), 78, "dew goal 78/81")
	assert_false(t.is_goal_done(0), "not done: 3 cells still lack dew")
	assert_eq(EV.count(events, "goal_done"), 0)
	assert_eq(EV.blast_centres(events, 1), [Vector2i(6, 2)])
	assert_eq(EV.count(events, "win"), 0, "no win")


# ---------------------------------------------------------------- not a combo

func test_IR91_not_a_combo_when_a_rocket_sets_both_off() -> void:
	var board: BoardModel = BB.blank()
	board.palette = BB.spread_palette()
	board.moves = 10
	BB.put(board, "R|", [[4, 0]])
	BB.put(board, "GC", [[4, 3]])
	BB.put(board, "YF", [[4, 6]])
	board.add_content("OB02", 1, 1, 3)
	board.goals = ["OB02"]
	var events: Array[BoardEvent] = MatchResolver.tap(board, Vector2i(4, 0))
	assert_eq(EV.blast_centres(events, 1), [Vector2i(4, 6)], "the Firecracker blasts on its own cell")
	assert_eq(EV.count(events, "blast"), 1, "no blast on the Crane's landing")
	assert_eq(EV.cells_of(events, "crane_takeoff"), [Vector2i(4, 3)])
	assert_eq(EV.cells_of(events, "crane_landing"), [Vector2i(1, 1)])
	assert_true(EV.index_of(events, "blast", 0) < EV.index_of(events, "crane_takeoff"), "Firecracker (lowest) first, then the Crane")


func test_IR91_not_a_combo_for_a_hoof_tap_on_the_crane() -> void:
	var board: BoardModel = BB.blank()
	board.palette = BB.spread_palette()
	board.moves = 10
	BB.put(board, "GC", [[4, 4]])
	BB.put(board, "YF", [[4, 5]])
	board.add_content("OB02", 7, 7, 1)
	board.goals = ["OB02"]
	var events: Variant = booster("hoof_tap", [board, Vector2i(4, 4)])
	if events == null:
		return
	assert_eq(EV.count(events, "crane_target"), 1, "the Crane flies alone")
	assert_eq(EV.count(events, "blast"), 0, "no blast on its landing (IR-36: a booster never makes a combo)")


# ---------------------------------------------------------------- landing keeps its effects (row 123)

func test_IR91_drop_item_target_is_collected_before_the_blast() -> void:
	var board: BoardModel = _board(10, "OB11")
	BB.put(board, "H", [[6, 2]])
	track(board, [obstacle_goal("OB11", 1)])
	var events: Array[BoardEvent] = _swap(board)
	assert_eq(EV.cells_of(events, "crane_target"), [Vector2i(6, 2)])
	assert_eq(board.collected_count("OB11"), 1, "hatchling collected")
	assert_eq(board.get_drop_item(6, 2), "", "never left on the board")
	var i_collect: int = EV.index_of(events, "collected")
	assert_true(i_collect >= 0 and i_collect < EV.index_of(events, "blast"), "collected before the blast")
	assert_true(EV.index_of(events, "goal_done") < EV.index_of(events, "blast"), "goal done before the blast")
	assert_eq(EV.blast_centres(events, 1), [Vector2i(6, 2)])
	assert_eq(EV.count(events, "win"), 1)


func test_IR91_fragment_drop_item_target_is_collected_not_destroyed() -> void:
	var board: BoardModel = _board(10, "fragment")
	board.goals = ["fragment", "OB02"]
	BB.put(board, "Q", [[6, 2]])
	board.add_content("OB02", 0, 0, 1)
	track(board, [obstacle_goal("OB11", 1, true), obstacle_goal("OB02", 1)])
	var events: Array[BoardEvent] = _swap(board)
	assert_eq(EV.cells_of(events, "crane_target"), [Vector2i(6, 2)], "the unfreed fragment first (IR-49)")
	assert_eq(board.collected_count("fragment"), 1)
	assert_true(EV.index_of(events, "collected") < EV.index_of(events, "blast"), "collected before the blast")
	assert_eq(board.content_hp(0, 0), 1, "the bramble at (0,0) is untouched")
	assert_eq(EV.blast_centres(events, 1), [Vector2i(6, 2)])


func test_IR91_OQ177_provisional_lantern_shrine_target_landing_fills_one_and_blast_fills_one_and_lowers_hp_once() -> void:
	var board: BoardModel = _board(10, "OB05")
	BB.add_shrine(board, 5, 1, {"R": 3}, 2, 2, 3)
	track(board, [obstacle_goal("OB05", 1)])
	var events: Array[BoardEvent] = _swap(board)
	assert_eq(EV.cells_of(events, "crane_target"), [Vector2i(5, 2)], "shrine cell closest to the Crane")
	# PROVISIONAL (OQ-177, IR-55): the landing fills 1 R (needs 2) and the blast, as a special, fills 1 more (needs 1); hp -1 once.
	assert_eq(BB.shrine_need(board, 5, 1, "R"), 1, "landing 1 R + the blast 1 R: needs 1 R left (OQ-177 default; the alternative is 2)")
	assert_eq(board.content_hp(5, 1), 2, "the blast lowers hp by 1, once")
	assert_eq(EV.count(events, "shrine_lit"), 0, "not lit")


func test_IR91_paper_screen_lantern_takes_one_hit() -> void:
	var board: BoardModel = _board(10, "OB08")
	board.add_content("OB08", 6, 2, 2)
	board.set_content_color(6, 2, "R")
	track(board, [obstacle_goal("OB08", 1)])
	var events: Array[BoardEvent] = _swap(board)
	assert_eq(EV.cells_of(events, "crane_target"), [Vector2i(6, 2)])
	assert_eq(board.content_hp(6, 2), 1, "landing = one screen hit; the blast adds none. NOTE: passes only because OB08 has no behaviour script yet (generic obstacle hp); this is NOT real OB08 coverage")
	assert_eq(EV.count(events, "win"), 0, "not lit")


func test_IR91_paper_screen_lantern_already_open_is_lit_by_the_landing() -> void:
	# Open screen = add_content("OB08", x, y, 0) (API_CONTRACT.md section 19); lit = a `lantern_lit` event.
	var board: BoardModel = _board(10, "OB08")
	BB.add_lantern(board, 6, 2, 0, "R")
	var t: Variant = track(board, [obstacle_goal("OB08", 1)])
	if t == null:
		return
	var events: Array[BoardEvent] = _swap(board)
	assert_eq(EV.cells_of(events, "crane_target"), [Vector2i(6, 2)], "the open lantern is the goal target")
	assert_eq(EV.cells_of(events, "lantern_lit"), [Vector2i(6, 2)], "the landing lights it, once")
	assert_true(EV.index_of(events, "lantern_lit") < EV.index_of(events, "blast"), "lit before the blast")
	assert_eq(board.content_id(6, 2), "", "removed")
	assert_eq(units(t, 0), 1, "goal done")
	assert_eq(EV.count(events, "win"), 1)


# ---------------------------------------------------------------- the Firecracker's cell (row 122)

func test_IR91_firecracker_cell_is_not_hit_but_the_takeoff_cell_is() -> void:
	var board: BoardModel = _bramble_board()
	board.set_underlay(2, 6, "OB10", 1)
	board.set_underlay(2, 7, "OB10", 1)
	var events: Array[BoardEvent] = _swap(board)
	assert_eq(board.underlay_hp(2, 6), 1, "the Firecracker's cell is not hit")
	assert_eq(board.get_kind(2, 6), "plain", "it holds a refilled piece")
	assert_eq(board.underlay_hp(2, 7), 0, "the Crane's take-off cell takes a hit")
	assert_eq(EV.count(events, "win"), 1)


# ---------------------------------------------------------------- 14 Dec 2026, row 168 / OQ-179: tests 16 to 19
# Test 16 and the first two tie variants fail until the landing cell is chosen by blast value; 18, 19 and the (5,6) tie keep
# passing (the old and the new rule agree).

## Crane (3,4), Firecracker (4,4); swap (4,4)->(3,4) puts the Crane on (4,4). Brambles with 1 layer on `cells`.
func _tie_board(cells: Array) -> Array:
	var board: BoardModel = BB.blank()
	board.palette = BB.spread_palette()
	board.moves = 10
	BB.put(board, "RC", [[3, 4]])
	BB.put(board, "YF", [[4, 4]])
	for c in cells:
		board.add_content("OB02", int(c[0]), int(c[1]), 1)
	board.goals = ["OB02"]
	var t: Variant = track(board, [obstacle_goal("OB02", cells.size())])
	return [board, t]


func test_IR91_IR49_test16_landing_by_blast_value_not_distance() -> void:
	var board: BoardModel = _board(10)
	for c in [[3, 5], [7, 1], [7, 2], [8, 2]]:
		board.add_content("OB02", int(c[0]), int(c[1]), 1)
	var t: Variant = track(board, [obstacle_goal("OB02", 4)])
	var events: Array[BoardEvent] = _swap(board)
	assert_eq(board.moves, 9)
	assert_eq(EV.cells_of(events, "crane_target"), [Vector2i(7, 2)], "value 3 and nearest of the three (7.07); old rule: (3,5)")
	assert_eq(EV.cells_of(events, "crane_takeoff"), [Vector2i(2, 7)])
	assert_eq(EV.cells_of(events, "crane_landing"), [Vector2i(7, 2)])
	assert_eq(EV.blast_centres(events, 1), [Vector2i(7, 2)])
	assert_eq(EV.sequence(events, ["crane_target", "crane_takeoff", "crane_landing", "blast", "fall", "refill"]),
			["crane_target", "crane_takeoff", "crane_landing", "blast", "fall", "refill"])
	for c in [Vector2i(7, 1), Vector2i(7, 2), Vector2i(8, 2)]:
		assert_eq(board.content_hp(c.x, c.y), 0, "bramble at %s removed" % c)
	assert_eq(board.content_hp(3, 5), 1, "(3,5) untouched")
	assert_eq(units(t, 0), 3, "goal 3/4")


func test_IR91_IR49_test17_ties_fall_back_to_nearest_then_topmost_then_leftmost() -> void:
	var a: Array = _tie_board([[4, 1], [4, 7]])
	var ea: Array[BoardEvent] = MatchResolver.swap(a[0], Vector2i(4, 4), Vector2i(3, 4))
	assert_eq(EV.cells_of(ea, "crane_takeoff"), [Vector2i(4, 4)])
	assert_eq(EV.cells_of(ea, "crane_target"), [Vector2i(4, 1)], "value 1 each, 3.00 away: top-most")
	var b: Array = _tie_board([[1, 4], [7, 4]])
	var eb: Array[BoardEvent] = MatchResolver.swap(b[0], Vector2i(4, 4), Vector2i(3, 4))
	assert_eq(EV.cells_of(eb, "crane_target"), [Vector2i(1, 4)], "value 1 each, 3.00 away, same row: left-most")
	var c: Array = _tie_board([[4, 1], [5, 6]])
	var ec: Array[BoardEvent] = MatchResolver.swap(c[0], Vector2i(4, 4), Vector2i(3, 4))
	assert_eq(EV.cells_of(ec, "crane_target"), [Vector2i(5, 6)], "value 1 each; (5,6) is 2.24 away, (4,1) 3.00: nearest")


func test_IR91_IR49_test18_fragment_first_still_lands_on_the_item() -> void:
	var board: BoardModel = _board(10, "fragment")
	board.goals = ["fragment", "OB02"]
	BB.put(board, "Q", [[6, 2]])
	for c in [[0, 6], [0, 7], [1, 7]]:
		board.add_content("OB02", int(c[0]), int(c[1]), 1)
	track(board, [obstacle_goal("OB11", 1, true), obstacle_goal("OB02", 3)])
	var events: Array[BoardEvent] = _swap(board)
	assert_eq(EV.cells_of(events, "crane_target"), [Vector2i(6, 2)], "the fragment goal comes first; a 3x3 around (0,7) holds 3 brambles")
	assert_eq(board.collected_count("fragment"), 1)
	assert_eq(EV.blast_centres(events, 1), [Vector2i(6, 2)])
	for c in [Vector2i(0, 6), Vector2i(0, 7), Vector2i(1, 7)]:
		assert_eq(board.content_hp(c.x, c.y), 1, "bramble at %s untouched" % c)


# CHANGED 24 Dec 2026 (IR-196): was "pillar goal (3 < 4 hits); every cell has value 1; nearest cell (1,1)". Blast value is now the number of targets (carried Firecracker only): a 3x3 over the 2x2 bramble block holds 4 targets, against
# the pillar's 1 target (counted once), so the BRAMBLE goal wins (S = 4), lands on the block cell nearest the take-off (2,7), (6,3) (5.66), and the blast clears all four.
func test_IR91_IR49_test19_multicell_obstacle_counts_once() -> void:
	var board: BoardModel = _board(10)
	board.goals = ["OB06", "OB02"]
	board.add_content("OB06", 0, 0, 3, 2, 2)
	for c in [[6, 2], [6, 3], [7, 2], [7, 3]]:
		board.add_content("OB02", int(c[0]), int(c[1]), 1)
	track(board, [obstacle_goal("OB06", 1), obstacle_goal("OB02", 4)])
	var events: Array[BoardEvent] = _swap(board)
	assert_eq(EV.cells_of(events, "crane_target"), [Vector2i(6, 3)], "bramble block: 4 targets against the pillar's 1; (6,3) is 5.66 from the take-off (2,7)")
	assert_eq(board.content_hp(0, 0), 3, "the pillar is untouched")
	for c in [Vector2i(6, 2), Vector2i(6, 3), Vector2i(7, 2), Vector2i(7, 3)]:
		assert_eq(board.content_hp(c.x, c.y), 0, "bramble at %s removed by the one blast" % c)
