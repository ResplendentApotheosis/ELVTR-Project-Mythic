# CHANGED 24 Dec 2026 (round 10, OQ-278): the 0.15 s step is REPLACED by min(0.05, 1.5 / N) or 0 (the same frame); tests 1, 3 and 5 accept both builds. Hold 0.3 s, seeded order, edge launch unchanged.
# GUT tests for IR-183 (owner round 9 item 8, 23 Dec 2026; REPLACES IR-168's landing / 0.1 s vanish and IR-162's flying in; OQ-262 Option A APPROVED, interval 0.15 s and hold 0.3 s PROVISIONAL):
# the win finale's Rockets appear on their cells AT ONCE (the plain piece goes in the same frame), the moves counter drops one per Rocket to 0, then all take off in the same frame; no flight, no bounce.
# NEW API (tests/API_CONTRACT.md section 48.8):
#   the finale "special" step (finale true): "appear_at" (absolute; = the step's start), "counter_after" (int: N - k, shown from that frame); NO "flight_start", "landing_at", "remove_at", "pop_in";
#   an edge launch keeps "launch": "edge", "pop_pos", "line", "direction" and appears at once on the margin; the waits between two appearances are hold steps (hold true, hold_rule "IR-109", IR-165)
#   every finale-origin "fire" step (rocket_fire of a finale Rocket that no earlier line set off) starts in ONE frame T_go, 0 to 0.3 s after the last appearance
#   FinalePlan.build(n) -> keys "appear_starts" (Array[float], N), "gap" (min(0.15, 1.5 / N)), "go_at", "fire_starts" (every finale-origin fire; all equal go_at when no Rocket sets another off), "counter_after_each" ([N-1 .. 0]),
#       "end" <= 6.0, "coins" 20 + 5 N; no "flight_starts" and no "from"
# Check: run res://tests/presentation/test_finale_appear_ir183.gd.
extends GutTest

const PA := preload("res://tests/helpers/picture_api.gd")
const R3 := preload("res://tests/helpers/round3.gd")
const JM := preload("res://tests/helpers/juice_moves.gd")
const BB := preload("res://tests/helpers/board_builder.gd")
const FRAME: float = 1.0 / 60.0
const EPS: float = 0.0005


## A 12x12 board with `n` row Rockets on cells (k, k): every Rocket in its own row, so no line sets another Rocket off.
func _row_plan(n: int, seed_value: int = 1) -> Dictionary:
	var dirs: Array = []
	var cells: Array = []
	for k in range(n):
		dirs.append("rocket_row")
		cells.append(Vector2i(k, k))
	return PA.finale_plan(func() -> BoardModel:
		var b: BoardModel = BB.blank(12, 12, seed_value)
		b.palette = BB.spread_palette()
		b.moves = n
		return b, dirs, cells)


func _appearances(steps: Array) -> Array[int]:
	var out: Array[int] = []
	for i in range(steps.size()):
		if steps[i].type == "special" and bool(steps[i].get("finale", false)):
			out.append(i)
	return out


## CHANGED 24 Dec 2026 (round 10, OQ-278): the gap read from the plan must be exactly 0 (all in one frame) or min(0.05, 1.5 / n). Both builds pass.
func _gap_ok(steps: Array, app: Array[int], n: int) -> float:
	var st: Array[float] = R3.starts(steps)
	var g: float = (st[app[1]] - st[app[0]]) if app.size() > 1 else 0.0
	var allowed: float = minf(0.15, 1.5 / float(n))
	assert_lte(g * float(maxi(app.size() - 1, 0)), 0.15 + 0.0006, "CHANGED 1 Jan 2027 (IR-384 (1)): all Rockets appear within 0.15 s in all (was min(0.15, 1.5 / N) per step), got %.4f per step" % g)
	for k in range(1, app.size()):
		assert_almost_eq(st[app[k]] - st[app[k - 1]], g, 0.0006, "every step between appearances is the same gap")
	return g


func _need() -> bool:
	return PA.need(self, "pictures_at") and PA.need(self, "board_at") and PA.need(self, "moving_at")


