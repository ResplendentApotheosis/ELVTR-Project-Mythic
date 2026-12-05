# GUT tests for IR-16..IR-21, IR-41, IR-47, IR-48, IR-49 (what each special does).
# API: tests/API_CONTRACT.md. Orb count boards come from BoardBuilder.with_counts.
# Pending placeholders name the open question (OQ) that blocks a case.
extends GutTest

const BB := preload("res://tests/helpers/board_builder.gd")
const EV := preload("res://tests/helpers/event_utils.gd")


func _orb_board(counts: Dictionary, extra: Dictionary = {}) -> BoardModel:
	var reserved: Dictionary = {Vector2i(4, 4): "O"}
	for k in extra:
		reserved[k] = extra[k]
	var board: BoardModel = BB.with_counts(counts, reserved)
	board.moves = 10
	return board


# ---------------------------------------------------------------- IR-16

func test_ir16_row_rocket_clears_its_whole_row() -> void:
	var board: BoardModel = BB.blank()
	BB.put(board, "R-", [[4, 4]])
	var events: Array[BoardEvent] = MatchResolver.tap(board, Vector2i(4, 4))
	assert_true(EV.same_set(EV.cleared(events), EV.to_set(EV.row_cells(4))), "exactly row 4 cleared")


func test_ir16_column_rocket_clears_its_whole_column() -> void:
	var board: BoardModel = BB.blank()
	BB.put(board, "R|", [[4, 4]])
	var events: Array[BoardEvent] = MatchResolver.tap(board, Vector2i(4, 4))
	assert_true(EV.same_set(EV.cleared(events), EV.to_set(EV.col_cells(4))), "exactly column 4 cleared")


func _all_fires_have_kind(events: Array[BoardEvent], kind: String) -> void:
	var fires: Array = EV.of_type(events, "rocket_fire")
	assert_true(fires.size() >= 1, "converted Rockets fired")
	for f in fires:
		assert_eq(f.kind, kind, "every converted Rocket copies the swapped Rocket's direction")


func test_ir16_orb_plus_column_rocket_makes_only_column_rockets() -> void:
	var board: BoardModel = BB.with_counts({"R": 20, "Y": 18, "B": 17, "G": 16},
		{Vector2i(4, 4): "O", Vector2i(4, 5): "z|"})
	board.moves = 10
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(4, 5), Vector2i(4, 4))
	_all_fires_have_kind(events, "rocket_col")


func test_ir16_orb_plus_row_rocket_makes_only_row_rockets() -> void:
	var board: BoardModel = BB.with_counts({"R": 20, "Y": 18, "B": 17, "G": 16},
		{Vector2i(4, 4): "O", Vector2i(4, 5): "z-"})
	board.moves = 10
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(4, 5), Vector2i(4, 4))
	_all_fires_have_kind(events, "rocket_row")


# Win-finale Rockets (random row/column per Rocket, OQ-40) are in test_finale_rockets.gd.
# Their odds and mix are pending on OQ-53.


# ---------------------------------------------------------------- IR-17

func test_ir17_firecracker_blasts_twice_with_the_board_settling_between() -> void:
	var board: BoardModel = BB.blank()
	BB.put(board, "RF", [[4, 4]])
	var events: Array[BoardEvent] = MatchResolver.tap(board, Vector2i(4, 4))
	assert_eq(EV.count(events, "blast"), 2)
	assert_eq(EV.cleared_total(events), 18, "9 pieces per blast, 18 in total")
	var i_b1: int = EV.index_of(events, "blast", 0)
	var i_b2: int = EV.index_of(events, "blast", 1)
	var i_fall: int = EV.index_after(events, "fall", i_b1)
	var i_refill: int = EV.index_after(events, "refill", i_b1)
	assert_true(i_b1 >= 0 and i_b2 > i_b1, "two blasts")
	assert_true(i_fall > i_b1 and i_fall < i_refill and i_refill < i_b2, "order: blast 1, fall, refill, blast 2")
	var area: Dictionary = EV.to_set(EV.rect_cells(3, 3, 5, 5))
	if i_b2 < 0 or i_refill < 0:
		return
	assert_true(EV.same_set(EV.to_set(events[i_b1].cells), area))
	assert_true(EV.same_set(EV.to_set(events[i_b2].cells), area), "same centre cell both times")
	assert_true(EV.same_set(EV.to_set(events[i_refill].cells), EV.to_set(EV.rect_cells(3, 0, 5, 2))), "9 new pieces enter at (3-5, 0-2)")
	var moved: Dictionary = {}
	for m in events[i_fall].data.get("moves", []):
		moved[m["to"]] = m["from"]
	for x in [3, 4, 5]:
		for y in [3, 4, 5]:
			assert_true(moved.has(Vector2i(x, y)), "a piece fell into (%d,%d)" % [x, y])


func test_ir17_firecracker_in_the_corner_is_clipped_to_the_board() -> void:
	var board: BoardModel = BB.blank()
	BB.put(board, "RF", [[0, 0]])
	var events: Array[BoardEvent] = MatchResolver.tap(board, Vector2i(0, 0))
	var blasts: Array = EV.of_type(events, "blast")
	assert_eq(blasts.size(), 2)
	for b in blasts:
		assert_true(EV.same_set(EV.to_set(b.cells), EV.to_set(EV.rect_cells(0, 0, 1, 1))))


func test_ir17_cascade_match_resolves_between_the_two_blasts() -> void:
	var board: BoardModel = BB.blank()
	BB.put(board, "R", [[1, 5], [2, 5], [3, 2]])
	BB.put(board, "Y", [[3, 5]])
	BB.put(board, "RF", [[4, 4]])
	var events: Array[BoardEvent] = MatchResolver.tap(board, Vector2i(4, 4))
	var i_b1: int = EV.index_of(events, "blast", 0)
	var i_b2: int = EV.index_of(events, "blast", 1)
	var i_fall1: int = EV.index_after(events, "fall", i_b1)
	var i_refill1: int = EV.index_after(events, "refill", i_b1)
	var i_match: int = EV.index_after(events, "match", i_b1)
	assert_true(i_b1 >= 0 and i_b2 > i_b1, "two blasts")
	assert_true(i_fall1 > i_b1 and i_refill1 > i_fall1, "blast 1, fall, refill")
	assert_true(i_match > i_refill1 and i_match < i_b2, "the cascade match comes after the refill and BEFORE blast 2")
	if i_match >= 0:
		var m: Dictionary = EV.to_set(events[i_match].cells)
		for c in [Vector2i(1, 5), Vector2i(2, 5), Vector2i(3, 5)]:
			assert_true(m.has(c), "cascade match includes %s" % c)
	var i_clear: int = EV.index_after(events, "clear", i_match)
	var i_fall2: int = EV.index_after(events, "fall", i_match)
	var i_refill2: int = EV.index_after(events, "refill", i_match)
	assert_true(i_clear > i_match and i_fall2 > i_clear and i_refill2 > i_fall2 and i_refill2 < i_b2, "match clear, fall, refill, then blast 2")


func test_ir17_oq115_special_hit_between_the_blasts_fires_after_both_blasts_worked_example_1() -> void:
	# Rewritten 5 Dec 2026 for OQ-131 (specials are never matched). R at (1,5),(2,5); Y at (3,5); Firecracker B
	# at (3,2); tap Firecracker A at (4,4). B falls into A's 3x3 and is set off by A's blast 2, not matched.
	var board: BoardModel = BB.blank()
	board.palette = BB.spread_palette()
	BB.put(board, "R", [[1, 5], [2, 5]])
	BB.put(board, "Y", [[3, 5]])
	BB.put(board, "RF", [[3, 2], [4, 4]])
	var events: Array[BoardEvent] = MatchResolver.tap(board, Vector2i(4, 4))
	assert_eq(EV.count(events, "match"), 0, "IR-50: B and the two R make no match, no match clear event")
	assert_eq(EV.cells_of(events, "blast"), [Vector2i(4, 4), Vector2i(4, 4), Vector2i(3, 5), Vector2i(3, 5)],
		"A blast 1, A blast 2, then B blast 1 and 2 from (3,5)")
	var seen: Array[String] = []
	for e in events:
		if ["blast", "fall", "refill"].has(e.type):
			seen.append(e.type)
	assert_eq(seen, ["blast", "fall", "refill", "blast", "fall", "refill", "blast", "fall", "refill", "blast", "fall", "refill"],
		"blast 1 (A), fall, refill, blast 2 (A), fall, refill, blast 1 (B), fall, refill, blast 2 (B), fall, refill")
	assert_eq(BB.find_kind(board, "firecracker").size(), 0, "both Firecrackers are used up")


