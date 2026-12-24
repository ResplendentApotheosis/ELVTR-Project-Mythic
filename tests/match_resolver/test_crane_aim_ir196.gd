# GUT tests for IR-196 (NEW 24 Dec 2026, owner round 10 answer OQ-271 = B; GAME RULE CHANGE, weights PROVISIONAL, OQ-279): a Paper Crane picks its goal and landing cell by BLAST VALUE, not by fewest hits left.
#   V(c) = 10 x targets + plain pieces in the area A(c); S(goal) = best V of its candidate cells; the goal with the highest S wins; ties: the goal with the MOST hits left, then the nearest; within the goal the
#   cell with the highest V (ties: nearest, top-most, left-most). A plain Crane's area is its landing cell only; a carried row / column Rocket covers its row / column; a carried Firecracker the 3x3.
#   An unfreed fragment still comes first (PROVISIONAL, OQ-279 (a)). Coordinates are (x, y). 9x9 boards, all playable, plain pieces elsewhere, a 12-colour palette so no match forms.
# NEW / CHANGED API (tests/API_CONTRACT.md section 50.1):
#   CraneBlastValue.value(board, landing, carried) -> int   now 10 x T + P (was T). carried "" = a plain Crane (area = the landing cell), "rocket_row", "rocket_col", "firecracker".
#   CraneTargeting.plan(board, start, exclude, avoid, carried) -> Dictionary   READ ONLY, no random draw: {"cell": Vector2i, "goal": String (obstacle id, "fragment" or ""), "hits_left": int (of that goal),
#       "value": int (V of the cell), "goal_scores": Dictionary goal id -> best V, "tie": "none"|"hits_left"|"distance"|"position", "old_rule_pick": Vector2i (what the 14 Dec 2026 rule would pick)}.
#       CraneTargeting.choose(...) keeps its signature and returns plan(...).cell.
# Tests 3 to 5 are the old IR-49 boards CS-4, CS-5 and CS-6 recomputed (the old test file test_crane_blast_value_ir49.gd carries the same boards with the new expectations).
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


# ---------------------------------------------------------------- 1 plain Crane, two goals

func test_IR196_T1_plain_crane_two_goals_ties_go_to_the_goal_with_most_hits_left() -> void:
	var board: BoardModel = _blank()
	BB.put(board, "RC", [[4, 4]])
	_brambles(board, [[6, 4], [1, 7]], 3)
	board.add_content("OB07", 4, 3, 1)
	board.goals = ["OB07", "OB02"]
	var t: Variant = track(board, [obstacle_goal("OB07", 1), obstacle_goal("OB02", 2)])
	var events: Array[BoardEvent] = MatchResolver.tap(board, Vector2i(4, 4))
	assert_eq(EV.cells_of(events, "crane_target"), [Vector2i(6, 4)], "all three cells score 10; brambles have 6 hits left against 1; nearest bramble (2.00 against 4.24). Old rule: the creature at (4,3)")
	assert_eq(board.content_hp(6, 4), 2, "layers 3 -> 2")
	assert_eq(board.content_hp(1, 7), 3, "the other bramble is untouched")
	assert_eq(board.content_hp(4, 3), 1, "the creature is untouched")
	assert_eq(units(t, 0), 0, "creature goal 0/1")


# ---------------------------------------------------------------- 2 Level 11 shape (plain Crane, shrine 2 hits left against 58 bramble hits)

func test_IR196_T2_level_11_plain_crane_goes_to_the_brambles_not_the_shrine() -> void:
	var att: LevelAttempt = LevelLoader.load_file("res://levels/level_011.json", {"seed": 1})
	var board: BoardModel = att.board
	board.moves = maxi(board.moves, 5)
	board.set_piece(4, 6, "crane", "R")
	var events: Array[BoardEvent] = MatchResolver.tap(board, Vector2i(4, 6))
	var target: Array = EV.cells_of(events, "crane_target")
	assert_eq(target.size(), 1, "one Crane flight")
	if target.size() != 1:
		return
	var c: Vector2i = target[0]
	assert_false(c.x >= 3 and c.x <= 4 and c.y >= 2 and c.y <= 3, "not a shrine cell, got %s (the shrine has 2 hits left, the brambles 58)" % c)
	assert_eq(c, Vector2i(2, 6), "the bramble cells (2,6), (6,6) and (4,8) are all 2.00 away: top-most then left-most is (2,6)")
	assert_eq(board.content_hp(2, 6), 1, "bramble hp 2 -> 1")
	assert_eq(board.content_hp(3, 2), 2, "the shrine keeps hp 2 and is not hit")


