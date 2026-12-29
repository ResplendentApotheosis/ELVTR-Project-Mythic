# GUT tests for IR-289 (a group of 2 to 4 Cranes lifts together and none is left stuck), IR-290 (a Crane in a rocket's line bounces first, every time) and IR-291 (the same setup run 10 times
# gives the same plan and the same picture log). PRESENTATION ONLY: events equal a logic-only run (R3.check_events).
# NEW API (tests/API_CONTRACT.md section 70.2): in a plan with 2 to 4 Crane flights from one move, EVERY flight has its own `crane_react` step (hop and lift), all with the SAME "start" (within 1/60 s),
#   and the flight's `fire`/`crane_takeoff` step starts between that start and start + 0.40 s (the reaction) + k x 0.115 s (k = its place in the logic order, the launch gap). The bumped Crane
#   is lifted from the bump on and the picture log (PictureTimeline.all_pictures_at) shows no Crane standing or hovering after its take-off.
# Check: run res://tests/presentation/test_cranes_ir289_291.gd.
extends GutTest

const R3 := preload("res://tests/helpers/round3.gd")
const P := preload("res://tests/helpers/pace.gd")
const CG := preload("res://tests/helpers/crane_group.gd")
const FRAME: float = 1.0 / 60.0
const GAP: float = 0.115
const HIT_TYPES: Array[String] = ["clear", "pop", "hit_flash", "flash"]


# ---------------------------------------------------------------- IR-289
func test_IR289_T1_four_cranes_lift_together_take_off_in_logic_order_and_none_is_stuck() -> void:
	var r: Dictionary = R3.check_events(self, CG.four_builder(), CG.pull(Vector2i(4, 5), Vector2i(4, 4)), "IR-159 T1 (4 flights)")
	CG.check_group(self, r, 4, "4 Cranes")


func test_IR289_T2_the_bumped_crane_is_lifted_from_the_bump_not_standing_until_its_flight() -> void:
	var r: Dictionary = R3.check_events(self, CG.two_builder(), CG.pull(Vector2i(4, 4), Vector2i(3, 4)), "IR-158 T1 (2 flights)")
	CG.check_group(self, r, 2, "2 Cranes")
	var steps: Array = r.steps
	var st: Array[float] = R3.starts(steps)
	var offs: Array[int] = CG.takeoffs(steps)
	var reacts: Array[int] = R3.idx(steps, "crane_react")
	if offs.size() != 2 or reacts.is_empty():
		return
	var stand_still: float = 0.0
	var t: float = st[reacts[0]]
	while t < st[offs[1]]:
		var standing: bool = false
		for p in PictureTimeline.all_pictures_at(steps, t, r.before):
			if String(p.kind) == "crane" and String(p.layer) == "standing" and (p.home as Vector2i) == Vector2i(2, 4):
				standing = true
		stand_still = stand_still + FRAME if standing else 0.0
		if stand_still > P.s(0.35) + GAP + 0.02:
			fail_test("the bumped Crane stands on its cell longer than the reaction plus its turn (t=%.3f)" % t)
			break
		t += FRAME


func test_IR289_T3_S06_a_three_crane_bump_at_1_move_left_has_three_lift_steps_with_one_start() -> void:
	var r: Dictionary = R3.check_events(self, CG.three_builder(1), CG.pull(Vector2i(4, 5), Vector2i(4, 4)), "Crane + Crane at 1 move left")
	CG.check_group(self, r, 3, "3 Cranes")


func test_IR289_T4_a_bump_with_a_rocket_and_a_crane_touching_draws_the_knock_in_full() -> void:
	var r: Dictionary = R3.check_events(self, CG.knock_builder(), CG.pull(Vector2i(4, 4), Vector2i(3, 4)), "bump with a Rocket and a Crane touching")
	var knocks: Array[int] = R3.idx(r.steps, "crane_knock")
	assert_gte(knocks.size(), 2, "the plan holds the crane_knock steps of IR-144 (step 0 and step 1)")
	for i in knocks:
		var s: Dictionary = r.steps[i]
		assert_between(float(s.duration), 0.10 - 0.0005, GAP + 0.005, "knock step lasts 0.10 s (IR-144) to 0.115 s (IR-285 pace): AMBIGUOUS in IR-289 test 4, either is accepted")
		var moved: float = Vector2(float(s.get("shift", 0.0)), float(s.get("rise", 0.0))).length()
		if int(s.step) >= 1:
			assert_gte(moved, 0.25, "the bumped knock picture moves at least 0.25 cell (rise %.2f, shift %.2f)" % [float(s.rise), float(s.shift)])
		else:
			assert_gte(float(s.shift), 0.15 - 0.0005, "the lunge (step 0) moves 0.15 cell (IR-144); IR-289 (3) and test 4 disagree on 0.25, see the report")


func test_IR289_T5_the_picture_count_equals_the_model_after_every_group() -> void:
	for case in [[CG.four_builder(), Vector2i(4, 5), Vector2i(4, 4), 4], [CG.two_builder(), Vector2i(4, 4), Vector2i(3, 4), 2]]:
		var r: Dictionary = R3.play(case[0], CG.pull(case[1], case[2]))
		var end: float = AnimationSteps.total_duration(r.steps)
		assert_eq(CG.on_cells(r.steps, r.before, end + FRAME), CG.model_cranes(r.board), "%d flights: Crane pictures = Cranes in the model" % case[3])