func test_ir17_oq115_three_firecrackers_in_a_chain_fire_a_then_b_then_c_from_the_top_level_worked_example_2() -> void:
	# Rewritten 5 Dec 2026 for OQ-131. A is tapped. B falls to (3,5) inside A's 3x3 and is set off by A's blast 2
	# (not matched). B's blast 1 clears (2-4,4-6); column 2 loses (2,4),(2,5),(2,6), so the piece at (2,3) drops to (2,6) and C, from (2,2), lands on (2,5), inside B's 3x3 (x 2-4, y 4-6); B's blast 2 sets it off.
	var board: BoardModel = BB.blank()
	board.palette = BB.spread_palette()
	BB.put(board, "R", [[1, 5], [2, 5]])
	BB.put(board, "Y", [[3, 5], [0, 6], [1, 6]])
	BB.put(board, "RF", [[3, 2], [4, 4]])
	BB.put(board, "YF", [[2, 2]])
	var events: Array[BoardEvent] = MatchResolver.tap(board, Vector2i(4, 4))
	assert_eq(EV.count(events, "match"), 0, "IR-50: a special falling next to same-colour pieces matches nothing")
	assert_eq(EV.cells_of(events, "blast"),
		[Vector2i(4, 4), Vector2i(4, 4), Vector2i(3, 5), Vector2i(3, 5), Vector2i(2, 5), Vector2i(2, 5)],
		"A (both blasts), then B (both), then C (both)")
	assert_eq(EV.blast_centres(events, 1), [Vector2i(4, 4), Vector2i(3, 5), Vector2i(2, 5)], "blast 1 of A, B, C in order")
	assert_eq(EV.blast_centres(events, 2), [Vector2i(4, 4), Vector2i(3, 5), Vector2i(2, 5)], "blast 2 of A, B, C in order")
	# Nothing nests: each Firecracker's blast 2 comes before the next Firecracker's blast 1.
	var i_a2: int = EV.index_of(events, "blast", 1)
	var i_b1: int = EV.index_of(events, "blast", 2)
	var i_b2: int = EV.index_of(events, "blast", 3)
	var i_c1: int = EV.index_of(events, "blast", 4)
	assert_true(i_a2 < i_b1 and i_b2 < i_c1, "B starts after A's blast 2, C after B's blast 2")


## Stack-depth regression (3 Dec 2026): every fire starts from the top-level loop, so a long chain of
## Firecrackers settles without a stack overflow. GDScript cannot read the call depth from here, so the
## test runs a row of 9 touching Firecrackers (alternating colours, so no match) tapped at one end: each
## one sets off the next. The also-required deep check is the 3-colour intro board in
## tests/level_loader/test_starting_fill.gd (50 refills), which overflowed the stack before the fix.
func test_ir17_oq115_row_of_nine_firecrackers_chains_without_overflow() -> void:
	var board: BoardModel = BB.blank()
	for x in range(9):
		BB.put(board, "RF" if x % 2 == 0 else "YF", [[x, 4]])
	var events: Array[BoardEvent] = MatchResolver.tap(board, Vector2i(0, 4))
	var blasts: int = EV.count(events, "blast")
	assert_true(blasts >= 18 and blasts % 2 == 0, "every Firecracker blasted twice (%d blasts)" % blasts)
	assert_eq(BB.find_kind(board, "firecracker").size(), 0, "none left")


# ---------------------------------------------------------------- IR-18

func test_ir18_orb_swapped_with_a_plain_piece_clears_that_colour() -> void:
	var board: BoardModel = BB.blank()
	board.moves = 15
	BB.put(board, "O", [[4, 4]])
	BB.put(board, "B", [[5, 4], [1, 7], [7, 2], [8, 8]])
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(4, 4), Vector2i(5, 4))
	var cleared: Dictionary = EV.cleared(events)
	# after the swap the B is at (4,4) and the Orb at (5,4)
	for c in [Vector2i(4, 4), Vector2i(1, 7), Vector2i(7, 2), Vector2i(8, 8), Vector2i(5, 4)]:
		assert_true(cleared.has(c), "cell %s cleared (every B, plus the used-up Orb)" % c)
	assert_eq(board.moves, 14)
	var fires: Array = EV.of_type(events, "orb_fire")
	assert_eq(fires.size(), 1)
	if fires.size() == 1:
		assert_eq(fires[0].color, "B")


func test_ir18_orb_hits_goo_under_a_cleared_piece() -> void:
	var board: BoardModel = BB.blank()
	board.moves = 15
	BB.put(board, "O", [[4, 4]])
	BB.put(board, "B", [[5, 4], [1, 1]])
	board.set_underlay(1, 1, "OB10", 1)
	MatchResolver.swap(board, Vector2i(4, 4), Vector2i(5, 4))
	assert_eq(board.underlay_hp(1, 1), 0)


func test_ir18_orb_does_not_hit_obstacles_next_to_cleared_pieces() -> void:
	var board: BoardModel = BB.blank()
	board.moves = 15
	BB.put(board, "O", [[4, 4]])
	BB.put(board, "B", [[5, 4], [2, 3]])
	board.add_content("OB02", 2, 2, 2)
	MatchResolver.swap(board, Vector2i(4, 4), Vector2i(5, 4))
	assert_eq(board.content_hp(2, 2), 2)


func test_ir18_orb_leaves_coloured_specials_of_that_colour_alone() -> void:
	var board: BoardModel = BB.blank()
	board.moves = 15
	BB.put(board, "O", [[4, 4]])
	BB.put(board, "B", [[5, 4], [1, 7], [7, 2]])
	BB.put(board, "B-", [[6, 6]])
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(4, 4), Vector2i(5, 4))
	var cleared: Dictionary = EV.cleared(events)
	for c in [Vector2i(4, 4), Vector2i(1, 7), Vector2i(7, 2)]:
		assert_true(cleared.has(c), "plain B at %s cleared" % c)
	assert_false(cleared.has(Vector2i(6, 6)), "the blue Rocket is not cleared by the Orb")
	assert_eq(EV.count(events, "rocket_fire"), 0, "and does not fire")
	assert_eq(BB.find_kind(board, "rocket_row").size(), 1, "the Rocket is still on the board")


func test_ir18_orb_swapped_with_a_hatchling_acts_as_a_tap() -> void:
	var board: BoardModel = BB.with_counts({"R": 20, "Y": 18, "B": 17, "G": 16},
		{Vector2i(4, 4): "O", Vector2i(4, 5): "H"})
	board.moves = 15
	var expected: Array[Vector2i] = BB.find_color(board, "R")
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(4, 5), Vector2i(4, 4))
	assert_eq(expected.size(), 20)
	var cleared: Dictionary = EV.cleared(events)
	for c in expected:
		assert_true(cleared.has(c), "R at %s cleared" % c)
	assert_eq(BB.find_drop(board, "OB11").size() + board.collected_count("OB11"), 1, "hatchling not destroyed")
	assert_eq(board.moves, 14)


