# GUT tests for IR-22..IR-26 and IR-46 (swapping two specials). IR-27 (Crane + Crane): test_crane_crane_ir27.gd.
# API: tests/API_CONTRACT.md. Pending placeholders name the open question (OQ) that blocks a case.
extends GutTest

const BB := preload("res://tests/helpers/board_builder.gd")
const EV := preload("res://tests/helpers/event_utils.gd")
const OR := preload("res://tests/helpers/orb_rocket.gd")


func _cross(x: int, y: int) -> Dictionary:
	return EV.union([EV.row_cells(y), EV.col_cells(x)])


func _bands(x: int, y: int) -> Dictionary:
	return EV.union([EV.rect_cells(0, y - 1, 8, y + 1), EV.rect_cells(x - 1, 0, x + 1, 8)])


# ---------------------------------------------------------------- IR-22

func test_ir22_rocket_rocket_clears_row_and_column_through_the_target() -> void:
	var board: BoardModel = BB.blank()
	board.moves = 10
	BB.put(board, "R-", [[4, 4]])
	BB.put(board, "R|", [[4, 5]])
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(4, 5), Vector2i(4, 4))
	var cleared: Dictionary = EV.cleared(events)
	assert_eq(cleared.size(), 17)
	assert_true(EV.same_set(cleared, _cross(4, 4)))
	assert_eq(board.moves, 9)
	assert_eq(EV.count(events, "combo"), 1, "a combo event is returned")


func test_ir22_crossing_cell_goo_is_hit_once() -> void:
	var board: BoardModel = BB.blank()
	BB.put(board, "R-", [[4, 4]])
	BB.put(board, "R|", [[4, 5]])
	board.set_underlay(4, 4, "OB10", 2)
	MatchResolver.swap(board, Vector2i(4, 5), Vector2i(4, 4))
	assert_eq(board.underlay_hp(4, 4), 1)


# ---------------------------------------------------------------- IR-23

func test_ir23_rocket_firecracker_clears_three_wide_row_and_column() -> void:
	var board: BoardModel = BB.blank()
	BB.put(board, "RF", [[3, 4]])
	BB.put(board, "R-", [[4, 4]])
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(3, 4), Vector2i(4, 4))
	var cleared: Dictionary = EV.cleared(events)
	assert_eq(cleared.size(), 45)
	assert_true(EV.same_set(cleared, _bands(4, 4)))


func test_ir23_obstacle_inside_both_bands_is_hit_once() -> void:
	var board: BoardModel = BB.blank()
	BB.put(board, "RF", [[3, 4]])
	BB.put(board, "R-", [[4, 4]])
	board.add_content("OB02", 3, 3, 2)
	MatchResolver.swap(board, Vector2i(3, 4), Vector2i(4, 4))
	assert_eq(board.content_hp(3, 3), 1)


# ---------------------------------------------------------------- IR-24
# Changed 13 Dec 2026 (OQ-159): one 5x5 blast, once. The whole combo is one special (IR-45).

func _ff_board() -> BoardModel:
	var board: BoardModel = BB.blank()
	board.moves = 10
	board.palette = BB.spread_palette()
	BB.put(board, "RF", [[4, 4], [4, 5]])
	return board


func test_IR24_firecracker_firecracker_is_one_five_by_five_blast() -> void:
	var board: BoardModel = _ff_board()
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(4, 5), Vector2i(4, 4))
	var blasts: Array = EV.of_type(events, "blast")
	assert_eq(blasts.size(), 1, "exactly one blast event")
	if blasts.size() >= 1:
		assert_true(EV.same_set(EV.to_set(blasts[0].cells), EV.to_set(EV.rect_cells(2, 2, 6, 6))), "covers (2-6, 2-6)")
		assert_eq(blasts[0].cell, Vector2i(4, 4), "centred on the swap's target cell (IR-46)")
	assert_eq(board.moves, 9, "moves -1")


func test_IR24_frozen_idol_in_the_area_is_hit_once() -> void:
	var board: BoardModel = _ff_board()
	board.add_content("OB12", 2, 2, 2)
	MatchResolver.swap(board, Vector2i(4, 5), Vector2i(4, 4))
	assert_eq(board.content_hp(2, 2), 1)


