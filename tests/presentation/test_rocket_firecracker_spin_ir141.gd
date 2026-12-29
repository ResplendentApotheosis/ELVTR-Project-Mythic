# GUT tests for IR-141 (playtest round 3 note D, numbers of round 4): Rocket + Firecracker spins at the swap's target cell for 0.4 s (one full turn,
# speeding up), then up to six lines (3 rows y-1..y+1 and 3 columns x-1..x+1) start TOGETHER and run from the centre to the board edges in 0.35 s;
# a cell pops when its line's front reaches it. Presentation only: events unchanged.
# Plan fields (tests/API_CONTRACT.md section 42.3): a step {"type": "spin", "cell": Vector2i, "duration": 0.4, "turns": 1, "beams": Array[Dictionary]}
# placed right after the "combo" fire step; each beam is
#   {"direction": "row"|"column", "index": int (the row y or column x), "start": float (s after the spin step starts; the same for all, = the spin's duration),
#    "duration": 0.35, "origin": Vector2 (the line's point at the centre), "ends": Array[Vector2] (the two edge points, cell units, -0.5 and 8.5 on a 9 board)}
#   the combo's "clear" step holds "delays": Array[float] parallel to "cells" = seconds after that step starts when the cell pops
#   AnimationSteps.beam_count(spin_step: Dictionary) -> int
#   AnimationSteps.spin_angle(share: float) -> float             degrees turned at that share of the spin: 0 at 0, 360 at 1, ease-in (angle(0.5) < 180)
#   AnimationSteps.without_spin(steps: Array[Dictionary]) -> Array[Dictionary]   the plan with spin steps removed
# Check: run the GUT suite on res://tests/presentation.
extends GutTest

const R3 := preload("res://tests/helpers/round3.gd")
const JM := preload("res://tests/helpers/juice_moves.gd")
const NA := preload("res://tests/helpers/new_api.gd")
const EPS: float = 0.0005


func _tokens(rocket: Vector2i, cracker: Vector2i) -> Dictionary:
	return {"R-": [[rocket.x, rocket.y]], "RF": [[cracker.x, cracker.y]]}


func _run(rocket: Vector2i, cracker: Vector2i, label: String) -> Dictionary:
	return R3.check_events(self, R3.builder(_tokens(rocket, cracker)), R3.swap_move(rocket, cracker), label)


func _spin(r: Dictionary) -> Dictionary:
	var spins: Array[int] = R3.idx(r.steps, "spin")
	assert_eq(spins.size(), 1, "one spin step")
	return r.steps[spins[0]] if not spins.is_empty() else {}


func _count(spin: Dictionary) -> int:
	var v: Variant = NA.call_static(self, R3.AS_PATH, "beam_count", [spin])
	return int(v) if v != null else -1


## Absolute time the combo's clear step makes `cell` pop; -1 when no clear step names it with a delay.
func _pop_time(r: Dictionary, cell: Vector2i) -> float:
	var st: Array[float] = R3.starts(r.steps)
	for i in R3.idx(r.steps, "clear"):
		var cells: Array = r.steps[i].get("cells", [])
		var delays: Array = r.steps[i].get("delays", [])
		var k: int = cells.find(cell)
		if k >= 0 and delays.size() == cells.size():
			return st[i] + float(delays[k])
	return -1.0


