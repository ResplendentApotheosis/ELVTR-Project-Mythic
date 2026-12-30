# GUT tests for IR-362 (30 Dec 2026, OWNER DECISION in chat): the three reports owed to the owner exist with the columns the rule names. PENDING while a report file is not written yet (the engineer writes them).
# Files (tests/API_CONTRACT_c.md section C4), tab separated, lines starting with # are comments:
#   reports/timing/fall_rework_before_after.txt : header `# build<TAB>level<TAB>moves_measured<TAB>longest_bare_cell_s<TAB>bare_cells_ge_0_50<TAB>longest_no_motion_gap_s<TAB>gaps_ge_0_4`, rows first column "before" or "after"
#     (a before row that cannot be reproduced has the text "not reproduced" and a reason in place of the numbers); levels 17, 18, 25, 30, 35 in both builds; a line `# before build: <commit>`.
#   reports/timing/worst_30_slow_moves.txt : header `# level<TAB>seed<TAB>move<TAB>longest_bare_s<TAB>longest_gap_s<TAB>cell<TAB>cause<TAB>plain_cause`, 30 rows (fewer only with a line `# moves: N` saying how many exist), sorted by longest_bare_s descending, cause logic or presentation.
#   reports/timing/fix_plan.txt : one item per line starting "- ", each naming an IR-nnn or OQ-nnn; one line starts "- level 35 0.90 s move:" and has level=35 seed=N move=M cause=...
# IR-362 test 4 (after-table counts equal the IR-352 gate) needs the measured runs and is not tested here.
# Check: run this file with -gselect=test_reports_ir362.
extends GutTest

const DIR: String = "res://reports/timing/"
const TABLE: String = "res://reports/timing/fall_rework_before_after.txt"
const WORST: String = "res://reports/timing/worst_30_slow_moves.txt"
const PLAN: String = "res://reports/timing/fix_plan.txt"
const LEVELS: Array[int] = [17, 18, 25, 30, 35]


func _rows(path: String) -> Array[PackedStringArray]:
	var out: Array[PackedStringArray] = []
	for l in FileAccess.get_file_as_string(path).split("\n"):
		var s: String = l.strip_edges()
		if s != "" and not s.begins_with("#"):
			out.append(s.split("\t"))
	return out


func _header(path: String) -> PackedStringArray:
	for l in FileAccess.get_file_as_string(path).split("\n"):
		if l.begins_with("# ") and l.contains("\t"):
			return l.substr(2).strip_edges().split("\t")
	return PackedStringArray()


func test_IR362_1_the_before_after_table_has_the_columns_and_the_five_levels_in_both_builds() -> void:
	if not FileAccess.file_exists(TABLE):
		pending("IR-362 (1): %s is not written yet" % TABLE)
		return
	assert_eq(_header(TABLE), PackedStringArray(["build", "level", "moves_measured", "longest_bare_cell_s", "bare_cells_ge_0_50", "longest_no_motion_gap_s", "gaps_ge_0_4"]), "the six measures of the rule plus the build")
	var have: Dictionary = {}
	for r in _rows(TABLE):
		if r.size() >= 2:
			have["%s/%s" % [r[0], r[1]]] = r
	for build in ["before", "after"]:
		for level in LEVELS:
			assert_true(have.has("%s/%d" % [build, level]), "a %s row for level %d" % [build, level])
			if have.has("%s/%d" % [build, level]):
				var r: PackedStringArray = have["%s/%d" % [build, level]]
				if r.size() >= 3 and String(r[2]).contains("not reproduced"):
					continue
				assert_eq(r.size(), 7, "%s level %d: seven columns" % [build, level])
				for i in range(2, mini(r.size(), 7)):
					assert_true(String(r[i]).is_valid_float(), "%s level %d column %d is a number (%s): every number is measured" % [build, level, i, r[i]])
	assert_true(FileAccess.get_file_as_string(TABLE).contains("# before build:"), "the build called 'before' is named")


func test_IR362_2_the_worst_30_list_is_sorted_descending_with_a_cause_per_row() -> void:
	if not FileAccess.file_exists(WORST):
		pending("IR-362 (2): %s is not written yet" % WORST)
		return
	assert_eq(_header(WORST), PackedStringArray(["level", "seed", "move", "longest_bare_s", "longest_gap_s", "cell", "cause", "plain_cause"]), "the IR-351 columns plus the cell and a plain cause")
	var rows: Array[PackedStringArray] = _rows(WORST)
	if rows.size() < 30:
		assert_true(FileAccess.get_file_as_string(WORST).contains("# moves: %d" % rows.size()), "fewer than 30 rows: the line `# moves: N` prints the count")
	else:
		assert_eq(rows.size(), 30, "30 rows")
	var prev: float = INF
	for r in rows:
		assert_eq(r.size(), 8, "eight columns")
		if r.size() < 8:
			continue
		assert_true(["logic", "presentation"].has(String(r[6])), "cause is logic or presentation (%s)" % r[6])
		assert_ne(String(r[7]).strip_edges(), "", "a short plain cause")
		assert_lte(float(r[3]), prev + 1e-9, "sorted descending by seconds")
		prev = float(r[3])


func test_IR362_3_the_fix_plan_names_the_level_35_move_and_points_every_item_at_a_rule() -> void:
	if not FileAccess.file_exists(PLAN):
		pending("IR-362 (3): %s is not written yet" % PLAN)
		return
	var items: Array[String] = []
	var l35: String = ""
	for l in FileAccess.get_file_as_string(PLAN).split("\n"):
		if l.begins_with("- "):
			items.append(l)
			if l.begins_with("- level 35 0.90 s move:"):
				l35 = l
	assert_gt(items.size(), 0, "the plan has items")
	assert_ne(l35, "", "a line `- level 35 0.90 s move:` names the move")
	for k in ["level=35", "seed=", "move=", "cause="]:
		assert_true(l35.contains(k), "the level 35 line has %s" % k)
	var rx: RegEx = RegEx.new()
	rx.compile("(IR|OQ)-\\d+")
	for it in items:
		assert_not_null(rx.search(it), "item points to an IR or an OQ: %s" % it)