func test_IR24_piece_counts_and_events_of_the_one_5x5_blast() -> void:
	var board: BoardModel = _ff_board()
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(4, 5), Vector2i(4, 4))
	var i_b: int = EV.index_of(events, "blast", 0)
	assert_eq(EV.count(events, "blast"), 1, "one blast")
	assert_eq(EV.cleared_total(events), 25, "25 pieces cleared in total (the pieces that fell in are not cleared)")
	var i_fall: int = EV.index_after(events, "fall", i_b)
	var i_refill: int = EV.index_after(events, "refill", i_b)
	assert_true(i_fall > i_b and i_refill > i_fall, "order: blast, fall, refill")
	var seen: Array[String] = []
	for e in events:
		if ["blast", "fall", "refill"].has(e.type):
			seen.append(e.type)
	assert_eq(seen, ["blast", "fall", "refill"], "events in order: blast, fall, refill")
	if i_refill < 0 or i_fall < 0:
		return
	assert_true(EV.same_set(EV.to_set(events[i_refill].cells), EV.to_set(EV.rect_cells(2, 0, 6, 4))), "25 new pieces enter at (2-6, 0-4)")
	var targets: Dictionary = EV.fall_map(events[i_fall])
	for x in range(2, 7):
		assert_true(targets.has(Vector2i(x, 5)) and targets.has(Vector2i(x, 6)), "the pieces from (%d,0-1) landed on (%d,5-6)" % [x, x])


func test_IR24_combo_is_one_special_so_a_bramble_and_a_pillar_each_take_one_hit() -> void:
	var board: BoardModel = _ff_board()
	board.add_content("OB02", 3, 3, 3)
	board.add_content("OB06", 5, 5, 3, 2, 2)
	MatchResolver.swap(board, Vector2i(4, 5), Vector2i(4, 4))
	assert_eq(board.content_hp(3, 3), 2, "bramble 3 -> 2 layers")
	assert_eq(board.content_hp(5, 5), 2, "pillar hp 3 -> 2")


func test_IR24_a_third_firecracker_is_a_separate_special_and_fires_after_the_fall_and_refill() -> void:
	var board: BoardModel = _ff_board()
	BB.put(board, "YF", [[6, 6]])
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(4, 5), Vector2i(4, 4))
	assert_eq(EV.cells_of(events, "blast"), [Vector2i(4, 4), Vector2i(6, 6)], "the 5x5, then C from (6,6)")
	var blasts: Array = EV.of_type(events, "blast")
	if blasts.size() == 2:
		assert_true(EV.same_set(EV.to_set(blasts[1].cells), EV.to_set(EV.rect_cells(5, 5, 7, 7))), "C covers x 5-7, y 5-7")
	var seen: Array[String] = []
	for e in events:
		if ["blast", "fall", "refill"].has(e.type):
			seen.append(e.type)
	assert_eq(seen, ["blast", "fall", "refill", "blast", "fall", "refill"], "blast (5x5), fall, refill, blast C, fall, refill")


func test_IR24_not_swapped_together_two_specials_two_sets_of_hits() -> void:
	# Tap Firecracker A at (4,4); B at (5,5) inside A's 3x3; bramble 3 layers at (5,4) covered by both 3x3s.
	var board: BoardModel = BB.blank()
	board.moves = 10
	board.palette = BB.spread_palette()
	BB.put(board, "RF", [[4, 4], [5, 5]])
	board.add_content("OB02", 5, 4, 3)
	var events: Array[BoardEvent] = MatchResolver.tap(board, Vector2i(4, 4))
	assert_eq(board.content_hp(5, 4), 1, "A hits it (2 layers), B hits it again (1 layer)")
	var seen: Array[String] = []
	for e in events:
		if ["blast", "refill"].has(e.type):
			seen.append(e.type)
	assert_eq(seen, ["blast", "refill", "blast", "refill"], "blast A, refill, blast B, refill (a diagonal slide round the bramble may give 2 fall events, OQ-35, so falls are not counted)")
	# Contrast: swapped together, the bramble inside the 5x5 takes one hit only.
	var board2: BoardModel = _ff_board()
	board2.add_content("OB02", 4, 3, 3)
	MatchResolver.swap(board2, Vector2i(4, 5), Vector2i(4, 4))
	assert_eq(board2.content_hp(4, 3), 2, "swapped together: one hit")


