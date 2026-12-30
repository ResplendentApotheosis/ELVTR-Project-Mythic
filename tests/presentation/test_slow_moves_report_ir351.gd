# GUT tests for IR-351 (30 Dec 2026, OWNER DECISION) as CHANGED by IR-352 (7), (8), IR-356 (5), IR-363 (4) and IR-367: the producer sends the owner a list of every move that has a cell drawn bare (a failure) or a cell
# without a live picture for 0.50 s or more (information, covered by a held picture), each with its cause. The animation engineer writes tools/timing/slow_moves_report.txt and commits it. PENDING until the file exists.
# FORMAT (tests/API_CONTRACT_d.md section D3):
#   line 1  "# slow moves report"      line 2  "runs: levels=2,3,6 seeds=1,2,3 moves=60"      line 3  "moves measured: N"      line 4  "plans over 2.5 s: K"
#   then "none" or ONE row per move (the longest cell), words separated by single spaces, in this order:
#     L<level> seed <s> move <n> col <c> row <r> bare <seconds> live_bare <seconds> held <lantern|obstacle|fading|special_slot|crane_slot|floor|none> group <a|b> class <name> cause <logic|presentation> rule <IR>
#   `bare` = the drawn reading of IR-367 (1) (picture helper PB.measure), `live_bare` = live pictures only. A move gets a row when its bare reading FAILS (PB.fails_move) or its live_bare is 0.50 s or more (information).
#   End lines: "violations: V" (V = the failing rows), "group a covered (information): A", "group a bare (failures): B", "group b (failures): C"; A + B + C = the number of rows; V = B + C.
# Checks: the file exists; every row has every column with legal values (a row without `held` fails the format check); the counts equal what this test measures on the same runs; group b rows have class hang and no other class does.
# Check: run this file with -gselect=test_slow_moves_report_ir351.
extends GutTest

const FP := preload("res://tests/helpers/fuzz_plan.gd")
const PB := preload("res://tests/helpers/picture_bare.gd")
const PATH: String = "res://tools/timing/slow_moves_report.txt"
const LIMIT: float = 0.50
const KEYS: Array[String] = ["seed", "move", "col", "row", "bare", "live_bare", "held", "group", "class", "cause", "rule"]
const HELD_OK: Array[String] = ["lantern", "obstacle", "fading", "special_slot", "crane_slot", "floor", "none"]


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


func _is_row(l: String) -> bool:
	return l.begins_with("L") and l.contains(" seed ")


## One row -> {"level": int, "seed", "move", "col", "row", "bare": float, "live_bare": float, "held": String, "group", "class", "cause", "rule"}; {} when a column is missing or out of order.
func _parse(l: String) -> Dictionary:
	var w: PackedStringArray = l.split(" ", false)
	if w.size() != 23 or not w[0].begins_with("L"):
		return {}
	var out: Dictionary = {"level": int(w[0].substr(1))}
	var i: int = 1
	for k in KEYS:
		if String(w[i]) != k:
			return {}
		out[k] = w[i + 1]
		i += 2
	for k in ["seed", "move", "col", "row"]:
		out[k] = int(out[k])
	out.bare = float(out.bare)
	out.live_bare = float(out.live_bare)
	return out


func test_IR351_1_the_report_exists_and_every_row_has_every_column_with_a_legal_value() -> void:
	if not _need_file():
		return
	var lines: Array[String] = _lines()
	assert_gte(lines.size(), 8, "header, runs, moves, plans, a body, and the four end lines")
	assert_eq(lines[0], "# slow moves report")
	var rows: int = 0
	for l in lines:
		if not _is_row(l):
			continue
		rows += 1
		var d: Dictionary = _parse(l)
		assert_false(d.is_empty(), "the row has the 11 columns in the order of IR-352 (7) (`held` included): %s" % l)
		if d.is_empty():
			continue
		assert_true(HELD_OK.has(String(d.held)), "held is one of %s: %s" % [str(HELD_OK), l])
		assert_true(["a", "b"].has(String(d.group)), "group is a or b: %s" % l)
		assert_true(PB.CLASSES.has(String(d["class"])), "class is one of the IR-363 (3) names: %s" % l)
		assert_true(["logic", "presentation"].has(String(d.cause)), "cause is logic or presentation: %s" % l)
		assert_true(String(d.rule).begins_with("IR-"), "rule names an IR: %s" % l)
		assert_eq(String(d["class"]) == "hang", String(d.group) == "b", "only group b is class hang (IR-363 (3)): %s" % l)
		assert_true(float(d.bare) <= float(d.live_bare) + 0.0001, "bare (drawn) is never longer than live_bare: %s" % l)
	print("IR351 report rows: %d" % rows)


