# GUT tests for IR-109 (win finale timing): ~2 s intro, fires 0.08 s apart, Skip from time 0, 6 s cap, coins unchanged.
# Pure planned times, no waiting. New API (tests/API_CONTRACT.md, section "IR-108 to IR-115"): class FinalePlan,
# src/presentation/finale_plan.gd, static: build(rockets: int) -> Dictionary, skip_at(plan: Dictionary, t: float) -> Dictionary.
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
	var p: Dictionary = _plan(4)
	if p.is_empty():
		return
	assert_true(bool(p.has_finale))
	var flights: Array = p.flight_starts
	assert_eq(flights.size(), 4, "one flight per leftover move")
	for t in flights:
		assert_lte(float(t), 0.5 + EPS, "every flight starts by 0.5 s")
	assert_between(float(p.intro_end), 1.75, 2.25 + EPS, "the intro is about 2 s")
	assert_almost_eq(float(p.intro_end), 2.0, EPS)
	var fires: Array = p.fire_starts
	assert_eq(fires.size(), 4)
	for k in range(4):
		assert_almost_eq(float(fires[k]), 2.0 + 0.08 * k, EPS, "fire %d" % k)
	assert_lte(float(p.fire_duration), 0.25 + EPS, "each effect at most 0.25 s")
	assert_lte(float(p.end), 2.6, "the plan ends by 2.6 s")
	assert_eq(int(p.coins), 40, "20 + 5 x 4")


func test_IR109_skip_is_visible_from_time_zero() -> void:
	var p: Dictionary = _plan(4)
	if p.is_empty():
		return
	assert_true(bool(p.has_skip))
	assert_eq(float(p.skip_visible_from), 0.0, "not hidden during the intro")


func test_IR109_skip_during_the_intro_jumps_to_the_result_with_the_same_coins() -> void:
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
	var p: Dictionary = _plan(60)
	if p.is_empty():
		return
	assert_eq((p.fire_starts as Array).size(), 60, "all 60 Rockets fire")
	assert_eq((p.flight_starts as Array).size(), 60)
	assert_almost_eq(float(p.gap), (4.0 - 0.25) / 59.0, 0.001, "gap = (4.0 - 0.25) / 59")
	assert_lte(float(p.end), 6.0 + EPS, "at or before 6.0 s")
	assert_eq(int(p.coins), 320, "20 + 5 x 60")
	var fires: Array = p.fire_starts
	for k in range(1, 60):
		assert_gt(float(fires[k]), float(fires[k - 1]) - EPS, "fires stay in order")


func test_IR109_won_on_the_last_move_has_no_finale_and_no_skip() -> void:
	var p: Dictionary = _plan(0)
	if p.is_empty():
		return
	assert_false(bool(p.has_finale))
	assert_false(bool(p.has_skip), "no Skip button")
	assert_eq((p.fire_starts as Array).size(), 0)
	assert_eq(float(p.end), 0.0, "the result screen follows the settle at once")
	assert_eq(int(p.coins), 20)


func test_IR109_ten_moves_left_total_at_most_six_seconds() -> void:
	var p: Dictionary = _plan(10)
	if p.is_empty():
		return
	assert_lte(float(p.end), 6.0 + EPS)
	assert_almost_eq(float(p.gap), 0.08, EPS, "the normal gap is kept while it fits")


func test_IR109_cap_holds_for_every_count_up_to_200() -> void:
	for n in [1, 2, 5, 47, 48, 100, 200]:
		var p: Dictionary = _plan(n)
		if p.is_empty():
			return
		assert_lte(float(p.end), 6.0 + EPS, "n=%d" % n)
		assert_eq((p.fire_starts as Array).size(), n, "n=%d: none dropped, none merged" % n)
		assert_eq(int(p.coins), 20 + 5 * n, "n=%d coins" % n)


func test_IR109_the_logic_still_fires_one_rocket_per_leftover_move_with_the_same_coins() -> void:
	# The plan changes only the picture: the resolver's finale is the same as before (IR-16).
	var board: BoardModel = BB.blank(9, 9, 5)
	board.palette = BB.spread_palette()
	board.moves = 4
	var events: Array[BoardEvent] = MatchResolver.fire_finale(board)
	var fires: int = 0
	for e in events:
		if e.type == "special_created" and bool(e.data.get("finale", false)):
			fires += 1
	assert_eq(fires, 4, "4 finale Rockets")
	assert_eq(GoalTracker.win_coins(4), 40)
	var p: Dictionary = _plan(4)
	if not p.is_empty():
		assert_eq(int(p.coins), GoalTracker.win_coins(4), "the plan's coins are the tracker's coins")


# ---------------------------------------------------------------- CHANGED 21 Dec 2026 (second owner decision): flights leave the moves counter

func test_IR109_every_flight_leaves_from_the_moves_counter_never_the_top_bar() -> void:
	var p: Dictionary = _plan(4)
	if p.is_empty():
		return
	assert_eq(String(p.get("from", "")), "moves_counter", "the point kind every flight starts from")
	assert_ne(String(p.get("from", "")), "top_bar")
	var nums: Array = p.get("counter_after_each", [])
	assert_eq(nums, [3, 2, 1, 0], "the counter shows 4 at the start, then 3, 2, 1, 0 as each one leaves")


func test_IR109_with_no_moves_left_there_is_no_flight_origin() -> void:
	var p: Dictionary = _plan(0)
	if p.is_empty():
		return
	assert_false(bool(p.has_finale))
	assert_eq((p.get("counter_after_each", []) as Array).size(), 0)
