# Goal list (HUD) rules of IR-56: a goal the model finished shows total-1 while the queue plays, until its goal_done step.
# Pins GreyboxScene._show_goals as the pure helper GoalHud (API section 36), plus a headless play of levels 30 and 38.
# Check: run the GUT suite on res://tests/presentation.
extends GutTest

const API := preload("res://tests/helpers/anim_api.gd")
const HUD: String = "res://src/presentation/goal_hud.gd"
const SEEDS: Array[int] = [11, 12, 13]


func _ready_hud(fn: String) -> bool:
	if not API.has_fn(HUD, fn):
		fail_test("needs GoalHud.%s (src/presentation/goal_hud.gd, API section 36)" % fn)
		return false
	return true


func _shown(done: int, total: int, playing: bool, was_done: bool, done_now: bool) -> int:
	return int(API.call_fn(HUD, "shown_progress", [done, total, done >= total, playing, was_done, done_now]))


func _is_done(done: int, total: int, playing: bool, was_done: bool, done_now: bool) -> bool:
	return bool(API.call_fn(HUD, "is_done_shown", [done, total, done >= total, playing, was_done, done_now]))


func test_IR56_playing_done_in_model_holds_back_done() -> void:
	if not (_ready_hud("shown_progress") and _ready_hud("is_done_shown")):
		return
	assert_eq(_shown(5, 5, true, false, false), 4, "shows total-1")
	assert_false(_is_done(5, 5, true, false, false), "no DONE yet")


func test_IR56_goal_reached_shows_total_and_done() -> void:
	if not (_ready_hud("shown_progress") and _ready_hud("is_done_shown")):
		return
	assert_eq(_shown(5, 5, true, false, true), 5)
	assert_true(_is_done(5, 5, true, false, true))
	# done_now wins even when the model count is lower (current behaviour)
	assert_eq(_shown(3, 5, true, false, true), 5)
	assert_true(_is_done(3, 5, true, false, true))


func test_IR56_was_done_before_the_move_shows_done() -> void:
	if not (_ready_hud("shown_progress") and _ready_hud("is_done_shown")):
		return
	assert_eq(_shown(5, 5, true, true, false), 5)
	assert_true(_is_done(5, 5, true, true, false))


func test_IR56_not_playing_shows_model_count_and_done() -> void:
	if not (_ready_hud("shown_progress") and _ready_hud("is_done_shown")):
		return
	assert_eq(_shown(5, 5, false, false, false), 5)
	assert_true(_is_done(5, 5, false, false, false))
	assert_eq(_shown(2, 5, false, false, false), 2)
	assert_false(_is_done(2, 5, false, false, false))


func test_IR56_total_minus_two_shows_its_model_count() -> void:
	if not (_ready_hud("shown_progress") and _ready_hud("is_done_shown")):
		return
	assert_eq(_shown(3, 5, true, false, false), 3)
	assert_eq(_shown(0, 5, true, false, false), 0)
	assert_false(_is_done(3, 5, true, false, false))


func test_IR56_total_minus_one_shows_its_model_count() -> void:
	if not _ready_hud("shown_progress"):
		return
	assert_eq(_shown(4, 5, true, false, false), 4)


func test_IR56_zero_total_goal_never_goes_negative() -> void:
	if not (_ready_hud("shown_progress") and _ready_hud("is_done_shown")):
		return
	assert_eq(_shown(0, 0, true, false, false), 0, "max(total-1, 0)")
	assert_eq(_shown(0, 0, false, false, false), 0)
	# 0 >= 0, so a zero-total goal always reads DONE (current behaviour, see report)
	assert_true(_is_done(0, 0, true, false, false))


func test_IR56_not_done_goals_are_untouched_by_play_state() -> void:
	if not _ready_hud("shown_progress"):
		return
	for playing in [true, false]:
		for was in [true, false]:
			assert_eq(_shown(2, 6, playing, was, false), 2, "playing %s was_done %s" % [playing, was])


func test_IR56_fragment_goal_uses_the_same_path() -> void:
	if not _ready_hud("shown_progress"):
		return
	assert_eq(_shown(1, 1, true, false, false), 0, "a 1-unit fragment goal shows 0 / 1 until goal_done")
	assert_eq(_shown(1, 1, true, false, true), 1)
	assert_eq(_shown(1, 1, false, false, false), 1)