func test_IR196_T2b_the_plan_names_the_goal_the_tie_and_the_old_rule_pick() -> void:
	var att: LevelAttempt = LevelLoader.load_file("res://levels/level_011.json", {"seed": 1})
	var board: BoardModel = att.board
	board.set_piece(4, 6, "crane", "R")
	var p: Dictionary = _plan(board, Vector2i(4, 6))
	if p.is_empty():
		return
	assert_eq(p.cell, Vector2i(2, 6))
	assert_eq(String(p.goal), "OB02", "the bramble goal")
	assert_eq(int(p.hits_left), 58, "58 bramble hits left")
	assert_eq(int(p.value), 10)
	assert_eq(String(p.tie), "hits_left", "the goals tied on the score and hits left decided")
	var scores: Dictionary = p.goal_scores
	assert_eq(int(scores.get("OB02", -1)), 10)
	assert_eq(int(scores.get("OB05", -1)), 10)
	var old: Vector2i = p.old_rule_pick
	assert_true(old.x >= 3 and old.x <= 4 and old.y >= 2 and old.y <= 3, "the 14 Dec rule would have chosen a shrine cell, got %s" % old)
	assert_eq(old, Vector2i(4, 3), "the nearest shrine cell to (4,6) (3.00)")
	assert_ne(p.cell, old, "and the new choice differs from it")


# ---------------------------------------------------------------- 3 carried row Rocket, the old CS-4 board

func _cs4() -> BoardModel:
	var board: BoardModel = _blank()
	board.goals = ["OB07", "OB02"]
	board.add_content("OB07", 1, 1, 1)
	board.add_content("OB07", 1, 6, 1)
	_brambles(board, [[6, 1], [7, 1], [8, 6]])
	return board


func test_IR196_T3_carried_row_rocket_cs4_values_and_landing() -> void:
	var board: BoardModel = _cs4()
	BB.put(board, "RC", [[4, 4]])   # the Crane that will be at (4,4) after the swap; values read before the swap
	BB.put(board, "Y-", [[3, 4]])
	assert_eq(CraneBlastValue.value(board, Vector2i(1, 1), "rocket_row"), 36, "row 1 = creature + 2 brambles = 3 targets, 6 plain pieces")
	assert_eq(CraneBlastValue.value(board, Vector2i(1, 6), "rocket_row"), 27, "row 6 = creature + bramble (8,6) = 2 targets, 7 plain pieces")
	assert_eq(CraneBlastValue.value(board, Vector2i(6, 1), "rocket_row"), 36)
	assert_eq(CraneBlastValue.value(board, Vector2i(7, 1), "rocket_row"), 36)
	assert_eq(CraneBlastValue.value(board, Vector2i(8, 6), "rocket_row"), 27)


func test_IR196_T3_carried_row_rocket_cs4_lands_on_the_bramble_nearest_the_crane() -> void:
	var board: BoardModel = _cs4()
	var t: Variant = track(board, [obstacle_goal("OB07", 2), obstacle_goal("OB02", 3)])
	var events: Array[BoardEvent] = _carry(board, "Y-")
	assert_eq(EV.cells_of(events, "crane_target"), [Vector2i(6, 1)], "S(creature) = S(bramble) = 36; brambles have 3 hits left against 2; (6,1) 3.61 beats (7,1) 4.24. Old rule: (1,1)")
	assert_eq(units(t, 0), 1, "creature goal 1/2 (row 1 fires)")
	assert_eq(units(t, 1), 2, "bramble goal 2/3 (same result as the old rule)")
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
	BB.put(board, "RC", [[3, 4]])
	BB.put(board, "Y|", [[4, 4]])
	assert_eq(CraneBlastValue.value(board, Vector2i(0, 0), "rocket_col"), 26, "column 0 = bramble (0,0) + the 1x2 pillar once = 2 targets, 6 plain")
	assert_eq(CraneBlastValue.value(board, Vector2i(0, 6), "rocket_col"), 26)
	assert_eq(CraneBlastValue.value(board, Vector2i(7, 0), "rocket_col"), 16, "column 7 = the 1x3 pillar once, 6 plain (the pillar's other cells are not plain)")
	assert_lte(CraneBlastValue.value(board, Vector2i(3, 8), "rocket_col"), 18, "column 3: 1 target, at most 8 plain")
	assert_gte(CraneBlastValue.value(board, Vector2i(3, 8), "rocket_col"), 10, "column 3: at least one target")


