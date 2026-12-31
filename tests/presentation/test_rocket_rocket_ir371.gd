# GUT tests for IR-371 (31 Dec 2026, OWNER DECISION, REGRESSION RULE; owner note: level 36, moves 9 to 8, "no Rockets fly out, only ghosts for about 4 frames"): a swap of two Rockets plays exactly two
# rocket_fire steps, one "row" and one "column", each a visible travelling Rocket mark (at least 0.15 s and 8 frames), and both Rocket pictures stay on their cells until their own beam starts.
# Cases: a plain 9x9 board (seeds 1..8, horizontal and vertical swaps) and level 36 (seeds 1..8 x the ten pairs of tools/timing/level36_rr.gd). The checker `_problems` returns printable lines; tests assert it is empty.
# NEW API (tests/API_CONTRACT_e.md section 1): the picture dictionary of a rocket_fire MARK in PictureTimeline.all_pictures_at carries "beam_pos": Vector2 (cell units): the mark's head, at the Rocket's cell
# in its first frame and moving along its own line (row: y fixed, x changes; column: x fixed, y changes) for the first 8 frames. Plan steps: type "fire", name "rocket_fire", "direction" "row" | "column", "cell", "cells", "duration", "travel".
# Check: run this file with -gselect=test_rocket_rocket_ir371.
extends GutTest

const RC := preload("res://tests/helpers/rr_cases.gd")
const R3 := preload("res://tests/helpers/round3.gd")
const PA := preload("res://tests/helpers/picture_api.gd")
const JM := preload("res://tests/helpers/juice_moves.gd")
const FRAME: float = 1.0 / 60.0
const EPS: float = 0.0005
const MIN_VISIBLE: float = 0.15
const MAX_TRAVEL: float = 0.40 * 1.15 + 0.001   # IR-108 provisional 0.15 to 0.40 s, x1.15 pace


func _beams(steps: Array) -> Array[int]:
	var out: Array[int] = []
	for i in range(steps.size()):
		if String(steps[i].type) == "fire" and String(steps[i].get("name", "")) == "rocket_fire":
			out.append(i)
	return out


func _is_rocket(kind: String) -> bool:
	return kind.begins_with("rocket")


