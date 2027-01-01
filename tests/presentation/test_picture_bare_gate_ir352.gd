# GUT tests for IR-352 (30 Dec 2026, producer's slow-move scan; CHANGED 30 Dec 2026 by IR-367): the empty-cell gate measures what the board DRAWS (PictureTimeline): a cell is drawn when a live picture OR a held picture
# (alpha >= 0.50) covers more than 25 percent of it. A bare run of 0.50 s or more FAILS (0.50 fails, 0.49 passes), and so does a bare run over 2/60 s; the tracker is printed only (it is the old live reading, group a rows
# would fail on it). Exempt: the Orb + Orb whirl, the blast until its refill starts (then 0.50 s only), the finale, dead cells (held floor), Skip, and the closed named list of IR-367 (5a); the lantern is NOT exempt any more.
# Helper: tests/helpers/picture_bare.gd. The gate runs over the IR-232 fuzz set (levels 2,3,6,10,15,18,20,21,25 x seeds 1 to 8 x 60 moves); needs PictureTimeline.held_pictures_at (tests/API_CONTRACT_d.md).
# Check: run this file with -gselect=test_picture_bare_gate_ir352 (about 8 minutes). The full IR-367 rule tests are in test_bare_rules_ir367.gd.
extends GutTest

const PB := preload("res://tests/helpers/picture_bare.gd")
const FP := preload("res://tests/helpers/fuzz_plan.gd")
const JM := preload("res://tests/helpers/juice_moves.gd")
const LEVELS: Array[int] = [2, 3, 6, 10, 15, 18, 20, 21, 25]
const SEEDS: Array[int] = [1, 2, 3, 4, 5, 6, 7, 8]
const MAX_MOVES: int = 60


func test_IR352_2_threshold_0_49_passes_0_50_fails_and_either_reading_fails() -> void:
	assert_false(PB.fails(0.49, 0.2), "0.49 s passes")
	assert_true(PB.fails(0.50, 0.2), "0.50 s fails")
	assert_true(PB.fails(0.6, 0.2), "tracker 0.2 s and pictures 0.6 s fails")
	assert_true(PB.fails(0.2, 0.6), "tracker 0.6 s fails too (the tracker may stay as a second reading)")
	var covered: Array = []
	for i in range(100):
		covered.append(i < 10 or i >= 59)   # 49 frames bare
	assert_almost_eq(PB.runs_of_bare(covered, 0.01)[0], 0.49, 0.0001, "49 frames of 0.01 s are 0.49 s")
	covered = []
	for i in range(100):
		covered.append(i < 10 or i >= 60)   # 50 frames bare
	assert_true(PB.fails(PB.runs_of_bare(covered, 0.01)[0]), "50 frames of 0.01 s fail")
	# IR-367 (5): at 60 fps a run of 2 frames passes, 3 frames fail, 29 frames fail by the 2-frame rule, 30 frames (0.50 s) fail
	assert_false(bool(PB.judge(2).fails), "2/60 s passes")
	assert_false(bool(PB.judge(3).fails), "CHANGED 1 Jan 2027 (IR-382 (4)): 3/60 s passes, the 2-frame fail no longer applies")
	assert_false(bool(PB.judge(29).fails), "CHANGED 1 Jan 2027 (IR-382 (4)): 29 frames (0.483 s) pass, only 0.50 s fails")
	assert_true(bool(PB.judge(30).fails), "30 frames (0.50 s) fail")


