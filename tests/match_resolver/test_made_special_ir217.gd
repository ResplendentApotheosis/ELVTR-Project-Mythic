# GUT tests for IR-217 (NEW 26 Dec 2026, owner decision OQ-304 option B, "yes to cascades counting"): a special made by a match during a move
# is never set off, lifted, cleared or counted by that same move. Test numbers are the numbered test cases of IR-217 in spec/interaction_rules.md.
# Tests 2 and 9 are PROVISIONAL (OQ-305 (a) and (b), default A): their names say PROVISIONAL_OQ305 so they can change when the owner answers.
# Pure logic, seeded, no scenes. Check: run this file with GUT; the tests of the cases the code does not meet yet fail until godot-engineer implements IR-217.
extends GutTest

const BB := preload("res://tests/helpers/board_builder.gd")
const EV := preload("res://tests/helpers/event_utils.gd")
const MS := preload("res://tests/helpers/made_special.gd")
const BumpApi := preload("res://tests/helpers/bump_api.gd")


# ---------------------------------------------------------------- test 1: Crane makes an Orb that falls into the Crane's cell

func test_IR217_T1_crane_swap_makes_an_orb_that_falls_into_the_cranes_cell_and_is_left_alone() -> void:
	var board: BoardModel = MS.crane_orb()
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(2, 6), Vector2i(2, 7))
	assert_eq(board.moves, 9)
	assert_eq(EV.sequence(events, ["swap", "match", "special_created", "fall", "refill", "crane_target", "crane_takeoff", "crane_landing"]),
		["swap", "match", "special_created", "fall", "refill", "crane_target", "crane_takeoff", "crane_landing"], "events in the owner's order")
	var made: Array = EV.of_type(events, "special_created")
	assert_eq(made.size(), 1)
	if made.size() == 1:
		assert_eq(made[0].kind, "orb")
		assert_eq(made[0].cell, Vector2i(2, 6), "the middle of the 5-line (IR-07)")
	assert_eq(EV.cells_of(events, "crane_target"), [Vector2i(6, 2)])
	assert_eq(EV.cells_of(events, "crane_takeoff"), [Vector2i(2, 7)], "the Crane takes off from (2,7)")
	assert_eq(EV.cells_of(events, "crane_landing"), [Vector2i(6, 2)])
	assert_eq(board.get_kind(2, 7), "orb", "the Orb is still on the board at (2,7)")
	assert_eq(EV.count(events, "orb_fire"), 0, "the Orb is not set off")
	var i_takeoff: int = EV.index_of(events, "crane_takeoff")
	assert_false(MS.cleared_after(events, i_takeoff - 1).has(Vector2i(2, 7)), "no clear event lists (2,7) from the take-off on")
	assert_eq(board.content_hp(6, 2), 1, "the bramble took the landing's hit")


func test_IR217_T1_the_orb_falls_into_the_cranes_emptied_cell() -> void:
	var board: BoardModel = MS.crane_orb()
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(2, 6), Vector2i(2, 7))
	var i_fall: int = EV.index_of(events, "fall")
	assert_true(i_fall >= 0)
	if i_fall >= 0:
		assert_eq(EV.fall_map(events[i_fall]).get(Vector2i(2, 7)), Vector2i(2, 6), "the Orb moves (2,6) -> (2,7)")
		for x in [0, 1, 3, 4]:
			assert_eq(EV.fall_map(events[i_fall]).get(Vector2i(x, 6)), Vector2i(x, 5), "column %d drops one" % x)


# ---------------------------------------------------------------- test 2: PROVISIONAL (OQ-305 (a))

func test_IR217_T2_PROVISIONAL_OQ305a_goo_under_the_made_special_still_takes_the_takeoff_hit() -> void:
	var board: BoardModel = MS.crane_orb(true)
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(2, 6), Vector2i(2, 7))
	assert_eq(board.underlay_hp(2, 7), 1, "PROVISIONAL default A: the cell still takes its hit (goo 2 -> 1)")
	assert_eq(board.get_kind(2, 7), "orb", "the Orb is still at (2,7)")
	assert_eq(EV.count(events, "orb_fire"), 0)


