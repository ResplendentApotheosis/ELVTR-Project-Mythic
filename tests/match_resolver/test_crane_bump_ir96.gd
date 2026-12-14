# GUT tests for IR-96 (Crane bump, owner decision OQ-137..OQ-144, 5 Dec 2026): a swap that leaves a swapped Crane touching
# another Crane sets that Crane off, the carry passes on, each Crane then flies on its own. One test per spec case.
# Coordinates are (x, y). API: tests/API_CONTRACT.md section 23 (new event `crane_bump`). Check: run the GUT suite.
extends "res://tests/helpers/goal_test_base.gd"

const BOT_PATH: String = "res://tools/level_bot/bot_runner.gd"
const FLIGHT: Array = ["crane_target", "crane_takeoff", "crane_landing"]


## 9x9 blank board (unique fillers, 12-colour refills), `moves` moves, brambles (1 layer) on `bramble_cells`; goal OB02.
func _board(moves: int, bramble_cells: Array, layers: int = 1) -> BoardModel:
	var board: BoardModel = BB.blank()
	board.palette = BB.spread_palette()
	board.moves = moves
	for c in bramble_cells:
		board.add_content("OB02", int(c.x), int(c.y), layers)
	board.goals = ["OB02"]
	track(board, [obstacle_goal("OB02", bramble_cells.size())])
	return board


## The owner's example: A (1,4), B (2,4), plain Y (3,4), C (4,4); brambles (0,8), (8,0), (8,8).
func _example(moves: int = 10, extra_brambles: Array = []) -> BoardModel:
	var cells: Array = [Vector2i(0, 8), Vector2i(8, 0), Vector2i(8, 8)]
	cells.append_array(extra_brambles)
	var board: BoardModel = _board(moves, cells)
	BB.put(board, "RC", [[1, 4]])
	BB.put(board, "YC", [[2, 4]])
	BB.put(board, "Y", [[3, 4]])
	BB.put(board, "BC", [[4, 4]])
	return board


func _swap(board: BoardModel, from: Vector2i, to: Vector2i) -> Array[BoardEvent]:
	return MatchResolver.swap(board, from, to)


func _bumps(events: Array) -> Array:
	return EV.cells_of(events, "crane_bump")


func _bump_pairs(events: Array) -> Array:
	var out: Array = []
	for e in EV.of_type(events, "crane_bump"):
		out.append([e.cells[0], e.cells[1], int(e.data.get("step", -1))])
	return out


func test_IR96_owner_example_row_carries_and_flights_follow_list_order() -> void:
	var board: BoardModel = _example()
	var events: Array[BoardEvent] = _swap(board, Vector2i(4, 4), Vector2i(3, 4))
	assert_eq(EV.count(events, "invalid_swap"), 0, "accepted, never snapped back")
	assert_eq(board.moves, 9, "one move")
	assert_eq(_bump_pairs(events), [[Vector2i(3, 4), Vector2i(2, 4), 1], [Vector2i(2, 4), Vector2i(1, 4), 2]],
			"bump wave 3 -> 2 -> 1 with steps 1, 2 (cells = [from, own cell])")
	assert_eq(EV.cells_of(events, "crane_takeoff"), [Vector2i(3, 4), Vector2i(1, 4), Vector2i(2, 4)], "flights C, A, B (list order, OQ-141)")
	assert_eq(EV.cells_of(events, "crane_target"), [Vector2i(0, 8), Vector2i(8, 0), Vector2i(8, 8)])
	assert_eq(EV.cells_of(events, "crane_landing"), [Vector2i(0, 8), Vector2i(8, 0), Vector2i(8, 8)])
	assert_eq(EV.sequence(events, ["swap", "crane_bump"] + FLIGHT + ["win"]),
			["swap", "crane_bump", "crane_bump"] + FLIGHT + FLIGHT + FLIGHT + ["win"], "event order")
	var first_landing: int = EV.index_of(events, "crane_landing", 0)
	var second_target: int = EV.index_of(events, "crane_target", 1)
	assert_true(EV.index_after(events, "fall", first_landing) in range(first_landing + 1, second_target), "fall between flights")
	assert_true(EV.index_after(events, "refill", first_landing) in range(first_landing + 1, second_target), "refill between flights")
	assert_lt(EV.index_of(events, "swap"), EV.index_of(events, "crane_bump"), "swap first")
	assert_lt(EV.index_of(events, "crane_bump", 1), EV.index_of(events, "crane_target", 0), "bumps before the first flight")
	assert_eq(EV.count(events, "win"), 1)


