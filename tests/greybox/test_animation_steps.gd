# GUT tests for AnimationSteps (events -> animation steps). Pure logic. Also IR-16 (a wait before each finale Rocket).
# API: tests/API_CONTRACT.md section 13. Check: run the GUT suite.
extends GutTest

const BB = preload("res://tests/helpers/board_builder.gd")


func _ev(type: String, cells: Array = [], cell: Vector2i = Vector2i(-1, -1)) -> BoardEvent:
	var e: BoardEvent = BoardEvent.new(type)
	for c in cells:
		e.cells.append(c)
	e.cell = cell
	return e


func _types(steps: Array[Dictionary]) -> Array:
	var out: Array = []
	for s in steps:
		out.append(s.type)
	return out


func _build(events: Array[BoardEvent], board: BoardModel = null) -> Array[Dictionary]:
	var b: BoardModel = board if board != null else BB.blank(4, 4)
	return AnimationSteps.build(events, BoardSnapshot.piece_grid(b), b)


func test_empty_events_gives_only_sync() -> void:
	var steps: Array[Dictionary] = _build([] as Array[BoardEvent])
	assert_eq(_types(steps), ["sync"])


func test_steps_follow_event_order_and_match_makes_no_step() -> void:
	var evs: Array[BoardEvent] = [
		_ev("swap", [Vector2i(0, 0), Vector2i(1, 0)]),
		_ev("match", [Vector2i(0, 0)]),
		_ev("clear", [Vector2i(0, 0)]),
		_ev("fall"),
		_ev("refill", [Vector2i(0, 0)]),
	]
	assert_eq(_types(_build(evs)), ["swap", "clear", "fall", "spawn", "sync"])


func test_invalid_swap_step() -> void:
	var evs: Array[BoardEvent] = [_ev("invalid_swap", [Vector2i(0, 0), Vector2i(1, 0)])]
	var steps: Array[Dictionary] = _build(evs)
	assert_eq(_types(steps), ["invalid_swap", "sync"])
	assert_eq(steps[0].duration, AnimationSteps.INVALID_SWAP)


func test_GDD_timings() -> void:
	assert_almost_eq(AnimationSteps.SWAP, 0.12 * AnimationSteps.PACE_FACTOR, 0.0001, "IR-145 / IR-285: the swap slides 0.12 s x1.15 = 0.138 s")
	assert_almost_eq(AnimationSteps.INVALID_SWAP, 0.2 * AnimationSteps.PACE_FACTOR, 0.0001, "IR-285: bounce back 0.2 s x1.15 = 0.23 s")
	assert_eq(AnimationSteps.CLEAR, 0.12)
	assert_eq(AnimationSteps.SPECIAL, 0.25)
	assert_eq(AnimationSteps.BLAST, 0.2)
	# CHANGED 24 Dec 2026 (IR-183 (2), OQ-278): the step is at most 0.05 s, or 0 for one frame (was 0.15).
	assert_true(AnimationSteps.FINALE_GAP == 0.0 or AnimationSteps.FINALE_GAP == 0.05, "FINALE_GAP is 0 or 0.05 (was 0.15)")


func test_IR16_finale_rocket_gets_wait_before_it() -> void:
	var a: BoardEvent = _ev("special_created", [], Vector2i(1, 1))
	a.kind = "rocket_row"
	a.color = "R"
	a.data = {"finale": true}
	var b: BoardEvent = _ev("special_created", [], Vector2i(2, 2))
	b.kind = "rocket_col"
	b.color = "R"
	b.data = {"finale": true}
	var evs: Array[BoardEvent] = [a, _ev("rocket_fire", [Vector2i(1, 1)]), b, _ev("rocket_fire", [Vector2i(2, 2)])]
	assert_eq(_types(_build(evs)), ["wait", "special", "fire", "wait", "special", "fire", "sync"])


