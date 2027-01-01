# GUT tests for IR-383 (owner chat 1 Jan 2027, item 2; OQ-406 default): Jade Orb + Rocket. The first `rocket_fire` starts at most 0.40 s after the end of the conversion step (the last converted Rocket has grown
# to full size: its ball landing + the growth, IR-187), something always moves in that time (no 0.25 s still stretch), fires stay lowest then left-most 0.08 s apart, the final board is the logic-only result.
# Seeds 1 to 8 on level 2 (real level board) and on a plain 9x9 board. PRESENTATION ONLY. No new API; the test reads the plan (AnimationSteps.build).
# Check: run this file with -gselect=test_orb_rocket_gap_ir383.
extends GutTest

const BB := preload("res://tests/helpers/board_builder.gd")
const FH := preload("res://tests/helpers/flow_h.gd")
const JM := preload("res://tests/helpers/juice_moves.gd")
const GAP_MAX: float = 0.40
const STILL_MAX: float = 0.25
const EPS: float = 0.0006
const LEVEL2: String = "res://levels/level_002.json"
const ROCKETS3: Array = [[1, 6], [4, 3], [7, 2]]
const ROCKETS12: Array = [[0, 0], [2, 0], [4, 0], [6, 0], [8, 0], [0, 2], [2, 2], [6, 2], [8, 2], [0, 6], [2, 6], [8, 8]]


func _plain(seed_value: int, cells: Array) -> BoardModel:
	var b: BoardModel = BB.blank(9, 9, seed_value)
	b.palette = BB.spread_palette()
	b.moves = 10
	BB.put(b, "R", cells)
	BB.put(b, "O", [[4, 4]])
	BB.put(b, "R|", [[5, 4]])
	return b


## Level 2's board with an Orb at (4,4), a Rocket at (5,4) and R pieces at the first playable free cells of `cells`. {} when the layout does not fit.
func _level2(seed_value: int, cells: Array) -> BoardModel:
	var att: LevelAttempt = LevelLoader.load_file(LEVEL2, {"seed": seed_value})
	var b: BoardModel = att.board
	b.auto_shuffle = false
	for c in [[4, 4], [5, 4]]:
		if not _free(b, c[0], c[1]):
			return null
	BB.put(b, "O", [[4, 4]])
	BB.put(b, "R|", [[5, 4]])
	var put: Array = []
	for c in cells:
		if _free(b, c[0], c[1]):
			put.append(c)
	BB.put(b, "R", put)
	return b


func _free(b: BoardModel, x: int, y: int) -> bool:
	return b.is_playable(x, y) and b.content_id(x, y) == "" and b.overlay_id(x, y) == "" and b.underlay_id(x, y) == ""


func _play(b: BoardModel) -> Dictionary:
	var before: Dictionary = BoardSnapshot.piece_grid(b)
	var events: Array[BoardEvent] = MatchResolver.swap(b, Vector2i(4, 4), Vector2i(5, 4))
	var steps: Array[Dictionary] = AnimationSteps.build(events, before, b)
	return {"events": events, "steps": steps, "before": before, "board": b}


## {"convert_end", "fire0", "fires": Array[int] of the converted Rockets' fire steps, "starts"}; convert_end = the last converted Rocket's visible_from + its growth (IR-187).
func _times(steps: Array[Dictionary]) -> Dictionary:
	var st: Array[float] = AnimationSteps.start_times(steps)
	var fires: Array[int] = []
	var conv_end: float = 0.0
	for i in range(steps.size()):
		var s: Dictionary = steps[i]
		if String(s.type) == "fire" and String(s.get("name", "")) == "rocket_fire" and bool(s.get("from_slot", false)):
			fires.append(i)
			conv_end = maxf(conv_end, float(s.get("visible_from", 0.0)) + float(AnimationSteps.POP_IN))
	for i in range(steps.size()):
		if String(steps[i].type) == "pop_in":
			conv_end = maxf(conv_end, st[i] + float(steps[i].duration))
	return {"convert_end": conv_end, "fire0": st[fires[0]] if not fires.is_empty() else -1.0, "fires": fires, "starts": st}


func _check(label: String, b: BoardModel, expect_fires: int) -> void:
	if b == null:
		return
	var r: Dictionary = _play(b)
	var t: Dictionary = _times(r.steps)
	assert_gte((t.fires as Array).size(), 1, "%s: converted Rockets fire from their slots" % label)
	if (t.fires as Array).is_empty():
		return
	if expect_fires > 0:
		assert_eq((t.fires as Array).size(), expect_fires, "%s: %d converted Rockets" % [label, expect_fires])
	var gap: float = float(t.fire0) - float(t.convert_end)
	print("IR-383 %s: conversion end %.3f s, first rocket_fire %.3f s, gap %.3f s" % [label, float(t.convert_end), float(t.fire0), gap])
	assert_lte(gap, GAP_MAX + EPS, "%s: first rocket_fire starts %.3f s after the conversion ends (at most 0.40 s)" % [label, gap])
	var still: float = FH.still_run(r.steps, r.before, float(t.convert_end), float(t.fire0))
	assert_lte(still, STILL_MAX + EPS, "%s: nothing moves for %.3f s between the conversion and the first fire (at most 0.25 s)" % [label, still])
	var starts: Array[float] = t.starts
	var fires: Array = t.fires
	for k in range(1, fires.size()):
		assert_lte(starts[fires[k]] - starts[fires[k - 1]], 0.08 + EPS, "%s: fire %d follows fire %d by at most 0.08 s (IR-140)" % [label, k, k - 1])


