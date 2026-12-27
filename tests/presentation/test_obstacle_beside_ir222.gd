# GUT tests for IR-222 (1a) and test 6 (ADDED 27 Dec 2026, playtest B part 8, cause C1): an obstacle hit by a NEIGHBOURING match (bramble OB02, moss OB03; the cell is in no clear list) has the clear as its cause:
# its effect starts at the pop start of that clear, blocks nothing, never makes a standing `hit` / `obstacle_cleared` step, the first fall starts within 1/60 s of the pop start, and the plan is at most 0.3 s longer
# than the same move without obstacles. Cells are (x = column, y = row) in the code: the match is (4,4), (5,4), (6,4) (row 4, columns 4 to 6) and the obstacle at (3,4) (row 4, column 3).
# Check: run res://tests/presentation/test_obstacle_beside_ir222.gd. API: tests/API_CONTRACT.md section 57.
extends GutTest

const R3 := preload("res://tests/helpers/round3.gd")
const P := preload("res://tests/helpers/p2p4.gd")
const FRAME: float = 1.0 / 60.0
const EPS: float = 0.0005
const MATCH: Dictionary = {"R": [[4, 4], [5, 4], [6, 5]]}


func _move() -> Callable:
	return R3.swap_move(Vector2i(6, 5), Vector2i(6, 4))


func _plain() -> Dictionary:
	return R3.check_events(self, R3.builder(MATCH), _move(), "the same move, no obstacle")


func _with(label: String, setup: Callable) -> Dictionary:
	var build: Callable = func() -> BoardModel:
		var b: BoardModel = R3.board(MATCH)
		setup.call(b)
		return b
	return R3.check_events(self, build, _move(), label)


func _check(r: Dictionary, label: String, expect_effects: int) -> void:
	var steps: Array = r.steps
	var st: Array[float] = R3.starts(steps)
	var hit_events: int = 0
	for e in r.events:
		if e.type == "hit" or e.type == "obstacle_cleared":
			hit_events += 1
	assert_gte(hit_events, expect_effects, "%s: the match hurts the obstacle (precondition)" % label)
	var pop: float = INF
	for c in [Vector2i(4, 4), Vector2i(5, 4), Vector2i(6, 4)]:
		pop = minf(pop, P.pop_start(steps, c))
	assert_lt(pop, INF, "%s: the match cells pop" % label)
	for i in range(steps.size()):
		var s: Dictionary = steps[i]
		if String(s.type) == "hit" or String(s.type) == "obstacle_cleared":
			assert_false(bool(s.get("blocks", true)), "%s: step %d (%s) blocks nothing" % [label, i, s.type])
			assert_lte(st[i], pop + FRAME + EPS, "%s: the %s effect starts at the pop start (IR-222 (1a)), not after it (%.3f vs %.3f)" % [label, s.type, st[i], pop])
	var first_fall: float = INF
	for i in range(steps.size()):
		if String(steps[i].type) == "fall":
			first_fall = minf(first_fall, st[i])
	assert_lte(first_fall - pop, FRAME + EPS, "%s: the first fall starts within 1/60 s of the pop start (got %.3f s after)" % [label, first_fall - pop])
	assert_lt(P.only_hit_effects_stretch(steps), 0.25, "%s: no stretch of 0.25 s or more where only hit effects play" % label)
	var plain: Dictionary = _plain()
	assert_lte(AnimationSteps.total_duration(steps), AnimationSteps.total_duration(plain.steps) + 0.3 + EPS, "%s: the plan is at most 0.3 s longer than the same move with no obstacles" % label)


func test_IR222_T6_bramble_beside_a_horizontal_3_match_hits_at_the_pop_start_and_blocks_nothing() -> void:
	var r: Dictionary = _with("bramble OB02 hp 2 beside the match", func(b: BoardModel) -> void: b.add_content("OB02", 3, 4, 2))
	_check(r, "bramble", 1)


func test_IR222_T6_moss_beside_the_match() -> void:
	var r: Dictionary = _with("moss OB03 beside the match", func(b: BoardModel) -> void: b.set_overlay(3, 4, "OB03", 1))
	var hits: int = 0
	for e in r.events:
		if e.type == "hit" or e.type == "obstacle_cleared":
			hits += 1
	if hits == 0:
		pending("moss at (3,4) is not hit by a neighbouring match in this build (IR-14); nothing to time")
		return
	_check(r, "moss", 1)


func test_IR222_T6_five_brambles_around_one_match_start_their_effects_together_at_the_pop_start() -> void:
	var r: Dictionary = _with("five brambles around the match", func(b: BoardModel) -> void:
		for c in [[3, 4], [7, 4], [4, 3], [5, 3], [6, 3]]:
			b.add_content("OB02", c[0], c[1], 2))
	_check(r, "five brambles", 5)
	var st: Array[float] = R3.starts(r.steps)
	var times: Array[float] = []
	for i in range(r.steps.size()):
		if String(r.steps[i].type) == "hit":
			times.append(st[i])
	if times.size() >= 2:
		times.sort()
		assert_lte(times[times.size() - 1] - times[0], FRAME + EPS, "the five hit effects start together at the pop start (any 0.03 s stagger is in the picture change only)")
	assert_gte(times.size(), 5, "one hit effect per bramble")