func test_ordinary_special_has_no_wait() -> void:
	var a: BoardEvent = _ev("special_created", [], Vector2i(1, 1))
	a.kind = "firecracker"
	a.color = "Y"
	var steps: Array[Dictionary] = _build([a] as Array[BoardEvent])
	assert_eq(_types(steps), ["special", "sync"])
	assert_eq(steps[0].look.kind, "firecracker")
	assert_eq(steps[0].look.color, "Y")


func test_win_and_fail_end_with_outcome_then_sync() -> void:
	for t in ["win", "fail"]:
		var e: BoardEvent = _ev(t)
		e.data = {"moves_left": 2}
		var steps: Array[Dictionary] = _build([e] as Array[BoardEvent])
		assert_eq(_types(steps), ["outcome", "sync"])
		assert_eq(steps[0].name, t)
		assert_eq(steps.back().type, "sync")


func test_hit_and_obstacle_cleared_and_collected_steps() -> void:
	var h: BoardEvent = _ev("hit", [], Vector2i(2, 2))
	h.data = {"layer": "overlay", "id": "OB03", "hp": 0}
	var c: BoardEvent = _ev("obstacle_cleared", [], Vector2i(2, 2))
	c.data = {"id": "OB03"}
	var k: BoardEvent = _ev("collected", [], Vector2i(0, 3))
	k.data = {"item": "OB11"}
	var steps: Array[Dictionary] = _build([h, c, k] as Array[BoardEvent])
	assert_eq(_types(steps), ["hit", "obstacle_cleared", "debris", "collect", "sync"], "IR-133: debris follows a cleared obstacle")
	assert_eq(steps[0].layer, "overlay")
	assert_eq(steps[0].hp, 0)
	assert_eq(steps[3].item, "OB11")


func test_IR121_lantern_lit_becomes_one_light_up_step_not_a_plain_obstacle_cleared() -> void:
	var s: BoardEvent = _ev("lantern_lit", [Vector2i(1, 1)], Vector2i(1, 1))   # CHANGED 25 Dec 2026: shrine_lit is gone (the cart has cart_done)
	assert_eq(_types(_build([s] as Array[BoardEvent])), ["light_up", "sync"])


func test_fire_events_make_fire_steps() -> void:
	var evs: Array[BoardEvent] = [_ev("rocket_fire", [Vector2i(0, 0)]), _ev("orb_fire"), _ev("combo"), _ev("crane_target", [], Vector2i(1, 1)), _ev("blast", [Vector2i(1, 1)], Vector2i(1, 1))]
	assert_eq(_types(_build(evs)), ["fire", "fire", "fire", "fire", "fire", "debris", "sync"], "IR-133: blast adds debris")


func test_unknown_event_makes_no_step() -> void:
	assert_eq(_types(_build([_ev("booster")] as Array[BoardEvent])), ["sync"])


func test_total_duration_adds_steps() -> void:
	var evs: Array[BoardEvent] = [_ev("swap", [Vector2i(0, 0), Vector2i(1, 0)]), _ev("clear", [Vector2i(0, 0)])]
	var steps: Array[Dictionary] = _build(evs)
	assert_almost_eq(AnimationSteps.total_duration(steps), AnimationSteps.SWAP + AnimationSteps.CLEAR, 0.0001)


func test_apply_fall_moves_in_order() -> void:
	var grid: Dictionary = {Vector2i(0, 0): 1, Vector2i(0, 1): 2}
	AnimationSteps.apply_fall(grid, [
		{"from": Vector2i(0, 1), "to": Vector2i(0, 2)},
		{"from": Vector2i(0, 0), "to": Vector2i(0, 1)},
	])
	assert_eq(grid, {Vector2i(0, 2): 2, Vector2i(0, 1): 1})


func test_new_piece_that_stays_gets_its_final_look() -> void:
	var board: BoardModel = BB.from_rows(["R Y", "B G"])
	var before: Dictionary = BoardSnapshot.piece_grid(board)
	var evs: Array[BoardEvent] = [_ev("clear", [Vector2i(0, 0)]), _ev("refill", [Vector2i(0, 0)])]
	var looks: Dictionary = AnimationSteps.new_piece_looks(evs, before, board)
	assert_eq(looks[1].size(), 1)
	assert_eq(looks[1][0].cell, Vector2i(0, 0))
	assert_eq(looks[1][0].look.color, "R", "looks like the cell on the final board")


