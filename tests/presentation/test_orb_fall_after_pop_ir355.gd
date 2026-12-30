# GUT tests for IR-355 (30 Dec 2026, producer's slow-move scan, cause 3): in every Jade Orb move (tap, Orb + Rocket, Orb + Firecracker, Orb + Crane, set-off Orb) no piece falls or slides into a target cell before that
# cell's own pop starts, each such fall starts within 1/60 s after it (when nothing else holds it, IR-337), a piece that has landed in a target cell is not popped away, and a converted special that waits to fire keeps its slot
# filled until its own fire pops it. Orb + Orb keeps IR-332 and IR-349 (not tested here). Plan level; the start checks use tests/helpers/fall_records.gd (IR-337 records). A "target" = a cell of the clear step that follows an orb_fire step.
# Cases: scripted Orb tap (7 targets), scripted Orb + Rocket (IR-25 six-Rocket board, row 8 holds a target), and every Orb plan among the frozen slow moves (L9 seed 7 move 7 pops 0.71 to 0.85 s but falls start at 0.42 s today).
# Tests 1 to 4 FAIL today. Check: run this file with -gselect=test_orb_fall_after_pop_ir355.
extends GutTest

const PB := preload("res://tests/helpers/picture_bare.gd")
const FR := preload("res://tests/helpers/fall_records.gd")
const R3 := preload("res://tests/helpers/round3.gd")
const OR := preload("res://tests/helpers/orb_rocket.gd")
const P := preload("res://tests/helpers/p2p4.gd")
const FRAME: float = 1.0 / 60.0
const EPS: float = 0.0005


## [{"label", "steps", "before", "board"}]: the scripted Orb moves and the Orb plans of the frozen slow moves (no Orb + Orb).
func _plans() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var tap: Dictionary = R3.play(R3.builder({"O": [[4, 4]], "R": [[0, 8], [2, 7], [6, 5], [7, 5], [1, 2], [5, 2], [8, 8]]}), R3.tap_move(Vector2i(4, 4)))
	tap["label"] = "scripted Orb tap, 7 targets"
	out.append(tap)
	var b: Callable = func() -> BoardModel: return OR.board_with_r(OR.SIX_CELLS, OR.COL)
	var rk: Dictionary = R3.play(b, R3.swap_move(Vector2i(4, 5), Vector2i(4, 4)))
	rk["label"] = "scripted Orb + Rocket, six targets (row 8 holds (0,8))"
	out.append(rk)
	var seen: Dictionary = {}
	for e in PB.frozen():
		var m: Dictionary = PB.move_of(int(e.level), int(e.seed), int(e.move))
		if m.is_empty() or seen.has(PB.tag(m)):
			continue
		seen[PB.tag(m)] = true
		if R3.idx(m.steps, "fire", "orb_fire").is_empty() or not R3.idx(m.steps, "wave").is_empty():
			continue
		out.append({"label": PB.tag(m), "steps": m.steps, "before": m.before, "board": m.after_board})
	return out


## [{"clear": index, "fire": index, "cells": Array, "pops": {cell: pop start}}] for each orb_fire.
func _targets(steps: Array) -> Array[Dictionary]:
	var st: Array[float] = R3.starts(steps)
	var out: Array[Dictionary] = []
	for fi in R3.idx(steps, "fire", "orb_fire"):
		for ci in R3.idx(steps, "clear"):
			if ci > fi and absf(st[ci] - st[fi]) <= 0.02:
				var pops: Dictionary = {}
				var delays: Array = steps[ci].get("delays", [])
				for k in range(steps[ci].cells.size()):
					pops[steps[ci].cells[k]] = st[ci] + (float(delays[k]) if k < delays.size() else 0.0)
				out.append({"clear": ci, "fire": fi, "cells": steps[ci].cells, "pops": pops})
				break
	return out


func test_IR355_1_no_fall_into_a_target_cell_starts_before_that_cells_own_pop() -> void:
	var bad: Array[String] = []
	var n: int = 0
	var plans: Array[Dictionary] = _plans()
	for pl in plans:
		var recs: Array[Dictionary] = FR.records(pl.steps)
		for tg in _targets(pl.steps):
			n += tg.cells.size()
			for r in recs:
				if tg.pops.has(r.to) and int(r.step) > int(tg.clear) and float(r.start) < float(tg.pops[r.to]) - EPS:
					bad.append("%s: fall %s>%s starts %.3f, the cell's pop starts %.3f" % [pl.label, r.from, r.to, r.start, tg.pops[r.to]])
	print("IR355 plans %d, target cells %d, early falls %d" % [plans.size(), n, bad.size()])
	assert_gt(n, 6, "the Orb plans have targets")
	assert_eq(bad.size(), 0, "%d falls start before their target cell pops: %s" % [bad.size(), "; ".join(bad.slice(0, 6))])


