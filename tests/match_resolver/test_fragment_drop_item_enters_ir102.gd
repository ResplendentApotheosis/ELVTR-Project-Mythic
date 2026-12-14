# GUT tests for IR-102: a soul fragment riding a drop item that ENTERS during play (item number fragment_item, IR-75).
# Written BEFORE the code. New API: BoardModel.stub_drop_columns and the `drop_enter` event
# (tests/API_CONTRACT.md section 25, helpers in tests/helpers/drop_entry_base.gd).
# Level used unless stated: total 3, max_on_board 1, fragment_item 3, goals fragment OB11 count 1 + plain OB11 count 3.
# Teleport helper _deliver(): the one item on the board is put on the bottom of a column and settled (collected there).
# OQ-173 (b), left-to-right numbering when two items enter in one refill, is provisional: marked in that test's name.
extends "res://tests/helpers/drop_entry_base.gd"

const FRAGMENT_GOAL: int = 0
const PLAIN_GOAL: int = 1


func _fragment_board(spawned: int = 1, total: int = 3, max_on_board: int = 1, fragment_item: int = 3, extra_goals: Array = []) -> BoardModel:
	var board: BoardModel = _board(total, max_on_board, spawned, fragment_item)
	board.goals = ["OB11"]
	var goals: Array = [obstacle_goal("OB11", 1, true), obstacle_goal("OB11", total)]
	goals.append_array(extra_goals)
	track(board, goals, 38)
	return board


## A board where the fragment item (number 3) is already on the board at (4,4) and 2 items were collected before.
func _board_with_fragment_at(cell: Vector2i, extra_goals: Array = []) -> BoardModel:
	var board: BoardModel = _fragment_board(3, 3, 1, 3, extra_goals)
	board.set_drop_item(cell.x, cell.y, "fragment")
	return board


func _fragment_count(board: BoardModel) -> int:
	return BB.find_drop(board, "fragment").size() + board.collected_count("fragment")


# ---------------------------------------------------------------- enters during play

func test_IR102_enters_during_play_fragment_goal_stays_0_of_1_until_collected_then_win() -> void:
	var board: BoardModel = _fragment_board()
	var t: Variant = board.goal_tracker
	BB.put(board, "H", [[4, 8]])
	assert_eq(BB.find_drop(board, "fragment").size(), 0, "no fragment on the board at the start")
	var ev1: Array[BoardEvent] = MatchResolver.settle(board)
	assert_eq(t.goal_units_done(PLAIN_GOAL), 1, "plain 1/3")
	assert_eq(_entered(ev1).size(), 1, "item 2 (plain) enters")
	assert_eq(String(_entered(ev1)[0].data.get("item", "")), "OB11")
	assert_eq(t.goal_units_done(FRAGMENT_GOAL), 0)
	var ev2: Array[BoardEvent] = _deliver(board, 2)
	assert_eq(t.goal_units_done(PLAIN_GOAL), 2, "plain 2/3")
	assert_eq(t.goal_units_done(FRAGMENT_GOAL), 0, "fragment goal still 0/1")
	var entered: Array = _entered(ev2)
	assert_eq(entered.size(), 1, "item 3 enters after that collection")
	assert_eq(String(entered[0].data.get("item", "")), "fragment", "it carries the fragment")
	assert_eq(board.get_drop_item(entered[0].cell.x, entered[0].cell.y), "fragment")
	assert_eq(t.goal_units_done(FRAGMENT_GOAL), 0, "not collected yet")
	assert_false(t.is_won())
	var ev3: Array[BoardEvent] = _deliver(board, 5)
	assert_eq(t.goal_units_done(FRAGMENT_GOAL), 1, "fragment goal 1/1")
	assert_eq(t.goal_units_done(PLAIN_GOAL), 3, "also counts toward the plain OB11 goal (IR-31)")
	assert_gte(EV.count(ev3, "goal_done"), 2)
	assert_eq(EV.count(ev3, "win"), 1)
	assert_eq(ev3.back().type, "win", "win is the last event once the board settles (IR-56)")


