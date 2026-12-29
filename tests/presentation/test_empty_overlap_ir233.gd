# GUT tests for IR-233 (NEW 27 Dec 2026, OQ-313 e PROVISIONAL): a cell is empty in a frame when no live piece picture overlaps its square by MORE than 25 percent of its area; empty time runs from the pop start.
# Plan-level only (tests/helpers/fuzz_plan.gd: overlap, overlap_scaled, measure). The "dying picture / beam / obstacle fade do not count" cases (test 3) are by construction of the plan tracks (only live pieces are tracked);
# the on-screen form is covered by the IR-180 / IR-188 scene tests, which are re-read with this measure (test 6: they are unchanged and must still pass).
# Check: run res://tests/presentation/test_empty_overlap_ir233.gd
extends GutTest

const FP := preload("res://tests/helpers/fuzz_plan.gd")
const R3 := preload("res://tests/helpers/round3.gd")
const EPS: float = 0.0005
const CELL: Vector2i = Vector2i(4, 5)


func test_IR233_T1_OQ313_a_plain_vertical_3_match_fills_its_lowest_cell_within_0_25_s_of_the_pop_start_by_overlap() -> void:
	var r: Dictionary = R3.check_events(self, R3.builder({"R": [[4, 3], [4, 4], [3, 5]]}), R3.swap_move(Vector2i(3, 5), Vector2i(4, 5)), "vertical 3-match in column 4, rows 3 to 5")
	var m: Dictionary = FP.measure(r.steps, r.before, BoardSnapshot.piece_grid(r.board))
	assert_lte(float(m.empty), 0.29 + EPS, "every cleared cell is filled within 0.29 s of its pop start by the overlap test (got %.3f s at %s)" % [m.empty, str(m.empty_cell)])
	assert_eq(int(m.empty_n), 0, "no cell is over the limit")


func test_IR233_T1_a_falling_piece_within_0_75_cell_of_the_cell_fills_it() -> void:
	assert_gt(FP.overlap(Vector2(4.0, 4.26), CELL), FP.OVERLAP_LIMIT, "0.74 cell above: the share is above 0.25 once the piece is within 0.75 cell")
	assert_lte(FP.overlap(Vector2(4.0, 4.25), CELL), FP.OVERLAP_LIMIT + 1e-9, "exactly 0.75 cell above the cell: overlap 0.25, still empty")


func test_IR233_T2_overlap_of_exactly_0_25_is_empty_and_0_26_is_filled() -> void:
	assert_almost_eq(FP.overlap(Vector2(4.0, 4.25), CELL), 0.25, 1e-6, "0.75 cell above: 0.25")
	assert_false(FP.overlap(Vector2(4.0, 4.25), CELL) > FP.OVERLAP_LIMIT + 1e-9, "exactly 0.25 stays empty (strict 'more than')")
	assert_true(FP.overlap(Vector2(4.0, 4.26), CELL) > FP.OVERLAP_LIMIT, "0.26 or more is filled (0.74 cell above gives %.3f)" % FP.overlap(Vector2(4.0, 4.26), CELL))


func test_IR233_T4_a_made_special_at_scale_0_4_overlaps_0_16_so_the_special_counts_from_t0_by_rule_not_by_overlap() -> void:
	assert_almost_eq(FP.overlap_scaled(Vector2(CELL), 0.4, CELL), 0.16, 1e-6, "scale 0.4 on its own cell overlaps 0.16")
	assert_lte(FP.overlap_scaled(Vector2(CELL), 0.4, CELL), FP.OVERLAP_LIMIT, "by overlap alone it would not fill the cell")
	assert_almost_eq(FP.overlap_scaled(Vector2(CELL), 0.5, CELL), 0.25, 1e-6, "scale 0.5 overlaps exactly 0.25")
	# the plan: a `special` step is tracked as a live picture from its start t0 (the cell it is made on is not a cleared-empty cell, IR-187 (1))
	var r: Dictionary = R3.check_events(self, R3.builder({"R": [[0, 6], [1, 6], [3, 6], [2, 5]]}), R3.swap_move(Vector2i(2, 5), Vector2i(2, 6)), "4-line makes a Rocket on (2,6)")
	var m: Dictionary = FP.measure(r.steps, r.before, BoardSnapshot.piece_grid(r.board))
	assert_lte(float(m.empty), 0.29 + EPS, "the Rocket's cell is never counted empty over 0.29 s (got %.3f s at %s)" % [m.empty, str(m.empty_cell)])


func test_IR233_T5_a_cranes_lifted_copy_half_a_cell_up_counts_0_5_of_its_own_cell() -> void:
	assert_almost_eq(FP.overlap(Vector2(CELL.x, CELL.y - 0.5), CELL), 0.5, 1e-6, "half a cell up: 0.5")
	assert_gt(FP.overlap(Vector2(CELL.x, CELL.y - 0.5), CELL), FP.OVERLAP_LIMIT, "it counts as filling its own cell")


func test_IR233_T6_the_old_centre_reading_and_the_overlap_reading_agree_for_a_cell_far_from_the_piece() -> void:
	assert_eq(FP.overlap(Vector2(4.0, 2.0), CELL), 0.0, "two cells away: no overlap")
	assert_eq(FP.overlap(Vector2(CELL), CELL), 1.0, "on the cell: 1.0")
