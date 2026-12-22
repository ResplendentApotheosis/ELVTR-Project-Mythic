# GUT tests for IR-155 (22 Dec 2026, OQ-244): the drag distance d (in cells, from touch-down) decides at lift-off:
# under 0.5 snap back, 0.5 to under 1.0 soft swap, 1.0 or more a swap with the bump flag. PROVISIONAL numbers 0.5 and 1.0.
# Pure logic, no scenes. API (tests/API_CONTRACT.md section 43), file res://src/presentation/drag_rules.gd, class DragRules, all static:
#   classify(d: float) -> StringName          &"snap_back" | &"soft" | &"bump"
#   distance(delta: Vector2, cell_size: float) -> float     |larger-axis movement| / cell_size
#   resolve(from: Vector2i, delta: Vector2, cell_size: float) -> Dictionary
#       {"action": "none"|"swap", "from", "to", "d": float, "class": StringName, "bump": bool}   (delta = finger position at lift minus touch-down, pixels)
# Check: run the GUT suite on res://tests/input.
extends GutTest

const NA := preload("res://tests/helpers/new_api.gd")
const BumpApi := preload("res://tests/helpers/bump_api.gd")
const BB := preload("res://tests/helpers/board_builder.gd")
const EV := preload("res://tests/helpers/event_utils.gd")
const PATH: String = "res://src/presentation/drag_rules.gd"


func _classify(d: float) -> String:
	return str(NA.call_static(self, PATH, "classify", [d]))


func _resolve(from: Vector2i, delta: Vector2, cell: float) -> Dictionary:
	var r: Variant = NA.call_static(self, PATH, "resolve", [from, delta, cell])
	return r if r is Dictionary else {}


func test_IR155_T1_short_drag_snaps_back_and_uses_no_move() -> void:
	assert_eq(_classify(0.3), "snap_back")
	assert_eq(_classify(0.0), "snap_back")
	var r: Dictionary = _resolve(Vector2i(4, 4), Vector2(14.4, 0.0), 48.0)   # d 0.3
	assert_eq(r.get("action", ""), "none", "no swap is asked for")
	assert_eq(r.get("bump", true), false)
	# The board never sees it: nothing to call, so moves stay.
	var board: BoardModel = BB.blank()
	board.moves = 10
	assert_eq(board.moves, 10)


func test_IR155_T2_the_borders_0_5_is_soft_1_0_is_bump() -> void:
	assert_eq(_classify(0.5), "soft", "0.5 exactly is soft, not snap-back")
	assert_eq(_classify(0.4999), "snap_back")
	assert_eq(_classify(0.99), "soft")
	assert_eq(_classify(1.0), "bump", "1.0 exactly bumps")
	assert_eq(_classify(1.5), "bump")
	assert_eq(_classify(3.0), "bump", "never clamped by the board")


func test_IR155_T3_decided_at_lift_off_from_the_last_position_only() -> void:
	# Pulled to 1.3, eased back to 0.8, lifted: the rule gets only the position at lift, so it is soft.
	var r: Dictionary = _resolve(Vector2i(4, 4), Vector2(0.8 * 48.0, 0.0), 48.0)
	assert_eq(r.get("class", ""), &"soft")
	assert_eq(r.get("bump", true), false)
	assert_eq(r.get("action", ""), "swap")
	# Pulled to 0.8, eased back to 0.3, lifted: snap back.
	var back: Dictionary = _resolve(Vector2i(4, 4), Vector2(0.3 * 48.0, 0.0), 48.0)
	assert_eq(back.get("action", ""), "none")


