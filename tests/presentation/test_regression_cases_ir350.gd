# GUT tests for IR-350 (30 Dec 2026, OWNER DECISION, owner recording): regression cases R01 to R05, keyed by level and what was seen, never by the timestamp. Each plays a seeded or scripted position
# and asserts the invariants of its row: IR-232 (no strict standstill 0.4 s or more), IR-338 (no cell empty 0.50 s or more), IR-337 (every fall starts on time), IR-289/290 (Cranes), IR-292 S17.
# A case that cannot be matched to a seeded move of its level (R02, R03, R05: level unknown, OQ-386 d) runs on the nearest scripted position and ends PENDING with the reason when it passes; a
# violation is a FAIL, never hidden. Cause class of a violation: every plan-level violation prints "cause=presentation (animation plan)" unless the events themselves carry the wait ("logic").
# Removing a row fails test 3 (5 rows). Plan-level only (tests/helpers/fuzz_plan.gd, fall_records.gd). Check: run this file with -gselect=test_regression_cases_ir350 (about 2 minutes).
extends GutTest

const FP := preload("res://tests/helpers/fuzz_plan.gd")
const FR := preload("res://tests/helpers/fall_records.gd")
const R3 := preload("res://tests/helpers/round3.gd")
const CG := preload("res://tests/helpers/crane_group.gd")
const ST := preload("res://tests/helpers/stuck.gd")
const PB := preload("res://tests/helpers/picture_bare.gd")
const FRAME: float = 1.0 / 60.0
const EMPTY_MAX: float = 0.50
const STILL_MAX: float = 0.40

## [id, owner clock (minutes.seconds, OQ-386 d), level ("" = not known), what was seen, invariants]
const ROWS: Array = [
	["R01", "1.50", "1", "After a Firecracker, row 8 stays empty before the Rocket shoots", "IR-337, IR-338"],
	["R02", "3.07", "", "Something stuck; the Crane reacts late", "IR-290, IR-289, IR-232"],
	["R03", "11.00", "", "A hang", "IR-232, IR-338, the move ends"],
	["R04", "whole level", "35", "Hangs all over", "IR-232, IR-338, every move ends, S17"],
	["R05", "32.12", "", "The board freezes for about 2 s", "IR-232, IR-288, IR-246"],
]


func _tag(m: Dictionary) -> String:
	return "L%d seed %d move %d" % [m.level, m.seed, m.move]


## Violations of one plan: Array[String], each with its cause class.
func _violations(steps: Array, before: Dictionary, board: BoardModel, tag: String, check_starts: bool = true, check_empty: bool = true) -> Array[String]:
	var out: Array[String] = []
	var m: Dictionary = FP.measure(steps, before, BoardSnapshot.piece_grid(board))
	if check_empty:
		# CHANGED 30 Dec 2026 (IR-338 / IR-367, OWNER DECISION): "empty" for the 0.50 s limit is read as `bare` (the drawn reading, held pictures count); the live reading `m.empty` is only the 0.29 s target (printed).
		var pm: Dictionary = PB.measure(steps, before, BoardSnapshot.piece_grid(board))
		for run in pm.runs:
			if float(run.len) >= EMPTY_MAX and String(run.get("exempt", "")) == "":
				out.append("%s: a cell bare %.2f s at %s (IR-338, IR-367) cause=presentation (animation plan)" % [tag, run.len, run.cell])
	if float(m.still2) > STILL_MAX + 0.0005:
		out.append("%s: standstill %.2f s at %.2f (IR-232) cause=presentation (animation plan)" % [tag, m.still2, m.still2_at])
	var last: Dictionary = (steps as Array)[steps.size() - 1]
	if String(last.type) != "sync" or float(m.total) > 12.0:
		out.append("%s: the move does not end cleanly (last step %s, total %.2f s) cause=presentation (animation plan)" % [tag, last.type, m.total])
	if check_starts and not FR.has_hold(steps):
		var res: Dictionary = FR.start_violations(steps, before, FR.records(steps))
		for line in res.bad:
			out.append("%s: IR-337 %s cause=presentation (animation plan)" % [tag, line])
	return out


func _finish(violations: Array[String], reproduced: bool, reason: String, label: String) -> void:
	for v in violations:
		print("IR350 %s VIOLATION %s" % [label, v])
	assert_eq(violations.size(), 0, "%s: %d invariant violations: %s" % [label, violations.size(), "; ".join(violations.slice(0, 5))])
	if violations.is_empty() and not reproduced:
		print("IR350 %s: not reproduced: %s" % [label, reason])
		pending("%s not reproduced: %s (nearest scripted position passes)" % [label, reason])


func _run_levels(levels: Array, seeds: Array, moves: int) -> Array[String]:
	var out: Array[String] = []
	var n: int = 0
	for level in levels:
		for sd in seeds:
			for m in FP.run(int(level), int(sd), moves):
				n += 1
				if bool(m.win):
					continue   # a winning move's finale has its own holds (IR-109)
				out.append_array(_violations(m.steps, m.before, m.after_board, _tag(m), false))
	print("IR350 measured %d moves on levels %s" % [n, levels])
	return out