func test_ir18_orb_ignores_a_plain_piece_under_an_overlay() -> void:
	# OQ-42 B: the covered B is not cleared; its moss is not hit; the cell is untouched.
	var board: BoardModel = BB.blank()
	board.moves = 15
	BB.put(board, "O", [[4, 4]])
	BB.put(board, "B", [[5, 4], [1, 7], [7, 2], [1, 1]])
	board.set_overlay(1, 1, "OB03", 1)
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(4, 4), Vector2i(5, 4))
	var cleared: Dictionary = EV.cleared(events)
	for c in [Vector2i(4, 4), Vector2i(1, 7), Vector2i(7, 2)]:
		assert_true(cleared.has(c), "uncovered B at %s cleared" % c)
	assert_false(cleared.has(Vector2i(1, 1)), "the covered B is not cleared")
	assert_eq(board.get_color(1, 1), "B", "the covered B is still there")
	assert_eq(board.overlay_hp(1, 1), 1, "moss still hp 1")
	var fires: Array = EV.of_type(events, "orb_fire")
	assert_eq(fires.size(), 1)
	if fires.size() == 1:
		assert_false(EV.to_set(fires[0].cells).has(Vector2i(1, 1)), "the Orb does not cover the covered cell")


# ---------------------------------------------------------------- IR-19

func test_ir19_tapped_orb_clears_the_most_common_colour() -> void:
	var board: BoardModel = _orb_board({"R": 20, "Y": 18, "B": 17, "G": 16})
	var expected: Array[Vector2i] = BB.find_color(board, "R")
	var events: Array[BoardEvent] = MatchResolver.tap(board, Vector2i(4, 4))
	assert_eq(expected.size(), 20)
	var cleared: Dictionary = EV.cleared(events)
	for c in expected:
		assert_true(cleared.has(c), "R at %s cleared" % c)
	assert_eq(board.moves, 9)


func test_ir19_tie_goes_to_red() -> void:
	var board: BoardModel = _orb_board({"R": 18, "B": 18, "Y": 17, "G": 17})
	var events: Array[BoardEvent] = MatchResolver.tap(board, Vector2i(4, 4))
	var fires: Array = EV.of_type(events, "orb_fire")
	assert_eq(fires.size(), 1)
	if fires.size() == 1:
		assert_eq(fires[0].color, "R")


func test_ir19_coloured_specials_are_not_counted_and_not_cleared() -> void:
	# Pinned layout: the Firecrackers sit in the bottom corners and every neighbour that could
	# form a line or 2x2 with them is a unique filler. Fillers never clear or move, so no
	# cascade (refill included) can ever match a Firecracker.
	var board: BoardModel = _orb_board({"R": 17, "Y": 18, "B": 16, "G": 16}, {
		Vector2i(0, 8): "RF", Vector2i(8, 8): "RF",
		Vector2i(1, 8): ".", Vector2i(2, 8): ".", Vector2i(0, 7): ".", Vector2i(0, 6): ".", Vector2i(1, 7): ".",
		Vector2i(7, 8): ".", Vector2i(6, 8): ".", Vector2i(8, 7): ".", Vector2i(8, 6): ".", Vector2i(7, 7): "."})
	assert_false(BB.has_match(board), "precondition: the set-up board has no match")
	var events: Array[BoardEvent] = MatchResolver.tap(board, Vector2i(4, 4))
	var fires: Array = EV.of_type(events, "orb_fire")
	assert_eq(fires.size(), 1)
	if fires.size() == 1:
		assert_eq(fires[0].color, "Y", "Y wins: the red Firecrackers do not count towards R")
	assert_eq(EV.count(events, "blast"), 0, "the Firecrackers do not fire")
	assert_eq(BB.find_kind(board, "firecracker").size(), 2, "both Firecrackers stay on the board")


func _covered_r_board(uncovered: Dictionary, covered_color: String, covered_x: Array) -> BoardModel:
	# Rows 7-8 are fixed fillers (except the covered pieces on row 8), so no cascade can match a covered piece.
	var reserved: Dictionary = {Vector2i(4, 4): "O"}
	for x in range(9):
		reserved[Vector2i(x, 7)] = "."
		reserved[Vector2i(x, 8)] = "."
	for x in covered_x:
		reserved[Vector2i(int(x), 8)] = covered_color
	var board: BoardModel = BB.with_counts(uncovered, reserved)
	board.moves = 10
	for x in covered_x:
		board.set_overlay(int(x), 8, "OB03", 1)
	return board


func test_ir19_covered_pieces_are_neither_counted_nor_cleared() -> void:
	# OQ-42 B. Uncovered: Y 15 beats R 14; 3 more R are covered (R would win at 17 if they counted).
	var board: BoardModel = _covered_r_board({"R": 14, "Y": 15, "B": 12, "G": 12}, "R", [0, 4, 8])
	var events: Array[BoardEvent] = MatchResolver.tap(board, Vector2i(4, 4))
	var fires: Array = EV.of_type(events, "orb_fire")
	assert_eq(fires.size(), 1)
	if fires.size() == 1:
		assert_eq(fires[0].color, "Y", "only the 14 uncovered R count, so Y wins")
	assert_eq(board.moves, 9)
	for x in [0, 4, 8]:
		assert_eq(board.get_color(x, 8), "R", "the covered R at (%d,8) stays" % x)
		assert_eq(board.overlay_hp(x, 8), 1, "its moss is still hp 1")


# ---------------------------------------------------------------- IR-20

func test_ir20_crane_goes_for_the_unfreed_fragment_first() -> void:
	var board: BoardModel = BB.blank()
	BB.put(board, "GC", [[4, 4]])
	board.add_content("OB02", 1, 1, 1)
	board.add_content("OB07", 7, 7, 3, 1, 1, true)
	board.goals = ["OB02", "fragment"]
	var events: Array[BoardEvent] = MatchResolver.tap(board, Vector2i(4, 4))
	var targets: Array = EV.of_type(events, "crane_target")
	assert_eq(targets.size(), 1)
	if targets.size() == 1:
		assert_eq(targets[0].cell, Vector2i(7, 7), "the cocoon, not the bramble with fewer hits")


func test_ir20_crane_events_come_in_order_target_takeoff_landing() -> void:
	var board: BoardModel = BB.blank()
	BB.put(board, "GC", [[4, 4]])
	board.add_content("OB02", 6, 2, 2)
	board.goals = ["OB02"]
	var events: Array[BoardEvent] = MatchResolver.tap(board, Vector2i(4, 4))
	var i_target: int = EV.index_of(events, "crane_target")
	var i_off: int = EV.index_of(events, "crane_takeoff")
	var i_land: int = EV.index_of(events, "crane_landing")
	assert_true(i_target >= 0 and i_off >= 0 and i_land >= 0, "all three events exist")
	assert_true(i_target < i_off and i_off < i_land, "order: target, take-off, landing")
	if i_target < 0 or i_off < 0 or i_land < 0:
		return
	assert_eq(events[i_off].cell, Vector2i(4, 4), "take-off from the Crane's cell")
	assert_eq(events[i_target].cell, events[i_land].cell, "lands on the target")


# ---------------------------------------------------------------- IR-21

func test_ir21_firecracker_next_to_pieces_of_the_colour_that_made_it_never_goes_off_by_a_match() -> void:
	# Replaces (5 Dec 2026, OQ-131) "a red Firecracker in an R 3-match fires". R at (1,4),(2,4); Firecracker at (3,4).
	var board: BoardModel = BB.blank()
	board.palette = BB.spread_palette()
	BB.put(board, "R", [[1, 4], [2, 4]])
	BB.put(board, "RF", [[3, 4]])
	var events: Array[BoardEvent] = MatchResolver.settle(board)
	assert_eq(EV.count(events, "match"), 0, "no match")
	assert_eq(EV.count(events, "blast"), 0, "no blast event")
	assert_eq(board.get_kind(3, 4), "firecracker", "the Firecracker stays")


