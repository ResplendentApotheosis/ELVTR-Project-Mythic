# GUT tests for AnimationQueue playing dew steps (IR-53, IR-56 presentation). A fake stage records the order steps are
# handed over. API: tests/API_CONTRACT.md section 35 (the queue starts a step with "with" at its target's start time).
# Check: run the GUT suite on res://tests/presentation.
extends GutTest


class FakeStage extends Node:
	var log: Array = []

	func play_step(step: Dictionary) -> void:
		log.append(String(step.type))


func _steps_with_dew() -> Array[Dictionary]:
	return [
		{"type": "fire", "name": "rocket_fire", "cell": Vector2i(0, 0), "cells": [], "duration": 0.2},
		{"type": "clear", "cells": [], "lifted": [], "duration": 0.12},
		{"type": "dew_given", "cell": Vector2i(0, 0), "source": "special", "duration": 0.2, "with": 0},
		{"type": "goal_done", "goal": 0, "id": "OB04", "fragment": false, "duration": 0.0},
		{"type": "outcome", "name": "win", "data": {}, "duration": 0.0},
		{"type": "sync", "duration": 0.0},
	]


func _run() -> Array:
	var queue: AnimationQueue = AnimationQueue.new()
	var stage: FakeStage = FakeStage.new()
	add_child_autofree(queue)
	add_child_autofree(stage)
	queue.stage = stage
	queue.slow_motion = 0.05
	var log: Array = stage.log
	queue.goal_reached.connect(func(_s: Dictionary) -> void: log.append("goal_reached"))
	queue.finished.connect(func() -> void: log.append("finished"))
	await queue.play_steps(_steps_with_dew())
	return log


func test_IR53_queue_hands_the_dew_over_right_after_its_fire_before_the_clear() -> void:
	var log: Array = await _run()
	assert_eq(log.slice(0, 3), ["fire", "dew_given", "clear"], "the splash starts with the fire, not after the clear")


func test_IR56_goal_reached_comes_after_the_dew_was_drawn() -> void:
	var log: Array = await _run()
	assert_true(log.find("goal_reached") > log.find("dew_given"), "DONE shows only after the dew step played")


func test_IR56_sync_plays_after_win_and_finished_is_last() -> void:
	var log: Array = await _run()
	assert_eq(log.slice(log.size() - 3), ["outcome", "sync", "finished"], "sync is played, and finished comes after it")
	assert_eq(log.count("sync"), 1)