func test_IR141_centre_of_the_board_spins_0_4_s_then_six_beams_start_together() -> void:
	var r: Dictionary = _run(Vector2i(3, 4), Vector2i(4, 4), "rocket + firecracker at (4,4)")
	var spin: Dictionary = _spin(r)
	if spin.is_empty():
		return
	assert_eq(spin.cell, Vector2i(4, 4), "the spin is on the swap's target cell")
	assert_almost_eq(float(spin.duration), 0.4, EPS, "the spin lasts 0.4 s")
	assert_eq(int(spin.get("turns", 0)), 1, "one full turn")
	assert_eq(_count(spin), 6, "3 rows and 3 columns")
	var beams: Array = spin.get("beams", [])
	assert_eq(beams.size(), 6)
	var rows: Array = []
	var cols: Array = []
	for b in beams:
		if b.direction == "row":
			rows.append(int(b.index))
		else:
			cols.append(int(b.index))
		assert_almost_eq(float(b.start), float(spin.duration), 0.002, "all six lines start together as the spin ends")
		assert_almost_eq(float(b.duration), AnimationSteps.BEAM_TIME, EPS, "each line takes 0.35 s to the edge")
		var ends: Array = b.get("ends", [])
		assert_eq(ends.size(), 2, "each beam runs to both edges")
		if ends.size() == 2:
			var lo: Vector2 = Vector2(-0.5, b.index) if b.direction == "row" else Vector2(b.index, -0.5)
			var hi: Vector2 = Vector2(8.5, b.index) if b.direction == "row" else Vector2(b.index, 8.5)
			assert_true((ends[0] == lo and ends[1] == hi) or (ends[0] == hi and ends[1] == lo), "edge to edge: %s" % [ends])
		assert_eq(b.get("origin"), Vector2(4, b.index) if b.direction == "row" else Vector2(b.index, 4), "from the centre")
	rows.sort()
	cols.sort()
	assert_eq(rows, [3, 4, 5])
	assert_eq(cols, [3, 4, 5])
	assert_eq(R3.cleared(r.events).size(), 45, "the logic clears the 45 cells of IR-23")
	assert_lte(JM.total(r.steps), 3.0 + EPS)


func test_IR141_the_spin_turns_one_full_turn_and_speeds_up() -> void:
	if not R3.need(self, "spin_angle"):
		return
	var f: Callable = func(share: float) -> float: return float(NA.script(R3.AS_PATH).call("spin_angle", share))
	assert_almost_eq(f.call(0.0), 0.0, 0.01)
	assert_almost_eq(f.call(1.0), 360.0, 0.01, "one full turn of 360 degrees")
	assert_lt(f.call(0.5), 180.0, "ease-in: less than half the angle in the first half of the time")
	var prev: float = -1.0
	var rising: bool = true
	for i in range(101):
		var a: float = f.call(float(i) / 100.0)
		if a < prev - 0.0001:
			rising = false
		prev = a
	assert_true(rising, "the angle never goes backwards")


func test_IR141_a_cell_pops_when_its_line_front_reaches_it() -> void:
	var r: Dictionary = _run(Vector2i(3, 4), Vector2i(4, 4), "pop times")
	var spin: Dictionary = _spin(r)
	if spin.is_empty():
		return
	var st: Array[float] = R3.starts(r.steps)
	var spin_at: float = st[R3.idx(r.steps, "spin")[0]]
	var beams_start: float = spin_at + float(spin.duration)
	assert_almost_eq(_pop_time(r, Vector2i(4, 4)), beams_start, 0.01, "the centre cell pops at once, as the lines start")
	assert_almost_eq(_pop_time(r, Vector2i(6, 4)), beams_start + AnimationSteps.BEAM_TIME * 2.0 / 4.0, 0.01, "2 cells out on a 4-cell side: 0.35 s x 2/4 after the lines start")
	assert_almost_eq(_pop_time(r, Vector2i(2, 4)), beams_start + AnimationSteps.BEAM_TIME * 2.0 / 4.0, 0.01, "the same on the other side (the same time both ways)")
	assert_almost_eq(_pop_time(r, Vector2i(4, 7)), beams_start + AnimationSteps.BEAM_TIME * 3.0 / 4.0, 0.01, "3 cells down the column: 0.35 s x 3/4")
	assert_almost_eq(_pop_time(r, Vector2i(8, 4)), beams_start + AnimationSteps.BEAM_TIME, 0.01, "the edge cell pops as the front reaches the edge")
	for c in R3.cleared(r.events):
		var t: float = _pop_time(r, c)
		assert_gte(t, beams_start - 0.002, "no cell pops before the lines start: %s" % c)
		assert_lte(t, beams_start + AnimationSteps.BEAM_TIME + 0.01, "no cell pops after the front has reached the edge: %s" % c)