func test_new_piece_destroyed_before_end_is_unknown() -> void:
	var board: BoardModel = BB.from_rows(["R Y", "B G"])
	board.clear_piece(0, 0)
	var before: Dictionary = BoardSnapshot.piece_grid(BB.from_rows(["R Y", "B G"]))
	var evs: Array[BoardEvent] = [_ev("clear", [Vector2i(0, 0)]), _ev("refill", [Vector2i(0, 0)]), _ev("clear", [Vector2i(0, 0)])]
	var looks: Dictionary = AnimationSteps.new_piece_looks(evs, before, board)
	assert_eq(looks[1][0].look, AnimationSteps.UNKNOWN_LOOK)


func test_new_piece_matched_away_takes_match_colour() -> void:
	var board: BoardModel = BB.from_rows(["R Y", "B G"])
	board.clear_piece(0, 0)
	var before: Dictionary = BoardSnapshot.piece_grid(BB.from_rows(["R Y", "B G"]))
	var m: BoardEvent = _ev("match", [Vector2i(0, 0)])
	m.color = "G"
	var evs: Array[BoardEvent] = [_ev("clear", [Vector2i(0, 0)]), _ev("refill", [Vector2i(0, 0)]), m, _ev("clear", [Vector2i(0, 0)])]
	var looks: Dictionary = AnimationSteps.new_piece_looks(evs, before, board)
	assert_eq(looks[1][0].look.color, "G")


# ---------------------------------------------------------------- refill events carry colours (owner, 28 Nov 2026)
# The three tests above build refill events WITHOUT data.colors: they now check the safe fallback for old/foreign events.

func _refill(cells: Array, colors: Variant = null) -> BoardEvent:
	var e: BoardEvent = _ev("refill", cells)
	if colors != null:
		e.data = {"colors": colors}
	return e


func test_refill_colour_comes_from_the_event() -> void:
	var board: BoardModel = BB.from_rows(["R Y", "B G"])
	var before: Dictionary = BoardSnapshot.piece_grid(board)
	var evs: Array[BoardEvent] = [_ev("clear", [Vector2i(0, 0)]), _refill([Vector2i(0, 0)], ["B"])]
	var looks: Dictionary = AnimationSteps.new_piece_looks(evs, before, board)
	assert_eq(looks[1][0].look.color, "B", "the event's colour wins over the final board's R")
	assert_eq(looks[1][0].look.kind, "plain")


func test_refill_destroyed_later_is_not_unknown_when_the_event_has_colours() -> void:
	var board: BoardModel = BB.from_rows(["R Y", "B G"])
	board.clear_piece(0, 0)
	var before: Dictionary = BoardSnapshot.piece_grid(BB.from_rows(["R Y", "B G"]))
	var evs: Array[BoardEvent] = [_ev("clear", [Vector2i(0, 0)]), _refill([Vector2i(0, 0)], ["Y"]), _ev("clear", [Vector2i(0, 0)])]
	var looks: Dictionary = AnimationSteps.new_piece_looks(evs, before, board)
	assert_ne(looks[1][0].look, AnimationSteps.UNKNOWN_LOOK)
	assert_eq(looks[1][0].look.color, "Y")


func test_refill_several_cells_each_get_their_own_colour() -> void:
	var board: BoardModel = BB.from_rows(["R Y", "B G"])
	board.clear_piece(0, 0)
	board.clear_piece(1, 0)
	var before: Dictionary = BoardSnapshot.piece_grid(BB.from_rows(["R Y", "B G"]))
	var evs: Array[BoardEvent] = [_ev("clear", [Vector2i(0, 0), Vector2i(1, 0)]), _refill([Vector2i(0, 0), Vector2i(1, 0)], ["G", "B"]), _ev("clear", [Vector2i(0, 0), Vector2i(1, 0)])]
	var looks: Dictionary = AnimationSteps.new_piece_looks(evs, before, board)
	assert_eq(looks[1][0].look.color, "G")
	assert_eq(looks[1][1].look.color, "B")


