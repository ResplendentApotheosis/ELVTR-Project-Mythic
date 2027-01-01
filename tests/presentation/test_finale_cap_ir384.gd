# GUT tests for IR-384 (owner chat 1 Jan 2027, item 3; OQ-407 defaults): the win finale lasts at most 2.5 s (NOT scaled by any pace factor) from the settle to the Level won pop-up, the leftover Rockets
# appear within 0.15 s of each other and fire in the same frame, the Moves counter ticks N ... 0 visibly (each value 2 frames or more when N is 20 or less, 0 reached by take-off), no 0.25 s still stretch, the pop-up always opens.
# Three layers: FinalePlan numbers (N = 1, 2, 5, 11, 30, 60, 200), the real winning-move plans of levels 1 to 3 (retime_finale), and the built scene (levels 2 and 3 with 5 and 11 leftover moves).
# NEW API (tests/API_CONTRACT_h.md H4): FinalePlan.build(n) keys "counter_ticks" [{t, value}], "pop_up_at" (s from the first appearance). Check: run this file with -gselect=test_finale_cap_ir384.
extends GutTest

const FG := preload("res://tests/helpers/frame_gate.gd")
const FH := preload("res://tests/helpers/flow_h.gd")
const UF := preload("res://tests/helpers/ui_fixes.gd")
const R3 := preload("res://tests/helpers/round3.gd")
const CAP: float = 2.5
const FRAME: float = 1.0 / 60.0
const EPS: float = 0.0006
const STILL_MAX: float = 0.25
const APPEAR_SPAN: float = 0.15
const TICK_WINDOW: float = 1.0
var _paths: Array = []


func after_each() -> void:
	UF.cleanup(_paths)
	_paths = []


# ---------------------------------------------------------------- FinalePlan numbers

func test_IR384_plan_the_cap_is_2_5_s_for_every_leftover_count_and_is_not_scaled() -> void:
	for n in [1, 2, 5, 11, 30, 60, 200]:
		var p: Dictionary = FinalePlan.build(n)
		assert_lte(float(p.end), CAP + EPS, "n=%d: the finale ends by 2.5 s (got %.3f)" % [n, float(p.end)])
		assert_eq(int(p.coins), 20 + 5 * n, "n=%d: coins 20 + 5 per Rocket" % n)
		var popup: Variant = p.get("pop_up_at", null)
		assert_true(popup != null, "n=%d: the plan names the pop-up time 'pop_up_at' (tests/API_CONTRACT_h.md H4)" % n)
		if popup != null:
			assert_lte(float(popup), CAP + EPS, "n=%d: the pop-up's first frame is at most 2.5 s after the settle" % n)
			assert_gte(float(popup), float(p.end) - EPS, "n=%d: the pop-up opens at the end of the finale" % n)
			assert_lte(float(popup), float(p.end) + 0.1 + EPS, "n=%d: at most 0.1 s after the last motion" % n)


func test_IR384_plan_rockets_appear_within_0_15_s_and_fire_in_the_same_frame() -> void:
	for n in [2, 5, 11, 30, 60, 200]:
		var p: Dictionary = FinalePlan.build(n)
		var ap: Array = p.appear_starts
		var fs: Array = p.fire_starts
		assert_eq(ap.size(), n)
		assert_eq(fs.size(), n)
		assert_lte(float(ap[n - 1]) - float(ap[0]), APPEAR_SPAN + EPS, "n=%d: all appear within 0.15 s (got %.3f)" % [n, float(ap[n - 1]) - float(ap[0])])
		assert_lte(float(fs[n - 1]) - float(fs[0]), FRAME + EPS, "n=%d: all fire in the same frame (span %.4f s)" % [n, float(fs[n - 1]) - float(fs[0])])
		assert_gte(float(fs[0]), float(ap[n - 1]) - EPS, "n=%d: none fires before the last has appeared" % n)


func test_IR384_plan_the_counter_ticks_every_value_from_n_to_0_in_order_and_reaches_0_by_take_off() -> void:
	for n in [1, 2, 5, 11, 20]:
		var p: Dictionary = FinalePlan.build(n)
		var ticks: Array = p.get("counter_ticks", [])
		assert_eq(ticks.size(), n + 1, "n=%d: one tick per value N ... 0 ('counter_ticks', API_CONTRACT_h.md H4)" % n)
		if ticks.size() != n + 1:
			continue
		for k in range(n + 1):
			assert_eq(int(ticks[k].value), n - k, "n=%d: tick %d shows %d" % [n, k, n - k])
			if k > 0:
				assert_gte(float(ticks[k].t) - float(ticks[k - 1].t), 2.0 * FRAME - EPS, "n=%d: every value is shown at least 2 frames" % n)
		assert_lte(float(ticks[n].t), TICK_WINDOW + EPS, "n=%d: the counter is at 0 within 1.0 s of the settle" % n)
		assert_lte(float(ticks[n].t), float((p.fire_starts as Array)[0]) + EPS, "n=%d: 0 is reached by take-off" % n)
		assert_gt(float(ticks[1].t) - float(ticks[0].t), 0.0, "it never jumps from N to 0")


