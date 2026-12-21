# GUT tests for IR-121 (a lit lantern shrine or paper-screen lantern glows, sparkles and fades for about 0.6 s, never blocks).
# NEW API (tests/API_CONTRACT.md section 39.1): AnimationSteps.build turns `shrine_lit` and `lantern_lit` into ONE step
#   {"type": "light_up", "id": "OB05"|"OB08", "cell": Vector2i, "cells": Array[Vector2i] (the whole footprint),
#    "duration": 0.55..0.65, "glow": f, "sparkles": f, "fade": f (glow + sparkles + fade == duration), "sparkle_count": 3..8, "blocks": false}
# and the `shrine_lit` / `lantern_lit` events carry `cells` = the lantern's footprint. "blocks": false = the next step does not wait for it.
# Check: run the GUT suite on res://tests/presentation.
extends GutTest

const BB := preload("res://tests/helpers/board_builder.gd")
const EPS: float = 0.0001


func _ev(type: String, cells: Array, cell: Vector2i) -> BoardEvent:
	var e: BoardEvent = BoardEvent.new(type)
	for c in cells:
		e.cells.append(c)
	e.cell = cell
	return e


func _build(events: Array[BoardEvent], board: BoardModel = null) -> Array[Dictionary]:
	var b: BoardModel = board if board != null else BB.blank(4, 4)
	return AnimationSteps.build(events, BoardSnapshot.piece_grid(b), b)


func _of_type(steps: Array[Dictionary], type: String) -> Array:
	var out: Array = []
	for s in steps:
		if s.type == type:
			out.append(s)
	return out


func _index_of(steps: Array[Dictionary], type: String) -> int:
	for i in range(steps.size()):
		if steps[i].type == type:
			return i
	return -1


func _check_effect(s: Dictionary) -> void:
	assert_between(float(s.duration), 0.55, 0.65 + EPS, "about 0.6 s in total")
	assert_almost_eq(float(s.glow) + float(s.sparkles) + float(s.fade), float(s.duration), 0.01, "glow, sparkles, fade fill the time")
	assert_gt(float(s.glow), 0.0)
	assert_gt(float(s.sparkles), 0.0)
	assert_gt(float(s.fade), 0.0)
	assert_between(int(s.sparkle_count), 3, 8, "3 to 8 sparkles")
	assert_false(bool(s.blocks), "never blocks the next step")


func test_IR121_one_cell_shrine_gets_one_light_up_with_the_three_phases() -> void:
	var steps: Array[Dictionary] = _build([_ev("shrine_lit", [Vector2i(1, 1)], Vector2i(1, 1))] as Array[BoardEvent])
	var ups: Array = _of_type(steps, "light_up")
	assert_eq(ups.size(), 1)
	if ups.size() != 1:
		return
	_check_effect(ups[0])
	assert_eq(ups[0].cell, Vector2i(1, 1))
	assert_eq(String(ups[0].id), "OB05")
	assert_eq((ups[0].cells as Array).size(), 1)


func test_IR121_the_fall_after_the_light_up_starts_at_the_same_time_as_without_the_effect() -> void:
	var with_fx: Array[Dictionary] = _build([_ev("shrine_lit", [Vector2i(1, 1)], Vector2i(1, 1)), BoardEvent.new("fall")] as Array[BoardEvent])
	var old_style: BoardEvent = _ev("obstacle_cleared", [], Vector2i(1, 1))
	old_style.data = {"id": "OB05"}
	var without: Array[Dictionary] = _build([old_style, BoardEvent.new("fall")] as Array[BoardEvent])
	var t_with: Array[float] = AnimationSteps.start_times(with_fx)
	var t_without: Array[float] = AnimationSteps.start_times(without)
	var fall_with: int = _index_of(with_fx, "fall")
	var fall_without: int = _index_of(without, "fall")
	assert_gte(fall_with, 0, "a fall step exists")
	if fall_with < 0 or fall_without < 0:
		return
	assert_almost_eq(t_with[fall_with], t_without[fall_without], EPS, "the fall waits for nothing the effect adds")
	var up: int = _index_of(with_fx, "light_up")
	assert_lt(t_with[fall_with], t_with[up] + 0.55, "it starts while the effect is still playing (they overlap)")


