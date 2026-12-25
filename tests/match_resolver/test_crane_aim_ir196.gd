# GUT tests for IR-196 (NEW 24 Dec 2026, owner round 10 answer OQ-271 = B; NARROWED 24 Dec 2026 to a Crane CARRYING a Rocket or Firecracker, GDD rows 17, 168, 220): such a Crane picks its goal and landing cell by BLAST VALUE.
#   V(c) = T = the number of targets in the area A(c) (no plain-piece weight, no 10x). A carried row / column Rocket covers its row / column, a carried Firecracker the 3x3. S(goal) = best V of its candidate cells; the goal with the
#   highest S wins; ties: the goal with the MOST hits left, then the closest, then top-most, then left-most; within the goal the cell with the highest V (ties: closest, top-most, left-most).
#   An unfreed fragment still comes first. A PLAIN Crane (tapped, matched, swapped with a plain piece), Crane + Crane and Crane + Jade Orb stay on IR-49 (fewest hits left, fragment first) and log rule=IR-49.
#   Coordinates are (x, y). 9x9 boards, all playable, plain pieces elsewhere, a 12-colour palette so no match forms.
# API (tests/API_CONTRACT.md section 50.1):
#   CraneBlastValue.value(board, landing, carried) -> int   = T. carried "rocket_row", "rocket_col", "firecracker"; carried "" = the targets on the landing cell alone (a pure helper, NOT used to aim a plain Crane).
#   CraneTargeting.plan(board, start, exclude, avoid, carried) -> Dictionary   READ ONLY, no random draw: {"cell", "goal", "hits_left", "value", "goal_scores", "tie", "old_rule_pick"}.
#       For a plain Crane (carried "") plan returns the IR-49 choice: cell, goal, hits_left only are tested. CraneTargeting.choose(...) keeps its signature and returns plan(...).cell.
# Tests 3, 4, 5 are the old IR-49 boards CS-4, CS-5 and CS-6 recomputed (test_crane_blast_value_ir49.gd carries the same boards). Tests 6 to 9 are RETIRED (plain-Crane cases belong to IR-49 again, see test_special_effects.gd and
# tests/goal_tracker/test_goal_units.gd); 9b is new.
# Check: run res://tests/match_resolver/test_crane_aim_ir196.gd.
extends "res://tests/helpers/goal_test_base.gd"

const R8 := preload("res://tests/helpers/round8.gd")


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


func _plan(board: BoardModel, start: Vector2i, carried: String = "", avoid: Array[Vector2i] = []) -> Dictionary:
	var script: Script = load("res://src/match/crane_targeting.gd") as Script
	if not script.has_script_method("plan"):
		fail_test("missing API: CraneTargeting.plan (tests/API_CONTRACT.md section 50.1)")
		return {}
	var none: Array[Vector2i] = []
	return script.call("plan", board, start, none, avoid, carried)




## CHANGED 25 Dec 2026 (IR-212, IR-206): built from a fixture copy of the old level 11 shape with a harvest cart (2 R tied, no hp) instead of the shrine, never from levels/ (step 3 reworks those).
func _level11(seed_value: int = 1) -> BoardModel:
	var board: BoardModel = LevelLoader.load_file("res://tests/level_loader/fixtures/cart_shape_level.json", {"seed": seed_value}).board
	board.moves = maxi(board.moves, 5)
	return board


## Level 11 with a Crane at (3,6) and a row Rocket at (4,6): the swap (4,6)->(3,6) leaves the carried Crane on (4,6).
func _level11_carried(seed_value: int = 1) -> BoardModel:
	var board: BoardModel = _level11(seed_value)
	board.set_piece(3, 6, "crane", "R")
	board.set_piece(4, 6, "rocket_row", "R")
	return board


func _in_shrine(c: Vector2i) -> bool:
	return c.x >= 3 and c.x <= 4 and c.y >= 2 and c.y <= 3


# ---------------------------------------------------------------- 1 plain Crane, two goals (UNCHANGED, IR-49)

