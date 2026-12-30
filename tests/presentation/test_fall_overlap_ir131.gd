# GUT tests for IR-131 (juice pass; CHANGED 26 Dec 2026 by IR-224/IR-223): pieces fall while effects are still playing, starting at their cell's pop start (0 to 1/60 s later, never before); no stretch of more than 0.05 s where
# nothing moves; a falling picture may share a cell with a dying picture, never with a live one. Presentation only; events equal a logic-only run.
# Check: run the GUT suite on res://tests/presentation.
extends GutTest

const JM := preload("res://tests/helpers/juice_moves.gd")
const BB := preload("res://tests/helpers/board_builder.gd")
const EV := preload("res://tests/helpers/event_utils.gd")
const P := preload("res://tests/helpers/p2p4.gd")
const PA := preload("res://tests/helpers/picture_api.gd")
const EPS: float = 0.0001


## CHANGED 26 Dec 2026 (IR-131 NOTE and rewritten first test, IR-223, IR-224): "cleared on screen" means the cell's pop has STARTED. For every falling or spawning piece: 0 <= fall start - the latest pop start on its path (and destination) <= 1/60 s
## (so it never starts before a cell on its path starts popping and never later than pop start + 0.12 s); a falling picture may share a cell with a DYING picture, never with a live one: the plan never holds two LIVE standing pictures in one cell.
func _no_fall_through_shown_pieces(steps: Array, before: Dictionary = {}, check_pop: bool = true) -> void:
	# check_pop is false for Orb + Orb only: IR-349 (30 Dec 2026) starts each refill piece BLAST_REFILL_LAG (0.25 s) after its old piece began to leave, so IR-224 / IR-131 start-at-pop does not apply there
	var sv: Dictionary = P.start_versus_pop(steps) if check_pop else {"violators": [], "checked": 0}
	assert_eq(P.violators_text(sv), "", "every fall starts 0 to one frame after the pop start that emptied the cell it waits for (so never later than pop start + 0.12 s)")
	if not before.is_empty() and P.need(self, "res://src/presentation/picture_timeline.gd", "all_pictures_at"):
		var end: float = PA.plan_end(steps)
		var t: float = 0.0
		while t <= end:
			var seen: Dictionary = {}
			for p in P.NA.script("res://src/presentation/picture_timeline.gd").call("all_pictures_at", steps, t, before):
				if String(p.get("layer", "")) != "standing" or bool(p.get("hidden", false)) or bool(p.get("on_fade_layer", false)):
					continue
				var c: Vector2i = Vector2i(roundi((p.cell as Vector2).x), roundi((p.cell as Vector2).y))
				assert_false(seen.has(c), "t=%.3f: two live pieces stand in %s" % [t, c])
				seen[c] = true
			t += 1.0 / 30.0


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
	_no_fall_through_shown_pieces(steps, before)


func test_IR131_single_special_taps_have_no_dead_stretch() -> void:
	for id in ["rocket", "firecracker", "crane"]:
		var r: Dictionary = JM.run(id)
		assert_lte(JM.longest_idle(r.steps), 0.05 + EPS, "%s: nothing may stand still for more than 0.05 s" % id)
		_no_fall_through_shown_pieces(r.steps, r.get("before", {}))
		JM.assert_events_unchanged(self, id)


## NOTE 27 Dec 2026 (IR-224 test 14, owner decision): in Crane + Crane each slot refills from its own take-off frame; the checks below (fall start 0 to one frame after the pop start, which for a slot is the take-off, no two live pictures in a cell) hold for that too. Slot timing itself: test_fall_at_pop_ir224.gd T14.
func test_IR131_combos_have_no_dead_stretch_and_keep_the_final_board() -> void:
	for id in ["orb_rocket", "orb_firecracker", "orb_crane", "orb_orb", "crane_crane"]:
		var r: Dictionary = JM.run(id)
		assert_lte(JM.longest_idle(r.steps), 0.05 + EPS, "%s: no dead stretch" % id)
		_no_fall_through_shown_pieces(r.steps, r.get("before", {}), id != "orb_orb")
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
		_no_fall_through_shown_pieces(r.steps, r.get("before", {}))
