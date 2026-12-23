# GUT tests for IR-172 (owner round 8 item 6, 23 Dec 2026): a move that animates too long is snapped to its final state after its plan + 1.5 s of real time.
# Real API (built by the hang engineer, see tests/API_CONTRACT.md section 47.8): AnimationQueue.watchdog_count, plan_ready, finished, skip(), is_playing(), slow_motion,
# stage.cancel_effects(), stage.sync_to_board(), GreyboxBoardView._end_move(tile, tween_id: int), a "WATCHDOG:" line printed by the queue.
# Cases: (1) a stalled move is snapped, (2) no clock drift on slow frames, (3) a 150-event move always sends plan_ready and finished, a Skip during the build counts,
# (5) a cleared board view raises no script error, (7) every await in playback code is a frame wait inside a bounded loop, or a call to one of the queue's own bounded coroutines.
# Check: run the GUT suite on res://tests/presentation.
extends GutTest

const JM := preload("res://tests/helpers/juice_moves.gd")
const BB := preload("res://tests/helpers/board_builder.gd")


## A stage that records what it is told. `stall`: the first step raises the queue's slow_motion so every wait becomes 100 times longer.
class FakeStage:
	extends Node
	var queue: AnimationQueue = null
	var stall: bool = false
	var burn_ms: int = 0
	var played: int = 0
	var types: Array[String] = []
	var cancels: int = 0
	var syncs: int = 0
	var cancel_ms: int = 0
	var sync_ms: int = 0

	func play_step(step: Dictionary) -> void:
		played += 1
		types.append(String(step.get("type", "")))
		if stall and played == 1:
			queue.slow_motion = 100.0
		if burn_ms > 0:
			OS.delay_msec(burn_ms)

	func cancel_effects() -> void:
		cancels += 1
		cancel_ms = Time.get_ticks_msec()

	func sync_to_board() -> void:
		syncs += 1
		sync_ms = Time.get_ticks_msec()


## Collects every printed line (Godot 4.5+ Logger), to read the "WATCHDOG:" lines.
class LineLog:
	extends Logger
	var lines: Array[String] = []
	func _log_message(message: String, _error: bool) -> void:
		lines.append(message)


func _make() -> Dictionary:
	var q: AnimationQueue = AnimationQueue.new()
	var s: FakeStage = FakeStage.new()
	s.queue = q
	q.stage = s
	add_child_autofree(q)
	add_child_autofree(s)
	var counters: Dictionary = {"finished": 0, "plan_ready": 0}
	q.finished.connect(func() -> void: counters.finished += 1)
	q.plan_ready.connect(func() -> void: counters.plan_ready += 1)
	return {"q": q, "s": s, "n": counters}


## Waits (real frames) until the queue is free or `limit` seconds pass. Returns the seconds waited.
func _until_free(q: AnimationQueue, limit: float) -> float:
	var t0: int = Time.get_ticks_msec()
	while q.is_playing() and float(Time.get_ticks_msec() - t0) / 1000.0 < limit:
		await get_tree().process_frame
	return float(Time.get_ticks_msec() - t0) / 1000.0


func _waits(count: int, each: float) -> Array[Dictionary]:
	var steps: Array[Dictionary] = []
	for i in range(count):
		steps.append({"type": "wait", "duration": each})
	steps.append({"type": "sync", "duration": 0.0})
	return steps


func _plan_seconds(steps: Array[Dictionary]) -> float:
	return maxf(AnimationSteps.still_time(steps), AnimationSteps.total_duration(steps))


# ---------------------------------------------------------------- (1) the watchdog fires