func test_IR196_T4_carried_column_rocket_cs5_lands_on_the_bramble_and_fires_column_0() -> void:
	var board: BoardModel = _cs5()
	var t: Variant = track(board, [obstacle_goal("OB06", 2), obstacle_goal("OB02", 3)])
	var events: Array[BoardEvent] = _carry(board, "Y|")
	assert_eq(EV.cells_of(events, "crane_target"), [Vector2i(0, 0)], "S(pillars) = S(brambles) = 26; brambles 3 hits left against 2 -> (0,0). Old rule: (0,6), same column")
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
	BB.put(board, "RC", [[3, 4]])
	BB.put(board, "Y-", [[4, 4]])
	assert_eq(CraneBlastValue.value(board, Vector2i(1, 1), "rocket_row"), 36, "row 1 = creature + 2 goo = 3 targets, 6 plain")
	assert_eq(CraneBlastValue.value(board, Vector2i(7, 6), "rocket_row"), 26, "row 6 = creature + goo (7,6) = 2 targets; the goo at (6,6) is under moss: not a target and not plain; 6 plain")
	var fresh: BoardModel = _cs6()
	track(fresh, [obstacle_goal("OB07", 2), obstacle_goal("OB10", 4)])
	var events: Array[BoardEvent] = _carry(fresh, "Y-")
	assert_eq(EV.cells_of(events, "crane_target"), [Vector2i(7, 1)], "S(creature) = S(goo) = 36; goo 4 hits left against 2 -> the goo cells; (7,1) 4.24 beats (8,1) 5.00. Old rule: (1,1)")
	assert_eq(fresh.content_hp(1, 1), 0, "creature freed by the row")
	assert_eq(fresh.underlay_hp(7, 1), 0, "row 1 goo removed")
	assert_eq(fresh.underlay_hp(8, 1), 0)
	assert_eq(fresh.content_hp(1, 6), 1, "the other creature is untouched")
	assert_eq(fresh.underlay_hp(7, 6), 1, "row 6 goo untouched")
	assert_eq(fresh.underlay_hp(6, 6), 1, "the goo under the moss is untouched")
	assert_eq(fresh.overlay_hp(6, 6), 1, "the non-goal moss at (6,6) is untouched, hp 1")


# ---------------------------------------------------------------- 6 dew against brambles (plain Crane)

## 9x9, all playable, dew goal 81 with the cells in `far_bare` plus nine corner cells bare (11 bare in all), four bramble cells carrying `bramble_hits` hits (hp 3 first), Crane at (4,4).
func _dew_board(bramble_hits: int) -> BoardModel:
	var board: BoardModel = BB.blank()
	board.palette = BB.spread_palette()
	var bare: Array = [Vector2i(1, 1), Vector2i(7, 7)]
	for c in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(8, 0), Vector2i(7, 0), Vector2i(8, 1), Vector2i(0, 8), Vector2i(1, 8), Vector2i(0, 7)]:
		bare.append(c)
	BB.dew_level(board, bare)
	BB.put(board, "GC", [[4, 4]])
	var left: int = bramble_hits
	for c in [Vector2i(4, 0), Vector2i(4, 8), Vector2i(0, 4), Vector2i(8, 4)]:
		var hp: int = mini(3, left)
		left -= hp
		if hp > 0:
			board.add_content("OB02", c.x, c.y, hp)
	board.goals = ["OB04", "OB02"]
	return board


