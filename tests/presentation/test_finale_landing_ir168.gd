# GUT tests for IR-168 (owner round 8 item 2; REPLACES the same-frame / pop-in parts of IR-162): in the win finale the plain piece under a Rocket's
# target vanishes 0.1 s BEFORE the Rocket lands; the Rocket lands at scale 1.0 with no bounce, overshoot or pop-in; a cell never shows both pictures
# and is never empty for more than 0.1 s (plus one 1/60 s frame of sampling slack, OQ-254 (b) default). Presentation only.
# NEW / CHANGED API (tests/API_CONTRACT.md section 47.2):
#   the finale "special" step (finale true) holds: "flight_start" (absolute s the flight leaves the moves counter), "landing_at" (T), "remove_at" (R = max(T - 0.1, flight_start);
#     for an edge launch the key is absent or negative: no plain piece is removed), and NO "pop_in" key any more.
#   AnimationSteps.finale_remove_at(flight_start: float, landing_at: float) -> float          max(landing_at - 0.1, flight_start)
#   AnimationSteps.finale_flight_at(step: Dictionary, t: float) -> Dictionary                 {"visible": bool (true from flight_start up to T), "pos": Vector2 (cell units, centre), "scale": float (1.0 always)}
#     pos at T is the target cell (or "pop_pos" for an edge launch); it never passes the target and never moves away from it.
#   PictureTimeline.pictures_at(...) reads the step's own "remove_at" and "landing_at": the plain piece for t < R, nothing for R <= t < T, the Rocket alone (scale exactly 1.0) from T.
# Check: run the GUT suite on res://tests/presentation.
extends GutTest

const PA := preload("res://tests/helpers/picture_api.gd")
const R3 := preload("res://tests/helpers/round3.gd")
const JM := preload("res://tests/helpers/juice_moves.gd")
const BB := preload("res://tests/helpers/board_builder.gd")
const NA := preload("res://tests/helpers/new_api.gd")
const AS_PATH: String = "res://src/presentation/animation_steps.gd"
const EPS: float = 0.0005
const FRAME: float = 1.0 / 60.0


func _orb_board(w: int, h: int, seed_value: int = 1) -> BoardModel:
	var b: BoardModel = BB.blank(w, h, seed_value)
	b.palette = BB.spread_palette()
	b.moves = 1
	for y in range(h):
		for x in range(w):
			BB.put(b, "O", [[x, y]])
	return b


func _finale_special(steps: Array, nth: int = 0) -> int:
	var seen: int = 0
	for i in range(steps.size()):
		if steps[i].type == "special" and bool(steps[i].get("finale", false)):
			if seen == nth:
				return i
			seen += 1
	return -1


func _one_rocket() -> Dictionary:
	return PA.finale_plan(func() -> BoardModel:
		var b: BoardModel = R3.board()
		b.moves = 1
		return b, ["rocket_row"], [Vector2i(3, 3)])


func _longest_empty_run(steps: Array, before: Dictionary, cell: Vector2i, from_t: float, to_t: float) -> int:
	var worst: int = 0
	var run: int = 0
	var t: float = from_t
	while t <= to_t:
		if PA.pictures_at(steps, cell, t, before).is_empty():
			run += 1
			worst = maxi(worst, run)
		else:
			run = 0
		t += FRAME
	return worst


