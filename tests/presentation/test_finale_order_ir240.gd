# GUT tests for IR-240, IR-241, IR-242 (NEW 28 Dec 2026, owner playtest 27 Dec 2026 section 2; PRESENTATION ONLY; stagger 0.15 s and "no finale exception" PROVISIONAL, OQ-322 (a), (b), (c)).
# IR-240: the first finale Rocket appears only after the winning move has fully settled (no step of the move still running, nothing moving, no empty cell under a piece).
# IR-241: Rockets appear one by one 0.15 s apart (`finale` "special" steps, `appear_at`), each fires after the previous fire's falls have landed (a `fall` or `spawn` stage between two
#   finale `rocket_fire` steps, landing before the next fire starts); FinalePlan.build(n) gives gap 0.15 (or less when 2.25 s needs it), strictly increasing `fire_starts`, each fire at or after its own appearance.
# IR-242: no cell a finale Rocket clears is empty for over 0.25 s from its pop start (IR-233 measure, tests/helpers/fuzz_plan.gd measure()).
# NEW API: none beyond the plan keys that exist; the plan must now hold a fall stage between two finale fires and spread the fires out (src/presentation/finale_plan.gd, animation_steps.gd retime_finale).
# Check: run res://tests/presentation/test_finale_order_ir240.gd. API notes: tests/API_CONTRACT.md section 60.
extends GutTest

const FG := preload("res://tests/helpers/frame_gate.gd")
const FP := preload("res://tests/helpers/fuzz_plan.gd")
const PA := preload("res://tests/helpers/picture_api.gd")
const R3 := preload("res://tests/helpers/round3.gd")
const P := preload("res://tests/helpers/p2p4.gd")
const BB := preload("res://tests/helpers/board_builder.gd")
const FRAME: float = 1.0 / 60.0
const EPS: float = 0.0006
const GAP: float = 0.15
const EMPTY_LIMIT: float = 0.25

var _wins: Array[Dictionary] = []   # {level, left, steps, before, after, events}


func before_all() -> void:
	for level in [1, 2, 3]:
		var win: Dictionary = FG.find_win(level)
		if win.is_empty():
			continue
		var session: LevelSession = FG.session_before_win(level, win)
		var move: Dictionary = (win.moves as Array)[(win.moves as Array).size() - 1]
		var before: Dictionary = BoardSnapshot.piece_grid(session.board())
		var events: Array[BoardEvent] = session.tap(move.cell) if move.action == "tap" else session.swap(move.from, move.to)
		var steps: Array[Dictionary] = AnimationSteps.build(events, before, session.board(), 0)
		AnimationSteps.retime_finale(steps)
		_wins.append({"level": level, "left": int(win.left), "steps": steps, "before": before, "after": BoardSnapshot.piece_grid(session.board()), "events": events})


## Three row Rockets in different rows of a 9x9 board, so each clear has pieces above it that must fall.
func _three_rockets(seed_value: int = 1) -> Dictionary:
	return PA.finale_plan(func() -> BoardModel:
		var b: BoardModel = BB.blank(9, 9, seed_value)
		b.palette = BB.spread_palette()
		b.moves = 3
		return b, ["rocket_row", "rocket_row", "rocket_row"], [Vector2i(4, 6), Vector2i(4, 4), Vector2i(4, 2)])


func _appearances(steps: Array) -> Array[int]:
	var out: Array[int] = []
	for i in range(steps.size()):
		if steps[i].type == "special" and bool(steps[i].get("finale", false)):
			out.append(i)
	return out


func _fires(steps: Array) -> Array[int]:
	var out: Array[int] = []
	for i in range(steps.size()):
		if steps[i].type == "fire" and String(steps[i].get("name", "")) == "rocket_fire" and steps[i].has("finale_index"):
			out.append(i)
	return out


func test_IR240_precondition_the_bot_wins_levels_1_to_3_with_moves_left() -> void:
	assert_eq(_wins.size(), 3, "the bot found a win with a finale on levels 1, 2 and 3 (got %d)" % _wins.size())


# ---------------------------------------------------------------- IR-240
func test_IR240_T1_no_finale_rocket_appears_before_the_winning_move_has_settled() -> void:
	for w in _wins:
		var steps: Array = w.steps
		var app: Array[int] = _appearances(steps)
		assert_gt(app.size(), 0, "L%d: finale Rockets exist" % w.level)
		if app.is_empty():
			continue
		var st: Array[float] = R3.starts(steps)
		var settled: float = 0.0
		for i in range(app[0]):
			var ty: String = String(steps[i].type)
			if ty == "debris" or ty == "sync" or ty == "outcome":
				continue
			settled = maxf(settled, st[i] + float(steps[i].get("duration", 0.0)))
		assert_gte(st[app[0]], settled - EPS, "L%d: the first Rocket appears at %.3f s, the winning move's last step ends at %.3f s" % [w.level, st[app[0]], settled])


