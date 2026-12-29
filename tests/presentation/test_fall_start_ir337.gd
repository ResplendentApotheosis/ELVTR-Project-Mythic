# GUT tests for IR-337 (NEW 30 Dec 2026): a fall or slide starts within 1/60 s of the latest of its own target cell vacated, its own source available and its path's last pop, and never waits for another column.
# Plan-level, no window. Records: tests/helpers/fall_records.gd (AnimationSteps.piece_moves, API_CONTRACT_b.md section Q); the vacated time is measured on the picture timeline (IR-233 overlap, 25 percent).
# Moves with a named hold (lantern, convert, wave, Crane, Orb fire, IR-332 whirl) are skipped by the generic start check (IR-337 (3) allows those waits). Cells are Vector2i(x = column, y = row).
# WRITTEN FIRST: fails today. Check: run res://tests/presentation/test_fall_start_ir337.gd.
extends GutTest

const FP := preload("res://tests/helpers/fuzz_plan.gd")
const FR := preload("res://tests/helpers/fall_records.gd")
const FS := preload("res://tests/helpers/fall_stage.gd")
const FRAME: float = 1.0 / 60.0
const EPS: float = 0.0005
const MAX_CHECKED_MOVES: int = 14

var _case4: Dictionary = {}
var _case1: Dictionary = {}
var _pool: Array[Dictionary] = []   # non-win moves without a named hold, plan total under 2.0 s


func before_all() -> void:
	var all_moves: Array[Dictionary] = []
	for pair in [[25, 1], [25, 4], [2, 1], [6, 2]]:
		all_moves.append_array(FP.run(int(pair[0]), int(pair[1]), 20))
	for m in all_moves:
		if int(m.level) == 25 and int(m.seed) == 4 and int(m.move) == 3:
			_case4 = m
		if int(m.level) == 25 and int(m.seed) == 1 and int(m.move) == 8:
			_case1 = m
		if not bool(m.win) and not FR.has_hold(m.steps) and float(m.m.total) < 2.0 and not (FR.records(m.steps).is_empty()):
			_pool.append(m)


func _tag(m: Dictionary) -> String:
	return "L%d seed %d move %d" % [m.level, m.seed, m.move]


func _report(m: Dictionary) -> Array[String]:
	var res: Dictionary = FR.start_violations(m.steps, m.before, FR.records(m.steps))
	for line in res.bad:
		print("IR-337 %s: %s" % [_tag(m), line])
	var out: Array[String] = []
	for line in res.bad:
		out.append("%s: %s" % [_tag(m), line])
	return out


# ---------------------------------------------------------------- IR-337 test 1
func test_IR337_T1_L25_seed4_move3_every_piece_starts_within_1_60_s_of_its_latest_dependency() -> void:
	if _case4.is_empty():
		fail_test("L25 seed 4 move 3 missing")
		return
	var bad: Array[String] = _report(_case4)
	assert_eq(bad.size(), 0, "%d late or early starts, first: %s" % [bad.size(), "; ".join(bad.slice(0, 5))])


func test_IR337_T1_L25_seed1_move8_every_piece_starts_within_1_60_s_of_its_latest_dependency() -> void:
	# IR-338 (3)/(4) on the named case: the filler of (5,3) must start on time, not only land on time.
	if _case1.is_empty():
		fail_test("L25 seed 1 move 8 missing")
		return
	var bad: Array[String] = _report(_case1)
	assert_eq(bad.size(), 0, "%d late or early starts, first: %s" % [bad.size(), "; ".join(bad.slice(0, 5))])


func test_IR337_T1_plain_moves_without_holds_start_on_time() -> void:
	var bad: Array[String] = []
	var n: int = 0
	for m in _pool:
		if n >= MAX_CHECKED_MOVES:
			break
		n += 1
		bad.append_array(_report(m))
	assert_gt(n, 3, "the pool holds plain moves to check")
	assert_eq(bad.size(), 0, "%d starts outside 0 to 1/60 s of the latest dependency in %d moves, first: %s" % [bad.size(), n, "; ".join(bad.slice(0, 5))])


