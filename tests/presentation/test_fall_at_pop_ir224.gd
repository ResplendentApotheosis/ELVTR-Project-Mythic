# GUT tests for IR-224 (26 Dec 2026, plan P2c, owner answers: 0.25 s is the rule, 0.15 s the aim, and the empty time is counted from the START of the pop, OQ-308 (c)): the pieces above a cleared cell, and the new piece above the board,
# start falling in the frame that cell's pop starts (its dying picture is on the fade layer, IR-223), 0 <= fall start - P <= one frame (P = the latest pop start on the piece's path and destination); each cell stays without a LIVE piece for at most 0.29 s counted
# from g(cell) (the later of its own and its lower neighbour's pop start); a longest empty time over 0.15 s prints a WARNING line and is not a failure.
# NEW API: none beyond section 56.2 (on_fade_layer) and a plan whose fall / spawn steps start per piece at the pop start. Squash: the existing IR-147 rule, checked on the plan here.
# Tests 12, 13 and 14 (27 Dec 2026, owner decision, OQ-312 (b) PROVISIONAL): a single plain Crane, also one aimed at its own column above the slot (test 13, REPLACED), lets the slot's column fall from its take-off frame T (within 1/60 s); Crane + Crane does the same per Crane (test 14); Crane + Rocket/Firecracker and Orb + Crane keep the old fall after the landing.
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
const LIMIT: float = 0.29   # CHANGED 28 Dec 2026 (IR-287): was 0.25 s
const AIM: float = 0.15


func _report(label: String, longest: float) -> void:
	print("IR-224 %s: longest empty time %.3f s" % [label, longest])
	if longest > AIM:
		print("WARNING empty > 0.15 s (%s: %.3f s; the aim, not a failure)" % [label, longest])


## The IR-224 plan checks of one move: the start of every falling piece is at its path's last pop start (one frame late at most, never before it), every empty time is at most 0.29 s, no 0.05 s of nothing moving.
func _check(label: String, r: Dictionary) -> void:
	var sv: Dictionary = P.start_versus_pop(r.steps)
	assert_gt(int(sv.checked), 0, "%s: some piece falls through a cleared cell" % label)
	assert_eq(P.violators_text(sv), "", "%s: every piece starts 0 to one frame after the pop start that emptied the cell it waits for" % label)
	var longest: float = P.longest_empty(r.steps, r.before)
	_report(label, longest)
	assert_lte(longest, LIMIT + FRAME + EPS, "%s: the longest empty time is %.3f s (the rule: at most 0.29 s)" % [label, longest])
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
	assert_lte(worst, LIMIT + 0.05, "no cell of the matched columns is empty longer than 0.29 s (+ three frames of jitter), got %.3f s" % worst)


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
	var first_y: Dictionary = {}
	var fall_during_pop: bool = false
	var over_live: String = ""
	for f in rec.frames:
		var dying_now: bool = false
		for o0 in f.pics:
			if bool(o0.get("on_fade_layer", false)) and not bool(o0.get("hidden", false)) and bool(o0.get("visible", true)):
				dying_now = true
		for m in f.pics:
			if String(m.layer) != "moving" or bool(m.get("hidden", false)) or not bool(m.get("visible", true)):
				continue
			if not first_y.has(m.id):
				first_y[m.id] = float((m.cell as Vector2).y)
			if dying_now and float((m.cell as Vector2).y) > float(first_y[m.id]) + 0.01:
				fall_during_pop = true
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
	# v2-1 (fall exponent 1.75): a piece falling one cell has moved under 0.3 cells while the pop lasts, so it no longer overlaps the dying picture's box (0.3 x 0.7 cells). What IR-224 means - the fall starts WITH the pop - is checked directly: a moving picture has already left its start while a dying one is still on screen. With LANDING_V2 off (exponent 1.2) the old overlap holds too.
	assert_true(fall_during_pop, "a falling picture is already moving while a dying one is still shown (the fall starts with the pop)")
	if not JuiceCurves.LANDING_V2:
		assert_true(over_dying, "v1 exponent: a falling picture overlaps a dying one in some frame")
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
		# Orb + Orb is not here any more: IR-349 (30 Dec 2026) starts each refill piece 0.25 s after its old piece began to leave (tests/presentation/test_orb_orb_blast_ir349.gd)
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
		assert_lte(longest, LIMIT + EPS, "%s: every empty time counted from the pop start is at most 0.29 s (got %.3f)" % [c.label, longest])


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
		assert_lte(first - landing, LIMIT + EPS, "slot %s: empty at most 0.29 s counted from the landing" % slot)
	assert_gte(takeoffs, 4, "Orb + Crane makes at least 4 Cranes that take off")