func test_IR240_T2_at_the_first_rockets_start_nothing_moves_and_no_cell_under_a_piece_is_empty() -> void:
	for w in _wins:
		var steps: Array = w.steps
		var app: Array[int] = _appearances(steps)
		if app.is_empty():
			continue
		var t: float = R3.starts(steps)[app[0]]
		var moving: Array = PA.moving_at(steps, t, w.before)
		assert_eq(moving.size(), 0, "L%d: no piece is moving when the first Rocket appears" % w.level)
		var standing: Dictionary = PA.board_at(steps, t, w.before)
		var holes: Array[String] = []
		for c in standing:
			var cell: Vector2i = c
			var y: int = cell.y + 1
			while w.before.has(Vector2i(cell.x, y)):
				if not standing.has(Vector2i(cell.x, y)):
					holes.append("%s empty under %s" % [str(Vector2i(cell.x, y)), str(cell)])
				y += 1
		assert_eq(holes.size(), 0, "L%d: empty cells under pieces at %.3f s: %s" % [w.level, t, "; ".join(holes.slice(0, 6))])


func test_IR240_T3_a_win_on_the_last_move_has_no_finale_and_no_wait() -> void:
	var p: Dictionary = FinalePlan.build(0)
	assert_false(bool(p.has_finale))
	assert_eq(float(p.end), 0.0)
	assert_eq((p.fire_starts as Array).size(), 0)


# ---------------------------------------------------------------- IR-241
func test_IR241_T1_three_rockets_appear_one_by_one_0_15_s_apart_on_their_own_cells() -> void:
	var p: Dictionary = _three_rockets()
	var app: Array[int] = _appearances(p.steps)
	assert_eq(app.size(), 3, "three finale Rocket pictures")
	if app.size() != 3:
		return
	var st: Array[float] = R3.starts(p.steps)
	var cells: Dictionary = {}
	for k in range(3):
		cells[p.steps[app[k]].cell] = true
		if k > 0:
			assert_almost_eq(st[app[k]] - st[app[k - 1]], GAP, FRAME, "Rocket %d appears 0.15 s after Rocket %d (got %.4f)" % [k + 1, k, st[app[k]] - st[app[k - 1]]])
	assert_eq(cells.size(), 3, "each Rocket sits on a different cell")
	for k in range(3):
		assert_almost_eq(float(p.steps[app[k]].get("appear_at", -1.0)), st[app[k]], EPS, "appear_at is the step's start")


func test_IR241_T1b_the_finale_plan_numbers_use_the_0_15_s_stagger_and_one_fire_after_another() -> void:
	var plan: Dictionary = FinalePlan.build(3)
	assert_almost_eq(float(plan.gap), GAP, EPS, "gap 0.15 s for 3 Rockets")
	var appear: Array = plan.appear_starts
	var fires: Array = plan.fire_starts
	assert_eq(fires.size(), 3)
	if fires.size() != 3 or appear.size() != 3:
		return
	for k in range(1, 3):
		assert_gt(float(fires[k]), float(fires[k - 1]), "fire %d starts after fire %d (not the same frame)" % [k + 1, k])
	for k in range(3):
		assert_gte(float(fires[k]), float(appear[k]) - EPS, "fire %d is not before its own appearance" % (k + 1))
	assert_eq(int(plan.coins), 35, "20 + 5 x 3")
	assert_lte(float(plan.end), 6.0 + EPS)


func test_IR241_T2_the_next_rocket_fires_only_after_the_last_landing_of_the_fall_before_it() -> void:
	var p: Dictionary = _three_rockets()
	var steps: Array = p.steps
	var fires: Array[int] = _fires(steps)
	assert_eq(fires.size(), 3, "three finale fires")
	if fires.size() != 3:
		return
	var st: Array[float] = R3.starts(steps)
	var pieces: Array[Dictionary] = P.falling_pieces(steps)
	for k in range(2):
		var landed: float = 0.0
		var falls: int = 0
		for pc in pieces:
			if int(pc.step) > fires[k] and int(pc.step) < fires[k + 1]:
				landed = maxf(landed, float(pc.land))
				falls += 1
		assert_gt(falls, 0, "a fall stage sits between fire %d and fire %d (pieces above the cleared row must land first)" % [k + 1, k + 2])
		assert_gte(st[fires[k + 1]], landed - EPS, "fire %d starts at %.3f s, before the last landing of fire %d's fall at %.3f s" % [k + 2, st[fires[k + 1]], k + 1, landed])
	# the board shown when Rocket 2 starts equals the board the logic holds after Rocket 1's settle: nothing moves, nothing is missing under a piece
	var t2: float = st[fires[1]]
	assert_eq(PA.moving_at(steps, t2 - 0.0001, p.before).size(), 0, "nothing moves just before Rocket 2 fires")


