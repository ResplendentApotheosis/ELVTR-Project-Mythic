# GUT tests for IR-176 (owner round 9 item 1, 23 Dec 2026; numbers PROVISIONAL, OQ-261): after a move ends or the watchdog fires nothing is mid-tween and every picture sits
# on its logical cell; a stalled board (input locked, no tween, 0.5 s) is repaired and logged; a still board with an off-cell picture is repaired and logged.
# NEW API (tests/API_CONTRACT.md section 48.1):
#   R9.total_active(self) -> int                       every valid registered tween
#   MoveWatchdog (src/presentation/move_watchdog.gd, extends Node): view, is_locked: Callable (() -> bool), level_id, move_no; tick(delta: float) (real seconds; _process calls it);
#       begin_lock(plan_seconds: float = -1.0) / end_lock() (a lock path arms its deadline: plan + 1.5 s, or 3.0 s with no plan); signal repaired(kind: String) "stall" | "offcell" | "deadline";
#       static fired_count, stall_count, offcell_count, static reset_counters()
#   log lines: "STALL repaired: level=<id> move=<n> locked_s=<x> pieces_off=<k>", "OFFCELL repaired: level=<id> cells=<list>", "WATCHDOG..." (IR-172)
#   AnimationQueue fires bump MoveWatchdog.fired_count and call stage.audit_pictures() (optional method) after finished / a fire.
# Check: run res://tests/presentation/test_stuck_board_ir176.gd.
extends GutTest

const R9 := preload("res://tests/helpers/round9.gd")
const JM := preload("res://tests/helpers/juice_moves.gd")
const NA := preload("res://tests/helpers/new_api.gd")
const MW: String = "res://src/presentation/move_watchdog.gd"
const FRAME: float = 1.0 / 60.0


func _guard(view: GreyboxBoardView, locked: Callable) -> Node:
	var script: Script = NA.script(MW)
	if script == null:
		fail_test("missing API: MoveWatchdog (tests/API_CONTRACT.md section 48.1)")
		return null
	var g: Node = script.new() as Node
	g.set("view", view)
	g.set("is_locked", locked)
	g.set("level_id", 19)
	g.set("move_no", 7)
	add_child_autofree(g)
	script.call("reset_counters")
	return g


func _view(level: int = 19) -> GreyboxBoardView:
	var att: LevelAttempt = LevelLoader.load_file(LevelLoader.level_path(level), {"seed": 3})
	var view: GreyboxBoardView = GreyboxBoardView.new()
	add_child_autofree(view)
	view.setup(att.board)
	return view


func _counter(name: String) -> int:
	return int(NA.script(MW).get(name))


func _run(g: Node, seconds: float) -> void:
	var t: float = 0.0
	while t < seconds:
		g.call("tick", FRAME)
		t += FRAME


func test_IR176_T1_a_column_stuck_mid_fall_with_input_locked_is_repaired_after_half_a_second() -> void:
	var view: GreyboxBoardView = _view()
	var locked: Array = [true]
	var g: Node = _guard(view, func() -> bool: return locked[0])
	if g == null:
		return
	var cells: Array[Vector2i] = R9.column_run(view, 5)   # only cells that hold a piece (level 19 has holes and pillars)
	assert_eq(cells.size(), 5, "precondition: five pieces to displace")
	for c in cells:
		(view._tiles[c] as Node2D).position += Vector2(0, -40.0)   # test seam: the fall tween died halfway
	assert_eq(R9.total_active(self), 0, "precondition: no tween runs")
	var log: R9.LineLog = R9.LineLog.new()
	OS.add_logger(log)
	_run(g, 0.4)
	assert_eq(_counter("stall_count"), 0, "no repair before 0.5 s")
	_run(g, 0.3)
	OS.remove_logger(log)
	assert_eq(_counter("stall_count"), 1, "one stall repair")
	assert_eq(log.with_prefix("STALL repaired").size(), 1, "one STALL repaired line: %s" % [log.lines])
	assert_eq(R9.settled_problems(view), [] as Array[String], "all pictures are back on their cells")
	if log.with_prefix("STALL repaired").size() == 1:
		assert_true(log.with_prefix("STALL repaired")[0].contains("level=19") and log.with_prefix("STALL repaired")[0].contains("pieces_off=5"), "the line names the level and the 5 pieces: %s" % log.with_prefix("STALL repaired")[0])