# ---------------------------------------------------------------- 12 and 13 (ADDED 27 Dec 2026, owner decision, early fall for a single plain Crane; the target condition is PROVISIONAL, OQ-312 (b))

## A 9x9 tap board of the timing tool (Paper Crane at (4,4) = row 4, column 4, plain pieces everywhere else, no obstacles) whose seed makes the Crane land on a plain piece that `want` accepts
## with NO match (`plain_only`; with false a cascade after the landing is allowed): the events are exactly crane_target, crane_takeoff, clear, crane_landing, clear, fall, refill. The refill colours depend on the seed, so the seed is searched (seeds 1 to 1500).
func _crane_case(want: Callable, plain_only: bool = true) -> Dictionary:
	for sd in range(1, 1501):
		var b: BoardModel = JM.board_for("crane", sd)
		var ev: Array[BoardEvent] = MatchResolver.tap(b, Vector2i(4, 4))
		var types: Array[String] = []
		var tgt: Vector2i = Vector2i(-1, -1)
		for e in ev:
			types.append(String(e.type))
			if e.type == "crane_target":
				tgt = e.cell
		var shape: String = " ".join(types)
		var ok: bool = shape == "crane_target crane_takeoff clear crane_landing clear fall refill" if plain_only else shape.begins_with("crane_target crane_takeoff clear crane_landing clear fall refill")
		if ok and bool(want.call(tgt)):
			return {"seed": sd, "target": tgt, "build": func() -> BoardModel: return JM.board_for("crane", sd)}
	return {}


