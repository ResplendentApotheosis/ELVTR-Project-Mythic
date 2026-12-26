# GUT tests for IR-188 (owner round 10 item 2, 24 Dec 2026; reading of "same frame" PROVISIONAL, OQ-272): pieces fall into a cleared cell starting at most ONE frame after its picture is gone, each fall is one
# continuous move (the picture's y grows in EVERY frame from its first move to its landing), there is no fixed wait between a clear and a fall, and the empty time is measured on the BUILT SCENE too.
# Plan checks sample PictureTimeline every 1/480 s; scene checks record every rendered frame of a real GreyboxBoardView + AnimationQueue (tests/helpers/round10.gd).
# NEW API (tests/API_CONTRACT.md section 49.2): none new; AnimationSteps.FALL_GAP (if it still exists) is at most 1/60; every constant wait in the playback code carries the marker "WAIT-OK IR-<id>".
# Check: run res://tests/presentation/test_fall_start_ir188.gd.
extends GutTest

const R3 := preload("res://tests/helpers/round3.gd")
const R10 := preload("res://tests/helpers/round10.gd")
const PA := preload("res://tests/helpers/picture_api.gd")
const JM := preload("res://tests/helpers/juice_moves.gd")
const FRAME: float = 1.0 / 60.0
const STEP: float = 1.0 / 480.0
const START_LIMIT: float = FRAME + 0.0025   # one frame + the sampling error of 1/480 s on each side
const SCREEN_LIMIT: float = 0.25 + 0.05   # IR-180 limit + three rendered frames of real-time jitter
# PROPOSED limits (coordinator decides), measured over 5 runs on the built scene, identical each run (+-0.002 s): other cells of a Rocket row <= 0.200, the Rocket own cell 0.322 to 0.323 (it waits for its 0.12 s clear),
# column Rocket own cell 0.395 to 0.399 (old limit 0.40: too close), other cells of the column <= 0.267, Firecracker nine cells <= 0.283. Limits keep >= 0.03 s of margin over what is measured.
const OWN_CELL_LIMIT: float = 0.36
const COLUMN_OWN_LIMIT: float = 0.45
const COLUMN_OTHER_LIMIT: float = 0.32
const FIRECRACKER_LIMIT: float = 0.33
const NAMED_HOLDS: Array[String] = ["IR-01", "IR-109", "IR-140", "IR-151", "IR-183"]


## Empty windows of the plan: [{"cell", "r" (first empty sample), "f" (first sample a piece stands or falls in), "g"}] (the IR-180 measure at a finer step).
func _windows(steps: Array, before: Dictionary) -> Array[Dictionary]:
	var end: float = PA.plan_end(steps)
	var open: Dictionary = {}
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
			elif id.begins_with("dying:"):   # a popping picture is still shown: the cell is empty only once the pop is over (the removal frame r)
				incoming[id.substr(6).split("@")[0]] = true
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
		t += STEP
	for w in out:
		var g: float = float(w.r)
		var below: Vector2i = (w.cell as Vector2i) + Vector2i(0, 1)
		for o in out:
			if o.cell == below and float(o.r) > float(w.r) and float(o.r) < float(w.f):
				g = maxf(g, float(o.r))
		w["g"] = g
	return out


func _assert_one_frame_start(label: String, r: Dictionary) -> void:
	var ws: Array[Dictionary] = _windows(r.steps, r.before)
	assert_gt(ws.size(), 0, "%s: the move clears cells and refills them" % label)
	var worst: float = 0.0
	var worst_cell: Vector2i = Vector2i(-1, -1)
	for w in ws:
		var e: float = float(w.f) - float(w.g)
		if e > worst:
			worst = e
			worst_cell = w.cell
	assert_lte(worst, START_LIMIT, "%s: a refill starts %.4f s after its cell is gone at %s (limit one frame = 0.0167 s)" % [label, worst, worst_cell])


# ---------------------------------------------------------------- the plan: one frame, no wait

