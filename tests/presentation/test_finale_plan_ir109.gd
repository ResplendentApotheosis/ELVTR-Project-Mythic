# GUT tests for IR-109 (win finale timing), CHANGED 23 Dec 2026 by IR-183 (owner round 9 item 8): the Rockets no longer fly in from the moves counter; they APPEAR on their cells at
# t0 + (k - 1) x gap, gap = min(0.15, 1.5 / N) (PROVISIONAL, OQ-262 (b)), the counter drops one per appearance to 0, then all fire in ONE frame after a hold of at most 0.3 s. The Skip button
# from time 0, the 2.25 s appearance cap, the 6.0 s cap and the coins stay. Pure planned times, no waiting.
# API (tests/API_CONTRACT.md section 48.8): FinalePlan.build(rockets) -> {has_finale, has_skip, skip_visible_from, appear_starts (N), gap, go_at, fire_starts (N, all go_at), fire_duration,
#   counter_after_each ([N-1 .. 0]), end, coins}; NO flight_starts, NO from. FinalePlan.skip_at(plan, t) as before.
# Removed by this change: "every flight starts by 0.5 s", "from moves_counter", gap 0.08, fires 0.08 s apart.
# Check: run the GUT suite on res://tests/presentation.
extends GutTest

const NA := preload("res://tests/helpers/new_api.gd")
const BB := preload("res://tests/helpers/board_builder.gd")
const PATH: String = "res://src/presentation/finale_plan.gd"
const EPS: float = 0.0001


func _plan(n: int) -> Dictionary:
	var p: Variant = NA.call_static(self, PATH, "build", [n])
	return p if p is Dictionary else {}


func test_IR109_four_moves_left_timeline() -> void:
	pending("SUPERSEDED 1 Jan 2027 by IR-384 (cap 2.5 s, Rockets together, no 0.15 s stagger); the replacement is test_finale_cap_ir384.gd")
	return
	var p: Dictionary = _plan(4)
	if p.is_empty():
		return
	assert_true(bool(p.has_finale))
	var appear: Array = p.get("appear_starts", [])
	assert_eq(appear.size(), 4, "one appearance per leftover move")
	if appear.size() != 4:
		return
	# CHANGED 24 Dec 2026 (OQ-278): gap is 0 (one frame) or min(0.05, 1.5 / 4) = 0.05; was 0.15.
	var g4: float = float(p.gap)
	assert_almost_eq(g4, 0.15, EPS, "CHANGED 28 Dec 2026 (IR-241, OQ-322 b): the stagger is 0.15 s, got %f" % g4)
	for k in range(appear.size()):
		assert_almost_eq(float(appear[k]) - float(appear[0]), g4 * k, EPS, "Rocket %d appears %.2f s after the first" % [k + 1, g4 * k])
	assert_lte(float(appear[appear.size() - 1]), 2.25 + EPS, "all have appeared by 2.25 s")
	var fires: Array = p.fire_starts
	assert_eq(fires.size(), 4)
	var go: float = float(p.get("go_at", -1.0))
	for k in range(1, fires.size()):
		assert_gt(float(fires[k]), float(fires[k - 1]), "CHANGED 28 Dec 2026 (IR-241): the fires are one after another, no longer all in one frame")
	assert_gte(float(fires[0]), float(appear[0]) - EPS, "the first fire is not before the first appearance")
	assert_almost_eq(go, float(fires[0]), EPS, "go_at is the first fire")
	assert_lte(float(p.fire_duration), 0.25 + EPS, "each effect at most 0.25 s")
	assert_lte(float(p.end), 6.0 + EPS, "the plan ends by 6.0 s")
	assert_eq(int(p.coins), 40, "20 + 5 x 4")
	assert_false(p.has("flight_starts") and not (p.flight_starts as Array).is_empty(), "no flights")
	assert_false(p.has("from") and String(p.from) != "", "and no flight origin")


func test_IR109_skip_is_visible_from_time_zero() -> void:
	var p: Dictionary = _plan(4)
	if p.is_empty():
		return
	assert_true(bool(p.has_skip))
	assert_eq(float(p.skip_visible_from), 0.0, "not hidden during the appearances")


func test_IR109_skip_during_the_appearances_jumps_to_the_result_with_the_same_coins() -> void:
	var p: Dictionary = _plan(4)
	if p.is_empty():
		return
	var s: Variant = NA.call_static(self, PATH, "skip_at", [p, 0.3])
	if not s is Dictionary:
		return
	assert_almost_eq(float(s.result_at), 0.3, EPS, "the result shows at once")
	assert_eq(int(s.coins), 40, "same coins as playing it out")
	assert_eq(int(s.fires_applied), 4, "the final board has all 4 fires applied")