# ---------------------------------------------------------------- IR-25

const ORB_PLUS_COUNTS: Dictionary = {"R": 20, "Y": 18, "B": 17, "G": 16}


# OQ-48 (Option A, trial): converted pieces leave the board at once, their cells refill, and each
# fires from the cell it was converted in.
func test_ir25_orb_plus_firecracker_turns_every_common_piece_into_a_firecracker() -> void:
	var board: BoardModel = BB.with_counts(ORB_PLUS_COUNTS, {Vector2i(4, 4): "O", Vector2i(4, 5): "zF"})
	board.moves = 10
	var reds: Array[Vector2i] = BB.find_color(board, "R")
	assert_eq(reds.size(), 20)
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(4, 5), Vector2i(4, 4))
	assert_eq(board.moves, 9)
	assert_eq(EV.count(events, "combo"), 1)
	var centres: Dictionary = EV.to_set(EV.blast_centres(events, 1))
	for c in reds:
		assert_true(centres.has(c), "the converted Firecracker at %s fires" % c)
	var cleared: Dictionary = EV.cleared(events)
	assert_true(cleared.has(Vector2i(4, 4)) and cleared.has(Vector2i(4, 5)), "the Orb and the swapped Firecracker are used up")


## 9x9 board for the "each converted special is its own special" tests (IR-25, IR-45; GDD row 163). Every playable cell
## not listed in `keep` holds a piece under creep moss hp 2 (covered pieces are neither counted nor converted).
func _covered_board(keep: Array, reds: Array) -> BoardModel:
	var board: BoardModel = BB.blank()
	board.moves = 10
	board.palette = BB.spread_palette()
	BB.put(board, "R", reds)
	BB.put(board, "Y", [[0, 0], [8, 8]])
	BB.put(board, "B", [[0, 8]])
	BB.put(board, "G", [[8, 0]])
	var kept: Dictionary = EV.to_set(keep)
	for r in reds:
		kept[Vector2i(r[0], r[1])] = true
	for c in [Vector2i(0, 0), Vector2i(8, 8), Vector2i(0, 8), Vector2i(8, 0)]:
		kept[c] = true
	for y in range(9):
		for x in range(9):
			if not kept.has(Vector2i(x, y)):
				board.set_overlay(x, y, "OB03", 2)
	return board


func test_IR25_IR45_each_converted_firecracker_is_its_own_special_the_pillar_takes_two_hits() -> void:
	# Jade Orb (4,7), Firecracker (4,8); R only at (2,2), (5,5), (7,7); pillar hp 3 at (3,3)-(4,4).
	var board: BoardModel = _covered_board([Vector2i(4, 7), Vector2i(4, 8), Vector2i(3, 3), Vector2i(4, 3), Vector2i(3, 4), Vector2i(4, 4)],
		[[2, 2], [5, 5], [7, 7]])
	BB.put(board, "O", [[4, 7]])
	BB.put(board, "zF", [[4, 8]])
	board.add_content("OB06", 3, 3, 3, 2, 2)
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(4, 8), Vector2i(4, 7))
	assert_eq(EV.cells_of(events, "blast"), [Vector2i(7, 7), Vector2i(5, 5), Vector2i(2, 2)], "fire order (7,7), (5,5), (2,2); one blast each")
	assert_eq(board.content_hp(3, 3), 1, "(5,5) covers (4,4): hp 2; (2,2) covers (3,3): hp 1; (7,7) misses; old rule gave hp 2")
	var seen: Array[String] = []
	for e in events:
		if ["blast", "fall", "refill"].has(e.type):
			seen.append(e.type)
	assert_eq(seen.count("blast"), 3, "each of the 3 blasts is one event")