## Printable problems of one Rocket + Rocket plan (`c` = RC case dictionary). Empty = every IR-371 detail holds.
func _problems(c: Dictionary, label: String) -> Array[String]:
	var out: Array[String] = []
	var steps: Array = c.steps
	var before: Dictionary = c.before
	var board: BoardModel = c.board
	var a: Vector2i = c.a
	var t: Vector2i = c.t
	var beams: Array[int] = _beams(steps)
	if beams.size() != 2:
		out.append("%s: %d rocket_fire steps, need exactly 2 (one row, one column); a zero-length combo step does not count" % [label, beams.size()])
		return out
	var st: Array[float] = R3.starts(steps)
	var dirs: Array = [String(steps[beams[0]].get("direction", "")), String(steps[beams[1]].get("direction", ""))]
	dirs.sort()
	if dirs != ["column", "row"]:
		out.append("%s: directions %s, need one row and one column" % [label, dirs])
		return out
	var row_i: int = beams[0] if String(steps[beams[0]].direction) == "row" else beams[1]
	var col_i: int = beams[1] if row_i == beams[0] else beams[0]
	# IR-22 / IR-108: each beam goes through the swap's TARGET cell and carries its line's cells
	for c2 in steps[row_i].cells:
		if (c2 as Vector2i).y != t.y or not board.is_playable(c2.x, c2.y):
			out.append("%s: row beam lists %s, not a playable cell of row %d" % [label, c2, t.y])
	for c3 in steps[col_i].cells:
		if (c3 as Vector2i).x != t.x or not board.is_playable(c3.x, c3.y):
			out.append("%s: column beam lists %s, not a playable cell of column %d" % [label, c3, t.x])
	if not (steps[row_i].cells as Array).has(t) or not (steps[col_i].cells as Array).has(t):
		out.append("%s: both beams include the swap's target cell %s" % [label, t])
	var own: Array = [steps[beams[0]].cell, steps[beams[1]].cell]
	own.sort()
	var want_own: Array = [a, t]
	want_own.sort()
	if own != want_own:
		out.append("%s: the beams start at %s, need the two Rocket cells %s (OQ-397 a)" % [label, own, want_own])
	# the logic's own cell list equals the union of the two lines
	var logic: Dictionary = {}
	for e in c.events:
		if e.type == "combo" and String(e.data.get("name", "")) == "rocket_rocket":
			for cc in e.cells:
				logic[cc] = true
	var union: Dictionary = {}
	for cc in steps[row_i].cells:
		union[cc] = true
	for cc in steps[col_i].cells:
		union[cc] = true
	if not logic.is_empty() and logic.keys().size() != union.keys().size():
		out.append("%s: the beams cover %d cells, the logic's combo has %d" % [label, union.size(), logic.size()])
	# timing: the first motion within 0.05 s of the swap's end
	var swap: int = PA.step_index(steps, "swap")
	var swap_end: float = st[swap] + float(steps[swap].duration) if swap >= 0 else 0.0
	var first: float = INF
	for i in beams:
		first = minf(first, st[i])
	if first - swap_end > 0.05 + EPS:
		out.append("%s: the first beam starts %.3f s after the swap's end (limit 0.05)" % [label, first - swap_end])
	for i in beams:
		var d: float = float(steps[i].get("duration", 0.0))
		var tr: float = float(steps[i].get("travel", d))
		if d < MIN_VISIBLE - EPS or tr < MIN_VISIBLE - EPS or tr > MAX_TRAVEL + EPS:
			out.append("%s: beam step %d lasts %.3f s, crosses in %.3f s (need %.2f to %.2f)" % [label, i, d, tr, MIN_VISIBLE, MAX_TRAVEL])
	# each mark is on screen for >= 0.15 s and >= 8 frames at full alpha, and it moves along its own line in its first 8 frames
	for i in beams:
		var frames: int = 0
		var first_t: float = -1.0
		var last_t: float = -1.0
		var t0: float = st[i]
		var tt: float = t0
		var pos0: Variant = null
		var pos7: Variant = null
		var k: int = 0
		while tt < t0 + float(steps[i].duration) - 0.0001:
			for pic in PictureTimeline.all_pictures_at(steps, tt, before):
				if String(pic.get("id", "")).begins_with("mark:") and _is_rocket(String(pic.kind)) and (String(pic.kind) == "rocket_row") == (String(steps[i].direction) == "row") and (pic.home == steps[i].cell):
					frames += 1
					if first_t < 0.0:
						first_t = tt
					last_t = tt
					if float(pic.get("alpha", 1.0)) < 0.999:
						out.append("%s: mark of step %d has alpha %.2f at t=%.3f (it must not fade before it has crossed the line)" % [label, i, float(pic.alpha), tt])
					if k == 0:
						pos0 = pic.get("beam_pos", null)
					if k == 7:
						pos7 = pic.get("beam_pos", null)
			tt += FRAME
			k += 1
		if frames < 8 or (last_t - first_t + FRAME) < MIN_VISIBLE - 0.002:
			out.append("%s: the mark of step %d is on screen for %d frames (%.3f s), need 8 frames and 0.15 s (the owner saw only ghosts)" % [label, i, frames, last_t - first_t + FRAME])
		if pos0 == null or pos7 == null:
			out.append("%s: missing API: the mark picture of step %d has no beam_pos (API_CONTRACT_e.md section 1)" % [label, i])
		else:
			var p0: Vector2 = pos0
			var p7: Vector2 = pos7
			var along: float = absf(p7.x - p0.x) if String(steps[i].direction) == "row" else absf(p7.y - p0.y)
			var across: float = absf(p7.y - p0.y) if String(steps[i].direction) == "row" else absf(p7.x - p0.x)
			if along < 1.0 or across > 0.01:
				out.append("%s: the mark of step %d moved %.2f cells along and %.2f across in 8 frames (need at least 1.0 along its own line, 0 across)" % [label, i, along, across])
	# both Rocket pictures stay on their own cells from the swap's end until their own beam starts; gone within one frame of it
	for i in beams:
		var cell: Vector2i = steps[i].cell
		var tt2: float = swap_end + 0.002
		while tt2 < st[i] - 0.001:
			var n: int = 0
			for p in PA.pictures_at(steps, cell, tt2, before):
				if _is_rocket(String(p.kind)):
					n += 1
			if n != 1:
				out.append("%s: %d Rocket pictures on %s at t=%.3f before its own beam (step %d, starts %.3f)" % [label, n, cell, tt2, i, st[i]])
				break
			tt2 += FRAME
		var late: int = 0
		for p in PA.pictures_at(steps, cell, st[i] + FRAME * 1.01, before):
			if _is_rocket(String(p.kind)):
				late += 1
		if late != 0:
			out.append("%s: the Rocket picture on %s is still there one frame after its beam started" % [label, cell])
	return out