func test_IR383_1_level_2_orb_plus_rocket_three_converted_seeds_1_to_8() -> void:
	for sd in range(1, 9):
		_check("L2 seed %d" % sd, _level2(sd, ROCKETS3), 0)


func test_IR383_1_plain_board_orb_plus_rocket_three_converted_seeds_1_to_8() -> void:
	for sd in range(1, 9):
		_check("plain seed %d" % sd, _plain(sd, ROCKETS3), 3)


func test_IR383_4_twelve_converted_rockets_keep_the_gap_and_the_08_spacing() -> void:
	for sd in range(1, 9):
		_check("plain12 seed %d" % sd, _plain(sd, ROCKETS12), 12)
		_check("L2x12 seed %d" % sd, _level2(sd, ROCKETS12), 0)


func _gap_fails(gap: float) -> bool:
	return gap > GAP_MAX + EPS


func test_IR383_2_the_checker_fails_the_bug_build_gap_and_a_0_5_s_seam() -> void:
	assert_true(_gap_fails(1.0) and _gap_fails(1.3), "the 1.0 to 1.3 s of the bug build fail")
	assert_false(_gap_fails(0.40), "0.40 s passes")
	var r: Dictionary = _play(_plain(1, ROCKETS3))
	var t: Dictionary = _times(r.steps)
	var real_gap: float = float(t.fire0) - float(t.convert_end)
	assert_true(_gap_fails(real_gap + 0.5) or real_gap < -0.09, "the same move with 0.5 s added to the first fire (test seam) fails: real gap %.3f s" % real_gap)


func test_IR383_3_events_and_final_board_equal_the_logic_only_result() -> void:
	var a: BoardModel = _plain(3, ROCKETS3)
	var c: BoardModel = _plain(3, ROCKETS3)
	var logic: Array[BoardEvent] = MatchResolver.swap(c, Vector2i(4, 4), Vector2i(5, 4))
	var r: Dictionary = _play(a)
	assert_eq(JM.sig(r.events), JM.sig(logic), "the plan build does not change the events")
	assert_eq(BoardSnapshot.piece_grid(a), BoardSnapshot.piece_grid(c), "same final board")


## IR-383 (1): on the BUILT scene (real frames) nothing may stand still for more than 0.25 s between the conversion and the first fire, and the first fire may not come later than 0.40 s after the conversion:
## the owner saw a frozen board of 1.0 to 1.3 s there. Plan times come from the queue's own plan; the frames are the real ones (1/60 s). The 3 percent idle pulse of a primed Rocket is not motion.
func test_IR383_scene_the_built_board_never_stands_still_over_0_25_s_from_the_conversion_to_the_first_fire() -> void:
	var R10 := load("res://tests/helpers/round10.gd")
	for sd in [1, 2, 3]:
		var b: BoardModel = _plain(sd, ROCKETS12 if sd == 3 else ROCKETS3)
		var s: Dictionary = R10.scene_on(self, b)
		var rec: Dictionary = await FH.record(self, s, func(bd: BoardModel) -> Array[BoardEvent]: return MatchResolver.swap(bd, Vector2i(4, 4), Vector2i(5, 4)), 8.0)
		var plan: Array[Dictionary] = []
		plan.assign(rec.steps)
		assert_gt(plan.size(), 0, "seed %d: the queue built a plan" % sd)
		if plan.is_empty():
			continue
		var t: Dictionary = _times(plan)
		var from_t: float = float(t.convert_end)
		var to_t: float = float(t.fire0) + 0.45
		var run_from: float = -1.0
		var worst: float = 0.0
		for f in rec.frames:
			if float(f.t) < from_t or float(f.t) > to_t:
				continue
			if bool(f.moving):
				run_from = -1.0
			else:
				if run_from < 0.0:
					run_from = float(f.t)
				worst = maxf(worst, float(f.t) - run_from)
		print("IR-383 scene seed %d: conversion end %.3f s, first fire %.3f s, longest still stretch %.3f s" % [sd, from_t, float(t.fire0), worst])
		assert_lte(worst, STILL_MAX + 0.03, "seed %d: the board stands still %.3f s between the conversion and the first Rocket (at most 0.25 s)" % [sd, worst])
		assert_lte(float(t.fire0) - from_t, GAP_MAX + EPS, "seed %d: the first fire starts within 0.40 s of the conversion" % sd)


func _many(n: int) -> Array:
	var out: Array = []
	for y in range(9):
		for x in range(9):
			if (x + y) % 2 == 0 and not (y == 4 and (x == 4 or x == 5)) and out.size() < n:
				out.append([x, y])
	return out


func test_IR383_4_forty_converted_rockets_still_fire_within_0_40_s_of_the_conversion() -> void:
	for sd in [1, 2]:
		_check("plain40 seed %d" % sd, _plain(sd, _many(40)), 0)
		_check("L2x40 seed %d" % sd, _level2(sd, _many(40)), 0)
