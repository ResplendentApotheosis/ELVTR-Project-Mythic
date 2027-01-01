# GUT tests for IR-387 (owner chat 1 Jan 2027, item 6): Crane + Firecracker. The Crane carries the Firecracker, lands, hits its target, and ONE 3x3 blast is DRAWN centred on the landing cell from the landing frame
# for at least 0.20 s; exactly one blast event at the landing cell (count 1); the 3x3 pieces lose their pictures within 2 frames of the blast reaching them. The owner has never seen the effect, so a build that never shows it FAILS.
# NEW API (tests/API_CONTRACT_h.md H6): PictureTimeline.blast_pictures_at(steps, t, before) -> Array[{cell: Vector2i, cells: Array[Vector2i]}] (the blast pictures drawn at plan time t).
# Report: reports/timing/crane_firecracker_case.txt (level, seed, move, landing cell, blast count, cleared count, screenshot path), written by the engineer. Check: run with -gselect=test_crane_firecracker_ir387.
extends GutTest

const BB := preload("res://tests/helpers/board_builder.gd")
const FH := preload("res://tests/helpers/flow_h.gd")
const JM := preload("res://tests/helpers/juice_moves.gd")
const FRAME: float = 1.0 / 60.0
const EPS: float = 0.0006
const BLAST_MIN: float = 0.20


## The IR-137 board plus three more brambles around the target, so the blast clears several obstacle targets: Crane (2,6), Firecracker (2,7), brambles at (6,2), (5,2), (7,2), (6,3).
func _board() -> BoardModel:
	var b: BoardModel = BB.blank()
	b.palette = BB.spread_palette()
	b.moves = 10
	BB.put(b, "RC", [[2, 6]])
	BB.put(b, "YF", [[2, 7]])
	for c in [[6, 2], [5, 2], [7, 2], [6, 3]]:
		b.add_content("OB02", c[0], c[1], 1)
	b.goals = ["OB02"]
	return b


func _play() -> Dictionary:
	var b: BoardModel = _board()
	var before: Dictionary = BoardSnapshot.piece_grid(b)
	var events: Array[BoardEvent] = MatchResolver.swap(b, Vector2i(2, 7), Vector2i(2, 6))
	var steps: Array[Dictionary] = AnimationSteps.build(events, before, b)
	return {"events": events, "steps": steps, "before": before, "board": b}


func _blast_pictures(steps: Array, t: float, before: Dictionary) -> Array:
	var s: GDScript = load("res://src/presentation/picture_timeline.gd")
	for m in s.get_script_method_list():
		if String(m.name) == "blast_pictures_at":
			return s.call("blast_pictures_at", steps, t, before)
	fail_test("missing API: PictureTimeline.blast_pictures_at (tests/API_CONTRACT_h.md H6)")
	return []


func _landing(events: Array) -> Vector2i:
	for e in events:
		if e.type == "crane_landing":
			return e.cell
	return Vector2i(-9, -9)


func _blast_step(steps: Array) -> int:
	for i in range(steps.size()):
		if String(steps[i].type) == "fire" and String(steps[i].get("name", "")) == "blast":
			return i
	return -1


func test_IR387_2_exactly_one_blast_event_at_the_landing_cell() -> void:
	var r: Dictionary = _play()
	var land: Vector2i = _landing(r.events)
	assert_ne(land, Vector2i(-9, -9), "the Crane lands")
	var blasts: Array = []
	for e in r.events:
		if e.type == "blast":
			blasts.append(e.cell)
	assert_eq(blasts.size(), 1, "one blast event (IR-17: not a double blast), got %d" % blasts.size())
	if blasts.size() == 1:
		assert_eq(blasts[0], land, "the blast is at the landing cell")
	var steps: Array[Dictionary] = r.steps
	var n_fire: int = 0
	for s in steps:
		if String(s.type) == "fire" and String(s.get("name", "")) == "blast":
			n_fire += 1
			assert_eq(s.cell, land, "the blast fire step is on the landing cell")
	assert_eq(n_fire, 1, "one blast step in the plan")


func test_IR387_1_the_blast_picture_is_drawn_centred_on_the_landing_cell_for_at_least_0_20_s_after_the_landing() -> void:
	var r: Dictionary = _play()
	var land: Vector2i = _landing(r.events)
	var bi: int = _blast_step(r.steps)
	assert_gt(bi, -1, "a blast step exists")
	if bi < 0:
		return
	var st: Array[float] = AnimationSteps.start_times(r.steps)
	var t_blast: float = st[bi]
	var landing_end: float = 0.0
	for i in range(bi):
		var ty: String = String(r.steps[i].type)
		if (ty == "fire" and String(r.steps[i].get("name", "")) == "crane_landing") or ty == "hit" or ty == "obstacle_cleared":
			landing_end = maxf(landing_end, st[i] + float(r.steps[i].duration))
	assert_lte(t_blast - landing_end, 0.10 + EPS, "the blast starts in the landing frame or right after the landing (no dead pause)")
	var drawn_frames: int = 0
	var t: float = t_blast
	while t < t_blast + BLAST_MIN - FRAME * 0.5:
		var pics: Array = _blast_pictures(r.steps, t, r.before)
		var here: int = 0
		for p in pics:
			if p.cell == land:
				here += 1
		assert_eq(here, 1, "t=%.3f: exactly one blast picture centred on the landing cell %s (count 1)" % [t, str(land)])
		if here == 1:
			drawn_frames += 1
		t += FRAME
	assert_gte(drawn_frames, int(BLAST_MIN / FRAME) - 1, "the blast is drawn for its whole 0.20 s (%d frames)" % drawn_frames)
	for p in _blast_pictures(r.steps, t_blast + 0.5, r.before):
		fail_test("a blast picture is still drawn 0.5 s after the blast started")
		break