func test_ir21_swapped_special_sets_off_a_special_the_swaps_match_made() -> void:
	# Replaces (5 Dec 2026, OQ-131) "match makes a rocket that the (matched) firecracker then sets off".
	# R at (1,4),(2,4),(4,4); Firecracker at (3,4); R at (3,5). Swap (3,5)->(3,4).
	var board: BoardModel = BB.blank()
	board.palette = BB.spread_palette()
	board.moves = 10
	BB.put(board, "R", [[1, 4], [2, 4], [4, 4], [3, 5]])
	BB.put(board, "YF", [[3, 4]])
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(3, 5), Vector2i(3, 4))
	assert_eq(board.moves, 9)
	var i_clear: int = EV.index_of_clear(events, "match")
	var i_made: int = EV.index_of(events, "special_created")
	assert_true(i_clear >= 0 and i_made > i_clear, "match clear, then the Rocket is created")
	if i_made >= 0:
		assert_eq(events[i_made].kind, "rocket_row")
		assert_eq(events[i_made].cell, Vector2i(3, 4), "on the target cell (IR-40)")
		assert_eq(events[i_made].color, "", "no colour (IR-50)")
	assert_eq(EV.cells_of(events, "blast"), [Vector2i(3, 5), Vector2i(3, 5)], "the swapped Firecracker fires centred on its cell after the swap")
	assert_eq(EV.cells_of(events, "rocket_fire"), [Vector2i(3, 5)], "the Rocket fell into (3,5) and is set off there")
	var seen: Array[String] = []
	for e in events:
		if ["special_created", "fall", "refill", "blast", "rocket_fire"].has(e.type):
			seen.append(e.type)
	assert_eq(seen, ["special_created", "fall", "refill", "blast", "fall", "refill", "blast", "fall", "refill", "rocket_fire", "fall", "refill"],
		"match clear, Rocket created, fall, refill, blast 1, fall, refill, blast 2, fall, refill, Rocket fire, fall, refill")
	var rocket: Array = EV.of_type(events, "rocket_fire")
	if rocket.size() == 1:
		assert_true(EV.same_set(EV.to_set(rocket[0].cells), EV.to_set(EV.row_cells(5))), "along row 5")


# ---------------------------------------------------------------- IR-41

func test_ir41_rocket_sets_off_another_rocket_after_it_finishes_and_falls() -> void:
	var board: BoardModel = BB.blank()
	BB.put(board, "R-", [[1, 4]])
	BB.put(board, "R|", [[6, 4]])
	var events: Array[BoardEvent] = MatchResolver.tap(board, Vector2i(1, 4))
	var fires: Array = EV.of_type(events, "rocket_fire")
	assert_eq(fires.size(), 2)
	if fires.size() < 2:
		return
	assert_true(EV.same_set(EV.to_set(fires[0].cells), EV.to_set(EV.row_cells(4))), "row 4 first")
	assert_true(EV.same_set(EV.to_set(fires[1].cells), EV.to_set(EV.col_cells(6))), "then column 6")
	assert_eq(fires[1].cell, Vector2i(6, 4), "the set-off Rocket fires from the cell where it was hit")
	var i1: int = EV.index_of(events, "rocket_fire", 0)
	var i2: int = EV.index_of(events, "rocket_fire", 1)
	var fall_between: bool = false
	var clear_between: bool = false
	for i in range(i1 + 1, i2):
		if events[i].type == "fall":
			fall_between = true
		if events[i].type == "clear":
			clear_between = true
	assert_true(clear_between, "the first rocket's clear comes before the second fires")
	assert_true(fall_between, "pieces fall before the set-off Rocket fires")


func test_ir41_set_off_rocket_hits_obstacles_in_its_line() -> void:
	var board: BoardModel = BB.blank()
	BB.put(board, "R-", [[1, 4]])
	BB.put(board, "R|", [[6, 4]])
	board.add_content("OB02", 6, 7, 2)
	MatchResolver.tap(board, Vector2i(1, 4))
	assert_eq(board.content_hp(6, 7), 1)


func test_ir41_rocket_sets_off_a_crane_that_flies_from_the_hit_cell() -> void:
	var board: BoardModel = BB.blank()
	BB.put(board, "R|", [[4, 0]])
	BB.put(board, "GC", [[4, 6]])
	var events: Array[BoardEvent] = MatchResolver.tap(board, Vector2i(4, 0))
	var i_fire: int = EV.index_of(events, "rocket_fire")
	var i_off: int = EV.index_of(events, "crane_takeoff")
	assert_true(i_fire >= 0 and i_off > i_fire, "the Crane fires after the Rocket")
	assert_eq(EV.cells_of(events, "crane_takeoff"), [Vector2i(4, 6)], "take-off from (4,6)")


func test_ir41_two_firecrackers_in_a_column_fire_lowest_first() -> void:
	var board: BoardModel = BB.blank()
	BB.put(board, "R|", [[4, 0]])
	BB.put(board, "RF", [[4, 2], [4, 6]])
	var events: Array[BoardEvent] = MatchResolver.tap(board, Vector2i(4, 0))
	assert_eq(EV.cells_of(events, "blast"), [Vector2i(4, 6), Vector2i(4, 6), Vector2i(4, 2), Vector2i(4, 2)],
		"(4,6) fires both blasts, then (4,2)")


func test_ir41_oq115_deferred_firecracker_is_ordered_by_position_not_arrival_time() -> void:
	# Rewritten 5 Dec 2026 for OQ-131. Firecracker A at (4,4). Its blast 1 lifts the column Rocket R1 at (5,3) (on
	# the list first). Firecracker B falls to (3,5) and is set off by A's blast 2 (arrives second; never matched).
	# B is lower (row 5) than R1 (row 3), so B fires first. Both fire after A's blast 2, each from the top level.
	var board: BoardModel = BB.blank()
	board.palette = BB.spread_palette()
	BB.put(board, "R", [[1, 5], [2, 5]])
	BB.put(board, "Y", [[3, 5]])
	BB.put(board, "RF", [[3, 2], [4, 4]])
	BB.put(board, "R|", [[5, 3]])
	var events: Array[BoardEvent] = MatchResolver.tap(board, Vector2i(4, 4))
	assert_eq(EV.cells_of(events, "blast"), [Vector2i(4, 4), Vector2i(4, 4), Vector2i(3, 5), Vector2i(3, 5)],
		"A's two blasts, then B's two blasts")
	var i_a2: int = EV.index_of(events, "blast", 1)
	var i_b1: int = EV.index_of(events, "blast", 2)
	var i_b2: int = EV.index_of(events, "blast", 3)
	var i_r1: int = EV.index_of(events, "rocket_fire", 0)
	assert_eq(EV.count(events, "rocket_fire"), 1, "R1 fires once")
	assert_eq(EV.cells_of(events, "rocket_fire"), [Vector2i(5, 3)], "R1 fires from the cell where it was hit")
	assert_eq(EV.count(events, "match"), 0, "IR-50: B is set off, never matched")
	assert_true(i_b1 > i_a2, "B fires only after A's blast 2")
	assert_true(i_r1 > i_b2, "R1 (higher on the board) fires after both of B's blasts, though it was queued first")
	assert_gt(EV.count_between(events, "fall", i_b2, i_r1), 0, "a fall before R1 fires")
	assert_gt(EV.count_between(events, "refill", i_b2, i_r1), 0, "a refill before R1 fires")


func test_ir41_two_rockets_in_a_row_fire_leftmost_first() -> void:
	var board: BoardModel = BB.blank()
	BB.put(board, "R-", [[0, 4]])
	BB.put(board, "R|", [[6, 4], [2, 4]])
	var events: Array[BoardEvent] = MatchResolver.tap(board, Vector2i(0, 4))
	assert_eq(EV.cells_of(events, "rocket_fire"), [Vector2i(0, 4), Vector2i(2, 4), Vector2i(6, 4)])


## Set-off Jade Orb boards (IR-41, changed 3 Dec 2026). Every cell of the special's line that is not
## listed holds a unique filler, so the line clears no coloured piece and the counts are exactly `counts`.
## The palette is the 12 spread colours, so a refill never adds an R/Y/B/G piece. Seeds 1..200 are tried
## until the start board has no match; with `calm` also until the whole resolve has no cascade match.
## Returns {"board", "events", "seed"} or {} (test failed).
func _setoff_run(counts: Dictionary, reserved: Dictionary, tap_cell: Vector2i, setup: Callable, calm: bool) -> Dictionary:
	for seed_value in range(1, 201):
		var board: BoardModel = BB.with_counts(counts, reserved, 9, 9, seed_value)
		board.palette = BB.spread_palette()
		board.moves = 10
		if BB.has_match(board):
			continue
		if setup.is_valid():
			setup.call(board)
		var events: Array[BoardEvent] = MatchResolver.tap(board, tap_cell)
		if calm and EV.count(events, "match") > 0:
			continue
		return {"board": board, "events": events, "seed": seed_value}
	fail_test("no usable seed in 1..200 for this set-off Orb board")
	return {}


