# GUT tests for IR-365 (30 Dec 2026, OWNER DECISION; also IR-367 (8) and IR-367 test 10): no change of step order, timing or held picture may change the final board, the events or the order of seeded refill draws.
# The same level, seed and bot moves are played twice: once on the logic only, once with the animation plan BUILT (AnimationSteps.build + retime_finale) and every held picture read (PictureTimeline.held_pictures_at,
# when it exists). Boards, event lists, goals, coins and the board's random-number state after each move (the refill draw order) must be equal. Pure logic, no scene needed; needs no new API (the held read is
# skipped until the API exists). Check: run this file with -gselect=test_invariant_ir365 (about 2 minutes).
extends GutTest

const PB := preload("res://tests/helpers/picture_bare.gd")
const LEVELS: Array[int] = [2, 3, 6, 10, 15, 18, 20, 21, 25]
const SEEDS: Array[int] = [1, 2, 3]
const MOVES: int = 25


func _play(level: int, seed_value: int, with_plan: bool) -> Dictionary:
	var path: String = "user://zf_ir365_save.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	var save: SaveService = SaveService.new(path, func() -> int: return 1000000)
	save.debug_set({"next_level": level, "coins": 1000, "lives": 5, "booster_tutorial_done": ["hoof_tap", "tail_slam", "peach_toss", "feather_fan"]})
	var session: LevelSession = LevelSession.new(LevelLoader.level_path(level), save)
	session.debug_jump_to_level(level)
	var out: Dictionary = {"events": [], "grids": [], "goals": [], "coins": [], "rng": []}
	if not session.start({"pre_boosters": [], "seed": seed_value * 7919 + level}):
		return out
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value * 1000 + level
	var n: int = 0
	while session.state == LevelSession.PLAYING and n < MOVES:
		n += 1
		var move: Dictionary = LevelBot.choose_move(session.attempt, rng)
		if move.is_empty():
			break
		var before: Dictionary = BoardSnapshot.piece_grid(session.board())
		var events: Array[BoardEvent] = session.tap(move.cell) if move.action == "tap" else session.swap(move.from, move.to)
		if events.is_empty():
			break
		if with_plan:
			var steps: Array[Dictionary] = AnimationSteps.build(events, before, session.board(), 0)
			AnimationSteps.retime_finale(steps)
			if PB.held_api():
				var total: float = AnimationSteps.total_duration(steps)
				var t: float = 0.0
				while t <= total:
					PB.held_at(steps, t, before)
					t += 1.0 / 20.0
		var sig: Array[String] = []
		for e in events:
			sig.append("%s|%s|%s|%s|%s|%s|%s" % [e.type, str(e.cell), str(e.cells), e.color, e.kind, e.source, var_to_str(e.data)])
		out.events.append(sig)
		out.grids.append(BoardSnapshot.piece_grid(session.board()))
		out.goals.append(session.goal_rows())
		out.coins.append(session.coins())
		out.rng.append(session.board().rng.state)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	return out


func test_IR365_1_the_fuzz_set_on_logic_only_and_with_the_built_plan_and_held_pictures_is_identical() -> void:
	var bad: Array[String] = []
	var moves: int = 0
	for level in LEVELS:
		for sd in SEEDS:
			var plain: Dictionary = _play(level, sd, false)
			var planned: Dictionary = _play(level, sd, true)
			moves += (plain.events as Array).size()
			var tag: String = "L%d seed %d" % [level, sd]
			if plain.events != planned.events:
				bad.append("%s: events differ" % tag)
			if plain.grids != planned.grids:
				bad.append("%s: final boards differ" % tag)
			if plain.rng != planned.rng:
				bad.append("%s: the seeded refill draw state differs (draw order changed)" % tag)
			if plain.goals != planned.goals or plain.coins != planned.coins:
				bad.append("%s: goals or coins differ" % tag)
	print("IR365 compared %d moves over %d runs" % [moves, LEVELS.size() * SEEDS.size()])
	assert_gt(moves, 150, "the fuzz set has moves")
	assert_eq(bad.size(), 0, "logic-only and built-plan runs equal: %s" % "; ".join(bad.slice(0, 8)))


func test_IR365_3_two_logic_only_runs_of_the_same_seeds_are_identical_the_bot_is_deterministic() -> void:
	for pair in [[25, 1], [10, 2]]:
		var a: Dictionary = _play(int(pair[0]), int(pair[1]), false)
		var b: Dictionary = _play(int(pair[0]), int(pair[1]), false)
		assert_gt((a.events as Array).size(), 0, "L%d seed %d has moves" % [pair[0], pair[1]])
		assert_eq(a.events, b.events, "L%d seed %d: events repeat" % [pair[0], pair[1]])
		assert_eq(a.rng, b.rng, "L%d seed %d: the draw state repeats" % [pair[0], pair[1]])