func test_IR196_T1_plain_crane_two_goals_still_goes_to_the_fewest_hits_left() -> void:
	var board: BoardModel = _blank()
	BB.put(board, "RC", [[4, 4]])
	_brambles(board, [[6, 4], [1, 7]], 3)
	board.add_content("OB07", 4, 3, 1)
	board.goals = ["OB07", "OB02"]
	var t: Variant = track(board, [obstacle_goal("OB07", 1), obstacle_goal("OB02", 2)])
	var events: Array[BoardEvent] = MatchResolver.tap(board, Vector2i(4, 4))
	assert_eq(EV.cells_of(events, "crane_target"), [Vector2i(4, 3)], "a plain Crane never uses blast value: the creature (1 hit left against 6), exactly as IR-49")
	assert_eq(board.content_hp(6, 4), 3, "the brambles are untouched")
	assert_eq(board.content_hp(1, 7), 3)
	assert_eq(units(t, 0), 1, "creature goal 1/1")


# ---------------------------------------------------------------- 2 Level 11 shape (shrine 2 hits left, brambles 58 hits left)

func test_IR196_T2_level_11_plain_crane_still_goes_to_the_shrine() -> void:
	var board: BoardModel = _level11()
	board.set_piece(4, 6, "crane", "R")
	var events: Array[BoardEvent] = MatchResolver.tap(board, Vector2i(4, 6))
	var target: Array = EV.cells_of(events, "crane_target")
	assert_eq(target.size(), 1, "one Crane flight")
	if target.size() != 1:
		return
	assert_true(_in_shrine(target[0]), "a shrine cell (2 hits left against 58), got %s" % target[0])
	assert_eq(target[0], Vector2i(4, 3), "the nearest shrine cell to (4,6) (3.00)")


func test_IR196_T2b_plain_plan_is_the_ir_49_choice() -> void:
	var board: BoardModel = _level11()
	board.set_piece(4, 6, "crane", "R")
	var p: Dictionary = _plan(board, Vector2i(4, 6))
	if p.is_empty():
		return
	assert_eq(p.cell, Vector2i(4, 3))
	assert_eq(String(p.goal), "OB05", "the shrine goal")
	assert_eq(int(p.hits_left), 2, "2 hits left")


func test_IR196_T2c_the_same_board_with_a_carried_row_rocket_picks_by_blast_value() -> void:
	var board: BoardModel = _level11_carried()
	var p: Dictionary = _plan(board, Vector2i(4, 6), "rocket_row")
	if p.is_empty():
		return
	var scores: Dictionary = p.goal_scores
	assert_true(scores.has("OB05") and scores.has("OB02"), "both goals are scored: %s" % [scores])
	var best: int = maxi(int(scores.get("OB05", -1)), int(scores.get("OB02", -1)))
	assert_eq(int(scores.get(String(p.goal), -1)), best, "the goal with the highest score wins")
	assert_eq(int(p.value), best, "the value is the best score")
	if int(scores.get("OB05", -1)) == int(scores.get("OB02", -1)):
		assert_eq(String(p.goal), "OB02", "a tie goes to the brambles (58 hits left against 2)")
		assert_eq(String(p.tie), "hits_left")
	assert_true(_in_shrine(p.old_rule_pick), "old_rule_pick is a shrine cell (what IR-49 would choose), got %s" % p.old_rule_pick)
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(4, 6), Vector2i(3, 6))
	assert_eq(EV.cells_of(events, "crane_target"), [p.cell], "the flight goes to the plan's cell")


# ---------------------------------------------------------------- 3 carried row Rocket, the old CS-4 board

func _cs4() -> BoardModel:
	var board: BoardModel = _blank()
	board.goals = ["OB07", "OB02"]
	board.add_content("OB07", 1, 1, 1)
	board.add_content("OB07", 1, 6, 1)
	_brambles(board, [[6, 1], [7, 1], [8, 6]])
	return board


func test_IR196_T3_carried_row_rocket_cs4_values() -> void:
	var board: BoardModel = _cs4()
	assert_eq(CraneBlastValue.value(board, Vector2i(1, 1), "rocket_row"), 3, "row 1 = creature + 2 brambles")
	assert_eq(CraneBlastValue.value(board, Vector2i(1, 6), "rocket_row"), 2, "row 6 = creature + bramble (8,6)")
	assert_eq(CraneBlastValue.value(board, Vector2i(6, 1), "rocket_row"), 3)
	assert_eq(CraneBlastValue.value(board, Vector2i(7, 1), "rocket_row"), 3)
	assert_eq(CraneBlastValue.value(board, Vector2i(8, 6), "rocket_row"), 2)


