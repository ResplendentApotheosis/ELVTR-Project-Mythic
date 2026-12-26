# GUT tests for IR-224 (26 Dec 2026, plan P2c, owner answers: 0.25 s is the rule, 0.15 s the aim, and the empty time is counted from the START of the pop, OQ-308 (c)): the pieces above a cleared cell, and the new piece above the board,
# start falling in the frame that cell's pop starts (its dying picture is on the fade layer, IR-223), 0 <= fall start - P <= one frame (P = the latest pop start on the piece's path and destination); each cell stays without a LIVE piece for at most 0.25 s counted
# from g(cell) (the later of its own and its lower neighbour's pop start); a longest empty time over 0.15 s prints a WARNING line and is not a failure.
# NEW API: none beyond section 56.2 (on_fade_layer) and a plan whose fall / spawn steps start per piece at the pop start. Squash: the existing IR-147 rule, checked on the plan here.
# Check: run res://tests/presentation/test_fall_at_pop_ir224.gd
extends GutTest

const R3 := preload("res://tests/helpers/round3.gd")
const R10 := preload("res://tests/helpers/round10.gd")
const P := preload("res://tests/helpers/p2p4.gd")
const PA := preload("res://tests/helpers/picture_api.gd")
const SF := preload("res://tests/helpers/specials_frames.gd")
const JM := preload("res://tests/helpers/juice_moves.gd")
const FRAME: float = 1.0 / 60.0
const STEP: float = 1.0 / 480.0
const EPS: float = 0.0005
const LIMIT: float = 0.25
const AIM: float = 0.15


func _report(label: String, longest: float) -> void:
	print("IR-224 %s: longest empty time %.3f s" % [label, longest])
	if longest > AIM:
		print("WARNING empty > 0.15 s (%s: %.3f s; the aim, not a failure)" % [label, longest])


## The IR-224 plan checks of one move: the start of every falling piece is at its path's last pop start (one frame late at most, never before it), every empty time is at most 0.25 s, no 0.05 s of nothing moving.
func _check(label: String, r: Dictionary) -> void:
	var sv: Dictionary = P.start_versus_pop(r.steps)
	assert_gt(int(sv.checked), 0, "%s: some piece falls through a cleared cell" % label)
	assert_eq(P.violators_text(sv), "", "%s: every piece starts 0 to one frame after the pop start that emptied the cell it waits for" % label)
	var longest: float = P.longest_empty(r.steps, r.before)
	_report(label, longest)
	assert_lte(longest, LIMIT + FRAME + EPS, "%s: the longest empty time is %.3f s (the rule: at most 0.25 s)" % [label, longest])
	assert_lte(JM.longest_idle(r.steps), 0.05 + EPS, "%s: no stretch over 0.05 s in which nothing moves" % label)
	assert_lte(PA.plan_end(r.steps), 3.0, "%s: the plan is at most 3.0 s" % label)


# ---------------------------------------------------------------- 1
func test_IR224_T1_plain_3_match_falls_start_with_the_pop_and_columns_start_0_02_s_apart() -> void:
	var r: Dictionary = R3.check_events(self, R3.builder({"R": [[2, 5], [3, 5], [4, 6]]}), R3.swap_move(Vector2i(4, 6), Vector2i(4, 5)), "plain 3-match")
	_check("plain 3-match", r)
	var first_by_col: Dictionary = {}
	for pc in P.falling_pieces(r.steps):
		var x: int = (pc.to as Vector2i).x
		first_by_col[x] = minf(float(first_by_col.get(x, INF)), float(pc.start))
	var cols: Array = first_by_col.keys()
	cols.sort()
	assert_gte(cols.size(), 3, "the three matched columns fall")
	var starts: Array[float] = []
	for x in cols:
		starts.append(float(first_by_col[x]))
	starts.sort()
	for k in range(1, starts.size()):
		assert_lte(starts[k] - starts[k - 1], 0.05 + EPS, "columns start at most 0.05 s apart (GDD 'Fall': 0.02 s stagger)")