func test_IR96_not_touching_makes_no_bump_even_diagonal() -> void:
	var board: BoardModel = _example()
	BB.put(board, ".", [[2, 4]])
	var events: Array[BoardEvent] = _swap(board, Vector2i(4, 4), Vector2i(3, 4))
	assert_eq(EV.count(events, "crane_bump"), 0, "plain piece between: no bump")
	assert_eq(EV.cells_of(events, "crane_takeoff"), [Vector2i(3, 4)], "only C flies")
	for diag in [Vector2i(2, 5), Vector2i(4, 3)]:
		var b: BoardModel = _example()
		BB.put(b, ".", [[1, 4], [2, 4]])
		BB.put(b, "RC", [[diag.x, diag.y]])
		var ev: Array[BoardEvent] = _swap(b, Vector2i(4, 4), Vector2i(3, 4))
		assert_eq(EV.count(ev, "crane_bump"), 0, "diagonal Crane at %s: no bump" % diag)
		assert_eq(EV.cells_of(ev, "crane_takeoff"), [Vector2i(3, 4)], "only C flies (diagonal %s)" % diag)
		assert_eq(b.get_kind(diag.x, diag.y), "crane", "the diagonal Crane stays (%s)" % diag)


func test_IR96_side_contact_and_carry_round_a_corner() -> void:
	var board: BoardModel = _board(10, [Vector2i(0, 8), Vector2i(8, 0), Vector2i(8, 8)])
	BB.put(board, "RC", [[4, 3]])   # A, next to B, diagonal to (3,4)
	BB.put(board, "YC", [[3, 3]])   # B, above (3,4)
	BB.put(board, "Y", [[3, 4]])
	BB.put(board, "BC", [[4, 4]])   # C
	var events: Array[BoardEvent] = _swap(board, Vector2i(4, 4), Vector2i(3, 4))
	assert_eq(_bump_pairs(events), [[Vector2i(3, 4), Vector2i(3, 3), 1], [Vector2i(3, 3), Vector2i(4, 3), 2]],
			"B bumped from above (step 1), A touches B (step 2)")
	assert_eq(EV.cells_of(events, "crane_takeoff"), [Vector2i(3, 4), Vector2i(3, 3), Vector2i(4, 3)], "C, then B, then A (left-most first)")
	assert_eq(EV.cells_of(events, "crane_target"), [Vector2i(0, 8), Vector2i(8, 0), Vector2i(8, 8)])
	assert_eq(EV.count(events, "win"), 1)


func test_IR96_match_first_then_bump() -> void:
	var board: BoardModel = _board(10, [Vector2i(0, 8), Vector2i(8, 8)])
	BB.put(board, "R", [[2, 4], [3, 4], [4, 5]])
	BB.put(board, "RC", [[4, 4]])   # C
	BB.put(board, "BC", [[5, 5]])   # B
	var events: Array[BoardEvent] = _swap(board, Vector2i(4, 5), Vector2i(4, 4))
	assert_eq(board.moves, 9)
	assert_eq(EV.count(events, "match"), 1, "the swapped R completes the R line")
	assert_eq(_bump_pairs(events), [[Vector2i(4, 5), Vector2i(5, 5), 1]], "B bumped from C's cell after the swap")
	assert_lt(EV.index_of(events, "match"), EV.index_of(events, "crane_bump"), "match first, then bump")
	assert_lt(EV.index_of(events, "crane_bump"), EV.index_of(events, "crane_target", 0), "bump before the flights")
	assert_eq(EV.cells_of(events, "crane_takeoff"), [Vector2i(4, 5), Vector2i(5, 5)], "C lifted by the match flies once, then B")
	assert_eq(EV.cells_of(events, "crane_target"), [Vector2i(0, 8), Vector2i(8, 8)])
	assert_eq(EV.count(events, "win"), 1)