func test_IR56_was_done_recorded_when_not_playing_and_done() -> void:
	if not _ready_hud("next_was_done"):
		return
	assert_true(bool(API.call_fn(HUD, "next_was_done", [false, true, false])))
	assert_true(bool(API.call_fn(HUD, "next_was_done", [true, true, false])))


func test_IR56_was_done_erased_when_not_playing_and_not_done() -> void:
	if not _ready_hud("next_was_done"):
		return
	assert_false(bool(API.call_fn(HUD, "next_was_done", [true, false, false])))
	assert_false(bool(API.call_fn(HUD, "next_was_done", [false, false, false])))


func test_IR56_was_done_unchanged_while_playing() -> void:
	if not _ready_hud("next_was_done"):
		return
	assert_true(bool(API.call_fn(HUD, "next_was_done", [true, true, true])))
	assert_false(bool(API.call_fn(HUD, "next_was_done", [false, true, true])))
	assert_true(bool(API.call_fn(HUD, "next_was_done", [true, false, true])))
	assert_false(bool(API.call_fn(HUD, "next_was_done", [false, false, true])))


# ---------------------------------------------------------------- integration

func _goal_index(attempt: LevelAttempt, id: String) -> int:
	var goals: Array = LevelLoader.goal_list(attempt.level)
	for i in range(goals.size()):
		if String(goals[i].get("obstacle", "")) == id:
			return i
	return -1


func _play_hud(level: int, seed_value: int) -> Dictionary:
	var attempt: LevelAttempt = LevelLoader.load_file("res://levels/level_%03d.json" % level, {"seed": seed_value})
	assert_not_null(attempt, "level %d loads" % level)
	var out: Dictionary = {"goal_done_steps": 0, "problems": []}
	if attempt == null:
		return out
	var g: int = _goal_index(attempt, "OB04")
	assert_gte(g, 0, "level %d has an OB04 goal" % level)
	if g < 0:
		return out
	var problems: Array = out.problems
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	var board: BoardModel = attempt.board
	var tracker: GoalTracker = attempt.tracker
	var was_done: bool = false
	var moves: int = 0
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
		moves += 1
		var done: int = tracker.goal_units_done(g)
		var total: int = tracker.goal_units_total(g)
		var steps: Array[Dictionary] = AnimationSteps.build(events, before, board)
		var order: Array = API.call_fn(API.STEPS, "play_order", [steps]) as Array
		var done_now: bool = false
		# HUD right after the move starts, before any step is handed over
		if not done_now and not was_done and done >= total and _is_done(done, total, true, was_done, done_now):
			problems.append("move %d: DONE shown at the start of the animation" % moves)
		for i in order:
			var step: Dictionary = steps[int(i)]
			if step.type == "goal_done" and int(step.goal) == g:
				done_now = true
				out.goal_done_steps += 1
			var shown_done: bool = _is_done(done, total, true, was_done, done_now)
			if done >= total and not was_done:
				if done_now != shown_done:
					problems.append("move %d: DONE %s but goal_done reached %s" % [moves, shown_done, done_now])
			elif done >= total and not shown_done:
				problems.append("move %d: DONE lost" % moves)
		if done >= total and not was_done and not done_now:
			problems.append("move %d: goal finished in the model but no goal_done step" % moves)
		# queue finished: HUD shows the model
		if _is_done(done, total, false, was_done, done_now) != (done >= total):
			problems.append("move %d: after the queue DONE differs from the model" % moves)
		was_done = bool(API.call_fn(HUD, "next_was_done", [was_done, done >= total, false]))
		var last: String = String(events.back().type)
		if last == "win" or last == "fail":
			break
	return out


func _check_level(level: int) -> void:
	for fn in ["shown_progress", "is_done_shown", "next_was_done"]:
		if not _ready_hud(fn):
			return
	if not API.has_fn(API.STEPS, "play_order"):
		fail_test("needs AnimationSteps.play_order (API section 35)")
		return
	var seen: int = 0
	for s in SEEDS:
		var r: Dictionary = _play_hud(level, s)
		assert_eq(r.problems, [], "level %d seed %d" % [level, s])
		seen += int(r.goal_done_steps)
	assert_gt(seen, 0, "level %d: the OB04 goal_done step was reached (the check is not vacuous)" % level)


func test_IR56_level_31_hud_not_done_before_goal_done_step() -> void:
	_check_level(31)


func test_IR56_level_38_hud_not_done_before_goal_done_step() -> void:
	_check_level(38)