func test_IR168_the_plain_piece_vanishes_0_1_s_before_the_rocket_lands_and_never_both_show() -> void:
	var p: Dictionary = _one_rocket()
	var steps: Array = p.steps
	var i: int = _finale_special(steps)
	assert_gte(i, 0, "the plan has a finale special step")
	if i < 0 or not PA.need(self, "pictures_at"):
		return
	var cell: Vector2i = Vector2i(3, 3)
	var s: Dictionary = steps[i]
	var T: float = float(s.get("landing_at", -1.0))
	assert_almost_eq(T, R3.starts(steps)[i], EPS, "landing_at is the instant the flight lands")
	assert_true(s.has("flight_start"), "the step names its flight start")
	assert_false(s.has("pop_in"), "the 0 -> 1.2 -> 1.0 pop-in of IR-162 is gone")
	var R: float = float(s.get("remove_at", -1.0))
	var want: float = maxf(T - 0.1, float(s.get("flight_start", 0.0)))
	assert_almost_eq(R, want, EPS, "R = max(T - 0.1, the flight's start)")
	assert_lte(T - R, 0.1 + EPS, "the empty window is at most 0.1 s")
	assert_lte(T, 2.25 + EPS, "a single Rocket lands inside the intro (no pop-in time to add any more)")
	assert_gte(T - R, 0.0)
	var plain_key: String = "plain:%s" % BB.filler_color(3, 3)
	var t: float = T - 0.3
	var empty_frames: int = 0
	var longest: int = 0
	while t <= T + 0.5:
		var pics: Array = PA.pictures_at(steps, cell, t, p.before)
		assert_lte(pics.size(), 1, "t=%.4f: never two board pictures on the cell" % t)
		if t < R - 0.0001:
			assert_eq(PA.keys(pics), [plain_key], "t=%.4f: the plain piece before R" % t)
		elif t >= R + 0.0001 and t < T - 0.0001:
			assert_eq(pics.size(), 0, "t=%.4f: nothing on the cell between R and T" % t)
		elif t > T + 0.0001:
			assert_eq(PA.keys(pics), ["rocket_row:"], "t=%.4f: the Rocket alone from T" % t)
		if pics.is_empty():
			empty_frames += 1
			longest = maxi(longest, empty_frames)
		else:
			empty_frames = 0
		t += FRAME
	assert_lte(longest, 7, "at most 6 empty frames plus one of sampling slack")
	assert_eq(PA.keys(PA.pictures_at(steps, cell, T, p.before)), ["rocket_row:"], "at T the Rocket stands")
	assert_eq(PA.keys(PA.pictures_at(steps, cell, T - 0.0001, p.before)), [], "a hair before T the cell is empty (the plain piece went at R)")


func test_IR168_the_rocket_lands_at_scale_exactly_1_with_no_overshoot_and_no_bounce() -> void:
	var p: Dictionary = _one_rocket()
	var steps: Array = p.steps
	var i: int = _finale_special(steps)
	if i < 0 or not PA.need(self, "pictures_at") or not NA.has_fn(AS_PATH, "finale_flight_at"):
		if i >= 0:
			fail_test("missing API: AnimationSteps.finale_flight_at (tests/API_CONTRACT.md section 47.2)")
		return
	var s: Dictionary = steps[i]
	var T: float = float(s.landing_at)
	var cell: Vector2i = Vector2i(3, 3)
	var t: float = T
	while t <= T + 0.5:
		var pics: Array = PA.pictures_at(steps, cell, t, p.before)
		assert_eq(pics.size(), 1, "t=%.4f: the Rocket stands" % t)
		if pics.size() == 1:
			assert_eq(float(pics[0].get("scale", -1.0)), 1.0, "t=%.4f: scale exactly 1.0 (no 1.2, no 0.9, no pop-in)" % t)
		t += FRAME
	var target: Vector2 = Vector2(cell)
	var last_d: float = INF
	t = float(s.flight_start)
	var frames: int = 0
	while t <= T + EPS:
		var f: Dictionary = _flight(s, minf(t, T))
		assert_eq(float(f.scale), 1.0, "t=%.4f: the flight is drawn at its standing size" % t)
		var d: float = (f.pos as Vector2).distance_to(target)
		assert_lte(d, last_d + 0.0001, "t=%.4f: it never moves away from the cell (no overshoot, no reversal)" % t)
		last_d = d
		frames += 1
		t += FRAME
	assert_gt(frames, 3, "the flight lasts a few frames")
	assert_lt((_flight(s, T).pos as Vector2).distance_to(target), 0.001, "it arrives exactly on the cell centre")
	assert_false(bool(_flight(s, T - 0.3).visible) and float(s.flight_start) > T - 0.3, "not drawn before it takes off")