func test_IR196_T3_carried_row_rocket_cs4_lands_on_the_bramble_nearest_the_crane() -> void:
	var board: BoardModel = _cs4()
	var t: Variant = track(board, [obstacle_goal("OB07", 2), obstacle_goal("OB02", 3)])
	var events: Array[BoardEvent] = _carry(board, "Y-")
	assert_eq(EV.cells_of(events, "crane_target"), [Vector2i(6, 1)], "S(creature) = S(bramble) = 3; brambles have 3 hits left against 2; (6,1) 3.61 beats (7,1) 4.24. Old rule: (1,1)")
	assert_eq(units(t, 0), 1, "creature goal 1/2 (row 1 fires)")
	assert_eq(units(t, 1), 2, "bramble goal 2/3")
	assert_eq(board.content_hp(1, 6), 1, "the other creature is untouched")
	assert_eq(board.content_hp(8, 6), 1)


# ---------------------------------------------------------------- 4 carried column Rocket, the old CS-5 board

func _cs5() -> BoardModel:
	var board: BoardModel = _blank()
	board.goals = ["OB06", "OB02"]
	board.add_content("OB06", 7, 0, 1, 1, 3)
	board.add_content("OB06", 0, 6, 1, 1, 2)
	_brambles(board, [[0, 0], [3, 8], [5, 8]])
	return board


func test_IR196_T4_carried_column_rocket_cs5_values() -> void:
	var board: BoardModel = _cs5()
	assert_eq(CraneBlastValue.value(board, Vector2i(0, 0), "rocket_col"), 2, "column 0 = bramble (0,0) + the 1x2 pillar once")
	assert_eq(CraneBlastValue.value(board, Vector2i(0, 6), "rocket_col"), 2)
	assert_eq(CraneBlastValue.value(board, Vector2i(7, 0), "rocket_col"), 1, "column 7 = the 1x3 pillar once")
	assert_eq(CraneBlastValue.value(board, Vector2i(3, 8), "rocket_col"), 1)
	assert_eq(CraneBlastValue.value(board, Vector2i(5, 8), "rocket_col"), 1)


func test_IR196_T4_carried_column_rocket_cs5_lands_on_the_bramble_and_fires_column_0() -> void:
	var board: BoardModel = _cs5()
	var t: Variant = track(board, [obstacle_goal("OB06", 2), obstacle_goal("OB02", 3)])
	var events: Array[BoardEvent] = _carry(board, "Y|")
	assert_eq(EV.cells_of(events, "crane_target"), [Vector2i(0, 0)], "S(pillars) = S(brambles) = 2; brambles 3 hits left against 2 -> (0,0). Old rule: (0,6), same column")
	assert_eq(units(t, 0), 1, "pillar goal 1/2: the 1x2 pillar loses its only hit")
	assert_eq(units(t, 1), 1, "bramble goal 1/3")
	assert_eq(board.content_hp(0, 6), 0, "the 1x2 pillar is gone (hp 1)")
	assert_eq(board.content_id(7, 1), "OB06", "the 1x3 pillar is untouched")


# ---------------------------------------------------------------- 5 carried row Rocket, goo under moss, the old CS-6 board

func _cs6() -> BoardModel:
	var board: BoardModel = _blank()
	board.goals = ["OB07", "OB10"]
	board.add_content("OB07", 1, 1, 1)
	board.add_content("OB07", 1, 6, 1)
	for c in [[7, 1], [8, 1], [7, 6], [6, 6]]:
		board.set_underlay(int(c[0]), int(c[1]), "OB10", 1)
	board.set_overlay(6, 6, "OB03", 1)
	return board


