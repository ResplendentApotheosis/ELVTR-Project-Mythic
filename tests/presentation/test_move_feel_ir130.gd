# GUT tests for IR-130 (juice pass): swap <= 0.15 s, pop <= 0.12 s, the fall starts at once (gaps <= 0.05 s), eases in,
# ends with a small landing squash and lasts 0.25 to 0.35 s; a plain move <= 1.0 s; a cascade step 0.25 to 0.40 s (CHANGED 26 Dec 2026, OQ-310).
# Presentation only; every test also checks the events equal a logic-only run.
# New API (tests/API_CONTRACT.md, section 40.3): fall step "ease" = "in"; AnimationSteps.fall_ease(t); a "squash" step;
# optional "column_delays" on fall steps.
# Check: run the GUT suite on res://tests/presentation.
extends GutTest

const JM := preload("res://tests/helpers/juice_moves.gd")
const NA := preload("res://tests/helpers/new_api.gd")
const P := preload("res://tests/helpers/pace.gd")   # CHANGED 28 Dec 2026 (IR-285): movement numbers are read x PACE_FACTOR
const AS_PATH: String = "res://src/presentation/animation_steps.gd"
const EPS: float = 0.0001


func _first(steps: Array, type: String) -> int:
	for i in range(steps.size()):
		if steps[i].type == type:
			return i
	return -1


func test_IR130_swap_and_pop_durations() -> void:
	var r: Dictionary = JM.run("plain")
	JM.assert_events_unchanged(self, "plain")
	var sw: int = _first(r.steps, "swap")
	var cl: int = _first(r.steps, "clear")
	assert_gte(sw, 0)
	assert_gte(cl, 0)
	assert_lte(float(r.steps[sw].duration), 0.15 + EPS, "swap at most 0.15 s")
	assert_lte(float(r.steps[cl].duration), 0.12 + EPS, "pop at most 0.12 s")


func test_IR130_the_fall_starts_at_once_after_the_pop() -> void:
	var r: Dictionary = JM.run("plain")
	var st: Array[float] = AnimationSteps.start_times(r.steps)
	var cl: int = _first(r.steps, "clear")
	var fl: int = _first(r.steps, "fall")
	assert_gte(fl, 0, "there is a fall")
	if cl < 0 or fl < 0:
		return
	var gap: float = st[fl] - (st[cl] + float(r.steps[cl].duration))
	assert_lte(gap, 0.05 + EPS, "the fall starts at most 0.05 s after the pop ends")
	assert_gte(st[fl], st[cl] - EPS, "and never before the pop starts")


func test_IR130_a_short_fall_lasts_0_25_to_0_35_seconds_and_eases_in() -> void:
	var r: Dictionary = JM.run("plain")
	var fl: int = _first(r.steps, "fall")
	if fl < 0:
		fail_test("no fall step")
		return
	var f: Dictionary = r.steps[fl]
	var longest: int = 0
	for m in f.moves:
		longest = maxi(longest, absi(m["to"].y - m["from"].y))
	assert_between(longest, 1, 3, "this board falls 1 to 3 cells")
	assert_between(float(f.duration), P.s(0.25) - EPS, P.s(0.35) + EPS, "a fall of 1 to 3 cells lasts about 0.3 s x PACE_FACTOR (IR-285)")
	assert_true(["in", "quad_in"].has(f.get("ease")), "the fall accelerates (\"in\", or \"quad_in\" since IR-147 round 4)")
	var half: Variant = NA.call_static(self, AS_PATH, "fall_ease", [0.5])
	if half != null:
		assert_lt(float(half), 0.5, "less distance covered in the first half of the time than in the second")
		assert_almost_eq(float(NA.script(AS_PATH).fall_ease(0.0)), 0.0, EPS)
		assert_almost_eq(float(NA.script(AS_PATH).fall_ease(1.0)), 1.0, EPS)
		var prev: float = 0.0
		for k in range(1, 11):
			var v: float = float(NA.script(AS_PATH).fall_ease(float(k) / 10.0))
			assert_gte(v, prev - EPS, "never goes backwards")
			prev = v


