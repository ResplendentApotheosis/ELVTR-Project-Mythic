# GUT tests for IR-131 (juice pass): pieces fall while effects are still playing; no stretch of more than 0.05 s where
# nothing moves; a piece never falls through a cell still shown. Presentation only; events equal a logic-only run.
# Check: run the GUT suite on res://tests/presentation.
extends GutTest

const JM := preload("res://tests/helpers/juice_moves.gd")
const BB := preload("res://tests/helpers/board_builder.gd")
const EV := preload("res://tests/helpers/event_utils.gd")
const EPS: float = 0.0001


## Every fall starts after the clear step that cleared a cell its pieces pass through (a piece never falls through a shown piece).
func _no_fall_through_shown_pieces(steps: Array) -> void:
	var st: Array[float] = AnimationSteps.start_times(JM._typed(steps))
	for i in range(steps.size()):
		if steps[i].type != "fall":
			continue
		for m in steps[i].moves:
			var x: int = m["from"].x
			for y in range(mini(m["from"].y, m["to"].y), maxi(m["from"].y, m["to"].y) + 1):
				var cell: Vector2i = Vector2i(x, y)
				if cell == m["from"]:
					continue
				var latest: int = -1
				for j in range(i):
					if steps[j].type == "clear" and steps[j].cells.has(cell):
						latest = j
				if latest >= 0:
					assert_gte(st[i], st[latest] + float(steps[latest].duration) - EPS, "fall %d waits until %s is cleared on screen" % [i, cell])


func test_IR131_rocket_row_fall_starts_before_a_chained_crane_lands() -> void:
	var board: BoardModel = BB.blank()
	board.palette = BB.spread_palette()
	BB.put(board, "R-", [[1, 4]])
	BB.put(board, "YC", [[7, 4]])
	var before: Dictionary = BoardSnapshot.piece_grid(board)
	var events: Array[BoardEvent] = MatchResolver.tap(board, Vector2i(1, 4))
	var steps: Array[Dictionary] = AnimationSteps.build(events, before, board)
	var offs: Array[int] = JM.fire_indexes(steps, "crane_takeoff")
	assert_eq(offs.size(), 1, "the Rocket sets the Crane off")
	var st: Array[float] = AnimationSteps.start_times(steps)
	var first_fall: int = -1
	for i in range(steps.size()):
		if steps[i].type == "fall":
			first_fall = i
			break
	assert_gte(first_fall, 0)
	if offs.is_empty() or first_fall < 0:
		return
	var lands: float = st[offs[0]] + float(steps[offs[0]].duration)
	assert_lt(st[first_fall], lands, "the cleared row's columns fall before the Crane lands")
	_no_fall_through_shown_pieces(steps)


func test_IR131_single_special_taps_have_no_dead_stretch() -> void:
	for id in ["rocket", "firecracker", "crane"]:
		var r: Dictionary = JM.run(id)
		assert_lte(JM.longest_idle(r.steps), 0.05 + EPS, "%s: nothing may stand still for more than 0.05 s" % id)
		_no_fall_through_shown_pieces(r.steps)
		JM.assert_events_unchanged(self, id)


func test_IR131_combos_have_no_dead_stretch_and_keep_the_final_board() -> void:
	for id in ["orb_rocket", "orb_firecracker", "orb_crane", "orb_orb", "crane_crane"]:
		var r: Dictionary = JM.run(id)
		assert_lte(JM.longest_idle(r.steps), 0.05 + EPS, "%s: no dead stretch" % id)
		_no_fall_through_shown_pieces(r.steps)
		JM.assert_events_unchanged(self, id)


func test_IR131_orb_plus_firecracker_falls_start_before_the_last_blast_ends() -> void:
	var r: Dictionary = JM.run("orb_firecracker")
	var blasts: Array[int] = JM.fire_indexes(r.steps, "blast")
	var st: Array[float] = AnimationSteps.start_times(r.steps)
	var last_end: float = 0.0
	for i in blasts:
		last_end = maxf(last_end, st[i] + float(r.steps[i].duration))
	var first_fall: float = INF
	for i in range(r.steps.size()):
		if r.steps[i].type == "fall":
			first_fall = minf(first_fall, st[i])
	assert_lt(first_fall, last_end, "a fall step starts while a blast still plays")


func test_IR131_plain_and_cascade_moves_have_no_dead_stretch() -> void:
	for id in ["plain", "cascade", "invalid"]:
		var r: Dictionary = JM.run(id)
		assert_lte(JM.longest_idle(r.steps), 0.05 + EPS, id)
		_no_fall_through_shown_pieces(r.steps)