func test_IR337_T5_chain_pieces_overlap_in_time_instead_of_queueing() -> void:
	# IR-337 (5): when B can move only after A has left B's target, B starts in the frame A has vacated it, so B starts before A lands whenever A vacates before landing.
	var found: int = 0
	var bad: Array[String] = []
	for m in [_case4, _case1]:
		if m.is_empty():
			continue
		var recs: Array[Dictionary] = FR.records(m.steps)
		for b in recs:
			for a in recs:
				if a != b and int(a.stage) == int(b.stage) and a.from == b.to and float(b.start) >= float(a.start):
					found += 1
					if float(b.start) >= float(a.end) - EPS and FR.target_free(m.steps, m.before, b) < float(a.end) - FRAME:
						bad.append("%s: %s>%s waits for the landing of %s>%s (%.3f) although its target was free at %.3f" % [_tag(m), str(b.from), str(b.to), str(a.from), str(a.to), a.end, FR.target_free(m.steps, m.before, b)])
	print("IR-337 T5: %d chained pairs checked" % found)
	assert_gt(found, 0, "the named moves hold chained pieces")
	assert_eq(bad.size(), 0, "chains overlap: " + "; ".join(bad.slice(0, 5)))


# ---------------------------------------------------------------- IR-337 test 2: the delay seam
func _starts_by_move(steps: Array, stage: int) -> Dictionary:
	var out: Dictionary = {}
	for r in FR.records(steps):
		if int(r.stage) == stage:
			out["%s>%s" % [str(r.from), str(r.to)]] = float(r.start)
	return out


## A column that only stage-0 records with a purely vertical move touch; -1 when none.
func _pure_column(recs: Array[Dictionary]) -> int:
	var touched: Dictionary = {}   # column -> {"pure": bool, "n": int}
	for r in recs:
		if int(r.stage) != 0:
			continue
		var cols: Array[int] = []
		for c in (r.legs as Array):
			if not cols.has(int((c as Vector2i).x)):
				cols.append(int((c as Vector2i).x))
		for col in cols:
			var e: Dictionary = touched.get(col, {"pure": true, "n": 0})
			e.n += 1
			if cols.size() > 1:
				e.pure = false
			touched[col] = e
	var best: int = -1
	var best_n: int = 0
	for col in touched:
		if bool(touched[col].pure) and int(touched[col].n) > best_n:
			best = int(col)
			best_n = int(touched[col].n)
	return best


func test_IR337_T2_seam_exists() -> void:
	assert_true(FR.has_api("set_test_fall_extra"), "AnimationSteps.set_test_fall_extra(extra: Dictionary) exists (API_CONTRACT_b.md section Q)")


func test_IR337_T2_a_longer_fall_in_an_unrelated_column_delays_no_other_piece() -> void:
	if not FR.has_api("set_test_fall_extra"):
		fail_test("the seam AnimationSteps.set_test_fall_extra does not exist yet")
		return
	var candidates: Array[Dictionary] = []
	if not _case4.is_empty():
		candidates.append(_case4)
	if not _case1.is_empty():
		candidates.append(_case1)
	candidates.append_array(_pool.slice(0, 20))
	var tested: int = 0
	var bad: Array[String] = []
	for m in candidates:
		var base: Array[Dictionary] = FR.records(m.steps)
		var col: int = _pure_column(base)
		if col < 0:
			continue
		var others_before: Dictionary = {}
		for r in base:
			if int(r.stage) == 0 and not (r.legs as Array).any(func(c: Vector2i) -> bool: return c.x == col):
				others_before["%s>%s" % [str(r.from), str(r.to)]] = float(r.start)
		if others_before.is_empty():
			continue
		FR.set_extra({col: 0.3})
		var steps2: Array[Dictionary] = FR.rebuild(m)
		FR.clear_extra()
		var after: Dictionary = _starts_by_move(steps2, 0)
		tested += 1
		var longer: bool = false
		for r2 in FR.records(steps2):
			if int(r2.stage) == 0 and int(r2.to.x) == col and float(r2.end) - float(r2.start) > 0.0:
				longer = true
		for key in others_before:
			if not after.has(key):
				bad.append("%s: record %s vanished when column %d fell 0.3 s longer" % [_tag(m), key, col])
			elif absf(float(after[key]) - float(others_before[key])) > FRAME + EPS:
				bad.append("%s: %s started %.3f, with column %d 0.3 s longer it starts %.3f" % [_tag(m), key, others_before[key], col, after[key]])
		assert_true(longer, "%s: the seam lengthened column %d" % [_tag(m), col])
	FR.clear_extra()
	print("IR-337 T2: seam tested on %d moves" % tested)
	assert_gt(tested, 2, "at least 3 moves have an unrelated column to lengthen")
	assert_eq(bad.size(), 0, "no other column's piece moved its start: " + "; ".join(bad.slice(0, 6)))