func test_IR130_landing_squash_follows_the_fall() -> void:
	var r: Dictionary = JM.run("plain")
	var fl: int = _first(r.steps, "fall")
	var sq: int = _first(r.steps, "squash")
	assert_gte(sq, 0, "a squash step exists")
	if fl < 0 or sq < 0:
		return
	var s: Dictionary = r.steps[sq]
	assert_gt(s.cells.size(), 0, "it names the landed cells")
	assert_between(float(s.scale), 0.8, 0.95, "a small squash")
	assert_between(float(s.duration), 0.04 - EPS, 0.12 + EPS, "and a quick one")
	var st: Array[float] = AnimationSteps.start_times(r.steps)
	assert_between(st[sq], st[fl] + float(r.steps[fl].duration) - 0.05, st[fl] + float(r.steps[fl].duration) + 0.05, "the squash starts as the fall lands")


func test_IR130_columns_may_stagger_by_at_most_0_05_s() -> void:
	var r: Dictionary = JM.run("plain")
	for s in JM.of_type(r.steps, "fall"):
		var delays: Dictionary = s.get("column_delays", {})
		for x in delays:
			assert_between(float(delays[x]), 0.0, 0.05 + EPS, "column %s waits at most 0.05 s" % x)


func test_IR130_plain_three_match_swap_to_still_at_most_1_second() -> void:
	for seed_value in range(1, 6):
		var r: Dictionary = JM.run("plain", seed_value)
		if EV_count_matches(r.events) != 1:
			continue
		assert_lte(JM.total(r.steps), 1.0 + EPS, "seed %d" % seed_value)
		assert_lte(JM.longest_idle(r.steps), 0.05 + EPS, "no dead stretch")


func EV_count_matches(events: Array) -> int:
	var n: int = 0
	for e in events:
		if e.type == "match":
			n += 1
	return n


func test_IR130_one_cascade_step_adds_0_3_to_0_45_seconds() -> void:
	var tested: int = 0
	for seed_value in range(1, 16):
		var c: Dictionary = JM.run("cascade", seed_value)
		if EV_count_matches(c.events) != 2:
			continue
		var p: Dictionary = JM.run("plain", seed_value)
		if EV_count_matches(p.events) != 1:
			continue
		tested += 1
		var extra: float = JM.total(c.steps) - JM.total(p.steps)
		assert_between(extra, P.s(0.25) - EPS, P.s(0.40) + EPS, "seed %d: the cascade step adds 0.25 to 0.40 s x PACE_FACTOR (OQ-310, IR-285)" % seed_value)
		assert_lte(JM.total(c.steps), 1.5 + EPS, "swap to still at most 1.5 s")
		assert_lte(JM.longest_idle(c.steps), 0.05 + EPS, "no step gap above 0.05 s")
		var st: Array[float] = AnimationSteps.start_times(c.steps)
		var pops: Array[float] = []
		for i in range(c.steps.size()):
			if c.steps[i].type == "clear":
				pops.append(st[i])
		if pops.size() >= 2:
			assert_between(pops[1] - pops[0], P.s(0.25) - EPS, P.s(0.45) + EPS, "the next cascade pop starts 0.25 to 0.45 s after the previous one (IR-130 step, incl. IR-147 column stagger)")
	assert_gt(tested, 0, "at least one seed makes exactly one cascade")
	JM.assert_events_unchanged(self, "cascade")


func test_IR130_invalid_swap_bounces_back_in_0_2_seconds() -> void:
	var r: Dictionary = JM.run("invalid")
	JM.assert_events_unchanged(self, "invalid")
	var i: int = _first(r.steps, "invalid_swap")
	assert_gte(i, 0)
	if i >= 0:
		assert_almost_eq(float(r.steps[i].duration), P.s(0.2), 0.006, "0.2 s x PACE_FACTOR = 0.23 s (IR-285)")


func test_IR130_timing_tool_idle_limit_is_0_05_seconds() -> void:
	var s: Script = NA.script("res://tools/timing/measure_moves.gd")
	if s == null:
		fail_test("tools/timing/measure_moves.gd is missing")
		return
	var consts: Dictionary = s.get_script_constant_map()
	assert_true(consts.has("IDLE_LIMIT"))
	assert_lte(float(consts.get("IDLE_LIMIT", 1.0)), 0.05 + EPS, "the idle column may read at most 0.05 s")