func test_IR196_T5_carried_row_rocket_cs6_values_and_landing() -> void:
	var board: BoardModel = _cs6()
	assert_eq(CraneBlastValue.value(board, Vector2i(1, 1), "rocket_row"), 3, "row 1 = creature + 2 goo")
	assert_eq(CraneBlastValue.value(board, Vector2i(7, 6), "rocket_row"), 2, "row 6 = creature + goo (7,6); the goo at (6,6) is under moss: not a target")
	var fresh: BoardModel = _cs6()
	track(fresh, [obstacle_goal("OB07", 2), obstacle_goal("OB10", 4)])
	var events: Array[BoardEvent] = _carry(fresh, "Y-")
	assert_eq(EV.cells_of(events, "crane_target"), [Vector2i(7, 1)], "S(creature) = S(goo) = 3; goo 4 hits left against 2 -> the goo cells; (7,1) 4.24 beats (8,1) 5.00. Old rule: (1,1)")
	assert_eq(fresh.content_hp(1, 1), 0, "creature freed by the row")
	assert_eq(fresh.underlay_hp(7, 1), 0, "row 1 goo removed")
	assert_eq(fresh.underlay_hp(8, 1), 0)
	assert_eq(fresh.content_hp(1, 6), 1, "the other creature is untouched")
	assert_eq(fresh.underlay_hp(7, 6), 1, "row 6 goo untouched")
	assert_eq(fresh.underlay_hp(6, 6), 1, "the goo under the moss is untouched")
	assert_eq(fresh.overlay_hp(6, 6), 1, "the non-goal moss at (6,6) is untouched, hp 1")


# ---------------------------------------------------------------- 6 to 9 RETIRED as IR-196 tests (plain-Crane cases are IR-49's again)


# ---------------------------------------------------------------- 9b a CARRIED column Rocket on a cell with two targets

func test_IR196_T9b_a_cell_that_is_a_dew_target_and_a_bramble_top_layer_counts_two() -> void:
	var board: BoardModel = _blank()
	BB.dew_level(board, [Vector2i(6, 4), Vector2i(1, 1)])
	board.add_content("OB02", 6, 4, 1)
	board.add_content("OB02", 2, 7, 1)
	board.goals = ["OB04", "OB02"]
	var t: Variant = track_dew(board, [obstacle_goal("OB04", 81), obstacle_goal("OB02", 2)])
	if t == null:
		return
	assert_eq(CraneBlastValue.value(board, Vector2i(6, 4), "rocket_col"), 2, "column 6: the dew target and the bramble on it = two targets")
	assert_eq(CraneBlastValue.value(board, Vector2i(1, 1), "rocket_col"), 1)
	assert_eq(CraneBlastValue.value(board, Vector2i(2, 7), "rocket_col"), 1)
	var events: Array[BoardEvent] = _carry(board, "Y|")
	assert_eq(EV.cells_of(events, "crane_target"), [Vector2i(6, 4)], "both goals' best cell is (6,4) (S = 2 each), so the Crane lands there whichever goal wins the tie")
	assert_true(BB.has_dew(board, 6, 4), "the cell gets dew")
	assert_eq(board.content_hp(6, 4), 0, "and the bramble is removed")


# ---------------------------------------------------------------- 10 carried Firecracker, one goal, a tie on value

func test_IR196_T10_carried_firecracker_tied_values_go_to_the_closest_cell() -> void:
	var board: BoardModel = _blank()
	_brambles(board, [[8, 3], [1, 7]])
	board.goals = ["OB02"]
	assert_eq(CraneBlastValue.value(board, Vector2i(8, 3), "firecracker"), 1, "one target (the edge cell's smaller area changes nothing: plain pieces are not counted)")
	assert_eq(CraneBlastValue.value(board, Vector2i(1, 7), "firecracker"), 1)
	track(board, [obstacle_goal("OB02", 2)])
	var events: Array[BoardEvent] = _carry(board, "YF")
	assert_eq(EV.cells_of(events, "crane_target"), [Vector2i(8, 3)], "V = 1 each: tie, closest: (8,3) 4.12 against (1,7) 4.24. (The first draft counted plain pieces and chose (1,7).)")


# ---------------------------------------------------------------- 11 carried Firecracker, cluster

