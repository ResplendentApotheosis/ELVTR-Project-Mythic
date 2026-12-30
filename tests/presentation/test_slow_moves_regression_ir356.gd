# GUT tests for IR-356 (30 Dec 2026, producer's slow-move scan): the 153 moves of tools/timing/slow_moves_report.txt section A are the regression set. A FROZEN copy is kept in tests/data/slow_moves_153_frozen.txt
# (level, seed, move, producer's bare time); every move is replayed by level/seed/move with FP.run (tests/helpers/picture_bare.gd) and passes only when no cell is bare by picture 0.50 s or more (exempt: lantern float wait,
# Orb + Orb whirl, finale, cells the logic leaves empty, Skip). Before the fixes 153 fail, after: 0. The 229 plans over 2.5 s are only COUNTED (printed before and after, OQ-387 e: no pass limit).
# A move that cannot be reproduced is listed and FAILS the replay test (it is never dropped). Tests 2 to 5 FAIL today. Check: run this file with -gselect=test_slow_moves_regression_ir356 (about 5 minutes).
extends GutTest

const PB := preload("res://tests/helpers/picture_bare.gd")
const FP := preload("res://tests/helpers/fuzz_plan.gd")
const LEVELS: Array[int] = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 15, 17, 18, 20, 21, 24, 25, 30, 35]
const SEEDS: Array[int] = [1, 2, 3, 4, 5, 6, 7, 8]


func test_IR356_1_the_frozen_list_has_153_entries_and_the_named_groups() -> void:
	var rows: Array[Dictionary] = PB.frozen()
	assert_eq(rows.size(), 153, "the frozen list has 153 moves (removing one fails here)")
	var over1: int = 0
	var over15: int = 0
	var row8: int = 0
	var keys: Dictionary = {}
	for r in rows:
		keys["%d_%d_%d" % [r.level, r.seed, r.move]] = true
		if float(r.bare_s) > 1.0:
			over1 += 1
		if float(r.bare_s) > 1.5:
			over15 += 1
		if float(r.row8_s) >= 0.5:
			row8 += 1
	assert_eq(keys.size(), 153, "153 distinct moves")
	assert_eq(over1, 18, "18 moves over 1 s")
	assert_eq(over15, 4, "4 moves over 1.5 s")
	assert_eq(row8, 15, "15 moves with row 8 bare 0.5 s or more")
	assert_true(keys.has("9_7_7"), "L9 seed 7 move 7 is in the list")


func test_IR356_2_every_one_of_the_153_moves_has_no_cell_bare_0_50_s_by_picture() -> void:
	var rows: Array[Dictionary] = PB.frozen()
	var lost: Array[String] = []
	var bad: Array[String] = []
	var named: Array[String] = []
	var longest: float = 0.0
	for e in rows:
		var m: Dictionary = PB.move_of(int(e.level), int(e.seed), int(e.move))
		var tag: String = "L%d seed %d move %d" % [e.level, e.seed, e.move]
		if m.is_empty():
			lost.append("%s (not reproduced: the run ends sooner)" % tag)
			continue
		if bool(m.win):
			continue   # a finale move is judged by IR-242
		var r: Dictionary = PB.of_move(m)
		longest = maxf(longest, float(r.worst))
		var line: String = "%s: longest bare %.2f s at row %d col %d (producer's reading %.2f s at %s; plan %.2f s)" % [tag, r.worst, (r.cell as Vector2i).y, (r.cell as Vector2i).x, e.bare_s, str(e.cell), r.total]
		if float(e.bare_s) > 1.0 or float(e.row8_s) >= 0.5:
			named.append(line)
		if PB.fails(float(r.worst), 0.0):
			bad.append(line)
	for l in named:
		print("IR356 named move: %s" % l)
	print("IR356 failing moves: %d of %d (before the fixes: 153); longest bare %.2f s" % [bad.size(), rows.size(), longest])
	assert_eq(lost.size(), 0, "%d moves cannot be reproduced: %s" % [lost.size(), "; ".join(lost.slice(0, 6))])
	assert_eq(bad.size(), 0, "%d of 153 moves still have a cell bare 0.50 s or more: %s" % [bad.size(), "; ".join(bad.slice(0, 8))])


func test_IR356_3_L9_seed_7_move_7_cell_5_8_is_bare_under_0_50_s() -> void:
	var m: Dictionary = PB.move_of(9, 7, 7)
	assert_false(m.is_empty(), "L9 seed 7 move 7 exists")
	if m.is_empty():
		return
	var bare: float = PB.bare_of(PB.of_move(m), Vector2i(5, 8))
	assert_lt(bare, PB.LIMIT, "L9 seed 7 move 7 cell (5,8): bare %.2f s (1.9 s before)" % bare)


func test_IR356_4_the_row_8_moves_have_every_row_8_cell_bare_under_0_50_s() -> void:
	var bad: Array[String] = []
	var n: int = 0
	for e in PB.frozen():
		if float(e.row8_s) < 0.5:
			continue
		var m: Dictionary = PB.move_of(int(e.level), int(e.seed), int(e.move))
		if m.is_empty():
			bad.append("L%d seed %d move %d not reproduced" % [e.level, e.seed, e.move])
			continue
		n += 1
		var r: Dictionary = PB.of_move(m)
		for c in (r.by_cell as Dictionary):
			if (c as Vector2i).y == 8 and PB.fails(float(r.by_cell[c]), 0.0):
				bad.append("%s: row 8 cell %s bare %.2f s" % [PB.tag(m), str(c), r.by_cell[c]])
	assert_eq(n, 15, "15 row-8 moves replayed")
	assert_eq(bad.size(), 0, "%d row-8 cells bare 0.50 s or more: %s" % [bad.size(), "; ".join(bad.slice(0, 8))])


func test_IR356_5_plans_over_2_5_s_are_counted_before_and_after_no_pass_limit() -> void:
	var before: Dictionary = PB.before_counts()
	var before_total: int = 0
	for l in before:
		before_total += int(before[l])
	var after_total: int = 0
	var per_level: Dictionary = {}
	for level in LEVELS:
		for sd in SEEDS:
			for m in PB.replay(level, sd, 30):
				if not bool(m.win) and AnimationSteps.total_duration(m.steps) > 2.5:
					after_total += 1
					per_level[level] = int(per_level.get(level, 0)) + 1
	print("IR356 plans over 2.5 s: before %d (spec says 229), after %d; per level after: %s" % [before_total, after_total, str(per_level)])
	assert_gt(before_total, 200, "the before counts are on file")
	pending("IR356 (3): plans over 2.5 s printed only (OQ-387 e): before %d, after %d" % [before_total, after_total])
