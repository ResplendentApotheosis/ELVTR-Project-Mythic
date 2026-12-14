# GUT tests for IR-75, SECOND HALF (12 Dec 2026): drop items that ENTER during play, after the starting ones.
# Written BEFORE the code. NEW API the engineer must add (documented in tests/API_CONTRACT.md section 25):
#   BoardModel.stub_drop_columns : Array  (test seam: the column draws, consumed front to back; entries naming a column
#       that is not eligible in this refill, or already used by an item of this refill, are skipped)
#   BoardEvent "drop_enter": cell = where the item entered, data = {"item": "OB11" | "fragment", "number": n}; it comes
#       right AFTER the `refill` event whose cells include that cell
#   BoardModel.drop_spawned / drop_total / drop_max_on_board / drop_fragment_item already exist; the resolver
#   (BoardGravity) must bring items in and keep drop_spawned.
# Provisional readings are named with their OQ in the function name (OQ173 = OQ-173 (a) too few columns, (b) numbering order).
# "Teleport" helper _deliver(): the test moves the one item on the board to the bottom of a column, instead of playing
# the many swaps that would walk it there; the resolver then collects it in settle().
extends "res://tests/helpers/drop_entry_base.gd"

# ---------------------------------------------------------------- counter

func test_IR75_counter_goes_up_at_each_entry_never_down_never_above_total() -> void:
	var board: BoardModel = _board(3, 1, 1)
	BB.put(board, "H", [[4, 8]])
	var ev1: Array[BoardEvent] = MatchResolver.settle(board)
	assert_eq(board.collected_count("OB11"), 1)
	assert_eq(_entered(ev1).size(), 1, "item 2 entered")
	assert_eq(board.drop_spawned, 2, "collecting never lowers it; the entry raised it")
	var ev2: Array[BoardEvent] = _deliver(board, 2)
	assert_eq(_entered(ev2).size(), 1, "item 3 entered")
	assert_eq(board.drop_spawned, 3)
	var ev3: Array[BoardEvent] = _deliver(board, 5)
	assert_eq(board.collected_count("OB11"), 3)
	assert_eq(_entered(ev3).size(), 0, "no 4th item ever")
	assert_eq(board.drop_spawned, 3, "stays at total")
	assert_eq(_items(board).size(), 0)
	assert_eq(_entered(MatchResolver.settle(board)).size(), 0)


func test_IR75_start_counter_never_above_total_and_new_attempt_starts_at_zero() -> void:
	var board: BoardModel = _board(1, 2, 0)
	assert_eq(board.drop_spawned, 0, "a fresh model starts at 0 (a new attempt, IR-71)")
	# loader side: total 1, max_on_board 2 -> 1 at the start
	var level: Dictionary = _drop_level(1, 2)
	var a: LevelAttempt = LevelLoader.load_level(level, {"seed": 5})
	assert_not_null(a)
	if a != null:
		assert_eq(a.board.drop_spawned, 1)
		assert_eq(_items(a.board).size(), 1)


# ---------------------------------------------------------------- never more than max_on_board

func test_IR75_one_collected_brings_exactly_one_two_collected_bring_two() -> void:
	var board: BoardModel = _board(5, 2, 2)
	BB.put(board, "H", [[2, 8]])
	BB.put(board, "H", [[6, 3]])
	var ev: Array[BoardEvent] = MatchResolver.settle(board)
	assert_eq(_entered(ev).size(), 1, "exactly 1, not 2")
	assert_eq(board.drop_spawned, 3)
	assert_eq(_items(board).size(), 2, "2 on board")
	# both on the board now: collect both in one move
	var items: Array[Vector2i] = _items(board)
	for c in items:
		board.set_piece(c.x, c.y, "plain", "w%d_%d" % [c.x, c.y])
	board.set_drop_item(1, 8, "OB11")
	board.set_drop_item(7, 8, "OB11")
	var ev2: Array[BoardEvent] = MatchResolver.settle(board)
	assert_eq(_entered(ev2).size(), 2, "both replaced in the same refill")
	assert_eq(board.drop_spawned, 5)
	var cols: Dictionary = {}
	for e in _entered(ev2):
		cols[e.cell.x] = true
	assert_eq(cols.size(), 2, "two different columns")
	assert_eq(_items(board).size(), 2)