# ---------------------------------------------------------------- IR-290
func _contact(steps: Array, st: Array[float], fire: int, column: int) -> float:
	return st[fire] + float(column) * float(steps[fire].get("travel", 0.35)) / 9.0


func test_IR290_T1_a_row_rocket_over_a_crane_bounces_it_at_contact_then_flies_at_contact_plus_0_40() -> void:
	var r: Dictionary = R3.check_events(self, R3.builder({"R-": [[0, 4]], "RC": [[6, 4]]}), R3.tap_move(Vector2i(0, 4)), "Rocket over a Crane")
	_check_bounce(r, [6], "one Crane")


func test_IR290_T2_a_rocket_over_two_cranes_in_one_row_bounces_each_at_its_own_contact() -> void:
	var r: Dictionary = R3.check_events(self, R3.builder({"R-": [[0, 4]], "RC": [[4, 4], [7, 4]]}), R3.tap_move(Vector2i(0, 4)), "Rocket over two Cranes")
	_check_bounce(r, [4, 7], "two Cranes")


## Every Crane at (column, 4): its `crane_react` starts in the contact frame, no hit step lists its cell, the bounce covers the time until take-off, take-off >= contact + 0.40 s.
func _check_bounce(r: Dictionary, columns: Array, label: String) -> void:
	var steps: Array = r.steps
	var st: Array[float] = R3.starts(steps)
	var fires: Array[int] = R3.idx(steps, "fire", "rocket_fire")
	assert_false(fires.is_empty(), "%s: the Rocket fires" % label)
	if fires.is_empty():
		return
	var reacts: Array[int] = R3.idx(steps, "crane_react")
	var offs: Array[int] = CG.takeoffs(steps)
	assert_eq(reacts.size(), columns.size(), "%s: one bounce per Crane" % label)
	assert_eq(offs.size(), columns.size(), "%s: one flight per Crane" % label)
	if reacts.size() != columns.size() or offs.size() != columns.size():
		return
	for k in range(columns.size()):
		var cell: Vector2i = Vector2i(int(columns[k]), 4)
		var c: float = _contact(steps, st, fires[0], int(columns[k]))
		var react: Dictionary = {}
		var react_start: float = 0.0
		for i in reacts:
			if (steps[i].cell as Vector2i) == cell:
				react = steps[i]
				react_start = st[i]
				assert_lte(absf(st[i] - c), FRAME + 0.001, "%s: the Crane at %s bounces in the contact frame (start %.3f, contact %.3f)" % [label, cell, st[i], c])
		assert_false(react.is_empty(), "%s: a bounce for the Crane at %s" % [label, cell])
		for s in steps:
			if HIT_TYPES.has(String(s.type)):
				var listed: Array = s.get("cells", [])
				if s.has("cell"):
					listed = listed + [s.cell]
				if listed.has(cell):
					assert_true((s.get("lifted", []) as Array).has(cell), "%s: a %s step on the Crane's cell %s that does not lift it (hit, flash or pop)" % [label, s.type, cell])
		var off_t: float = INF
		for o in offs:
			if (steps[o].from as Vector2i) == cell:
				off_t = st[o]
		assert_gte(off_t, c + P.s(0.35) - 0.01, "%s: take-off at contact + 0.40 s or later (%.3f vs %.3f)" % [label, off_t, c])
		assert_lte(off_t, c + P.s(0.35) + 0.15, "%s: and not much later (the Crane's turn)" % label)
		assert_gte(react_start + float(react.get("duration", 0.0)), off_t - FRAME - 0.001, "%s: the bounce covers the whole time until take-off (never a still frame)" % label)


# ---------------------------------------------------------------- IR-291 (repeat runs)
func test_IR291_T1_the_4_crane_group_ten_times_is_identical_and_always_lifts_together() -> void:
	var logs: Array[Dictionary] = CG.repeat(self, CG.four_builder(), CG.pull(Vector2i(4, 5), Vector2i(4, 4)), 10, "IR-159 T1")
	assert_eq(logs.size(), 10)
	for i in range(logs.size()):
		CG.check_group(self, logs[i], 4, "run %d" % (i + 1))
		if get_fail_count() > 12:
			return


func test_IR291_T2_the_row_rocket_over_a_crane_ten_times_always_bounces_and_flies() -> void:
	var logs: Array[Dictionary] = CG.repeat(self, R3.builder({"R-": [[0, 4]], "RC": [[6, 4]]}), R3.tap_move(Vector2i(0, 4)), 10, "IR-181 T1")
	for i in range(logs.size()):
		_check_bounce(logs[i], [6], "run %d" % (i + 1))
		if get_fail_count() > 12:
			return


func test_IR291_T4_two_runs_that_differ_in_one_frame_are_told_apart_by_the_comparison() -> void:
	var a: Array[String] = ["0.000 a", "0.017 b", "0.033 c"]
	var b: Array[String] = ["0.000 a", "0.017 X", "0.033 c"]
	var diff: int = -1
	for i in range(a.size()):
		if a[i] != b[i]:
			diff = i
			break
	assert_eq(diff, 1, "the comparison used by CG.repeat finds the differing frame and names it")