func test_refill_with_colours_of_the_wrong_length_falls_back_safely() -> void:
	var board: BoardModel = BB.from_rows(["R Y", "B G"])
	board.clear_piece(0, 0)
	var before: Dictionary = BoardSnapshot.piece_grid(BB.from_rows(["R Y", "B G"]))
	var evs: Array[BoardEvent] = [_ev("clear", [Vector2i(0, 0)]), _refill([Vector2i(0, 0)], []), _ev("clear", [Vector2i(0, 0)])]
	var looks: Dictionary = AnimationSteps.new_piece_looks(evs, before, board)
	assert_eq(looks[1][0].look, AnimationSteps.UNKNOWN_LOOK, "no usable colour data: the old fallback")


func test_spawn_step_uses_the_refill_colour() -> void:
	var board: BoardModel = BB.from_rows(["R Y", "B G"])
	board.clear_piece(0, 0)
	var evs: Array[BoardEvent] = [_ev("clear", [Vector2i(0, 0)]), _refill([Vector2i(0, 0)], ["B"]), _ev("clear", [Vector2i(0, 0)])]
	var steps: Array[Dictionary] = AnimationSteps.build(evs, BoardSnapshot.piece_grid(BB.from_rows(["R Y", "B G"])), board)
	assert_eq(_types(steps), ["clear", "spawn", "clear", "sync"])
	assert_eq(steps[1].pieces[0].look.color, "B")


func test_real_move_never_gives_a_grey_question_mark_for_a_refill() -> void:
	var board: BoardModel = BB.blank()
	BB.put(board, "RF", [[4, 4]])
	board.moves = 10
	var before: Dictionary = BoardSnapshot.piece_grid(board)
	var events: Array[BoardEvent] = MatchResolver.tap(board, Vector2i(4, 4))
	var looks: Dictionary = AnimationSteps.new_piece_looks(events, before, board)
	var seen: int = 0
	for i in looks:
		if events[i].type != "refill":
			continue
		for p in looks[i]:
			seen += 1
			assert_ne(p.look.color, "?", "refill piece at %s has a real colour" % p.cell)
	assert_gt(seen, 0)


# ---------------------------------------------------------------- set-off specials are lifted, then fire after a wait
# A special cleared by another special's fire is "lifted": it stays drawn, glows 0.25 s, then fires (IR-41, IR-50).

func _clear(cells: Array, source: String = "special") -> BoardEvent:
	var e: BoardEvent = _ev("clear", cells)
	e.source = source
	return e


func _fire(type: String, cell: Vector2i, cells: Array = []) -> BoardEvent:
	return _ev(type, cells, cell)


func _special_board(puts: Array) -> BoardModel:
	var b: BoardModel = BB.blank()
	for p in puts:
		BB.put(b, p[0], [[p[1].x, p[1].y]])
	return b


func _waits(steps: Array[Dictionary]) -> Array:
	var out: Array = []
	for i in range(steps.size()):
		if steps[i].type == "wait":
			out.append(i)
	return out


func _fire_steps(steps: Array[Dictionary], fire_name: String) -> Array:
	var out: Array = []
	for i in range(steps.size()):
		if steps[i].type == "fire" and steps[i].name == fire_name:
			out.append(i)
	return out