func test_IR75_nothing_enters_while_max_on_board_items_are_on_the_board() -> void:
	var board: BoardModel = _board(5, 2, 2)
	BB.put(board, "H", [[2, 3], [6, 3]])
	var pair: Array[Vector2i] = prime_row_match(board, 4, 6)
	var ev: Array[BoardEvent] = MatchResolver.swap(board, pair[0], pair[1])
	assert_gte(EV.count(ev, "refill"), 1, "precondition: the move refilled")
	assert_eq(_entered(ev).size(), 0)
	assert_eq(board.drop_spawned, 2)
	assert_eq(_items(board).size(), 2)


# ---------------------------------------------------------------- numbering

func test_IR75_entering_item_is_number_spawned_plus_one_and_fragment_item_is_compared_with_it() -> void:
	var board: BoardModel = _board(4, 2, 2, 3)
	BB.put(board, "H", [[2, 8], [6, 3]])
	var ev: Array[BoardEvent] = MatchResolver.settle(board)
	var entered: Array = _entered(ev)
	assert_eq(entered.size(), 1)
	assert_eq(int(entered[0].data.get("number", 0)), 3)
	assert_eq(String(entered[0].data.get("item", "")), "fragment", "number 3 carries the fragment")
	assert_eq(board.get_drop_item(entered[0].cell.x, entered[0].cell.y), "fragment")
	# item 2 (plain, at (6,3)) is collected: number 4, plain
	board.set_piece(6, 3, "plain", "z6_3")
	board.set_drop_item(6, 8, "OB11")
	var ev2: Array[BoardEvent] = MatchResolver.settle(board)
	var e2: Array = _entered(ev2)
	assert_eq(e2.size(), 1)
	assert_eq(int(e2[0].data.get("number", 0)), 4)
	assert_eq(String(e2[0].data.get("item", "")), "OB11", "number 4 is plain")


# ---------------------------------------------------------------- where

func test_IR75_item_enters_only_in_a_column_that_gets_a_new_piece_stub_draws_2_then_5() -> void:
	var board: BoardModel = _board(2, 1, 1)
	board.add_content("OB02", 2, 0, 2)   # column 2: top cell blocked, no new piece there
	BB.put(board, "H", [[4, 8]])
	BB.put(board, "X", [[2, 8], [5, 8]])
	board.stub_drop_columns = [2, 5]
	var ev: Array[BoardEvent] = MatchResolver.settle(board)
	var entered: Array = _entered(ev)
	assert_eq(entered.size(), 1)
	assert_eq(entered[0].cell, Vector2i(5, 0), "column 2 is not eligible, so the draw falls on column 5")
	assert_eq(board.get_drop_item(5, 0), "OB11")
	assert_true(_enter_follows_a_refill(ev))


func test_IR75_a_column_becomes_eligible_once_it_gets_a_new_piece_again() -> void:
	var board: BoardModel = _board(2, 1, 1)
	BB.put(board, "H", [[4, 8]])
	BB.put(board, "X", [[2, 8]])   # no bramble now: column 2 refills
	board.stub_drop_columns = [2]
	var ev: Array[BoardEvent] = MatchResolver.settle(board)
	assert_eq(_entered(ev).size(), 1)
	assert_eq(_entered(ev)[0].cell, Vector2i(2, 0))


func test_IR75_item_replaces_the_new_piece_every_other_new_piece_is_plain() -> void:
	var board: BoardModel = _board(2, 1, 1)
	BB.put(board, "H", [[4, 8]])
	BB.put(board, "X", [[5, 8], [5, 7]])
	board.stub_drop_columns = [5]
	var ev: Array[BoardEvent] = MatchResolver.settle(board)
	assert_eq(board.get_kind(5, 0), "drop", "the item is where the new piece would be")
	assert_eq(board.get_drop_item(5, 0), "OB11")
	var refill_cells: Array = []
	for r in EV.of_type(ev, "refill"):
		refill_cells.append_array(r.cells)
	assert_true(refill_cells.has(Vector2i(5, 0)), "the item's cell is one of the refill's cells")
	for c in refill_cells:
		if c != Vector2i(5, 0):
			assert_eq(board.get_kind(c.x, c.y), "plain", "other new piece %s is plain" % str(c))


# ---------------------------------------------------------------- same move, cascades