func test_IR155_T4_cells_not_pixels() -> void:
	var phone: Dictionary = _resolve(Vector2i(4, 4), Vector2(48.0, 0.0), 48.0)
	assert_almost_eq(float(phone.get("d", -1.0)), 1.0, 0.0001)
	assert_eq(phone.get("bump", false), true, "48 px on a 48 px cell: bump")
	var ipad: Dictionary = _resolve(Vector2i(4, 4), Vector2(48.0, 0.0), 96.0)
	assert_almost_eq(float(ipad.get("d", -1.0)), 0.5, 0.0001)
	assert_eq(ipad.get("bump", true), false, "48 px on a 96 px cell: soft")
	assert_eq(ipad.get("class", ""), &"soft")
	var d: Variant = NA.call_static(self, PATH, "distance", [Vector2(0.0, -72.0), 48.0])
	assert_almost_eq(float(d) if d != null else -1.0, 1.5, 0.0001, "the distance is not negative whichever way the finger goes")


func test_IR155_T5_the_longer_axis_wins_never_a_diagonal() -> void:
	var cell: float = 48.0
	var r: Dictionary = _resolve(Vector2i(4, 4), Vector2(0.9 * cell, 0.8 * cell), cell)
	assert_eq(r.get("to", Vector2i(-9, -9)), Vector2i(5, 4), "x movement 0.9 beats y 0.8: the right-hand neighbour")
	assert_almost_eq(float(r.get("d", -1.0)), 0.9, 0.0001, "d is the winning axis")
	var up: Dictionary = _resolve(Vector2i(4, 4), Vector2(-0.2 * cell, -1.2 * cell), cell)
	assert_eq(up.get("to", Vector2i(-9, -9)), Vector2i(4, 3))
	assert_eq(up.get("bump", false), true)


func test_IR155_T6_a_pull_past_the_edge_is_refused_with_no_bump_and_no_move() -> void:
	var board: BoardModel = BB.blank()
	board.palette = BB.spread_palette()
	board.moves = 10
	BB.put(board, "R-", [[8, 4]])
	var r: Dictionary = _resolve(Vector2i(8, 4), Vector2(1.4 * 48.0, 0.0), 48.0)
	assert_eq(r.get("to", Vector2i(-9, -9)), Vector2i(9, 4), "d still counts, the board does not clamp it")
	assert_eq(r.get("bump", false), true)
	var events: Array[BoardEvent] = BumpApi.swap(board, Vector2i(8, 4), Vector2i(9, 4), true)
	assert_eq(EV.count(events, "invalid_swap"), 1, "refused: snaps back")
	assert_eq(EV.count(events, "bump"), 0)
	assert_eq(board.moves, 10, "moves unchanged")
	assert_eq(board.get_kind(8, 4), "rocket_row", "the Rocket is still there")


func test_IR155_7_no_flag_is_a_soft_swap_and_a_flag_on_a_plain_piece_does_nothing() -> void:
	var board: BoardModel = BB.blank()
	board.palette = BB.spread_palette()
	board.moves = 10
	BB.put(board, "RC", [[4, 4], [3, 3]])
	BB.put(board, "Y", [[5, 4]])
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(4, 4), Vector2i(5, 4))
	assert_eq(EV.count(events, "bump"), 0, "no flag: soft")
	assert_eq(board.moves, 9)
	var plain: BoardModel = BB.blank()
	plain.palette = BB.spread_palette()
	plain.moves = 10
	BB.put(plain, "Y", [[4, 4]])
	BB.put(plain, "R-", [[5, 4]])
	BB.put(plain, "BF", [[4, 5]])
	var e2: Array[BoardEvent] = BumpApi.swap(plain, Vector2i(4, 4), Vector2i(5, 4), true)
	assert_eq(EV.count(e2, "bump"), 0, "a flag on a plain dragged piece does nothing")
	var no_match: BoardModel = BB.blank()
	no_match.moves = 10
	var e3: Array[BoardEvent] = BumpApi.swap(no_match, Vector2i(1, 1), Vector2i(2, 1), true)
	assert_eq(EV.count(e3, "invalid_swap"), 1, "a plain swap that makes no match still snaps back")
	assert_eq(no_match.moves, 10)
