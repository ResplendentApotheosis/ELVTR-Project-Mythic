# CHANGED 24 Dec 2026 (IR-196, narrowed to a Crane carrying a Rocket or Firecracker; V = targets only): CS-4, CS-5, CS-6 are recomputed (new landing cells, same blast results). CS-1 to CS-3, CS-7, CS-8 and IR-20 hold as they were.
# GUT tests for IR-49 CS-1 to CS-8 and the IR-20 dotted-path test (14 Dec 2026, GDD row 168, OQ-179 to OQ-182): a Crane
# carrying a Rocket (IR-93) or Firecracker (IR-91) picks its goal as before, then lands on the cell of that goal where the
# carried special hits the most unfinished-goal targets. Plain Crane flights are unchanged. Coordinates are (x, y).
# Check: run the GUT suite. CS-1, CS-7 and the plain-Crane tests pass today (old rule = new rule); the others fail until
# the blast-value landing exists.
extends "res://tests/helpers/goal_test_base.gd"

const BRAMBLES: Array = [[5, 6], [1, 2], [4, 2], [7, 2]]


func _blank(moves: int = 10) -> BoardModel:
	var board: BoardModel = BB.blank()
	board.palette = BB.spread_palette()
	board.moves = moves
	return board


func _brambles(board: BoardModel, cells: Array, layers: int = 1) -> void:
	for c in cells:
		board.add_content("OB02", int(c[0]), int(c[1]), layers)


## Crane (3,4), carried special at (4,4); the swap (4,4)->(3,4) puts the Crane on (4,4).
func _carry(board: BoardModel, token: String) -> Array[BoardEvent]:
	BB.put(board, "RC", [[3, 4]])
	BB.put(board, token, [[4, 4]])
	return MatchResolver.swap(board, Vector2i(4, 4), Vector2i(3, 4))


# ---------------------------------------------------------------- CS-1 plain Crane unchanged

func test_IR49_CS1_plain_crane_tapped_targets_the_nearest_cell() -> void:
	var board: BoardModel = _blank()
	BB.put(board, "RC", [[2, 7]])
	_brambles(board, BRAMBLES)
	board.goals = ["OB02"]
	var events: Array[BoardEvent] = MatchResolver.tap(board, Vector2i(2, 7))
	assert_eq(EV.cells_of(events, "crane_target"), [Vector2i(5, 6)], "(5,6) is 3.16 away; the others 5.10, 5.39, 7.07")
	assert_eq(EV.cells_of(events, "crane_landing"), [Vector2i(5, 6)])
	assert_eq(board.content_hp(5, 6), 0)
	assert_eq(board.content_hp(1, 2), 1)


func test_IR49_CS1_plain_crane_swapped_with_a_plain_piece_targets_the_nearest_cell() -> void:
	var board: BoardModel = _blank()
	BB.put(board, "RC", [[2, 6]])
	_brambles(board, BRAMBLES)
	board.goals = ["OB02"]
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(2, 6), Vector2i(2, 7))
	assert_eq(EV.count(events, "invalid_swap"), 0)
	assert_eq(EV.cells_of(events, "crane_takeoff"), [Vector2i(2, 7)], "the Crane is on (2,7) after the swap")
	assert_eq(EV.cells_of(events, "crane_target"), [Vector2i(5, 6)], "nearest cell, as before")
	assert_eq(board.content_hp(1, 2), 1)


# ---------------------------------------------------------------- CS-2 old rule and new rule differ (Rocket)

func test_IR49_CS2_row_rocket_lands_on_the_cell_with_most_targets() -> void:
	var board: BoardModel = _blank()
	_brambles(board, BRAMBLES)
	board.goals = ["OB02"]
	var t: Variant = track(board, [obstacle_goal("OB02", 4)])
	BB.put(board, "RC", [[2, 6]])
	BB.put(board, "Y-", [[2, 7]])
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(2, 7), Vector2i(2, 6))
	assert_eq(EV.cells_of(events, "crane_takeoff"), [Vector2i(2, 7)], "Crane on (2,7), Rocket on (2,6)")
	assert_eq(EV.cells_of(events, "crane_target"), [Vector2i(1, 2)], "value 3, nearest of the three (5.10, 5.39, 7.07); old rule: (5,6)")
	for c in [Vector2i(1, 2), Vector2i(4, 2), Vector2i(7, 2)]:
		assert_eq(board.content_hp(c.x, c.y), 0, "row 2 bramble at %s removed" % c)
	assert_eq(board.content_hp(5, 6), 1, "(5,6) untouched")
	assert_eq(units(t, 0), 3, "goal 3/4")


# ---------------------------------------------------------------- CS-3 tie falls back to top-most, then left-most

func test_IR49_CS3_tie_column_rocket_lands_top_most() -> void:
	var board: BoardModel = _blank()
	_brambles(board, [[4, 1], [4, 7]])
	board.goals = ["OB02"]
	var t: Variant = track(board, [obstacle_goal("OB02", 2)])
	var events: Array[BoardEvent] = _carry(board, "Y|")
	assert_eq(EV.cells_of(events, "crane_takeoff"), [Vector2i(4, 4)])
	assert_eq(EV.cells_of(events, "crane_target"), [Vector2i(4, 1)], "both value 2, both 3.00 away: top-most")
	assert_eq(units(t, 0), 2, "column 4 fires: goal 2/2")