## Row 4 for a row Rocket at (0,4) and an Orb at (5,4): fillers everywhere else unless `row_extra` says so.
func _row4_reserved(row_extra: Dictionary = {}, outside: Dictionary = {}) -> Dictionary:
	var reserved: Dictionary = {}
	for x in range(9):
		reserved[Vector2i(x, 4)] = "."
	reserved[Vector2i(0, 4)] = "R-"
	reserved[Vector2i(5, 4)] = "O"
	# The cell above the Orb holds a filler too: whatever sits there falls into the Orb's own cell, which the
	# rule leaves out of the count and the clear. Tests that want a coloured piece there pass it in `outside`.
	reserved[Vector2i(5, 3)] = "."
	for k in row_extra:
		reserved[k] = row_extra[k]
	for k in outside:
		reserved[k] = outside[k]
	return reserved


func _orb_fires(events: Array[BoardEvent]) -> Array:
	return EV.of_type(events, "orb_fire")


func test_IR41_a_rocket_sets_off_a_jade_orb_which_fires_after_the_fall_and_refill() -> void:
	var counts: Dictionary = {"R": 20, "Y": 18, "B": 17, "G": 16}
	var run: Dictionary = _setoff_run(counts, _row4_reserved(), Vector2i(0, 4), Callable(), true)
	if run.is_empty():
		return
	var board: BoardModel = run["board"]
	var events: Array[BoardEvent] = run["events"]
	var fires: Array = _orb_fires(events)
	assert_eq(fires.size(), 1, "the set-off Orb fires (IR-41)")
	if fires.size() != 1:
		return
	assert_eq(fires[0].color, "R", "20 R lead 18 Y, 17 B, 16 G")
	assert_eq(fires[0].cells.size(), 20, "all 20 R are cleared")
	var i_rocket: int = EV.index_of(events, "rocket_fire")
	var i_fall: int = EV.index_after(events, "fall", i_rocket)
	var i_refill: int = EV.index_after(events, "refill", i_fall)
	var i_orb: int = EV.index_of(events, "orb_fire")
	assert_true(i_rocket >= 0 and i_fall > i_rocket and i_refill > i_fall and i_orb > i_refill,
		"Rocket fire, fall, refill, then the Orb fires")
	var i_fall2: int = EV.index_after(events, "fall", i_orb)
	assert_true(i_fall2 > i_orb and EV.index_after(events, "refill", i_fall2) > i_fall2, "then the usual fall and refill")
	assert_eq(BB.find_color(board, "R").size(), 0, "no red left")
	assert_eq(BB.find_color(board, "Y").size(), 18, "Y stays")
	assert_eq(BB.find_color(board, "B").size(), 17, "B stays")
	assert_eq(BB.find_color(board, "G").size(), 16, "G stays")
	assert_eq(BB.find_kind(board, "orb").size(), 0, "the Orb is gone")
	assert_eq(board.moves, 9, "the tap only (IR-62)")


func test_IR41_set_off_orb_leaves_its_own_cell_out_of_the_count_and_the_clear() -> void:
	# 17 R, 18 Y, 16 B, 16 G elsewhere; the R at (5,3) falls into the Orb's cell (5,4) when row 4 clears.
	# Counted, it would make R 18 and win the tie (IR-47); left out, Y wins with 18.
	var counts: Dictionary = {"R": 17, "Y": 18, "B": 16, "G": 16}
	var run: Dictionary = _setoff_run(counts, _row4_reserved({}, {Vector2i(5, 3): "R"}), Vector2i(0, 4), Callable(), true)
	if run.is_empty():
		return
	var board: BoardModel = run["board"]
	var events: Array[BoardEvent] = run["events"]
	var fires: Array = _orb_fires(events)
	assert_eq(fires.size(), 1)
	if fires.size() != 1:
		return
	assert_eq(fires[0].color, "Y", "the piece in the Orb's own cell is not counted (OQ-113 A)")
	assert_eq(fires[0].cells.size(), 18)
	assert_false(fires[0].cells.has(Vector2i(5, 4)), "and is not cleared")
	assert_eq(board.get_color(5, 4), "R", "the R that fell into (5,4) is still there")
	assert_eq(BB.find_color(board, "R").size(), 18, "all 18 R stay")
	assert_eq(BB.find_color(board, "Y").size(), 0, "all Y cleared")


func test_IR41_set_off_orb_counts_the_colours_after_the_fall_not_before() -> void:
	# Before the tap R leads 20 to 19. The row Rocket clears 3 R in row 4 and no Y, so after the clear
	# and refill it is 17 R, 19 Y: the Orb must clear yellow.
	var counts: Dictionary = {"R": 17, "Y": 19, "B": 15, "G": 14}
	var row_extra: Dictionary = {Vector2i(1, 4): "R", Vector2i(3, 4): "R", Vector2i(7, 4): "R"}
	var run: Dictionary = _setoff_run(counts, _row4_reserved(row_extra), Vector2i(0, 4), Callable(), true)
	if run.is_empty():
		return
	var board: BoardModel = run["board"]
	var fires: Array = _orb_fires(run["events"])
	assert_eq(fires.size(), 1)
	if fires.size() != 1:
		return
	assert_eq(fires[0].color, "Y", "counted on the refilled board: 19 Y beat 17 R")
	assert_eq(fires[0].cells.size(), 19)
	assert_eq(BB.find_color(board, "R").size(), 17, "the R stay")


func test_IR41_two_set_off_orbs_in_one_chain_fire_lowest_first_each_counting_the_board_as_it_stands() -> void:
	var counts: Dictionary = {"R": 20, "Y": 18, "B": 17, "G": 16}
	var reserved: Dictionary = {}
	for y in range(9):
		reserved[Vector2i(4, y)] = "."
	reserved[Vector2i(4, 0)] = "R|"
	reserved[Vector2i(4, 2)] = "O"
	reserved[Vector2i(4, 6)] = "O"
	var run: Dictionary = _setoff_run(counts, reserved, Vector2i(4, 0), Callable(), false)
	if run.is_empty():
		return
	var events: Array[BoardEvent] = run["events"]
	var fires: Array = _orb_fires(events)
	assert_eq(fires.size(), 2, "both set-off Orbs fire")
	if fires.size() != 2:
		return
	assert_eq(fires[0].cell, Vector2i(4, 6), "the lower Orb goes first")
	assert_eq(fires[0].color, "R")
	assert_eq(fires[0].cells.size(), 20)
	assert_eq(fires[1].cell, Vector2i(4, 2))
	assert_eq(fires[1].color, "Y", "counted on the board as it now stands: R is gone, Y leads with 18")
	assert_eq(fires[1].cells.size(), 18)
	var i0: int = EV.index_of(events, "orb_fire", 0)
	var i1: int = EV.index_of(events, "orb_fire", 1)
	assert_true(EV.index_after(events, "fall", i0) > i0 and EV.index_after(events, "refill", i0) > i0, "fall and refill after the first Orb")
	assert_true(EV.index_after(events, "refill", i0) < i1, "and before the second")
	var i_match: int = EV.index_of(events, "match")
	if i_match >= 0:
		assert_gt(i_match, i1, "cascade matches only after both Orbs have fired")
	assert_eq(run["board"].moves, 9, "the tap only (IR-62)")


func test_IR41_set_off_orb_under_moss_fires_and_the_moss_takes_only_the_rockets_hit() -> void:
	var counts: Dictionary = {"R": 20, "Y": 18, "B": 17, "G": 16}
	var setup: Callable = func(b: BoardModel) -> void:
		b.set_overlay(5, 4, "OB03", 1)
	var run: Dictionary = _setoff_run(counts, _row4_reserved(), Vector2i(0, 4), setup, true)
	if run.is_empty():
		return
	var board: BoardModel = run["board"]
	var fires: Array = _orb_fires(run["events"])
	assert_eq(board.overlay_hp(5, 4), 0, "the moss is removed by the Rocket's blast")
	assert_eq(fires.size(), 1, "the covered Orb is still set off and fires")
	if fires.size() != 1:
		return
	assert_eq(fires[0].color, "R")
	assert_eq(fires[0].cells.size(), 20)
	assert_false(fires[0].cells.has(Vector2i(5, 4)), "its own cell is left out of the clear")
	assert_eq(BB.find_kind(board, "orb").size(), 0, "the Orb is gone")