func test_IR121_a_2x2_shrine_lit_by_a_special_makes_one_effect_over_its_four_cells() -> void:
	var board: BoardModel = BB.blank()
	board.palette = BB.spread_palette()
	BB.add_shrine(board, 3, 3, {"R": 2, "B": 2}, 2, 2, 1)
	BB.put(board, "Y-", [[0, 3]])
	var before: Dictionary = BoardSnapshot.piece_grid(board)
	var events: Array[BoardEvent] = MatchResolver.tap(board, Vector2i(0, 3))
	var lit: Array = []
	for e in events:
		if e.type == "shrine_lit":
			lit.append(e)
	assert_eq(lit.size(), 1, "precondition: lit once")
	if lit.size() != 1:
		return
	assert_eq((lit[0].cells as Array).size(), 4, "the event carries the whole footprint")
	var ups: Array = _of_type(AnimationSteps.build(events, before, board), "light_up")
	assert_eq(ups.size(), 1, "one effect, not four")
	if ups.size() == 1:
		assert_eq((ups[0].cells as Array).size(), 4)
		_check_effect(ups[0])


func test_IR121_one_cell_shrine_fed_its_last_need_by_a_match_plays_the_effect() -> void:
	var board: BoardModel = BB.blank()
	board.palette = BB.spread_palette()
	BB.add_shrine(board, 4, 4, {"R": 1}, 1, 1, 4)
	BB.put(board, "R", [[3, 5], [3, 6], [2, 4]])
	var before: Dictionary = BoardSnapshot.piece_grid(board)
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(2, 4), Vector2i(3, 4))
	var steps: Array[Dictionary] = AnimationSteps.build(events, before, board)
	var ups: Array = _of_type(steps, "light_up")
	assert_eq(ups.size(), 1, "the shrine is lit by the last need")
	if ups.size() == 1:
		assert_eq(ups[0].cell, Vector2i(4, 4))
		_check_effect(ups[0])


func test_IR121_paper_screen_lantern_lit_by_a_match_of_its_colour_plays_the_same_effect() -> void:
	var board: BoardModel = BB.blank()
	board.palette = BB.spread_palette()
	BB.add_lantern(board, 4, 4, 0, "R")
	BB.put(board, "R", [[3, 5], [3, 6], [2, 4]])
	var before: Dictionary = BoardSnapshot.piece_grid(board)
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(2, 4), Vector2i(3, 4))
	var lit: int = 0
	for e in events:
		if e.type == "lantern_lit":
			lit += 1
	assert_eq(lit, 1, "precondition: IR-74, the open lantern is lit by a match of its colour")
	var ups: Array = _of_type(AnimationSteps.build(events, before, board), "light_up")
	assert_eq(ups.size(), 1)
	if ups.size() == 1:
		assert_eq(ups[0].cell, Vector2i(4, 4))
		assert_eq(String(ups[0].id), "OB08")
		_check_effect(ups[0])


func test_IR121_a_hit_that_does_not_light_makes_no_light_up() -> void:
	var h: BoardEvent = _ev("hit", [], Vector2i(2, 2))
	h.data = {"layer": "content", "id": "OB05", "hp": 3}
	var steps: Array[Dictionary] = _build([h] as Array[BoardEvent])
	assert_eq(_of_type(steps, "light_up").size(), 0, "hit, not lit: no effect")
	var h2: BoardEvent = _ev("hit", [], Vector2i(2, 2))
	h2.data = {"layer": "content", "id": "OB08", "hp": 0}
	assert_eq(_of_type(_build([h2] as Array[BoardEvent]), "light_up").size(), 0, "a screen opening is not a light-up")


func test_IR121_the_model_result_does_not_depend_on_the_effect() -> void:
	# The effect is built from the events afterwards: building steps changes neither the board nor the events.
	var board: BoardModel = BB.blank()
	board.palette = BB.spread_palette()
	BB.add_shrine(board, 4, 4, {"R": 1}, 1, 1, 4)
	BB.put(board, "R", [[3, 5], [3, 6], [2, 4]])
	var before: Dictionary = BoardSnapshot.piece_grid(board)
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(2, 4), Vector2i(3, 4))
	var grid: Dictionary = BoardSnapshot.piece_grid(board)
	var state: int = board.rng.state
	var n: int = events.size()
	AnimationSteps.build(events, before, board)
	assert_eq(BoardSnapshot.piece_grid(board), grid)
	assert_eq(board.rng.state, state, "no draw from the seeded stream")
	assert_eq(events.size(), n)
	assert_null(board.get_content(4, 4), "the model removed the lantern at the same moment as before")
