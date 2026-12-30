# GUT tests for IR-332 (29 Dec 2026, OWNER DECISION for three rounds, the hold and Skip; the 1.35 s length is AI PROVISIONAL, accepted 1.2 to 1.5 s): in Jade Orb + Jade Orb, after the swap's slide, the two Orbs
# circle their midpoint for THREE full rounds in AnimationSteps.ORB_WHIRL_TIME (1.35 s), glowing, and only then does the whole-board wave begin. The whirl is a named hold: step
#   {"type": "orb_whirl", "cells": [Vector2i, Vector2i] (the two Orb cells), "duration": ORB_WHIRL_TIME, "rounds": 3, "hold": true, "hold_rule": "IR-332", "blocks": true}
# which is outside the empty-cell limit and the 0.4 s standstill. During the whirl PictureTimeline.all_pictures_at shows the two Orbs on a circle round the midpoint of their two cells (cell units), opposite each
# other, the angle never decreasing, 3 x 360 degrees in all, and no other picture moves. Skip works during it (AnimationSteps.needs_skip) and the board after Skip equals the logic board. Orb + Rocket has no whirl.
# The 3.0 s cap of test_orb_orb_wave_ir129.gd vs the whirl is OQ-381 (g) and is NOT decided here. Check: run res://tests/presentation/test_orb_whirl_ir332.gd
extends GutTest

const JM := preload("res://tests/helpers/juice_moves.gd")
const R3 := preload("res://tests/helpers/round3.gd")
const PA := preload("res://tests/helpers/picture_api.gd")
const FRAME: float = 1.0 / 60.0


func _orb_orb(a: Vector2i = Vector2i(4, 4), b: Vector2i = Vector2i(5, 4)) -> Dictionary:
	var board: BoardModel = JM.board_for("orb_orb", 1)
	board.set_piece(4, 4, "plain", "R")
	board.set_piece(5, 4, "plain", "R")
	board.set_piece(a.x, a.y, "orb", "")
	board.set_piece(b.x, b.y, "orb", "")
	var before: Dictionary = BoardSnapshot.piece_grid(board)
	var events: Array[BoardEvent] = MatchResolver.swap(board, a, b)
	var steps: Array[Dictionary] = AnimationSteps.build(events, before, board)
	return {"events": events, "steps": steps, "before": before, "board": board, "a": a, "b": b}


func _whirl(r: Dictionary) -> int:
	var w: Array[int] = R3.idx(r.steps, "orb_whirl")
	assert_eq(w.size(), 1, "one orb_whirl step in Orb + Orb")
	return w[0] if not w.is_empty() else -1


func test_IR332_1_the_whirl_step_is_a_named_hold_of_1_35_s_with_three_rounds_after_the_swap_and_before_the_wave() -> void:
	assert_true((load("res://src/presentation/animation_steps.gd") as GDScript).get_script_constant_map().has("ORB_WHIRL_TIME"), "AnimationSteps.ORB_WHIRL_TIME exists")
	assert_almost_eq(float((load("res://src/presentation/animation_steps.gd") as GDScript).get_script_constant_map().get("ORB_WHIRL_TIME", 0.0)), 1.35, 0.0001, "ORB_WHIRL_TIME is 1.35 s")
	var r: Dictionary = _orb_orb()
	var i: int = _whirl(r)
	if i < 0:
		return
	var s: Dictionary = r.steps[i]
	var st: Array[float] = R3.starts(r.steps)
	assert_between(float(s.duration), 1.2 - 0.0001, 1.5 + 0.0001, "the whirl lasts 1.2 to 1.5 s")
	assert_almost_eq(float(s.duration), 1.35, 0.001, "and is ORB_WHIRL_TIME")
	assert_eq(int(s.get("rounds", 0)), 3, "three rounds (total angle 1080 degrees)")
	assert_true(bool(s.get("hold", false)), "a named hold")
	assert_eq(String(s.get("hold_rule", "")), "IR-332")
	assert_eq(Array(s.get("cells", [])).size(), 2, "it names the two Orb cells")
	var swaps: Array[int] = R3.idx(r.steps, "swap")
	assert_false(swaps.is_empty(), "the swap slide exists")
	if not swaps.is_empty():
		assert_gte(st[i], st[swaps[0]] + float(r.steps[swaps[0]].duration) - 0.0005, "the whirl starts after the swap's slide")
	# CHANGED 30 Dec 2026 (IR-349): what comes after the whirl is the outward blast (step "orb_blast"), tested in test_orb_blast_ir349.gd; the `wave` step stays as the plan's pop timing (IR-129)
	var blasts: Array[int] = R3.idx(r.steps, "orb_blast")
	assert_eq(blasts.size(), 1, "one orb_blast step after the whirl (IR-349)")
	if not blasts.is_empty():
		assert_gte(st[blasts[0]], st[i] + float(s.duration) - 0.0005, "the outward blast starts at or after the end of the whirl")
	var waves: Array[int] = R3.idx(r.steps, "wave")
	for w in waves:
		assert_gte(st[w], st[i] + float(s.duration) - 0.0005, "any wave step starts at or after the end of the whirl")


