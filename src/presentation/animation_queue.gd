# Plays a move's events on screen, strictly in order, AFTER the game logic has already resolved them.
# It turns events into steps (AnimationSteps), hands each step to a "stage" (the board view, which owns the
# tweens) and waits that step's duration before the next one. Emits `finished` at the end.
# A win finale is spaced out by AnimationSteps.retime_finale (IR-109); skip() jumps to the end of the move (finale and combos).
# A WATCHDOG ends any move that runs past its own plan by more than 1.5 s: the picture snaps to the real board and play goes on.
# Check: F5 the greybox scene, make a match: pieces swap, pop, fall and drop in one after another.
# Check the watchdog: GUT tests/presentation (a stage that never answers is snapped), or hang_probe.gd in tools/timing.
class_name AnimationQueue
extends Node

signal finished
## Sent when the plan of a move is ready (at once for a short move, a few frames later for a long one): the screen shows Skip then.
signal plan_ready
## Moves with this many events or more are planned on a worker thread.
const THREAD_EVENTS: int = 120
## Watchdog: a move may run this many real seconds longer than its own plan before it is snapped to its final state.
const WATCHDOG_EXTRA: float = 1.5
## Watchdog: a plan built on a worker thread gets this long; after that it is built here, in one go.
const THREAD_WAIT: float = 1.5
## Sent the moment a "goal_done" step is reached, so the HUD can show the goal as achieved while the rest plays.
signal goal_reached(step: Dictionary)

## Multiply every duration (1.0 = the GDD timings; 2.0 = half speed, handy when checking by eye).
@export var slow_motion: float = 1.0

## The node that draws steps. It must have `play_step(step: Dictionary) -> void`.
var stage: Node = null

## True while the move being played has a win finale (the screen shows its Skip button).
var finale_playing: bool = false

## True while the move being played holds a combo (IR-128) or runs longer than 1.5 s (IR-154): the screen shows its Skip button too.
var combo_playing: bool = false

## The steps being played (IR-154: the screen asks AnimationSteps.needs_skip about them to show its Skip button).
var current_plan: Array[Dictionary] = []

## How many times the watchdog has snapped a move (a test or a probe reads it).
var watchdog_count: int = 0

var _playing: bool = false
var _skip: bool = false
var _generation: int = 0          # each move gets a number; a coroutine of an older move (snapped by the watchdog) ends quietly
var _deadline_ms: int = 0         # the watchdog fires when the clock passes this (0 = off)
var _started_ms: int = 0
var _played: Dictionary = {}      # step index -> true, the steps already handed to the stage
var _before: Dictionary = {}      # IR-367: the piece grid before the move (the held pictures need it)
var _late_tasks: Array[int] = []  # worker tasks nobody waits for any more (finished later, then collected)


func is_playing() -> bool:
	return _playing


## Skip (IR-109): the rest of the move is not drawn; the board is shown as it ends and `finished` is sent.
func skip() -> void:
	if stage != null and stage.has_method("free_cart_rolls"):
		stage.free_cart_rolls()   # IR-243 (iv): Skip removes a roll left over from the move before too
	if _playing:
		_skip = true


## Every frame: the watchdog (a move running past its deadline is snapped) and the tidy-up of late worker tasks.
func _process(_delta: float) -> void:
	if _playing and _deadline_ms > 0 and Time.get_ticks_msec() > _deadline_ms:
		_snap_to_final()
	for i in range(_late_tasks.size() - 1, -1, -1):
		if WorkerThreadPool.is_task_completed(_late_tasks[i]):
			WorkerThreadPool.wait_for_task_completion(_late_tasks[i])
			_late_tasks.remove_at(i)