func test_ir41_firecracker_lifts_a_rocket_which_fires_once_after_blast_two() -> void:
	var board: BoardModel = BB.blank()
	BB.put(board, "RF", [[4, 4]])
	BB.put(board, "R-", [[5, 5]])
	var events: Array[BoardEvent] = MatchResolver.tap(board, Vector2i(4, 4))
	var fires: Array = EV.of_type(events, "rocket_fire")
	assert_eq(fires.size(), 1, "fires exactly once")
	if fires.size() != 1:
		return
	assert_eq(fires[0].cell, Vector2i(5, 5))
	assert_true(EV.same_set(EV.to_set(fires[0].cells), EV.to_set(EV.row_cells(5))), "along row 5")
	assert_true(EV.index_of(events, "rocket_fire") > EV.index_of(events, "blast", 1), "after blast 2")


func test_ir41_fall_and_refill_before_each_set_off_special_but_cascades_only_after_the_last() -> void:
	# OQ-44 A. G at (1,3),(1,5),(1,6); row 4 is cleared, so the G from (1,3) lands on (1,4) and
	# lines up with (1,5),(1,6). That match must wait until the column Rocket has fired.
	var board: BoardModel = BB.blank()
	BB.put(board, "G", [[1, 3], [1, 5], [1, 6]])
	BB.put(board, "R-", [[0, 4]])
	BB.put(board, "R|", [[6, 4]])
	var events: Array[BoardEvent] = MatchResolver.tap(board, Vector2i(0, 4))
	var i_fire1: int = EV.index_of(events, "rocket_fire", 0)
	var i_fall1: int = EV.index_after(events, "fall", i_fire1)
	var i_refill1: int = EV.index_after(events, "refill", i_fall1)
	var i_fire2: int = EV.index_of(events, "rocket_fire", 1)
	# The column Rocket clears its whole column, so nothing can fall: only a refill follows it.
	var i_refill2: int = EV.index_after(events, "refill", i_fire2)
	var i_match: int = EV.index_of(events, "match", 0)
	assert_true(i_fire1 >= 0 and i_fall1 > i_fire1 and i_refill1 > i_fall1 and i_fire2 > i_refill1, "row Rocket, fall, refill, then column Rocket")
	assert_true(i_refill2 > i_fire2, "column Rocket, then refill (no fall: the whole column is empty)")
	assert_true(i_match > i_refill2, "the G match comes only after the column Rocket and its refill")
	if i_match >= 0:
		var m: Dictionary = EV.to_set(events[i_match].cells)
		for c in [Vector2i(1, 4), Vector2i(1, 5), Vector2i(1, 6)]:
			assert_true(m.has(c), "match includes %s" % c)
	if i_fall1 >= 0:
		var moved_to_14: bool = false
		for m2 in events[i_fall1].data.get("moves", []):
			if m2["from"] == Vector2i(1, 3) and m2["to"] == Vector2i(1, 4):
				moved_to_14 = true
		assert_true(moved_to_14, "the first fall moves G from (1,3) to (1,4)")


func test_ir41_chain_inside_a_chain_joins_one_shared_waiting_list() -> void:
	# OQ-47 A. A and C are lifted by the row 4 Rocket; after the fall A fires and sets off B;
	# C (row 4) is lower than B (row 2), so C fires before B.
	var board: BoardModel = BB.blank()
	BB.put(board, "R-", [[0, 4]])
	BB.put(board, "R|", [[2, 4], [6, 4]])
	BB.put(board, "R-", [[2, 1]])
	var events: Array[BoardEvent] = MatchResolver.tap(board, Vector2i(0, 4))
	var fires: Array = EV.of_type(events, "rocket_fire")
	assert_eq(fires.size(), 4)
	if fires.size() != 4:
		return
	assert_eq(fires[0].cell, Vector2i(0, 4))
	assert_eq(fires[1].cell, Vector2i(2, 4), "A fires first (left-most of the two lifted)")
	assert_eq(fires[1].kind, "rocket_col")
	assert_eq(fires[2].cell, Vector2i(6, 4), "C before B, although B was set off later")
	assert_eq(fires[2].kind, "rocket_col")
	assert_eq(fires[3].cell, Vector2i(2, 2), "B fires from where it was hit, (2,2), after falling from (2,1)")
	assert_eq(fires[3].kind, "rocket_row")
	assert_true(EV.same_set(EV.to_set(fires[3].cells), EV.to_set(EV.row_cells(2))), "along row 2")


# ---------------------------------------------------------------- IR-47

func _tap_orb_colour(counts: Dictionary, extra: Dictionary = {}) -> String:
	var board: BoardModel = _orb_board(counts, extra)
	var events: Array[BoardEvent] = MatchResolver.tap(board, Vector2i(4, 4))
	var fires: Array = EV.of_type(events, "orb_fire")
	if fires.size() != 1:
		return "<no orb_fire event>"
	return fires[0].color


func test_ir47_red_yellow_tie_goes_to_red() -> void:
	assert_eq(_tap_orb_colour({"R": 18, "Y": 18, "B": 17, "G": 16}), "R")


func test_ir47_yellow_blue_tie_goes_to_yellow() -> void:
	assert_eq(_tap_orb_colour({"R": 10, "Y": 19, "B": 19, "G": 10}), "Y")


func test_ir47_blue_green_tie_goes_to_blue() -> void:
	assert_eq(_tap_orb_colour({"R": 12, "Y": 12, "B": 20, "G": 20}), "B")


func test_ir47_a_yellow_rocket_is_not_counted() -> void:
	assert_eq(_tap_orb_colour({"R": 18, "Y": 18, "B": 17, "G": 16}, {Vector2i(0, 8): "Y-"}), "R")


func test_ir47_covered_pieces_do_not_count_towards_a_tie_or_a_win() -> void:
	# OQ-42 B. Uncovered R 10, Y 10, B 9, G 8; 2 more Y are covered (Y would win at 12 if they counted).
	var board: BoardModel = _covered_r_board({"R": 10, "Y": 10, "B": 9, "G": 8}, "Y", [0, 8])
	var events: Array[BoardEvent] = MatchResolver.tap(board, Vector2i(4, 4))
	var fires: Array = EV.of_type(events, "orb_fire")
	assert_eq(fires.size(), 1)
	if fires.size() == 1:
		assert_eq(fires[0].color, "R", "R and Y tie on uncovered pieces, so R")


# ---------------------------------------------------------------- IR-48

func test_ir48_crane_hits_its_target_and_clears_its_start_cell() -> void:
	var board: BoardModel = BB.blank()
	BB.put(board, "GC", [[1, 7]])
	board.add_content("OB02", 6, 2, 2)
	board.goals = ["OB02"]
	var events: Array[BoardEvent] = MatchResolver.tap(board, Vector2i(1, 7))
	assert_eq(board.content_hp(6, 2), 1)
	assert_true(EV.cleared(events).has(Vector2i(1, 7)), "take-off clears the start cell")
	assert_eq(BB.find_kind(board, "crane").size(), 0, "the Crane is used up")


func test_ir48_crane_collects_a_drop_item() -> void:
	var board: BoardModel = BB.blank()
	BB.put(board, "GC", [[1, 7]])
	BB.put(board, "H", [[5, 3]])
	board.goals = ["OB11"]
	MatchResolver.tap(board, Vector2i(1, 7))
	assert_eq(board.collected_count("OB11"), 1, "collected, not destroyed")


func test_ir48_crane_freeing_a_cocoon_collects_the_fragment() -> void:
	var board: BoardModel = BB.blank()
	BB.put(board, "GC", [[1, 7]])
	board.add_content("OB07", 4, 1, 1, 1, 1, true)
	board.goals = ["fragment"]
	MatchResolver.tap(board, Vector2i(1, 7))
	assert_eq(board.content_hp(4, 1), 0)
	assert_eq(board.collected_count("fragment"), 1)