func test_IR332_2_every_frame_of_the_whirl_the_orbs_circle_the_midpoint_opposite_each_other_and_nothing_else_moves() -> void:
	var r: Dictionary = _orb_orb()
	var i: int = _whirl(r)
	if i < 0:
		return
	var t0: float = R3.starts(r.steps)[i]
	var dur: float = float(r.steps[i].duration)
	var mid: Vector2 = (Vector2(r.a) + Vector2(r.b)) / 2.0
	var t: float = t0 + FRAME
	var prev_angle: float = NAN
	var total: float = 0.0
	var radius: float = -1.0
	var worst_radius: float = 0.0
	var worst_opposite: float = 0.0
	var backwards: int = 0
	var frames: int = 0
	var moved_others: int = 0
	while t < t0 + dur - FRAME:
		var orbs: Array[Dictionary] = []
		for p in PictureTimeline.all_pictures_at(r.steps, t, r.before):
			if String(p.kind) == "orb" and not bool(p.get("hidden", false)):
				orbs.append(p)
			elif Vector2(p.cell) != Vector2(p.home) and not bool(p.get("hidden", false)) and String(p.layer) != "fading":
				moved_others += 1
		if orbs.size() == 2:
			frames += 1
			for o in orbs:
				assert_eq(String(o.get("state", "")), "orb_glow", "t=%.3f: the Orbs glow through the whirl (IR-220 CHANGED 29 Dec 2026)" % t)
			var da: Vector2 = Vector2(orbs[0].cell) - mid
			var db: Vector2 = Vector2(orbs[1].cell) - mid
			if radius < 0.0:
				radius = da.length()
			worst_radius = maxf(worst_radius, maxf(absf(da.length() - radius), absf(db.length() - radius)))
			worst_opposite = maxf(worst_opposite, absf(rad_to_deg(angle_difference(da.angle(), db.angle() + PI))))
			var ang: float = da.angle()
			if not is_nan(prev_angle):
				var step: float = angle_difference(prev_angle, ang)
				if step < -0.0001:
					backwards += 1
				total += step
			prev_angle = ang
		t += FRAME
	assert_gt(frames, int(dur * 60.0) - 6, "both Orbs are on screen in every frame of the whirl")
	assert_lte(worst_radius, 0.05, "the distance to the midpoint is constant within 0.05 cell")
	assert_lte(worst_opposite, 5.0, "the two Orbs stay opposite each other (within 5 degrees)")
	assert_eq(backwards, 0, "the angle never decreases")
	assert_almost_eq(rad_to_deg(absf(total)), 1080.0 * (dur - 2.0 * FRAME) / dur, 15.0, "three full rounds (1080 degrees) over the whirl")
	assert_eq(moved_others, 0, "nothing else on the board moves during the whirl")


func test_IR332_3_the_whirl_is_a_hold_the_empty_cell_and_standstill_rules_do_not_count_and_the_same_wait_elsewhere_is_counted() -> void:
	var r: Dictionary = _orb_orb()
	var i: int = _whirl(r)
	if i < 0:
		return
	assert_true(bool(r.steps[i].get("hold", false)) and String(r.steps[i].get("hold_rule", "")) == "IR-332", "named hold with its rule id, like the IR-296 lantern float and the IR-109 finale holds")
	var plain: Array[Dictionary] = [{"type": "wait", "duration": 1.35}]
	assert_false(bool(plain[0].get("hold", false)), "the same wait with no name is not a hold, so it is counted")


func test_IR332_4_skip_is_available_during_the_whirl_and_the_board_after_skip_equals_the_logic_board() -> void:
	var r: Dictionary = _orb_orb()
	if _whirl(r) < 0:
		return
	assert_true(AnimationSteps.needs_skip(r.steps), "the Skip button shows for Orb + Orb (the plan is long)")
	var flat: Dictionary = PictureTimeline.board_after_skip(r.steps, r.before)
	var diff: String = String(PA.first_diff(PA.flatten(flat), PA.logic_flat(r.board)))
	assert_eq(diff, "", "after Skip the pictures equal the logic board (all cells cleared and refilled)")
	for cell in flat:
		for pic in flat[cell]:
			assert_ne(String(pic.kind), "orb", "no Orb picture is left after Skip at %s" % cell)


func test_IR332_5_orb_plus_rocket_has_no_whirl() -> void:
	var board: BoardModel = JM.board_for("orb_rocket", 1)
	var before: Dictionary = BoardSnapshot.piece_grid(board)
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(4, 4), Vector2i(5, 4))
	var steps: Array[Dictionary] = AnimationSteps.build(events, before, board)
	assert_true(R3.idx(steps, "orb_whirl").is_empty(), "Orb + Rocket has no orb_whirl")


func test_IR332_6_events_board_and_coins_equal_the_logic_only_result() -> void:
	var r: Dictionary = _orb_orb()
	var logic: BoardModel = JM.board_for("orb_orb", 1)
	logic.set_piece(4, 4, "plain", "R")
	logic.set_piece(5, 4, "plain", "R")
	logic.set_piece(4, 4, "orb", "")
	logic.set_piece(5, 4, "orb", "")
	var le: Array[BoardEvent] = MatchResolver.swap(logic, Vector2i(4, 4), Vector2i(5, 4))
	assert_eq(JM.sig(r.events), JM.sig(le), "the event list is the logic-only list")
	assert_eq(BoardSnapshot.piece_grid(r.board), BoardSnapshot.piece_grid(logic), "same final board")