func test_IR350_R01_level_1_firecracker_then_rocket_row_8_does_not_stay_empty() -> void:
	# Level 1 has no specials, so the nearest scripted position is a Firecracker next to a row Rocket on the bottom row (the Firecracker sets the Rocket off, row 8 clears).
	var v: Array[String] = []
	for tokens in [{"RF": [[4, 7]], "R-": [[3, 8]]}, {"RF": [[2, 7]], "R-": [[3, 8]]}, {"RF": [[6, 7]], "R-": [[5, 8]]}]:
		var r: Dictionary = R3.check_events(self, R3.builder(tokens), R3.tap_move(Vector2i(int(((tokens["RF"] as Array)[0] as Array)[0]), 7)), "R01 %s" % [tokens])
		var fires: Array[int] = R3.idx(r.steps, "fire", "rocket_fire")
		assert_false(fires.is_empty(), "R01: the Rocket fires in the scripted position %s" % [tokens])
		v.append_array(_violations(r.steps, r.before, r.board, "R01 %s" % [tokens]))
	_finish(v, false, "level 1 has no Firecracker or Rocket; the seeded move cannot be matched (OQ-386 d)", "R01")


func test_IR350_R02_a_rocket_over_a_crane_bounces_it_at_contact_and_a_crane_group_lifts_at_once() -> void:
	var v: Array[String] = []
	var r: Dictionary = R3.check_events(self, R3.builder({"R-": [[0, 4]], "RC": [[6, 4]]}), R3.tap_move(Vector2i(0, 4)), "R02 rocket over crane")
	var st: Array[float] = R3.starts(r.steps)
	var fires: Array[int] = R3.idx(r.steps, "fire", "rocket_fire")
	var reacts: Array[int] = R3.idx(r.steps, "crane_react")
	assert_false(fires.is_empty() or reacts.is_empty(), "R02: the Rocket fires and the Crane reacts")
	if not fires.is_empty() and not reacts.is_empty():
		var contact: float = st[fires[0]] + 6.0 * float(r.steps[fires[0]].get("travel", 0.35)) / 9.0
		if absf(st[reacts[0]] - contact) > FRAME + 0.001:
			v.append("R02: the Crane bounces at %.3f, contact is %.3f (IR-290: late) cause=presentation (animation plan)" % [st[reacts[0]], contact])
	v.append_array(_violations(r.steps, r.before, r.board, "R02 rocket over crane"))
	var g: Dictionary = R3.check_events(self, CG.four_builder(), CG.pull(Vector2i(4, 5), Vector2i(4, 4)), "R02 four cranes")
	CG.check_group(self, g, 4, "R02 four cranes (IR-289)")
	v.append_array(_violations(g.steps, g.before, g.board, "R02 four cranes", false, false))   # a flying Crane leaves its own cell empty until it lands (named crane hold)
	_finish(v, false, "level and move of the owner's 3.07 are not known; asserted on the nearest scripted positions", "R02")


func test_IR350_R03_a_hang_the_standstill_and_empty_limits_hold_for_the_whole_move_and_every_move_ends() -> void:
	var v: Array[String] = _run_levels([11, 14, 20], [1, 2], 20)
	_finish(v, false, "level of the owner's 11.00 is not known; asserted on levels 11, 14 and 20, seeds 1 and 2, 20 moves (OQ-386 d)", "R03")


func test_IR350_R04_level_35_fuzz_over_10_seeds_has_no_standstill_no_empty_cell_and_every_move_ends() -> void:
	var v: Array[String] = _run_levels([35], [1, 2, 3, 4, 5, 6, 7, 8, 9, 10], 20)
	_finish(v, true, "", "R04")
	var s17: Dictionary = ST.position(35, 17, "cascade")
	ST.check_no_stall(self, s17)
	var m: Dictionary = FP.measure(s17.steps, s17.before, BoardSnapshot.piece_grid(s17.board))
	assert_lte(float(m.get("still2", 0.0)), STILL_MAX, "R04: S17 (IR-292) stays in force: no strict standstill over 0.4 s")


func test_IR350_R05_a_freeze_of_about_2_s_no_standstill_outside_a_named_hold_on_the_levels_around_the_mark() -> void:
	var v: Array[String] = _run_levels([22, 25, 30], [1, 2], 20)
	_finish(v, false, "level of the owner's 32.12 is not known; asserted on levels 22, 25 and 30; the frame-time spike itself is tests/zz_frame_gate/test_frame_time_ir246.gd (IR-246)", "R05")


func test_IR350_3_the_table_has_five_rows_r01_to_r05_and_every_row_has_a_test() -> void:
	assert_eq(ROWS.size(), 5, "five rows (removing one makes the case list incomplete)")
	var script: GDScript = get_script() as GDScript
	var names: Array[String] = []
	for m in script.get_script_method_list():
		names.append(String(m.name))
	for i in range(ROWS.size()):
		var id: String = String(ROWS[i][0])
		assert_eq(id, "R0%d" % (i + 1), "row %d is %s" % [i + 1, id])
		assert_true(names.any(func(n: String) -> bool: return n.begins_with("test_IR350_%s_" % id)), "a test named %s exists" % id)
