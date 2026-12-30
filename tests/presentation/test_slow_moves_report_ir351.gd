# GUT tests for IR-351 (30 Dec 2026, OWNER DECISION): the producer sends the owner a list of every move over 0.5 s with nothing moving or an empty cell, each with its cause (logic or presentation).
# The animation engineer writes tools/timing/slow_moves_report.txt and commits it. CHANGED 30 Dec 2026 (IR-352, IR-356): an empty cell is now measured BY PICTURE (tests/helpers/picture_bare.gd) as well as by the tracker; plans over 2.5 s are counted. PENDING until the file exists. FORMAT (tests/API_CONTRACT_b.md section W):
#   line 1   "# slow moves report"
#   line 2   "runs: levels=2,3,6 seeds=1,2,3 moves=60"          (the fuzz set that was measured, FP.run(level, seed, moves))
#   line 3   "moves measured: N"
#   line 4   "plans over 2.5 s: K"                              (non-win moves whose plan is longer than 2.5 s; printed only, never pass or fail; the test checks that it equals its own count)
#   then "none" (no violation) OR one TAB-separated row per violating move: level, seed, move, at_s, length_s, cells ("whole board" or "x,y;x,y"), cause (logic|presentation|hold), ir
#   a marked exempt hold is a row whose cause is "hold" and does NOT count as a violation. Last line "violations: K".
# A violation = a non-win move with a cell bare 0.50 s or more by picture (PB.measure worst, exempt: lantern float, Orb + Orb whirl) or by the tracker (FP.measure empty), or no strict movement for 0.5 s or more (still2).
# Checks: file exists; every row has a cause of logic or presentation (or "hold"); K and the row count equal the violations this test measures itself on the same runs; "none" only when K is 0. Check: run this file with -gselect=test_slow_moves_report_ir351.
extends GutTest

const FP := preload("res://tests/helpers/fuzz_plan.gd")
const PB := preload("res://tests/helpers/picture_bare.gd")
const PATH: String = "res://tools/timing/slow_moves_report.txt"
const LIMIT: float = 0.50


func _lines() -> Array[String]:
	var out: Array[String] = []
	for l in FileAccess.get_file_as_string(PATH).split("\n"):
		var t: String = String(l).strip_edges(false, true)
		if t != "":
			out.append(t)
	return out


func _need_file() -> bool:
	if FileAccess.file_exists(PATH):
		return true
	pending("PENDING until the engineer commits %s (IR-351)" % PATH)
	return false


func test_IR351_1_the_report_exists_and_every_row_has_a_cause_of_logic_or_presentation() -> void:
	if not _need_file():
		return
	var lines: Array[String] = _lines()
	assert_gte(lines.size(), 4, "header, runs, count and a body")
	assert_eq(lines[0], "# slow moves report")
	var rows: int = 0
	for l in lines:
		if l.begins_with("#") or l.begins_with("runs:") or l.begins_with("moves measured:") or l.begins_with("plans over 2.5 s:") or l.begins_with("violations:") or l == "none":
			continue
		var cols: PackedStringArray = l.split("\t")
		assert_eq(cols.size(), 8, "a row has 8 TAB-separated columns: %s" % l)
		if cols.size() == 8:
			assert_true(["logic", "presentation", "hold"].has(cols[6]), "row has a cause (logic, presentation or hold): %s" % l)
			if cols[6] != "hold":
				rows += 1
	print("IR351 report rows (violations): %d" % rows)


func test_IR351_2_the_row_count_equals_the_violations_measured_on_the_same_runs() -> void:
	if not _need_file():
		return
	var lines: Array[String] = _lines()
	var levels: Array = []
	var seeds: Array = []
	var moves: int = 60
	var declared: int = -1
	var measured_moves: int = -1
	var declared_long: int = -1
	var rows: int = 0
	var none: bool = false
	for l in lines:
		if l.begins_with("runs:"):
			for part in l.substr(5).strip_edges().split(" "):
				var kv: PackedStringArray = part.split("=")
				if kv.size() == 2 and kv[0] == "levels":
					for x in kv[1].split(","):
						levels.append(int(x))
				elif kv.size() == 2 and kv[0] == "seeds":
					for x in kv[1].split(","):
						seeds.append(int(x))
				elif kv.size() == 2 and kv[0] == "moves":
					moves = int(kv[1])
		elif l.begins_with("moves measured:"):
			measured_moves = int(l.substr(15).strip_edges())
		elif l.begins_with("plans over 2.5 s:"):
			declared_long = int(l.substr(17).strip_edges())
		elif l.begins_with("violations:"):
			declared = int(l.substr(11).strip_edges())
		elif l == "none":
			none = true
		elif not l.begins_with("#") and l.split("\t").size() == 8 and l.split("\t")[6] != "hold":
			rows += 1
	assert_gt(levels.size(), 0, "the runs line names the levels")
	assert_gt(seeds.size(), 0, "the runs line names the seeds")
	var n: int = 0
	var bad: int = 0
	var long_plans: int = 0
	for level in levels:
		for sd in seeds:
			for m in FP.run(int(level), int(sd), moves):
				n += 1
				if not bool(m.win) and AnimationSteps.total_duration(m.steps) > 2.5:
					long_plans += 1
				if not bool(m.win) and (PB.fails(float(PB.of_move(m).worst), float(m.m.empty)) or float(m.m.still2) >= LIMIT):   # a winning move (finale, IR-109) is not counted, as in IR-232
					bad += 1
	assert_eq(measured_moves, n, "moves measured: the file says %d, this run measured %d" % [measured_moves, n])
	assert_eq(declared_long, long_plans, "plans over 2.5 s: the file says %d, this run counted %d (printed only)" % [declared_long, long_plans])
	assert_eq(rows, bad, "rows in the file (%d) equal the violations measured here (%d): none left out, none invented" % [rows, bad])
	assert_eq(declared, rows, "the 'violations:' line equals the number of rows")
	assert_eq(none, bad == 0, "'none' is written exactly when there is no violation")
