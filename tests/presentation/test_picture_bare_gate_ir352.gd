# GUT tests for IR-352 (30 Dec 2026, producer's slow-move scan): the empty-cell gate measures what the board draws (PictureTimeline), not only the tracker. A playable cell with no live picture for 0.50 s or more FAILS
# (0.50 fails, 0.49 passes), whatever the tracker says; both readings are printed when they differ by more than 0.1 s. Exempt (closed list): the lantern float wait, the Orb + Orb whirl, the finale, cells the logic leaves empty, Skip.
# The Orb + Orb blast is NOT exempt (OQ-387 f option A). Helper: tests/helpers/picture_bare.gd. The gate runs over the IR-232 fuzz set (levels 2,3,6,10,15,18,20,21,25 x seeds 1 to 8 x 60 moves) and FAILS today.
# Check: run this file with -gselect=test_picture_bare_gate_ir352 (about 5 minutes).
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


func test_IR352_1_L9_seed_7_move_7_cell_5_8_is_bare_under_0_50_s() -> void:
	var m: Dictionary = PB.move_of(9, 7, 7)
	assert_false(m.is_empty(), "L9 seed 7 move 7 exists")
	if m.is_empty():
		return
	var r: Dictionary = PB.of_move(m)
	var bare: float = PB.bare_of(r, Vector2i(5, 8))
	print("IR352 L9 seed 7 move 7 cell (5,8): pictures %.2f s (tracker %.2f s) %s" % [bare, float((m.m.by_cell as Dictionary).get(Vector2i(5, 8), 0.0)), r.diffs])
	assert_lt(bare, PB.LIMIT, "cell (5,8) is bare %.2f s by picture (1.9 s before the fixes)" % bare)


func test_IR352_gate_no_playable_cell_is_bare_by_picture_for_0_50_s_over_the_fuzz_set() -> void:
	var bad: Array[String] = []
	var n: int = 0
	var over_target: int = 0
	for level in LEVELS:
		for sd in SEEDS:
			for m in PB.replay(level, sd, MAX_MOVES):
				if bool(m.win):
					continue   # the finale has its own four checks (IR-242)
				n += 1
				var r: Dictionary = PB.of_move(m)
				var tracker: float = float(m.m.empty)
				if float(r.worst) >= PB.TARGET:
					over_target += 1
				for d in (r.diffs as Array):
					print("IR352 %s: %s" % [PB.tag(m), d])
				if PB.fails(float(r.worst), tracker):
					bad.append("%s: %.2f s at %s (tracker %.2f s)" % [PB.tag(m), r.worst, str(r.cell), tracker])
	print("IR352 measured %d non-win moves; bare 0.29 s or more (printed only): %d; failing: %d" % [n, over_target, bad.size()])
	assert_gt(n, 600, "the fuzz set has hundreds of moves")
	assert_eq(bad.size(), 0, "%d moves with a cell bare 0.50 s or more by picture: %s" % [bad.size(), "; ".join(bad.slice(0, 12))])


func test_IR352_5_orb_orb_every_cell_of_the_blast_is_bare_under_0_50_s_from_its_own_clearing() -> void:
	var board: BoardModel = JM.board_for("orb_orb", 1)
	board.set_piece(4, 4, "plain", "R")
	board.set_piece(5, 4, "plain", "R")
	board.set_piece(4, 4, "orb", "")
	board.set_piece(5, 4, "orb", "")
	var before: Dictionary = BoardSnapshot.piece_grid(board)
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(4, 4), Vector2i(5, 4))
	var steps: Array[Dictionary] = AnimationSteps.build(events, before, board)
	var r: Dictionary = PB.measure(steps, before, BoardSnapshot.piece_grid(board))
	print("IR352 Orb + Orb: longest bare %.2f s at %s from %.2f s (whirl excluded)" % [r.worst, str(r.cell), r.from])
	assert_lt(float(r.worst), PB.LIMIT, "Orb + Orb: the blast is measured (OQ-387 f A): longest bare %.2f s at %s" % [r.worst, str(r.cell)])