func test_IR351_3_the_three_end_counts_are_printed_and_add_up() -> void:
	if not _need_file():
		return
	var a: int = -1
	var b: int = -1
	var c: int = -1
	var v: int = -1
	var rows: int = 0
	var failing_rows: int = 0
	for l in _lines():
		if l.begins_with("group a covered (information):"):
			a = int(l.split(":")[1].strip_edges())
		elif l.begins_with("group a bare (failures):"):
			b = int(l.split(":")[1].strip_edges())
		elif l.begins_with("group b (failures):"):
			c = int(l.split(":")[1].strip_edges())
		elif l.begins_with("violations:"):
			v = int(l.substr(11).strip_edges())
		elif _is_row(l):
			rows += 1
			var d: Dictionary = _parse(l)
			if not d.is_empty() and PB.judge(int(round(float(d.bare) / PB.FRAME)), "", false).fails:
				failing_rows += 1
	assert_true(a >= 0 and b >= 0 and c >= 0, "the three end counts 'group a covered (information)', 'group a bare (failures)', 'group b (failures)' are printed")
	assert_eq(a + b + c, rows, "the three counts add up to the number of rows")
	assert_eq(v, b + c, "'violations:' is group a bare + group b")
	assert_eq(failing_rows, b + c, "the failing rows (bare over 2 frames or 0.50 s) are exactly group a bare + group b")


func test_IR351_2_the_counts_equal_the_rows_measured_on_the_same_runs() -> void:
	if not _need_file():
		return
	var lines: Array[String] = _lines()
	var levels: Array = []
	var seeds: Array = []
	var moves: int = 60
	var measured_moves: int = -1
	var declared_long: int = -1
	var declared_fail: int = -1
	var declared_cov: int = -1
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
			declared_fail = int(l.substr(11).strip_edges())
		elif l.begins_with("group a covered (information):"):
			declared_cov = int(l.split(":")[1].strip_edges())
		elif l == "none":
			none = true
		elif _is_row(l):
			rows += 1
	assert_gt(levels.size(), 0, "the runs line names the levels")
	assert_gt(seeds.size(), 0, "the runs line names the seeds")
	var n: int = 0
	var failing: int = 0
	var covered: int = 0
	var long_plans: int = 0
	for level in levels:
		for sd in seeds:
			for m in FP.run(int(level), int(sd), moves):
				n += 1
				if bool(m.win):
					continue   # a winning move (finale, IR-109) is not counted, as in IR-232
				if AnimationSteps.total_duration(m.steps) > 2.5:
					long_plans += 1
				var r: Dictionary = PB.of_move(m)
				var live_worst: float = 0.0
				for cell in (r.live_by_cell as Dictionary):
					live_worst = maxf(live_worst, float(r.live_by_cell[cell]))
				if PB.fails_move(r):
					failing += 1
				elif live_worst >= LIMIT - 0.0005:
					covered += 1
	assert_eq(measured_moves, n, "moves measured: the file says %d, this run measured %d" % [measured_moves, n])
	assert_eq(declared_long, long_plans, "plans over 2.5 s: the file says %d, this run counted %d (printed only)" % [declared_long, long_plans])
	assert_eq(declared_fail, failing, "violations: the file says %d, this run measured %d failing moves (bare 0.50 s or more, or over 2 frames)" % [declared_fail, failing])
	assert_eq(declared_cov, covered, "group a covered (information): the file says %d, this run measured %d" % [declared_cov, covered])
	assert_eq(rows, failing + covered, "one row per failing or covered move: none left out, none invented")
	assert_eq(none, rows == 0, "'none' is written exactly when there is no row")
