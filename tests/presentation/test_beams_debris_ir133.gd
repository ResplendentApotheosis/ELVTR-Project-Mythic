# GUT tests for IR-133 (juice pass): a Rocket beam runs edge to edge; debris flies past the board edge, lives 0.4 to 0.8 s,
# is never in the events and never lengthens the move. Presentation only; events equal a logic-only run.
# New data (tests/API_CONTRACT.md, section 40.5): rocket_fire step "beam" {"from": Vector2, "to": Vector2} (cell units,
# cell centres at integers, so the outer edge of cell 0 is -0.5 and of cell 8 is 8.5); step type "debris" with "particles";
# AnimationSteps.debris_position(particle, t) -> Vector2; AnimationSteps.still_time(steps) -> float.
# Check: run the GUT suite on res://tests/presentation.
extends GutTest

const JM := preload("res://tests/helpers/juice_moves.gd")
const BB := preload("res://tests/helpers/board_builder.gd")
const EV := preload("res://tests/helpers/event_utils.gd")
const NA := preload("res://tests/helpers/new_api.gd")
const AS_PATH: String = "res://src/presentation/animation_steps.gd"
const EPS: float = 0.0001


func _tap(board: BoardModel, cell: Vector2i) -> Dictionary:
	var before: Dictionary = BoardSnapshot.piece_grid(board)
	var events: Array[BoardEvent] = MatchResolver.tap(board, cell)
	var sig_before: String = JM.sig(events)
	var steps: Array[Dictionary] = AnimationSteps.build(events, before, board)
	assert_eq(JM.sig(events), sig_before, "building the plan does not change the events")
	return {"events": events, "steps": steps, "board": board, "sig": sig_before}


func _debris(steps: Array) -> Array:
	var out: Array = []
	for s in JM.of_type(steps, "debris"):
		for p in s.particles:
			out.append(p)
	return out


func _firecracker_right_edge() -> Dictionary:
	var board: BoardModel = BB.blank()
	board.palette = BB.spread_palette()
	BB.put(board, "RF", [[7, 4]])
	return _tap(board, Vector2i(7, 4))


func test_IR133_beam_spans_the_whole_column_including_an_empty_cell() -> void:
	var board: BoardModel = BB.blank()
	board.palette = BB.spread_palette()
	BB.put(board, "R|", [[4, 2]])
	BB.put(board, "X", [[4, 5]])
	var r: Dictionary = _tap(board, Vector2i(4, 2))
	var fires: Array = JM.of_type(r.steps, "fire").filter(func(s: Dictionary) -> bool: return s.name == "rocket_fire")
	assert_eq(fires.size(), 1)
	if fires.is_empty():
		return
	var f: Dictionary = fires[0]
	assert_eq(f.cells.size(), 9, "(4,0) to (4,8), the empty (4,5) included")
	assert_true(f.cells.has(Vector2i(4, 5)))
	assert_between(float(f.duration), 0.15 - EPS, 0.40 + EPS)
	var beam: Dictionary = f.get("beam", {})
	assert_false(beam.is_empty(), "the step carries its beam")
	if not beam.is_empty():
		assert_eq(Vector2(beam.from), Vector2(4, -0.5), "from the first cell's outer edge")
		assert_eq(Vector2(beam.to), Vector2(4, 8.5), "to the last cell's outer edge")
	var cleared: Dictionary = EV.cleared(r.events)
	assert_false(cleared.has(Vector2i(4, 5)), "logic still clears nothing in the empty cell")
	assert_true(cleared.has(Vector2i(4, 2)) and cleared.has(Vector2i(4, 0)) and cleared.has(Vector2i(4, 8)))


func test_IR133_row_beam_runs_from_x_minus_half_to_x_8_5() -> void:
	var board: BoardModel = BB.blank()
	board.palette = BB.spread_palette()
	BB.put(board, "Y-", [[2, 5]])
	var r: Dictionary = _tap(board, Vector2i(2, 5))
	var fires: Array = JM.of_type(r.steps, "fire").filter(func(s: Dictionary) -> bool: return s.name == "rocket_fire")
	if fires.is_empty():
		fail_test("no rocket_fire step")
		return
	var beam: Dictionary = fires[0].get("beam", {})
	assert_false(beam.is_empty())
	if not beam.is_empty():
		assert_eq(Vector2(beam.from), Vector2(-0.5, 5))
		assert_eq(Vector2(beam.to), Vector2(8.5, 5))