func test_IR49_CS3_tie_row_rocket_lands_left_most() -> void:
	var board: BoardModel = _blank()
	_brambles(board, [[1, 4], [7, 4]])
	board.goals = ["OB02"]
	var t: Variant = track(board, [obstacle_goal("OB02", 2)])
	var events: Array[BoardEvent] = _carry(board, "Y-")
	assert_eq(EV.cells_of(events, "crane_target"), [Vector2i(1, 4)], "both value 2, both 3.00 away, same row: left-most")
	assert_eq(units(t, 0), 2, "row 4 fires: goal 2/2")


# ---------------------------------------------------------------- CS-4 goal first; every unfinished goal's targets count

func test_IR49_CS4_recomputed_by_IR196_blast_value_picks_the_goal_and_other_goals_targets_count() -> void:
	var board: BoardModel = _blank()
	board.goals = ["OB07", "OB02"]
	board.add_content("OB07", 1, 1, 1)
	board.add_content("OB07", 1, 6, 1)
	_brambles(board, [[6, 1], [7, 1], [8, 6]])
	var t: Variant = track(board, [obstacle_goal("OB07", 2), obstacle_goal("OB02", 3)])
	var events: Array[BoardEvent] = _carry(board, "Y-")
	assert_eq(EV.cells_of(events, "crane_target"), [Vector2i(6, 1)], "CHANGED 24 Dec 2026 (IR-196 test 3): S(creature) = S(bramble) = 3 targets, brambles have 3 hits left against 2 -> (6,1) (3.61); old rule: (1,1)")
	assert_eq(units(t, 0), 1, "creature goal 1/2")
	assert_eq(units(t, 1), 2, "bramble goal 2/3 (the two brambles of row 1)")
	assert_eq(board.content_hp(1, 6), 1, "the other creature is untouched")
	assert_eq(board.content_hp(8, 6), 1)


# ---------------------------------------------------------------- CS-5 a multi-cell obstacle counts once

func test_IR49_CS5_recomputed_by_IR196_multicell_obstacle_counts_once() -> void:
	var board: BoardModel = _blank()
	board.goals = ["OB06", "OB02"]
	board.add_content("OB06", 7, 0, 1, 1, 3)
	board.add_content("OB06", 0, 6, 1, 1, 2)
	_brambles(board, [[0, 0], [3, 8], [5, 8]])
	var t: Variant = track(board, [obstacle_goal("OB06", 2), obstacle_goal("OB02", 3)])
	var events: Array[BoardEvent] = _carry(board, "Y|")
	assert_eq(EV.cells_of(events, "crane_target"), [Vector2i(0, 0)], "CHANGED 24 Dec 2026 (IR-196 test 4): S(pillars) = S(brambles) = 2 targets, brambles have 3 hits left against 2 -> (0,0); old rule: (0,6), the same column")
	assert_eq(units(t, 0), 1, "pillar goal 1/2")
	assert_eq(units(t, 1), 1, "bramble goal 1/3 (the bramble at (0,0))")
	assert_eq(board.content_id(7, 1), "OB06", "the 1x3 pillar is untouched")


# ---------------------------------------------------------------- CS-6 a goal obstacle under a non-goal overlay is not a target

func test_IR49_CS6_goal_obstacle_under_a_non_goal_overlay_is_not_a_target() -> void:
	var board: BoardModel = _blank()
	board.goals = ["OB07", "OB10"]
	board.add_content("OB07", 1, 1, 1)
	board.add_content("OB07", 1, 6, 1)
	for c in [[7, 1], [8, 1], [7, 6], [6, 6]]:
		board.set_underlay(int(c[0]), int(c[1]), "OB10", 1)
	board.set_overlay(6, 6, "OB03", 1)
	track(board, [obstacle_goal("OB07", 2), obstacle_goal("OB10", 4)])
	var events: Array[BoardEvent] = _carry(board, "Y-")
	assert_eq(EV.cells_of(events, "crane_target"), [Vector2i(7, 1)], "CHANGED 24 Dec 2026 (IR-196 test 5): S(creature) = S(goo) = 3 targets, goo has 4 hits left against 2 -> (7,1) (4.24 against 5.00); old rule: (1,1)")
	assert_eq(board.content_hp(1, 1), 0, "creature freed by the landing")
	assert_eq(board.underlay_hp(7, 1), 0, "row 1 goo removed")
	assert_eq(board.underlay_hp(8, 1), 0, "row 1 goo removed")
	assert_eq(board.content_hp(1, 6), 1, "the other creature is untouched")
	assert_eq(board.underlay_hp(7, 6), 1, "row 6 goo untouched")
	assert_eq(board.underlay_hp(6, 6), 1, "the goo under the moss is untouched")
	assert_eq(board.overlay_hp(6, 6), 1, "the moss is still hp 1")