func test_IR176_T1b_a_running_tween_or_an_unlocked_board_is_never_a_stall() -> void:
	var view: GreyboxBoardView = _view()
	var locked: Array = [true]
	var g: Node = _guard(view, func() -> bool: return locked[0])
	if g == null:
		return
	var tile: Node2D = view._tiles[Vector2i(2, 2)]
	var tw: Tween = tile.create_tween()
	tw.tween_property(tile, "position:y", tile.position.y + 20.0, 1.2)
	MotionRegistry.claim(tile, &"position", tw)
	_run(g, 0.9)
	assert_eq(_counter("stall_count"), 0, "a tween is running: not a stall")
	MotionRegistry.end_everything()
	locked[0] = false
	tile.position = R9.centre(view, Vector2i(2, 2))
	_run(g, 1.0)
	assert_eq(_counter("stall_count"), 0, "input is free: not a stall")


func test_IR176_T3_a_still_board_with_pieces_off_their_cells_is_snapped_and_logged() -> void:
	var view: GreyboxBoardView = _view()
	var g: Node = _guard(view, func() -> bool: return false)
	if g == null:
		return
	(view._tiles[Vector2i(3, 3)] as Node2D).position += Vector2(12, 0)
	var log: R9.LineLog = R9.LineLog.new()
	OS.add_logger(log)
	_run(g, 1.1)
	OS.remove_logger(log)
	assert_eq(_counter("offcell_count"), 1, "one audit repair")
	var lines: Array[String] = log.with_prefix("OFFCELL repaired")
	assert_eq(lines.size(), 1, "one OFFCELL line")
	if lines.size() == 1:
		assert_true(lines[0].contains("(3, 3)"), "it lists the cell: %s" % lines[0])
	assert_eq(R9.settled_problems(view), [] as Array[String])
	# two pieces: one line listing both cells
	(view._tiles[Vector2i(1, 1)] as Node2D).position += Vector2(0, 12)
	(view._tiles[Vector2i(5, 6)] as Node2D).position += Vector2(-12, 0)
	log = R9.LineLog.new()
	OS.add_logger(log)
	_run(g, 1.1)
	OS.remove_logger(log)
	lines = log.with_prefix("OFFCELL repaired")
	assert_eq(lines.size(), 1, "two pictures give ONE line")
	if lines.size() == 1:
		assert_true(lines[0].contains("(1, 1)") and lines[0].contains("(5, 6)"), "listing both cells: %s" % lines[0])


func test_IR176_T3b_a_piece_within_half_a_pixel_or_under_a_tween_is_left_alone() -> void:
	var view: GreyboxBoardView = _view()
	var g: Node = _guard(view, func() -> bool: return false)
	if g == null:
		return
	(view._tiles[Vector2i(3, 3)] as Node2D).position += Vector2(0.4, 0)
	_run(g, 1.2)
	assert_eq(_counter("offcell_count"), 0, "0.4 px is inside the tolerance")


func test_IR176_T4_a_lock_with_no_plan_unlocks_by_its_3_s_deadline() -> void:
	var view: GreyboxBoardView = _view()
	var locked: Array = [true]
	var g: Node = _guard(view, func() -> bool: return locked[0])
	if g == null:
		return
	var seen: Array = []
	g.connect("repaired", func(kind: String) -> void: seen.append(kind))
	var tile: Node2D = view._tiles[Vector2i(2, 2)]
	var tw: Tween = tile.create_tween().set_loops()   # a never-ending wait, so it is not a stall
	tw.tween_interval(0.1)
	MotionRegistry.claim(tile, &"modulate", tw)
	g.call("begin_lock")
	var log: R9.LineLog = R9.LineLog.new()
	OS.add_logger(log)
	_run(g, 2.8)
	assert_eq(seen.size(), 0, "not before 3.0 s")
	_run(g, 0.4)
	OS.remove_logger(log)
	assert_eq(seen, ["deadline"], "the deadline repaired and unlocked once")
	assert_eq(_counter("fired_count"), 1)
	assert_eq(log.with_prefix("WATCHDOG").size(), 1, "a WATCHDOG line: %s" % [log.lines])
	assert_eq(R9.total_active(self), 0, "no tween survives the repair")


## The queue's own deadline (IR-172) still fires and, after it, nothing is mid-tween and every picture is on its cell.
class StallStage:
	extends Node
	var view: GreyboxBoardView = null
	var queue: AnimationQueue = null
	var played: int = 0
	func play_step(step: Dictionary) -> void:
		played += 1
		view.play_step(step)
		if played == 1:
			queue.slow_motion = 100.0
	func cancel_effects() -> void:
		view.cancel_effects()
	func sync_to_board() -> void:
		view.sync_to_board()
	func audit_pictures() -> Variant:
		return view.call("audit_pictures") if view.has_method("audit_pictures") else null


