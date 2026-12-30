# GUT tests for IR-336 (one continuous move per falling piece) and IR-339 (acceptance for the fall rework), NEW 30 Dec 2026, owner decision in chat. WRITTEN FIRST: they fail today.
# Plan-level only (no window): the bot's moves of tests/helpers/fuzz_plan.gd, records from tests/helpers/fall_records.gd (AnimationSteps.piece_moves, API_CONTRACT_b.md section Q).
# Cells are Vector2i(x, y) with x = COLUMN, y = ROW, as tools/timing prints them. The named cases: L25 seed 4 move 3 (a Rocket empties column 5, six pieces slide in from column 4) and L25 seed 1 move 8 (cell (5,3)).
# Check: run res://tests/presentation/test_fall_rework_ir336.gd (about a minute).
extends GutTest

const FP := preload("res://tests/helpers/fuzz_plan.gd")
const FR := preload("res://tests/helpers/fall_records.gd")
const FRAME: float = 1.0 / 60.0
const EPS: float = 0.0005
const EMPTY_LIMIT: float = 0.29   # IR-287 target
const EMPTY_CELL_MAX: float = 0.50   # IR-338 (1)

var _moves: Array[Dictionary] = []
var _case4: Dictionary = {}   # L25 seed 4 move 3
var _case1: Dictionary = {}   # L25 seed 1 move 8


func before_all() -> void:
	for sd in [1, 4]:
		_moves.append_array(FP.run(25, sd, 20))
	for m in _moves:
		if int(m.seed) == 4 and int(m.move) == 3:
			_case4 = m
		if int(m.seed) == 1 and int(m.move) == 8:
			_case1 = m


func _tag(m: Dictionary) -> String:
	return "L%d seed %d move %d" % [m.level, m.seed, m.move]


## True when record `b` is the SAME piece as record `a` moving again in the same stage (it leaves the cell `a` landed on, after `a` has landed).
func _same_piece_again(a: Dictionary, b: Dictionary, clears: Array[float] = []) -> bool:
	if int(a.stage) != int(b.stage) or a.to != b.from or float(b.start) < float(a.end) - EPS:
		return false
	for c in clears:   # a clear that starts between the two records ends the stage in TIME (a late-indexed step, e.g. a Crane thud fall, can share the stage number with a later stage)
		if c > float(a.start) + EPS and c <= float(b.start) + EPS:
			return false
	return true


## The start times of the plan's `clear` steps.
func _clear_starts(steps: Array) -> Array[float]:
	var out: Array[float] = []
	var starts: Array[float] = AnimationSteps.start_times(steps)
	for i in range(steps.size()):
		if String(steps[i].type) == "clear":
			out.append(starts[i])
	return out


func _final_records(recs: Array[Dictionary], clears: Array[float] = []) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for a in recs:
		var again: bool = false
		for b in recs:
			if a != b and _same_piece_again(a, b, clears):
				again = true
		if not again:
			out.append(a)
	return out


## True when the record's path holds a diagonal step from column 4 into column 5 (an existing piece, or a refill piece that came down column 4 first; the piece may slide on, e.g. on to column 6).
func _is_slide_4_to_5(r: Dictionary) -> bool:
	var legs: Array = r.legs
	for k in range(1, legs.size()):
		if int((legs[k - 1] as Vector2i).x) == 4 and int((legs[k] as Vector2i).x) == 5:
			return true
	return false


## How many diagonal moves from column 4 into column 5 the logic events of the move hold (a count taken from the events, not from the plan).
func _logic_slides_4_to_5(m: Dictionary) -> int:
	var n: int = 0
	for e in m.events:
		if String(e.type) == "fall":
			for mv in e.data.get("moves", []):
				if int(mv.from.x) == 4 and int(mv.to.x) == 5:
					n += 1
	return n


func test_IR339_precondition_the_named_moves_exist() -> void:
	assert_false(_case4.is_empty(), "L25 seed 4 move 3 exists")
	assert_false(_case1.is_empty(), "L25 seed 1 move 8 exists")
	assert_true(FR.has_api("piece_moves"), "AnimationSteps.piece_moves exists (API_CONTRACT_b.md section Q); until then the tests read the old plan and fail on its chained structure")