func test_IR172_a_stalled_move_is_snapped_once_at_plan_plus_1_5_s() -> void:
	var m: Dictionary = _make()
	var q: AnimationQueue = m.q
	var s: FakeStage = m.s
	s.stall = true
	var steps: Array[Dictionary] = _waits(3, 0.3)
	var plan: float = _plan_seconds(steps)
	var log: LineLog = LineLog.new()
	OS.add_logger(log)
	var t0: int = Time.get_ticks_msec()
	q.play_steps(steps)
	var took: float = await _until_free(q, 8.0)
	OS.remove_logger(log)
	assert_false(q.is_playing(), "the queue is free again")
	assert_eq(q.watchdog_count, 1, "watchdog_count is 1")
	assert_eq(m.n.finished, 1, "finished is sent exactly once")
	assert_gte(s.cancels, 1, "stage.cancel_effects() was called")
	assert_gte(s.syncs, 1, "stage.sync_to_board() was called")
	assert_between(float(s.cancel_ms - t0) / 1000.0, plan + 1.4, plan + 1.5 + 0.25, "cancel_effects came at plan + 1.5 s (plan %.2f)" % plan)
	assert_between(float(s.sync_ms - t0) / 1000.0, plan + 1.4, plan + 1.5 + 0.25, "sync_to_board came at plan + 1.5 s")
	assert_lt(took, plan + 1.5 + 0.25, "the move did not wait for the 100x slow waits")
	var hit: bool = false
	for line in log.lines:
		if line.begins_with("WATCHDOG:"):
			hit = true
	assert_true(hit, "a line starting with 'WATCHDOG:' was printed")
	# the old coroutine, if it wakes, must not play, finish or sync again
	var played: int = s.played
	var syncs: int = s.syncs
	for i in range(30):
		await get_tree().process_frame
	assert_eq(m.n.finished, 1, "no second finished")
	assert_eq(s.played, played, "no later step reaches the stage")
	assert_eq(s.syncs, syncs, "no second sync")
	assert_eq(q.watchdog_count, 1, "no second fire")


func test_IR172_the_next_move_plays_normally_after_a_fire() -> void:
	var m: Dictionary = _make()
	var q: AnimationQueue = m.q
	var s: FakeStage = m.s
	s.stall = true
	q.play_steps(_waits(2, 0.2))
	await _until_free(q, 8.0)
	assert_eq(q.watchdog_count, 1)
	q.slow_motion = 1.0
	s.stall = false
	var before: int = s.played
	q.play_steps(_waits(2, 0.1))
	await _until_free(q, 3.0)
	assert_false(q.is_playing())
	assert_eq(q.watchdog_count, 1, "a normal move does not fire it")
	assert_eq(m.n.finished, 2)
	assert_eq(s.played - before, 3, "all three steps of the next move reached the stage")


func test_IR172_a_normal_move_never_fires_and_prints_no_watchdog_line() -> void:
	var m: Dictionary = _make()
	var q: AnimationQueue = m.q
	var log: LineLog = LineLog.new()
	OS.add_logger(log)
	for id in ["plain", "cascade", "rocket", "orb_orb"]:
		var r: Dictionary = JM.run(id)
		q.slow_motion = 0.05
		q.play_steps(r.steps)
		await _until_free(q, 4.0)
	OS.remove_logger(log)
	assert_eq(q.watchdog_count, 0)
	for line in log.lines:
		assert_false(line.begins_with("WATCHDOG:"), "no watchdog line: %s" % line)


# ---------------------------------------------------------------- (2) no drift

func test_IR172_slow_frames_do_not_push_the_end_back() -> void:
	var m: Dictionary = _make()
	var q: AnimationQueue = m.q
	var s: FakeStage = m.s
	s.burn_ms = 50
	var steps: Array[Dictionary] = _waits(30, 0.1)
	var plan: float = _plan_seconds(steps)
	var t0: int = Time.get_ticks_msec()
	q.play_steps(steps)
	var took: float = await _until_free(q, plan + 3.0)
	assert_eq(s.played, 31, "every step was played")
	assert_lt(took, plan + 0.3, "50 ms burned per step over 30 steps still ends within plan + 0.3 s (plan %.2f, took %.2f)" % [plan, took])
	assert_eq(q.watchdog_count, 0)
	assert_eq(m.n.finished, 1)
	assert_gt(float(Time.get_ticks_msec() - t0) / 1000.0, plan - 0.05, "it did not end early either")


# ---------------------------------------------------------------- (3) a long plan