func test_ir25_converted_firecrackers_fire_lowest_then_leftmost() -> void:
	var board: BoardModel = BB.blank()
	board.moves = 10
	BB.put(board, "R", [[2, 1], [6, 1], [2, 7]])
	BB.put(board, "Y", [[0, 0], [8, 8]])
	BB.put(board, "B", [[0, 8], [8, 0]])
	BB.put(board, "G", [[4, 0], [4, 8]])
	BB.put(board, "O", [[4, 4]])
	BB.put(board, "zF", [[4, 5]])
	var keep: Dictionary = EV.to_set([Vector2i(2, 1), Vector2i(6, 1), Vector2i(2, 7), Vector2i(0, 0), Vector2i(8, 8),
		Vector2i(0, 8), Vector2i(8, 0), Vector2i(4, 0), Vector2i(4, 8), Vector2i(4, 4), Vector2i(4, 5)])
	for y in range(9):
		for x in range(9):
			if not keep.has(Vector2i(x, y)):
				board.add_content("OB02", x, y, 9)
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(4, 5), Vector2i(4, 4))
	assert_eq(EV.blast_centres(events, 1), [Vector2i(2, 7), Vector2i(2, 1), Vector2i(6, 1)], "(2,7) lowest, then (2,1) before (6,1)")


func test_ir25_used_up_cells_take_no_hit() -> void:
	# GDD row 132 (OQ-132 A). Board of the (2,7), (2,1), (6,1) test, plus goo hp 1 under (4,4) and (4,5).
	var board: BoardModel = BB.blank()
	board.moves = 10
	BB.put(board, "R", [[2, 1], [6, 1], [2, 7]])
	BB.put(board, "Y", [[0, 0], [8, 8]])
	BB.put(board, "B", [[0, 8], [8, 0]])
	BB.put(board, "G", [[4, 0], [4, 8]])
	BB.put(board, "O", [[4, 4]])
	BB.put(board, "zF", [[4, 5]])
	board.set_underlay(4, 4, "OB10", 1)
	board.set_underlay(4, 5, "OB10", 1)
	var keep: Dictionary = EV.to_set([Vector2i(2, 1), Vector2i(6, 1), Vector2i(2, 7), Vector2i(0, 0), Vector2i(8, 8),
		Vector2i(0, 8), Vector2i(8, 0), Vector2i(4, 0), Vector2i(4, 8), Vector2i(4, 4), Vector2i(4, 5)])
	for y in range(9):
		for x in range(9):
			if not keep.has(Vector2i(x, y)):
				board.add_content("OB02", x, y, 9)
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(4, 5), Vector2i(4, 4))
	assert_eq(EV.blast_centres(events, 1), [Vector2i(2, 7), Vector2i(2, 1), Vector2i(6, 1)], "precondition: the three converted Firecrackers fire")
	var i_blast: int = EV.index_of(events, "blast", 0)
	assert_true(i_blast >= 0, "a converted Firecracker blasts")
	for i in range(events.size()):
		var e: BoardEvent = events[i]
		if e.type == "hit" and (e.cell == Vector2i(4, 4) or e.cell == Vector2i(4, 5)):
			fail_test("row 132: hit event on the used-up cell %s (event %d, first blast at %d)" % [e.cell, i, i_blast])
	assert_eq(board.underlay_hp(4, 4), 1, "row 132: the Orb's cell takes no hit; no converted 3x3 reaches it")
	assert_eq(board.underlay_hp(4, 5), 1, "row 132: the swapped Firecracker's cell takes no hit; no converted 3x3 reaches it")