func test_ir48_takeoff_clears_goo_hp1_under_the_crane() -> void:
	var board: BoardModel = BB.blank()
	BB.put(board, "GC", [[1, 7]])
	board.set_underlay(1, 7, "OB10", 1)
	board.add_content("OB02", 6, 2, 2)
	board.goals = ["OB02"]
	MatchResolver.tap(board, Vector2i(1, 7))
	assert_eq(board.underlay_hp(1, 7), 0, "take-off hits the goo under the Crane")
	assert_eq(board.content_hp(6, 2), 1, "and the bramble is hit by the landing")


func test_ir48_takeoff_takes_one_layer_off_goo_hp2() -> void:
	var board: BoardModel = BB.blank()
	BB.put(board, "GC", [[1, 7]])
	board.set_underlay(1, 7, "OB10", 2)
	board.add_content("OB02", 6, 2, 2)
	board.goals = ["OB02"]
	MatchResolver.tap(board, Vector2i(1, 7))
	assert_eq(board.underlay_hp(1, 7), 1)


func test_ir48_landing_on_an_uncovered_dew_target_clears_the_piece_and_gives_dew() -> void:
	# OQ-49 B: the landing is a special covering the cell, so the piece there is cleared (IR-09).
	# Dew level (OQ-66): every playable cell is a target; (6,2), holding B, is the only one without dew.
	var board: BoardModel = BB.blank()
	BB.put(board, "GC", [[1, 7]])
	BB.put(board, "B", [[6, 2]])
	assert_eq(BB.dew_level(board, [Vector2i(6, 2)]), 80, "80 of 81 cells have dew")
	board.goals = ["OB04"]
	var events: Array[BoardEvent] = MatchResolver.tap(board, Vector2i(1, 7))
	assert_eq(EV.cells_of(events, "crane_landing"), [Vector2i(6, 2)])
	assert_true(EV.cleared(events).has(Vector2i(6, 2)), "the B on the target cell is cleared")
	assert_true(BB.has_dew(board, 6, 2), "the target cell now has dew")
	assert_eq(board.get_color(6, 2), BB.filler_color(6, 1), "after the board settles (6,2) holds the piece that was at (6,1)")


func test_ir48_set_off_crane_takeoff_clears_the_piece_that_fell_into_its_cell() -> void:
	var board: BoardModel = BB.blank()
	BB.put(board, "R|", [[4, 0]])
	BB.put(board, "GC", [[4, 6]])
	board.set_underlay(4, 6, "OB10", 2)
	board.add_content("OB02", 6, 2, 2)
	board.goals = ["OB02"]
	var events: Array[BoardEvent] = MatchResolver.tap(board, Vector2i(4, 0))
	var i_off: int = EV.index_of(events, "crane_takeoff")
	assert_true(i_off >= 0, "the set-off Crane takes off")
	if i_off < 0:
		return
	assert_eq(EV.cells_of(events, "crane_takeoff"), [Vector2i(4, 6)], "take-off from (4,6)")
	# The column Rocket hit goo once (hp 2 -> 1); the Crane is lifted and a piece falls into (4,6).
	var cleared_after: bool = false
	for i in range(i_off + 1, events.size()):
		if events[i].type == "clear" and events[i].cells.has(Vector2i(4, 6)):
			cleared_after = true
	assert_true(cleared_after, "take-off clears the piece that fell into (4,6)")
	assert_eq(board.underlay_hp(4, 6), 0, "take-off gives the goo its second hit (removed)")
	assert_eq(board.content_hp(6, 2), 1, "then the Crane lands on its target")


func test_ir48_crane_lifted_by_a_swap_match_takes_off_from_its_cell_and_clears_the_piece_that_fell_in() -> void:
	# Rewritten 5 Dec 2026 for OQ-131. G at (2,4),(4,4); Crane at (3,4); G at (3,5). Swap (3,5)->(3,4): G now at
	# (3,4), the Crane at (3,5); G 3-match (2,4),(3,4),(4,4); the swapped Crane is lifted from (3,5) (IR-39).
	var board: BoardModel = BB.blank()
	board.palette = BB.spread_palette()
	board.moves = 10
	BB.put(board, "G", [[2, 4], [4, 4], [3, 5]])
	BB.put(board, "GC", [[3, 4]])
	board.add_content("OB02", 6, 2, 2)
	board.goals = ["OB02"]
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(3, 5), Vector2i(3, 4))
	assert_eq(board.moves, 9)
	var i_clear: int = EV.index_of_clear(events, "match")
	var i_fall: int = EV.index_after(events, "fall", i_clear)
	var i_refill: int = EV.index_after(events, "refill", i_fall)
	var i_off: int = EV.index_of(events, "crane_takeoff")
	assert_true(i_clear >= 0 and i_fall > i_clear and i_refill > i_fall and i_off > i_refill, "match clear, fall, refill, then the Crane takes off")
	if i_clear >= 0:
		assert_false(EV.to_set(events[i_clear].cells).has(Vector2i(3, 5)), "the lifted Crane is not one of the match's cleared pieces")
	if i_fall >= 0:
		assert_eq(EV.fall_map(events[i_fall]).get(Vector2i(3, 5)), Vector2i(3, 3), "the piece P from (3,3) falls into (3,5): (3,4) and (3,5) are both empty")
	if i_off >= 0:
		assert_eq(events[i_off].cell, Vector2i(3, 5), "take-off from (3,5)")
		var i_off_clear: int = EV.index_after(events, "clear", i_off)
		assert_true(i_off_clear > i_off and events[i_off_clear].cells.has(Vector2i(3, 5)), "P is cleared by the take-off")
	assert_eq(board.content_hp(6, 2), 1, "the Crane then hits its target")


func test_ir48_landing_on_a_shrine_counts_as_one_piece_and_takes_no_hp() -> void:
	# OQ-55 A (c). Only goal: lantern shrine 2x2, hp 2, still needing 3 R.
	var board: BoardModel = BB.blank()
	board.palette = BB.spread_palette()
	BB.put(board, "GC", [[0, 7]])
	BB.add_shrine(board, 3, 3, {"R": 3}, 2, 2, 2)
	board.goals = ["OB05"]
	var events: Array[BoardEvent] = MatchResolver.tap(board, Vector2i(0, 7))
	var landing: Array = EV.cells_of(events, "crane_landing")
	assert_eq(landing.size(), 1)
	if landing.size() == 1:
		var c: Vector2i = landing[0]
		assert_true(c.x >= 3 and c.x <= 4 and c.y >= 3 and c.y <= 4, "lands on a shrine cell, got %s" % c)
	assert_eq(BB.shrine_need(board, 3, 3, "R"), 2, "the shrine needs 2 R")
	assert_eq(board.content_hp(3, 3), 2, "hp still 2")


# ---------------------------------------------------------------- IR-49

func _crane_target(board: BoardModel) -> Vector2i:
	var events: Array[BoardEvent] = MatchResolver.tap(board, Vector2i(4, 4))
	var targets: Array = EV.of_type(events, "crane_target")
	if targets.size() != 1:
		return Vector2i(-99, -99)
	return targets[0].cell


func test_ir49_fewest_hits_left_goal_wins() -> void:
	var board: BoardModel = BB.blank()
	BB.put(board, "GC", [[4, 4]])
	board.add_content("OB02", 1, 1, 3)
	board.add_content("OB02", 7, 7, 3)
	board.add_content("OB07", 6, 2, 1)
	board.goals = ["OB02", "OB07"]
	assert_eq(_crane_target(board), Vector2i(6, 2))


func test_ir49_tie_goes_to_the_leftmost_cell() -> void:
	var board: BoardModel = BB.blank()
	BB.put(board, "GC", [[4, 4]])
	board.add_content("OB07", 2, 4, 1)
	board.add_content("OB07", 6, 4, 1)
	board.goals = ["OB07"]
	assert_eq(_crane_target(board), Vector2i(2, 4))


