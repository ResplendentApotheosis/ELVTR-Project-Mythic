# GUT tests for IR-25 as changed on 17 Dec 2026 (OQ-202 option a, OQ-203, OQ-204; all provisional): Rockets made by Jade Orb + Rocket
# no longer copy the swapped Rocket's direction; each gets its own seeded 50/50 row-or-column draw, one per converted Rocket in
# reading order (lowest, then left-most), all drawn at the swap before any fall or refill. Stub hook: tests/API_CONTRACT.md section 32.
# The other updated tests (IR-16, IR-45 T4, IR-53 T16, IR-92, IR-103 T5, IR-25 row 8 / row 7) live in their own files.
# Check: run the GUT suite; every test here is named after IR-25.
extends GutTest

const BB := preload("res://tests/helpers/board_builder.gd")
const EV := preload("res://tests/helpers/event_utils.gd")
const OR := preload("res://tests/helpers/orb_rocket.gd")


func _swap(board: BoardModel) -> Array[BoardEvent]:
	return MatchResolver.swap(board, Vector2i(4, 5), Vector2i(4, 4))


func _line(kind: String, cell: Vector2i) -> Dictionary:
	return EV.to_set(EV.row_cells(cell.y) if kind == OR.ROW else EV.col_cells(cell.x))


## The spec board with the 6 converted cells and the given swapped Rocket and stub.
func _six_board(swapped_kind: String, stub_dirs: Array) -> BoardModel:
	var board: BoardModel = OR.board_with_r(OR.SIX_CELLS, swapped_kind)
	assert_true(OR.stub(board, stub_dirs), "BoardModel.stub_rocket_directions and rocket_direction_draws exist (API_CONTRACT section 32)")
	return board


func test_IR25_stubbed_draws_give_each_converted_rocket_its_own_direction() -> void:
	var board: BoardModel = _six_board(OR.COL, OR.SIX_STUB)
	assert_false(BB.has_match(board), "precondition: no match on the set-up board")
	var events: Array[BoardEvent] = _swap(board)
	assert_eq(EV.count(events, "invalid_swap"), 0)
	var cells: Array = []
	for c in OR.SIX_CELLS:
		cells.append(Vector2i(c[0], c[1]))
	assert_eq(OR.fire_cells(events), cells, "fire order (0,8), (2,7), (6,5), (7,5), (1,2), (5,2)")
	assert_eq(OR.fire_kinds(events), OR.SIX_STUB, "row, column, column, row, row, column: not all the swapped Rocket's direction")
	var fires: Array = EV.of_type(events, "rocket_fire")
	for i in range(fires.size()):
		assert_true(EV.same_set(EV.to_set(fires[i].cells), _line(OR.SIX_STUB[i], cells[i])), "fire %d clears the 9 cells of its own line" % i)
	assert_eq(OR.draws(board), OR.SIX_STUB, "the draw was made exactly 6 times, once per converted cell, in that order")


func test_IR25_the_swapped_rockets_own_direction_has_no_effect() -> void:
	var col_board: BoardModel = _six_board(OR.COL, OR.SIX_STUB)
	var col_events: Array[BoardEvent] = _swap(col_board)
	var row_board: BoardModel = _six_board(OR.ROW, OR.SIX_STUB)
	var row_events: Array[BoardEvent] = _swap(row_board)
	assert_eq(OR.fire_kinds(row_events), OR.SIX_STUB, "a swapped row Rocket gives the same 6 directions")
	assert_eq(OR.fire_cells(row_events), OR.fire_cells(col_events), "and the same 6 fire cells")
	assert_eq(OR.draws(row_board).size(), 6, "the swapped Rocket takes no draw (OQ-203)")


func test_IR25_a_converted_rocket_is_never_forced_to_copy() -> void:
	var board: BoardModel = _six_board(OR.ROW, OR.all_of(OR.COL, 6))
	var events: Array[BoardEvent] = _swap(board)
	assert_eq(OR.fire_kinds(events), OR.all_of(OR.COL, 6), "row Rocket swapped, stub column x3+: every converted Rocket is a column Rocket")
	var board2: BoardModel = _six_board(OR.COL, OR.all_of(OR.ROW, 6))
	assert_eq(OR.fire_kinds(_swap(board2)), OR.all_of(OR.ROW, 6), "column Rocket swapped, stub row: every converted Rocket is a row Rocket")


func test_IR25_draws_come_before_the_first_fall_or_refill() -> void:
	var board: BoardModel = _six_board(OR.COL, OR.SIX_STUB)
	var events: Array[BoardEvent] = _swap(board)
	var i_combo: int = EV.index_of(events, "combo")
	var i_fall: int = EV.index_of(events, "fall")
	var i_fire: int = EV.index_of(events, "rocket_fire")
	assert_true(i_combo >= 0 and i_fall > i_combo and i_fire > i_fall, "order: swap's combo event, then the first fall, then fire 1")
	assert_eq(OR.combo_directions(events), OR.SIX_STUB, "the combo event (before any fall) already lists all 6 drawn directions")
	assert_eq(OR.draws(board).size(), 6, "no draw after the first fall or refill: still exactly 6 in total")