func test_IR168_a_flight_shorter_than_0_1_s_removes_the_piece_at_the_flight_start() -> void:
	if not NA.has_fn(AS_PATH, "finale_remove_at"):
		fail_test("missing API: AnimationSteps.finale_remove_at (tests/API_CONTRACT.md section 47.2)")
		return
	var script: Script = NA.script(AS_PATH)
	assert_almost_eq(float(script.call("finale_remove_at", 1.0, 1.05)), 1.0, EPS, "a 0.05 s flight: R is the flight's start")
	assert_almost_eq(float(script.call("finale_remove_at", 0.0, 1.0)), 0.9, EPS, "a long flight: T - 0.1")
	assert_almost_eq(float(script.call("finale_remove_at", 0.95, 1.0)), 0.95, EPS)
	var p: Dictionary = _one_rocket()
	var steps: Array = (p.steps as Array).duplicate(true)
	var i: int = _finale_special(steps)
	if i < 0 or not PA.need(self, "pictures_at"):
		return
	var T: float = float(steps[i].landing_at)
	steps[i]["flight_start"] = T - 0.05   # test seam: a very short flight
	steps[i]["remove_at"] = T - 0.05
	var cell: Vector2i = Vector2i(3, 3)
	var t: float = T - 0.3
	while t <= T + 0.3:
		var pics: Array = PA.pictures_at(steps, cell, t, p.before)
		assert_lte(pics.size(), 1, "t=%.4f: never both" % t)
		if t < T - 0.05 - 0.0001:
			assert_eq(pics.size(), 1, "t=%.4f: the plain piece stays until the flight starts" % t)
		t += FRAME
	assert_lte(_longest_empty_run(steps, p.before, cell, T - 0.3, T + 0.3), 4, "empty for the flight's length at most (0.05 s = 3 frames, one of slack)")


func test_IR168_an_edge_launch_empties_no_cell_and_arrives_at_full_size_with_no_bounce() -> void:
	var p: Dictionary = PA.finale_plan(func() -> BoardModel: return _orb_board(3, 3), ["rocket_row"], [], [1])
	var steps: Array = p.steps
	var i: int = _finale_special(steps)
	assert_gte(i, 0, "an edge launch has its finale step")
	if i < 0 or not PA.need(self, "board_at"):
		return
	var s: Dictionary = steps[i]
	assert_eq(s.get("launch", ""), "edge")
	assert_lt(float(s.get("remove_at", -1.0)), 0.0, "no plain piece is removed")
	assert_false(s.has("pop_in"), "no pop-in outside the board either")
	var T: float = float(s.landing_at)
	if NA.has_fn(AS_PATH, "finale_flight_at"):
		var f: Dictionary = _flight(s, T)
		assert_eq(float(f.scale), 1.0, "the margin picture has scale 1.0 at arrival")
		assert_lt((f.pos as Vector2).distance_to(s.pop_pos as Vector2), 0.001, "and sits on its margin spot")
		var last: float = INF
		var t0: float = float(s.flight_start)
		while t0 <= T:
			var d: float = ((_flight(s, t0).pos) as Vector2).distance_to(s.pop_pos as Vector2)
			assert_lte(d, last + 0.0001, "no bounce on the way in")
			last = d
			t0 += FRAME
	else:
		fail_test("missing API: AnimationSteps.finale_flight_at (tests/API_CONTRACT.md section 47.2)")
	var fire_i: int = PA.step_index(steps, "fire", "rocket_fire")
	var stop: float = R3.starts(steps)[fire_i] if fire_i >= 0 else 2.0
	var t: float = 0.0
	while t < stop - 0.0001:
		var board: Dictionary = PA.board_at(steps, t, p.before)
		assert_eq(board.size(), 9, "t=%.3f: every one of the 9 cells keeps its picture (none is emptied for the Rocket)" % t)
		t += FRAME


func _specials_board(seed_value: int) -> BoardModel:
	var b: BoardModel = BB.blank(6, 6, seed_value)
	b.palette = BB.spread_palette()
	b.moves = 10
	BB.put(b, "RF", [[0, 0]])
	BB.put(b, "RC", [[5, 0]])
	BB.put(b, "Q", [[5, 5]])
	BB.put(b, "H", [[2, 2]])
	return b