func test_IR102_not_won_early_other_goal_done_item_3_still_on_the_board() -> void:
	var board: BoardModel = _fragment_board(3, 3, 1, 3, [obstacle_goal("OB02", 1)])
	board.add_content("OB02", 0, 0, 1)
	var t: Variant = board.goal_tracker
	# items 1 and 2 were collected before: bring the counters there by playing it
	board.drop_spawned = 1
	BB.put(board, "H", [[4, 8]])
	MatchResolver.settle(board)
	_deliver(board, 2)   # item 3 (fragment) is on the board now
	assert_eq(BB.find_drop(board, "fragment").size(), 1)
	var ev: Array[BoardEvent] = BoosterService.hoof_tap(board, Vector2i(0, 0))   # the bramble goal is done
	assert_true(t.is_goal_done(2), "OB02 goal done")
	assert_eq(EV.count(ev, "win"), 0, "no win: fragment 0/1, plain OB11 2/3")
	assert_eq(t.goal_units_done(PLAIN_GOAL), 2)
	assert_eq(t.goal_units_done(FRAGMENT_GOAL), 0)
	var ev2: Array[BoardEvent] = _deliver(board, 6)
	assert_eq(EV.count(ev2, "win"), 1, "both OB11 goals done: win")


# ---------------------------------------------------------------- specials, combos

func test_IR102_no_special_combo_or_orb_destroys_it() -> void:
	var cases: Array = []
	# 1 row Rocket along row 4
	var b1: BoardModel = _board_with_fragment_at(Vector2i(4, 4))
	BB.put(b1, "R-", [[0, 4]])
	cases.append([b1, func() -> Array: return MatchResolver.tap(b1, Vector2i(0, 4))])
	# 2 column Rocket in column 4
	var b2: BoardModel = _board_with_fragment_at(Vector2i(4, 4))
	BB.put(b2, "R|", [[4, 0]])
	cases.append([b2, func() -> Array: return MatchResolver.tap(b2, Vector2i(4, 0))])
	# 3 Firecracker one 3x3 blast centred on (4,5)
	var b3: BoardModel = _board_with_fragment_at(Vector2i(4, 4))
	BB.put(b3, "RF", [[4, 5]])
	cases.append([b3, func() -> Array: return MatchResolver.tap(b3, Vector2i(4, 5))])
	# 4 Rocket + Rocket cross
	var b4: BoardModel = _board_with_fragment_at(Vector2i(4, 4))
	BB.put(b4, "R-", [[1, 4]])
	BB.put(b4, "R|", [[1, 5]])
	cases.append([b4, func() -> Array: return MatchResolver.swap(b4, Vector2i(1, 5), Vector2i(1, 4))])
	# 5 Firecracker + Firecracker 5x5 on it
	var b5: BoardModel = _board_with_fragment_at(Vector2i(4, 4))
	BB.put(b5, "RF", [[4, 5], [4, 6]])
	cases.append([b5, func() -> Array: return MatchResolver.swap(b5, Vector2i(4, 6), Vector2i(4, 5))])
	# 6 Jade Orb swap clearing a colour
	var b6: BoardModel = _board_with_fragment_at(Vector2i(4, 4))
	BB.put(b6, "O", [[1, 1]])
	BB.put(b6, "R", [[1, 2], [6, 6]])
	cases.append([b6, func() -> Array: return MatchResolver.swap(b6, Vector2i(1, 1), Vector2i(1, 2))])
	for i in range(cases.size()):
		var board: BoardModel = cases[i][0]
		board.moves = 10
		var events: Array = (cases[i][1] as Callable).call()
		assert_eq(_fragment_count(board), 1, "case %d: the fragment item is on the board or collected, never destroyed" % (i + 1))
		var first_fall: int = EV.index_of(events, "fall")
		var cleared: Dictionary = EV.cleared(events.slice(0, first_fall) if first_fall >= 0 else events)
		assert_false(cleared.has(Vector2i(4, 4)), "case %d: not listed in the first clear (before anything falls)" % (i + 1))
		if board.collected_count("fragment") == 0:
			assert_eq(board.goal_tracker.goal_units_done(FRAGMENT_GOAL), 0, "case %d: goal 0/1" % (i + 1))