# ---------------------------------------------------------------- IR-336 test 1 (and IR-339 (1), test 4)
func test_IR336_T1_L25_seed4_move3_each_slide_has_exactly_one_record() -> void:
	if _case4.is_empty():
		fail_test("L25 seed 4 move 3 missing")
		return
	var recs: Array[Dictionary] = FR.records(_case4.steps)
	var slides: Array[Dictionary] = []
	for r in recs:
		if _is_slide_4_to_5(r):
			slides.append(r)
	print("IR-336 T1: %s has %d records, %d slides from column 4 into column 5" % [_tag(_case4), recs.size(), slides.size()])
	assert_eq(slides.size(), _logic_slides_4_to_5(_case4), "every slide the logic makes from column 4 into column 5 (the owner counts six; the logic makes eight diagonal moves, one per piece) has exactly one record")
	var seen: Dictionary = {}
	for r in recs:
		var key: String = "%d|%d|%s|%s" % [r.stage, r.step, str(r.refill), str(r.from)]   # refill pieces of different refill steps in one stage can share the same `from`
		assert_false(seen.has(key), "no second record for the piece that starts at %s in stage %d step %d" % [str(r.from), r.stage, r.step])
		seen[key] = true
	var clears: Array[float] = _clear_starts(_case4.steps)
	for a in recs:
		for b in recs:
			if a != b:
				assert_false(_same_piece_again(a, b, clears), "the piece that lands on %s does not move again in the same stage (%s>%s then %s>%s): a slide then a fall is ONE path" % [str(a.to), str(a.from), str(a.to), str(b.from), str(b.to)])


func test_IR336_T1_every_move_of_L25_seeds_1_and_4_has_one_record_per_piece_per_stage() -> void:
	var bad: Array[String] = []
	for m in _moves:
		var recs: Array[Dictionary] = FR.records(m.steps)
		var clears: Array[float] = _clear_starts(m.steps)
		for a in recs:
			for b in recs:
				if a != b and _same_piece_again(a, b, clears):
					bad.append("%s: %s>%s then %s>%s" % [_tag(m), str(a.from), str(a.to), str(b.from), str(b.to)])
	assert_eq(bad.size(), 0, "no piece has two records in one stage: %d cases, first: %s" % [bad.size(), "; ".join(bad.slice(0, 8))])


# ---------------------------------------------------------------- IR-336 test 2 (every frame: moves, y never decreases, no stop at a joint)
func _tracks(m: Dictionary) -> Dictionary:
	var total: float = AnimationSteps.total_duration(m.steps)
	var tracks: Dictionary = {}   # id -> Array of {"t", "pos"} while the picture is in a moving layer
	var t: float = 0.0
	while t <= total + FRAME:
		for pic in PictureTimeline.all_pictures_at(m.steps, t, m.before):
			if String(pic.layer) == "moving" and not bool(pic.get("on_fade_layer", false)):
				if not tracks.has(pic.id):
					tracks[pic.id] = []
				(tracks[pic.id] as Array).append({"t": t, "pos": pic.cell, "home": Vector2(pic.get("home", pic.cell))})
		t += FRAME
	return tracks


func _frame_problems(m: Dictionary) -> Array[String]:
	var bad: Array[String] = []
	var clears: Array[float] = _clear_starts(m.steps)
	var bounced: Dictionary = {}   # cells of specials knocked by a special_bounce (IR-331): a standing special that goes out and back by up to 0.3 cell is not a falling piece
	for s in m.steps:
		if String(s.type) == "special_bounce":
			bounced[s.cell] = true
	var tracks: Dictionary = _tracks(m)
	for id in tracks:
		var seq: Array = tracks[id]
		var moved: bool = false
		var run_start: float = float((seq[0] as Dictionary).t)
		for k in range(1, seq.size()):
			var a: Dictionary = seq[k - 1]
			var b: Dictionary = seq[k]
			if float(b.t) - float(a.t) > FRAME * 1.5:   # a new run: a later stage (a cascade clear starts in between), which may begin a frame or two after the landing
				var split: bool = false
				for c in clears:
					if c > run_start + FRAME and c <= float(b.t) + FRAME:   # a clear that starts while the piece is in its run (or until its next run begins) ends the stage
						split = true
				if not split and float(b.t) - float(a.t) < 0.10:
					bad.append("%s piece %s: two moving runs only %.3f s apart (a stop at a joint)" % [_tag(m), str(id), float(b.t) - float(a.t)])
				moved = false
				run_start = float(b.t)
				continue
			var d: Vector2 = (b.pos as Vector2) - (a.pos as Vector2)
			var bouncing: bool = bounced.has(Vector2i(b.home)) and ((b.pos as Vector2) - (b.home as Vector2)).length() <= 0.3
			if d.y < -0.000001 and not bouncing:
				bad.append("%s piece %s: y decreases at t=%.3f" % [_tag(m), str(id), b.t])
			if d.length() > 0.000001:
				moved = true
			elif moved and not bouncing:
				bad.append("%s piece %s: zero-movement frame at t=%.3f after it started moving" % [_tag(m), str(id), b.t])
	return bad