func test_IR224_T1_scene_every_cleared_cell_is_empty_at_most_0_25_s_on_the_screen() -> void:
	var s: Dictionary = R10.scene_on(self, R3.board({"R": [[2, 5], [3, 5], [4, 6]]}))
	var rec: Dictionary = await R10.play_recorded(self, s, R3.swap_move(Vector2i(4, 6), Vector2i(4, 5)), 5.0)
	var view: GreyboxBoardView = s.view
	var worst: float = 0.0
	for x in range(2, 5):
		for y in range(0, 7):
			worst = maxf(worst, R10.longest_empty(rec.frames, view, Vector2i(x, y)))
	_report("scene plain 3-match", worst)
	assert_lte(worst, LIMIT + 0.05, "no cell of the matched columns is empty longer than 0.25 s (+ three frames of jitter), got %.3f s" % worst)


# ---------------------------------------------------------------- 2
func test_IR224_T2_row_rocket() -> void:
	_check("row Rocket", R3.check_events(self, R3.builder({"R-": [[0, 4]]}), R3.tap_move(Vector2i(0, 4)), "row Rocket"))


func test_IR224_T2_column_rocket() -> void:
	_check("column Rocket", R3.check_events(self, R3.builder({"Y|": [[4, 0]]}), R3.tap_move(Vector2i(4, 0)), "column Rocket"))


func test_IR224_T2_tail_slam() -> void:
	_check("Tail Slam", R3.check_events(self, R3.builder({}), P.tail_move(Vector2i(4, 4)), "Tail Slam"))


func test_IR224_T2_orb_tap_with_seven_balls() -> void:
	var cells: Array = [[0, 0], [2, 1], [7, 1], [1, 3], [7, 5], [0, 7], [5, 8]]
	_check("Orb tap", R3.check_events(self, R3.builder({"O": [[4, 4]], "R": cells}), R3.tap_move(Vector2i(4, 4)), "Orb tap"))


func test_IR224_T2_rocket_plus_firecracker_centre_cells_start_from_their_own_pop_times() -> void:
	var r: Dictionary = R3.check_events(self, R3.builder({"R-": [[4, 4]], "RF": [[5, 4]]}), R3.swap_move(Vector2i(4, 4), Vector2i(5, 4)), "Rocket + Firecracker")
	_check("Rocket + Firecracker", r)
	var longest: float = P.longest_empty(r.steps, r.before)
	assert_lt(longest, 0.4, "the centre cells no longer wait for their whole clear (today 0.58 s): %.3f s" % longest)


# ---------------------------------------------------------------- 3
func test_IR224_T3_squash_only_where_a_piece_comes_to_rest() -> void:
	var build: Callable = R3.builder({"R": [[4, 6], [4, 7], [3, 8]]})
	var r: Dictionary = R3.check_events(self, build, R3.swap_move(Vector2i(3, 8), Vector2i(4, 8)), "vertical 3-match")
	var finals: Dictionary = {}
	for pc in P.falling_pieces(r.steps):
		finals[pc.to] = true
	var squashed: Dictionary = {}
	for h in P.steps_of(r.steps, "squash"):
		for c in (h.s as Dictionary).cells:
			squashed[c] = true
	assert_gt(finals.size(), 0, "pieces fall")
	for c in squashed:
		assert_true(finals.has(c), "%s gets a squash but no piece comes to rest there (a piece passing through gets none)" % c)


# ---------------------------------------------------------------- 4
func test_IR224_T4_a_falling_picture_may_enter_a_cell_with_a_dying_picture_but_never_one_with_a_live_standing_piece() -> void:
	var s: Callable = R3.swap_move(Vector2i(4, 6), Vector2i(4, 5))
	var rec: Dictionary = await SF.record_view(self, R3.board({"R": [[2, 5], [3, 5], [4, 6]]}), s)
	if rec.is_empty():
		return
	var over_dying: bool = false
	var over_live: String = ""
	for f in rec.frames:
		for m in f.pics:
			if String(m.layer) != "moving" or bool(m.get("hidden", false)) or not bool(m.get("visible", true)):
				continue
			for o in f.pics:
				if o.id == m.id or bool(o.get("hidden", false)) or not bool(o.get("visible", true)):
					continue
				var d: Vector2 = (m.cell as Vector2) - (o.cell as Vector2)
				if absf(d.x) > 0.3 or absf(d.y) > 0.7:
					continue
				if bool(o.get("on_fade_layer", false)):
					over_dying = true
				elif String(o.layer) == "standing" and over_live == "":
					over_live = "t=%.3f: a falling picture at %s overlaps a live standing one at %s" % [float(f.t), m.cell, o.cell]
	assert_true(over_dying, "a falling picture overlaps a dying one in some frame (the fall starts with the pop)")
	assert_eq(over_live, "", over_live)