func test_IR96_crane_plus_crane_next_to_a_third_crane() -> void:
	pending("ON HOLD: Crane bump with the 3-Crane flight is undecided (GDD row 166, OQ-166 / OQ-178). Not rewritten.")
	return
	var board: BoardModel = _board(10, [Vector2i(0, 0), Vector2i(8, 0), Vector2i(8, 8)])
	BB.put(board, "RC", [[4, 4], [4, 5], [4, 3]])   # P (4,4), Q (4,5), E (4,3)
	var events: Array[BoardEvent] = _swap(board, Vector2i(4, 5), Vector2i(4, 4))
	assert_eq(EV.count(events, "invalid_swap"), 0)
	assert_eq(board.moves, 9)
	assert_eq(_bump_pairs(events), [[Vector2i(4, 4), Vector2i(4, 3), 1]], "only E is bumped; no bump between the swapped pair")
	assert_eq(EV.cells_of(events, "crane_takeoff"), [Vector2i(4, 4), Vector2i(4, 5), Vector2i(4, 3)], "P, Q, then E (IR-27 order, bump after)")
	assert_eq(EV.cells_of(events, "crane_target"), [Vector2i(0, 0), Vector2i(8, 8), Vector2i(8, 0)])
	assert_eq(EV.count(events, "win"), 1)


func test_IR96_only_cranes_bump_and_are_bumped() -> void:
	for token in ["Y-", "YF", "O"]:
		var board: BoardModel = _board(10, [Vector2i(8, 8)])
		BB.put(board, token, [[2, 4]])
		BB.put(board, "Y", [[3, 4]])
		BB.put(board, "BC", [[4, 4]])
		var events: Array[BoardEvent] = _swap(board, Vector2i(4, 4), Vector2i(3, 4))
		assert_eq(EV.count(events, "crane_bump"), 0, "Crane next to %s: no bump" % token)
		assert_eq(EV.count(events, "rocket_fire") + EV.count(events, "blast") + EV.count(events, "orb_fire"), 0, "%s does not fire" % token)
		assert_eq(EV.cells_of(events, "crane_takeoff"), [Vector2i(3, 4)], "C flies alone (%s)" % token)
		assert_ne(board.get_kind(2, 4), "", "%s stays on the board" % token)
	var rev: BoardModel = _board(10, [Vector2i(8, 8)])
	BB.put(rev, "Y|", [[4, 4]])   # column Rocket: spec text says "fires along row 3" for (3,4), which is row 4 in (x, y) (question to rules-keeper)
	BB.put(rev, "Y", [[3, 4]])
	BB.put(rev, "BC", [[2, 4]])
	var ev: Array[BoardEvent] = _swap(rev, Vector2i(4, 4), Vector2i(3, 4))
	assert_eq(EV.count(ev, "crane_bump"), 0, "a Rocket does not bump a Crane")
	assert_eq(EV.cells_of(ev, "rocket_fire"), [Vector2i(3, 4)], "the Rocket fires from its cell after the swap (IR-39)")
	assert_eq(rev.get_kind(2, 4), "crane", "the Crane outside the Rocket's line stays")