func test_IR188_T4_a_plain_match_refills_within_one_frame_with_no_wait_step_and_no_constant_gap() -> void:
	var r: Dictionary = R3.check_events(self, R3.builder({"R": [[2, 5], [3, 5], [4, 6]]}), R3.swap_move(Vector2i(4, 6), Vector2i(4, 5)), "plain 3-match")
	_assert_one_frame_start("plain 3-match", r)
	var clear: int = R3.idx(r.steps, "clear")[0]
	var fall: Array[int] = R3.idx(r.steps, "fall")
	assert_false(fall.is_empty(), "the cells above fall")
	if not fall.is_empty():
		for i in range(clear + 1, fall[0]):
			assert_ne(String(r.steps[i].type), "wait", "no wait step between the clear and the fall")
	var consts: Dictionary = (load(R3.AS_PATH) as GDScript).get_script_constant_map()
	if consts.has("FALL_GAP"):
		assert_lte(float(consts.FALL_GAP), FRAME + 0.0001, "FALL_GAP (a constant delay between a clear and its fall) is at most one frame; better, gone")


func test_IR188_T1_a_row_rocket_plan_starts_each_column_within_one_frame_of_its_removal() -> void:
	var r: Dictionary = R3.check_events(self, R3.builder({"R-": [[0, 4]]}), R3.tap_move(Vector2i(0, 4)), "row Rocket")
	_assert_one_frame_start("row Rocket", r)


func test_IR188_T5_firecracker_crane_refill_within_one_frame() -> void:
	_assert_one_frame_start("Firecracker", R3.check_events(self, R3.builder({"RF": [[4, 4]]}), R3.tap_move(Vector2i(4, 4)), "Firecracker"))
	_assert_one_frame_start("Crane tap", R3.check_events(self, R3.builder({"RC": [[4, 4]]}), R3.tap_move(Vector2i(4, 4)), "Crane tap"))



## OQ-307 default A (PROVISIONAL), IR-188 (1b): the start is measured per FALLING PIECE against the removal frame of the LAST cell of that piece's own path (the cells it passes and its final cell).
## Also: no cleared cell stays empty longer than 0.25 s (IR-180).
func _assert_piece_start(label: String, r: Dictionary) -> void:
	var ws: Array[Dictionary] = _windows(r.steps, r.before)
	var st: Array[float] = R3.starts(r.steps)
	var checked: int = 0
	var worst: float = -INF
	var worst_what: String = ""
	var pieces: Array[Dictionary] = []   # {"start", "path": Array[Vector2i], "what"}
	for i in range(r.steps.size()):
		var s: Dictionary = r.steps[i]
		if s.type == "fall":
			var cd: Dictionary = s.get("column_delays", {})
			var md: Dictionary = s.get("move_delays", {})
			for m in s.moves:
				var from: Vector2i = m["from"]
				var to: Vector2i = m["to"]
				var d: float = float(md.get(to, cd.get(from.x, 0.0)))
				var path: Array[Vector2i] = []
				for y in range(from.y + 1, to.y + 1):
					path.append(Vector2i(from.x, y))
				pieces.append({"start": st[i] + d, "path": path, "what": "fall %s->%s" % [from, to]})
		elif s.type == "spawn":
			var cds: Dictionary = s.get("cell_delays", {})
			var cc: Dictionary = s.get("column_delays", {})
			for p in s.pieces:
				if bool(p.get("held", false)):
					continue
				var c: Vector2i = p.cell
				var path2: Array[Vector2i] = []
				for y in range(0, c.y + 1):
					path2.append(Vector2i(c.x, y))
				pieces.append({"start": st[i] + float(cds.get(c, cc.get(c.x, 0.0))), "path": path2, "what": "spawn into %s" % c})
	for pc in pieces:
		var last_r: float = -INF
		for w in ws:
			if (pc.path as Array).has(w.cell) and float(w.r) <= float(pc.start) + STEP * 2.0:
				last_r = maxf(last_r, float(w.r))
		if last_r == -INF:
			continue
		checked += 1
		var gap: float = float(pc.start) - last_r
		if gap > worst:
			worst = gap
			worst_what = String(pc.what)
	assert_gt(checked, 0, "%s: some piece falls through a cleared cell" % label)
	assert_lte(worst, START_LIMIT, "%s (PROVISIONAL OQ307 default A): %s starts %.4f s after the last cell of its own path is gone (limit one frame)" % [label, worst_what, worst])
	var empty_worst: float = 0.0
	for w in ws:
		empty_worst = maxf(empty_worst, float(w.f) - float(w.r))
	assert_lte(empty_worst, 0.25 + STEP * 2.0, "%s: no cell stays empty longer than 0.25 s (got %.3f s)" % [label, empty_worst])