func after_each() -> void:
	FR.clear_extra()


# ---------------------------------------------------------------- IR-337 test 3: three columns, falls in columns 1 and 3
func test_IR337_T3_a_piece_in_column_3_does_not_start_later_because_column_1_also_falls() -> void:
	var solo: Dictionary = FS.plan([[{"from": Vector2i(3, 1), "to": Vector2i(3, 3)}]], [Vector2i(3, 1)])
	var both_passes: Array = [
		[{"from": Vector2i(3, 1), "to": Vector2i(3, 3)}, {"from": Vector2i(1, 1), "to": Vector2i(1, 6)}],
	]
	var both: Dictionary = FS.plan(both_passes, [Vector2i(3, 1), Vector2i(1, 1)])
	var staircase: Dictionary = FS.plan([
		[{"from": Vector2i(3, 1), "to": Vector2i(3, 3)}, {"from": Vector2i(1, 3), "to": Vector2i(1, 4)}],
		[{"from": Vector2i(1, 2), "to": Vector2i(1, 3)}],
		[{"from": Vector2i(1, 1), "to": Vector2i(1, 2)}],
	], [Vector2i(3, 1), Vector2i(1, 3), Vector2i(1, 2), Vector2i(1, 1)])
	var s_solo: float = -1.0
	for r in FR.records(solo.steps):
		if int(r.to.x) == 3:
			s_solo = float(r.start)
	assert_gte(s_solo, 0.0, "the column 3 piece has a record when alone")
	for plan in [both, staircase]:
		var s_with: float = -1.0
		for r in FR.records(plan.steps):
			if int(r.to.x) == 3:
				s_with = float(r.start)
		assert_gte(s_with, 0.0, "the column 3 piece has a record with column 1 falling too")
		assert_lte(s_with, s_solo + FRAME + EPS, "the column 3 piece starts at %.3f with column 1 falling too, %.3f alone" % [s_with, s_solo])


# ---------------------------------------------------------------- IR-337 test 4: static scan (as IR-189 (2))
func test_IR337_T4_the_fall_start_rule_has_no_constant_delay_timer_or_per_column_order_index() -> void:
	var path: String = "res://src/presentation/fall_flow.gd"
	var f: FileAccess = FileAccess.open(path, FileAccess.READ)
	assert_not_null(f, "fall_flow.gd is readable (the fall start rule lives there; API_CONTRACT_b.md section Q)")
	if f == null:
		return
	var text: String = f.get_as_text()
	f.close()
	var bad: Array[String] = []
	var n: int = 0
	for line in text.split("\n"):
		n += 1
		var code: String = line.split("#")[0]
		for pat in ["create_timer", "await ", "STAGGER", "PASS_GAP", "COLUMN_GAP", "col_index", "column_order", "* float(col", "* float(c.x", "* float(x)"]:
			if code.contains(pat):
				bad.append("line %d: %s" % [n, pat])
	assert_eq(bad.size(), 0, "no timer, stagger constant or per-column order index in the fall start rule: " + ", ".join(bad.slice(0, 6)))