func test_IR384_4_sixty_leftover_moves_still_fit_2_5_s_with_all_coins_and_0_by_take_off() -> void:
	var p: Dictionary = FinalePlan.build(60)
	assert_lte(float(p.end), CAP + EPS)
	assert_eq(int(p.coins), 20 + 5 * 60, "20 + 5 x 60 coins")
	assert_eq((p.fire_starts as Array).size(), 60, "all 60 Rockets")
	var ticks: Array = p.get("counter_ticks", [])
	assert_gt(ticks.size(), 1, "the counter ticks")
	if not ticks.is_empty():
		assert_eq(int(ticks[ticks.size() - 1].value), 0, "it ends at 0")
		assert_lte(float(ticks[ticks.size() - 1].t), float((p.fire_starts as Array)[0]) + EPS, "0 by take-off (values may skip with N over 30, IR-384 (7))")


func test_IR384_6_no_finale_on_the_last_move() -> void:
	var p: Dictionary = FinalePlan.build(0)
	assert_false(bool(p.has_finale))
	assert_false(bool(p.has_skip))
	assert_eq(float(p.end), 0.0)


# ---------------------------------------------------------------- the real winning-move plans

func test_IR384_1_real_wins_of_levels_1_to_3_settle_to_plan_end_is_at_most_2_5_s_fire_together_and_never_still_for_0_25_s() -> void:
	var seen: int = 0
	for level in [1, 2, 3]:
		var win: Dictionary = FG.find_win(level)
		if win.is_empty():
			continue
		var session: LevelSession = FG.session_before_win(level, win)
		var move: Dictionary = (win.moves as Array)[(win.moves as Array).size() - 1]
		var before: Dictionary = BoardSnapshot.piece_grid(session.board())
		var events: Array[BoardEvent] = session.tap(move.cell) if move.action == "tap" else session.swap(move.from, move.to)
		var steps: Array[Dictionary] = AnimationSteps.build(events, before, session.board(), 0)
		AnimationSteps.retime_finale(steps)
		var st: Array[float] = AnimationSteps.start_times(steps)
		var first_app: float = -1.0
		var fires: Array[float] = []
		var apps: Array[float] = []
		for i in range(steps.size()):
			if String(steps[i].type) == "special" and bool(steps[i].get("finale", false)):
				apps.append(st[i])
				if first_app < 0.0:
					first_app = st[i]
			if String(steps[i].type) == "fire" and String(steps[i].get("name", "")) == "rocket_fire" and steps[i].has("finale_index"):
				fires.append(st[i])
		assert_gt(first_app, -1.0, "L%d: the plan has finale appearances" % level)
		if first_app < 0.0:
			continue
		seen += 1
		var total: float = AnimationSteps.total_duration(steps)
		print("IR-384 L%d (%d left): settle %.3f s, plan end %.3f s, finale %.3f s" % [level, int(win.left), first_app, total, total - first_app])
		assert_lte(total - first_app, CAP + EPS, "L%d (%d Rockets): settle to plan end is at most 2.5 s" % [level, int(win.left)])
		apps.sort()
		fires.sort()
		assert_lte(apps[apps.size() - 1] - apps[0], APPEAR_SPAN + EPS, "L%d: Rockets appear within 0.15 s" % level)
		assert_lte(fires[fires.size() - 1] - fires[0], FRAME + EPS, "L%d: Rockets fire in the same frame (span %.3f s)" % [level, fires[fires.size() - 1] - fires[0]])
		var still: float = FH.still_run(steps, before, first_app, total)
		assert_lte(still, STILL_MAX + EPS, "L%d: no stretch of %.3f s with nothing moving (at most 0.25 s)" % [level, still])
	assert_gt(seen, 0, "a finale win was found")


# ---------------------------------------------------------------- the built scene

