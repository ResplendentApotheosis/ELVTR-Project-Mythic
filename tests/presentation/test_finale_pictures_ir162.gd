# GUT tests for IR-162 (owner playtest 22 Dec 2026, 1:48): a finale Rocket REPLACES the plain piece in the same frame, never covers a special,
# and an edge-launch Rocket (IR-16) shows outside the board and replaces nothing. Presentation only: events and coins equal the logic-only run.
# NEW API (tests/API_CONTRACT.md section 46): PictureTimeline.pictures_at / board_at / moving_at (see tests/helpers/picture_api.gd); the finale's
# "special" step (finale true) holds "landing_at" (absolute time T the flight lands, equals the step's start), "pop_in" {duration <= 0.3, keys [0, 1.2, 1.0]}
# and, for an edge launch, "launch": "edge", "cell": Vector2i(-1, -1), "line", "direction" ("row" | "column") and "pop_pos" (Vector2, cell units, outside the board).
# Check: run the GUT suite on res://tests/presentation.
extends GutTest

const PA := preload("res://tests/helpers/picture_api.gd")
const R3 := preload("res://tests/helpers/round3.gd")
const JM := preload("res://tests/helpers/juice_moves.gd")
const BB := preload("res://tests/helpers/board_builder.gd")
const EPS: float = 0.0005
const FRAME: float = 1.0 / 60.0


## A w x h board of Jade Orbs with the given tokens put on top; 1 or more moves left.
func _orb_board(w: int, h: int, tokens: Dictionary, moves: int = 1, seed_value: int = 1) -> BoardModel:
	var b: BoardModel = BB.blank(w, h, seed_value)
	b.palette = BB.spread_palette()
	b.moves = moves
	for y in range(h):
		for x in range(w):
			BB.put(b, "O", [[x, y]])
	for tok in tokens:
		BB.put(b, String(tok), tokens[tok])
	return b


func _finale_special(steps: Array, nth: int = 0) -> int:
	var seen: int = 0
	for i in range(steps.size()):
		if steps[i].type == "special" and bool(steps[i].get("finale", false)):
			if seen == nth:
				return i
			seen += 1
	return -1


func test_IR162_the_plain_piece_vanishes_in_the_frame_the_rocket_shows() -> void:
	var cell: Vector2i = Vector2i(3, 3)
	var p: Dictionary = PA.finale_plan(func() -> BoardModel:
		var b: BoardModel = R3.board()
		b.moves = 1
		return b, ["rocket_row"], [cell])
	var steps: Array = p.steps
	var i: int = _finale_special(steps)
	assert_gte(i, 0, "the plan has a finale special step")
	if i < 0 or not PA.need(self, "pictures_at"):
		return
	var T: float = R3.starts(steps)[i]
	assert_almost_eq(float(steps[i].get("landing_at", -1.0)), T, EPS, "landing_at is the instant the flight lands = the step's start")
	var pop: Dictionary = steps[i].get("pop_in", {})
	assert_lte(float(pop.get("duration", 9.0)), 0.3 + EPS, "the pop-in lasts at most 0.3 s")
	assert_eq(pop.get("keys", []), [0.0, 1.2, 1.0], "scale 0 -> 1.2 -> 1.0")
	assert_lte(T + float(pop.get("duration", 9.0)), 2.25 + EPS, "the pop-in ends inside the intro")
	var plain_key: String = "plain:%s" % BB.filler_color(3, 3)
	var k: int = 0
	var t: float = T - 0.1
	while t <= T + 0.5:
		var pics: Array = PA.pictures_at(steps, cell, t, p.before)
		assert_lte(pics.size(), 1, "t=%.4f: never two pictures on the cell" % t)
		if t < T - 0.0001:
			assert_eq(PA.keys(pics), [plain_key], "t=%.4f: the plain piece only, before T" % t)
		elif t > T + 0.0001:
			assert_eq(PA.keys(pics), ["rocket_row:"], "t=%.4f: the Rocket only, from T" % t)
		k += 1
		t = T - 0.1 + float(k) * FRAME
	assert_eq(PA.keys(PA.pictures_at(steps, cell, T, p.before)), ["rocket_row:"], "at T itself the Rocket is shown and the plain piece is gone")
	assert_eq(PA.keys(PA.pictures_at(steps, cell, T - 0.0001, p.before)), [plain_key], "a hair before T it is still the plain piece")
	var first: Array = PA.pictures_at(steps, cell, T, p.before)
	if not first.is_empty():
		assert_lte(float(first[0].get("scale", 1.0)), 0.05, "the Rocket's first frame is at scale about 0")
	var later: Array = PA.pictures_at(steps, cell, T + float(pop.get("duration", 0.3)) + 0.01, p.before)
	if not later.is_empty():
		assert_almost_eq(float(later[0].get("scale", 0.0)), 1.0, 0.03, "and 1.0 when the pop-in is over")