func test_IR352_1_L9_seed_7_move_7_cell_5_8_is_bare_under_0_50_s() -> void:
	var m: Dictionary = PB.move_of(9, 7, 7)
	assert_false(m.is_empty(), "L9 seed 7 move 7 exists")
	if m.is_empty():
		return
	var r: Dictionary = PB.of_move(m)
	var bare: float = PB.bare_of(r, Vector2i(5, 8))
	print("IR352 L9 seed 7 move 7 cell (5,8): bare %.2f s, live_bare %.2f s (tracker %.2f s) %s" % [bare, float((r.live_by_cell as Dictionary).get(Vector2i(5, 8), 0.0)), float((m.m.by_cell as Dictionary).get(Vector2i(5, 8), 0.0)), r.diffs])
	assert_lt(bare, PB.LIMIT, "cell (5,8) is bare %.2f s by picture (1.9 s before the fixes)" % bare)


func test_IR352_gate_no_playable_cell_is_bare_by_picture_for_0_50_s_or_over_2_frames_over_the_fuzz_set() -> void:
	var bad: Array[String] = []
	var n: int = 0
	var over_target: int = 0
	# CHANGED 1 Jan 2027 (IR-380): the held-picture API is no longer required (no held ghosts); a cleared cell is bare until its filler overlaps it
	for level in LEVELS:
		for sd in SEEDS:
			for m in PB.replay(level, sd, MAX_MOVES):
				if bool(m.win):
					continue   # the finale has its own four checks (IR-242)
				n += 1
				var r: Dictionary = PB.of_move(m)
				var tracker: float = float(m.m.empty)
				var live_worst: float = 0.0
				for c in (r.live_by_cell as Dictionary):
					live_worst = maxf(live_worst, float(r.live_by_cell[c]))
				if live_worst >= PB.TARGET:
					over_target += 1
				for d in (r.diffs as Array):
					print("IR352 %s: %s" % [PB.tag(m), d])
				if PB.fails_move(r):
					var fr: Array[Dictionary] = PB.failing_runs(r)
					bad.append("%s: %.2f s at %s, %d bare frames (%s) (tracker %.2f s, printed only)" % [PB.tag(m), r.worst, str(fr[0].cell), int(fr[0].frames), fr[0].why, tracker])
	print("IR352 measured %d non-win moves; live_bare 0.29 s or more (printed only): %d; failing (bare 0.50 s or over 2 frames): %d" % [n, over_target, bad.size()])
	assert_gt(n, 600, "the fuzz set has hundreds of moves")
	assert_eq(bad.size(), 0, "%d moves with a cell drawn bare 0.50 s or more, or over 2 frames: %s" % [bad.size(), "; ".join(bad.slice(0, 12))])


func test_IR352_5_orb_orb_the_whirl_is_not_measured_and_the_blast_only_from_its_refill_start() -> void:
	# CHANGED 30 Dec 2026 (IR-367 (6), OQ-391 (c) B): the full Orb + Orb checks are in test_bare_rules_ir367.gd; here only the headline.
	var board: BoardModel = JM.board_for("orb_orb", 1)
	board.set_piece(4, 4, "plain", "R")
	board.set_piece(5, 4, "plain", "R")
	board.set_piece(4, 4, "orb", "")
	board.set_piece(5, 4, "orb", "")
	var before: Dictionary = BoardSnapshot.piece_grid(board)
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(4, 4), Vector2i(5, 4))
	var steps: Array[Dictionary] = AnimationSteps.build(events, before, board)
	var r: Dictionary = PB.measure(steps, before, BoardSnapshot.piece_grid(board))
	print("IR352 Orb + Orb: refill start %.2f s, longest bare %.2f s at %s (whirl and blast before the refill excluded)" % [r.refill_start, r.worst, str(r.cell)])
	assert_gt(float(r.refill_start), 0.0, "the plan has a blast and a refill start")
	for run in (r.runs as Array):
		if float(run.from) > 0.15:
			assert_gte(float(run.from), float(r.refill_start) - PB.FRAME, "no run is counted inside the blast before the refill start (run at %s from %.3f s)" % [str(run.cell), run.from])
	assert_false(PB.fails_move(r), "Orb + Orb: no blast cell is bare 0.50 s or more from the refill start: longest %.2f s at %s" % [r.worst, str(r.cell)])