func test_IR75_replacement_enters_in_the_same_move_order_fall_collected_refill_item() -> void:
	var board: BoardModel = _board(2, 1, 1)
	board.moves = 10
	# swap (4,8)<->(5,8) puts R at (4,8): R R R in row 8 (cols 2-4); the hatchling at (4,7) then falls onto (4,8).
	BB.put(board, "R", [[2, 8], [3, 8], [5, 8]])
	BB.put(board, "H", [[4, 7]])
	board.stub_drop_columns = [3]
	var ev: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(4, 8), Vector2i(5, 8))
	assert_eq(EV.count(ev, "invalid_swap"), 0, "precondition: accepted")
	assert_eq(board.moves, 9)
	assert_eq(board.collected_count("OB11"), 1, "collected during this swap's settling")
	var entered: Array = _entered(ev)
	assert_eq(entered.size(), 1, "item 2 in the SAME move's events, not the next move")
	assert_eq(board.drop_spawned, 2)
	var i_fall: int = EV.index_of(ev, "fall")
	var i_col: int = EV.index_of(ev, "collected")
	var i_in: int = EV.index_of(ev, "drop_enter")
	assert_true(i_fall >= 0 and i_col > i_fall and i_in > i_col, "fall, collected, refill with the item")
	assert_true(_enter_follows_a_refill(ev))


func test_IR75_cascade_only_the_first_refill_after_the_collection_brings_an_item() -> void:
	var board: BoardModel = cascade_board(10)
	board.palette = ["R", "Y", "B", "G"]
	board.drop_total = 3
	board.drop_max_on_board = 1
	board.drop_spawned = 1
	BB.put(board, "H", [[3, 5]])   # falls with column 3 onto (3,8) and is collected; the column then drops 1 more
	board.set_piece(3, 3, "plain", "z3_3")
	BB.put(board, "G", [[3, 2]])   # so the G lands on (3,6) after both falls and forms the cascade line
	var ev: Array[BoardEvent] = swap_cascade(board)
	assert_eq(EV.count(ev, "invalid_swap"), 0)
	assert_eq(board.collected_count("OB11"), 1, "collected in the first fall")
	assert_eq(_entered(ev).size(), 1, "one item entered during the whole move")
	var i_col: int = EV.index_of(ev, "collected")
	assert_gt(EV.index_of(ev, "drop_enter"), i_col, "after the collection")
	assert_gte(EV.count(ev, "match"), 2, "precondition: the cascade happened")
	assert_eq(board.drop_spawned, 2)
	assert_eq(_items(board).size(), 1)


# ---------------------------------------------------------------- Crane, Orb + Orb, boosters

func test_IR75_crane_landing_collects_item_1_and_item_2_enters_after_it() -> void:
	var board: BoardModel = _board(2, 1, 1)
	BB.put(board, "H", [[2, 3]])
	BB.put(board, "RC", [[6, 6]])
	board.goals = ["OB11"]
	track(board, [obstacle_goal("OB11", 2)])
	var ev: Array[BoardEvent] = MatchResolver.tap(board, Vector2i(6, 6))
	assert_eq(EV.cells_of(ev, "crane_landing"), [Vector2i(2, 3)], "the Crane lands on the item (IR-48)")
	assert_eq(board.collected_count("OB11"), 1)
	assert_eq(_entered(ev).size(), 1)
	assert_gt(EV.index_of(ev, "drop_enter"), EV.index_of(ev, "crane_landing"))
	assert_true(_enter_follows_a_refill(ev))
	assert_eq(board.drop_spawned, 2)


func test_IR75_rocket_or_firecracker_covering_the_item_collects_nothing_and_nothing_enters() -> void:
	var board: BoardModel = _board(2, 1, 1)
	BB.put(board, "H", [[4, 4]])
	BB.put(board, "R-", [[0, 4]])
	var ev: Array[BoardEvent] = MatchResolver.tap(board, Vector2i(0, 4))
	assert_eq(board.collected_count("OB11"), 0)
	assert_eq(_entered(ev).size(), 0)
	assert_eq(board.drop_spawned, 1)
	var b2: BoardModel = _board(2, 1, 1)
	BB.put(b2, "H", [[4, 4]])
	BB.put(b2, "RF", [[4, 5]])
	var ev2: Array[BoardEvent] = MatchResolver.tap(b2, Vector2i(4, 5))
	assert_eq(b2.collected_count("OB11"), 0)
	assert_eq(_entered(ev2).size(), 0)