func test_IR162_an_orb_and_a_firecracker_keep_their_pictures_and_the_rocket_goes_to_the_one_plain_piece() -> void:
	var p: Dictionary = PA.finale_plan(func() -> BoardModel:
		return _orb_board(5, 5, {"RF": [[0, 0]], "Y": [[3, 3]]}), ["rocket_row"], [])
	var steps: Array = p.steps
	var fires: Array = R3.of_type(p.events, "rocket_fire")
	assert_eq(fires.size(), 1)
	if fires.is_empty() or not PA.need(self, "pictures_at"):
		return
	assert_eq(fires[0].cell, Vector2i(3, 3), "the Rocket's cell is the only plain piece's cell")
	var fire_i: int = PA.step_index(steps, "fire", "rocket_fire")
	assert_gte(fire_i, 0)
	var stop: float = R3.starts(steps)[fire_i] if fire_i >= 0 else 1.0
	var z_orb: Variant = null
	var z_fc: Variant = null
	var t: float = 0.0
	while t < stop - 0.0001:
		var board: Dictionary = PA.board_at(steps, t, p.before)
		var orb: Array = board.get(Vector2i(2, 2), [])
		var fc: Array = board.get(Vector2i(0, 0), [])
		assert_eq(PA.keys(orb), ["orb:"], "t=%.3f: the Orb's picture stays" % t)
		assert_eq(PA.keys(fc), ["firecracker:"], "t=%.3f: the Firecracker's picture stays" % t)
		if not orb.is_empty():
			assert_between(float(orb[0].get("scale", 1.0)), 0.99, 1.03 + EPS, "the Orb keeps its size")
			z_orb = orb[0].get("z", 0) if z_orb == null else z_orb
			assert_eq(orb[0].get("z", 0), z_orb, "and its layer order")
		if not fc.is_empty():
			assert_between(float(fc[0].get("scale", 1.0)), 0.99, 1.03 + EPS, "the Firecracker keeps its size")
			z_fc = fc[0].get("z", 0) if z_fc == null else z_fc
			assert_eq(fc[0].get("z", 0), z_fc, "and its layer order")
		for c in board:
			for pic in board[c]:
				if String(pic.kind).begins_with("rocket"):
					assert_eq(c, Vector2i(3, 3), "t=%.3f: a Rocket picture only on the plain piece's cell" % t)
		if get_fail_count() > 3:
			return
		t += FRAME