# ---------------------------------------------------------------- test 3: Rocket makes an Orb in its own line

func test_IR217_T3_rocket_swap_makes_an_orb_in_its_line_and_the_orb_is_left_alone() -> void:
	var board: BoardModel = MS.rocket_orb()
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(2, 6), Vector2i(2, 7))
	assert_eq(board.moves, 9)
	assert_eq(board.get_kind(2, 8), "orb", "the Orb ends at (2,8)")
	assert_eq(EV.count(events, "orb_fire"), 0, "no orb_fire")
	assert_eq(EV.count(events, "rocket_fire"), 1)
	assert_eq(EV.cells_of(events, "rocket_fire"), [Vector2i(2, 7)], "the Rocket fires from (2,7)")
	var i_fire: int = EV.index_of(events, "rocket_fire")
	var after: Dictionary = MS.cleared_after(events, i_fire - 1)
	assert_false(after.has(Vector2i(2, 7)), "the cell holding the Orb is not cleared")
	for y in [0, 1, 2, 3, 4, 5, 6, 8]:
		assert_true(after.has(Vector2i(2, y)), "(2,%d) of column 2 is cleared" % y)
	var seq: Array = EV.sequence(events, ["rocket_fire", "fall", "refill"])
	assert_eq(seq.slice(seq.size() - 3), ["rocket_fire", "fall", "refill"], "events end rocket_fire, fall, refill")


func test_IR217_T3_the_orb_drops_into_2_7_then_2_8() -> void:
	var board: BoardModel = MS.rocket_orb()
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(2, 6), Vector2i(2, 7))
	var i_first: int = EV.index_of(events, "fall", 0)
	var i_after_fire: int = EV.index_after(events, "fall", EV.index_of(events, "rocket_fire"))
	assert_true(i_first >= 0 and i_after_fire > i_first)
	if i_first >= 0 and i_after_fire > i_first:
		assert_eq(EV.fall_map(events[i_first]).get(Vector2i(2, 7)), Vector2i(2, 6), "first fall: the Orb drops to (2,7)")
		assert_eq(EV.fall_map(events[i_after_fire]).get(Vector2i(2, 8)), Vector2i(2, 7), "second fall: the Orb drops to (2,8)")


# ---------------------------------------------------------------- test 4: pre-existing specials still chain, the made one is skipped

func test_IR217_T4_pre_existing_rocket_is_set_off_but_the_made_rocket_is_skipped() -> void:
	var board: BoardModel = MS.firecracker_rocket(true)
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(3, 5), Vector2i(3, 4))
	assert_eq(board.moves, 9)
	assert_eq(EV.count(events, "blast"), 1)
	assert_eq(EV.cells_of(events, "blast"), [Vector2i(3, 5)], "the Firecracker blasts once, centred on (3,5)")
	assert_eq(EV.count(events, "rocket_fire"), 1, "exactly two fire events: the blast and P")
	assert_eq(EV.cells_of(events, "rocket_fire"), [Vector2i(2, 6)], "P (already on the board) fires from where it was hit")
	var seq: Array = EV.sequence(events, ["special_created", "fall", "refill", "blast", "rocket_fire"])
	assert_eq(seq.slice(0, 7), ["special_created", "fall", "refill", "blast", "fall", "refill", "rocket_fire"], "events in the spec's order")
	assert_eq(board.get_kind(3, 6), "rocket_col", "M is a column Rocket at (3,6)")
	var rocket: Array = EV.of_type(events, "rocket_fire")
	if rocket.size() == 1:
		assert_true(EV.same_set(EV.to_set(rocket[0].cells), EV.to_set(EV.col_cells(2))), "P's line is column 2, not M's column")


# ---------------------------------------------------------------- test 5: Crane bump skips a Crane made by the same swap