func test_IR102_orb_plus_orb_collects_it_goal_1_of_1() -> void:
	var board: BoardModel = _board_with_fragment_at(Vector2i(6, 3))
	board.moves = 10
	BB.put(board, "O", [[4, 4], [4, 5]])
	var ev: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(4, 5), Vector2i(4, 4))
	assert_eq(board.collected_count("fragment"), 1, "collected, not destroyed (IR-26)")
	assert_eq(board.goal_tracker.goal_units_done(FRAGMENT_GOAL), 1)
	assert_false(EV.cleared(ev).has(Vector2i(6, 3)))


func test_IR102_crane_targets_the_fragment_item_first_and_collects_it() -> void:
	var board: BoardModel = _board_with_fragment_at(Vector2i(6, 2), [obstacle_goal("OB02", 1)])
	board.add_content("OB02", 0, 0, 1)
	board.goals = ["fragment", "OB02"]
	BB.put(board, "RC", [[2, 6]])
	var ev: Array[BoardEvent] = MatchResolver.tap(board, Vector2i(2, 6))
	assert_eq(EV.cells_of(ev, "crane_target"), [Vector2i(6, 2)], "the fragment item first (IR-20, IR-49)")
	assert_eq(board.collected_count("fragment"), 1)
	assert_eq(board.goal_tracker.goal_units_done(FRAGMENT_GOAL), 1)
	assert_eq(board.content_hp(0, 0), 1, "the bramble is untouched")


# ---------------------------------------------------------------- boosters

func test_IR102_boosters_hoof_tail_slam_bamboo_collect_it_feather_fan_leaves_it() -> void:
	var b1: BoardModel = _board_with_fragment_at(Vector2i(4, 4))
	b1.moves = 7
	BoosterService.hoof_tap(b1, Vector2i(4, 4))
	assert_eq(b1.goal_tracker.goal_units_done(FRAGMENT_GOAL), 1, "Hoof Tap: fragment 1/1")
	assert_eq(b1.moves, 7, "no move used (IR-62)")
	var b2: BoardModel = _board_with_fragment_at(Vector2i(4, 4))
	BoosterService.tail_slam(b2, Vector2i(3, 3))
	assert_eq(b2.collected_count("fragment"), 1, "Tail Slam covering it")
	var b3: BoardModel = _board_with_fragment_at(Vector2i(4, 4))
	BoosterService.bamboo_dash(b3, Vector2i(0, 4), "row")
	assert_eq(b3.collected_count("fragment"), 1, "Bamboo Dash covering it")
	var b4: BoardModel = _board_with_fragment_at(Vector2i(4, 4))
	BoosterService.feather_fan(b4)
	assert_eq(BB.find_drop(b4, "fragment"), [Vector2i(4, 4)], "Feather Fan: the item stays in its cell (IR-35)")
	assert_eq(b4.goal_tracker.goal_units_done(FRAGMENT_GOAL), 0)


# ---------------------------------------------------------------- exit_columns, swap

func test_IR102_exit_columns_2_and_6_item_off_an_exit_stays_until_swapped_onto_one() -> void:
	var board: BoardModel = _board_with_fragment_at(Vector2i(4, 8))
	board.exit_columns = [2, 6]
	board.moves = 10
	BB.put(board, "R", [[4, 6], [4, 7], [5, 8]])
	BB.put(board, "Y", [[5, 6], [5, 7], [6, 8]])
	MatchResolver.settle(board)
	assert_eq(board.collected_count("fragment"), 0, "(4,8) is not an exit")
	assert_eq(board.goal_tracker.goal_units_done(FRAGMENT_GOAL), 0)
	var ev1: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(4, 8), Vector2i(5, 8))
	assert_eq(EV.count(ev1, "invalid_swap"), 0, "precondition: the swap makes a match")
	assert_eq(board.get_drop_item(5, 8), "fragment", "one cell to the right, still not collected")
	assert_eq(board.collected_count("fragment"), 0)
	var ev2: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(5, 8), Vector2i(6, 8))
	assert_eq(EV.count(ev2, "invalid_swap"), 0)
	assert_eq(board.collected_count("fragment"), 1, "collected at (6,8) (IR-30)")