## Opens throwaway level `id` with `moves` moves (the primed swap wins at once), plays it and records every frame: the Moves counter text, the page, when the finale starts.
func _scene_finale(id: int, moves: int) -> Dictionary:
	var o: Dictionary = await UF.open(self, id, moves, UF.NEAR)
	_paths.append_array(o.paths)
	var scene: Control = o.scene
	var guard: int = 0
	while scene.get("_story") != null and guard < 30:
		if (scene.get("_story") as StoryPlayer).skip_available():
			scene.call("_on_story_skip")
		else:
			scene.call("_on_story_tap")
		guard += 1
	await get_tree().process_frame
	UF.prime(scene)
	var queue: AnimationQueue = scene.get("queue")
	var hud: Node = scene.get("hud")
	var old_fps: int = Engine.max_fps
	Engine.max_fps = 60
	UF.swap(scene)
	var t0: int = Time.get_ticks_usec()
	var frames: Array[Dictionary] = []
	var popup_t: float = -1.0
	var view: GreyboxBoardView = scene.get("board_grid")
	var prev: Dictionary = {}
	var plan_seen: Array = []
	while true:
		var t: float = float(Time.get_ticks_usec() - t0) / 1000000.0
		var snap: Dictionary = {}
		for n in get_tree().get_nodes_in_group("piece_pictures"):
			if view.is_ancestor_of(n) and n is Node2D:
				snap[n.get_instance_id()] = [(n as Node2D).position, (n as Node2D).scale]
		if not queue.current_plan.is_empty():
			plan_seen = queue.current_plan.duplicate()
		var dying: int = get_tree().get_nodes_in_group("dying_pictures").size()
		var moving: bool = dying > 0 or snap != prev
		prev = snap
		var counter: String = String((hud.get("_moves_value") as Label).text) if hud != null and hud.get("_moves_value") != null else ""
		frames.append({"t": t, "counter": counter, "moving": moving, "playing": queue.is_playing(), "page": String(scene.call("_current_page"))})
		if popup_t < 0.0 and String(scene.call("_current_page")) == "win":
			popup_t = t
		if (popup_t >= 0.0 and t > popup_t + 0.3) or t > 8.0:
			break
		await get_tree().process_frame
	Engine.max_fps = old_fps
	var plan: Array[Dictionary] = []
	plan.assign(plan_seen)
	return {"scene": scene, "frames": frames, "popup_t": popup_t, "plan": plan}


func _check_scene(id: int, left: int) -> void:
	var r: Dictionary = await _scene_finale(id, left + 1)
	var scene: Control = r.scene
	var session: LevelSession = scene.get("session")
	assert_eq(session.state, LevelSession.WON, "L%d: won" % id)
	assert_gt(float(r.popup_t), 0.0, "L%d (%d left): the Level won pop-up opens (a finale that ends with Moves 0 and no pop-up FAILS)" % [id, left])
	assert_eq(String(scene.call("_current_page")), "win", "L%d: the pop-up is the page on screen" % id)
	assert_true((scene.get("popups") as GreyboxPopups).current_page() == "win", "L%d: the win panel is visible" % id)
	var frames: Array = r.frames
	# the settle: the first frame from which the finale runs = the first appearance step's start (plan), else the swap's end
	var settle: float = 0.0
	var plan: Array = r.plan
	if not plan.is_empty():
		var typed: Array[Dictionary] = []
		for s in plan:
			typed.append(s)
		var st: Array[float] = AnimationSteps.start_times(typed)
		for i in range(typed.size()):
			if String(typed[i].type) == "special" and bool(typed[i].get("finale", false)):
				settle = st[i]
				break
	var took: float = float(r.popup_t) - settle
	print("IR-384 scene L%d (%d left): settle %.2f s, pop-up %.2f s, finale %.2f s" % [id, left, settle, float(r.popup_t), took])
	assert_lte(took, CAP + 0.1, "L%d (%d left): settle to the pop-up's first frame is at most 2.5 s (plus a frame or two of measuring slack), got %.2f s" % [id, left, took])
	# the counter: every value left ... 0, in order, each on screen for at least 2 frames, 0 reached by take-off
	var seen: Array[int] = []
	var frames_of: Dictionary = {}
	for f in frames:
		if String(f.counter).is_valid_int():
			var v: int = int(f.counter)
			if seen.is_empty() or seen[seen.size() - 1] != v:
				seen.append(v)
			frames_of[v] = int(frames_of.get(v, 0)) + 1
	var want: Array[int] = []
	for v in range(left, -1, -1):
		want.append(v)
	var tail: Array[int] = []
	for v in seen:
		if v <= left:
			tail.append(v)
	assert_eq(tail, want, "L%d: the Moves counter shows %s in order (got %s)" % [id, str(want), str(tail)])
	for v in want:
		if left <= 20 and v != 0:
			assert_gte(int(frames_of.get(v, 0)), 2, "L%d: the value %d is on screen for at least 2 frames" % [id, v])
	# stillness from the settle to the pop-up
	var run_from: float = -1.0
	var worst: float = 0.0
	for f in frames:
		if float(f.t) < settle or float(f.t) > float(r.popup_t):
			continue
		if bool(f.moving):
			run_from = -1.0
		else:
			if run_from < 0.0:
				run_from = float(f.t)
			worst = maxf(worst, float(f.t) - run_from)
	assert_lte(worst, STILL_MAX + 0.03, "L%d: no stretch of %.2f s with nothing moving between the settle and the pop-up" % [id, worst])
	scene.queue_free()
	await get_tree().process_frame


func test_IR384_scene_level_2_won_with_5_moves_left() -> void:
	await _check_scene(2, 5)


func test_IR384_scene_level_3_won_with_11_moves_left() -> void:
	await _check_scene(3, 11)