func test_IR241_T3_events_coins_and_final_board_equal_the_logic_only_result() -> void:
	var p: Dictionary = _three_rockets()
	var logic: BoardModel = BB.blank(9, 9, 1)
	logic.palette = BB.spread_palette()
	logic.moves = 3
	var logic_events: Array[BoardEvent] = MatchResolver.fire_finale(logic, ["rocket_row", "rocket_row", "rocket_row"], [Vector2i(4, 6), Vector2i(4, 4), Vector2i(4, 2)])
	assert_eq(BoardSnapshot.piece_grid(p.board), BoardSnapshot.piece_grid(logic), "same final board")
	assert_eq(p.events.size(), logic_events.size(), "same number of events")
	assert_eq(GoalTracker.win_coins(3), 35)
	var last: Dictionary = (p.steps as Array)[(p.steps as Array).size() - 1]
	assert_eq(last.type, "sync")
	assert_eq(last.get("grid", {}), BoardSnapshot.piece_grid(logic), "the plan ends on the logic board")


func test_IR241_T4_skip_during_rocket_2_gives_the_result_at_once_with_the_same_coins() -> void:
	var plan: Dictionary = FinalePlan.build(3)
	var t: float = float((plan.appear_starts as Array)[1]) + 0.05
	var s: Dictionary = FinalePlan.skip_at(plan, t)
	assert_almost_eq(float(s.result_at), t, EPS)
	assert_eq(int(s.coins), 35)
	assert_eq(int(s.fires_applied), 3)


func test_IR241_T5_ten_rockets_are_still_one_by_one_and_end_by_6_s_with_none_dropped() -> void:
	var plan: Dictionary = FinalePlan.build(10)
	var fires: Array = plan.fire_starts
	assert_eq(fires.size(), 10)
	assert_lte(float(plan.end), 6.0 + EPS, "the cap and Skip stay")
	for k in range(1, fires.size()):
		assert_gt(float(fires[k]), float(fires[k - 1]), "fire %d after fire %d" % [k + 1, k])
	assert_almost_eq(float(plan.gap), GAP, EPS, "ten Rockets still use the 0.15 s stagger (1.35 s in all)")


# ---------------------------------------------------------------- IR-242
func test_IR242_T1_a_finale_rocket_clearing_a_row_leaves_no_cell_empty_over_0_25_s() -> void:
	var p: Dictionary = PA.finale_plan(func() -> BoardModel:
		var b: BoardModel = BB.blank(9, 9, 3)
		b.palette = BB.spread_palette()
		b.moves = 1
		return b, ["rocket_row"], [Vector2i(4, 6)])
	var m: Dictionary = FP.measure(p.steps, p.before, BoardSnapshot.piece_grid(p.board))
	assert_lte(float(m.empty), EMPTY_LIMIT + 0.0005, "a cell stayed empty %.3f s at %s (%d cells over)" % [m.empty, str(m.empty_cell), m.empty_n])


func test_IR242_T2_two_finale_rockets_in_a_row_hold_the_limit_from_each_rockets_own_pop_start() -> void:
	var p: Dictionary = PA.finale_plan(func() -> BoardModel:
		var b: BoardModel = BB.blank(9, 9, 5)
		b.palette = BB.spread_palette()
		b.moves = 2
		return b, ["rocket_row", "rocket_row"], [Vector2i(4, 6), Vector2i(4, 3)])
	var m: Dictionary = FP.measure(p.steps, p.before, BoardSnapshot.piece_grid(p.board))
	assert_lte(float(m.empty), EMPTY_LIMIT + 0.0005, "a cell stayed empty %.3f s at %s (%d cells over; the wait between the fires is not empty time)" % [m.empty, str(m.empty_cell), m.empty_n])
	var fires: Array[int] = _fires(p.steps)
	assert_eq(fires.size(), 2, "two finale fires")


func test_IR242_T3_the_real_wins_of_levels_1_to_3_hold_the_limit_in_the_finale_too() -> void:
	for w in _wins:
		var m: Dictionary = FP.measure(w.steps, w.before, w.after)
		assert_lte(float(m.empty), EMPTY_LIMIT + 0.0005, "L%d: a cell stayed empty %.3f s at %s in the winning move plus finale" % [w.level, m.empty, str(m.empty_cell)])