func test_lifted_clear_lists_set_off_specials_but_not_plain_or_the_firing_cell() -> void:
	var b: BoardModel = _special_board([["R-", Vector2i(0, 0)], ["RF", Vector2i(3, 0)], ["O", Vector2i(4, 0)], ["GC", Vector2i(5, 0)]])
	var cells: Array = [Vector2i(0, 0), Vector2i(2, 0), Vector2i(3, 0), Vector2i(4, 0), Vector2i(5, 0)]
	var evs: Array[BoardEvent] = [_fire("rocket_fire", Vector2i(0, 0), [Vector2i(0, 0)]), _clear(cells)]
	var steps: Array[Dictionary] = _build(evs, b)
	var clear: Dictionary = steps[_types(steps).find("clear")]
	assert_eq(clear.lifted.size(), 3)
	for c in [Vector2i(3, 0), Vector2i(4, 0), Vector2i(5, 0)]:
		assert_true(clear.lifted.has(c), "special at %s is lifted" % c)
	assert_false(clear.lifted.has(Vector2i(2, 0)), "a plain piece is not lifted")
	assert_false(clear.lifted.has(Vector2i(0, 0)), "the firing special's own cell is not lifted")
	assert_eq(clear.cells.size(), 5, "cells still lists everything")


func test_lifted_combo_swapped_cells_are_not_lifted() -> void:
	var b: BoardModel = _special_board([["R-", Vector2i(0, 0)], ["RF", Vector2i(1, 0)], ["RF", Vector2i(4, 0)]])
	var evs: Array[BoardEvent] = [
		_ev("swap", [Vector2i(0, 0), Vector2i(1, 0)]),
		_fire("combo", Vector2i(1, 0)),
		_clear([Vector2i(0, 0), Vector2i(1, 0), Vector2i(4, 0)], "combo"),
	]
	var steps: Array[Dictionary] = _build(evs, b)
	var clear: Dictionary = steps[_types(steps).find("clear")]
	assert_eq(clear.lifted, [Vector2i(4, 0)], "only the bystander special is lifted, not the two swapped ones")


func test_special_in_a_match_is_not_in_the_clear_but_lifted_by_it() -> void:
	var b: BoardModel = _special_board([["R", Vector2i(1, 0)], ["RF", Vector2i(2, 0)], ["R", Vector2i(3, 0)]])
	var evs: Array[BoardEvent] = [
		_ev("match", [Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0)]),
		_clear([Vector2i(1, 0), Vector2i(3, 0)], "match"),
	]
	var steps: Array[Dictionary] = _build(evs, b)
	var clear: Dictionary = steps[_types(steps).find("clear")]
	assert_false(clear.cells.has(Vector2i(2, 0)), "the special is not in the clear's cells")
	assert_eq(clear.lifted, [Vector2i(2, 0)], "the following clear lifts it")


func test_one_wait_before_the_fire_of_a_lifted_special_none_for_others() -> void:
	var b: BoardModel = _special_board([["R-", Vector2i(0, 0)], ["RF", Vector2i(3, 0)], ["R|", Vector2i(6, 0)]])
	# The Firecracker at (3,0) is lifted. The Rocket at (6,0) fires without being lifted (not in any clear).
	var evs: Array[BoardEvent] = [
		_fire("rocket_fire", Vector2i(0, 0), [Vector2i(0, 0)]),
		_clear([Vector2i(0, 0), Vector2i(3, 0)]),
		_fire("blast", Vector2i(3, 0), [Vector2i(3, 0)]),
		_fire("rocket_fire", Vector2i(6, 0), [Vector2i(6, 0)]),
	]
	var steps: Array[Dictionary] = _build(evs, b)
	# IR-354 (30 Dec 2026): a set-off special already standing on its slot has no 0.25 s hold
	assert_eq(_waits(steps).size(), 0, "IR-354: no wait before a set-off special that was not just made")
	var rocket2: int = _fire_steps(steps, "rocket_fire")[1]
	assert_ne(steps[rocket2 - 1].type, "wait", "no wait before a non-lifted fire")