func test_ir25_red_rockets_are_neither_counted_nor_converted() -> void:
	var board: BoardModel = BB.with_counts({"R": 18, "Y": 19, "B": 17, "G": 16},
		{Vector2i(4, 4): "O", Vector2i(4, 5): "zF", Vector2i(0, 0): "R-", Vector2i(8, 0): "R-", Vector2i(0, 8): "R-"})
	board.moves = 10
	assert_false(BB.has_match(board), "precondition: the set-up board has no match")
	var yellows: Array[Vector2i] = BB.find_color(board, "Y")
	assert_eq(yellows.size(), 19)
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(4, 5), Vector2i(4, 4))
	var centres: Dictionary = EV.to_set(EV.blast_centres(events, 1))
	for c in yellows:
		assert_true(centres.has(c), "yellow piece at %s was converted and fired" % c)
	for c in [Vector2i(0, 0), Vector2i(8, 0), Vector2i(0, 8)]:
		assert_false(centres.has(c), "the red Rocket at %s was not converted into a Firecracker" % c)


func test_ir25_plain_piece_under_an_overlay_is_not_converted() -> void:
	# OQ-42 B. Same set-up as the (2,7), (2,1), (6,1) test, plus moss hp 1 over an R at (6,7).
	var board: BoardModel = BB.blank()
	board.moves = 10
	BB.put(board, "R", [[2, 1], [6, 1], [2, 7], [6, 7]])
	BB.put(board, "Y", [[0, 0], [8, 8]])
	BB.put(board, "B", [[0, 8], [8, 0]])
	BB.put(board, "G", [[4, 0], [4, 8]])
	BB.put(board, "O", [[4, 4]])
	BB.put(board, "zF", [[4, 5]])
	board.set_overlay(6, 7, "OB03", 1)
	var keep: Dictionary = EV.to_set([Vector2i(2, 1), Vector2i(6, 1), Vector2i(2, 7), Vector2i(6, 7), Vector2i(0, 0), Vector2i(8, 8),
		Vector2i(0, 8), Vector2i(8, 0), Vector2i(4, 0), Vector2i(4, 8), Vector2i(4, 4), Vector2i(4, 5)])
	for y in range(9):
		for x in range(9):
			if not keep.has(Vector2i(x, y)):
				board.add_content("OB02", x, y, 9)
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(4, 5), Vector2i(4, 4))
	assert_eq(EV.blast_centres(events, 1), [Vector2i(2, 7), Vector2i(2, 1), Vector2i(6, 1)], "(6,7) is not converted: order is still (2,7), (2,1), (6,1)")
	assert_eq(board.get_color(6, 7), "R", "the covered R is still there")
	assert_eq(board.overlay_hp(6, 7), 1, "under moss hp 1")


func test_ir25_covered_pieces_do_not_decide_the_most_common_colour() -> void:
	# OQ-42 B. Uncovered: Y 12 beats R 11; 3 more R are covered (R would win at 14 if they counted).
	# Rows 7-8 are fixed fillers except the covered R, to keep cascades off them.
	var reserved: Dictionary = {Vector2i(4, 4): "O", Vector2i(4, 5): "zF"}
	for x in range(9):
		reserved[Vector2i(x, 7)] = "."
		reserved[Vector2i(x, 8)] = "."
	for x in [0, 4, 8]:
		reserved[Vector2i(x, 8)] = "R"
	var board: BoardModel = BB.with_counts({"R": 11, "Y": 12, "B": 10, "G": 10}, reserved)
	board.moves = 10
	board.palette = BB.spread_palette()
	for x in [0, 4, 8]:
		board.set_overlay(x, 8, "OB03", 1)
	var yellows: Array[Vector2i] = BB.find_color(board, "Y")
	assert_eq(yellows.size(), 12)
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(4, 5), Vector2i(4, 4))
	var centres: Dictionary = EV.to_set(EV.blast_centres(events, 1))
	for c in yellows:
		assert_true(centres.has(c), "yellow piece at %s was converted (R wins only if covered pieces count)" % c)
	for x in [0, 4, 8]:
		assert_false(centres.has(Vector2i(x, 8)), "the covered R at (%d,8) was not converted" % x)
		assert_eq(board.get_color(x, 8), "R")
		assert_eq(board.overlay_hp(x, 8), 1)