func test_IR162_an_edge_launch_shows_outside_the_board_and_no_cell_ever_lists_the_rocket() -> void:
	var p: Dictionary = PA.finale_plan(func() -> BoardModel: return _orb_board(3, 3, {}), ["rocket_row"], [], [1])
	var steps: Array = p.steps
	var i: int = _finale_special(steps)
	assert_gte(i, 0, "an edge launch still has its finale step (the pop-in outside the board)")
	if i < 0 or not PA.need(self, "board_at"):
		return
	var s: Dictionary = steps[i]
	assert_eq(s.get("launch", ""), "edge")
	assert_eq(s.get("cell", Vector2i(0, 0)), Vector2i(-1, -1), "no cell")
	assert_eq(int(s.get("line", -9)), 1)
	var pos: Vector2 = s.get("pop_pos", Vector2(9, 9))
	assert_lte(pos.x, -0.5, "a row Rocket pops in on the left margin, outside the board")
	assert_almost_eq(pos.y, 1.0, 0.01, "level with its row")
	var fire_i: int = PA.step_index(steps, "fire", "rocket_fire")
	assert_gte(fire_i, 0)
	if fire_i >= 0:
		var cells: Dictionary = {}
		for c in steps[fire_i].cells:
			cells[c] = true
		assert_eq(cells.size(), 3, "the beam covers the whole row (3 cells on this board)")
	var plain_before: int = 0
	for c in p.before:
		if p.before[c].kind == "plain":
			plain_before += 1
	assert_eq(plain_before, 0, "precondition: no plain piece on the board")
	var t: float = 0.0
	var end: float = PA.plan_end(steps)
	while t <= end:
		var board: Dictionary = PA.board_at(steps, t, p.before)
		for c in board:
			for pic in board[c]:
				assert_false(String(pic.kind).begins_with("rocket"), "t=%.3f: no board cell lists the Rocket (cell %s)" % [t, c])
		t += FRAME
	# the column variant pops in above its column
	var q: Dictionary = PA.finale_plan(func() -> BoardModel: return _orb_board(3, 3, {}), ["rocket_col"], [], [2])
	var j: int = _finale_special(q.steps)
	if j >= 0:
		var cpos: Vector2 = q.steps[j].get("pop_pos", Vector2(9, 9))
		assert_lte(cpos.y, -0.5, "a column Rocket pops in above the board")
		assert_almost_eq(cpos.x, 2.0, 0.01, "above its column")


func test_IR162_seeds_1_to_200_no_frame_has_two_pictures_on_a_cell_and_no_rocket_stands_on_a_special() -> void:
	if not PA.need(self, "board_at"):
		return
	for s in range(1, 201):
		var p: Dictionary = PA.finale_plan(func() -> BoardModel:
			return _specials_board(s), [], [])
		var finale_cells: Dictionary = {}
		for e in p.events:
			if e.type == "special_created" and bool(e.data.get("finale", false)):
				finale_cells[e.cell] = true
		var end: float = PA.plan_end(p.steps)
		var step_t: float = FRAME if s <= 20 else 0.05   # every frame for the first 20 seeds, every 0.05 s for the rest (speed)
		var t: float = 0.0
		while t <= end:
			var board: Dictionary = PA.board_at(p.steps, t, p.before)
			for c in board:
				assert_lte(board[c].size(), 1, "seed %d t=%.3f: two board pictures on %s" % [s, t, c])
				for pic in board[c]:
					if String(pic.kind).begins_with("rocket"):
						assert_true(finale_cells.has(c), "seed %d t=%.3f: a Rocket stands on %s, which the finale did not place it on" % [s, t, c])
			t += step_t
		if get_fail_count() > 5:
			return


func _specials_board(seed_value: int) -> BoardModel:
	var b: BoardModel = BB.blank(6, 6, seed_value)
	b.palette = BB.spread_palette()
	b.moves = 10
	BB.put(b, "RF", [[0, 0]])
	BB.put(b, "RC", [[5, 0]])
	BB.put(b, "Q", [[5, 5]])
	BB.put(b, "H", [[2, 2]])
	return b


func test_IR162_events_and_coins_equal_the_logic_only_run_and_the_timing_caps_hold() -> void:
	var p: Dictionary = PA.finale_plan(func() -> BoardModel: return _specials_board(7), [], [])
	var logic: BoardModel = _specials_board(7)
	var logic_events: Array[BoardEvent] = MatchResolver.fire_finale(logic)
	assert_eq(JM.sig(p.events), JM.sig(logic_events), "the events equal a logic-only run")
	assert_eq(BoardSnapshot.piece_grid(p.board), BoardSnapshot.piece_grid(logic), "same final board")
	assert_eq(GoalTracker.win_coins(10), 70, "coins unchanged: 20 + 5 x 10")
	var intro: int = PA.step_index(p.steps, "finale_intro")
	assert_gte(intro, 0)
	if intro >= 0:
		var st: Array[float] = R3.starts(p.steps)
		assert_lte(st[intro] + float(p.steps[intro].duration), 2.25 + EPS, "the intro still ends by 2.25 s")
	assert_lte(JM.total(p.steps), 6.0 + EPS, "the whole finale ends by 6.0 s")