func test_IR196_T6_dew_against_brambles_the_bigger_hits_left_wins_the_tie() -> void:
	var board: BoardModel = _dew_board(12)
	var t: Variant = track_dew(board, [obstacle_goal("OB04", 81), obstacle_goal("OB02", 4)])
	if t == null:
		return
	var events: Array[BoardEvent] = MatchResolver.tap(board, Vector2i(4, 4))
	assert_eq(EV.cells_of(events, "crane_target"), [Vector2i(4, 0)], "11 dew hits left against 12 bramble hits: the brambles; the four are 4.00 away: top-most (4,0). Old rule: dew")
	assert_false(BB.has_dew(board, 1, 1), "no dew landing")
	assert_eq(board.content_hp(4, 0), 2, "hp 3 -> 2")
	var ten: BoardModel = _dew_board(10)
	var t2: Variant = track_dew(ten, [obstacle_goal("OB04", 81), obstacle_goal("OB02", 4)])
	if t2 == null:
		return
	var e2: Array[BoardEvent] = MatchResolver.tap(ten, Vector2i(4, 4))
	assert_eq(EV.cells_of(e2, "crane_target"), [Vector2i(1, 1)], "10 bramble hits against 11 dew hits: the dew goal; (1,1) and (7,7) are 4.24 away: top-most (1,1)")
	assert_true(BB.has_dew(ten, 1, 1), "(1,1) gets dew")
	assert_eq(units(t2, 0), 71, "dew goal 71/81")


# ---------------------------------------------------------------- 7 drop item against a bramble

func test_IR196_T7_a_drop_item_landing_counts_as_one_target_and_the_goal_with_more_hits_left_wins() -> void:
	var board: BoardModel = _blank()
	BB.put(board, "RC", [[4, 4]])
	BB.put(board, "H", [[2, 2]])
	board.add_content("OB02", 6, 6, 2)
	board.goals = ["OB11", "OB02"]
	track(board, [obstacle_goal("OB11", 1), obstacle_goal("OB02", 1)])
	assert_eq(CraneBlastValue.value(board, Vector2i(2, 2), ""), 10, "the hatchling cell: one target (the landing collects it)")
	var events: Array[BoardEvent] = MatchResolver.tap(board, Vector2i(4, 4))
	assert_eq(EV.cells_of(events, "crane_target"), [Vector2i(6, 6)], "hatchling 1 hit left, bramble 2 -> the bramble. Old rule: the hatchling")
	assert_eq(board.content_hp(6, 6), 1, "layers 2 -> 1")
	assert_eq(board.collected_count("OB11"), 0)
	var other: BoardModel = _blank()
	BB.put(other, "RC", [[4, 4]])
	BB.put(other, "H", [[2, 2], [7, 1]])
	other.add_content("OB02", 6, 6, 1)
	other.goals = ["OB11", "OB02"]
	track(other, [obstacle_goal("OB11", 2), obstacle_goal("OB02", 1)])
	var e2: Array[BoardEvent] = MatchResolver.tap(other, Vector2i(4, 4))
	assert_eq(EV.cells_of(e2, "crane_target"), [Vector2i(2, 2)], "2 hatchlings to collect against a bramble with 1 hit left -> the hatchling goal; (2,2) is 2.83 away")
	assert_eq(other.collected_count("OB11"), 1, "collected")


# ---------------------------------------------------------------- 8 shrine and lantern