func test_IR336_T2_every_piece_moves_in_every_frame_and_its_y_never_decreases_L25_seed4_move3() -> void:
	if _case4.is_empty():
		fail_test("L25 seed 4 move 3 missing")
		return
	var bad: Array[String] = _frame_problems(_case4)
	assert_eq(bad.size(), 0, "sampled every frame: %d problems, first: %s" % [bad.size(), "; ".join(bad.slice(0, 6))])


func test_IR336_T2_every_piece_moves_in_every_frame_and_its_y_never_decreases_L25_seed1_move8() -> void:
	if _case1.is_empty():
		fail_test("L25 seed 1 move 8 missing")
		return
	var bad: Array[String] = _frame_problems(_case1)
	assert_eq(bad.size(), 0, "sampled every frame: %d problems, first: %s" % [bad.size(), "; ".join(bad.slice(0, 6))])


# ---------------------------------------------------------------- IR-336 (4): one squash, at the landing cell only
func test_IR336_4_one_squash_per_piece_at_its_landing_cell_only() -> void:
	var bad: Array[String] = []
	for m in [_case4, _case1]:
		if m.is_empty():
			fail_test("a named move is missing")
			continue
		var finals: Array[Dictionary] = _final_records(FR.records(m.steps), _clear_starts(m.steps))
		var allowed: Dictionary = {}
		for r in finals:
			allowed[r.to] = int(allowed.get(r.to, 0)) + 1
		var count: Dictionary = {}
		for s in m.steps:
			if String(s.type) == "squash":
				for c in s.get("cells", []):
					count[c] = int(count.get(c, 0)) + 1
		for c in count:
			if int(count[c]) > int(allowed.get(c, 0)):
				bad.append("%s: %d squashes on %s but %d pieces come to rest there" % [_tag(m), count[c], str(c), allowed.get(c, 0)])
	assert_eq(bad.size(), 0, "squash only where a piece comes to rest, once per piece: " + "; ".join(bad.slice(0, 6)))


# ---------------------------------------------------------------- IR-338 / IR-339 (3) to (5): the empty limit on the named moves
func test_IR339_T2_L25_seed1_move8_cell_5_3_is_empty_at_most_0_29_s() -> void:
	# IR-232 test 2a (CHANGED 30 Dec 2026): the pointer is to this test. Cell (5,3) = column 5, row 3 (Vector2i(x, y), as the timing tool prints it).
	if _case1.is_empty():
		fail_test("L25 seed 1 move 8 missing")
		return
	var by_cell: Dictionary = _case1.m.by_cell
	var e: float = float(by_cell.get(Vector2i(5, 3), -1.0))
	print("IR-339 T2: %s cell (5,3) empty %.3f s; longest %.3f s at %s" % [_tag(_case1), e, _case1.m.empty, str(_case1.m.empty_cell)])
	assert_gte(e, 0.0, "cell (5,3) is a cleared cell of this move (col 5, row 3)")
	# KNOWN EXCEPTION (owner decision 30 Dec 2026): 0.63 s accepted for now; it must not get worse.
	assert_lt(e, 0.65, "cell (5,3) is empty under 0.65 s (known exception ceiling; got %.3f)" % e)
	if e > EMPTY_LIMIT + EPS:
		pending("known exception, owner decision 30 Dec 2026: L25 seed 1 move 8 cell (5,3) 0.63 s vs 0.29 s target; needs a faster refill fall")


func test_IR339_T3_L25_seed4_move3_every_column_5_cell_is_empty_under_0_50_s() -> void:
	if _case4.is_empty():
		fail_test("L25 seed 4 move 3 missing")
		return
	var worst: float = 0.0
	var by_cell: Dictionary = _case4.m.by_cell
	var lines: Array[String] = []
	for c in by_cell:
		if int((c as Vector2i).x) == 5:
			worst = maxf(worst, float(by_cell[c]))
			lines.append("%s %.3f" % [str(c), by_cell[c]])
	print("IR-339 T3: %s column 5 cells: %s" % [_tag(_case4), ", ".join(lines)])
	assert_gt(lines.size(), 0, "column 5 has cleared cells in this move")
	assert_lt(worst, EMPTY_CELL_MAX, "every column-5 cell is empty under 0.50 s (was 1.91 s); longest %.3f s" % worst)


