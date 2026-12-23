# GUT tests for the dew animation steps (IR-53 and IR-105 presentation, handoffs/crew-note-animation-playtest-17dec2026.md
# sections 2, 3, A). Pure logic. API: tests/API_CONTRACT.md section 35 (dew_given / gourd_opened steps, "with",
# AnimationSteps.start_times / play_order, total_duration). Check: run the GUT suite on res://tests/presentation.
extends GutTest

const API := preload("res://tests/helpers/anim_api.gd")
const BB := preload("res://tests/helpers/board_builder.gd")


func _ev(type: String, cells: Array = [], cell: Vector2i = Vector2i(-1, -1)) -> BoardEvent:
	var e: BoardEvent = BoardEvent.new(type)
	for c in cells:
		e.cells.append(c)
	e.cell = cell
	return e


func _dew(cell: Vector2i, source: String) -> BoardEvent:
	var e: BoardEvent = _ev("dew_given", [], cell)
	e.data = {"source": source}
	return e


func _goal_done(goal: int, id: String) -> BoardEvent:
	var e: BoardEvent = _ev("goal_done")
	e.data = {"goal": goal, "id": id, "fragment": false}
	return e


func _build(events: Array[BoardEvent]) -> Array[Dictionary]:
	var b: BoardModel = BB.blank(5, 5)
	return AnimationSteps.build(events, BoardSnapshot.piece_grid(b), b)


func _types(steps: Array[Dictionary]) -> Array:
	var out: Array = []
	for s in steps:
		out.append(s.type)
	return out


func _first(steps: Array[Dictionary], type: String, nth: int = 0) -> int:
	var seen: int = 0
	for i in range(steps.size()):
		if steps[i].type == type:
			if seen == nth:
				return i
			seen += 1
	return -1


func _starts(steps: Array[Dictionary]) -> Array:
	if not API.has_fn(API.STEPS, "start_times"):
		fail_test("AnimationSteps.start_times(steps) -> Array[float] is missing (API section 35)")
		return []
	return API.call_fn(API.STEPS, "start_times", [steps]) as Array


func _rocket_events() -> Array[BoardEvent]:
	return [
		_ev("rocket_fire", [Vector2i(0, 2), Vector2i(1, 2)], Vector2i(0, 2)),
		_ev("clear", [Vector2i(0, 2), Vector2i(1, 2)]),
		_dew(Vector2i(0, 2), "special"),
		_dew(Vector2i(1, 2), "special"),
		_ev("fall"),
		_ev("refill", [Vector2i(0, 0)]),
	]


# --- the new step types ---

func test_IR53_dew_given_step_carries_cell_and_source() -> void:
	var evs: Array[BoardEvent] = [_dew(Vector2i(3, 1), "match")]
	var steps: Array[Dictionary] = _build(evs)
	assert_eq(_types(steps), ["dew_given", "sync"], "a dew_given event makes one dew_given step")
	if steps[0].type != "dew_given":
		return
	assert_eq(steps[0].cell, Vector2i(3, 1))
	assert_eq(steps[0].source, "match")
	assert_true(float(steps[0].duration) >= 0.0)


func test_IR53_one_dew_step_per_source_keeps_its_source() -> void:
	var evs: Array[BoardEvent] = [_dew(Vector2i(0, 0), "match"), _dew(Vector2i(1, 0), "special"), _dew(Vector2i(2, 0), "gourd")]
	var steps: Array[Dictionary] = _build(evs)
	var sources: Array = []
	for s in steps:
		if s.type == "dew_given":
			sources.append(s.source)
	assert_eq(sources, ["match", "special", "gourd"])


func test_IR105_gourd_opened_step_carries_cell() -> void:
	var e: BoardEvent = _ev("gourd_opened", [], Vector2i(2, 2))
	var steps: Array[Dictionary] = _build([e] as Array[BoardEvent])
	assert_eq(_types(steps), ["gourd_opened", "sync"], "a gourd_opened event makes one gourd_opened step")
	if steps[0].type == "gourd_opened":
		assert_eq(steps[0].cell, Vector2i(2, 2))


func test_IR105_steps_keep_event_order_gourd_then_dews_then_fall() -> void:
	var evs: Array[BoardEvent] = [
		_ev("blast", [Vector2i(2, 2)], Vector2i(2, 2)),
		_ev("gourd_opened", [], Vector2i(2, 2)),
		_dew(Vector2i(2, 1), "gourd"),
		_dew(Vector2i(2, 3), "gourd"),
		_ev("fall"),
	]
	assert_eq(_types(_build(evs)), ["fire", "debris", "gourd_opened", "dew_given", "dew_given", "fall", "sync"])


# --- "together": a dew splash plays WITH the effect step that caused it ---