## CHANGED 24 Dec 2026 (IR-183 test 1, OQ-278): was 0.15 s apart. Now the four appear in one frame, or at most 0.05 s apart (t0, +0.05, +0.10, +0.15).
func test_IR183_T1_four_rockets_appear_in_one_frame_or_at_most_0_05_s_apart_and_the_piece_goes_in_the_same_frame() -> void:
	var p: Dictionary = _row_plan(4)
	var steps: Array = p.steps
	var st: Array[float] = R3.starts(steps)
	var app: Array[int] = _appearances(steps)
	assert_eq(app.size(), 4, "four finale Rockets")
	if app.size() != 4 or not _need():
		return
	var g: float = _gap_ok(steps, app, 4)
	var t0: float = st[app[0]]
	for k in range(4):
		var s: Dictionary = steps[app[k]]
		assert_almost_eq(float(s.get("appear_at", -1.0)), t0 + g * k, 0.003, "Rocket %d appears at t0 + %.2f" % [k + 1, g * k])
		assert_almost_eq(st[app[k]], float(s.get("appear_at", -2.0)), EPS, "appear_at is the step's start")
		if g > 0.0006:
			assert_eq(int(s.get("counter_after", -9)), 3 - k, "stepped build: the counter reads %d from that frame" % (3 - k))
		else:
			assert_eq(int(s.get("counter_after", -9)), 0, "same-frame build: the counter shows 0 in the one appearance frame")
		for key in ["flight_start", "landing_at", "remove_at", "pop_in"]:
			assert_false(s.has(key), "no %s: nothing flies in, nothing pops" % key)
		var cell: Vector2i = s.cell
		var t: float = float(s.get("appear_at", -1.0))
		var plain: Array = PA.pictures_at(steps, cell, t - 0.0001, p.before)
		assert_eq(PA.keys(plain).size(), 1, "Rocket %d: the plain piece stands a hair before" % (k + 1))
		var now: Array = PA.pictures_at(steps, cell, t, p.before)
		assert_eq(PA.keys(now), ["rocket_row:"], "Rocket %d: in its first frame the Rocket stands ALONE (never both, never empty)" % (k + 1))
		if now.size() == 1:
			assert_eq(float(now[0].scale), 1.0, "scale exactly 1.0")
	assert_eq(int(steps[app[3]].get("counter_after", -9)), 0, "the counter shows 0 when the last one has appeared")


func test_IR183_T2_no_cell_is_empty_and_no_rocket_has_any_scale_other_than_1_before_take_off() -> void:
	var p: Dictionary = _row_plan(6)
	var steps: Array = p.steps
	var app: Array[int] = _appearances(steps)
	if app.is_empty() or not _need():
		assert_false(app.is_empty())
		return
	var st: Array[float] = R3.starts(steps)
	var go: float = INF
	for i in R3.idx(steps, "fire", "rocket_fire"):
		go = minf(go, st[i])
	var t: float = st[app[0]] - 0.1
	var cells: Array = []
	for i in app:
		cells.append(steps[i].cell)
	while t < go - 0.001:
		for c in cells:
			var pics: Array = PA.pictures_at(steps, c, maxf(t, 0.0), p.before)
			assert_eq(pics.size(), 1, "t=%.3f: %s is never empty and never doubled" % [t, c])
			if pics.size() == 1 and String(pics[0].kind).begins_with("rocket"):
				assert_eq(float(pics[0].scale), 1.0, "t=%.3f: no overshoot, squash or pop-in" % t)
		for m in PA.moving_at(steps, maxf(t, 0.0), p.before):
			assert_false(String(m.kind).begins_with("rocket"), "t=%.3f: no flying Rocket picture before take-off" % t)
		t += FRAME
		if get_fail_count() > 5:
			return


## CHANGED 24 Dec 2026 (IR-183 test 3, OQ-278): the step is at most 0.05 s (was 0.15 s); the last Rocket appears at most t0 + 0.45 s (was t0 + 1.35 s).
func test_IR183_T3_ten_rockets_step_at_most_0_05_s_all_fire_in_one_frame_and_the_caps_hold() -> void:
	var p: Dictionary = _row_plan(10)
	var steps: Array = p.steps
	var st: Array[float] = R3.starts(steps)
	var app: Array[int] = _appearances(steps)
	assert_eq(app.size(), 10)
	if app.size() != 10:
		return
	var g: float = _gap_ok(steps, app, 10)
	var t0: float = st[app[0]]
	assert_lte(g, 0.15 + 0.0006, "the step is at most 0.15 s (CHANGED 28 Dec 2026, IR-241)")
	assert_lte(st[app[9]] - t0, 1.35 + 0.005, "the last Rocket appears at most t0 + 1.35 s (CHANGED 28 Dec 2026, IR-241)")
	assert_eq(int(steps[app[9]].get("counter_after", -9)), 0, "and the counter shows 0 in that frame")
	assert_lte(st[app[9]], 2.25 + EPS, "all appeared by 2.25 s")
	var fires: Array[int] = R3.idx(steps, "fire", "rocket_fire")
	assert_eq(fires.size(), 10, "ten beams")
	var go: float = st[fires[0]]
	# CHANGED 1 Jan 2027 (IR-183 amendment, IR-384): the 28 Dec 2026 stagger is gone; fires are together. Staggered-fire assertion dropped.
	for k in range(1, fires.size()):
		assert_almost_eq(st[fires[k]], go, EPS, "IR-384: fire %d starts in the same frame as fire 1 (no stagger)" % [k + 1])
	assert_gte(go, st[app[0]], "no fire before the first Rocket has appeared")
	assert_lte(JM.total(steps), 6.0 + EPS, "the whole finale ends by 6.0 s")
	for i in range(app[0], app[9]):
		if steps[i].type == "wait":
			assert_true(bool(steps[i].get("hold", false)) and steps[i].get("hold_rule", "") == "IR-109", "a wait between appearances is a named hold (IR-165)")


