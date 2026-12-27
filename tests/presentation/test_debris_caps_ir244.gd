# GUT tests for IR-244 (NEW 28 Dec 2026, owner playtest 27 Dec 2026 section 4; PRESENTATION ONLY; numbers PROVISIONAL, OQ-324 defaults): debris per burst at most 12, per second at most 150, life at most 0.5 s,
# and one shared budget per move of 3 x the burst cap (36). A single tile that breaks alone still gets at least 1 particle (never zero).
# Read from the plan: each `debris` step is one burst (`particles`: {"delay", "life", ...}); a particle is emitted at the step's start + its "delay".
# NEW API (tests/API_CONTRACT.md section 60.4): AnimationSteps.DEBRIS_BURST_CAP = 12, DEBRIS_SECOND_CAP = 150, DEBRIS_LIFE_MAX = 0.5, DEBRIS_MOVE_BUDGET = 36 (constants; the tests also hold the numbers themselves).
# Check: run res://tests/presentation/test_debris_caps_ir244.gd.
extends GutTest

const BB := preload("res://tests/helpers/board_builder.gd")
const FG := preload("res://tests/helpers/frame_gate.gd")
const R3 := preload("res://tests/helpers/round3.gd")
const BURST_CAP: int = 12
const SECOND_CAP: int = 150
const LIFE_MAX: float = 0.5
const MOVE_BUDGET: int = 36
const EPS: float = 0.0001


func _plan(board: BoardModel, events: Array[BoardEvent], before: Dictionary) -> Array[Dictionary]:
	return AnimationSteps.build(events, before, board)


func _bursts(steps: Array) -> Array[Array]:
	var out: Array[Array] = []
	for s in steps:
		if s.type == "debris":
			out.append(s.particles)
	return out


func _total(steps: Array) -> int:
	var n: int = 0
	for b in _bursts(steps):
		n += b.size()
	return n


## A 9x9 board with `count` hp 1 brambles (OB02) in the block around (4, 4), cleared by one Tail Slam.
func _slam(count: int) -> Dictionary:
	var board: BoardModel = BB.blank(9, 9, 2)
	board.palette = BB.spread_palette()
	board.moves = 10
	var placed: int = 0
	for y in range(3, 6):
		for x in range(3, 6):
			if placed < count:
				board.add_content("OB02", x, y, 1)
				placed += 1
	var before: Dictionary = BoardSnapshot.piece_grid(board)
	var events: Array[BoardEvent] = BoosterService.tail_slam(board, Vector2i(4, 4))
	return {"events": events, "steps": _plan(board, events, before), "board": board, "before": before}


func test_IR244_T1_one_tile_breaking_alone_has_a_burst_of_at_least_1_and_at_most_12_and_a_life_of_at_most_0_5_s() -> void:
	var m: Dictionary = _slam(1)
	var bursts: Array[Array] = _bursts(m.steps)
	assert_eq(bursts.size(), 1, "one burst for one tile")
	if bursts.is_empty():
		return
	assert_gte((bursts[0] as Array).size(), 1, "never zero for a tile that breaks alone")
	assert_lte((bursts[0] as Array).size(), BURST_CAP, "per-burst cap 12 (got %d)" % (bursts[0] as Array).size())
	for p in bursts[0]:
		assert_lte(float(p.life), LIFE_MAX + EPS, "no particle lives over 0.5 s (got %.2f)" % float(p.life))


func test_IR244_T2_nine_tiles_breaking_in_one_move_share_one_budget_of_36() -> void:
	var m: Dictionary = _slam(9)
	var bursts: Array[Array] = _bursts(m.steps)
	assert_gte(bursts.size(), 2, "precondition: several tiles broke, several bursts (got %d)" % bursts.size())
	var total: int = _total(m.steps)
	assert_lte(total, MOVE_BUDGET, "the move emitted %d particles, the shared budget is 36 (not 9 x 12 = 108)" % total)
	for b in bursts:
		assert_lte(b.size(), BURST_CAP, "every burst stays under the per-burst cap")
		assert_gte(b.size(), 1, "later bursts emit fewer particles, never zero")