func test_IR355_1b_each_fall_into_a_target_cell_starts_within_one_frame_after_it_may() -> void:
	var bad: Array[String] = []
	for pl in _plans():
		var recs: Array[Dictionary] = FR.records(pl.steps)
		var tgs: Array[Dictionary] = _targets(pl.steps)
		for res in FR.start_violations(pl.steps, pl.before, recs).info:
			var r: Dictionary = res.r
			for tg in tgs:
				if tg.pops.has(r.to) and int(r.step) > int(tg.clear) and not bool(r.refill):
					if float(res.target_free) == INF or float(r.start) - float(res.required) < -EPS or float(res.delta) > FRAME + EPS:
						bad.append("%s: fall %s>%s start %.3f, may start %.3f (delta %.3f)" % [pl.label, r.from, r.to, r.start, res.required, res.delta])
	assert_eq(bad.size(), 0, "%d falls into target cells not within 1/60 s after their pop: %s" % [bad.size(), "; ".join(bad.slice(0, 6))])


func test_IR355_2_a_piece_that_landed_in_a_target_cell_is_not_popped_away() -> void:
	var bad: Array[String] = []
	for pl in _plans():
		var recs: Array[Dictionary] = FR.records(pl.steps)
		for tg in _targets(pl.steps):
			for r in recs:
				if tg.pops.has(r.to) and int(r.step) > int(tg.clear) and float(r.end) <= float(tg.pops[r.to]) + EPS:
					bad.append("%s: a piece lands in %s at %.3f, before the cell pops at %.3f" % [pl.label, r.to, r.end, tg.pops[r.to]])
	assert_eq(bad.size(), 0, "%d pieces land in a cell that is popped afterwards by the Orb clear: %s" % [bad.size(), "; ".join(bad.slice(0, 6))])


func test_IR355_3_a_converted_special_that_waits_to_fire_keeps_its_slot_filled() -> void:
	var rk: Dictionary = R3.play(func() -> BoardModel: return OR.board_with_r(OR.SIX_CELLS, OR.COL), R3.swap_move(Vector2i(4, 5), Vector2i(4, 4)))
	var steps: Array = rk.steps
	var st: Array[float] = R3.starts(steps)
	var conv: Array[int] = R3.idx(steps, "convert")
	assert_false(conv.is_empty(), "Orb + Rocket has a convert step")
	if conv.is_empty():
		return
	var recs: Array[Dictionary] = FR.records(steps)
	var bad: Array[String] = []
	var wait_bare: Array[String] = []
	for cell in steps[conv[0]].cells:
		var pops: Array[float] = P.pop_starts(steps, cell)
		var pop: float = INF
		for p in pops:
			if p >= st[conv[0]] - EPS:
				pop = minf(pop, p)
		if pop == INF:
			continue
		for r in recs:
			if r.to == cell and int(r.step) > conv[0] and float(r.start) < pop - EPS:
				bad.append("%s: a piece starts to fall in at %.3f, the converted special pops at %.3f" % [str(cell), r.start, pop])
		# the slot is filled (a picture covers it) at every frame from the end of the conversion up to its pop
		var tm: float = st[conv[0]] + float(steps[conv[0]].duration)
		while tm < pop - 0.02:
			# CHANGED 30 Dec 2026 (IR-367 (2d), IR-355 (3)): the waiting converted special "fills its slot" with a picture that counts as DRAWN: a live picture or its held slot picture (alpha 0.50 or more).
			var covered: bool = (PB.drawn_at(steps, tm, rk.before).all as Dictionary).has(cell)
			if not covered:
				wait_bare.append("%s bare at %.2f (pop %.2f)" % [str(cell), tm, pop])
				break
			tm += 0.02
	assert_eq(bad.size(), 0, "falls into converted slots before their pop: %s" % "; ".join(bad.slice(0, 6)))
	assert_eq(wait_bare.size(), 0, "a waiting converted special's slot shows no picture: %s" % "; ".join(wait_bare.slice(0, 6)))


func test_IR355_4_row_8_targets_are_each_bare_under_0_50_s_in_the_orb_rocket_case() -> void:
	var rk: Dictionary = R3.play(func() -> BoardModel: return OR.board_with_r(OR.SIX_CELLS, OR.COL), R3.swap_move(Vector2i(4, 5), Vector2i(4, 4)))
	var r: Dictionary = PB.measure(rk.steps, rk.before, BoardSnapshot.piece_grid(rk.board))
	var worst8: float = 0.0
	for c in (r.by_cell as Dictionary):
		if (c as Vector2i).y == 8:
			worst8 = maxf(worst8, float(r.by_cell[c]))
	print("IR355 Orb + Rocket scripted: longest bare %.2f s at %s; longest on row 8 %.2f s" % [r.worst, str(r.cell), worst8])
	assert_lt(float(r.worst), PB.LIMIT, "every target is bare under 0.50 s from its own pop: longest %.2f s at %s" % [r.worst, str(r.cell)])


func test_IR355_5_events_and_final_board_equal_the_logic_only_result() -> void:
	var b: Callable = func() -> BoardModel: return OR.board_with_r(OR.SIX_CELLS, OR.COL)
	R3.check_events(self, b, R3.swap_move(Vector2i(4, 5), Vector2i(4, 4)), "IR355 Orb + Rocket")
	R3.check_events(self, R3.builder({"O": [[4, 4]], "R": [[0, 8], [2, 7], [6, 5], [7, 5], [1, 2], [5, 2], [8, 8]]}), R3.tap_move(Vector2i(4, 4)), "IR355 Orb tap")