func test_IR188_T5_PROVISIONAL_OQ307_orb_tap_each_falling_piece_starts_within_one_frame_of_its_own_path_clear() -> void:
	var cells: Array = [[0, 0], [2, 1], [7, 1], [1, 3], [7, 5], [0, 7], [5, 8]]
	_assert_piece_start("Orb tap", R3.check_events(self, R3.builder({"O": [[4, 4]], "R": cells}), R3.tap_move(Vector2i(4, 4)), "Orb tap"))

func test_IR188_T3_a_column_rocket_plan_refills_each_cell_when_its_path_is_clear() -> void:
	var r: Dictionary = R3.check_events(self, R3.builder({"Y|": [[4, 0]]}), R3.tap_move(Vector2i(4, 0)), "column Rocket")
	_assert_one_frame_start("column Rocket", r)


func test_IR188_T6_a_cascade_plan_refills_within_one_frame_in_every_step() -> void:
	var r: Dictionary = JM.run("cascade")
	_assert_one_frame_start("cascade", r)


func test_IR188_T7_a_cell_the_logic_leaves_empty_is_not_counted() -> void:
	var steps: Array = [{"type": "clear", "cells": [Vector2i(0, 0)], "lifted": [], "duration": 0.12}, {"type": "wait", "duration": 1.0}]
	var before: Dictionary = {Vector2i(0, 0): {"kind": "plain", "color": "R", "item": ""}}
	assert_eq(_windows(steps, before).size(), 0, "nothing falls into it, so there is no window")


# ---------------------------------------------------------------- the built scene

## Checks every picture that falls: from its first move down to its landing, y grows in every recorded frame and one tween drives it.
func _assert_continuous_falls(label: String, rec: Dictionary, cell_size: float) -> int:
	var frames: Array = rec.frames
	var last: Dictionary = frames[frames.size() - 1].pics
	var ids: Dictionary = {}
	for f in frames:
		for id in f.pics:
			ids[id] = true
	var checked: int = 0
	var stalls: int = 0
	var multi: int = 0
	var worst_label: String = ""
	for id in ids:
		var prev_y: float = INF
		var started: bool = false
		var travelled: float = 0.0
		var start_y: float = 0.0
		var final_y: float = float((last[id].pos as Vector2).y) if last.has(id) else INF
		var local_stalls: int = 0
		for f in frames:
			if not f.pics.has(id):
				prev_y = INF
				continue
			var p: Dictionary = f.pics[id]
			var y: float = (p.pos as Vector2).y
			if prev_y != INF and absf(y - prev_y) <= cell_size * 3.0:
				var dy: float = y - prev_y
				if not started and dy > 0.0001:
					started = true
					start_y = prev_y
				elif started and final_y != INF and y < final_y - cell_size * 0.06 - 1.0:
					if dy <= 0.0001:
						local_stalls += 1
						worst_label = "%s at t=%.3f" % [id, f.t]
				if started and int(p.tweens) > 1:
					multi += 1
			prev_y = y
		if started and final_y != INF and final_y - start_y >= cell_size * 0.9:
			checked += 1
			stalls += local_stalls
	assert_gt(checked, 0, "%s: some picture falls at least one cell" % label)
	assert_eq(stalls, 0, "%s: no frame with zero movement between a fall's start and its landing (%s)" % [label, worst_label])
	assert_eq(multi, 0, "%s: one position tween per falling picture" % label)
	return checked


func test_IR188_S1_on_the_screen_a_row_rocket_leaves_no_cell_empty_longer_than_a_quarter_second() -> void:
	var s: Dictionary = R10.scene_on(self, R3.board({"R-": [[0, 4]]}))
	var rec: Dictionary = await R10.play_recorded(self, s, R3.tap_move(Vector2i(0, 4)), 5.0)
	var view: GreyboxBoardView = s.view
	var worst: float = 0.0
	var gone: Dictionary = {}
	var back: Dictionary = {}
	for x in range(9):
		var cell: Vector2i = Vector2i(x, 4)
		var e: float = R10.longest_empty(rec.frames, view, cell)
		if x == 0:
			assert_lte(e, OWN_CELL_LIMIT, "the Rocket own cell (0,4) is empty at most %.2f s (got %.3f s)" % [OWN_CELL_LIMIT, e])
		else:
			worst = maxf(worst, e)
		for f in rec.frames:
			var has: bool = R10.covered(f, view, cell)
			if not has and not gone.has(x):
				gone[x] = float(f.t)
			elif has and gone.has(x) and not back.has(x):
				back[x] = float(f.t)
	assert_lt(worst, 1.0, "no cell of the row is empty for 1.0 s or more (got %.3f)" % worst)
	assert_lte(worst, SCREEN_LIMIT, "every other cell of row 4 is empty at most 0.25 s (+ jitter) counted on the screen (got %.3f s)" % worst)
	if gone.has(8) and back.has(1):
		assert_lt(float(back[1]), float(gone[8]), "column 1's refill is back before the beam has removed column 8's piece")
	else:
		fail_test("column 1 / column 8 never emptied or refilled on the screen")


