# GUT tests for IR-243 (NEW 28 Dec 2026, owner playtest 27 Dec 2026 section 3; EXTENDS IR-214; PRESENTATION ONLY; numbers PROVISIONAL, OQ-323): the finished cart leaves in four beats.
# NEW API (tests/API_CONTRACT.md section 60.3):
#   the `cart_roll_off` step holds "beats": [{"name": "settle"|"tip"|"roll"|"fade", "start": s, "duration": d} x 4, in that order, start relative to the step's start; the last one ends at or before the step's "duration"],
#   "duration" <= CartView.ROLL_SECONDS <= 1.0 (OQ-323 b), "roll_to" "left" | "right" (nearer side, left on the centre column: OQ-323 a), "blocks" false.
#   CartView.roll_frame(footprint: Rect2, board_rect: Rect2, roll_to: String, t: float) -> {"rect": Rect2 (the 640 px picture's box), "center_x": float, "rotation": float (radians, the tip back),
#     "wheel_rotation": float (radians, both wheels), "alpha": float}   t = seconds from the step's start; alpha 0 from the step's duration on.
#   AnimationSteps.still_time(steps) does not count a `cart_roll_off` step (the next swap is accepted while it plays).
# CHANGED 29 Dec 2026: T4 also asserts AnimationSteps.cart_block(steps) <= 0.5 and == 0 (API_CONTRACT 70.7). The scene-level roll tests are in test_cart_roll_ir297.gd.
# Check: run res://tests/presentation/test_cart_leaves_ir243.gd.
extends "res://tests/helpers/cart_test_base.gd"

const NA := preload("res://tests/helpers/new_api.gd")
const CV: String = "res://src/presentation/cart_view.gd"
const CELL: float = 64.0
const EPS: float = 0.0005
const BEATS: Array[String] = ["settle", "tip", "roll", "fade"]


func _footprint(x: int, y: int) -> Rect2:
	return Rect2(x * CELL, y * CELL, 2 * CELL, 2 * CELL)


func _board_rect() -> Rect2:
	return Rect2(0.0, 0.0, 9.0 * CELL, 9.0 * CELL)


## A done cart at (x, 3): three red pieces tied, freed by one match.
func _done(x: int) -> Dictionary:
	var board: BoardModel = cart_board({"R": 3}, x, 3)
	BB.put(board, "R", [[x - 1, 5], [x, 5], [x + 1, 6]])
	var before: Dictionary = BoardSnapshot.piece_grid(board)
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(x + 1, 6), Vector2i(x + 1, 5))
	return {"events": events, "steps": AnimationSteps.build(events, before, board), "board": board, "before": before}


func _roll(steps: Array) -> Dictionary:
	for s in steps:
		if s.type == "cart_roll_off":
			return s
	return {}


func _beat(roll: Dictionary, name: String) -> Dictionary:
	for b in roll.get("beats", []):
		if String(b.name) == name:
			return b
	return {}


func _frame(roll: Dictionary, x: int, t: float) -> Dictionary:
	if not NA.has_fn(CV, "roll_frame"):
		return {}
	return NA.script(CV).call("roll_frame", _footprint(x, 3), _board_rect(), String(roll.roll_to), t)


func test_IR243_T1_cart_at_columns_1_2_leaves_left_with_turning_wheels_and_ends_gone() -> void:
	var m: Dictionary = _done(1)
	var roll: Dictionary = _roll(m.steps)
	assert_false(roll.is_empty(), "precondition: a roll-off step exists")
	if roll.is_empty():
		return
	assert_eq(String(roll.roll_to), "left")
	var names: Array[String] = []
	for b in roll.get("beats", []):
		names.append(String(b.name))
	assert_eq(names, BEATS, "four beats in order: settle, tip, roll, fade")
	if names != BEATS:
		return
	var r: Dictionary = _beat(roll, "roll")
	assert_true(NA.has_fn(CV, "roll_frame"), "missing API: CartView.roll_frame")
	if not NA.has_fn(CV, "roll_frame"):
		return
	var a: Dictionary = _frame(roll, 1, float(r.start))
	var b: Dictionary = _frame(roll, 1, float(r.start) + float(r.duration))
	assert_lt(float(b.center_x), float(a.center_x), "the cart's centre moves left (away from the centre) during the roll")
	assert_ne(snappedf(float(a.wheel_rotation), 0.001), snappedf(float(b.wheel_rotation), 0.001), "the wheels turn during the roll")
	assert_ne(float(_frame(roll, 1, float(r.start) + float(r.duration) * 0.5).wheel_rotation), 0.0, "the wheel rotation is not constant 0 during the roll")
	var tip: Dictionary = _beat(roll, "tip")
	var tipped: Dictionary = _frame(roll, 1, float(tip.start) + float(tip.duration))
	assert_ne(float(tipped.rotation), 0.0, "beat 2: the cart tips back")
	var end: Dictionary = _frame(roll, 1, float(roll.duration))
	assert_almost_eq(float(end.alpha), 0.0, 0.001, "at the end of the step the picture is gone")
	assert_false((end.rect as Rect2).intersects(_board_rect()) and float(end.alpha) > 0.0)


func test_IR243_T2_cart_at_columns_6_7_leaves_right() -> void:
	var m: Dictionary = _done(6)
	var roll: Dictionary = _roll(m.steps)
	assert_false(roll.is_empty())
	assert_true(NA.has_fn(CV, "roll_frame"), "missing API: CartView.roll_frame (API_CONTRACT 60.3)")
	if roll.is_empty() or not NA.has_fn(CV, "roll_frame"):
		return
	assert_eq(String(roll.roll_to), "right")
	var r: Dictionary = _beat(roll, "roll")
	assert_false(r.is_empty(), "a roll beat exists")
	if r.is_empty():
		return
	var a: Dictionary = _frame(roll, 6, float(r.start))
	var b: Dictionary = _frame(roll, 6, float(r.start) + float(r.duration))
	assert_gt(float(b.center_x), float(a.center_x), "the cart's centre moves right during the roll")