func test_IR339_T3_the_six_slides_overlap_in_time() -> void:
	# IR-337 test 1: slide k+1 starts before slide k lands, unless its target was vacated only at k's landing.
	if _case4.is_empty():
		fail_test("L25 seed 4 move 3 missing")
		return
	var recs: Array[Dictionary] = FR.records(_case4.steps)
	var slides: Array[Dictionary] = []
	for r in recs:
		if _is_slide_4_to_5(r):
			slides.append(r)
	slides.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.start) < float(b.start))
	assert_eq(slides.size(), _logic_slides_4_to_5(_case4), "all slides from column 4 into column 5")
	for k in range(slides.size() - 1):
		var a: Dictionary = slides[k]
		var b: Dictionary = slides[k + 1]
		if float(b.start) < float(a.end) - EPS:
			continue
		var tf: float = FR.target_free(_case4.steps, _case4.before, b)
		assert_gte(tf, float(a.end) - FRAME - EPS, "slide %s>%s starts at %.3f after slide %s>%s landed (%.3f) only because its target was vacated at %.3f" % [str(b.from), str(b.to), b.start, str(a.from), str(a.to), a.end, tf])


# ---------------------------------------------------------------- IR-339 (7): events, boards, goals and coins equal the logic-only run
func _play(level: int, seed_value: int, n_moves: int, with_plan: bool) -> Dictionary:
	var path: String = "user://zf_fall_rework_save.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	var save: SaveService = SaveService.new(path, func() -> int: return 1000000)
	save.debug_set({"next_level": level, "coins": 1000, "lives": 5, "booster_tutorial_done": ["hoof_tap", "tail_slam", "peach_toss", "feather_fan"]})
	var session: LevelSession = LevelSession.new(LevelLoader.level_path(level), save)
	session.debug_jump_to_level(level)
	var out: Dictionary = {"events": [], "grids": [], "goals": [], "coins": []}
	if not session.start({"pre_boosters": [], "seed": seed_value * 7919 + level}):
		return out
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value * 1000 + level
	var n: int = 0
	while session.state == LevelSession.PLAYING and n < n_moves:
		n += 1
		var move: Dictionary = LevelBot.choose_move(session.attempt, rng)
		if move.is_empty():
			break
		var before: Dictionary = BoardSnapshot.piece_grid(session.board())
		var events: Array[BoardEvent] = session.tap(move.cell) if move.action == "tap" else session.swap(move.from, move.to)
		if events.is_empty():
			break
		if with_plan:
			var steps: Array[Dictionary] = AnimationSteps.build(events, before, session.board(), 0)
			AnimationSteps.retime_finale(steps)
		var sig: Array[String] = []
		for e in events:
			sig.append("%s|%s|%s|%s|%s|%s|%s" % [e.type, str(e.cell), str(e.cells), e.color, e.kind, e.source, var_to_str(e.data)])
		out.events.append(sig)
		out.grids.append(BoardSnapshot.piece_grid(session.board()))
		out.goals.append(session.goal_rows())
		out.coins.append(session.coins())
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	return out


func test_IR339_T7_events_boards_goals_and_coins_equal_the_logic_only_run() -> void:
	for pair in [[25, 4], [25, 1], [20, 3]]:
		var plain: Dictionary = _play(int(pair[0]), int(pair[1]), 15, false)
		var planned: Dictionary = _play(int(pair[0]), int(pair[1]), 15, true)
		assert_gt((plain.events as Array).size(), 0, "L%d seed %d has moves" % [pair[0], pair[1]])
		assert_eq(plain.events, planned.events, "L%d seed %d: events equal logic-only" % [pair[0], pair[1]])
		assert_eq(plain.grids, planned.grids, "L%d seed %d: boards equal logic-only" % [pair[0], pair[1]])
		assert_eq(plain.goals, planned.goals, "L%d seed %d: goals equal logic-only" % [pair[0], pair[1]])
		assert_eq(plain.coins, planned.coins, "L%d seed %d: coins equal logic-only" % [pair[0], pair[1]])


func test_IR339_T7_the_plans_last_sync_step_is_the_logic_board_for_every_move() -> void:
	var bad: Array[String] = []
	for m in _moves:
		var grid: Dictionary = {}
		for s in m.steps:
			if String(s.type) == "sync":
				grid = s.grid
		if grid != BoardSnapshot.piece_grid(m.after_board):
			bad.append(_tag(m))
	assert_eq(bad.size(), 0, "the plan ends on the logic board: " + "; ".join(bad.slice(0, 8)))