func test_IR53_special_dew_starts_with_the_fire_step_not_after() -> void:
	var steps: Array[Dictionary] = _build(_rocket_events())
	assert_eq(_types(steps), ["fire", "clear", "dew_given", "dew_given", "fall", "spawn", "sync"])
	var fire: int = _first(steps, "fire")
	for k in range(2):
		var d: int = _first(steps, "dew_given", k)
		assert_true(steps[d].has("with"), "dew step %d has a with" % k)
		assert_eq(int(steps[d].get("with", -9)), fire, "dew step %d plays with the fire step" % k)
	var st: Array = _starts(steps)
	if st.is_empty():
		return
	var d0: int = _first(steps, "dew_given", 0)
	assert_almost_eq(float(st[d0]), float(st[fire]), 0.0001, "the splash starts the moment the Rocket fires")
	# CHANGED 23 Dec 2026 (IR-180): the clear no longer waits for the whole fire step to end; each cell clears as the
	# effect passes it, so the clear plays WITH the fire (never before it starts). The dew still starts with the fire.
	var clear: int = _first(steps, "clear")
	assert_true(float(st[clear]) >= float(st[fire]) - 0.0001, "the clear never starts before the fire step")
	assert_true(float(st[clear]) <= float(st[fire]) + float(steps[fire].duration) + 0.0001, "the clear starts inside the fire step, not after it (IR-180)")


func test_IR53_match_dew_starts_with_its_clear_step() -> void:
	var evs: Array[BoardEvent] = [
		_ev("match", [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0)]),
		_ev("clear", [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0)]),
		_dew(Vector2i(1, 1), "match"),
		_ev("fall"),
	]
	var steps: Array[Dictionary] = _build(evs)
	var d: int = _first(steps, "dew_given")
	assert_eq(int(steps[d].get("with", -9)), _first(steps, "clear"), "a match's dew splashes with that match's clear")


func test_IR105_gourd_steps_play_with_the_special_that_opened_it() -> void:
	var evs: Array[BoardEvent] = [
		_ev("blast", [Vector2i(2, 2)], Vector2i(2, 2)),
		_ev("clear", [Vector2i(2, 2)]),
		_ev("gourd_opened", [], Vector2i(2, 2)),
		_dew(Vector2i(2, 1), "gourd"),
		_dew(Vector2i(2, 3), "special"),
		_ev("fall"),
	]
	var steps: Array[Dictionary] = _build(evs)
	var fire: int = _first(steps, "fire")
	assert_eq(int(steps[_first(steps, "gourd_opened")].get("with", -9)), fire, "gourd_opened with the blast")
	assert_eq(int(steps[_first(steps, "dew_given", 0)].get("with", -9)), fire, "gourd dew with the blast")
	assert_eq(int(steps[_first(steps, "dew_given", 1)].get("with", -9)), fire, "special dew with the blast")


func test_IR53_each_special_in_a_chain_splashes_with_its_own_fire() -> void:
	# Two specials fire one after another (Orb combo chain): each dew goes with the fire just before it.
	var evs: Array[BoardEvent] = [
		_ev("rocket_fire", [Vector2i(0, 0)], Vector2i(0, 0)),
		_ev("clear", [Vector2i(0, 0)]),
		_dew(Vector2i(0, 0), "special"),
		_ev("fall"),
		_ev("rocket_fire", [Vector2i(4, 4)], Vector2i(4, 4)),
		_ev("clear", [Vector2i(4, 4)]),
		_dew(Vector2i(4, 4), "special"),
		_ev("fall"),
	]
	var steps: Array[Dictionary] = _build(evs)
	assert_eq(int(steps[_first(steps, "dew_given", 0)].get("with", -9)), _first(steps, "fire", 0))
	assert_eq(int(steps[_first(steps, "dew_given", 1)].get("with", -9)), _first(steps, "fire", 1))


func test_IR53_with_always_points_to_an_earlier_step() -> void:
	var steps: Array[Dictionary] = _build(_rocket_events())
	var withs: int = 0
	for i in range(steps.size()):
		if steps[i].has("with"):
			withs += 1
			assert_true(int(steps[i].with) >= 0 and int(steps[i].with) < i, "step %d: with must be an earlier index" % i)
	assert_gt(withs, 0, "the dew steps carry a with")


func test_IR53_start_times_sequential_without_with() -> void:
	var evs: Array[BoardEvent] = [
		_ev("swap", [Vector2i(0, 0), Vector2i(1, 0)]),
		_ev("clear", [Vector2i(0, 0)]),
		_ev("fall"),
	]
	var steps: Array[Dictionary] = _build(evs)
	var st: Array = _starts(steps)
	if st.is_empty():
		return
	assert_eq(st.size(), steps.size(), "one start time per step")
	assert_almost_eq(float(st[0]), 0.0, 0.0001)
	assert_almost_eq(float(st[1]), AnimationSteps.SWAP, 0.0001)
	assert_almost_eq(float(st[2]), AnimationSteps.SWAP + AnimationSteps.CLEAR, 0.0001)