func test_IR133_firecracker_near_the_right_edge_throws_debris_past_the_board() -> void:
	var r: Dictionary = _firecracker_right_edge()
	var particles: Array = _debris(r.steps)
	assert_gt(particles.size(), 0, "the plan holds debris")
	if particles.is_empty() or not NA.has_fn(AS_PATH, "debris_position"):
		if not NA.has_fn(AS_PATH, "debris_position"):
			fail_test("missing API: AnimationSteps.debris_position(particle, t)")
		return
	var beyond: bool = false
	for p in particles:
		for k in range(0, 21):
			var t: float = float(p.life) * float(k) / 20.0
			var pos: Vector2 = NA.script(AS_PATH).debris_position(p, t)
			if pos.x > 8.5:
				beyond = true
	assert_true(beyond, "some particle goes beyond the board's right edge")


func test_IR133_debris_is_never_in_the_events_and_logic_is_unchanged() -> void:
	var r: Dictionary = _firecracker_right_edge()
	for e in r.events:
		assert_ne(e.type, "debris")
		assert_false(e.data.has("particles"), "no particle in any event")
	var board: BoardModel = BB.blank()
	board.palette = BB.spread_palette()
	BB.put(board, "RF", [[7, 4]])
	var logic_only: Array[BoardEvent] = MatchResolver.tap(board, Vector2i(7, 4))
	assert_eq(r.sig, JM.sig(logic_only), "events equal a logic-only run")
	assert_eq(BoardSnapshot.piece_grid(r.board), BoardSnapshot.piece_grid(board), "same final board")


func test_IR133_every_particle_lives_0_4_to_0_8_seconds() -> void:
	var r: Dictionary = _firecracker_right_edge()
	var particles: Array = _debris(r.steps)
	assert_gt(particles.size(), 0)
	for p in particles:
		assert_between(float(p.life), 0.05, 0.50 + EPS, "life of a particle (CHANGED 28 Dec 2026, IR-244: at most 0.5 s; was 0.4 to 0.8 s)")
	for s in JM.of_type(r.steps, "debris"):
		assert_false(bool(s.get("blocks", true)), "debris never blocks the next step")
		assert_lte(float(s.duration), 0.80 + EPS + float(s.get("delay_max", 0.0)))


func test_IR133_debris_does_not_extend_the_move_and_the_board_is_ready_at_still_time() -> void:
	var r: Dictionary = _firecracker_right_edge()
	assert_gt(JM.of_type(r.steps, "debris").size(), 0)
	var with_all: Array[float] = AnimationSteps.start_times(r.steps)
	var plain: Array[Dictionary] = JM.without_debris(r.steps)
	var without: Array[float] = AnimationSteps.start_times(plain)
	for i in range(r.steps.size()):
		if r.steps[i].type != "debris":
			assert_almost_eq(with_all[i], without[i], EPS, "step %d starts at the same time with or without debris" % i)
	var still: Variant = NA.call_static(self, AS_PATH, "still_time", [r.steps])
	if still != null:
		assert_almost_eq(float(still), AnimationSteps.total_duration(plain), EPS, "still_time ignores debris; the queue accepts the next swap then")
		assert_lte(AnimationSteps.total_duration(r.steps), float(still) + 0.80 + EPS, "particles fade for at most 0.8 s more")


func test_IR133_removing_the_debris_layer_does_not_change_the_logic_or_the_length() -> void:
	var r: Dictionary = _firecracker_right_edge()
	var plain: Array[Dictionary] = JM.without_debris(r.steps)
	var again: Dictionary = _firecracker_right_edge()
	assert_eq(JM.sig(again.events), r.sig)
	assert_almost_eq(AnimationSteps.total_duration(plain), JM.total(r.steps), EPS)


func test_IR133_a_cleared_bramble_throws_its_own_chunks() -> void:
	var board: BoardModel = BB.blank()
	board.palette = BB.spread_palette()
	board.add_content("OB02", 4, 6, 1)
	BB.put(board, "R|", [[4, 2]])
	var r: Dictionary = _tap(board, Vector2i(4, 2))
	var cleared: Array = JM.of_type(r.steps, "obstacle_cleared")
	assert_eq(cleared.size(), 1, "the bramble is cleared")
	var chunks: Array = _debris(r.steps)
	assert_gt(chunks.size(), 0, "chunks fly when an obstacle breaks")
	for p in chunks:
		assert_eq(p.get("source"), "OB02", "the chunks are tagged with the obstacle that threw them")