func test_IR109_sixty_moves_left_shrinks_the_gap_but_drops_nothing() -> void:
	pending("SUPERSEDED 1 Jan 2027 by IR-384 (cap 2.5 s, Rockets together, no 0.15 s stagger); the replacement is test_finale_cap_ir384.gd")
	return
	var p: Dictionary = _plan(60)
	if p.is_empty():
		return
	assert_eq((p.fire_starts as Array).size(), 60, "all 60 Rockets fire")
	assert_eq((p.get("appear_starts", []) as Array).size(), 60, "all 60 appear")
	assert_almost_eq(float(p.gap), 1.5 / 60.0, 0.0001, "gap = min(0.15, 1.5 / N) = 0.025 s (CHANGED 28 Dec 2026, IR-241)")
	assert_lte(float(p.end), 6.0 + EPS, "at or before 6.0 s")
	assert_eq(int(p.coins), 320, "20 + 5 x 60")
	var a: Array = p.get("appear_starts", [])
	if a.size() < 10:
		return
	for k in range(1, 60):
		assert_gt(float(a[k]), float(a[k - 1]) - EPS, "appearances stay in order")


func test_IR109_won_on_the_last_move_has_no_finale_and_no_skip() -> void:
	var p: Dictionary = _plan(0)
	if p.is_empty():
		return
	assert_false(bool(p.has_finale))
	assert_false(bool(p.has_skip), "no Skip button")
	assert_eq((p.fire_starts as Array).size(), 0)
	assert_eq(float(p.end), 0.0, "the result screen follows the settle at once")
	assert_eq(int(p.coins), 20)


func test_IR109_ten_moves_left_use_the_normal_gap_and_end_by_six_seconds() -> void:
	pending("SUPERSEDED 1 Jan 2027 by IR-384 (cap 2.5 s, Rockets together, no 0.15 s stagger); the replacement is test_finale_cap_ir384.gd")
	return
	var p: Dictionary = _plan(10)
	if p.is_empty():
		return
	assert_lte(float(p.end), 6.0 + EPS)
	# CHANGED 24 Dec 2026 (OQ-278): gap 0 or 0.05 s (was 0.15 s); the last one appears at most 0.45 s after the first (was 1.35 s).
	var g10: float = float(p.gap)
	assert_almost_eq(g10, 0.15, EPS, "CHANGED 28 Dec 2026 (IR-241): gap is min(0.15, 1.5 / 10) = 0.15 s, got %f" % g10)
	var a: Array = p.get("appear_starts", [])
	if a.size() < 10:
		return
	assert_almost_eq(float(a[9]) - float(a[0]), 9.0 * g10, EPS, "the last one appears 9 gaps after the first")
	assert_lte(float(a[9]) - float(a[0]), 1.35 + EPS, "at most 1.35 s after the first (CHANGED 28 Dec 2026, IR-241)")


func test_IR109_cap_holds_for_every_count_up_to_200() -> void:
	pending("SUPERSEDED 1 Jan 2027 by IR-384: the gap min(0.15, 1.5 / N) and the 2.25 s appearance cap are gone; the 2.5 s cap is tested in test_finale_cap_ir384.gd")
	return
	for n in [1, 2, 5, 47, 48, 100, 200]:
		var p: Dictionary = _plan(n)
		if p.is_empty():
			return
		assert_lte(float(p.end), 6.0 + EPS, "n=%d" % n)
		assert_eq((p.fire_starts as Array).size(), n, "n=%d: none dropped, none merged" % n)
		assert_eq((p.get("appear_starts", []) as Array).size(), n, "n=%d: every Rocket appears" % n)
		if (p.get("appear_starts", []) as Array).size() == n:
			assert_lte(float((p.get("appear_starts", []) as Array)[n - 1]), 2.25 + EPS, "n=%d: all appeared by 2.25 s" % n)
		var gn: float = float(p.gap)
		assert_almost_eq(gn, minf(0.15, 1.5 / float(n)), 0.0001, "n=%d gap is min(0.15, 1.5 / N) (CHANGED 28 Dec 2026, IR-241), got %f" % [n, gn])
		assert_eq(int(p.coins), 20 + 5 * n, "n=%d coins" % n)


func test_IR109_the_logic_still_makes_one_rocket_per_leftover_move_with_the_same_coins() -> void:
	var board: BoardModel = BB.blank(9, 9, 5)
	board.palette = BB.spread_palette()
	board.moves = 4
	var events: Array[BoardEvent] = MatchResolver.fire_finale(board)
	var made: int = 0
	for e in events:
		if e.type == "special_created" and bool(e.data.get("finale", false)):
			made += 1
	assert_eq(made, 4, "4 finale Rockets")
	assert_eq(GoalTracker.win_coins(4), 40)
	var p: Dictionary = _plan(4)
	if not p.is_empty():
		assert_eq(int(p.coins), GoalTracker.win_coins(4), "the plan's coins are the tracker's coins")


func test_IR109_the_counter_drops_one_per_appearance_to_zero() -> void:
	pending("SUPERSEDED 1 Jan 2027 by IR-384 (2): the counter ticks at equal spacing, not per appearance; see test_finale_cap_ir384.gd")
	return
	var p: Dictionary = _plan(4)
	if p.is_empty():
		return
	assert_eq(p.get("counter_after_each", []), [3, 2, 1, 0], "the counter shows 4, then 3, 2, 1, 0 as each Rocket appears")


func test_IR109_with_no_moves_left_there_is_nothing_to_count() -> void:
	var p: Dictionary = _plan(0)
	if p.is_empty():
		return
	assert_false(bool(p.has_finale))
	assert_eq((p.get("counter_after_each", []) as Array).size(), 0)