func test_IR96_only_a_swap_bumps_not_tap_fall_or_made_crane() -> void:
	# Tap: Crane (4,4) next to Crane (5,4).
	var tap_board: BoardModel = _board(10, [Vector2i(8, 8)])
	BB.put(tap_board, "RC", [[4, 4], [5, 4]])
	var tap_events: Array[BoardEvent] = MatchResolver.tap(tap_board, Vector2i(4, 4))
	assert_eq(EV.count(tap_events, "crane_bump"), 0, "a tap does not bump")
	assert_eq(EV.cells_of(tap_events, "crane_takeoff"), [Vector2i(4, 4)], "only the tapped Crane flies")
	assert_eq(tap_board.get_kind(5, 4), "crane", "the other Crane stays")
	# Fall: Crane (4,3) falls into (4,4) next to Crane (5,4) when R (2,4),(3,4),(4,4) clears.
	var fall_board: BoardModel = _board(10, [Vector2i(8, 8)])
	BB.put(fall_board, "R", [[2, 4], [3, 4], [4, 5]])
	BB.put(fall_board, "RC", [[4, 3], [5, 4]])
	var fall_events: Array[BoardEvent] = _swap(fall_board, Vector2i(4, 5), Vector2i(4, 4))
	assert_eq(EV.count(fall_events, "match"), 1)
	assert_eq(EV.count(fall_events, "crane_bump"), 0, "a fall that puts a Crane next to a Crane does not bump")
	assert_eq(EV.count(fall_events, "crane_takeoff"), 0, "no Crane flew")
	assert_eq(fall_board.get_kind(4, 4), "crane", "the fallen Crane is next to the other one")
	assert_eq(fall_board.get_kind(5, 4), "crane")
	# A Crane made by a 2x2: Y at (1,2), (2,2), (1,3), Y swapped up (2,4)->(2,3); Crane (3,3) beside the new Crane.
	var made: BoardModel = _board(10, [Vector2i(8, 8)])
	BB.put(made, "Y", [[1, 2], [2, 2], [1, 3], [2, 4]])
	BB.put(made, "RC", [[3, 3]])
	var made_events: Array[BoardEvent] = _swap(made, Vector2i(2, 4), Vector2i(2, 3))
	assert_eq(board_kind_created(made_events), "crane", "the 2x2 makes a Crane (IR-40)")
	assert_eq(EV.count(made_events, "crane_bump"), 0, "a Crane made by a match does not bump")
	assert_eq(EV.count(made_events, "crane_takeoff"), 0, "no Crane flew")
	assert_eq(made.moves, 9)
	assert_eq(made.get_kind(3, 3), "crane", "the old Crane stays")


func board_kind_created(events: Array) -> String:
	var created: Array = EV.of_type(events, "special_created")
	return String(created[0].kind) if created.size() > 0 else ""


func test_IR96_combo_swap_still_bumps() -> void:
	var board: BoardModel = _board(10, [Vector2i(7, 8), Vector2i(6, 2)])
	BB.put(board, "RC", [[2, 6]])
	BB.put(board, "YF", [[2, 7]])
	BB.put(board, "BC", [[1, 7]])   # E
	var events: Array[BoardEvent] = _swap(board, Vector2i(2, 7), Vector2i(2, 6))
	assert_eq(board.moves, 9)
	assert_eq(_bump_pairs(events), [[Vector2i(2, 7), Vector2i(1, 7), 1]], "E bumped from the Crane's cell after the swap")
	assert_eq(EV.cells_of(events, "crane_target"), [Vector2i(7, 8), Vector2i(6, 2)], "combo Crane first, then E")
	assert_eq(EV.cells_of(events, "crane_takeoff"), [Vector2i(2, 7), Vector2i(1, 7)])
	assert_eq(EV.count(events, "blast"), 1, "the combo's one blast (IR-17)")
	var last_blast: int = EV.index_of(events, "blast", 0)
	assert_gt(EV.index_of(events, "crane_target", 1), last_blast, "E flies after the combo has finished")
	assert_eq(EV.count(events, "win"), 1)