## 150 or more events of a real move (the same events repeated).
func _big_real() -> Dictionary:
	var r: Dictionary = JM.run("orb_orb")
	var events: Array[BoardEvent] = []
	while events.size() < 150:
		events.append_array(r.events)
	return {"events": events, "before": r.before, "board": r.board}


func _empty_plan_case() -> Dictionary:
	var events: Array[BoardEvent] = []
	for i in range(150):
		events.append(BoardEvent.new("no_such_event_%d" % i))
	var board: BoardModel = JM.board_for("plain")
	return {"events": events, "before": BoardSnapshot.piece_grid(board), "board": board}


func test_IR172_150_events_send_plan_ready_and_finished() -> void:
	var m: Dictionary = _make()
	var q: AnimationQueue = m.q
	var c: Dictionary = _big_real()
	assert_gte(c.events.size(), AnimationQueue.THREAD_EVENTS, "precondition: a threaded plan")
	q.slow_motion = 0.02
	q.play(c.events, c.before, c.board)
	assert_true(q.is_playing(), "playing from the first call on")
	await _until_free(q, 8.0)
	assert_eq(m.n.plan_ready, 1, "plan_ready sent once")
	assert_eq(m.n.finished, 1, "finished sent once")
	assert_false(q.is_playing())
	assert_eq(q.watchdog_count, 0)


func test_IR172_150_events_whose_thread_plan_is_empty_still_send_plan_ready_and_finished() -> void:
	var m: Dictionary = _make()
	var q: AnimationQueue = m.q
	var c: Dictionary = _empty_plan_case()
	var log: LineLog = LineLog.new()
	OS.add_logger(log)
	q.play(c.events, c.before, c.board)
	var took: float = await _until_free(q, 6.0)
	OS.remove_logger(log)
	assert_eq(m.n.plan_ready, 1, "plan_ready sent even for an empty plan")
	assert_eq(m.n.finished, 1, "finished sent even for an empty plan")
	assert_false(q.is_playing())
	assert_lt(took, 3.1, "no 3 s wait for nothing")


func test_IR172_a_skip_pressed_while_the_plan_is_built_is_honoured() -> void:
	var m: Dictionary = _make()
	var q: AnimationQueue = m.q
	var s: FakeStage = m.s
	var c: Dictionary = _big_real()
	q.play(c.events, c.before, c.board)
	q.skip()   # pressed during the build
	var took: float = await _until_free(q, 8.0)
	assert_eq(m.n.finished, 1)
	assert_eq(m.n.plan_ready, 1)
	assert_lt(took, 1.45, "a skipped move does not play out (took %.2f s)" % took)
	assert_gte(s.cancels, 1, "Skip cancels the effects")
	for t in s.types:
		assert_eq(t, "sync", "only the final sync reaches the stage after a Skip, not '%s'" % t)
	assert_eq(q.watchdog_count, 0, "Skip does not need the watchdog")


# ---------------------------------------------------------------- (5) a cleared board

func test_IR172_end_move_and_face_rocket_after_clear_raise_no_script_error() -> void:
	var board: BoardModel = JM.board_for("rocket")
	var view: GreyboxBoardView = GreyboxBoardView.new()
	add_child_autofree(view)
	view.setup(board)
	var tile: GreyboxPieceTile = view._tiles[Vector2i(4, 4)]
	assert_eq(String(tile.look.get("kind", "")), "rocket_row", "precondition: a Rocket picture")
	var tw: Tween = tile.create_tween()
	tw.tween_interval(0.01)
	view._track_move(tile, tw)
	var id: int = tw.get_instance_id()
	view.clear()
	assert_null(view.board)
	# the tween's end arrives after the board is gone: neither call may fail
	view._end_move(tile, id)
	view.face_rocket(tile)
	view._end_move(tile, 0)
	view._end_move(null, id)



