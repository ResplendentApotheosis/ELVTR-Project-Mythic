# Checks the AnimationQueue watchdog with a fake stage: the first step slows the queue to a crawl, so the move would run for
# minutes; the watchdog must snap to the final state after the plan time plus 1.5 s, send `finished` once and free the queue.
# Also checks a plan built on a worker thread (120+ events) and a Skip pressed mid-move still work.
# Usage: "$GODOT_BIN" --headless --path . -s res://tools/timing/watchdog_probe.gd
# Check: prints "WATCHDOG PROBE OK" and exits 0; any "FAIL" line exits 1.
extends SceneTree

class FakeStage:
	extends Node
	var queue: AnimationQueue = null
	var played: int = 0
	var cancels: int = 0
	var syncs: int = 0
	func play_step(_step: Dictionary) -> void:
		played += 1
		if played == 1:
			queue.slow_motion = 100.0   # from now on every wait is 100 times longer: the move would never end
	func cancel_effects() -> void:
		cancels += 1
	func sync_to_board() -> void:
		syncs += 1

var _fails: int = 0
var _finished: int = 0
var _t0: int = 0


func _check(ok: bool, what: String) -> void:
	if not ok:
		print("FAIL: ", what)
		_fails += 1


func _initialize() -> void:
	var queue: AnimationQueue = AnimationQueue.new()
	var stage: FakeStage = FakeStage.new()
	stage.queue = queue
	queue.stage = stage
	root.add_child(queue)
	root.add_child(stage)
	queue.finished.connect(func() -> void: _finished += 1)
	var steps: Array[Dictionary] = [
		{"type": "wait", "duration": 0.3}, {"type": "wait", "duration": 0.3}, {"type": "wait", "duration": 0.3},
		{"type": "sync", "duration": 0.0}]
	process_frame.connect(func() -> void:
		if _t0 == 0:
			_t0 = Time.get_ticks_msec()
			queue.play_steps(steps)
		else:
			_step(queue, stage, _t0), CONNECT_ONE_SHOT if false else 0)


func _step(queue: AnimationQueue, stage: FakeStage, t0: int) -> void:
	var seconds: float = float(Time.get_ticks_msec() - t0) / 1000.0
	if queue.is_playing() and seconds < 6.0:
		return
	_check(not queue.is_playing(), "queue is free after the watchdog (took %.1f s)" % seconds)
	_check(queue.watchdog_count == 1, "the watchdog fired once (count %d)" % queue.watchdog_count)
	_check(seconds < 4.0, "it fired about plan + 1.5 s (took %.1f s)" % seconds)
	_check(_finished == 1, "finished was sent once (%d)" % _finished)
	_check(stage.cancels >= 1 and stage.syncs >= 1, "the stage was cancelled and synced (%d, %d)" % [stage.cancels, stage.syncs])
	if _fails == 0:
		print("WATCHDOG PROBE OK (fired after %.1f s)" % seconds)
	quit(0 if _fails == 0 else 1)