func _report(problems: Array[String]) -> void:
	for p in problems.slice(0, 12):
		print("IR371 PROBLEM " + p)
	assert_eq(problems.slice(0, 12), [] as Array[String], "%d IR-371 problems" % problems.size())


func test_IR371_1_level_36_owner_case_has_two_beams_row_and_column() -> void:
	var c: Dictionary = RC.level36_rr(1, [Vector2i(4, 2), Vector2i(5, 2)])
	assert_false(c.is_empty(), "the pair is playable on level 36")
	if c.is_empty():
		return
	var beams: Array[int] = _beams(c.steps)
	assert_eq(beams.size(), 2, "two rocket_fire steps (the plan has only a zero-length combo step today)")
	var dirs: Array = []
	for i in beams:
		dirs.append(String(c.steps[i].get("direction", "")))
	dirs.sort()
	assert_eq(dirs, ["column", "row"], "one row and one column")
	_report(_problems(c, "level 36 (4,2)->(5,2) seed 1"))


func test_IR371_2_to_4_plain_board_seeds_1_to_8_horizontal_and_vertical() -> void:
	var all: Array[String] = []
	for sd in range(1, 9):
		for pair in [[Vector2i(3, 3), Vector2i(4, 3)], [Vector2i(4, 5), Vector2i(4, 4)]]:
			var c: Dictionary = RC.plain_rr(sd, pair[0], pair[1])
			all.append_array(_problems(c, "plain seed %d %s->%s" % [sd, pair[0], pair[1]]))
	_report(all)


func test_IR371_4_board_result_and_events_equal_the_logic_only_run_on_a_plain_board() -> void:
	for pair in [[Vector2i(3, 3), Vector2i(4, 3)], [Vector2i(4, 5), Vector2i(4, 4)]]:
		var tok: Dictionary = {"R-": [[pair[0].x, pair[0].y]], "Y|": [[pair[1].x, pair[1].y]]}
		var r: Dictionary = R3.check_events(self, R3.builder(tok), R3.swap_move(pair[0], pair[1]), "Rocket + Rocket %s" % [pair])
		var t: Vector2i = pair[1]
		var combo: Array = []
		for e in r.events:
			if e.type == "combo":
				combo = e.cells
		assert_eq(combo.size(), 17, "IR-22 test 1: row and column through the target are 17 cells")
		assert_true(combo.has(Vector2i(t.x, 0)) and combo.has(Vector2i(0, t.y)), "row %d and column %d are cleared" % [t.y, t.x])


func test_IR371_level_36_sweep_seeds_1_to_8_ten_pairs() -> void:
	var all: Array[String] = []
	var cases: int = 0
	for sd in range(1, 9):
		for pair in RC.PAIRS:
			var c: Dictionary = RC.level36_rr(sd, pair)
			if c.is_empty():
				continue
			cases += 1
			all.append_array(_problems(c, "level 36 seed %d %s->%s" % [sd, pair[0], pair[1]]))
	assert_gt(cases, 50, "most of the 80 cases are playable")
	_report(all)


func test_IR371_5_a_plan_with_only_a_zero_length_combo_step_fails_the_checker() -> void:
	var steps: Array[Dictionary] = [
		{"type": "swap", "duration": 0.2, "a": Vector2i(3, 3), "b": Vector2i(4, 3)},
		{"type": "fire", "name": "combo", "cell": Vector2i(4, 3), "cells": [Vector2i(4, 3)], "duration": 0.0, "no_flash": true},
	]
	var fake: Dictionary = {"steps": steps, "before": {}, "board": BB_blank(), "a": Vector2i(3, 3), "t": Vector2i(4, 3), "events": []}
	assert_false(_problems(fake, "fake combo only").is_empty(), "a zero-length combo with no beams is a failure (IR-371 test 5)")


func BB_blank() -> BoardModel:
	return BoardModel.new(9, 9, 1)