func test_IR196_T11_carried_firecracker_cluster_lands_on_the_top_most_of_the_nearest_best_cells() -> void:
	var board: BoardModel = _blank()
	_brambles(board, [[1, 1], [2, 1], [1, 2], [7, 7]])
	board.goals = ["OB02"]
	assert_eq(CraneBlastValue.value(board, Vector2i(1, 1), "firecracker"), 3)
	assert_eq(CraneBlastValue.value(board, Vector2i(2, 1), "firecracker"), 3)
	assert_eq(CraneBlastValue.value(board, Vector2i(1, 2), "firecracker"), 3)
	assert_eq(CraneBlastValue.value(board, Vector2i(7, 7), "firecracker"), 1)
	var t: Variant = track(board, [obstacle_goal("OB02", 4)])
	var events: Array[BoardEvent] = _carry(board, "YF")
	assert_eq(EV.cells_of(events, "crane_target"), [Vector2i(2, 1)], "(1,1), (2,1) and (1,2) each cover all 3 cluster brambles; (2,1) and (1,2) are 3.61 away: top-most (2,1)")
	assert_eq(units(t, 0), 3, "one blast, 3 brambles gone")
	assert_eq(board.content_hp(7, 7), 1, "(7,7) is untouched")


# ---------------------------------------------------------------- 12 fragment first (unchanged)

func test_IR196_T12_an_unfreed_fragment_still_comes_first_and_is_collected_never_destroyed() -> void:
	for token in ["Y-", "YF"]:
		var board: BoardModel = _blank()
		board.goals = ["fragment", "OB02"]
		BB.put(board, "Q", [[6, 2]])
		_brambles(board, [[0, 5], [4, 5], [8, 5], [3, 0], [5, 0]], 3)
		track(board, [obstacle_goal("OB11", 1, true), obstacle_goal("OB02", 5)])
		var events: Array[BoardEvent] = _carry(board, token)
		assert_eq(EV.cells_of(events, "crane_target"), [Vector2i(6, 2)], "%s: the fragment, although the brambles hold far more targets" % token)
		assert_eq(board.collected_count("fragment"), 1, "%s: collected by the landing, never destroyed" % token)
	# A Firecracker whose 3x3 holds a second fragment item on another cell leaves it where it is.
	var two: BoardModel = _blank()
	two.goals = ["fragment", "OB02"]
	BB.put(two, "Q", [[6, 2], [7, 2]])
	_brambles(two, [[0, 5]])
	_carry(two, "YF")
	assert_eq(two.collected_count("fragment"), 1, "only the landing collects")
	assert_eq(BB.find_drop(two, "fragment").size(), 1, "the other fragment item is still on the board (it may have fallen a cell, it is never destroyed)")


# ---------------------------------------------------------------- 13 Crane + Crane stays on IR-49

func test_IR196_T13_crane_crane_is_unchanged_fewest_hits_left_each_flight() -> void:
	var board: BoardModel = _blank()
	BB.put(board, "RC", [[4, 4]])
	BB.put(board, "YC", [[4, 5]])
	_brambles(board, [[0, 0], [0, 1], [0, 2]])
	board.add_content("OB07", 8, 0, 1)
	board.add_content("OB07", 8, 1, 1)
	board.goals = ["OB02", "OB07"]
	track(board, [obstacle_goal("OB02", 3), obstacle_goal("OB07", 2)])
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(4, 5), Vector2i(4, 4))
	assert_eq(EV.cells_of(events, "crane_target"), [Vector2i(8, 1), Vector2i(8, 0), Vector2i(0, 2)],
		"Crane 1: creatures (2 hits left < 3), nearest (8,1) 5.00; Crane 2 (leaves out (8,1)): creature 1 left -> (8,0); Crane 3: brambles, nearest (0,2) 4.47")


# ---------------------------------------------------------------- 14 determinism and no random draw