func test_IR25_seeded_swap_repeats_exactly_and_ignores_the_swapped_direction() -> void:
	var cells: Array = OR.SIX_CELLS + [[3, 0], [8, 1]]   # 8 converted Rockets
	var first: BoardModel = OR.board_with_r(cells, OR.COL, 1234)
	var e1: Array[BoardEvent] = _swap(first)
	var d1: Array = OR.fire_kinds(e1)
	assert_eq(d1.size(), 8, "8 converted Rockets fire")
	var second: BoardModel = OR.board_with_r(cells, OR.COL, 1234)
	assert_eq(OR.fire_kinds(_swap(second)), d1, "seed 1234, same swap: the same 8 directions in the same order")
	var flipped: BoardModel = OR.board_with_r(cells, OR.ROW, 1234)
	assert_eq(OR.fire_kinds(_swap(flipped)), d1, "the same board with the swapped Rocket flipped: the same directions (option a)")
	assert_eq(BB.snapshot(flipped), BB.snapshot(first), "and the same refilled board")


func test_IR25_seeded_draws_come_before_refills_same_directions_and_same_refill_colours() -> void:
	var a: BoardModel = OR.board_with_r(OR.SIX_CELLS, OR.COL, 1234)
	var ea: Array[BoardEvent] = _swap(a)
	var b: BoardModel = OR.board_with_r(OR.SIX_CELLS, OR.COL, 1234)
	var eb: Array[BoardEvent] = _swap(b)
	assert_eq(OR.fire_kinds(ea), OR.fire_kinds(eb), "same 6 directions both times")
	assert_eq(BB.snapshot(a), BB.snapshot(b), "same refilled colours both times")
	assert_eq(OR.combo_directions(ea), OR.fire_kinds(ea), "the combo event (before the first fall) lists the directions that then fire")
	var i_fall: int = EV.index_of(ea, "fall")
	var i_refill: int = EV.index_of(ea, "refill")
	var i_fire: int = EV.index_of(ea, "rocket_fire")
	assert_true(EV.index_of(ea, "combo") < i_fall and i_fall >= 0 and i_refill >= 0 and i_fire > i_fall, "swap, then fall and refill, then fire 1")
	assert_eq(OR.draws(a).size(), 6, "exactly 6 draws, none after the first fall")


func test_IR25_over_a_thousand_seeds_half_the_rockets_are_row_rockets() -> void:
	var rows: int = 0
	var total: int = 0
	var mixed: int = 0
	var wrong_draw_count: int = 0
	for s in range(1, 1001):
		var board: BoardModel = OR.board_with_r(OR.SIX_CELLS, OR.COL, s)
		var kinds: Array = OR.fire_kinds(_swap(board))
		var n_row: int = kinds.count(OR.ROW)
		rows += n_row
		total += kinds.size()
		if n_row > 0 and n_row < kinds.size():
			mixed += 1
		if OR.draws(board).size() != 6:
			wrong_draw_count += 1
	assert_eq(total, 6000, "6 converted Rockets in each of 1000 swaps")
	assert_gte(rows, 2880, "at least 48 percent are row Rockets (got %d of %d)" % [rows, total])
	assert_lte(rows, 3120, "at most 52 percent are row Rockets (got %d of %d)" % [rows, total])
	assert_gte(mixed, 940, "at least 940 of 1000 swaps contain both a row and a column Rocket (got %d)" % mixed)
	assert_eq(wrong_draw_count, 0, "every swap draws exactly 6 times")


func test_IR25_hit_lists_follow_each_rockets_own_line() -> void:
	# Same board and stub, plus a withered bramble (OB02) with 6 layers at (2,2).
	var board: BoardModel = _six_board(OR.COL, OR.SIX_STUB)
	board.add_content("OB02", 2, 2, 6)
	var events: Array[BoardEvent] = _swap(board)
	assert_eq(board.content_hp(2, 2), 4, "column 2 (from (2,7)) and row 2 (from (1,2)) each cross it once: 6 -> 4")
	for e in events:
		if e.type == "hit" and (e.cell == Vector2i(4, 4) or e.cell == Vector2i(4, 5)):
			fail_test("row 132: hit event on the used-up cell %s" % e.cell)
	var board2: BoardModel = _six_board(OR.COL, OR.all_of(OR.COL, 6))
	board2.add_content("OB02", 2, 2, 6)
	_swap(board2)
	assert_eq(board2.content_hp(2, 2), 5, "all column: only (2,7)'s column 2 crosses it (the Rocket from (1,2) fires column 1): 6 -> 5")
	var board3: BoardModel = _six_board(OR.COL, OR.all_of(OR.ROW, 6))
	board3.add_content("OB02", 2, 2, 6)
	_swap(board3)
	assert_eq(board3.content_hp(2, 2), 4, "all row: the Rockets from (1,2) and (5,2) both fire row 2, each its own special (IR-45, GDD row 163): 6 -> 4")


func test_IR25_orb_plus_firecracker_takes_no_direction_draw() -> void:
	var board: BoardModel = OR.board_with_r(OR.SIX_CELLS, OR.COL)
	BB.put(board, "zF", [[4, 5]])
	assert_true(OR.stub(board, OR.SIX_STUB), "hook exists")
	_swap(board)
	assert_eq(OR.draws(board), [], "converted Firecrackers have no direction: no draw")
	assert_eq(board.get("stub_rocket_directions"), OR.SIX_STUB, "the stub is untouched")


func test_IR25_orb_plus_orb_takes_no_direction_draw() -> void:
	var board: BoardModel = OR.board_with_r(OR.SIX_CELLS, OR.COL)
	BB.put(board, "O", [[4, 5]])
	assert_true(OR.stub(board, OR.SIX_STUB), "hook exists")
	_swap(board)
	assert_eq(OR.draws(board), [], "Orb + Orb makes no Rocket: no draw (IR-26)")