# ---------------------------------------------------------------- 5
func test_IR224_T5_a_cell_the_logic_leaves_empty_is_not_counted() -> void:
	var steps: Array = [{"type": "clear", "cells": [Vector2i(0, 0)], "lifted": [], "duration": 0.12}, {"type": "wait", "duration": 1.0}]
	var before: Dictionary = {Vector2i(0, 0): {"kind": "plain", "color": "R", "item": ""}}
	assert_eq(P.windows(steps, before).size(), 0, "nothing falls into it, so there is no window")


# ---------------------------------------------------------------- 7 (ADDED 26 Dec 2026: the enforceable form of the pop-START measure, OQ-308 (c), owner decision)
func test_IR224_T7_every_fall_starts_0_to_one_frame_after_the_latest_pop_start_of_its_path_and_every_empty_time_is_counted_from_the_pop_start() -> void:
	var cases: Array[Dictionary] = [
		{"label": "plain 3-match", "build": R3.builder({"R": [[2, 5], [3, 5], [4, 6]]}), "move": R3.swap_move(Vector2i(4, 6), Vector2i(4, 5))},
		{"label": "row Rocket", "build": R3.builder({"R-": [[0, 4]]}), "move": R3.tap_move(Vector2i(0, 4))},
		{"label": "Firecracker", "build": R3.builder({"RF": [[4, 4]]}), "move": R3.tap_move(Vector2i(4, 4))},
		{"label": "Orb tap", "build": R3.builder({"O": [[4, 4]], "R": [[0, 0], [2, 1], [7, 1], [1, 3], [7, 5], [0, 7], [5, 8]]}), "move": R3.tap_move(Vector2i(4, 4))},
		{"label": "Orb + Orb", "build": R3.builder({"O": [[4, 4], [5, 4]]}), "move": R3.swap_move(Vector2i(4, 4), Vector2i(5, 4))},
	]
	for c in cases:
		var r: Dictionary = R3.check_events(self, c.build, c.move, String(c.label))
		var sv: Dictionary = P.start_versus_pop(r.steps)
		assert_eq(P.violators_text(sv), "", "%s: 0 <= fall start - P <= 1/60 s for every piece" % c.label)
		var ws: Array[Dictionary] = P.windows(r.steps, r.before)
		assert_gt(ws.size(), 0, "%s: cleared cells are refilled" % c.label)
		var longest: float = 0.0
		for w in ws:
			longest = maxf(longest, float(w.f) - float(w.g))
		_report(String(c.label), longest)
		assert_lte(longest, LIMIT + EPS, "%s: every empty time counted from the pop start is at most 0.25 s (got %.3f)" % [c.label, longest])


# ---------------------------------------------------------------- 8 (ADDED 26 Dec 2026, stale pops; CLARIFIED: "refilled" = a replacement has STARTED, OQ-311 default A)
func test_IR224_T8_OQ311_stale_pops_of_orb_combos_are_ignored_and_every_piece_starts_within_one_frame_of_the_pop_that_emptied_its_cell() -> void:
	for id in ["orb_rocket", "orb_firecracker", "orb_crane"]:
		var r: Dictionary = JM.run(id)
		var sv: Dictionary = P.start_versus_pop(r.steps)
		assert_gt(int(sv.checked), 20, "%s: many pieces fall through cleared cells" % id)
		assert_eq(P.violators_text(sv), "", "%s: 0 <= fall start - P <= 1/60 s (a cell cleared at about 0.1 s, refilled at about 0.3 s and cleared again at about 1.8 s counts by 1.8 s)" % id)