func test_IR75_orb_plus_orb_collects_both_and_two_items_enter_in_two_columns() -> void:
	var board: BoardModel = _board(4, 2, 2)
	board.moves = 10
	BB.put(board, "O", [[4, 4], [4, 5]])
	BB.put(board, "H", [[1, 2], [6, 4]])
	track(board, [obstacle_goal("OB11", 4)])
	var ev: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(4, 5), Vector2i(4, 4))
	assert_eq(board.collected_count("OB11"), 2)
	assert_eq(_entered(ev).size(), 2, "the whole board refills; 2 items enter")
	assert_eq(board.drop_spawned, 4)
	var cols: Dictionary = {}
	for e in _entered(ev):
		cols[e.cell.x] = true
	assert_eq(cols.size(), 2, "two different columns")


func test_IR75_hoof_tap_collects_no_move_then_item_2_enters_feather_fan_changes_nothing() -> void:
	var board: BoardModel = _board(2, 1, 1)
	board.moves = 7
	BB.put(board, "H", [[3, 3]])
	var ev: Array[BoardEvent] = BoosterService.hoof_tap(board, Vector2i(3, 3))
	assert_eq(board.collected_count("OB11"), 1)
	assert_eq(board.moves, 7, "no move used")
	assert_eq(_entered(ev).size(), 1, "item 2 enters in the refill after the booster")
	assert_eq(board.drop_spawned, 2)
	# Feather Fan with 1 item on the board: nothing enters, the item does not move
	var cell: Vector2i = _items(board)[0]
	var fan: Array[BoardEvent] = BoosterService.feather_fan(board)
	assert_eq(_entered(fan).size(), 0)
	assert_eq(_items(board), [cell], "the item stays in its cell (IR-35)")
	assert_eq(board.drop_spawned, 2)


# ---------------------------------------------------------------- exit_columns, split board

func test_IR75_exit_columns_item_off_an_exit_stays_and_blocks_item_2_until_collected() -> void:
	var board: BoardModel = _board(2, 1, 1)
	board.moves = 10
	board.exit_columns = [6]
	board.set_drop_item(5, 8, "OB11")   # the only item, resting on a non-exit bottom cell
	var ev: Array[BoardEvent] = MatchResolver.settle(board)
	assert_eq(board.collected_count("OB11"), 0, "(5,8) is not an exit")
	assert_eq(_entered(ev).size(), 0)
	assert_eq(board.drop_spawned, 1)
	# swap along row 8: R from (6,8) to (5,8) completes a vertical match (5,6)-(5,8); the item lands on exit (6,8)
	BB.put(board, "R", [[5, 6], [5, 7], [6, 8]])
	var ev2: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(5, 8), Vector2i(6, 8))
	assert_eq(EV.count(ev2, "invalid_swap"), 0, "precondition: the swap makes a match (IR-01)")
	assert_eq(board.collected_count("OB11"), 1, "collected at (6,8)")
	assert_eq(_entered(ev2).size(), 1, "item 2 enters at the next refill")


func test_IR75_split_board_exit_2_and_6_item_2_enters_in_a_refilled_column() -> void:
	var board: BoardModel = _board(2, 1, 1)
	board.exit_columns = [2, 6]
	BB.put(board, "H", [[6, 8]])
	BB.put(board, "X", [[0, 8], [3, 8]])
	var ev: Array[BoardEvent] = MatchResolver.settle(board)
	assert_eq(board.collected_count("OB11"), 1)
	var entered: Array = _entered(ev)
	assert_eq(entered.size(), 1)
	assert_true([0, 3, 6].has(entered[0].cell.x), "one of the columns 0, 3, 6 that got a new piece")
	assert_eq(entered[0].cell.y, 0)


# ---------------------------------------------------------------- continue, retry, same seed

func test_IR75_continue_accepted_keeps_board_item_and_counter_then_item_2_enters_as_usual() -> void:
	var a: LevelAttempt = LevelLoader.load_level(_drop_level(3, 1), {"seed": 1234})
	assert_not_null(a)
	if a == null:
		return
	var board: BoardModel = a.board
	var before: Array[Vector2i] = _items(board)
	board.moves = 0
	a.tracker.moves_ran_out(board)
	a.tracker.coins = 500
	assert_true(a.tracker.accept_offer(board))
	assert_eq(board.moves, 5)
	assert_eq(board.drop_spawned, 1, "counter unchanged")
	assert_eq(_items(board), before, "the item has not moved")
	var ev: Array[BoardEvent] = _deliver(board, 4)
	assert_eq(board.collected_count("OB11"), 1)
	assert_eq(_entered(ev).size(), 1, "item 2 enters as usual")
	assert_eq(board.drop_spawned, 2)