func test_IR243_T3_the_step_is_at_most_1_0_s_and_the_first_fall_starts_at_the_same_time_as_without_it() -> void:
	var m: Dictionary = _done(1)
	var roll: Dictionary = _roll(m.steps)
	assert_false(roll.is_empty())
	if roll.is_empty():
		return
	assert_lte(float(roll.duration), AnimationSteps.PACE_FACTOR + EPS, "the roll-off lasts at most 1.15 s (OQ-323 b, 1.0 s x PACE_FACTOR, IR-285)")
	assert_lte(float(CartView.ROLL_SECONDS), AnimationSteps.PACE_FACTOR + EPS)
	var kept: Array[Dictionary] = _without_cart_done(1)
	var with_t: Array[float] = AnimationSteps.start_times(m.steps)
	var without_t: Array[float] = AnimationSteps.start_times(kept)
	var f_with: int = -1
	var f_without: int = -1
	for i in range(m.steps.size()):
		if m.steps[i].type == "fall" and f_with < 0:
			f_with = i
	for i in range(kept.size()):
		if kept[i].type == "fall" and f_without < 0:
			f_without = i
	assert_gte(f_with, 0)
	if f_with >= 0 and f_without >= 0:
		assert_almost_eq(with_t[f_with], without_t[f_without], EPS, "the first fall starts at the same time as in a plan without the roll-off")


func test_IR243_T4_the_next_swap_is_accepted_while_the_roll_off_plays() -> void:
	var m: Dictionary = _done(1)
	var roll: Dictionary = _roll(m.steps)
	assert_false(roll.is_empty())
	if roll.is_empty():
		return
	assert_false(bool(roll.get("blocks", true)), "the roll-off never blocks")
	var kept: Array[Dictionary] = _without_cart_done(1)
	var ready_with: float = AnimationSteps.still_time(m.steps)
	var ready_without: float = AnimationSteps.still_time(kept)
	assert_lte(ready_with, ready_without + EPS, "the board is ready for the next swap at %.3f s, as without the roll-off (%.3f s): the queue does not wait for the cart" % [ready_with, ready_without])
	# CHANGED 29 Dec 2026 (IR-243 (iv)): the cart never blocks the gate more than 0.5 s; actual 0 s (input accepted from the roll's start).
	assert_true(NA.has_fn("res://src/presentation/animation_steps.gd", "cart_block"), "missing API: AnimationSteps.cart_block(steps) -> float (API_CONTRACT 70.7)")
	if NA.has_fn("res://src/presentation/animation_steps.gd", "cart_block"):
		var blk: float = float(NA.script("res://src/presentation/animation_steps.gd").call("cart_block", m.steps))
		assert_lte(blk, 0.5 + EPS, "the cart blocks the move gate 0.5 s at most")
		assert_almost_eq(blk, 0.0, EPS, "actual block is 0 s: a swap tapped 0.1 s after the roll starts is accepted")
	var starts: Array[float] = AnimationSteps.start_times(m.steps)
	var ri: int = m.steps.find(roll)
	assert_lte(ready_with, starts[ri] + 0.5 + EPS, "the move is free at most 0.5 s after the roll starts (a swap at 0.5 s is never refused for the cart's sake)")


func test_IR243_T5_alpha_is_above_0_while_any_part_of_the_cart_overlaps_the_board() -> void:
	var m: Dictionary = _done(1)
	var roll: Dictionary = _roll(m.steps)
	assert_false(roll.is_empty())
	assert_true(NA.has_fn(CV, "roll_frame"), "missing API: CartView.roll_frame (API_CONTRACT 60.3)")
	if roll.is_empty() or not NA.has_fn(CV, "roll_frame"):
		return
	var t: float = 0.0
	var steps_n: int = int(float(roll.duration) / 0.01)
	for k in range(steps_n + 1):
		t = float(k) * 0.01
		var f: Dictionary = _frame(roll, 1, t)
		if (f.rect as Rect2).intersects(_board_rect()):
			assert_gt(float(f.alpha), 0.0, "t=%.2f: part of the cart is on the board, so it is still drawn" % t)
	assert_almost_eq(float(_frame(roll, 1, float(roll.duration)).alpha), 0.0, 0.001, "gone at the end")


func test_IR243_T6_the_cart_cells_are_empty_in_the_model_and_the_events_are_the_logic_result() -> void:
	var logic: BoardModel = cart_board({"R": 3}, 1, 3)
	BB.put(logic, "R", [[0, 5], [1, 5], [2, 6]])
	var logic_events: Array[BoardEvent] = MatchResolver.swap(logic, Vector2i(2, 6), Vector2i(2, 5))
	var m: Dictionary = _done(1)
	assert_eq(m.events.size(), logic_events.size(), "building the plan changes no event")
	assert_eq(BoardSnapshot.piece_grid(m.board), BoardSnapshot.piece_grid(logic), "same board")
	assert_cart_gone_and_open(m.board, 1, 3)


## The plan of the same move built without the `cart_done` event (so without the roll-off), as test_cart_display_ir214 does.
func _without_cart_done(x: int) -> Array[Dictionary]:
	var m: Dictionary = _done(x)
	var events: Array[BoardEvent] = []
	for e in m.events:
		if e.type != "cart_done":
			events.append(e)
	var fresh: BoardModel = cart_board({"R": 3}, x, 3)
	return AnimationSteps.build(events, BoardSnapshot.piece_grid(fresh), fresh)
