# Plays a move's events on screen, strictly in order, AFTER the game logic has already resolved them.
# It turns events into steps (AnimationSteps), hands each step to a "stage" (the board view, which owns the
# tweens) and waits that step's duration before the next one. Emits `finished` at the end.
# A win finale is spaced out by AnimationSteps.retime_finale (IR-109); skip() jumps to the end of the move (finale and combos).
# Check: F5 the greybox scene, make a match: pieces swap, pop, fall and drop in one after another.
class_name AnimationQueue
extends Node

signal finished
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

var _playing: bool = false
var _skip: bool = false


func is_playing() -> bool:
	return _playing


## Skip (IR-109): the rest of the move is not drawn; the board is shown as it ends and `finished` is sent.
func skip() -> void:
	if _playing:
		_skip = true


## Builds the steps for these events and plays them. `before` = BoardSnapshot.piece_grid(board) taken
## before the move; `board` = the board after it.
func play(events: Array[BoardEvent], before: Dictionary, board: BoardModel, allies_freed_before: int = 0) -> void:
	var steps: Array[Dictionary] = AnimationSteps.build(events, before, board, allies_freed_before)
	finale_playing = not AnimationSteps.retime_finale(steps).is_empty()
	combo_playing = AnimationSteps.needs_skip(steps)   # IR-154: a combo, or any plan longer than 1.5 s
	await play_steps(steps)


## Plays ready-made steps. Each goes to the stage at its start time (a step with "with" starts together
## with that earlier step); the queue waits from one start time to the next.
func play_steps(steps: Array[Dictionary]) -> void:
	_playing = true
	current_plan = steps
	_skip = false
	var starts: Array[float] = AnimationSteps.start_times(steps)
	var clock: float = 0.0
	var played: Dictionary = {}
	for index in AnimationSteps.play_order(steps):
		var step: Dictionary = steps[index]
		var seconds: float = (starts[index] - clock) * slow_motion
		if seconds > 0.0:
			await _wait(seconds)
		if _skip:
			break
		clock = starts[index]
		played[index] = true
		if String(step.get("type", "")) == "goal_done":
			goal_reached.emit(step)
		if stage != null:
			stage.play_step(step)
	if _skip:
		# Jump to the end: goals not announced yet are announced, then the last "sync" makes the picture match the board.
		for index in range(steps.size()):
			var step: Dictionary = steps[index]
			if played.has(index):
				continue
			if String(step.get("type", "")) == "goal_done":
				goal_reached.emit(step)
			elif String(step.get("type", "")) == "sync" and stage != null:
				stage.play_step(step)
	else:
		# Let the last step finish drawing before saying we are done.
		var rest: float = (AnimationSteps.still_time(steps) - clock) * slow_motion   # IR-133: flying debris does not hold the next swap back
		if rest > 0.0:
			await _wait(rest)
	_playing = false
	_skip = false
	finale_playing = false
	combo_playing = false
	finished.emit()


## Waits `seconds`, or less when skip() is called meanwhile.
func _wait(seconds: float) -> void:
	var until: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < until and not _skip:
		await get_tree().process_frame