func test_IR96_covered_crane_is_not_bumped_and_does_not_carry() -> void:
	var board: BoardModel = _example()
	board.set_overlay(2, 4, "OB03", 1)
	var events: Array[BoardEvent] = _swap(board, Vector2i(4, 4), Vector2i(3, 4))
	assert_eq(EV.count(events, "crane_bump"), 0, "B under moss is not bumped, so A is not reached")
	assert_eq(EV.cells_of(events, "crane_takeoff"), [Vector2i(3, 4)], "only C flies")
	assert_eq(board.overlay_hp(2, 4), 1, "the moss takes no hit from the bump")
	assert_eq(board.get_kind(2, 4), "crane", "B stays locked under the moss")
	assert_eq(board.get_kind(1, 4), "crane", "A stays")


func test_IR96_crane_plus_jade_orb_still_bumps() -> void:
	var board: BoardModel = _board(10, [Vector2i(8, 0)])
	BB.put(board, "R", [[0, 8], [2, 7], [2, 1], [6, 1]])
	BB.put(board, "Y", [[0, 0], [8, 6]])
	BB.put(board, "B", [[0, 6], [8, 3]])
	BB.put(board, "G", [[4, 0], [4, 8]])
	BB.put(board, "O", [[4, 5]])
	BB.put(board, "RC", [[4, 4]])   # C, dragged onto the Orb
	BB.put(board, "BC", [[3, 5]])   # E
	var events: Array[BoardEvent] = _swap(board, Vector2i(4, 4), Vector2i(4, 5))
	assert_eq(board.moves, 9)
	assert_eq(_bump_pairs(events), [[Vector2i(4, 5), Vector2i(3, 5), 1]], "bump read from the Crane's cell after the swap")
	var orb: BoardEvent = EV.of_type(events, "orb_fire")[0]
	assert_lt(EV.index_of(events, "crane_bump"), EV.index_of(events, "orb_fire"), "bump before the conversion")
	assert_eq(orb.cells.size() + 1, EV.count(events, "crane_takeoff"), "converted Cranes + E take off; C and the Orb are used up")
	var takeoffs: Array = EV.cells_of(events, "crane_takeoff")
	assert_eq(takeoffs[takeoffs.size() - 1], Vector2i(3, 5), "E fires last, after the converted Cranes")
	assert_false(takeoffs.has(Vector2i(4, 5)) or takeoffs.has(Vector2i(4, 4)), "swapped Crane never flies")


func test_IR96_last_move_flies_every_crane_before_the_win_or_fail() -> void:
	var board: BoardModel = _example(1)
	var events: Array[BoardEvent] = _swap(board, Vector2i(4, 4), Vector2i(3, 4))
	assert_eq(board.moves, 0)
	assert_eq(EV.cells_of(events, "crane_takeoff"), [Vector2i(3, 4), Vector2i(1, 4), Vector2i(2, 4)], "C, A, B all fly")
	assert_eq(EV.count(events, "fail"), 0, "no fail: the goals are done after the settle")
	assert_eq(EV.count(events, "win"), 1)
	assert_eq(MatchResolver.fire_finale(board).size(), 0, "0 finale Rockets")
	# A goal left over after the three landings: the fail comes only after all three have flown.
	var left: BoardModel = _example(1, [Vector2i(0, 0)])
	var ev: Array[BoardEvent] = _swap(left, Vector2i(4, 4), Vector2i(3, 4))
	assert_eq(EV.count(ev, "crane_takeoff"), 3, "all three still fly")
	assert_eq(EV.count(ev, "win"), 0)
	assert_eq(EV.count(ev, "fail"), 1)
	assert_gt(EV.index_of(ev, "fail"), EV.index_of(ev, "crane_landing", 2), "fail only after the last landing")