func test_IR196_T8_shrine_and_lantern_hits_left_decide_the_tie() -> void:
	# Shrine needing 3 R and 1 B (4 left) against brambles with 5 hits left: the brambles.
	var board: BoardModel = _blank()
	BB.put(board, "GC", [[4, 4]])
	BB.add_shrine(board, 1, 1, {"R": 3, "B": 1}, 2, 2, 2)
	board.add_content("OB02", 7, 7, 3)
	board.add_content("OB02", 7, 1, 2)
	board.goals = ["OB05", "OB02"]
	var events: Array[BoardEvent] = MatchResolver.tap(board, Vector2i(4, 4))
	assert_eq(EV.cells_of(events, "crane_target"), [Vector2i(7, 1)], "brambles 5 hits left > shrine 4; (7,1) and (7,7) are 4.24 away: top-most (7,1)")
	assert_eq(board.content_hp(7, 1), 1)
	assert_eq(BB.shrine_need(board, 1, 1, "R"), 3, "the shrine is untouched")
	# Brambles with 3 hits left against the shrine's 4: a shrine cell; the landing fills one piece of the colour needed most (R), hp unchanged.
	var b2: BoardModel = _blank()
	BB.put(b2, "GC", [[4, 4]])
	BB.add_shrine(b2, 1, 1, {"R": 3, "B": 1}, 2, 2, 2)
	b2.add_content("OB02", 7, 7, 3)
	b2.goals = ["OB05", "OB02"]
	var e2: Array[BoardEvent] = MatchResolver.tap(b2, Vector2i(4, 4))
	var landing: Array = EV.cells_of(e2, "crane_target")
	assert_eq(landing, [Vector2i(2, 2)], "shrine 4 > brambles 3; (2,2) is the nearest shrine cell (2.83)")
	assert_eq(BB.shrine_need(b2, 1, 1, "R"), 2, "the landing counts as one R: now 2 R and 1 B")
	assert_eq(BB.shrine_need(b2, 1, 1, "B"), 1)
	assert_eq(b2.content_hp(1, 1), 2, "hp unchanged (IR-55)")
	# Paper-screen lantern with screen hp 2 (3 hits left) against brambles with 2 hits left: the lantern, one screen hit.
	var b3: BoardModel = _blank()
	BB.put(b3, "GC", [[4, 4]])
	BB.add_lantern(b3, 2, 2, 2, "R")
	b3.add_content("OB02", 7, 7, 2)
	b3.goals = ["OB08", "OB02"]
	var e3: Array[BoardEvent] = MatchResolver.tap(b3, Vector2i(4, 4))
	assert_eq(EV.cells_of(e3, "crane_target"), [Vector2i(2, 2)], "lantern 2 + 1 = 3 > brambles 2")
	assert_eq(b3.content_hp(2, 2), 1, "one screen hit")


# ---------------------------------------------------------------- 9 a cell with two targets wins by value

func test_IR196_T9_a_cell_that_is_a_dew_target_and_a_bramble_top_layer_counts_two() -> void:
	var board: BoardModel = _blank()
	BB.dew_level(board, [Vector2i(6, 4), Vector2i(1, 1)])
	BB.put(board, "GC", [[4, 4]])
	board.add_content("OB02", 6, 4, 1)
	board.add_content("OB02", 2, 7, 1)
	board.goals = ["OB04", "OB02"]
	var t: Variant = track_dew(board, [obstacle_goal("OB04", 81), obstacle_goal("OB02", 2)])
	if t == null:
		return
	assert_eq(CraneBlastValue.value(board, Vector2i(6, 4), ""), 20, "dew target + bramble = two targets")
	assert_eq(CraneBlastValue.value(board, Vector2i(1, 1), ""), 10)
	assert_eq(CraneBlastValue.value(board, Vector2i(2, 7), ""), 10)
	var events: Array[BoardEvent] = MatchResolver.tap(board, Vector2i(4, 4))
	assert_eq(EV.cells_of(events, "crane_target"), [Vector2i(6, 4)], "V 20 beats every cell of 10, whatever the hits left of the two goals")
	assert_true(BB.has_dew(board, 6, 4), "the cell gets dew")
	assert_eq(board.content_hp(6, 4), 0, "and the bramble is removed")


# ---------------------------------------------------------------- 10 carried Firecracker, one goal

func test_IR196_T10_carried_firecracker_lands_where_the_three_by_three_is_worth_most_not_where_it_is_nearest() -> void:
	var board: BoardModel = _blank()
	_brambles(board, [[8, 3], [1, 7]])
	board.goals = ["OB02"]
	BB.put(board, "RC", [[4, 4]])
	BB.put(board, "YF", [[3, 4]])
	assert_eq(CraneBlastValue.value(board, Vector2i(8, 3), "firecracker"), 15, "area x 7-8, y 2-4 = 6 cells: 1 target + 5 plain")
	assert_eq(CraneBlastValue.value(board, Vector2i(1, 7), "firecracker"), 18, "3x3: 1 target + 8 plain")
	var live: BoardModel = _blank()
	_brambles(live, [[8, 3], [1, 7]])
	live.goals = ["OB02"]
	track(live, [obstacle_goal("OB02", 2)])
	var events: Array[BoardEvent] = _carry(live, "YF")
	assert_eq(EV.cells_of(events, "crane_target"), [Vector2i(1, 7)], "18 beats 15 although (8,3) is nearer (4.12 against 4.24). Old rule: (8,3)")