func test_ir25_lower_converted_rocket_fires_along_its_own_row_after_a_fall() -> void:
	# OQ-48 A. R is the most common colour; the only R in rows 7-8 are at (2,8) and (2,7).
	var reserved: Dictionary = {Vector2i(4, 4): "O", Vector2i(4, 5): "z-"}
	for y in [7, 8]:
		for x in range(9):
			reserved[Vector2i(x, y)] = "."
	reserved[Vector2i(2, 7)] = "R"
	reserved[Vector2i(2, 8)] = "R"
	var board: BoardModel = BB.with_counts({"R": 14, "Y": 12, "B": 11, "G": 10}, reserved)
	board.moves = 10
	board.palette = BB.spread_palette()
	# CHANGED 17 Dec 2026 (OQ-202): the direction is drawn, not copied; stub row for all.
	assert_true(OR.stub(board, OR.all_of(OR.ROW)), "stub hook exists (API_CONTRACT section 32)")
	assert_false(BB.has_match(board), "precondition: the set-up board has no match")
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(4, 5), Vector2i(4, 4))
	var fires: Array = EV.of_type(events, "rocket_fire")
	assert_true(fires.size() >= 2, "converted Rockets fired")
	if fires.size() < 2:
		return
	assert_eq(fires[0].cell, Vector2i(2, 8))
	assert_true(EV.same_set(EV.to_set(fires[0].cells), EV.to_set(EV.row_cells(8))), "first: row 8")
	assert_eq(fires[1].cell, Vector2i(2, 7), "second: converted at (2,7)")
	assert_true(EV.same_set(EV.to_set(fires[1].cells), EV.to_set(EV.row_cells(7))), "row 7, not row 8, although pieces fell in column 2")
	var i1: int = EV.index_of(events, "rocket_fire", 0)
	var i2: int = EV.index_of(events, "rocket_fire", 1)
	var i_combo: int = EV.index_of(events, "combo")
	var i_fall0: int = EV.index_after(events, "fall", i_combo)
	assert_true(i_fall0 > i_combo and i_fall0 < i1, "OQ-48 A: the converted pieces left at once, so a fall comes before the first fire")
	var i_fall: int = EV.index_after(events, "fall", i1)
	var i_refill: int = EV.index_after(events, "refill", i_fall)
	assert_true(i_fall > i1 and i_refill > i_fall and i_refill < i2, "fall and refill between the two fires")


# ---------------------------------------------------------------- IR-26

func _orb_orb_board() -> BoardModel:
	var board: BoardModel = BB.blank()
	board.moves = 10
	BB.put(board, "O", [[4, 4], [4, 5]])
	BB.put(board, "H", [[3, 2]])
	BB.put(board, "Q", [[6, 1]])
	board.add_content("OB02", 1, 1, 3)
	board.add_content("OB06", 6, 6, 3, 2, 2)
	return board


func test_ir26_orb_orb_collects_drop_items_and_fragments() -> void:
	var board: BoardModel = _orb_orb_board()
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(4, 5), Vector2i(4, 4))
	assert_eq(board.collected_count("OB11"), 1)
	assert_eq(board.collected_count("fragment"), 1)
	var cleared: Dictionary = EV.cleared(events)
	assert_false(cleared.has(Vector2i(3, 2)), "hatchling is collected, not destroyed")
	assert_false(cleared.has(Vector2i(6, 1)), "fragment is collected, not destroyed")


func test_ir26_orb_orb_hits_every_obstacle_once() -> void:
	var board: BoardModel = _orb_orb_board()
	MatchResolver.swap(board, Vector2i(4, 5), Vector2i(4, 4))
	assert_eq(board.content_hp(1, 1), 2)
	assert_eq(board.content_hp(6, 6), 2)


func test_ir26_orb_orb_clears_every_plain_piece() -> void:
	var board: BoardModel = _orb_orb_board()
	var expected: Array[Vector2i] = BB.find_kinds(board, ["plain", "orb"])
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(4, 5), Vector2i(4, 4))
	var cleared: Dictionary = EV.cleared(events)
	for c in expected:
		assert_true(cleared.has(c), "cell %s cleared" % c)


