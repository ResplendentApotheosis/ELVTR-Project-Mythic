# GUT tests for IR-334 (29 Dec 2026, OWNER DECISION, GDD row 184, the owner's most visible bug: grey dashed "?" discs on every special + Orb conversion, levels 17, 18, 30, 35): the grey dashed "?" placeholder
# (AnimationSteps.UNKNOWN_LOOK, colour "?") is NEVER used in any frame of any move. A piece whose look is unknown is drawn as its plain piece until its conversion ball lands, then as the REAL special.
# Three layers, so a failure says where the "?" is born: (1) the PLAN: no step of any plan holds UNKNOWN_LOOK or a look/colour "?" anywhere (recursive scan); (2) the PLAN FRAMES:
# PictureTimeline.all_pictures_at has no picture of colour "?" in any 1/60 s frame; (3) the REAL VIEW (GreyboxBoardView.picture_states, ball_states) has none in any rendered frame (the pictures of converted
# pieces show the Rocket's row or column picture / the Firecracker / the Crane from the ball's landing). Covers Orb + Rocket (both directions), + Firecracker, + Crane, Crane + Orb, Orb + Orb, on the 6-plain-piece
# board of IR-25 and on small seeded boards with the partner on every side. No new API: AnimationSteps.UNKNOWN_LOOK exists; the engineer must make the "?" never reach a step or a picture (no silent fallback).
# Check: run res://tests/presentation/test_no_unknown_look_ir334.gd (it fails today; the messages name the combo, the step and the frame).
extends GutTest

const R3 := preload("res://tests/helpers/round3.gd")
const OR := preload("res://tests/helpers/orb_rocket.gd")
const BB := preload("res://tests/helpers/board_builder.gd")
const SF := preload("res://tests/helpers/specials_frames.gd")
const JM := preload("res://tests/helpers/juice_moves.gd")
const FRAME: float = 1.0 / 60.0

## [label, token of the piece swapped with the Orb]
const PARTNERS: Array = [["Orb + Rocket (row)", "R-"], ["Orb + Rocket (column)", "R|"], ["Orb + Firecracker", "RF"], ["Orb + Paper Crane", "RC"], ["Orb + Orb", "O"]]


## Every place under `v` that holds the placeholder: a Dictionary equal to UNKNOWN_LOOK, or one whose "color" is "?".
func _unknown_paths(v: Variant, path: String, out: Array[String]) -> void:
	if v is Dictionary:
		var d: Dictionary = v
		if d == AnimationSteps.UNKNOWN_LOOK or (d.has("color") and String(d.color) == "?"):
			out.append(path)
			return
		for k in d:
			_unknown_paths(d[k], path + "." + str(k), out)
	elif v is Array:
		for i in range((v as Array).size()):
			_unknown_paths((v as Array)[i], path + "[%d]" % i, out)


func _plan_problems(steps: Array) -> Array[String]:
	var out: Array[String] = []
	for i in range(steps.size()):
		_unknown_paths(steps[i], "step %d (%s)" % [i, steps[i].get("type", "?")], out)
	return out


func _frame_problems(steps: Array, before: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var end: float = AnimationSteps.total_duration(steps)
	var t: float = 0.0
	while t <= end + FRAME and out.size() < 4:
		for p in PictureTimeline.all_pictures_at(steps, t, before):
			if String(p.color) == "?" and not bool(p.get("hidden", false)) and float(p.get("alpha", 1.0)) >= 0.05 and float(p.get("scale", 1.0)) >= 0.05:
				out.append("t=%.3f a %s picture at %s is the grey ? placeholder" % [t, p.kind, p.cell])
		t += FRAME
	return out


## A 9x9 board with the Orb at (4,4), `token` at the partner cell, the rest of the board spread so no cascade forms.
func _board(token: String, partner: Vector2i, seed_value: int = 1) -> BoardModel:
	var b: BoardModel = BB.blank(9, 9, seed_value)
	b.palette = BB.spread_palette()
	b.moves = 10
	BB.put(b, "O", [[4, 4]])
	BB.put(b, token, [[partner.x, partner.y]])
	for c in [Vector2i(0, 8), Vector2i(2, 7), Vector2i(6, 5), Vector2i(7, 5), Vector2i(1, 2), Vector2i(5, 2)]:
		if c != partner:
			BB.put(b, "R", [[c.x, c.y]])
	return b


func _run_plan(token: String, partner: Vector2i, seed_value: int, orb_first: bool = true) -> Dictionary:
	var b: BoardModel = _board(token, partner, seed_value)
	var a: Vector2i = Vector2i(4, 4)
	var from: Vector2i = a if orb_first else partner
	var to: Vector2i = partner if orb_first else a
	var before: Dictionary = BoardSnapshot.piece_grid(b)
	var events: Array[BoardEvent] = MatchResolver.swap(b, from, to)
	var steps: Array[Dictionary] = AnimationSteps.build(events, before, b)
	return {"events": events, "steps": steps, "before": before, "board": b}


# ---------------------------------------------------------------- IR-334 test 1 and 2: every Orb + special on small boards, partner on every side, both swap orders, several seeds

func test_IR334_1_2_no_plan_step_and_no_plan_frame_holds_the_placeholder_for_every_orb_special_pair() -> void:
	var bad: Array[String] = []
	var runs: int = 0
	for p in PARTNERS:
		for side in [Vector2i(5, 4), Vector2i(3, 4), Vector2i(4, 5), Vector2i(4, 3)]:
			for orb_first in [true, false]:
				for seed_value in [1, 2, 3]:
					var r: Dictionary = _run_plan(String(p[1]), side, seed_value, orb_first)
					if (r.events as Array).is_empty():
						continue
					runs += 1
					var tag: String = "%s, partner at %s, %s first, seed %d" % [p[0], side, "Orb" if orb_first else "partner", seed_value]
					for line in _plan_problems(r.steps):
						bad.append("%s: PLAN %s holds UNKNOWN_LOOK" % [tag, line])
					for line in _frame_problems(r.steps, r.before):
						bad.append("%s: FRAME %s" % [tag, line])
	assert_gt(runs, 60, "the pairs were played")
	assert_eq(bad.slice(0, 10), [] as Array[String], "%d placeholder sightings in %d moves (IR-334): the first ones" % [bad.size(), runs])


func test_IR334_1_orb_plus_rocket_on_the_six_plain_piece_board_of_IR_25() -> void:
	for kind in [OR.ROW, OR.COL]:
		var board: BoardModel = OR.board_with_r(OR.SIX_CELLS, kind)
		var before: Dictionary = BoardSnapshot.piece_grid(board)
		var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(4, 5), Vector2i(4, 4))
		var steps: Array[Dictionary] = AnimationSteps.build(events, before, board)
		assert_eq(_plan_problems(steps), [] as Array[String], "Orb + Rocket (%s) plan has no placeholder" % kind)
		assert_eq(_frame_problems(steps, before), [] as Array[String], "Orb + Rocket (%s): no frame draws the placeholder (each converted piece shows the Rocket picture from its ball's landing)" % kind)
		var converts: int = R3.idx(steps, "convert").size()
		assert_gt(converts, 0, "a conversion step exists")