func test_IR183_T5_with_two_plain_pieces_and_five_moves_rockets_3_to_5_appear_on_the_margin_and_empty_no_cell() -> void:
	var p: Dictionary = PA.finale_plan(func() -> BoardModel:
		var b: BoardModel = BB.blank(5, 5, 7)
		b.palette = BB.spread_palette()
		b.moves = 5
		for y in range(5):
			for x in range(5):
				BB.put(b, "O", [[x, y]])
		BB.put(b, "Y", [[1, 1], [3, 3]])
		return b, ["rocket_row", "rocket_row", "rocket_row", "rocket_col", "rocket_row"], [], [])
	var steps: Array = p.steps
	var app: Array[int] = _appearances(steps)
	assert_eq(app.size(), 5, "five appearances, edge ones included")
	if app.size() != 5 or not _need():
		return
	var st: Array[float] = R3.starts(steps)
	var edges: int = 0
	for k in range(5):
		var s: Dictionary = steps[app[k]]
		if absf(st[app[1]] - st[app[0]]) > 0.0006:
			assert_eq(int(s.get("counter_after", -9)), 4 - k, "stepped build: counter %d (a same-frame build shows 0 once, OQ-278)" % (4 - k))
		if k >= 2:
			assert_eq(s.get("launch", ""), "edge", "Rocket %d is an edge launch" % (k + 1))
			assert_lt(float((s.get("pop_pos", Vector2.ZERO) as Vector2).x) if s.get("direction", "") == "row" else float((s.get("pop_pos", Vector2.ZERO) as Vector2).y), 0.0, "on the margin outside the board")
			assert_false(s.has("flight_start"), "no flight")
			edges += 1
	assert_eq(edges, 3)
	assert_eq(GoalTracker.win_coins(5), 45, "coins 20 + 25")
	var t: float = 0.0
	var go: float = INF
	for i in R3.idx(steps, "fire", "rocket_fire"):
		go = minf(go, st[i])
	while t < go - 0.001:
		assert_gte(PA.board_at(steps, t, p.before).size(), 25, "t=%.3f: no cell of the 5x5 board is emptied by an edge Rocket" % t)
		t += FRAME * 3.0


func test_IR183_T7_skip_applies_the_whole_result_with_the_logic_board_and_counter_0() -> void:
	var p: Dictionary = _row_plan(6)
	assert_eq(AnimationSteps.skip_visible_from(p.steps), 0.0, "Skip is there from the start")
	assert_true(AnimationSteps.needs_skip(p.steps))
	if not _need():
		return
	assert_eq(PA.first_diff(PA.flatten(PA.board_after_skip(p.steps, p.before)), PA.logic_flat(p.board)), "", "Skip shows the logic board")
	var last: Dictionary = p.steps[p.steps.size() - 1]
	assert_eq(last.type, "sync")
	assert_eq(int(last.get("moves", 0)), 0, "the final sync shows the counter at 0")


func test_IR183_T8_the_plan_events_and_coins_equal_the_logic_only_run() -> void:
	var p: Dictionary = _row_plan(8, 4)
	var logic: BoardModel = BB.blank(12, 12, 4)
	logic.palette = BB.spread_palette()
	logic.moves = 8
	var dirs: Array = []
	var cells: Array = []
	for k in range(8):
		dirs.append("rocket_row")
		cells.append(Vector2i(k, k))
	var ev: Array[BoardEvent] = MatchResolver.fire_finale(logic, dirs, cells)
	assert_eq(JM.sig(p.events), JM.sig(ev), "events equal a logic-only run")
	assert_eq(BoardSnapshot.piece_grid(p.board), BoardSnapshot.piece_grid(logic), "same final board")
	assert_eq(GoalTracker.win_coins(8), 60)