func test_IR188_S2_on_the_screen_a_plain_match_falls_in_one_continuous_move() -> void:
	var s: Dictionary = R10.scene_on(self, R3.board({"R": [[2, 5], [3, 5], [4, 6]]}))
	var rec: Dictionary = await R10.play_recorded(self, s, R3.swap_move(Vector2i(4, 6), Vector2i(4, 5)), 5.0)
	_assert_continuous_falls("plain 3-match", rec, (s.view as GreyboxBoardView).cell_size)


func test_IR188_S3_on_the_screen_a_column_rocket_refills_in_one_move_per_piece() -> void:
	var s: Dictionary = R10.scene_on(self, R3.board({"Y|": [[4, 4]]}))
	var rec: Dictionary = await R10.play_recorded(self, s, R3.tap_move(Vector2i(4, 4)), 5.0)
	_assert_continuous_falls("column Rocket", rec, (s.view as GreyboxBoardView).cell_size)
	var view: GreyboxBoardView = s.view
	for y in range(9):
		var e: float = R10.longest_empty(rec.frames, view, Vector2i(4, y))
		var lim: float = COLUMN_OWN_LIMIT if y == 4 else COLUMN_OTHER_LIMIT
		assert_lte(e, lim, "column cell (4,%d) is empty at most %.2f s (got %.3f s)" % [y, lim, e])


func test_IR188_S4_on_the_screen_a_firecracker_nine_cells_are_each_empty_at_most_a_quarter_second() -> void:
	var s: Dictionary = R10.scene_on(self, R3.board({"RF": [[4, 4]]}))
	var rec: Dictionary = await R10.play_recorded(self, s, R3.tap_move(Vector2i(4, 4)), 5.0)
	var view: GreyboxBoardView = s.view
	var worst: float = 0.0
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			worst = maxf(worst, R10.longest_empty(rec.frames, view, Vector2i(4 + dx, 4 + dy)))
	assert_lte(worst, FIRECRACKER_LIMIT, "Firecracker: the nine cells are empty at most %.2f s on the screen (got %.3f s)" % [FIRECRACKER_LIMIT, worst])
	_assert_continuous_falls("Firecracker", rec, view.cell_size)


# ---------------------------------------------------------------- no fixed wait in the code

func test_IR188_T4b_no_constant_wait_between_a_clear_and_a_fall_in_the_playback_code() -> void:
	var files: Array[String] = ["res://src/presentation/animation_queue.gd", "res://src/presentation/animation_steps.gd", "res://src/presentation/plan_timing.gd",
		"res://scenes/greybox/greybox_board_view.gd", "res://scenes/greybox/greybox.gd"]
	var bad: Array[String] = []
	for path in files:
		var lines: PackedStringArray = FileAccess.get_file_as_string(path).split("\n")
		for i in range(lines.size()):
			var l: String = lines[i]
			var code: String = l.split("#")[0]
			var is_wait: bool = code.contains("create_timer") or (code.contains("await") and code.contains("timeout")) or code.contains("OS.delay") \
				or code.contains("\"type\": \"wait\"")
			if not is_wait:
				continue
			var marked: bool = false
			var near: String = l + (lines[i - 1] if i > 0 else "")
			for rule in NAMED_HOLDS:
				if near.contains("WAIT-OK " + rule):
					marked = true
			if not marked:
				bad.append("%s:%d" % [path.get_file(), i + 1])
	assert_eq(bad, [] as Array[String], "every constant wait must carry the marker `# WAIT-OK IR-<id>` of its named hold (IR-01, IR-109, IR-140, IR-151, IR-183): %s" % [bad])