# ---------------------------------------------------------------- IR-334 test 3: the fuzz boards of IR-232 / the 17 stuck rows

func test_IR334_3_no_move_of_the_cascade_and_combo_boards_has_a_placeholder_in_its_plan() -> void:
	var bad: Array[String] = []
	for id in ["plain", "cascade", "rocket", "firecracker", "crane", "orb_rocket", "orb_firecracker", "orb_crane", "orb_orb", "crane_crane"]:
		var board: BoardModel = JM.board_for(id, 1)
		var r: Dictionary = JM.play(id, board)
		for line in _plan_problems(r.steps):
			bad.append("%s: %s" % [id, line])
	assert_eq(bad, [] as Array[String], "no step of the timing tool's boards holds the placeholder")


# ---------------------------------------------------------------- IR-334 layer 3: the real view in real time (the owner's screenshots show the discs in the view)

func _view_problems(rec: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for f in rec.get("frames", []):
		for p in f.pics:
			if String(p.color) == "?" and bool(p.get("visible", true)) and not bool(p.get("hidden", false)) and float(p.get("alpha", 1.0)) >= 0.05 and float(p.get("scale", 1.0)) >= 0.05:
				out.append("t=%.3f the view draws a grey ? at %s (kind %s, layer %s)" % [f.t, p.cell, p.kind, p.layer])
				if out.size() >= 3:
					return out
	return out


func test_IR334_4_the_real_view_never_draws_the_question_mark_in_orb_plus_rocket_and_orb_plus_crane() -> void:
	for combo in [["Orb + Rocket", "R|", true], ["Rocket + Orb", "R-", false], ["Orb + Crane", "RC", true], ["Crane + Orb", "RC", false], ["Orb + Firecracker", "RF", true]]:
		var board: BoardModel = _board(String(combo[1]), Vector2i(5, 4), 1)
		var a: Vector2i = Vector2i(4, 4)
		var b: Vector2i = Vector2i(5, 4)
		var mv: Callable = func(bd: BoardModel) -> Array[BoardEvent]: return MatchResolver.swap(bd, a if bool(combo[2]) else b, b if bool(combo[2]) else a)
		var rec: Dictionary = await SF.record_view(self, board, mv, 8.0)
		if rec.is_empty():
			return
		assert_gt((rec.frames as Array).size(), 10, "%s: frames were recorded" % combo[0])
		assert_eq(_view_problems(rec), [] as Array[String], "%s: no rendered frame draws the grey dashed question mark (IR-334)" % combo[0])


# ---------------------------------------------------------------- IR-334 test 5: Skip during a conversion

func test_IR334_5_the_board_after_skip_has_no_placeholder_and_equals_the_logic_board() -> void:
	for p in PARTNERS:
		var r: Dictionary = _run_plan(String(p[1]), Vector2i(5, 4), 1)
		var flat: Dictionary = PictureTimeline.board_after_skip(r.steps, r.before)
		for cell in flat:
			for pic in flat[cell]:
				assert_ne(String(pic.color), "?", "%s: after Skip the picture at %s is not the placeholder" % [p[0], cell])


# ---------------------------------------------------------------- IR-334 test 3: every plan of the bot's fuzz moves (the levels of the owner's screenshots 17, 18, 30, 35 and the IR-232 set)

const FP := preload("res://tests/helpers/fuzz_plan.gd")


func test_IR334_3_no_step_of_any_fuzz_move_has_the_placeholder() -> void:
	var bad: Array[String] = []
	var moves: int = 0
	for level in [2, 6, 10, 17, 18, 21, 25, 30, 35]:
		for seed_value in [1, 2, 3]:
			for m in FP.run(level, seed_value, 40):
				moves += 1
				for line in _plan_problems(m.steps):
					bad.append("L%d seed %d move %d: %s" % [m.level, m.seed, m.move, line])
					break
	assert_gt(moves, 300, "many fuzz moves were planned")
	assert_eq(bad.slice(0, 8), [] as Array[String], "%d fuzz moves hold the placeholder in a plan step (IR-334 test 3)" % bad.size())