func test_IR75_retry_same_seed_same_columns_and_counter_back_to_start() -> void:
	var runs: Array = []
	for r in range(2):
		var a: LevelAttempt = LevelLoader.load_level(_drop_level(3, 1), {"seed": 1234})
		assert_not_null(a)
		if a == null:
			return
		var cells: Array = [_items(a.board)[0]]
		for k in range(2):
			var ev: Array[BoardEvent] = _deliver(a.board, 4 + k)
			cells.append(_entered(ev)[0].cell if _entered(ev).size() > 0 else Vector2i(-9, -9))
		runs.append(cells)
		if r == 0:
			assert_eq(a.board.drop_spawned, 3)
			var again: LevelAttempt = LevelLoader.retry(a, {"seed": 1234})
			assert_not_null(again)
			if again != null:
				assert_eq(again.board.drop_spawned, 1, "retry: the counter starts at 0 and the starting item is placed")
				assert_eq(_items(again.board).size(), 1)
	assert_eq(runs[0], runs[1], "same seed, same moves: same starting column and same columns for items 2 and 3")
	assert_ne(runs[0][1], Vector2i(-9, -9), "item 2 did enter")
	assert_ne(runs[0][2], Vector2i(-9, -9), "item 3 did enter")


# ---------------------------------------------------------------- provisional (OQ-173)

func test_IR75_OQ173_a_too_few_columns_as_many_enter_as_columns_the_rest_stay_owed() -> void:
	var board: BoardModel = _board(4, 2, 2)
	for x in range(9):
		if x != 4:
			board.add_content("OB02", x, 0, 2)
	BB.put(board, "H", [[4, 8], [2, 8]])
	var ev: Array[BoardEvent] = MatchResolver.settle(board)
	assert_eq(board.collected_count("OB11"), 2, "both collected")
	assert_eq(_entered(ev).size(), 1, "only column 4 gets a new piece: 1 item enters")
	assert_eq(board.drop_spawned, 3, "drop_spawned counts items that entered; 1 still owed")
	board.remove_content(board.get_content(2, 0))   # column 2 can refill now
	var ev2: Array[BoardEvent] = MatchResolver.settle(board)
	assert_eq(_entered(ev2).size(), 1, "the next refill with an eligible column brings the last one")
	assert_eq(board.drop_spawned, 4)


func test_IR75_OQ173_b_two_items_in_one_refill_are_numbered_left_to_right() -> void:
	var board: BoardModel = _board(4, 2, 2, 4)
	BB.put(board, "H", [[3, 8], [7, 8]])
	board.stub_drop_columns = [6, 2]   # the draws are 6 then 2; no new piece in column 7 or 3 is needed
	BB.put(board, "X", [[2, 8], [6, 8]])
	var ev: Array[BoardEvent] = MatchResolver.settle(board)
	var by_col: Dictionary = {}
	for e in _entered(ev):
		by_col[e.cell.x] = e
	assert_eq(_entered(ev).size(), 2)
	assert_true(by_col.has(2) and by_col.has(6), "columns 2 and 6")
	assert_eq(int(by_col[2].data.number), 3, "left-hand column is number 3")
	assert_eq(int(by_col[6].data.number), 4, "right-hand column is number 4")
	assert_eq(String(by_col[6].data.item), "fragment", "number 4 is the fragment item")
	assert_eq(String(by_col[2].data.item), "OB11")


# ---------------------------------------------------------------- goal done

func test_IR75_goal_done_item_3_collected_win_and_nothing_enters() -> void:
	var board: BoardModel = _board(3, 1, 1)
	BB.put(board, "H", [[4, 3]])
	board.goals = ["OB11"]
	var t: Variant = track(board, [obstacle_goal("OB11", 3)])
	if t == null:
		return
	BoosterService.hoof_tap(board, Vector2i(4, 3))   # item 1 collected; item 2 enters
	var ev2: Array[BoardEvent] = _deliver(board, 2)
	assert_eq(_entered(ev2).size(), 1, "item 3 enters")
	var ev: Array[BoardEvent] = _deliver(board, 5)
	assert_eq(board.collected_count("OB11"), 3)
	assert_eq(EV.count(ev, "goal_done"), 1)
	assert_eq(EV.count(ev, "win"), 1, "win once the board settles (IR-56)")
	assert_eq(_entered(ev).size(), 0, "drop_spawned 3 = total: nothing enters after the last item")
	assert_eq(board.drop_spawned, 3)