func test_ir49_tie_goes_to_the_topmost_cell() -> void:
	var board: BoardModel = BB.blank()
	BB.put(board, "GC", [[4, 4]])
	board.add_content("OB07", 4, 1, 1)
	board.add_content("OB07", 4, 7, 1)
	board.goals = ["OB07"]
	assert_eq(_crane_target(board), Vector2i(4, 1))


func test_ir49_closest_cell_beats_reading_order() -> void:
	var board: BoardModel = BB.blank()
	BB.put(board, "GC", [[4, 4]])
	board.add_content("OB07", 5, 4, 1)
	board.add_content("OB07", 1, 4, 1)
	board.goals = ["OB07"]
	assert_eq(_crane_target(board), Vector2i(5, 4))


func test_ir49_distance_is_straight_line_not_steps() -> void:
	var board: BoardModel = BB.blank()
	BB.put(board, "GC", [[4, 4]])
	board.add_content("OB07", 6, 6, 1)
	board.add_content("OB07", 4, 1, 1)
	board.goals = ["OB07"]
	assert_eq(_crane_target(board), Vector2i(6, 6), "(6,6) is 2.83 away, (4,1) is 3 away")


func test_ir49_no_goal_left_aims_at_the_nearest_obstacle() -> void:
	var board: BoardModel = BB.blank()
	BB.put(board, "GC", [[4, 4]])
	board.add_content("OB02", 4, 2, 1)
	board.add_content("OB02", 0, 8, 1)
	board.goals = ["OB07"]
	assert_eq(_crane_target(board), Vector2i(4, 2))


func test_ir49_no_obstacle_left_uses_the_seeded_random_piece() -> void:
	var first: Vector2i = Vector2i(-1, -1)
	var second: Vector2i = Vector2i(-2, -2)
	for run in range(2):
		var board: BoardModel = BB.blank(9, 9, 777)
		BB.put(board, "GC", [[4, 4]])
		var t: Vector2i = _crane_target(board)
		if run == 0:
			first = t
		else:
			second = t
	assert_eq(first, second, "same seed, same target")
	assert_true(first.x >= 0 and first.x < 9 and first.y >= 0 and first.y < 9, "target is on the board")


func test_ir49_no_goal_left_goo_counts_as_an_obstacle() -> void:
	var board: BoardModel = BB.blank()
	BB.put(board, "GC", [[4, 4]])
	board.set_underlay(4, 5, "OB10", 1)
	board.add_content("OB02", 4, 1, 1)
	board.goals = []
	assert_eq(_crane_target(board), Vector2i(4, 5), "goo is closer than the bramble")
	assert_eq(board.underlay_hp(4, 5), 0, "goo removed")
	assert_eq(board.content_hp(4, 1), 1, "bramble untouched")


func test_ir49_no_goal_left_moss_counts_as_an_obstacle() -> void:
	var board: BoardModel = BB.blank()
	BB.put(board, "GC", [[4, 4]])
	board.set_overlay(1, 1, "OB03", 1)
	board.goals = []
	assert_eq(_crane_target(board), Vector2i(1, 1))
	assert_eq(board.overlay_hp(1, 1), 0, "moss removed")


func test_ir49_no_goal_left_uncovered_dew_target_counts_as_an_obstacle() -> void:
	# Dew level, all goals complete: (4,6), holding a plain piece, is the only playable cell without dew.
	var board: BoardModel = BB.blank()
	BB.put(board, "GC", [[4, 4]])
	BB.dew_level(board, [Vector2i(4, 6)])
	board.add_content("OB02", 4, 1, 1)
	board.goals = []
	var events: Array[BoardEvent] = MatchResolver.tap(board, Vector2i(4, 4))
	var targets: Array = EV.of_type(events, "crane_target")
	assert_eq(targets.size(), 1)
	if targets.size() == 1:
		assert_eq(targets[0].cell, Vector2i(4, 6), "dew target at distance 2 beats the bramble at 3")
	assert_true(BB.has_dew(board, 4, 6), "the landing gives the cell dew")
	assert_true(EV.cleared(events).has(Vector2i(4, 6)), "OQ-49 B: the piece on the target cell is cleared")


func test_ir49_hatchling_goal_counts_items_still_to_collect() -> void:
	var board: BoardModel = BB.blank()
	BB.put(board, "GC", [[4, 4]])
	BB.put(board, "H", [[2, 2]])
	board.add_content("OB02", 6, 6, 2)
	board.goals = ["OB11", "OB02"]
	assert_eq(_crane_target(board), Vector2i(2, 2), "1 hatchling to collect < 2 bramble hits")
	assert_eq(board.collected_count("OB11"), 1, "hatchling collected")


func test_ir49_shrine_goal_counts_pieces_still_needed_and_takes_the_most_needed_colour() -> void:
	var board: BoardModel = BB.blank()
	BB.put(board, "GC", [[4, 4]])
	BB.add_shrine(board, 1, 1, {"R": 3, "B": 1}, 1, 1, 3)
	board.add_content("OB02", 6, 6, 5)
	board.goals = ["OB05", "OB02"]
	assert_eq(_crane_target(board), Vector2i(1, 1), "4 pieces needed < 5 bramble hits")
	assert_eq(BB.shrine_need(board, 1, 1, "R"), 2, "the landing counts as one red piece")
	assert_eq(BB.shrine_need(board, 1, 1, "B"), 1)
	assert_eq(board.content_hp(1, 1), 3, "hp still 3 (IR-55)")


func _tie_shrine_result(seed_value: int) -> String:
	var board: BoardModel = BB.blank(9, 9, seed_value)
	BB.put(board, "GC", [[4, 4]])
	BB.add_shrine(board, 1, 1, {"R": 2, "B": 2})
	board.goals = ["OB05"]
	MatchResolver.tap(board, Vector2i(4, 4))
	return "%d,%d,%d,%d" % [BB.shrine_need(board, 1, 1, "R"), BB.shrine_need(board, 1, 1, "B"),
		BB.shrine_need(board, 1, 1, "Y"), BB.shrine_need(board, 1, 1, "G")]


func test_ir49_shrine_colour_tie_takes_one_of_the_two_tied_colours() -> void:
	# OQ-43 B: the tie is broken by the level's seeded RNG (board.rng), so either outcome is legal.
	var r: String = _tie_shrine_result(1)
	assert_true(r == "1,2,0,0" or r == "2,1,0,0", "needs 1 R + 2 B or 2 R + 1 B, got %s" % r)


func test_ir49_shrine_colour_tie_is_repeatable_for_one_seed() -> void:
	assert_eq(_tie_shrine_result(42), _tie_shrine_result(42), "same seed, same result")


func test_ir49_shrine_colour_tie_is_not_a_fixed_order() -> void:
	# A fixed order (always red, or always blue) would give one outcome for every seed.
	var seen: Dictionary = {}
	for s in range(1, 25):
		seen[_tie_shrine_result(s)] = true
	assert_true(seen.has("1,2,0,0") and seen.has("2,1,0,0"), "across 24 seeds both colours get picked, got %s" % [seen.keys()])


func test_ir49_a_lit_removed_shrine_is_never_a_crane_target() -> void:
	# OQ-59 A (c): light the shrine with a real match, then the Crane must aim at the bramble only.
	var board: BoardModel = BB.blank()
	board.palette = BB.spread_palette()
	board.moves = 10
	BB.add_shrine(board, 3, 2, {"R": 3}, 2, 2, 3)
	BB.put(board, "R", [[3, 4], [4, 4], [5, 5]])
	BB.put(board, "Y", [[5, 4]])
	MatchResolver.swap(board, Vector2i(5, 5), Vector2i(5, 4))
	assert_eq(board.content_id(3, 2), "", "precondition: the shrine is lit and removed")
	board.add_content("OB02", 4, 8, 2)
	BB.put(board, "GC", [[4, 4]])
	board.goals = ["OB05"]
	var target: Vector2i = _crane_target(board)
	assert_eq(target, Vector2i(4, 8), "targets the bramble, never a cell of (3,2)-(4,3)")
	assert_eq(board.content_hp(4, 8), 1, "the bramble took the landing")
