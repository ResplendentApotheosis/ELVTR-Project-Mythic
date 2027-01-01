# GUT tests for IR-391 (1 Jan 2027): in ALL plans no stretch longer than 0.25 s with nothing moving while input or Skip is closed; a rule wait does not exempt (Rocket beam then Crane wait).
# Uses the plan logic of tools/timing/hang_log.gd (kinds "mid" and "tail"), the four regression cases (L9 s4 m10, L19 s2 m3, L21 s1 m8, L24 s1 m16; else the closest case by sweeping seeds 1-8) and a seeded sweep (levels 1-40, seeds 1-4, 20 moves). Throwaway save only.
# Check: run with -gselect=test_stillness_ir391 (about 3 min). The top 10 worst stretches are printed.
extends GutTest

const FP := preload("res://tests/helpers/fuzz_plan.gd")
const LIMIT: float = 0.25
const DT: float = 1.0 / 60.0
const IDLE: Array[String] = ["wait", "sync", "pop_span", "outcome", "debris", "cart_roll_off"]
const SAVE_PATH: String = "user://zf_stillness_ir391_save.json"
const CASES: Array[Array] = [[9, 4, 10], [19, 2, 3], [21, 1, 8], [24, 1, 16]]


func _motion(steps: Array[Dictionary], starts: Array[float]) -> Array[Array]:
	var ivs: Array[Array] = []
	for i in range(steps.size()):
		var t: String = String(steps[i].type)
		var d: float = float(steps[i].get("duration", 0.0))
		if d <= 0.0 or IDLE.has(t):
			continue
		if FP.STRICT.has(t) or String(steps[i].get("hold_rule", "")) == "IR-332":
			ivs.append([starts[i], starts[i] + d, i])
	ivs.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	return ivs


## Pure: gaps over `limit` between motion intervals [start, end, ...] and from the last motion to `open_t`. Returns [[from, to, kind], ...].
func gaps_of(ivs: Array, open_t: float, limit: float) -> Array[Array]:
	var out: Array[Array] = []
	var reach: float = 0.0
	for iv in ivs:
		if float(iv[0]) - reach > limit:
			out.append([reach, float(iv[0]), "mid"])
		reach = maxf(reach, float(iv[1]))
	if open_t - reach > limit:
		out.append([reach, open_t, "tail"])
	return out


func _moving_now(steps: Array[Dictionary], before: Dictionary, t: float) -> bool:
	if not PictureTimeline.moving_at(steps, t, before).is_empty():
		return true
	return not PictureTimeline.lantern_floats_at(steps, t).is_empty()


## Stretches over LIMIT in one plan: [{start, len, kind}] confirmed on the picture timeline in 1/60 s steps.
func stretches(steps: Array[Dictionary], before: Dictionary) -> Array[Dictionary]:
	var starts: Array[float] = AnimationSteps.start_times(steps)
	var open_t: float = AnimationSteps.input_open_time(steps)
	var out: Array[Dictionary] = []
	for g in gaps_of(_motion(steps, starts), open_t, LIMIT):
		var run_start: float = -1.0
		var t: float = float(g[0])
		var end: float = float(g[1])
		while t < end - 0.0001:
			if _moving_now(steps, before, t):
				if run_start >= 0.0 and t - run_start > LIMIT:
					out.append({"start": run_start, "len": t - run_start, "kind": g[2]})
				run_start = -1.0
			elif run_start < 0.0:
				run_start = t
			t += DT
		if run_start >= 0.0 and end - run_start > LIMIT:
			out.append({"start": run_start, "len": end - run_start, "kind": g[2]})
	return out


## Plays `max_moves` bot moves; calls `cb(move_no, steps, before)` for each; cb returns true to stop.
func play(level: int, sd: int, max_moves: int, cb: Callable) -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	var save: SaveService = SaveService.new(SAVE_PATH, func() -> int: return 1000000)
	save.debug_set({"next_level": level, "coins": 1000, "lives": 5, "booster_tutorial_done": ["hoof_tap", "tail_slam", "peach_toss", "feather_fan"]})
	var session: LevelSession = LevelSession.new(LevelLoader.level_path(level), save)
	session.debug_jump_to_level(level)
	if session.start({"pre_boosters": [], "seed": sd * 7919 + level}):
		var rng: RandomNumberGenerator = RandomNumberGenerator.new()
		rng.seed = sd * 1000 + level
		var n: int = 0
		while session.state == LevelSession.PLAYING and n < max_moves:
			n += 1
			var move: Dictionary = LevelBot.choose_move(session.attempt, rng)
			if move.is_empty():
				break
			var before: Dictionary = BoardSnapshot.piece_grid(session.board())
			var events: Array[BoardEvent] = session.tap(move.cell) if move.action == "tap" else session.swap(move.from, move.to)
			if events.is_empty():
				break
			var steps: Array[Dictionary] = AnimationSteps.build(events, before, session.board(), 0)
			AnimationSteps.retime_finale(steps)
			if bool(cb.call(n, steps, before)):
				break
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))