func test_wait_goes_before_each_kind_of_lifted_fire() -> void:
	var cases: Array = [["RF", "blast"], ["R-", "rocket_fire"], ["R|", "rocket_fire"], ["O", "orb_fire"], ["GC", "crane_takeoff"]]
	for c in cases:
		var cell: Vector2i = Vector2i(3, 0)
		var b: BoardModel = _special_board([["R-", Vector2i(0, 0)], [c[0], cell]])
		var evs: Array[BoardEvent] = [
			_fire("rocket_fire", Vector2i(0, 0), [Vector2i(0, 0)]),
			_clear([Vector2i(0, 0), cell]),
			_fire(c[1], cell, [cell]),
		]
		var steps: Array[Dictionary] = _build(evs, b)
		var i: int = _fire_steps(steps, c[1])[-1]
		var want: int = 1 if c[0] == "GC" else 0   # IR-354 (2): the Crane keeps its reaction wait (IR-151); the others fire with no hold
		assert_eq(String(steps[i - 1].type) == "wait", want == 1, "%s: wait before %s only for the Crane (IR-354, IR-151)" % [c[0], c[1]])
		assert_eq(_waits(steps).size(), want, "%s: waits (IR-354)" % c[0])


func test_two_chained_specials_order() -> void:
	var b: BoardModel = _special_board([["R-", Vector2i(0, 0)], ["RF", Vector2i(3, 0)], ["R|", Vector2i(6, 0)]])
	var evs: Array[BoardEvent] = [
		_fire("rocket_fire", Vector2i(0, 0), [Vector2i(0, 0)]),
		_clear([Vector2i(0, 0), Vector2i(3, 0), Vector2i(6, 0)]),
		_ev("fall"),
		_ev("refill", [Vector2i(0, 0)]),
		_fire("blast", Vector2i(3, 0), [Vector2i(3, 0)]),
		_clear([Vector2i(3, 0)]),
		_ev("fall"),
		_ev("refill", [Vector2i(3, 0)]),
		_fire("rocket_fire", Vector2i(6, 0), [Vector2i(6, 0)]),
	]
	var steps: Array[Dictionary] = _build(evs, b)
	var names: Array = []
	var hops: int = 0
	for s in steps:
		if s.type == "special_bounce":   # IR-142: the hit specials hop; extra look-only steps, not part of the main order
			hops += 1
			continue
		names.append(s.type if s.type != "fire" else "fire:" + s.name)
	assert_eq(names, ["fire:rocket_fire", "clear", "fall", "spawn", "fire:blast", "debris", "clear", "fall", "spawn", "fire:rocket_fire", "sync"])
	assert_gt(hops, 0, "IR-142: the specials hit by the first fire hop")
	assert_eq(steps[1].lifted.size(), 2, "both chained specials are lifted by the first clear")


func test_crane_steps_carry_target_colour_and_durations() -> void:
	var b: BoardModel = _special_board([["GC", Vector2i(2, 2)]])
	var tgt: BoardEvent = _fire("crane_target", Vector2i(5, 5))
	tgt.color = "Y"
	var evs: Array[BoardEvent] = [tgt, _fire("crane_takeoff", Vector2i(2, 2)), _fire("crane_landing", Vector2i(5, 5))]
	var steps: Array[Dictionary] = _build(evs, b)
	assert_eq(steps[0].duration, 0.3, "crane_target")
	assert_eq(steps[1].name, "crane_takeoff")
	assert_eq(steps[1].target, Vector2i(5, 5))
	assert_eq(steps[1].color, "Y")
	assert_almost_eq(float(steps[1].duration), 0.5 * AnimationSteps.PACE_FACTOR, 0.0001, "IR-151 / IR-285: the Crane arc 0.5 s x1.15 = 0.575 s")
	assert_eq(steps[2].name, "crane_landing")
	assert_eq(steps[2].target, Vector2i(5, 5))


func test_crane_with_no_target_carries_minus_one() -> void:
	var b: BoardModel = _special_board([["GC", Vector2i(2, 2)]])
	var evs: Array[BoardEvent] = [_fire("crane_target", Vector2i(-1, -1)), _fire("crane_takeoff", Vector2i(2, 2)), _fire("crane_landing", Vector2i(-1, -1))]
	var steps: Array[Dictionary] = _build(evs, b)
	assert_eq(steps[1].target, Vector2i(-1, -1))
	assert_eq(steps[2].target, Vector2i(-1, -1))