func test_IR96_board_edge_and_holes() -> void:
	# Edge: C at (0,4) after the swap; the Crane on the far side (8,4) is not touched (no wrap-around).
	var edge: BoardModel = _board(10, [Vector2i(6, 8)])
	BB.put(edge, "RC", [[1, 4], [8, 4]])
	BB.put(edge, "Y", [[0, 4]])
	var e1: Array[BoardEvent] = _swap(edge, Vector2i(1, 4), Vector2i(0, 4))
	assert_eq(EV.count(e1, "crane_bump"), 0, "no wrap-around")
	assert_eq(EV.cells_of(e1, "crane_takeoff"), [Vector2i(0, 4)], "only C flies")
	assert_eq(edge.get_kind(8, 4), "crane", "(8,4) stays")
	# A Crane above (0,4): bumped, step 1.
	var up: BoardModel = _board(10, [Vector2i(8, 8)])
	BB.put(up, "RC", [[1, 4], [0, 3]])
	BB.put(up, "Y", [[0, 4]])
	var e2: Array[BoardEvent] = _swap(up, Vector2i(1, 4), Vector2i(0, 4))
	assert_eq(_bump_pairs(e2), [[Vector2i(0, 4), Vector2i(0, 3), 1]], "touching from above: bumped")
	# A hole at (0,3) with a Crane beyond it at (0,2): nothing to bump, the carry never crosses the hole.
	var hole: BoardModel = _board(10, [Vector2i(8, 8)])
	BB.put(hole, "#", [[0, 3]])
	BB.put(hole, "RC", [[1, 4], [0, 2]])
	BB.put(hole, "Y", [[0, 4]])
	var e3: Array[BoardEvent] = _swap(hole, Vector2i(1, 4), Vector2i(0, 4))
	assert_eq(EV.count(e3, "crane_bump"), 0, "no bump across a hole")
	assert_eq(EV.cells_of(e3, "crane_takeoff"), [Vector2i(0, 4)], "only C flies")
	assert_eq(BB.find_kind(hole, "crane").size(), 1, "the Crane beyond the hole is still on the board (it may fall, not fly)")


func _bot_attempt(board: BoardModel, goals: Array) -> LevelAttempt:
	var a: LevelAttempt = LevelAttempt.new()
	a.level_id = 12
	a.board = board
	a.tracker = GoalTracker.new(goals, 12)
	board.goal_tracker = a.tracker
	a.tracker.attach(board)
	return a


func test_IR96_bot_bumps_when_its_swap_bumps_and_has_no_bump_code() -> void:
	if not ResourceLoader.exists(BOT_PATH):
		fail_test("LevelBot missing: " + BOT_PATH)
		return
	var source: String = FileAccess.get_file_as_string(BOT_PATH).to_lower()
	assert_false(source.contains("bump"), "no bump-seeking or bump-avoiding code in the bot (OQ-143)")
	var bot: GDScript = load(BOT_PATH)
	if not bot.has_script_method("choose_move"):
		fail_test("LevelBot.choose_move is missing")
		return
	for seed_value in range(12):
		var board: BoardModel = _board(10, [Vector2i(8, 8)])
		BB.put(board, "RC", [[3, 3], [3, 5], [5, 3], [5, 5], [4, 4]])
		var attempt: LevelAttempt = _bot_attempt(board, [obstacle_goal("OB02", 1)])
		var rng: RandomNumberGenerator = RandomNumberGenerator.new()
		rng.seed = seed_value
		var move: Dictionary = bot.call("choose_move", attempt, rng)
		if move.get("action", "") != "swap":
			continue
		var from: Vector2i = move["from"]
		var to: Vector2i = move["to"]
		var from_crane: bool = board.get_kind(from.x, from.y) == "crane"
		var to_crane: bool = board.get_kind(to.x, to.y) == "crane"
		if from_crane == to_crane:
			continue   # Crane + Crane or no Crane: not the case under test here
		var dest: Vector2i = to if from_crane else from
		var origin: Vector2i = from if from_crane else to
		var expected: bool = false
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = dest + d
			if n != origin and board.in_bounds(n.x, n.y) and board.get_kind(n.x, n.y) == "crane":
				expected = true
		var events: Array[BoardEvent] = MatchResolver.swap(board, from, to)
		assert_eq(EV.count(events, "crane_bump") > 0, expected, "seed %d: swap %s -> %s bumps iff the Crane lands next to a Crane" % [seed_value, from, to])