# ---------------------------------------------------------------- 11 carried Firecracker, cluster

func test_IR196_T11_carried_firecracker_cluster_lands_on_the_top_most_of_the_nearest_best_cells() -> void:
	var board: BoardModel = _blank()
	_brambles(board, [[1, 1], [2, 1], [1, 2], [7, 7]])
	board.goals = ["OB02"]
	var t: Variant = track(board, [obstacle_goal("OB02", 4)])
	var events: Array[BoardEvent] = _carry(board, "YF")
	assert_eq(EV.cells_of(events, "crane_target"), [Vector2i(2, 1)], "(1,1), (2,1) and (1,2) each cover all 3 cluster brambles (36); (2,1) and (1,2) are 3.61 away: top-most (2,1)")
	assert_eq(units(t, 0), 3, "one blast, 3 brambles gone")
	assert_eq(board.content_hp(7, 7), 1, "(7,7) is untouched")


# ---------------------------------------------------------------- 12 fragment first (unchanged, PROVISIONAL OQ-279 (a))

func test_IR196_T12_an_unfreed_fragment_still_comes_first_and_is_collected_never_destroyed() -> void:
	for token in ["Y-", "YF"]:
		var board: BoardModel = _blank()
		board.goals = ["fragment", "OB02"]
		BB.put(board, "Q", [[6, 2]])
		_brambles(board, [[0, 5], [4, 5], [8, 5], [3, 0], [5, 0]], 3)
		track(board, [obstacle_goal("OB11", 1, true), obstacle_goal("OB02", 5)])
		var events: Array[BoardEvent] = _carry(board, token)
		assert_eq(EV.cells_of(events, "crane_target"), [Vector2i(6, 2)], "%s: the fragment, although the brambles hold far more value" % token)
		assert_eq(board.collected_count("fragment"), 1, "%s: collected by the landing, never destroyed" % token)
	# A Firecracker whose 3x3 holds a second fragment item on another cell leaves it where it is.
	var two: BoardModel = _blank()
	two.goals = ["fragment", "OB02"]
	BB.put(two, "Q", [[6, 2], [7, 2]])
	_brambles(two, [[0, 5]])
	_carry(two, "YF")
	assert_eq(two.collected_count("fragment"), 1, "only the landing collects")
	assert_eq(BB.find_drop(two, "fragment").size(), 1, "the other fragment item is still on the board (it may have fallen a cell, it is never destroyed)")


# ---------------------------------------------------------------- 13 Crane + Crane

func test_IR196_T13_crane_crane_the_three_flights_spread_over_the_goals_as_hits_left_change() -> void:
	var board: BoardModel = _blank()
	BB.put(board, "RC", [[4, 4]])
	BB.put(board, "YC", [[4, 5]])
	_brambles(board, [[0, 0], [0, 1], [0, 2]])
	board.add_content("OB07", 8, 0, 1)
	board.add_content("OB07", 8, 1, 1)
	board.goals = ["OB02", "OB07"]
	track(board, [obstacle_goal("OB02", 3), obstacle_goal("OB07", 2)])
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(4, 5), Vector2i(4, 4))
	assert_eq(EV.cells_of(events, "crane_target"), [Vector2i(0, 2), Vector2i(0, 1), Vector2i(8, 1)],
		"Crane 1: tie -> brambles (3 > 2), nearest (0,2) 4.47; Crane 2 (leaves out (0,2)): hits tie 2 : 2, best cells (0,1) and (8,1) both 5.00 -> left-most (0,1); Crane 3: brambles 1, creatures 2 -> (8,1)")


# ---------------------------------------------------------------- 14 determinism and no random draw