func test_IR196_T14_the_same_board_gives_the_same_cell_and_plan_and_scoring_draws_nothing() -> void:
	var a: BoardModel = _level11_carried(3)
	var b: BoardModel = _level11_carried(3)
	var before: int = R8.model_hash(a)
	var pa: Dictionary = _plan(a, Vector2i(4, 6), "rocket_row")
	var pb: Dictionary = _plan(b, Vector2i(4, 6), "rocket_row")
	assert_eq(R8.model_hash(a), before, "scoring changes nothing, not even the random generator's state")
	assert_eq(pa, pb, "the same board and seed give the same plan")
	var ea: Array[BoardEvent] = MatchResolver.swap(a, Vector2i(4, 6), Vector2i(3, 6))
	var eb: Array[BoardEvent] = MatchResolver.swap(b, Vector2i(4, 6), Vector2i(3, 6))
	assert_eq(EV.cells_of(ea, "crane_target"), EV.cells_of(eb, "crane_target"), "the same cell twice")
	for carried in ["rocket_row", "rocket_col", "firecracker", ""]:
		var s: int = a.rng.state
		CraneBlastValue.value(a, Vector2i(4, 4), carried)
		assert_eq(a.rng.state, s, "CraneBlastValue.value draws nothing (%s)" % carried)


# ---------------------------------------------------------------- 15 log fields and the old rule pick (carried flights)

func test_IR196_T15_old_rule_pick_is_computed_for_the_log_only_and_never_moves_the_crane() -> void:
	var board: BoardModel = _level11_carried()
	var p: Dictionary = _plan(board, Vector2i(4, 6), "rocket_row")
	if p.is_empty():
		return
	for key in ["cell", "goal", "hits_left", "value", "goal_scores", "tie", "old_rule_pick"]:
		assert_true(p.has(key), "the plan has '%s' (IR-192, IR-196 (10))" % key)
	assert_true(["none", "hits_left", "distance", "position"].has(String(p.get("tie", ""))), "tie is one of none, hits_left, distance, position")
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(4, 6), Vector2i(3, 6))
	assert_eq(EV.cells_of(events, "crane_target"), [p.cell], "the flight goes to the plan's cell, whatever old_rule_pick says")


# ---------------------------------------------------------------- the value function itself

func test_IR196_V_value_is_the_number_of_targets_and_plain_pieces_are_not_counted() -> void:
	var board: BoardModel = _blank()
	_brambles(board, [[6, 4]])
	board.goals = ["OB02"]
	assert_eq(CraneBlastValue.value(board, Vector2i(6, 4), "rocket_row"), 1, "row 4: 1 target, the 8 plain pieces are not counted")
	assert_eq(CraneBlastValue.value(board, Vector2i(6, 4), "rocket_col"), 1)
	assert_eq(CraneBlastValue.value(board, Vector2i(6, 4), "firecracker"), 1)
	assert_eq(CraneBlastValue.value(board, Vector2i(0, 0), "firecracker"), 0, "a corner with no target")


func test_IR196_V_carried_empty_is_the_targets_on_the_landing_cell_alone() -> void:
	# carried "" (a plain Crane) is NOT used for aiming any more (IR-49 decides); the helper just counts the targets on the landing cell.
	var board: BoardModel = _blank()
	BB.dew_level(board, [Vector2i(6, 4)])
	board.add_content("OB02", 6, 4, 1)
	board.add_content("OB02", 2, 2, 1)
	board.goals = ["OB04", "OB02"]
	var t: Variant = track_dew(board, [obstacle_goal("OB04", 81), obstacle_goal("OB02", 2)])
	if t == null:
		return
	assert_eq(CraneBlastValue.value(board, Vector2i(6, 4), ""), 2, "dew target + bramble on the same cell = two")
	assert_eq(CraneBlastValue.value(board, Vector2i(2, 2), ""), 1, "a bramble alone")
	assert_eq(CraneBlastValue.value(board, Vector2i(0, 8), ""), 0, "nothing there")


func test_IR196_V_finished_goals_other_obstacles_and_fragments_are_not_targets() -> void:
	var board: BoardModel = _blank()
	_brambles(board, [[6, 4]])
	board.add_content("OB07", 5, 4, 1)   # an obstacle of no unfinished goal
	BB.put(board, "Q", [[7, 4]])          # a fragment item inside the area: never a target
	board.goals = ["OB02"]
	assert_eq(CraneBlastValue.value(board, Vector2i(6, 4), "rocket_row"), 1, "row 4: 1 target; the non-goal obstacle and the fragment are not targets")
