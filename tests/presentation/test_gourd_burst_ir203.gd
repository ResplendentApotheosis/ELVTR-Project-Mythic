# GUT tests for IR-203 (25 Dec 2026; the burst picture and length are PROVISIONAL, OQ-299 so only "a burst of at most 0.5 s" is tested): a water gourd opens with ONE
# water burst at its cell, inside its gourd_opened step, before its dew; a gourd that stays closed plays none; the two picture keys stay.
# NEW API (tests/API_CONTRACT.md section 51): the "gourd_opened" step of AnimationSteps.build carries "burst": {"cell": Vector2i (the gourd's cell), "duration": 0 < d <= 0.5}.
# Check: run res://tests/presentation/test_gourd_burst_ir203.gd.
extends GutTest

const BB := preload("res://tests/helpers/board_builder.gd")
const AF := preload("res://tests/helpers/art_files.gd")


func _opened(cell: Vector2i) -> BoardEvent:
	var e: BoardEvent = BoardEvent.new("gourd_opened")
	e.cell = cell
	return e


func _dew(cell: Vector2i) -> BoardEvent:
	var e: BoardEvent = BoardEvent.new("dew_given")
	e.cell = cell
	e.data = {"source": "special"}
	return e


func _plan(events: Array[BoardEvent]) -> Array[Dictionary]:
	var b: BoardModel = BB.blank(9, 9)
	return AnimationSteps.build(events, BoardSnapshot.piece_grid(b), b)


func _bursts(steps: Array[Dictionary]) -> Array:
	var out: Array = []
	for s in steps:
		if (s as Dictionary).has("burst"):
			out.append(s)
	return out


func test_IR203_T1_one_gourd_gives_one_burst_at_its_cell_and_the_dew_comes_after() -> void:
	var evs: Array[BoardEvent] = [_opened(Vector2i(4, 4))]
	for c in [Vector2i(4, 4), Vector2i(3, 4), Vector2i(5, 4), Vector2i(4, 3), Vector2i(4, 5)]:
		evs.append(_dew(c))
	var steps: Array[Dictionary] = _plan(evs)
	var opened: Array = []
	var first_dew: int = -1
	for i in range(steps.size()):
		if steps[i].type == "gourd_opened":
			opened.append(i)
		if steps[i].type == "dew_given" and first_dew < 0:
			first_dew = i
	assert_eq(opened.size(), 1)
	assert_eq(_bursts(steps).size(), 1, "one burst in the whole plan")
	if opened.size() != 1:
		return
	var burst: Dictionary = steps[opened[0]].get("burst", {})
	assert_false(burst.is_empty(), "the gourd_opened step carries the burst")
	assert_eq(burst.get("cell"), Vector2i(4, 4))
	assert_gt(float(burst.get("duration", 0.0)), 0.0)
	assert_lte(float(burst.get("duration", 9.0)), 0.5, "short (OQ-299)")
	assert_lt(opened[0], first_dew, "the burst step is before the dew")


func test_IR203_T2_two_gourds_two_bursts_in_reading_order_each_before_its_dew() -> void:
	var evs: Array[BoardEvent] = [_opened(Vector2i(2, 2)), _dew(Vector2i(2, 2)), _opened(Vector2i(6, 2)), _dew(Vector2i(6, 2))]
	var steps: Array[Dictionary] = _plan(evs)
	var b: Array = _bursts(steps)
	assert_eq(b.size(), 2)
	if b.size() == 2:
		assert_eq(b[0].burst.cell, Vector2i(2, 2))
		assert_eq(b[1].burst.cell, Vector2i(6, 2))
	var last_burst_cell: Vector2i = Vector2i(-1, -1)
	for s in steps:
		if (s as Dictionary).has("burst"):
			last_burst_cell = s.burst.cell
		elif s.type == "dew_given":
			assert_ne(last_burst_cell, Vector2i(-1, -1), "a dew is never before the first burst")


func test_IR203_T3_no_gourd_opened_event_means_no_burst() -> void:
	var board: BoardModel = BB.blank()
	BB.put(board, "R", [[3, 5], [5, 5], [4, 6]])
	board.add_content("OB17", 4, 4, 1)
	var before: Dictionary = BoardSnapshot.piece_grid(board)
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(4, 6), Vector2i(4, 5))
	for e in events:
		assert_ne(e.type, "gourd_opened", "a match next to a gourd does not open it (IR-103)")
	assert_eq(_bursts(AnimationSteps.build(events, before, board)).size(), 0)


func test_IR203_T3b_a_real_rocket_opens_a_gourd_with_one_burst() -> void:
	var board: BoardModel = BB.blank()
	BB.put(board, "R-", [[0, 4]])
	board.add_content("OB17", 4, 4, 1)
	var before: Dictionary = BoardSnapshot.piece_grid(board)
	var events: Array[BoardEvent] = MatchResolver.tap(board, Vector2i(0, 4))
	var n: int = 0
	for e in events:
		if e.type == "gourd_opened":
			n += 1
	assert_eq(n, 1, "the Rocket opens the gourd (IR-103)")
	assert_eq(_bursts(AnimationSteps.build(events, before, board)).size(), 1)


func test_IR203_T4_the_two_gourd_picture_keys_stay_and_are_256() -> void:
	AF.check_key(self, "OB17_sealed", "res://assets/board/obstacle_ob17_sealed.png")
	AF.check_key(self, "OB17_open", "res://assets/board/obstacle_ob17_open.png")
	assert_eq(ObstacleTheme.GOURD_SEALED_KEY, "OB17_sealed")
	assert_eq(ObstacleTheme.GOURD_OPEN_KEY, "OB17_open")