## A Rocket beam fire step followed later by a Crane fire step.
func beam_then_crane(steps: Array[Dictionary]) -> bool:
	var seen_beam: bool = false
	for s in steps:
		if String(s.type) != "fire":
			continue
		var nm: String = String(s.get("name", ""))
		if nm == "rocket_fire" and s.has("beam"):
			seen_beam = true
		elif seen_beam and nm.begins_with("crane_"):
			return true
	return false


func _worst(steps: Array[Dictionary], before: Dictionary) -> float:
	var w: float = 0.0
	for s in stretches(steps, before):
		w = maxf(w, float(s.len))
	return w


func _regression(level: int, sd: int, move: int) -> void:
	var res: Dictionary = {"found": false, "worst": 0.0, "used": ""}
	play(level, sd, move, func(n: int, steps: Array[Dictionary], before: Dictionary) -> bool:
		if n == move:
			res.found = true
			res.worst = _worst(steps, before)
			res.used = "L%d seed %d move %d (beam then crane: %s)" % [level, sd, n, str(beam_then_crane(steps))]
			res.exact = beam_then_crane(steps)
		return false)
	if not bool(res.get("exact", false)):
		# different board on this build: closest case = same level, any seed 1-8, a move with a Rocket beam then a Crane move
		var best: Dictionary = {}
		for s2 in range(1, 9):
			play(level, s2, 30, func(n: int, steps: Array[Dictionary], before: Dictionary) -> bool:
				if beam_then_crane(steps):
					var w: float = _worst(steps, before)
					if best.is_empty() or w > float(best.worst):
						best = {"worst": w, "used": "L%d seed %d move %d (closest case, beam then crane)" % [level, s2, n]}
				return false)
		if not best.is_empty():
			res = best
			res.found = true
	print("IR-391 regression L%d s%d m%d used: %s worst stretch %.2f s" % [level, sd, move, res.used, float(res.worst)])
	if not bool(res.found):
		fail_test("L%d: no move with a Rocket beam then a Crane move found in seeds 1-8 (report to owner)" % level)
		return
	assert_lte(float(res.worst), LIMIT + 0.0001, "%s: longest stretch with nothing moving is at most 0.25 s" % str(res.used))


func test_IR391_1_level_9_seed_4_move_10() -> void:
	_regression(9, 4, 10)


func test_IR391_1_level_19_seed_2_move_3() -> void:
	_regression(19, 2, 3)


func test_IR391_1_level_21_seed_1_move_8() -> void:
	_regression(21, 1, 8)


func test_IR391_1_level_24_seed_1_move_16() -> void:
	_regression(24, 1, 16)


func test_IR391_2_a_beam_ending_at_1_00_and_a_crane_at_1_30_with_nothing_else_moving_fails() -> void:
	var g: Array[Array] = gaps_of([[0.0, 1.0, 0], [1.3, 2.0, 1]], 2.0, LIMIT)
	assert_eq(g.size(), 1, "one stretch found")
	if g.size() == 1:
		assert_almost_eq(float(g[0][1]) - float(g[0][0]), 0.30, 0.001, "0.30 s stretch")


func test_IR391_3_a_fading_clear_covering_the_gap_passes() -> void:
	var g: Array[Array] = gaps_of([[0.0, 1.0, 0], [1.0, 1.3, 1], [1.3, 2.0, 2]], 2.0, LIMIT)
	assert_eq(g.size(), 0, "a fade between beam and Crane counts as moving")


func test_IR391_4_sweep_levels_1_to_40_seeds_1_to_4_no_stretch_over_0_25_s_in_any_plan() -> void:
	var bad: Array[Dictionary] = []
	var cnt: Array[int] = [0]
	for level in range(1, 41):
		for sd in range(1, 5):
			play(level, sd, 20, func(n: int, steps: Array[Dictionary], before: Dictionary) -> bool:
				cnt[0] += 1
				for s in stretches(steps, before):
					var row: Dictionary = s.duplicate()
					row.level = level
					row.seed = sd
					row.move = n
					bad.append(row)
				return false)
	var n_moves: int = cnt[0]
	bad.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.len) > float(b.len))
	print("IR-391 sweep: moves %d, stretches over 0.25 s: %d" % [n_moves, bad.size()])
	for i in range(mini(10, bad.size())):
		var b: Dictionary = bad[i]
		print("  worst %d: L%d seed %d move %d start %.2f len %.2f %s" % [i + 1, b.level, b.seed, b.move, b.start, b.len, b.kind])
	assert_eq(bad.size(), 0, "stretches over 0.25 s with nothing moving (mid and tail): %d in %d moves" % [bad.size(), n_moves])