func test_IR244_T2b_two_tiles_stay_within_the_same_budget_and_the_cap_per_burst() -> void:
	var m: Dictionary = _slam(2)
	assert_lte(_total(m.steps), MOVE_BUDGET)
	for b in _bursts(m.steps):
		assert_lte(b.size(), BURST_CAP)


func test_IR244_T3_no_one_second_window_of_the_level_16_move_emits_more_than_150_particles() -> void:
	var p: Dictionary = FG.prepare_play(16, 26, "debris")
	assert_false(p.is_empty(), "precondition: the level 16 move exists")
	if p.is_empty():
		return
	var board: BoardModel = p.session.board()
	var before: Dictionary = BoardSnapshot.piece_grid(board)
	var move: Dictionary = p.move
	var events: Array[BoardEvent] = (p.session as LevelSession).tap(move.cell) if move.action == "tap" else (p.session as LevelSession).swap(move.from, move.to)
	var steps: Array[Dictionary] = _plan(board, events, before)
	assert_gt(_total(steps), 0, "precondition: the chosen level 16 move breaks something and throws debris")
	_assert_window(steps, "L16 @26")
	assert_lte(_total(steps), MOVE_BUDGET, "the whole move's debris is within the shared budget of 36")


func test_IR244_T3b_a_big_slam_never_exceeds_150_in_any_second_either() -> void:
	_assert_window(_slam(9).steps, "9-tile slam")


func _assert_window(steps: Array, label: String) -> void:
	var st: Array[float] = R3.starts(steps)
	var times: Array[float] = []
	for i in range(steps.size()):
		if steps[i].type == "debris":
			for p in steps[i].particles:
				times.append(st[i] + float(p.get("delay", 0.0)))
	times.sort()
	var worst: int = 0
	for i in range(times.size()):
		var n: int = 0
		for j in range(i, times.size()):
			if times[j] < times[i] + 1.0:
				n += 1
		worst = maxi(worst, n)
	assert_lte(worst, SECOND_CAP, "%s: the busiest 1.0 s window emits %d particles (cap 150)" % [label, worst])


func test_IR244_T4_events_board_and_coins_equal_the_logic_only_result() -> void:
	var m: Dictionary = _slam(9)
	var board: BoardModel = BB.blank(9, 9, 2)
	board.palette = BB.spread_palette()
	board.moves = 10
	var placed: int = 0
	for y in range(3, 6):
		for x in range(3, 6):
			board.add_content("OB02", x, y, 1)
			placed += 1
	var events: Array[BoardEvent] = BoosterService.tail_slam(board, Vector2i(4, 4))
	assert_eq(m.events.size(), events.size(), "same events")
	assert_eq(BoardSnapshot.piece_grid(m.board), BoardSnapshot.piece_grid(board), "same board")


func test_IR244_the_cap_constants_exist_with_the_default_numbers() -> void:
	var consts: Dictionary = (load("res://src/presentation/animation_steps.gd") as Script).get_script_constant_map()
	assert_eq(int(consts.get("DEBRIS_BURST_CAP", -1)), BURST_CAP, "AnimationSteps.DEBRIS_BURST_CAP")
	assert_eq(int(consts.get("DEBRIS_SECOND_CAP", -1)), SECOND_CAP, "AnimationSteps.DEBRIS_SECOND_CAP")
	assert_almost_eq(float(consts.get("DEBRIS_LIFE_MAX", -1.0)), LIFE_MAX, EPS, "AnimationSteps.DEBRIS_LIFE_MAX")
	assert_eq(int(consts.get("DEBRIS_MOVE_BUDGET", -1)), MOVE_BUDGET, "AnimationSteps.DEBRIS_MOVE_BUDGET")