func test_IR141_the_spin_comes_before_the_beams_and_the_clear() -> void:
	var r: Dictionary = R3.play(R3.builder(_tokens(Vector2i(3, 4), Vector2i(4, 4))), R3.swap_move(Vector2i(3, 4), Vector2i(4, 4)))
	var spins: Array[int] = R3.idx(r.steps, "spin")
	var clears: Array[int] = R3.idx(r.steps, "clear")
	assert_eq(spins.size(), 1)
	assert_false(clears.is_empty())
	if spins.is_empty() or clears.is_empty():
		return
	var st: Array[float] = R3.starts(r.steps)
	var spin: Dictionary = r.steps[spins[0]]
	assert_gte(st[clears[0]], st[spins[0]] - EPS, "the clear never comes before the spin")
	assert_gte(_pop_time(r, Vector2i(4, 4)), st[spins[0]] + float(spin.duration) - 0.002, "and nothing pops before the spin has ended")


func test_IR141_centre_in_the_top_row_has_five_beams() -> void:
	var r: Dictionary = _run(Vector2i(3, 0), Vector2i(4, 0), "centre (4,0)")
	var spin: Dictionary = _spin(r)
	if spin.is_empty():
		return
	assert_eq(_count(spin), 5, "rows 0 and 1 plus columns 3, 4, 5")
	var rows: Array = []
	for b in spin.get("beams", []):
		if b.direction == "row":
			rows.append(int(b.index))
	rows.sort()
	assert_eq(rows, [0, 1])
	assert_eq(R3.cleared(r.events).size(), 18 + 27 - 6, "cleared cells equal IR-23 cut at the edge")


func test_IR141_centre_in_the_corner_has_four_beams() -> void:
	var r: Dictionary = _run(Vector2i(1, 0), Vector2i(0, 0), "centre (0,0)")
	var spin: Dictionary = _spin(r)
	if spin.is_empty():
		return
	assert_eq(_count(spin), 4, "rows 0 and 1, columns 0 and 1")
	assert_eq(R3.cleared(r.events).size(), 18 + 18 - 4)


func test_IR141_centre_in_the_last_row_has_five_beams() -> void:
	var r: Dictionary = _run(Vector2i(3, 8), Vector2i(4, 8), "centre (4,8)")
	var spin: Dictionary = _spin(r)
	if not spin.is_empty():
		assert_eq(_count(spin), 5)


func test_IR141_removing_the_spin_and_beams_changes_no_logic() -> void:
	var r: Dictionary = _run(Vector2i(3, 4), Vector2i(4, 4), "with spin")
	var stripped: Variant = NA.call_static(self, R3.AS_PATH, "without_spin", [r.steps])
	if stripped == null:
		return
	assert_true((R3.idx(stripped, "spin")).is_empty(), "no spin step is left")
	var a: Dictionary = (stripped as Array)[(stripped as Array).size() - 1]
	assert_eq(a.get("grid", {}), BoardSnapshot.piece_grid(r.board), "the same finished board")
	assert_lte(JM.total(r.steps), JM.total(stripped) + 0.4 + AnimationSteps.BEAM_TIME + EPS, "the spin and lines add at most their own time (0.4 s + 0.35 s)")
	assert_gte(JM.total(r.steps), JM.total(stripped) - EPS)


func test_IR141_other_combos_get_no_spin() -> void:
	for pair in [["R-", "R|"], ["RF", "YF"]]:
		var tokens: Dictionary = {pair[0]: [[3, 4]], pair[1]: [[4, 4]]}
		var r: Dictionary = R3.play(R3.builder(tokens), R3.swap_move(Vector2i(3, 4), Vector2i(4, 4)))
		assert_true(R3.idx(r.steps, "spin").is_empty(), "%s + %s has no spin" % [pair[0], pair[1]])