# ---------------------------------------------------------------- 9 (PROVISIONAL, OQ-311 default A)
func test_IR224_T9_OQ311_a_converted_special_holds_its_cell_so_its_pop_is_the_frame_it_leaves() -> void:
	for id in ["orb_rocket", "orb_firecracker", "orb_crane"]:
		var r: Dictionary = JM.run(id)
		var lifted: Array = []
		for s in r.steps:
			if String(s.type) == "clear" and (s.get("lifted", []) as Array).size() > 5:
				lifted = s.lifted
		assert_gt(lifted.size(), 10, "%s: the combo turns many pieces into specials" % id)
		var first_leave: float = INF
		for c in lifted:
			for p in P.pop_starts(r.steps, c):
				first_leave = minf(first_leave, p)
		assert_gte(first_leave, 0.8, "%s: no converted cell has a pop at the conversion (the first leaving is at 0.9 s or later, got %.3f)" % [id, first_leave])
		var sv: Dictionary = P.start_versus_pop(r.steps)
		assert_eq(P.violators_text(sv), "", "%s: the refill and the pieces above start within one frame of the frame the special leaves" % id)


# ---------------------------------------------------------------- 10 (ADDED 26 Dec 2026, "refilled" means started)
func test_IR224_T10_OQ311_a_pop_is_ignored_once_the_replacement_has_started_to_fall_into_the_cell() -> void:
	var a: Vector2i = Vector2i(0, 5)
	var b: Vector2i = Vector2i(0, 6)
	var steps: Array = [
		{"type": "clear", "cells": [a], "lifted": [], "duration": 0.12, "at": 0.0},
		{"type": "fall", "moves": [{"from": Vector2i(0, 4), "to": a}], "duration": 0.35, "fall_time": 0.33, "at": 0.015},
		{"type": "clear", "cells": [b], "lifted": [], "duration": 0.12, "at": 0.10},
		{"type": "fall", "moves": [{"from": Vector2i(0, 3), "to": b}], "duration": 0.35, "fall_time": 0.33, "at": 0.10},
	]
	var sv: Dictionary = P.start_versus_pop(steps)
	assert_eq(P.violators_text(sv), "", "the pop of (0,5) at 0.0 s is ignored for the piece starting at 0.10 s (its replacement started at 0.015 s, one frame; the rule text says about 0.02 s, which would itself be 0.0033 s over one frame); P is the pop of (0,6) at 0.10 s")
	var late: Array = [{"type": "clear", "cells": [a], "lifted": [], "duration": 0.12, "at": 0.0}, {"type": "fall", "moves": [{"from": Vector2i(0, 4), "to": a}], "duration": 0.35, "fall_time": 0.33, "at": 0.10}]
	assert_ne(P.violators_text(P.start_versus_pop(late)), "", "control: with no replacement before it, a fall 0.10 s after the pop is a violator")


# ---------------------------------------------------------------- 11 (ADDED 26 Dec 2026, OQ-312 default A, PROVISIONAL, Jade Orb + Crane only)
func test_IR224_T11_OQ312_a_slot_a_converted_crane_vacates_is_held_until_that_crane_lands() -> void:
	var r: Dictionary = JM.run("orb_crane")
	var st: Array[float] = R3.starts(r.steps)
	var pieces: Array[Dictionary] = P.falling_pieces(r.steps)
	var takeoffs: int = 0
	for i in range(r.steps.size()):
		var s: Dictionary = r.steps[i]
		if String(s.type) != "fire" or String(s.get("name", "")) != "crane_takeoff" or not P._converted(r.steps, s.get("from", Vector2i(-1, -1))):
			continue
		takeoffs += 1
		var slot: Vector2i = s.from
		var landing: float = P._crane_landing(r.steps, st, i)
		assert_gt(landing, st[i] + 0.3, "the Crane from %s lands 0.4 s to 0.8 s after its take-off (got %.3f)" % [slot, landing - st[i]])
		var first: float = INF
		for pc in pieces:
			if pc.to == slot and float(pc.start) >= landing - EPS:   # a fall earlier than the landing is allowed to wait or not (spec: "may wait"); the check is on the first fall after it
				first = minf(first, float(pc.start))
		assert_lte(first, landing + FRAME + EPS, "slot %s: the fall starts within one frame of the landing (start %.4f, landing %.4f, %+.4f s)" % [slot, first, landing, first - landing])
		assert_lte(first - landing, LIMIT + EPS, "slot %s: empty at most 0.25 s counted from the landing" % slot)
	assert_gte(takeoffs, 4, "Orb + Crane makes at least 4 Cranes that take off")
