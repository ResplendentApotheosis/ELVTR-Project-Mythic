# GUT tests for IR-356 (30 Dec 2026, producer's slow-move scan): the 153 moves of tools/timing/slow_moves_report.txt section A are the regression set. A FROZEN copy is kept in tests/data/slow_moves_153_frozen.txt
# (level, seed, move, producer's bare time); every move is replayed by level/seed/move with FP.run (tests/helpers/picture_bare.gd) and passes only when no cell is DRAWN bare (live or held picture, IR-367) 0.50 s or more or over 2 frames (CHANGED 30 Dec 2026: the lantern is not exempt, only the named list of IR-367 (5a); exempt: the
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
		if PB.fails_move(r):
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


func test_IR356_5_CHANGED_a_lantern_float_wait_passes_because_the_lantern_is_drawn_not_because_it_is_exempt() -> void:
	# CHANGED 30 Dec 2026 (IR-367): the lantern's picture is held in its cell through the float and the wait: `bare` 0, `live_bare` printed; the move passes the same gate as any other.
	var L := preload("res://tests/helpers/lantern_v2.gd")
	var b: BoardModel = L.board_with([[4, 4, 0, "R"]])
	var before: Dictionary = BoardSnapshot.piece_grid(b)
	var events: Array[BoardEvent] = L.match_beside(b, "R")
	var steps: Array[Dictionary] = AnimationSteps.build(events, before, b)
	assert_eq(L.count(events, "lantern_lit"), 1, "precondition: a lantern is lit")
	assert_true(PB.held_api(), "PictureTimeline.held_pictures_at exists (tests/API_CONTRACT_d.md)")
	var r: Dictionary = PB.measure(steps, before, BoardSnapshot.piece_grid(b))
	var cell: Vector2i = Vector2i(4, 4)
	print("IR356 lantern move: bare %.3f s, live_bare %.3f s, held %s" % [PB.bare_of(r, cell), float((r.live_by_cell as Dictionary).get(cell, 0.0)), str((r.held_by_cell as Dictionary).get(cell, []))])
	assert_false(PB.fails_move(r), "the lantern move passes: %s" % str(PB.failing_runs(r)))
	assert_almost_eq(PB.bare_of(r, cell), 0.0, 0.0001, "the lantern cell is drawn at every frame (bare 0)")
	assert_gt(float((r.live_by_cell as Dictionary).get(cell, 0.0)), 0.20, "live_bare is printed: the cell has no live piece for the float's length at least")
	assert_true(((r.held_by_cell as Dictionary).get(cell, []) as Array).has("lantern"), "the held kind is lantern")
