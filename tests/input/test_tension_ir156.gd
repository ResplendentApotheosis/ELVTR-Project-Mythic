# GUT tests for IR-156 (22 Dec 2026, OQ-244 (g)): the tension look while dragging, as two pure functions (the drawing is not tested).
# API (tests/API_CONTRACT.md section 43), file res://src/presentation/tension_view.gd, class TensionView, all static:
#   stretch_offset(d: float) -> float          d up to 0.5: d; then 0.5 + 0.5 * (d - 0.5); capped at 1.1
#   armed_cells(board: BoardModel, from: Vector2i, to: Vector2i, d: float) -> Array[Vector2i]
#       the cells of the specials a lift now would bump (IR-157, IR-158); [] when d < 1.0, when the dragged piece is plain, when the swap is refused;
#       never changes the board.
# Check: run the GUT suite on res://tests/input.
extends GutTest

const NA := preload("res://tests/helpers/new_api.gd")
const BB := preload("res://tests/helpers/board_builder.gd")
const PATH: String = "res://src/presentation/tension_view.gd"


func _offset(d: float) -> float:
	var v: Variant = NA.call_static(self, PATH, "stretch_offset", [d])
	return float(v) if v != null else -999.0


func _armed(board: BoardModel, from: Vector2i, to: Vector2i, d: float) -> Array:
	var r: Variant = NA.call_static(self, PATH, "armed_cells", [board, from, to, d])
	return Array(r) if r is Array else ["MISSING"]


## T1 board of IR-157: row Rocket (4,4), plain (5,4), Firecracker (5,5).
func _board() -> BoardModel:
	var board: BoardModel = BB.blank()
	board.palette = BB.spread_palette()
	BB.put(board, "R-", [[4, 4]])
	BB.put(board, "Y", [[5, 4]])
	BB.put(board, "BF", [[5, 5]])
	return board


func test_IR156_stretch_offset_values() -> void:
	assert_almost_eq(_offset(0.4), 0.4, 0.0001)
	assert_almost_eq(_offset(0.5), 0.5, 0.0001)
	assert_almost_eq(_offset(1.0), 0.75, 0.0001)
	assert_almost_eq(_offset(3.0), 1.1, 0.0001, "capped at 1.1 cells")
	assert_almost_eq(_offset(0.0), 0.0, 0.0001)
	assert_lt(_offset(0.9), 0.9, "slower than the finger past 0.5")


func test_IR156_armed_only_from_1_0_and_cancelled_by_going_back() -> void:
	var board: BoardModel = _board()
	assert_eq(_armed(board, Vector2i(4, 4), Vector2i(5, 4), 1.1), [Vector2i(5, 5)], "the Firecracker touching L glows")
	assert_eq(_armed(board, Vector2i(4, 4), Vector2i(5, 4), 0.9), [], "between 0.5 and 1.0 nothing glows")
	assert_eq(_armed(board, Vector2i(4, 4), Vector2i(5, 4), 1.1), [Vector2i(5, 5)], "armed again")
	assert_eq(_armed(board, Vector2i(4, 4), Vector2i(5, 4), 1.0), [Vector2i(5, 5)], "1.0 exactly arms")
	assert_eq(_armed(board, Vector2i(4, 4), Vector2i(5, 4), 0.3), [])


func test_IR156_orb_is_not_armed_plain_piece_arms_nothing_and_the_board_is_untouched() -> void:
	var orb: BoardModel = _board()
	BB.put(orb, ".", [[5, 5]])
	BB.put(orb, "O", [[5, 5]])
	assert_eq(_armed(orb, Vector2i(4, 4), Vector2i(5, 4), 1.2), [], "a Jade Orb is immune")
	var plain: BoardModel = _board()
	assert_eq(_armed(plain, Vector2i(5, 4), Vector2i(4, 4), 1.2), [], "a plain piece dragged: nothing armed")
	var before: String = BB.snapshot(plain)
	_armed(plain, Vector2i(4, 4), Vector2i(5, 4), 1.2)
	assert_eq(BB.snapshot(plain), before, "armed_cells changes nothing on the board")


func test_IR156_a_refused_swap_arms_nothing() -> void:
	var covered: BoardModel = _board()
	covered.set_overlay(5, 4, "OB03", 1)
	assert_eq(_armed(covered, Vector2i(4, 4), Vector2i(5, 4), 1.2), [], "the target is locked under moss: refused")
	var edge: BoardModel = _board()
	BB.put(edge, "R-", [[8, 4]])
	assert_eq(_armed(edge, Vector2i(8, 4), Vector2i(9, 4), 1.2), [], "past the board edge")


func test_IR156_only_one_crane_is_armed() -> void:
	var board: BoardModel = BB.blank()
	board.palette = BB.spread_palette()
	BB.put(board, "BC", [[4, 4], [3, 3], [3, 5]])
	BB.put(board, "Y", [[3, 4]])
	assert_eq(_armed(board, Vector2i(4, 4), Vector2i(3, 4), 1.2), [Vector2i(3, 5)], "IR-158: one Crane, the lower one")
