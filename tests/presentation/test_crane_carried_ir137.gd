# GUT tests for IR-137: a special carried by a Crane stays visible for the whole flight; the Crane lands and clears its target
# first, and only then does the carried special fire at the landing cell. Presentation only (events and board unchanged).
# NEW API (tests/API_CONTRACT.md section 41.3):
#   AnimationSteps.carried_at(step: Dictionary, t: float) -> Dictionary   for a "crane_takeoff" step, t seconds after its take-off
#       (0..duration): {"kind": "none"|"rocket"|"firecracker", "visible": bool, "pos": Vector2 (cell units, on the step's curve)}.
#       carried "none" -> visible false. pos at t=0 is `from`, at t=duration is `to`.
#   Plan order: landing end <= fire start, and fire start - landing end <= 0.10 s. The "landing end" is the end of the last of the
#   Crane's crane_landing / hit / obstacle_cleared steps that come before the fire step.
# Check: run the GUT suite on res://tests/presentation.
extends GutTest

const JM := preload("res://tests/helpers/juice_moves.gd")
const BB := preload("res://tests/helpers/board_builder.gd")
const NA := preload("res://tests/helpers/new_api.gd")
const AS_PATH: String = "res://src/presentation/animation_steps.gd"
const EPS: float = 0.0001


func _board(carried_token: String) -> BoardModel:
	var board: BoardModel = BB.blank()
	board.palette = BB.spread_palette()
	board.moves = 10
	BB.put(board, "RC", [[2, 6]])
	BB.put(board, carried_token, [[2, 7]])
	board.add_content("OB02", 6, 2, 1)
	board.goals = ["OB02"]
	return board


func _plan(carried_token: String) -> Dictionary:
	var board: BoardModel = _board(carried_token)
	var logic_board: BoardModel = _board(carried_token)
	var logic: Array[BoardEvent] = MatchResolver.swap(logic_board, Vector2i(2, 7), Vector2i(2, 6))
	var before: Dictionary = BoardSnapshot.piece_grid(board)
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(2, 7), Vector2i(2, 6))
	var sig: String = JM.sig(events)
	var steps: Array[Dictionary] = AnimationSteps.build(events, before, board)
	return {"steps": steps, "events": events, "sig": sig, "sig_after": JM.sig(events), "logic_sig": JM.sig(logic),
		"board": board, "logic_board": logic_board}


var _api_failed: bool = false


func _carried(step: Dictionary, t: float) -> Dictionary:
	if not NA.has_fn(AS_PATH, "carried_at"):
		if not _api_failed:
			_api_failed = true
			fail_test("missing API: AnimationSteps.carried_at (API_CONTRACT.md section 41.3)")
		return {}
	var r: Variant = NA.script(AS_PATH).call("carried_at", step, t)
	return r if r is Dictionary else {}


## Checks the drawing and the order for one carried special. fire_name = "blast" or "rocket_fire".
func _check(carried_token: String, kind: String, fire_name: String) -> void:
	var p: Dictionary = _plan(carried_token)
	assert_eq(p.sig_after, p.sig, "building the plan does not change the events")
	assert_eq(p.sig, p.logic_sig, "events equal a logic-only run")
	assert_eq(BoardSnapshot.piece_grid(p.board), BoardSnapshot.piece_grid(p.logic_board), "same final board")
	var steps: Array[Dictionary] = p.steps
	var starts: Array[float] = AnimationSteps.start_times(steps)
	var offs: Array[int] = JM.fire_indexes(steps, "crane_takeoff")
	assert_eq(offs.size(), 1)
	if offs.is_empty():
		return
	var off: Dictionary = steps[offs[0]]
	assert_eq(String(off.carried), kind)
	# (1) drawn for the whole flight, on the curve
	var dur: float = float(off.duration)
	for k in range(0, 11):
		var t: float = dur * float(k) / 10.0
		var c: Dictionary = _carried(off, t)
		assert_eq(String(c.get("kind", "")), kind, "the carried %s is drawn at %.2f s of the flight" % [kind, t])
		assert_true(bool(c.get("visible", false)), "visible at %.2f s" % t)
	assert_eq(_carried(off, 0.0).get("pos", Vector2(-9, -9)), Vector2(off.from), "it starts on the Crane's cell")
	assert_eq(_carried(off, dur).get("pos", Vector2(-9, -9)), Vector2(off.to), "and ends at the landing cell")
	# (2) landing first, then the fire step
	var fire_idx: int = -1
	for i in range(steps.size()):
		if steps[i].type == "fire" and steps[i].name == fire_name:
			fire_idx = i
			break
	assert_gt(fire_idx, -1, "a %s step exists" % fire_name)
	if fire_idx < 0:
		return
	assert_eq(steps[fire_idx].cell, Vector2i(6, 2), "it fires at the landing cell")
	var landing_end: float = -1.0
	for i in range(offs[0] + 1, fire_idx):
		var is_landing: bool = (steps[i].type == "fire" and steps[i].name == "crane_landing") or steps[i].type == "hit" or steps[i].type == "obstacle_cleared"
		if is_landing:
			landing_end = maxf(landing_end, starts[i] + float(steps[i].duration))
	assert_gt(landing_end, 0.0, "a landing, hit and removal come before the fire step")
	assert_gte(starts[fire_idx], landing_end - EPS, "the %s starts at or after the landing step ends" % fire_name)
	assert_lte(starts[fire_idx] - landing_end, 0.10 + EPS, "with no dead pause")
	assert_lte(AnimationSteps.total_duration(steps), 3.0 + EPS)


func test_IR137_crane_plus_firecracker_stays_visible_lands_first_then_blasts() -> void:
	_check("YF", "firecracker", "blast")


func test_IR137_crane_plus_rocket_stays_visible_lands_first_then_the_row_fires() -> void:
	_check("Y-", "rocket", "rocket_fire")
	var steps: Array[Dictionary] = _plan("Y-").steps
	for s in steps:
		if s.type == "fire" and s.name == "rocket_fire":
			assert_eq(s.direction, "row", "along row 2 as IR-93 decides")


func test_IR137_a_plain_crane_carries_nothing_and_adds_no_fire_step() -> void:
	var r: Dictionary = JM.run("crane")
	for s in r.steps:
		if s.type == "fire" and s.name == "crane_takeoff":
			assert_eq(String(s.carried), "none")
			assert_false(bool(_carried(s, 0.0).get("visible", true)), "nothing carried, nothing drawn")
	assert_eq(JM.fire_indexes(r.steps, "blast").size() + JM.fire_indexes(r.steps, "rocket_fire").size(), 0, "no fire step is added")


func test_IR137_crane_plus_jade_orb_and_crane_plus_crane_draw_no_carried_picture() -> void:
	for id in ["orb_crane", "crane_crane"]:
		var r: Dictionary = JM.run(id)
		JM.assert_events_unchanged(self, id)
		var offs: Array[int] = JM.fire_indexes(r.steps, "crane_takeoff")
		assert_false(offs.is_empty(), id)
		for i in offs:
			assert_eq(String(r.steps[i].carried), "none", id)
			assert_false(bool(_carried(r.steps[i], float(r.steps[i].duration) * 0.5).get("visible", true)), "%s: no carried picture" % id)
		assert_eq(JM.fire_indexes(r.steps, "blast").size() + JM.fire_indexes(r.steps, "rocket_fire").size(), 0, "%s: no fire step is added" % id)