func test_IR217_T5_crane_bump_never_touches_a_crane_made_by_the_same_swap() -> void:
	var board: BoardModel = BB.blank()
	board.palette = BB.spread_palette()
	board.moves = 10
	BB.put(board, "Y", [[3, 3], [4, 3], [3, 4], [4, 5]])
	BB.put(board, "GC", [[4, 4]])
	BB.put(board, "BC", [[5, 5]])
	board.add_content("OB02", 0, 8, 3)
	board.goals = ["OB02"]
	var events: Array[BoardEvent] = BumpApi.swap(board, Vector2i(4, 4), Vector2i(4, 5), true)
	assert_eq(board.moves, 9)
	assert_eq(EV.of_type(events, "special_created").size(), 1, "precondition: the 2x2 makes a Crane M")
	assert_eq(EV.cells_of(events, "crane_takeoff"), [Vector2i(4, 5), Vector2i(5, 5)], "exactly two take-offs: C from (4,5), the bumped D from (5,5)")
	assert_eq(board.content_hp(0, 8), 1, "the bramble took two landings (3 -> 1)")
	assert_eq(board.get_kind(4, 5), "crane", "M is still a Crane at (4,5)")


# ---------------------------------------------------------------- test 6: a cascade after a chain makes a special, nothing fires it (guard)

func test_IR217_T6_a_cascade_after_a_chain_makes_a_rocket_that_nothing_fires() -> void:
	var board: BoardModel = BB.blank()
	board.palette = BB.spread_palette()
	board.moves = 10
	BB.put(board, "G", [[1, 3], [1, 5], [1, 6], [1, 7]])
	BB.put(board, "R-", [[0, 4]])
	BB.put(board, "B|", [[6, 4]])
	var events: Array[BoardEvent] = MatchResolver.tap(board, Vector2i(0, 4))
	assert_eq(board.moves, 9)
	assert_eq(EV.count(events, "rocket_fire"), 2, "only the tapped Rocket and the one it set off")
	var made: Array = EV.of_type(events, "special_created")
	assert_eq(made.size(), 1)
	if made.size() == 1:
		assert_eq(made[0].kind, "rocket_row", "a vertical 4 makes a row Rocket")
		assert_eq(made[0].cell, Vector2i(1, 7), "lowest cell (IR-42)")
	var i_made: int = EV.index_of(events, "special_created")
	assert_eq(EV.count_between(events, "rocket_fire", i_made, events.size()), 0, "nothing fires after the Rocket is made")
	assert_eq(board.get_kind(1, 7), "rocket_row", "the Rocket is on the board at (1,7)")


# ---------------------------------------------------------------- test 7: hero booster (guard)

func test_IR217_T7_a_hero_boosters_matches_make_a_rocket_that_nothing_fires() -> void:
	var board: BoardModel = BB.blank()
	board.palette = BB.spread_palette()
	board.moves = 10
	BB.put(board, "G", [[0, 4], [1, 4], [3, 4], [2, 3]])
	BB.put(board, "Y", [[2, 4]])
	var events: Array[BoardEvent] = BoosterService.hoof_tap(board, Vector2i(2, 4))
	assert_eq(board.moves, 10, "a booster uses no move (IR-62)")
	assert_eq(board.get_kind(0, 4), "rocket_col", "the cascade's 4 G make a column Rocket at (0,4)")
	assert_eq(EV.count(events, "rocket_fire"), 0, "no rocket_fire")


# ---------------------------------------------------------------- test 8: not a random-pick target

func test_IR217_T8_a_made_crane_is_never_the_no_goal_random_target() -> void:
	var bad: Array = []
	for seed_value in range(1, 301):
		var board: BoardModel = BB.blank(9, 9, seed_value)
		board.palette = BB.spread_palette()
		board.moves = 10
		BB.put(board, "Y", [[1, 2], [2, 2], [1, 3], [2, 4]])
		BB.put(board, "GC", [[2, 3]])
		var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(2, 3), Vector2i(2, 4))
		var landing: Array = EV.cells_of(events, "crane_landing")
		var cranes: Array[Vector2i] = BB.find_kind(board, "crane")
		# IR-217 (3): M may fall if the cell under it empties, so it need only be the one Crane left, in column 2 at or below row 4.
		if landing.size() != 1 or landing[0] == Vector2i(2, 4) or cranes.size() != 1 or cranes[0].x != 2 or cranes[0].y < 4:
			bad.append(seed_value)
	assert_eq(bad, [], "seeds where the made Crane at (2,4) was the landing cell or was lost")