func test_IR168_seeds_1_to_200_never_two_pictures_never_empty_over_0_1_s_events_unchanged() -> void:
	if not PA.need(self, "board_at"):
		return
	for sd in range(1, 201):
		var p: Dictionary = PA.finale_plan(func() -> BoardModel: return _specials_board(sd), [], [])
		var logic: BoardModel = _specials_board(sd)
		var logic_events: Array[BoardEvent] = MatchResolver.fire_finale(logic)
		assert_eq(JM.sig(p.events), JM.sig(logic_events), "seed %d: the events equal the logic-only run" % sd)
		var finale_cells: Array[Vector2i] = []
		for e in p.events:
			if e.type == "special_created" and bool(e.data.get("finale", false)):
				finale_cells.append(e.cell)
		var end: float = PA.plan_end(p.steps)
		var step_t: float = FRAME if sd <= 10 else 0.05
		var t: float = 0.0
		while t <= end:
			var board: Dictionary = PA.board_at(p.steps, t, p.before)
			for c in board:
				assert_lte(board[c].size(), 1, "seed %d t=%.3f: two board pictures on %s" % [sd, t, c])
				for pic in board[c]:
					if String(pic.kind).begins_with("rocket"):
						assert_true(finale_cells.has(c), "seed %d t=%.3f: a Rocket stands on %s, not a finale cell" % [sd, t, c])
			t += step_t
		for k in range(p.steps.size()):
			var s: Dictionary = p.steps[k]
			if s.type == "special" and bool(s.get("finale", false)) and s.get("cell", Vector2i(-1, -1)) != Vector2i(-1, -1):
				var T: float = float(s.landing_at)
				assert_lt(T, 6.0, "seed %d: the Rocket lands inside the finale (the intro step itself ends by 2.25 s, checked below)" % sd)
				assert_lte(T - float(s.get("remove_at", T)), 0.1 + EPS, "seed %d: the plan's empty window is at most 0.1 s" % sd)
				assert_lte(_longest_empty_run(p.steps, p.before, s.cell, float(s.get("remove_at", T - 0.1)), T + 0.1), 7, "seed %d: cell %s is empty at most 6 frames + 1 because of the landing (from R to just before the Rocket's own fire at T + 0.15; emptiness from a refill that is still falling in is not the Rocket's)" % [sd, s.cell])
				# IR-16: judged on the board AT the landing (earlier Rockets have settled and refilled cells), read from the pictures just before the old piece goes.
				var r_at: float = float(s.get("remove_at", T - 0.1))
				var pre: Array = PA.pictures_at(p.steps, s.cell, minf(r_at, T) - 0.0001, p.before)
				assert_eq(pre.size(), 1, "seed %d: one picture on %s before the old piece goes" % [sd, s.cell])
				if pre.size() == 1:
					assert_true(String(pre[0].kind) == "plain", "seed %d: %s holds a %s when its Rocket lands, not a plain piece" % [sd, s.cell, pre[0].kind])
		var intro: int = PA.step_index(p.steps, "finale_intro")
		if intro >= 0:
			assert_lte(R3.starts(p.steps)[intro] + float(p.steps[intro].duration), 2.25 + EPS, "seed %d: the intro ends by 2.25 s" % sd)
		assert_lte(JM.total(p.steps), 6.0 + EPS, "seed %d: the whole finale ends by 6.0 s" % sd)
		assert_eq(GoalTracker.win_coins(10), 70, "coins unchanged")
		if get_fail_count() > 6:
			return


## AnimationSteps.finale_flight_at called through load(), so a missing function fails one test instead of breaking the file.
func _flight(step: Dictionary, t: float) -> Dictionary:
	if not NA.has_fn(AS_PATH, "finale_flight_at"):
		return {"visible": false, "pos": Vector2(99, 99), "scale": -1.0}
	return NA.script(AS_PATH).call("finale_flight_at", step, t)