func test_IR387_1_the_3x3_cells_lose_their_pictures_within_2_frames_of_the_blast_reaching_them() -> void:
	var r: Dictionary = _play()
	var land: Vector2i = _landing(r.events)
	var bi: int = _blast_step(r.steps)
	if bi < 0:
		fail_test("no blast step")
		return
	var st: Array[float] = AnimationSteps.start_times(r.steps)
	var t_blast: float = st[bi] + float(r.steps[bi].get("swell", 0.0))
	var checked: int = 0
	for dx in range(-1, 2):
		for dy in range(-1, 2):
			var c: Vector2i = land + Vector2i(dx, dy)
			if not r.before.has(c) or c == land:
				continue
			var old: Array[Dictionary] = PictureTimeline.pictures_at(r.steps, c, maxf(st[bi] - FRAME, 0.0), r.before)
			if old.is_empty():
				continue
			checked += 1
			var later: Array[Dictionary] = PictureTimeline.pictures_at(r.steps, c, t_blast + 2.0 * FRAME + 0.001 + float(r.steps[bi].get("blast_delay", 0.0)), r.before)
			for p in later:
				assert_false(String(p.kind) == String(old[0].kind) and String(p.color) == String(old[0].color) and not bool(p.get("hidden", false)), "%s: the old picture is still drawn 2 frames after the blast reached it" % str(c))
	assert_gt(checked, 3, "the 3x3 holds several pieces")


func test_IR387_3_a_plan_without_the_blast_picture_fails_the_visibility_check() -> void:
	var r: Dictionary = _play()
	var seam: Array[Dictionary] = []
	for s in r.steps:
		if not (String(s.type) == "fire" and String(s.get("name", "")) == "blast"):
			seam.append(s)
	var bi: int = _blast_step(r.steps)
	if bi < 0:
		fail_test("no blast step")
		return
	var st: Array[float] = AnimationSteps.start_times(r.steps)
	var none: bool = true
	for p in _blast_pictures(seam, st[bi] + 0.05, r.before):
		if p.cell == _landing(r.events):
			none = false
	assert_true(none, "with the blast step removed no blast picture is drawn at the landing cell: the check in test 1 would FAIL (3x3 cleared with no blast drawn)")


func test_IR387_events_and_board_equal_the_logic_only_result() -> void:
	var logic: BoardModel = _board()
	var logic_events: Array[BoardEvent] = MatchResolver.swap(logic, Vector2i(2, 7), Vector2i(2, 6))
	var r: Dictionary = _play()
	assert_eq(JM.sig(r.events), JM.sig(logic_events), "the plan build changes nothing")
	assert_eq(BoardSnapshot.piece_grid(r.board), BoardSnapshot.piece_grid(logic), "same final board")


func test_IR387_4_the_case_report_names_level_seed_move_landing_cell_blast_count_1_and_cleared_count() -> void:
	var text: String = FH.report_text("crane_firecracker_case.txt")
	assert_ne(text, "", "reports/timing/crane_firecracker_case.txt exists (the engineer writes it: API_CONTRACT_h.md H5)")
	if text == "":
		return
	var low: String = text.to_lower()
	var re_level: RegEx = RegEx.new()
	re_level.compile("level[ =:]+\\d+")
	var re_seed: RegEx = RegEx.new()
	re_seed.compile("seed[ =:]+\\d+")
	var re_move: RegEx = RegEx.new()
	re_move.compile("move[ =:]+\\d+")
	var re_count: RegEx = RegEx.new()
	re_count.compile("blast count[ =:]+1\\b")
	var re_cleared: RegEx = RegEx.new()
	re_cleared.compile("cleared[a-z ]*[ =:]+\\d+")
	assert_true(re_level.search(low) != null, "it names the level")
	assert_true(re_seed.search(low) != null, "it names the seed")
	assert_true(re_move.search(low) != null, "it names the move number")
	assert_true(re_count.search(low) != null, "it says 'blast count: 1' at the landing cell")
	assert_true(low.contains("landing cell"), "it names the landing cell")
	assert_true(re_cleared.search(low) != null, "it says how many cells the blast cleared")
	assert_true(low.contains("screenshots/"), "it names the screenshot path under screenshots/")