## Builds the steps for these events and plays them. `before` = BoardSnapshot.piece_grid(board) taken
## before the move; `board` = the board after it.
func play(events: Array[BoardEvent], before: Dictionary, board: BoardModel, allies_freed_before: int = 0, pangolin_bubble: bool = true) -> void:
	if _playing:
		_snap_to_final(false)   # a new move while one still plays should not happen; end the old one quietly
	_before = before
	_generation += 1
	var gen: int = _generation
	_playing = true
	_skip = false
	current_plan = []   # the last move's plan is not this one's
	_played = {}
	_started_ms = Time.get_ticks_msec()
	_deadline_ms = _started_ms + int((THREAD_WAIT + WATCHDOG_EXTRA) * 1000.0)   # the plan is not known yet
	if events.size() >= THREAD_EVENTS:
		# IR-165: a long plan (a win with a finale, a big Orb combo) is built on a worker thread, so no frame is held up by it.
		# The plan is pure data and the board is not touched meanwhile (the screen is busy until the move ends).
		var built: Array = [[] as Array[Dictionary], false, false]
		var task: int = WorkerThreadPool.add_task(func() -> void: _build(events, before, board, allies_freed_before, pangolin_bubble, built))
		var waited_from: int = Time.get_ticks_msec()
		var timed_out: bool = false
		while not WorkerThreadPool.is_task_completed(task):
			if gen != _generation or not is_inside_tree():
				_late_tasks.append(task)
				return
			if float(Time.get_ticks_msec() - waited_from) / 1000.0 > THREAD_WAIT:
				timed_out = true
				break
			await get_tree().process_frame
		if gen != _generation:
			_late_tasks.append(task)
			return
		if timed_out:
			_late_tasks.append(task)   # collected in _process once it is done
		else:
			WorkerThreadPool.wait_for_task_completion(task)
		if timed_out or (built[0] as Array).is_empty():
			print("WATCHDOG: plan was not ready from the worker thread, built it directly")
			built = [[] as Array[Dictionary], false, false]
			_build(events, before, board, allies_freed_before, pangolin_bubble, built)
		finale_playing = built[1]
		combo_playing = built[2]
		current_plan = built[0]
		plan_ready.emit()
		await play_steps(built[0], gen, _skip)   # a Skip pressed while the plan was being built still counts
		return
	var steps: Array[Dictionary] = AnimationSteps.build(events, before, board, allies_freed_before, pangolin_bubble)
	finale_playing = not AnimationSteps.retime_finale(steps).is_empty()
	combo_playing = AnimationSteps.needs_skip(steps)   # IR-154: a combo, or any plan longer than 1.5 s
	current_plan = steps
	plan_ready.emit()
	await play_steps(steps, gen)


## Builds the plan (the same three calls as the direct path). Runs on a worker thread for long moves.
func _build(events: Array[BoardEvent], before: Dictionary, board: BoardModel, allies_freed_before: int, pangolin_bubble: bool, out: Array) -> void:
	var steps: Array[Dictionary] = AnimationSteps.build(events, before, board, allies_freed_before, pangolin_bubble)
	out[1] = not AnimationSteps.retime_finale(steps).is_empty()
	out[2] = AnimationSteps.needs_skip(steps)
	out[0] = steps


## Plays ready-made steps. Each goes to the stage at its start time (a step with "with" starts together
## with that earlier step); the queue waits from one start time to the next.
## `gen` = the move's number (play() passes it; a direct caller leaves it at 0 and gets a new one).
func play_steps(steps: Array[Dictionary], gen: int = 0, keep_skip: bool = false) -> void:
	if gen == 0:
		_generation += 1
		gen = _generation
		_started_ms = Time.get_ticks_msec()
	_playing = true
	FxPool.begin_playback()
	if stage != null and stage.has_method("begin_move"):
		stage.begin_move()
	current_plan = steps
	_skip = keep_skip
	_played = {}
	var starts: Array[float] = AnimationSteps.start_times(steps)
	# WATCHDOG: the move may take its own plan time plus WATCHDOG_EXTRA real seconds, no longer.
	var plan_seconds: float = maxf(AnimationSteps.still_time(steps), AnimationSteps.total_duration(steps)) * slow_motion
	_deadline_ms = Time.get_ticks_msec() + int((plan_seconds + WATCHDOG_EXTRA) * 1000.0)
	var clock: float = 0.0
	var began_ms: int = Time.get_ticks_msec()   # every step is due at began + its start time: slow frames do not push later steps back
	if stage != null and stage.has_method("begin_plan"):
		stage.begin_plan(steps, _before, began_ms, slow_motion)   # IR-367: the board draws the held pictures of this plan
	for index in AnimationSteps.play_order(steps):
		var step: Dictionary = steps[index]
		if starts[index] > clock:
			await _wait_until(began_ms + int(starts[index] * slow_motion * 1000.0), gen)
			if gen != _generation:
				return   # the watchdog ended this move already
		if _skip:
			break
		clock = starts[index]
		_played[index] = true
		if String(step.get("type", "")) == "goal_done":
			goal_reached.emit(step)
		if stage != null:
			stage.play_step(step)
	if _skip:
		if stage != null and stage.has_method("cancel_effects"):
			stage.cancel_effects()   # IR-165: every tween and delayed call ends with the skip
		# Jump to the end: goals not announced yet are announced, then the last "sync" makes the picture match the board.
		_announce_unplayed(steps, true)
	else:
		# Let the last step finish drawing before saying we are done.
		var still: float = AnimationSteps.input_open_time(steps)   # v2-4 (was still_time; the same with INPUT_EARLY_ENABLED off). IR-133: flying debris does not hold the next swap back; IR-243 (iv): nor does the rolling cart (it plays on by itself)
		if still > clock:
			await _wait_until(began_ms + int(still * slow_motion * 1000.0), gen)
			if gen != _generation:
				return
	_finish()