func test_IR102_swap_without_a_match_snaps_back_a_swap_with_a_match_moves_it_one_cell() -> void:
	var board: BoardModel = _board_with_fragment_at(Vector2i(4, 6))
	board.moves = 10
	var no_match: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(4, 6), Vector2i(5, 6))
	assert_eq(EV.count(no_match, "invalid_swap"), 1, "no match: snaps back")
	assert_eq(board.moves, 10, "no move used (IR-01)")
	assert_eq(board.get_drop_item(4, 6), "fragment")
	BB.put(board, "R", [[4, 4], [4, 5], [5, 6]])
	var good: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(4, 6), Vector2i(5, 6))   # R to (4,6): (4,4)-(4,6) match
	assert_eq(EV.count(good, "invalid_swap"), 0, "the match is accepted")
	assert_eq(board.moves, 9)
	assert_eq(BB.find_drop(board, "fragment").size() + board.collected_count("fragment"), 1)
	assert_false(EV.cleared(good).has(Vector2i(5, 6)), "the item is not part of the match")


# ---------------------------------------------------------------- provisional

func test_IR102_OQ173_b_two_in_one_refill_the_right_hand_column_is_number_4_and_carries_the_fragment() -> void:
	var board: BoardModel = _board(4, 2, 2, 4)
	BB.put(board, "H", [[3, 8], [7, 8]])
	BB.put(board, "X", [[2, 8], [6, 8]])
	board.stub_drop_columns = [6, 2]
	var ev: Array[BoardEvent] = MatchResolver.settle(board)
	var by_col: Dictionary = {}
	for e in _entered(ev):
		by_col[e.cell.x] = e
	assert_eq(_entered(ev).size(), 2)
	assert_true(by_col.has(2) and by_col.has(6))
	assert_eq(String(by_col[6].data.item), "fragment", "the item in the right-hand column is number 4")
	assert_eq(String(by_col[2].data.item), "OB11")
	assert_eq(board.get_drop_item(6, 0), "fragment")


# ---------------------------------------------------------------- continue and retry

func test_IR102_continue_keeps_the_fragment_item_retry_starts_over_and_it_enters_third_again() -> void:
	var a: LevelAttempt = LevelLoader.load_level(_drop_level_fragment(), {"seed": 1234})
	assert_not_null(a)
	if a == null:
		return
	var board: BoardModel = a.board
	_deliver(board, 1)
	_deliver(board, 2)   # the third item (fragment) has entered
	var frag: Array[Vector2i] = BB.find_drop(board, "fragment")
	assert_eq(frag.size(), 1, "item 3 carries the fragment")
	assert_eq(board.drop_spawned, 3)
	board.moves = 0
	a.tracker.moves_ran_out(board)
	a.tracker.coins = 500
	assert_true(a.tracker.accept_offer(board))
	assert_eq(BB.find_drop(board, "fragment"), frag, "continue: the item is still in its cell")
	assert_eq(board.drop_spawned, 3)
	# declined -> retry: counter back to 0, 1 plain hatchling at the start, 2 then 3 (fragment) enter as before
	var again: LevelAttempt = LevelLoader.retry(a, {"seed": 99})
	assert_not_null(again)
	if again == null:
		return
	assert_eq(again.board.drop_spawned, 1)
	assert_eq(BB.find_drop(again.board, "OB11").size(), 1)
	assert_eq(BB.find_drop(again.board, "fragment").size(), 0)
	_deliver(again.board, 1)
	assert_eq(BB.find_drop(again.board, "fragment").size(), 0, "item 2 is plain")
	_deliver(again.board, 2)
	assert_eq(BB.find_drop(again.board, "fragment").size(), 1, "item 3 carries the fragment again")
	# Not tested here: `fragments.rat` unchanged by a fail (IR-58) is a SaveService rule (tests/save_service).


func _drop_level_fragment() -> Dictionary:
	var di: Dictionary = {"type": "OB11", "total": 3, "max_on_board": 1, "fragment_item": 3}
	return LF.level(38, {"spawn": {"drop_items": di, "generators": null}})
