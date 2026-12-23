# GUT tests for IR-180 (owner round 9 item 5, 23 Dec 2026: "after a Rocket clears a row the cells stay empty about 1.2 s"; definition PROVISIONAL, OQ-263): a cell the logic clears is without a
# board picture for at most 0.25 s, counted from g(cell) (the later of its own removal and the removal of the cleared cell below it) to the first frame a piece stands in it or is falling into it.
# The test MEASURES the plan frame by frame with PictureTimeline.board_at (standing pictures) and moving_at (falling copies, id "piece:<cell>"), so it needs no new function.
# Cells that never fill again before the plan ends are exempt (blocked refill, OQ-263 / IR-180 (4)). Sampling slack: one frame (1/60 s). Presentation only: R3.check_events in every case.
# NEW API: none beyond a plan whose fall / refill steps start per cell (tests/API_CONTRACT.md section 48.5).
# Check: run res://tests/presentation/test_empty_cells_ir180.gd.
extends GutTest

const R3 := preload("res://tests/helpers/round3.gd")
const PA := preload("res://tests/helpers/picture_api.gd")
const JM := preload("res://tests/helpers/juice_moves.gd")
const BB := preload("res://tests/helpers/board_builder.gd")
const FRAME: float = 1.0 / 60.0
const LIMIT: float = 0.25


## Empty intervals of every cell that held a picture and lost it: [{"cell", "r" (first empty frame), "f" (first frame a piece stands or falls in), "g"}].
func _windows(steps: Array, before: Dictionary) -> Array[Dictionary]:
	var end: float = PA.plan_end(steps)
	var open: Dictionary = {}   # cell -> r
	var prev_has: Dictionary = {}
	var out: Array[Dictionary] = []
	var t: float = 0.0
	while t <= end + FRAME:
		var board: Dictionary = PA.board_at(steps, t, before)
		var incoming: Dictionary = {}
		for m in PA.moving_at(steps, t, before):
			var id: String = String(m.get("id", ""))
			if id.begins_with("piece:"):
				incoming[id.substr(6)] = true
		var cells: Dictionary = {}
		for c in board:
			cells[c] = true
		for c in prev_has:
			cells[c] = true
		for c in cells:
			var has: bool = board.has(c) or incoming.has(str(c))
			var was: bool = prev_has.get(c, false)
			if was and not has:
				open[c] = t
			elif has and open.has(c):
				out.append({"cell": c, "r": open[c], "f": t})
				open.erase(c)
			prev_has[c] = has
		t += FRAME
	for w in out:
		var g: float = float(w.r)
		var below: Vector2i = (w.cell as Vector2i) + Vector2i(0, 1)
		for o in out:
			if o.cell == below and float(o.r) > float(w.r) and float(o.r) < float(w.f):
				g = maxf(g, float(o.r))
		w["g"] = g
	return out


func _assert_all_under(label: String, r: Dictionary) -> Array[Dictionary]:
	var ws: Array[Dictionary] = _windows(r.steps, r.before)
	assert_gt(ws.size(), 0, "%s: the move clears cells and refills them" % label)
	var worst: float = 0.0
	var worst_cell: Vector2i = Vector2i(-1, -1)
	for w in ws:
		var e: float = float(w.f) - float(w.g)
		if e > worst:
			worst = e
			worst_cell = w.cell
	assert_lte(worst, LIMIT + FRAME + 0.0001, "%s: the longest empty time is %.3f s at %s (limit 0.25 s)" % [label, worst, worst_cell])
	return ws


func test_IR180_T1_a_row_rocket_empties_no_cell_for_more_than_a_quarter_second_and_columns_fall_as_the_beam_passes() -> void:
	var r: Dictionary = R3.check_events(self, R3.builder({"R-": [[0, 4]]}), R3.tap_move(Vector2i(0, 4)), "row Rocket at the left end")
	var ws: Array[Dictionary] = _assert_all_under("row Rocket", r)
	var by_cell: Dictionary = {}
	for w in ws:
		if not by_cell.has(w.cell):
			by_cell[w.cell] = w
	var fire: int = R3.idx(r.steps, "fire", "rocket_fire")[0]
	var s0: float = R3.starts(r.steps)[fire]
	var travel: float = float(r.steps[fire].get("travel", 0.35))
	for j in range(9):
		if by_cell.has(Vector2i(j, 4)):
			assert_almost_eq(float(by_cell[Vector2i(j, 4)].r), s0 + float(j) * travel / 9.0 + 0.12, 0.03, "column %d: the piece is removed as the beam passes (contact + the 0.12 s pop), not after the whole beam" % j)
	if by_cell.has(Vector2i(1, 4)) and by_cell.has(Vector2i(8, 4)):
		assert_lt(float(by_cell[Vector2i(1, 4)].f), float(by_cell[Vector2i(8, 4)].r) - 0.15, "column 1's refill starts well before the beam has even removed column 8's piece")
	else:
		fail_test("windows missing for (1,4) / (8,4)")


