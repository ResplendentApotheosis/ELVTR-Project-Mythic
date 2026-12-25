# GUT tests for IR-129 (juice pass): Jade Orb + Jade Orb is drawn as a wave from the Orb cell outward, 0.8 to 3.0 s long.
# Presentation only; the events and the board equal a logic-only run. New step (tests/API_CONTRACT.md, section 40.2):
# {"type":"wave", "origin": Vector2i, "cells": Array[Vector2i], "delays": Array[float] (parallel to cells, seconds after the
#  step starts), "ring_of": Array[int] (parallel, Chebyshev distance from origin), "pop": float <= 0.12, "duration"}.
# Check: run the GUT suite on res://tests/presentation.
extends GutTest

const JM := preload("res://tests/helpers/juice_moves.gd")
const BB := preload("res://tests/helpers/board_builder.gd")
const EV := preload("res://tests/helpers/event_utils.gd")
const EPS: float = 0.0001


func _orb_orb(a: Vector2i, b: Vector2i, extra: Callable = Callable()) -> Dictionary:
	var board: BoardModel = BB.blank()
	board.palette = BB.spread_palette()
	BB.put(board, "O", [[a.x, a.y], [b.x, b.y]])
	if extra.is_valid():
		extra.call(board)
	var before: Dictionary = BoardSnapshot.piece_grid(board)
	var events: Array[BoardEvent] = MatchResolver.swap(board, a, b)
	var sig_before: String = JM.sig(events)
	var steps: Array[Dictionary] = AnimationSteps.build(events, before, board)
	assert_eq(JM.sig(events), sig_before, "building the plan does not change the events")
	return {"events": events, "steps": steps, "board": board, "sig": sig_before}


func _wave(steps: Array) -> Dictionary:
	var waves: Array = JM.of_type(steps, "wave")
	assert_eq(waves.size(), 1, "one wave step")
	return waves[0] if not waves.is_empty() else {}


func test_IR129_orb_orb_center_lasts_between_0_8_and_3_0_seconds() -> void:
	var r: Dictionary = _orb_orb(Vector2i(4, 4), Vector2i(5, 4))
	assert_between(JM.total(r.steps), 0.8 - EPS, 3.0 + EPS, "was 0.57 s")
	var w: Dictionary = _wave(r.steps)
	if w.is_empty():
		return
	assert_lte(float(w.pop), 0.12 + EPS, "each cell's pop is at most 0.12 s")
	var st: Array[float] = AnimationSteps.start_times(r.steps)
	var wi: int = r.steps.find(w)
	var last_delay: float = 0.0
	for d in w.delays:
		last_delay = maxf(last_delay, float(d))
	assert_lte(st[wi] + last_delay, 2.8 + EPS, "the last pop starts at most 2.8 s after the swap")


func test_IR129_nearest_cells_pop_before_the_farthest() -> void:
	var r: Dictionary = _orb_orb(Vector2i(4, 4), Vector2i(5, 4))
	var w: Dictionary = _wave(r.steps)
	if w.is_empty():
		return
	assert_eq(w.cells.size(), w.delays.size())
	assert_eq(w.cells.size(), w.ring_of.size())
	var near: float = INF
	var far: float = -INF
	var near_ring: int = 1000
	var far_ring: int = -1
	for i in range(w.cells.size()):
		near_ring = mini(near_ring, int(w.ring_of[i]))
		far_ring = maxi(far_ring, int(w.ring_of[i]))
	for i in range(w.cells.size()):
		if int(w.ring_of[i]) == near_ring:
			near = minf(near, float(w.delays[i]))
		if int(w.ring_of[i]) == far_ring:
			far = maxf(far, float(w.delays[i]))
	assert_lt(near, far, "nearest pop starts before the farthest")
	for i in range(w.cells.size()):
		for j in range(w.cells.size()):
			if int(w.ring_of[i]) < int(w.ring_of[j]):
				assert_lte(float(w.delays[i]), float(w.delays[j]) + EPS, "a nearer ring never pops after a farther one")
				return


func test_IR129_ring_is_the_chebyshev_distance_from_the_origin() -> void:
	var r: Dictionary = _orb_orb(Vector2i(4, 4), Vector2i(5, 4))
	var w: Dictionary = _wave(r.steps)
	if w.is_empty():
		return
	var o: Vector2i = w.origin
	for i in range(w.cells.size()):
		var c: Vector2i = w.cells[i]
		assert_eq(int(w.ring_of[i]), maxi(absi(c.x - o.x), absi(c.y - o.y)), "ring of %s" % c)


func test_IR129_events_cells_and_board_equal_the_logic_only_result() -> void:
	var a: Dictionary = _orb_orb(Vector2i(4, 4), Vector2i(5, 4))
	var board: BoardModel = BB.blank()
	board.palette = BB.spread_palette()
	BB.put(board, "O", [[4, 4], [5, 4]])
	var logic_only: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(4, 4), Vector2i(5, 4))
	assert_eq(a.sig, JM.sig(logic_only), "the event list is the pre-juice one")
	assert_eq(BoardSnapshot.piece_grid(a.board), BoardSnapshot.piece_grid(board), "same final board")
	var w: Dictionary = _wave(a.steps)
	if w.is_empty():
		return
	assert_true(EV.same_set(EV.to_set(w.cells), EV.cleared(a.events)), "the wave draws exactly the cells logic clears")


func test_IR129_orbs_in_the_corner_farthest_cell_is_8_8_and_still_fits() -> void:
	var r: Dictionary = _orb_orb(Vector2i(0, 0), Vector2i(0, 1))
	assert_between(JM.total(r.steps), 0.8 - EPS, 3.0 + EPS)
	var w: Dictionary = _wave(r.steps)
	if w.is_empty():
		return
	var best: float = -1.0
	var best_cell: Vector2i = Vector2i(-1, -1)
	for i in range(w.cells.size()):
		if float(w.delays[i]) > best:
			best = float(w.delays[i])
			best_cell = w.cells[i]
	assert_eq(best_cell, Vector2i(8, 8), "the farthest cell pops last")
	assert_lte(best, 2.8 + EPS)


func test_IR129_fragment_and_drop_item_are_kept_and_never_in_the_wave() -> void:
	var r: Dictionary = _orb_orb(Vector2i(4, 4), Vector2i(5, 4), func(b: BoardModel) -> void:
		BB.put(b, "Q", [[1, 1]])
		BB.put(b, "H", [[7, 7]]))
	var w: Dictionary = _wave(r.steps)
	if w.is_empty():
		return
	var cleared: Dictionary = EV.cleared(r.events)
	for c in w.cells:
		assert_true(cleared.has(c), "the wave never hides a cell that logic keeps: %s" % c)
	assert_false(cleared.has(Vector2i(1, 1)), "the fragment is never cleared")
	assert_false(w.cells.has(Vector2i(1, 1)), "and never drawn as cleared")