## Announces the goals whose "goal_done" step was not reached, and (when `with_sync`) plays the last "sync" step.
func _announce_unplayed(steps: Array[Dictionary], with_sync: bool) -> void:
	for index in range(steps.size()):
		var step: Dictionary = steps[index]
		if _played.has(index):
			continue
		if String(step.get("type", "")) == "goal_done":
			goal_reached.emit(step)
		elif with_sync and String(step.get("type", "")) == "sync" and stage != null:
			stage.play_step(step)


## The move is over: the queue is free again and `finished` is sent.
func _finish() -> void:
	if stage != null and stage.has_method("end_plan"):
		stage.end_plan()
	if stage != null and stage.has_method("release_cart_rolls"):
		var ended: bool = false
		for st in current_plan:
			if String(st.get("type", "")) == "outcome":
				ended = true
		if ended and stage.has_method("free_cart_rolls"):
			stage.free_cart_rolls()   # the move won or lost: the result popup never shows over a rolling cart
		else:
			stage.release_cart_rolls()   # the roll plays on by itself (IR-243 (iv))
	_playing = false
	_deadline_ms = 0
	FxPool.end_playback()
	_skip = false
	finale_playing = false
	combo_playing = false
	_audit_stage()   # IR-177: one picture per occupied cell, nothing left over
	finished.emit()


## WATCHDOG: the move ran too long. Every tween and delayed call ends, every picture is put on its final place (the real board),
## and the queue is free again. The coroutine that was playing, if it ever wakes up, sees its number is old and stops.
func _snap_to_final(announce: bool = true) -> void:
	var seconds: float = float(Time.get_ticks_msec() - _started_ms) / 1000.0
	if announce:
		watchdog_count += 1
		MoveWatchdog.fired_count += 1   # IR-176
		print("WATCHDOG: move animation exceeded %.1fs, snapped to final state" % seconds)
	_generation += 1
	if stage != null:
		if stage.has_method("cancel_effects"):
			stage.cancel_effects()
		if stage.has_method("sync_to_board"):
			stage.sync_to_board()
		if stage.has_method("end_plan"):
			stage.end_plan()
	_announce_unplayed(current_plan, false)   # goals the move reached are still announced
	if announce:
		_finish()
	else:
		_playing = false
		_deadline_ms = 0
		FxPool.end_playback()


## IR-176: the outer watchdog ended this move already: stop playing it, quietly (no `finished`).
func abort_playback() -> void:
	if stage != null and stage.has_method("free_cart_rolls"):
		stage.free_cart_rolls()   # IR-297 (7): even when no move is playing
	if _playing:
		_snap_to_final(false)


## IR-177: asks the stage (when it can) to free pictures nobody owns and rebuild missing ones.
func _audit_stage() -> void:
	if stage != null and stage.has_method("audit_pictures"):
		stage.audit_pictures()


## Waits until the clock reaches `until` (ms), or less when skip() is called or the watchdog snaps the move meanwhile.
func _wait_until(until: int, gen: int) -> void:
	while Time.get_ticks_msec() < until and not _skip and gen == _generation:
		if not is_inside_tree():
			return
		await get_tree().process_frame