func test_IR172_end_move_takes_a_tween_id_and_ignores_an_older_tween() -> void:
	var view: GreyboxBoardView = GreyboxBoardView.new()
	add_child_autofree(view)
	view.setup(JM.board_for("plain"))
	var tile: GreyboxPieceTile = view._tiles[Vector2i(0, 0)]
	var old: Tween = tile.create_tween()
	var fresh: Tween = tile.create_tween()
	view._track_move(tile, fresh)
	view._end_move(tile, old.get_instance_id())
	assert_true(tile.is_moving(), "an older tween's end does not clear the newer move")
	view._end_move(tile, fresh.get_instance_id())
	assert_false(tile.is_moving(), "the newest tween's end clears the move")
	assert_null(tile.move_tween)


# ---------------------------------------------------------------- (7) static scan of every await

## Lines of `await` in the playback and view scripts, as "path:line: code".
func _await_lines() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for dir in ["res://src/presentation", "res://scenes", "res://src/ui", "res://src/board"]:
		for path in _gd_files(dir):
			var lines: PackedStringArray = FileAccess.get_file_as_string(path).split("\n")
			for i in range(lines.size()):
				var code: String = lines[i].split("#")[0]
				if code.contains("await "):
					out.append({"path": path, "line": i + 1, "code": code.strip_edges()})
	return out


func _gd_files(dir: String) -> Array[String]:
	var out: Array[String] = []
	var d: DirAccess = DirAccess.open(dir)
	if d == null:
		return out
	for f in d.get_files():
		if f.ends_with(".gd"):
			out.append(dir.path_join(f))
	for sub in d.get_directories():
		out.append_array(_gd_files(dir.path_join(sub)))
	return out


## Allowed awaits: one frame of the scene tree (always emitted; the loop around it is bounded, checked below), a timer, a timeout wrapper,
## and the queue's own coroutines play_steps / _wait_until (every one of their waits is bounded by the deadline or the frame loop).
const ALLOWED: Array[String] = [
	"await get_tree().process_frame",
	"await get_tree().create_timer(",
	"await wait_or_timeout(",
	"await play_steps(",
	"await _wait_until(",
]


func test_IR172_every_await_is_a_frame_a_timer_a_timeout_wrapper_or_a_bounded_queue_coroutine() -> void:
	var hits: Array[Dictionary] = _await_lines()
	assert_gt(hits.size(), 0, "the scan found the queue's awaits (else it scans the wrong folders)")
	for h in hits:
		var ok: bool = false
		for a in ALLOWED:
			if String(h.code).contains(a):
				ok = true
		assert_true(ok, "%s:%d is an await outside the allowed list (justify it or wrap it): %s" % [h.path, h.line, h.code])
		assert_false(String(h.code).contains(".finished") and not String(h.code).contains("process_frame"), "%s:%d awaits a .finished signal with no timeout" % [h.path, h.line])


func test_IR172_every_frame_wait_sits_in_a_loop_with_an_exit() -> void:
	# the thread wait is capped by THREAD_WAIT, the clock wait by the deadline / the generation / skip.
	var src: String = FileAccess.get_file_as_string("res://src/presentation/animation_queue.gd")
	var lines: PackedStringArray = src.split("\n")
	var seen: int = 0
	for i in range(lines.size()):
		if not lines[i].contains("await get_tree().process_frame"):
			continue
		seen += 1
		# the nearest enclosing `while` above, within 12 lines
		var loop: String = ""
		for j in range(i - 1, maxi(i - 12, -1), -1):
			if lines[j].strip_edges().begins_with("while "):
				loop = lines[j]
				break
		assert_ne(loop, "", "line %d: a frame wait must sit in a loop" % (i + 1))
		# the loop (its condition and the lines up to the await) must have an exit that is not just the awaited condition
		var block: String = "\n".join(lines.slice(i - 10, i))
		assert_true(block.contains("THREAD_WAIT") or loop.contains("gen == _generation") or loop.contains("Time.get_ticks_msec()"),
			"line %d: the loop `%s` has no time or generation exit" % [i + 1, loop.strip_edges()])
	assert_gte(seen, 2, "both frame waits were found")
	assert_true(src.contains("func _process") and src.contains("_deadline_ms") and src.contains("_snap_to_final"), "the deadline is checked in _process, not in a tween or an await")