func test_IR180_T2_a_column_rocket_starts_refilling_before_its_last_cell_is_removed() -> void:
	var r: Dictionary = R3.check_events(self, R3.builder({"Y|": [[4, 0]]}), R3.tap_move(Vector2i(4, 0)), "column Rocket")
	var ws: Array[Dictionary] = _assert_all_under("column Rocket", r)
	var first_fill: float = INF
	var last_removed: float = 0.0
	for w in ws:
		first_fill = minf(first_fill, float(w.f))
		last_removed = maxf(last_removed, float(w.r))
	assert_lt(first_fill, last_removed, "the first refill starts before the last cell of the column is removed")
	var first_removed: float = INF
	for w in ws:
		if (w.cell as Vector2i).x == 4:
			first_removed = minf(first_removed, float(w.r))
	assert_gt(last_removed - first_removed, 0.1, "the column clears from the beam side as the front passes, not all in one frame")


func test_IR180_T3_a_firecracker_3x3_columns_do_not_wait_for_each_other() -> void:
	var r: Dictionary = R3.check_events(self, R3.builder({"RF": [[4, 4]]}), R3.tap_move(Vector2i(4, 4)), "Firecracker")
	_assert_all_under("Firecracker", r)


func test_IR180_T4_a_crane_landing_and_two_flying_cranes_do_not_make_the_first_target_wait() -> void:
	var one: Dictionary = R3.check_events(self, R3.builder({"RC": [[4, 4]]}), R3.tap_move(Vector2i(4, 4)), "Crane tap")
	_assert_all_under("Crane tap", one)
	var two: Dictionary = R3.check_events(self, R3.builder({"RC": [[4, 4], [5, 4]]}), R3.swap_move(Vector2i(4, 4), Vector2i(5, 4)), "Crane + Crane")
	_assert_all_under("Crane + Crane", two)


func test_IR180_T5_a_jade_orb_tap_with_seven_targets_each_cell_counts_from_its_own_ball() -> void:
	var cells: Array = [[0, 0], [2, 1], [7, 1], [1, 3], [7, 5], [0, 7], [5, 8]]
	var r: Dictionary = R3.check_events(self, R3.builder({"O": [[4, 4]], "R": cells}), R3.tap_move(Vector2i(4, 4)), "Orb tap")
	_assert_all_under("Orb tap", r)


func test_IR180_T6_orb_plus_orb_every_cell_counts_from_its_own_gravity_ready_time_and_the_wave_stays_0_8_to_3_s() -> void:
	var r: Dictionary = JM.run("orb_orb")
	var ws: Array[Dictionary] = _windows(r.steps, r.before)
	var worst: float = 0.0
	for w in ws:
		worst = maxf(worst, float(w.f) - float(w.g))
	assert_lte(worst, LIMIT + FRAME + 0.0001, "Orb + Orb: longest empty time %.3f s (limit 0.25 s)" % worst)
	var waves: Array = JM.of_type(r.steps, "wave")
	assert_eq(waves.size(), 1, "one wave")
	if waves.size() == 1:
		assert_between(float(waves[0].duration), 0.8, 3.0, "the wave length is unchanged")
	JM.assert_events_unchanged(self, "orb_orb")


func test_IR180_T7_a_cell_that_is_never_refilled_inside_the_plan_is_not_measured() -> void:
	# a unit check of the measurement itself: a plan with a cleared cell and nothing falling into it gives no window for that cell
	var steps: Array = [{"type": "clear", "cells": [Vector2i(0, 0)], "lifted": [], "duration": 0.12}, {"type": "wait", "duration": 1.0}]
	var before: Dictionary = {Vector2i(0, 0): {"kind": "plain", "color": "R", "item": ""}}
	var ws: Array[Dictionary] = _windows(steps, before)
	assert_eq(ws.size(), 0, "no filled-again window: exempt")