func test_ir26_orb_orb_hits_single_layer_moss_and_goo_once() -> void:
	var board: BoardModel = _orb_orb_board()
	board.set_overlay(2, 5, "OB03", 2)
	board.set_underlay(7, 5, "OB10", 2)
	MatchResolver.swap(board, Vector2i(4, 5), Vector2i(4, 4))
	assert_eq(board.overlay_hp(2, 5), 1, "moss alone loses 1 hit")
	assert_eq(board.underlay_hp(7, 5), 1, "goo alone loses 1 hit")


func test_ir26_orb_orb_hits_only_the_top_layer_of_moss_over_goo() -> void:
	var board: BoardModel = _orb_orb_board()
	BB.put(board, "R", [[2, 4]])
	board.set_overlay(2, 4, "OB03", 1)
	board.set_underlay(2, 4, "OB10", 1)
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(4, 5), Vector2i(4, 4))
	assert_true(EV.cleared(events).has(Vector2i(2, 4)), "the piece is cleared")
	assert_eq(board.overlay_hp(2, 4), 0, "moss removed")
	assert_eq(board.underlay_hp(2, 4), 1, "goo under the moss untouched")


func test_ir26_orb_orb_clears_other_specials_without_firing_them() -> void:
	var board: BoardModel = BB.blank()
	board.moves = 10
	BB.put(board, "O", [[4, 4], [4, 5]])
	BB.put(board, "R-", [[2, 2]])
	BB.put(board, "RF", [[6, 6]])
	board.add_content("OB02", 7, 2, 3)
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(4, 5), Vector2i(4, 4))
	var cleared: Dictionary = EV.cleared(events)
	assert_true(cleared.has(Vector2i(2, 2)) and cleared.has(Vector2i(6, 6)), "both specials cleared")
	assert_eq(EV.count(events, "rocket_fire"), 0, "the Rocket does not fire")
	assert_eq(EV.count(events, "blast"), 0, "the Firecracker does not fire")
	assert_eq(board.content_hp(7, 2), 2, "the bramble takes only the Orb + Orb hit")


# ---------------------------------------------------------------- IR-27
# RETIRED 4 Dec 2026: the two Crane + Firecracker "fire separately" tests. Crane + Firecracker is now a combo (IR-91,
# tests/match_resolver/test_crane_firecracker_ir91.gd).

# RETIRED 4 Dec 2026: "Crane + Rocket: the Rocket fires from its new cell first, then the Crane" and "Orb swapped with a Crane:
# the Orb clears the most common colour, then the Crane flies". Both are combos now: IR-93 (tests/match_resolver/
# test_crane_rocket_ir93.gd) and IR-94 (tests/match_resolver/test_crane_orb_ir94.gd).

# CHANGED 13 Dec 2026 (OQ-160): Crane + Crane is a combo now, so the old test "the dragged Crane flies first, no combo" is RETIRED.
# The IR-27 tests are in tests/match_resolver/test_crane_crane_ir27.gd.


# ---------------------------------------------------------------- IR-46

func test_ir46_combo_is_centred_on_the_target_cell_row_and_column() -> void:
	var board: BoardModel = BB.blank()
	BB.put(board, "R-", [[4, 4]])
	BB.put(board, "R|", [[4, 5]])
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(4, 5), Vector2i(4, 4))
	assert_true(EV.same_set(EV.cleared(events), _cross(4, 4)), "target (4,4): row 4 + column 4")


func test_ir46_swapping_the_other_way_moves_the_centre() -> void:
	var board: BoardModel = BB.blank()
	BB.put(board, "R-", [[4, 4]])
	BB.put(board, "R|", [[4, 5]])
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(4, 4), Vector2i(4, 5))
	assert_true(EV.same_set(EV.cleared(events), _cross(4, 5)), "target (4,5): row 5 + column 4")


func test_ir46_rocket_firecracker_bands_around_the_target() -> void:
	var board: BoardModel = BB.blank()
	BB.put(board, "RF", [[2, 3]])
	BB.put(board, "R-", [[3, 3]])
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(2, 3), Vector2i(3, 3))
	assert_true(EV.same_set(EV.cleared(events), _bands(3, 3)), "rows 2-4 and columns 2-4")