func test_IR53_total_duration_counts_together_steps_once() -> void:
	var steps: Array[Dictionary] = _build(_rocket_events())
	var st: Array = _starts(steps)
	if st.is_empty():
		return
	var latest: float = 0.0
	var summed: float = 0.0
	for i in range(steps.size()):
		latest = maxf(latest, float(st[i]) + float(steps[i].duration))
		summed += float(steps[i].duration)
	assert_almost_eq(AnimationSteps.total_duration(steps), latest, 0.0001, "total = the latest end time")
	if float(steps[_first(steps, "dew_given")].duration) > 0.0:
		assert_lt(AnimationSteps.total_duration(steps), summed, "a together step adds no time of its own")


func test_IR53_play_order_puts_the_splash_right_after_its_fire() -> void:
	var steps: Array[Dictionary] = _build(_rocket_events())
	if not API.has_fn(API.STEPS, "play_order"):
		fail_test("AnimationSteps.play_order(steps) -> Array[int] is missing (API section 35)")
		return
	var order: Array = API.call_fn(API.STEPS, "play_order", [steps]) as Array
	assert_eq(order.size(), steps.size(), "every step is played once")
	# CHANGED 23 Dec 2026 (IR-180): the clear (1) now starts with the fire (0) and both dews (2, 3), so all start
	# together. Still true: the fire plays first, both dews come before the fall (4), and the sync (6) is last.
	assert_eq(order[0], 0, "the fire plays first")
	assert_lt(order.find(2), order.find(4), "dew 0 plays before the fall")
	assert_lt(order.find(3), order.find(4), "dew 1 plays before the fall")
	assert_eq(order[order.size() - 1], 6, "the sync is last")


# --- goal_done waits for the dew (requirement c) ---

func test_IR56_goal_done_step_comes_after_every_dew_step_before_it() -> void:
	var evs: Array[BoardEvent] = [
		_ev("rocket_fire", [Vector2i(0, 2), Vector2i(1, 2)], Vector2i(0, 2)),
		_ev("clear", [Vector2i(0, 2), Vector2i(1, 2)]),
		_dew(Vector2i(0, 2), "special"),
		_dew(Vector2i(1, 2), "special"),
		_goal_done(0, "OB04"),
		_ev("fall"),
		_ev("refill", [Vector2i(0, 0)]),
		_ev("win"),
	]
	var steps: Array[Dictionary] = _build(evs)
	var g: int = _first(steps, "goal_done")
	assert_true(g > _first(steps, "dew_given", 1), "goal_done is after the last dew_given")
	var st: Array = _starts(steps)
	if st.is_empty():
		return
	for k in range(2):
		var d: int = _first(steps, "dew_given", k)
		assert_true(float(st[g]) >= float(st[d]) + float(steps[d].duration) - 0.0001,
			"goal_done starts only after dew %d has finished drawing" % k)
	assert_true(_first(steps, "outcome") > g, "the win outcome is after goal_done")


func test_IR56_goal_done_after_gourd_dew_too() -> void:
	var evs: Array[BoardEvent] = [
		_ev("blast", [Vector2i(2, 2)], Vector2i(2, 2)),
		_ev("gourd_opened", [], Vector2i(2, 2)),
		_dew(Vector2i(2, 1), "gourd"),
		_goal_done(0, "OB04"),
	]
	var steps: Array[Dictionary] = _build(evs)
	assert_true(_first(steps, "goal_done") > _first(steps, "dew_given"))


# --- the final sync is never dropped (requirement d) ---

func test_IR56_steps_always_end_with_sync() -> void:
	var lists: Array = []
	lists.append([] as Array[BoardEvent])
	lists.append(_rocket_events())
	lists.append([_goal_done(0, "OB04")] as Array[BoardEvent])
	lists.append([_goal_done(0, "OB04"), _ev("win")] as Array[BoardEvent])
	lists.append([_dew(Vector2i(0, 0), "match"), _goal_done(0, "OB04"), _ev("win")] as Array[BoardEvent])
	lists.append([_ev("fail")] as Array[BoardEvent])
	lists.append([_ev("gourd_opened", [], Vector2i(1, 1))] as Array[BoardEvent])
	var finale: Array[BoardEvent] = [_ev("win")]
	var made: BoardEvent = _ev("special_created", [], Vector2i(1, 1))
	made.kind = "rocket_row"
	made.data = {"finale": true}
	finale.append(made)
	finale.append(_ev("rocket_fire", [Vector2i(1, 1)], Vector2i(1, 1)))
	lists.append(finale)
	for i in range(lists.size()):
		var steps: Array[Dictionary] = _build(lists[i] as Array[BoardEvent])
		assert_eq(String(steps.back().type), "sync", "list %d ends with sync" % i)
		assert_eq(_types(steps).count("sync"), 1, "list %d has exactly one sync" % i)
		assert_eq(float(steps.back().duration), 0.0, "the sync takes no time")


func test_IR56_sync_is_after_every_dew_and_goal_step() -> void:
	var evs: Array[BoardEvent] = [_dew(Vector2i(0, 0), "match"), _goal_done(0, "OB04"), _ev("win")]
	var steps: Array[Dictionary] = _build(evs)
	assert_eq(_types(steps), ["dew_given", "goal_done", "outcome", "sync"])