func test_IR196_T14_the_same_board_gives_the_same_cell_and_plan_and_scoring_draws_nothing() -> void:
	var a: BoardModel = LevelLoader.load_file("res://levels/level_011.json", {"seed": 3}).board
	var b: BoardModel = LevelLoader.load_file("res://levels/level_011.json", {"seed": 3}).board
	a.set_piece(4, 6, "crane", "R")
	b.set_piece(4, 6, "crane", "R")
	var before: int = R8.model_hash(a)
	var pa: Dictionary = _plan(a, Vector2i(4, 6))
	var pb: Dictionary = _plan(b, Vector2i(4, 6))
	assert_eq(R8.model_hash(a), before, "scoring changes nothing, not even the random generator's state")
	assert_eq(pa, pb, "the same board and seed give the same plan")
	var ea: Array[BoardEvent] = MatchResolver.tap(a, Vector2i(4, 6))
	var eb: Array[BoardEvent] = MatchResolver.tap(b, Vector2i(4, 6))
	assert_eq(EV.cells_of(ea, "crane_target"), EV.cells_of(eb, "crane_target"), "the same cell twice")
	for carried in ["rocket_row", "rocket_col", "firecracker"]:
		var s: int = a.rng.state
		CraneBlastValue.value(a, Vector2i(4, 4), carried)
		assert_eq(a.rng.state, s, "CraneBlastValue.value draws nothing (%s)" % carried)


# ---------------------------------------------------------------- 15 log fields and the old rule pick

func test_IR196_T15_old_rule_pick_is_computed_for_the_log_only_and_never_moves_the_crane() -> void:
	var board: BoardModel = LevelLoader.load_file("res://levels/level_011.json", {"seed": 1}).board
	board.set_piece(4, 6, "crane", "R")
	var p: Dictionary = _plan(board, Vector2i(4, 6))
	if p.is_empty():
		return
	for key in ["cell", "goal", "hits_left", "value", "goal_scores", "tie", "old_rule_pick"]:
		assert_true(p.has(key), "the plan has '%s' (IR-192, IR-196 (11))" % key)
	assert_true(["none", "hits_left", "distance", "position"].has(String(p.get("tie", ""))), "tie is one of none, hits_left, distance, position")
	var events: Array[BoardEvent] = MatchResolver.tap(board, Vector2i(4, 6))
	assert_eq(EV.cells_of(events, "crane_target"), [p.cell], "the flight goes to the plan's cell, not to old_rule_pick")
	assert_ne(EV.cells_of(events, "crane_target")[0], p.old_rule_pick, "the Crane did not go where the old rule would have sent it")


# ---------------------------------------------------------------- the value function itself

func test_IR196_V_a_plain_crane_area_is_its_cell_only_and_a_row_rocket_counts_plain_pieces() -> void:
	var board: BoardModel = _blank()
	_brambles(board, [[6, 4]])
	board.goals = ["OB02"]
	assert_eq(CraneBlastValue.value(board, Vector2i(6, 4), ""), 10, "a plain Crane on a bramble: one target, no plain piece beside it counted")
	assert_eq(CraneBlastValue.value(board, Vector2i(6, 4), "rocket_row"), 18, "row 4: 1 target + 8 plain pieces")
	assert_eq(CraneBlastValue.value(board, Vector2i(6, 4), "rocket_col"), 18)
	assert_eq(CraneBlastValue.value(board, Vector2i(6, 4), "firecracker"), 18, "3x3: 1 target + 8 plain pieces")
	assert_eq(CraneBlastValue.value(board, Vector2i(0, 0), "firecracker"), 4, "a corner: 4 plain pieces and no target (area of 4 cells)")


func test_IR196_V_finished_goals_other_obstacles_and_fragments_are_not_targets() -> void:
	var board: BoardModel = _blank()
	_brambles(board, [[6, 4]])
	board.add_content("OB07", 5, 4, 1)   # an obstacle of no unfinished goal
	BB.put(board, "Q", [[7, 4]])          # a fragment item inside the area: never a target, never plain
	board.goals = ["OB02"]
	assert_eq(CraneBlastValue.value(board, Vector2i(6, 4), "rocket_row"), 10 + 6, "row 4: 1 target, the non-goal obstacle and the fragment are not plain (9 - 3 = 6 plain)")