# ---------------------------------------------------------------- test 9: PROVISIONAL (OQ-305 (b))

func test_IR217_T9_PROVISIONAL_OQ305b_a_made_orb_on_a_dew_target_cell_is_landed_on_but_not_cleared() -> void:
	var board: BoardModel = MS.crane_orb()
	board.goals = ["OB04"]
	var n: int = BB.dew_level(board, [Vector2i(2, 7), Vector2i(8, 0)])
	assert_gt(n, 0)
	assert_eq(BB.dew_targets_left(board), 2, "precondition: two uncovered target cells")
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(2, 6), Vector2i(2, 7))
	assert_eq(EV.cells_of(events, "crane_landing"), [Vector2i(2, 7)], "PROVISIONAL default A: the Crane aims at the nearest uncovered cell, (2,7)")
	assert_true(BB.has_dew(board, 2, 7), "the cell gets dew")
	assert_eq(board.get_kind(2, 7), "orb", "the Orb is NOT cleared")
	assert_eq(EV.count(events, "orb_fire"), 0)
	assert_eq(BB.dew_targets_left(board), 1, "dew progress +1: only (8,0) is left")


# ---------------------------------------------------------------- test 10: from the next move it is ordinary

func _with_green_majority(board: BoardModel) -> void:
	# 8 plain G pieces, none touching, so the most common colour is G whatever the refills drew.
	for c in [Vector2i(0, 0), Vector2i(2, 0), Vector2i(4, 0), Vector2i(6, 0), Vector2i(8, 0), Vector2i(0, 2), Vector2i(2, 2), Vector2i(4, 2)]:
		BB.put(board, "G", [[c.x, c.y]])


func test_IR217_T10_next_move_tapping_the_made_orb_fires_it() -> void:
	var board: BoardModel = MS.rocket_orb()
	MatchResolver.swap(board, Vector2i(2, 6), Vector2i(2, 7))
	assert_eq(board.get_kind(2, 8), "orb", "precondition: the Orb waits at (2,8)")
	_with_green_majority(board)
	var events: Array[BoardEvent] = MatchResolver.tap(board, Vector2i(2, 8))
	assert_eq(board.moves, 8, "the tap costs a move")
	var fires: Array = EV.of_type(events, "orb_fire")
	assert_eq(fires.size(), 1, "the Orb fires")
	if fires.size() == 1:
		assert_eq(fires[0].color, "G", "the most common colour (IR-19)")


func test_IR217_T10_next_move_a_rocket_line_over_the_made_orb_sets_it_off() -> void:
	var board: BoardModel = MS.rocket_orb()
	MatchResolver.swap(board, Vector2i(2, 6), Vector2i(2, 7))
	assert_eq(board.get_kind(2, 8), "orb", "precondition: the Orb waits at (2,8)")
	_with_green_majority(board)
	BB.put(board, "B-", [[6, 8]])
	var events: Array[BoardEvent] = MatchResolver.tap(board, Vector2i(6, 8))
	assert_eq(EV.count(events, "rocket_fire"), 1)
	assert_eq(EV.count(events, "orb_fire"), 1, "an ordinary special now: row 8 sets the Orb off (IR-41)")


# ---------------------------------------------------------------- test 11: Orb + plain makes no special first (guard)

func test_IR217_T11_orb_plus_plain_swap_makes_no_match_and_no_special_before_it_fires() -> void:
	var board: BoardModel = BB.blank()
	board.palette = BB.spread_palette()
	board.moves = 10
	BB.put(board, "O", [[4, 4]])
	BB.put(board, "Y", [[4, 5]])
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(4, 5), Vector2i(4, 4))
	assert_eq(EV.count(events, "special_created"), 0, "no special is made before the Orb fires (IR-18)")
	assert_eq(EV.count(events, "match"), 0)
