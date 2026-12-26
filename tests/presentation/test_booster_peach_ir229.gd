# GUT tests for IR-229 (26 Dec 2026, owner instruction and art handoff section 31): Peach Toss. After the announcement the peach (peach_1 to peach_4) starts on the first cell of the chosen line, flies along it at the Rocket beam's pace
# (one cell per 0.039 s) and each cell's piece pops when the peach's centre reaches it; peach_3 (stretched on purpose) is shown for at most two rendered frames. OQ-309 (f) ANSWERED: one peach, 0.35 s for 9 cells; angles row 0, column 90, diag_down_right 45, diag_down_left 135.
# NEW API (tests/API_CONTRACT.md section 56.4): the `booster` step of peach_toss has frames[k] {key, start, duration, cell, scale, rotation (degrees)}, frames[3] {fade}, and "flight" {cells: Array[Vector2i] in reading order,
#   times: Array[float] (offset in the step when the peach's centre reaches each cell, parallel to cells), rotation: degrees}.
# Check: run res://tests/presentation/test_booster_peach_ir229.gd
extends GutTest

const R3 := preload("res://tests/helpers/round3.gd")
const P := preload("res://tests/helpers/p2p4.gd")
const PA := preload("res://tests/helpers/picture_api.gd")
const FRAME: float = 1.0 / 60.0
const EPS: float = 0.0005


func _plan(line: String, build: Callable = R3.builder({}), cell: Vector2i = Vector2i(4, 4)) -> Dictionary:
	var r: Dictionary = R3.check_events(self, build, P.peach_move(cell, line), "Peach Toss %s through %s" % [line, cell])
	r["step"] = P.booster_step(r.steps)
	return r


func test_IR229_T1_row_of_nine_the_peach_flies_and_each_pop_starts_at_its_contact_time_in_order() -> void:
	var r: Dictionary = _plan("row")
	assert_false(r.step.is_empty(), "a booster step")
	if r.step.is_empty():
		return
	var keys: Array = []
	for f in r.step.frames:
		keys.append(String(f.key))
	assert_eq(keys, ["peach_1", "peach_2", "peach_3", "peach_4"], "keys in order")
	var fl: Dictionary = r.step.get("flight", {})
	var cells: Array = fl.get("cells", [])
	var times: Array = fl.get("times", [])
	assert_eq(cells.size(), 9, "nine cells")
	assert_eq(times.size(), 9, "a contact time per cell")
	if cells.size() != 9 or times.size() != 9:
		return
	assert_eq(cells[0], Vector2i(0, 4), "starts on the first cell of the line")
	assert_eq(cells[8], Vector2i(8, 4), "ends on the last")
	assert_eq(r.step.frames[0].cell, cells[0], "peach_1 is at the line's first cell")
	assert_eq(r.step.frames[3].cell, cells[8], "peach_4 bursts at the line's last cell")
	var last_pop: float = -INF
	for k in range(9):
		var contact: float = float(r.step._t) + float(times[k])
		var pop: float = P.pop_start(r.steps, cells[k])
		assert_gte(pop, contact - EPS, "%s: no pop before the peach reaches it" % cells[k])
		assert_lte(pop, contact + FRAME + EPS, "%s: and at most one frame after (contact %.3f, pop %.3f)" % [cells[k], contact, pop])
		assert_gt(pop, last_pop, "%s: pop starts are strictly increasing along the line" % cells[k])
		last_pop = pop
		if k > 0:
			assert_almost_eq(float(times[k]) - float(times[k - 1]), 0.039, 0.003, "one cell per 0.039 s (the beam's pace, IR-133)")
	assert_almost_eq(float(times[8]) - float(times[0]) + 0.039, 0.35, 0.012, "ONE peach crosses 9 cells in 0.35 s (owner decision OQ-309 f), not two peaches of 0.25 s")
	assert_false(r.step.flight.has("second"), "a single peach, from the first cell in reading order")


func test_IR229_T2_peach_3_is_at_most_two_frames_and_peach_4_holds_then_fades() -> void:
	var s: Dictionary = _plan("row").step
	if s.is_empty():
		fail_test("no booster step")
		return
	assert_lte(float(s.frames[2].duration), 2.0 * FRAME + EPS, "peach_3 is shown for at most 0.034 s, never held")
	assert_between(float(s.frames[3].duration), 0.10 - EPS, 0.15 + EPS, "peach_4 is held 0.10 to 0.15 s")
	assert_gt(float(s.frames[3].get("fade", 0.0)), 0.0, "then it fades")
	assert_lte(float(s.frames[3].get("fade", 0.0)), 0.1 + EPS, "in at most 0.1 s")
	assert_between(float(s.frames[0].duration), 0.04, 0.06, "peach_1 winds up for about 0.05 s")


func test_IR229_T3_the_diagonal_through_the_centre_turns_the_peach_and_pops_in_reading_order() -> void:
	for line in ["diag_down_right", "diag_down_left"]:
		var r: Dictionary = _plan(line)
		if r.step.is_empty():
			fail_test("no booster step")
			return
		var rot: float = posmod(roundi(float(r.step.flight.get("rotation", -1.0))), 360)
		assert_eq(rot, 45 if line == "diag_down_right" else 135, "%s: the picture is turned to the line, clockwise degrees: diag_down_right 45, diag_down_left 135 (CONFIRMED 26 Dec 2026)" % line)
		var cells: Array = r.step.flight.cells
		assert_eq(cells.size(), 9, "%s: nine cells" % line)
		var last: float = -INF
		var prev: Vector2i = Vector2i(-1, -1)
		for c in cells:
			if prev != Vector2i(-1, -1):
				assert_true(c.y > prev.y or (c.y == prev.y and c.x > prev.x), "%s: reading order (smaller row number first)" % line)
			prev = c
			var pop: float = P.pop_start(r.steps, c)
			assert_gt(pop, last, "%s: %s pops after the cell before it" % [line, c])
			last = pop
	var rr: Dictionary = _plan("row")
	assert_eq(posmod(roundi(float(rr.step.flight.get("rotation", -1.0))), 360), 0, "a row: 0 degrees (clockwise from pointing right)")
	var rc: Dictionary = _plan("col")
	assert_eq(posmod(roundi(float(rc.step.flight.get("rotation", -1.0))), 360), 90, "a column: 90 degrees (flying down)")


func test_IR229_T4_a_fragment_on_a_drop_item_is_collected_and_a_2x2_pillar_crossing_the_line_is_one_hit() -> void:
	var r: Dictionary = _plan("row", R3.builder({"Q": [[7, 4]]}))
	assert_gt(R3.of_type(r.events, "collected").size(), 0, "the fragment is collected")
	assert_eq(P.pop_start(r.steps, Vector2i(7, 4)), INF, "never popped as destroyed")
	var build: Callable = func() -> BoardModel:
		var b: BoardModel = R3.board({})
		b.add_content("OB06", 2, 3, 2, 2, 2)
		return b
	var r2: Dictionary = _plan("row", build)
	assert_eq(P.steps_of(r2.steps, "hit", "OB06").size(), 1, "the pillar crossing the line in 2 cells takes one hit effect")


func test_IR229_T5_no_shake_and_events_equal_the_logic_only_result() -> void:
	var r: Dictionary = _plan("row")
	assert_eq(P.steps_of(r.steps, "shake").size(), 0, "no shake")