func test_set_off_orb_is_lifted_and_waits_before_orb_fire() -> void:
	var b: BoardModel = _special_board([["R-", Vector2i(0, 0)], ["O", Vector2i(4, 0)]])
	var evs: Array[BoardEvent] = [
		_fire("rocket_fire", Vector2i(0, 0), [Vector2i(0, 0)]),
		_clear([Vector2i(0, 0), Vector2i(4, 0)]),
		_ev("fall"),
		_ev("refill", [Vector2i(0, 0)]),
		_fire("orb_fire", Vector2i(4, 0), [Vector2i(1, 1)]),
	]
	var steps: Array[Dictionary] = _build(evs, b)
	assert_eq(steps[_types(steps).find("clear")].lifted, [Vector2i(4, 0)])
	var i: int = _fire_steps(steps, "orb_fire")[0]
	assert_ne(steps[i - 1].type, "wait", "IR-354: a set-off Orb on its slot has no 0.25 s hold")


func test_orb_plus_orb_does_not_wait_or_ghost() -> void:
	var b: BoardModel = _special_board([["O", Vector2i(1, 0)], ["O", Vector2i(2, 0)]])
	var evs: Array[BoardEvent] = [
		_ev("swap", [Vector2i(1, 0), Vector2i(2, 0)]),
		_fire("combo", Vector2i(2, 0)),
		_clear([Vector2i(1, 0), Vector2i(2, 0), Vector2i(5, 5)], "combo"),
	]
	var steps: Array[Dictionary] = _build(evs, b)
	assert_eq(_waits(steps).size(), 0)
	assert_eq(steps[_types(steps).find("clear")].lifted.size(), 0)


func test_tapped_swapped_or_matched_orb_is_not_ghosted() -> void:
	var b: BoardModel = _special_board([["O", Vector2i(4, 0)]])
	# Tapped: orb_fire at its own cell, then the clear holds that cell.
	var tapped: Array[BoardEvent] = [_fire("orb_fire", Vector2i(4, 0), [Vector2i(1, 1)]), _clear([Vector2i(4, 0), Vector2i(1, 1)], "orb")]
	var s1: Array[Dictionary] = _build(tapped, b)
	assert_eq(s1[_types(s1).find("clear")].lifted.size(), 0, "tapped Orb")
	assert_eq(_waits(s1).size(), 0)
	# Swapped with a plain piece: the Orb is now at (5,0) and fires from there.
	var swapped: Array[BoardEvent] = [_ev("swap", [Vector2i(4, 0), Vector2i(5, 0)]), _fire("orb_fire", Vector2i(5, 0), [Vector2i(1, 1)]), _clear([Vector2i(5, 0), Vector2i(1, 1)], "orb")]
	var s2: Array[Dictionary] = _build(swapped, b)
	assert_eq(s2[_types(s2).find("clear")].lifted.size(), 0, "swapped Orb")
	assert_eq(_waits(s2).size(), 0)
	# Matched: a match event that lists the Orb's cell, then its own orb_fire.
	var matched: Array[BoardEvent] = [_ev("match", [Vector2i(4, 0)]), _fire("orb_fire", Vector2i(4, 0), [Vector2i(1, 1)]), _clear([Vector2i(4, 0), Vector2i(1, 1)], "orb")]
	var s3: Array[Dictionary] = _build(matched, b)
	assert_eq(_waits(s3).size(), 0, "matched Orb")


func test_step_list_ends_with_sync_after_a_chain() -> void:
	var b: BoardModel = _special_board([["R-", Vector2i(0, 0)], ["O", Vector2i(4, 0)]])
	var evs: Array[BoardEvent] = [_fire("rocket_fire", Vector2i(0, 0), [Vector2i(0, 0)]), _clear([Vector2i(0, 0), Vector2i(4, 0)]), _fire("orb_fire", Vector2i(4, 0))]
	var steps: Array[Dictionary] = _build(evs, b)
	assert_eq(steps.back().type, "sync")
	assert_eq(_types(steps).count("sync"), 1)