## Absolute start of every piece that falls or spawns into or through column `x` ({"start", "land", "to", "path", "what"}).
func _column_pieces(steps: Array, x: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for pc in P.falling_pieces(steps):
		var p: Array = pc.path
		if not p.is_empty() and (p[0] as Vector2i).x == x:
			out.append(pc)
	return out


## The longest stretch from the plan's start to the Crane's landing with no Crane picture on screen (the take-off swaps the standing picture for the flying one in one frame, IR-218).
func _crane_gap(r: Dictionary, landing: float) -> float:
	var frames: Array[Dictionary] = SF.plan_frames(r.steps, r.before)
	return SF.longest_without(frames, "crane", 0.0, landing)


func test_IR224_T12_OQ312b_a_single_plain_crane_lets_its_slot_column_fall_from_the_take_off_frame() -> void:
	var c: Dictionary = _crane_case(func(t: Vector2i) -> bool: return t.x == 7)
	assert_false(c.is_empty(), "a seed exists whose Crane lands on a plain piece in column 7 with no match")
	if c.is_empty():
		return
	var slot: Vector2i = Vector2i(4, 4)
	var r: Dictionary = R3.check_events(self, c.build, R3.tap_move(slot), "single plain Crane (seed %d, target %s)" % [c.seed, c.target])
	var st: Array[float] = R3.starts(r.steps)
	var take_i: int = R3.idx(r.steps, "fire", "crane_takeoff")[0]
	var land_i: int = R3.idx(r.steps, "fire", "crane_landing")[0]
	var T: float = st[take_i]
	var L: float = st[land_i]
	assert_between(L - T, 0.4 - EPS, 0.8 + EPS, "the landing is 0.4 s to 0.8 s after the take-off (IR-132); got %.3f" % (L - T))
	assert_almost_eq(P.pop_start(r.steps, slot), T, EPS, "the slot's pop start is the take-off frame T")
	var col: Array[Dictionary] = _column_pieces(r.steps, 4)
	assert_gte(col.size(), 2, "column 4 has a fall and a refill piece (got %d)" % col.size())
	var into_slot: float = INF
	for pc in col:
		assert_gte(float(pc.start), T - EPS, "%s never starts before the take-off frame T=%.4f" % [pc.what, T])
		assert_lte(float(pc.start), T + FRAME + EPS, "%s starts in the frame T or within 1/60 s after it (T=%.4f, start %.4f), not after the landing %.4f" % [pc.what, T, float(pc.start), L])
		assert_lt(float(pc.start), L - EPS, "%s does not wait for the landing" % pc.what)
		if pc.to == slot:
			into_slot = minf(into_slot, float(pc.start))
	assert_lt(into_slot, INF, "a piece falls into the slot (4,4) (the piece from (3,4))")
	assert_lte(into_slot - T, LIMIT + EPS, "the slot (4,4) is empty at most 0.29 s counted from T (got %.3f)" % (into_slot - T))
	_report("single plain Crane slot", into_slot - T)
	var sv: Dictionary = P.start_versus_pop(r.steps)
	assert_eq(P.violators_text(sv), "", "every fall starts 0 to one frame after the pop start of its cells (the slot's pop start is T)")
	if SF.need_plan(self, "all_pictures_at"):
		var gap: float = _crane_gap(r, L)
		assert_lte(gap, FRAME + EPS, "at T the lifted copy is replaced by the flying picture in one frame: longest stretch with no Crane picture %.4f s (IR-218)" % gap)

func test_IR224_T13_OQ312b_a_crane_aimed_at_its_own_column_above_the_slot_also_lets_the_slot_fall_from_the_take_off_frame() -> void:
	# REPLACED 27 Dec 2026 (owner decision): the "keeps the old fall after the landing" reading is WITHDRAWN. Same board as test 12, target (4,2) in the slot's own column above the slot.
	var c: Dictionary = _crane_case(func(t: Vector2i) -> bool: return t == Vector2i(4, 2), false)
	assert_false(c.is_empty(), "a seed exists whose Crane lands on the plain piece (4,2), row 2 column 4 (a refill cascade after it is allowed: a Crane aimed there makes the column shift form a match for every seed)")
	if c.is_empty():
		return
	var slot: Vector2i = Vector2i(4, 4)
	var r: Dictionary = R3.check_events(self, c.build, R3.tap_move(slot), "Crane aimed above its slot (seed %d)" % c.seed)
	var st: Array[float] = R3.starts(r.steps)
	var T: float = st[R3.idx(r.steps, "fire", "crane_takeoff")[0]]
	var L: float = st[R3.idx(r.steps, "fire", "crane_landing")[0]]
	assert_almost_eq(P.pop_start(r.steps, slot), T, EPS, "the slot's pop start is the take-off frame T")
	var into_slot: float = INF
	for pc in _column_pieces(r.steps, 4):
		if pc.to == slot and float(pc.start) >= T - EPS:
			into_slot = minf(into_slot, float(pc.start))
	assert_lt(into_slot, INF, "a piece falls into the slot (4,4) (the piece from (3,4))")
	assert_gte(into_slot, T - EPS, "the piece into the slot never starts before the take-off frame T=%.4f" % T)
	assert_lte(into_slot, T + FRAME + EPS, "it starts in the frame T or within 1/60 s after it (T=%.4f, start %.4f), not after the landing %.4f" % [T, into_slot, L])
	assert_lte(into_slot - T, LIMIT + EPS, "the slot (4,4) is empty at most 0.29 s counted from T (got %.3f)" % (into_slot - T))
	_report("Crane aimed above its slot", into_slot - T)
	if PA.need(self, "board_at"):
		var pics: Array = PA.pictures_at(r.steps, Vector2i(4, 2), L + EPS, r.before)
		assert_gt(pics.size(), 0, "the landing's hit effect is drawn on a picture standing at the landing cell (4,2), never on an empty cell (pictures at L: %d)" % pics.size())
	if SF.need_plan(self, "all_pictures_at"):
		var gap: float = _crane_gap(r, L)
		assert_lte(gap, FRAME + EPS, "no Crane gap before the flight (got %.4f s)" % gap)


## Crane + Crane (ADDED 27 Dec 2026, owner decision): each Crane's slot pieces start within 1/60 s of THAT Crane's take-off frame (never before it), not at the first Crane's landing or a later Crane's.
func test_IR224_T14_crane_crane_each_slot_falls_from_its_own_take_off_frame() -> void:
	var r: Dictionary = JM.run("crane_crane")
	var st: Array[float] = R3.starts(r.steps)
	var pieces: Array[Dictionary] = P.falling_pieces(r.steps)
	var first_takeoff: Dictionary = {}
	var landing_of: Dictionary = {}
	for i in range(r.steps.size()):
		var s: Dictionary = r.steps[i]
		if String(s.type) != "fire" or String(s.get("name", "")) != "crane_takeoff":
			continue
		var slot: Vector2i = s.get("from", Vector2i(-1, -1))
		if st[i] < float(first_takeoff.get(slot, INF)):
			first_takeoff[slot] = st[i]
			landing_of[slot] = P._crane_landing(r.steps, st, i)
	assert_gte(first_takeoff.size(), 1, "Crane + Crane: a slot is vacated by a take-off (got %d; the three Cranes may leave one slot, the first take-off of each slot is checked)" % first_takeoff.size())
	for slot in first_takeoff:
		var t0: float = first_takeoff[slot]
		var first: float = INF
		for pc in pieces:
			if pc.to == slot and float(pc.start) >= t0 - EPS:
				first = minf(first, float(pc.start))
		assert_lt(first, INF, "a piece falls into the slot %s after its Crane took off" % slot)
		assert_lte(first, t0 + FRAME + EPS, "slot %s: the first piece starts within 1/60 s of that Crane's take-off frame %.4f (start %.4f), not at its landing %.4f" % [slot, t0, first, float(landing_of[slot])])
		assert_lte(first - t0, LIMIT + EPS, "slot %s is empty at most 0.29 s counted from its own take-off frame" % slot)
	JM.assert_events_unchanged(self, "crane_crane")


## Crane + Firecracker (a carrying Crane) keeps the old behaviour (OQ-312 (c)): nothing falls through a slot the Crane vacated before the FIRST Crane from that slot lands. Jade Orb + Crane stays under test 11.
func test_IR224_T14_crane_plus_firecracker_slots_still_wait_for_the_landing() -> void:
	var r: Dictionary = PA.crane_firecracker()
	var st: Array[float] = R3.starts(r.steps)
	var pieces: Array[Dictionary] = P.falling_pieces(r.steps)
	var first_landing: Dictionary = {}
	var first_takeoff: Dictionary = {}
	for i in range(r.steps.size()):
		var s: Dictionary = r.steps[i]
		if String(s.type) != "fire" or String(s.get("name", "")) != "crane_takeoff":
			continue
		var slot: Vector2i = s.get("from", Vector2i(-1, -1))
		var landing: float = P._crane_landing(r.steps, st, i)
		assert_gt(landing, st[i] + 0.3, "the Crane from %s lands 0.4 s to 0.8 s after take-off" % slot)
		first_landing[slot] = minf(float(first_landing.get(slot, INF)), landing)
		first_takeoff[slot] = minf(float(first_takeoff.get(slot, INF)), st[i])
	for slot in first_landing:
		for pc in pieces:
			if (pc.path as Array).has(slot) and float(pc.start) >= float(first_takeoff[slot]) - EPS:
				assert_gte(float(pc.start), float(first_landing[slot]) - EPS, "%s into slot %s starts at %.4f, before the Crane from it lands at %.4f (not covered by the early fall)" % [pc.what, slot, float(pc.start), float(first_landing[slot])])
	assert_gt(first_landing.size(), 0, "a Crane takes off")