func test_IR176_T2_after_a_watchdog_fire_nothing_is_mid_tween_and_every_picture_is_on_its_cell() -> void:
	if NA.script(MW) == null:
		fail_test("missing API: MoveWatchdog (tests/API_CONTRACT.md section 48.1)")
		return
	NA.script(MW).call("reset_counters")
	var att: LevelAttempt = LevelLoader.load_file(LevelLoader.level_path(19), {"seed": 3})
	var view: GreyboxBoardView = GreyboxBoardView.new()
	add_child_autofree(view)
	view.setup(att.board)
	var q: AnimationQueue = AnimationQueue.new()
	var stage: StallStage = StallStage.new()
	stage.view = view
	stage.queue = q
	q.stage = stage
	add_child_autofree(q)
	add_child_autofree(stage)
	var move: Dictionary = LevelBot.choose_move(att, RandomNumberGenerator.new())
	assert_false(move.is_empty(), "precondition: a move exists")
	if move.is_empty():
		return
	var before: Dictionary = BoardSnapshot.piece_grid(att.board)
	var events: Array[BoardEvent] = MatchResolver.swap(att.board, move.from, move.to) if move.has("from") else MatchResolver.tap(att.board, move.cell)
	var log: R9.LineLog = R9.LineLog.new()
	OS.add_logger(log)
	var t0: int = Time.get_ticks_msec()
	q.play(events, before, att.board)
	while q.is_playing() and Time.get_ticks_msec() - t0 < 9000:
		await get_tree().process_frame
	OS.remove_logger(log)
	assert_eq(q.watchdog_count, 1, "the watchdog fired")
	assert_eq(int(NA.script(MW).get("fired_count")), 1, "MoveWatchdog.fired_count counts it")
	assert_gt(log.with_prefix("WATCHDOG").size(), 0, "a WATCHDOG line was logged")
	assert_eq(R9.total_active(self), 0, "no tween is active after the fire")
	assert_eq(R9.settled_problems(view), [] as Array[String], "every picture is at its cell centre, scale 1, alpha 1")


func test_IR176_T5_normal_bot_moves_on_levels_17_and_19_never_trigger_a_repair_and_end_settled() -> void:
	if NA.script(MW) == null:
		fail_test("missing API: MoveWatchdog (tests/API_CONTRACT.md section 48.1)")
		return
	NA.script(MW).call("reset_counters")
	var log: R9.LineLog = R9.LineLog.new()
	OS.add_logger(log)
	for level in [17, 19]:
		var s: Dictionary = R9.bot_scene(self, level, 5, 8.0)
		var view: GreyboxBoardView = s.view
		var q: AnimationQueue = s.q
		for i in range(14):
			if not await R9.bot_move(self, s):
				break
			assert_eq(R9.settled_problems(view), [] as Array[String], "level %d move %d: settled at the finished signal" % [level, i])
			assert_eq(q.watchdog_count, 0, "level %d move %d: no watchdog" % [level, i])
			if get_fail_count() > 4:
				break
		Engine.time_scale = 1.0
	OS.remove_logger(log)
	Engine.time_scale = 1.0
	assert_eq(_counter("fired_count") + _counter("stall_count") + _counter("offcell_count"), 0, "the three counters stay 0")
	for prefix in ["STALL", "OFFCELL", "WATCHDOG"]:
		assert_eq(log.with_prefix(prefix).size(), 0, "no %s line in normal play" % prefix)


func test_IR176_T6_a_repair_changes_only_the_view_not_the_model() -> void:
	var view: GreyboxBoardView = _view()
	var g: Node = _guard(view, func() -> bool: return true)
	if g == null:
		return
	var R8 := preload("res://tests/helpers/round8.gd")
	var before: int = R8.model_hash(view.board)
	var moves: int = view.board.moves
	(view._tiles[R9.tile_cells(view)[10]] as Node2D).position += Vector2(0, -30)
	_run(g, 0.8)
	assert_eq(_counter("stall_count"), 1)
	assert_eq(R8.model_hash(view.board), before, "the model (cells, goals, coins, rng) is untouched")
	assert_eq(view.board.moves, moves, "the moves counter is untouched")


func test_IR176_every_input_lock_site_starts_a_deadline() -> void:
	var src: String = FileAccess.get_file_as_string("res://scenes/greybox/greybox.gd")
	assert_true(src.contains("MoveWatchdog"), "the greybox screen owns a MoveWatchdog")
	var locks: int = src.count("set_busy(true)")
	var arms: int = src.count("begin_lock(")
	assert_gt(arms, 0, "begin_lock is called")
	assert_gte(arms, locks, "every set_busy(true) site (%d) has a begin_lock (%d)" % [locks, arms])
