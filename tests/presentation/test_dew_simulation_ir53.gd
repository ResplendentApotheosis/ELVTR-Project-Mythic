# Headless simulation: plays levels 31 and 38 (30 until the 26 Dec 2026 level order v2) with the real model and the level bot's move chooser, turns every move's
# events into steps, applies the steps in play order to a view-state obstacle snapshot (no scene) and checks the
# picture never lags the DONE message (handoffs/crew-note-animation-playtest-17dec2026.md section A).
# API: tests/API_CONTRACT.md section 35 (BoardSnapshot.apply_step, AnimationSteps.play_order). Seeds are fixed.
# Check: run the GUT suite on res://tests/presentation.
extends GutTest

const API := preload("res://tests/helpers/anim_api.gd")
const SEEDS: Array[int] = [11, 12, 13]


func _play_level(level: int, seed_value: int) -> Dictionary:
	var path: String = "res://levels/level_%03d.json" % level
	var attempt: LevelAttempt = LevelLoader.load_file(path, {"seed": seed_value})
	assert_not_null(attempt, "level %d loads" % level)
	var out: Dictionary = {"moves": 0, "dew_steps": 0, "dew_goal_done": 0, "problems": []}
	if attempt == null:
		return out
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	var board: BoardModel = attempt.board
	var obstacles: Dictionary = BoardSnapshot.obstacle_grid(board)   # the view's picture
	var problems: Array = out.problems
	while board.moves > 0:
		var move: Dictionary = LevelBot.choose_move(attempt, rng)
		if move.is_empty():
			break
		var before: Dictionary = BoardSnapshot.piece_grid(board)
		var events: Array[BoardEvent]
		if move["action"] == "tap":
			events = MatchResolver.tap(board, move["cell"])
		else:
			events = MatchResolver.swap(board, move["from"], move["to"])
		if events.is_empty():
			break
		out.moves += 1
		var steps: Array[Dictionary] = AnimationSteps.build(events, before, board)
		if String(steps.back().type) != "sync":
			problems.append("move %d: steps do not end with sync" % out.moves)
		var order: Array = API.call_fn(API.STEPS, "play_order", [steps]) as Array
		var seen: int = 0
		for i in order:
			var step: Dictionary = steps[int(i)]
			API.call_fn(API.SNAPSHOT, "apply_step", [obstacles, step, board])
			seen += 1
			if step.type == "dew_given":
				out.dew_steps += 1
			if step.type == "goal_done" and String(step.id) == "OB04":
				out.dew_goal_done += 1
				var drawn: Dictionary = API.dew_cells(obstacles)
				for y in range(board.height):
					for x in range(board.width):
						if board.is_playable(x, y) and not drawn.has(Vector2i(x, y)):
							problems.append("move %d: DONE shown but (%d,%d) has no dew picture" % [out.moves, x, y])
		if seen != steps.size():
			problems.append("move %d: not every step was played" % out.moves)
		var model_dew: Dictionary = API.model_dew(board)
		var drawn_after: Dictionary = API.dew_cells(obstacles)
		if drawn_after.keys().size() != model_dew.keys().size() or not model_dew.keys().all(func(c: Variant) -> bool: return drawn_after.has(c)):
			problems.append("move %d: after sync the picture has %d dew cells, the model %d" % [out.moves, drawn_after.size(), model_dew.size()])
		if String(events.back().type) == "win" or String(events.back().type) == "fail":
			break
	return out


func _check_level(level: int) -> void:
	if not (API.has_fn(API.STEPS, "play_order") and API.has_fn(API.SNAPSHOT, "apply_step")):
		fail_test("needs AnimationSteps.play_order and BoardSnapshot.apply_step (API section 35)")
		return
	var dew_steps: int = 0
	for s in SEEDS:
		var r: Dictionary = _play_level(level, s)
		assert_gt(int(r.moves), 0, "level %d seed %d: the bot made moves" % [level, s])
		assert_eq(r.problems, [], "level %d seed %d" % [level, s])
		dew_steps += int(r.dew_steps)
	assert_gt(dew_steps, 0, "level %d: the moves produced dew_given steps (the check is not vacuous)" % level)


func test_IR53_level_31_view_never_lags_the_dew_goal() -> void:
	_check_level(31)


func test_IR53_level_38_view_never_lags_the_dew_goal() -> void:
	_check_level(38)