# ---------------------------------------------------------------- CS-7 fragment: the item is still the landing cell

func test_IR49_CS7_fragment_drop_item_with_a_row_rocket() -> void:
	var board: BoardModel = _blank()
	board.goals = ["fragment", "OB02"]
	BB.put(board, "Q", [[6, 2]])
	_brambles(board, [[0, 5], [4, 5], [8, 5]])
	track(board, [obstacle_goal("OB11", 1, true), obstacle_goal("OB02", 3)])
	var events: Array[BoardEvent] = _carry(board, "Y-")
	assert_eq(EV.cells_of(events, "crane_target"), [Vector2i(6, 2)], "the only candidate, although row 5 holds 3 targets")
	assert_eq(board.collected_count("fragment"), 1, "collected by the landing, never destroyed (IR-28)")
	for c in [Vector2i(0, 5), Vector2i(4, 5), Vector2i(8, 5)]:
		assert_eq(board.content_hp(c.x, c.y), 1, "bramble at %s untouched" % c)


func test_IR49_CS7_fragment_cocoon_with_a_firecracker() -> void:
	var board: BoardModel = _blank()
	board.goals = ["fragment", "OB02"]
	board.add_content("OB07", 6, 2, 1, 1, 1, true)
	_brambles(board, [[0, 5], [4, 5], [8, 5]])
	track(board, [obstacle_goal("OB07", 1, true), obstacle_goal("OB02", 3)])
	var events: Array[BoardEvent] = _carry(board, "YF")
	assert_eq(EV.cells_of(events, "crane_target"), [Vector2i(6, 2)])
	assert_eq(board.content_hp(6, 2), 0, "the cocoon is freed (IR-29)")
	assert_eq(board.collected_count("fragment"), 1)
	assert_eq(EV.blast_centres(events, 1), [Vector2i(6, 2)])
	for c in [Vector2i(0, 5), Vector2i(4, 5), Vector2i(8, 5)]:
		assert_eq(board.content_hp(c.x, c.y), 1, "bramble at %s untouched" % c)



# CS-8 CHANGED 24 Dec 2026 (IR-196 (6)(iii), GDD row 168 "Ties: the goal with the most hits left"): the hatchling goal is no longer chosen by fewest hits left. Column 7 holds 2 targets (the brambles; hatchlings are never targets), so both goals score 2 and the brambles (3 hits left against 2) win; the Crane lands on the top-most of (7,0) and (7,8) (both 5.00).

func test_IR49_CS8_several_drop_items_blast_value_chooses_among_them() -> void:
	var board: BoardModel = _blank()
	board.goals = ["OB11", "OB02"]
	BB.put(board, "H", [[3, 1], [7, 6]])
	_brambles(board, [[7, 0], [7, 8], [3, 8]])
	var t: Variant = track(board, [obstacle_goal("OB11", 2), obstacle_goal("OB02", 3)])
	var events: Array[BoardEvent] = _carry(board, "Y|")
	assert_eq(EV.cells_of(events, "crane_target"), [Vector2i(7, 0)], "S(hatchlings) = S(brambles) = 2; brambles have 3 hits left against 2; (7,0) and (7,8) are 5.00 away: top-most (7,0). Old rule: (7,6)")
	assert_eq(board.collected_count("OB11"), 1, "the Crane did not land on a hatchling; the column blast spares the hatchling at (7,6) (IR-28) and, with (7,7) and (7,8) cleared, it falls to the bottom row and is collected there")
	assert_eq(units(t, 0), 1, "hatchling goal 1/2 (collected by the fall)")
	assert_eq(units(t, 1), 2, "bramble goal 2/3 (column 7 fired)")
	assert_eq(board.content_hp(3, 8), 1, "(3,8) untouched")



# ---------------------------------------------------------------- IR-20 the dotted path shows the landing cell

func test_IR20_dotted_path_shows_the_blast_value_landing_cell() -> void:
	var board: BoardModel = _blank()
	_brambles(board, BRAMBLES)
	board.goals = ["OB02"]
	BB.put(board, "RC", [[2, 6]])
	BB.put(board, "Y-", [[2, 7]])
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(2, 7), Vector2i(2, 6))
	assert_eq(EV.cells_of(events, "crane_target"), [Vector2i(1, 2)], "the dotted path ends on the landing cell (1,2)")
	assert_eq(EV.cells_of(events, "crane_landing"), [Vector2i(1, 2)])
	for t in ["crane_target", "crane_takeoff", "crane_landing", "rocket_fire"]:
		assert_false(EV.cells_of(events, t).has(Vector2i(5, 6)), "no %s event names (5,6)" % t)
	# The plain Crane on the same board still aims at (5,6).
	var plain: BoardModel = _blank()
	_brambles(plain, BRAMBLES)
	plain.goals = ["OB02"]
	BB.put(plain, "RC", [[2, 7]])
	var plain_events: Array[BoardEvent] = MatchResolver.tap(plain, Vector2i(2, 7))
	assert_eq(EV.cells_of(plain_events, "crane_target"), [Vector2i(5, 6)], "a plain Crane: (5,6)")
