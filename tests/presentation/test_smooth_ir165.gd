# GUT tests for IR-165 (owner playtest 22 Dec 2026: "jerky, hanging or shaking"): no dead time over 0.05 s except named holds, sub-pixel motion with no
# snapping, one tween per node and property, pooled effects with no loading while a move plays. The 25 ms frame-time check is NOT a GUT test: it is a
# measurement by an engineer's tool on a desktop build (IR-165 test 6, tools/timing/).
# NEW API (tests/API_CONTRACT.md section 46):
#   plan: a deliberate hold is a step with "hold": true and "hold_rule": one of IR-41, IR-142, IR-151, IR-140, IR-109, IR-01 (any step type, e.g. the "wait" of LIFT_HOLD)
#   MotionRegistry (src/presentation/motion_registry.gd, class_name MotionRegistry, all static): claim(node, property: StringName, tween: Tween) -> void (kills the tween
#     that was registered for that node and property before, then registers this one), active_count(node, property) -> int (live tweens), max_active_now() -> int (the largest
#     active_count over every node and property now), peak_active() -> int (largest max_active_now seen since reset), reset() -> void. The board view claims every tween it makes.
#   FxPool (src/presentation/fx_pool.gd, class_name FxPool, all static): prepare() -> void (makes every effect before the first move of a level, idempotent), reset_counters(),
#     begin_playback(), end_playback(), vars runtime_loads: int, created_during_playback: int, pool_misses: int. Effects made while a playback is on count as created_during_playback.
# Check: run the GUT suite on res://tests/presentation.
extends GutTest

const PA := preload("res://tests/helpers/picture_api.gd")
const R3 := preload("res://tests/helpers/round3.gd")
const JM := preload("res://tests/helpers/juice_moves.gd")
const NA := preload("res://tests/helpers/new_api.gd")
const BB := preload("res://tests/helpers/board_builder.gd")
const MR: String = "res://src/presentation/motion_registry.gd"
const POOL: String = "res://src/presentation/fx_pool.gd"
const HOLD_RULES: Array[String] = ["IR-41", "IR-142", "IR-151", "IR-140", "IR-109", "IR-01", "IR-332", "IR-169"]   # IR-169 (7) / IR-354 (2),(4): a set-off Rocket or Firecracker waits for an earlier fall into its beam or 3x3: a named hold
const VIEW_FILES: Array[String] = ["greybox_board_view.gd", "piece_tile.gd", "fire_fx.gd", "debris_fx.gd", "light_up_fx.gd", "ally_fx.gd"]
const FRAME: float = 1.0 / 60.0
const EPS: float = 0.0005


# ---------------------------------------------------------------- 1. dead time against named holds

func _scenarios() -> Dictionary:
	var out: Dictionary = {}
	for id in ["plain", "invalid", "cascade", "rocket", "firecracker", "orb_rocket", "orb_crane", "orb_orb"]:
		out[id] = JM.run(id).steps
	out["crane_firecracker"] = PA.crane_firecracker().steps
	out["crane_hit_by_blast"] = R3.play(R3.builder({"RF": [[4, 4]], "RC": [[4, 5]]}), R3.tap_move(Vector2i(4, 4))).steps
	out["lifted_firecracker"] = R3.play(R3.builder({"R-": [[4, 4]], "YF": [[6, 4]]}), R3.tap_move(Vector2i(4, 4))).steps
	out["finale_10"] = PA.finale_plan(func() -> BoardModel:
		var b: BoardModel = R3.board()
		b.moves = 10
		return b).steps
	return out


## Runs (start, length) of time where nothing moves and no named hold runs.
func _dead_runs(steps: Array) -> Array:
	var typed: Array[Dictionary] = JM.without_debris(steps)
	var st: Array[float] = AnimationSteps.start_times(typed)
	var end: float = AnimationSteps.total_duration(typed)
	var moving: Array[Vector2] = []
	for i in range(typed.size()):
		var d: float = float(typed[i].get("duration", 0.0))
		var kind: String = String(typed[i].type)
		if d > 0.0:
			if kind == "wait" and not bool(typed[i].get("hold", false)):
				continue   # an unmarked wait is not movement
			moving.append(Vector2(st[i], st[i] + d))
	var runs: Array = []
	var run_start: float = -1.0
	var t: float = 0.0
	while t <= end:
		var covered: bool = false
		for span in moving:
			if t >= span.x - 0.0000001 and t < span.y:
				covered = true
				break
		if not covered and run_start < 0.0:
			run_start = t
		if covered and run_start >= 0.0:
			runs.append(Vector2(run_start, t - run_start))
			run_start = -1.0
		t += 0.001
	if run_start >= 0.0:
		runs.append(Vector2(run_start, end - run_start))
	return runs


func test_IR165_no_gap_over_0_05_s_except_inside_a_named_hold() -> void:
	var all: Dictionary = _scenarios()
	for id in all:
		var steps: Array = all[id]
		for s in steps:
			if bool(s.get("hold", false)):
				assert_true(HOLD_RULES.has(String(s.get("hold_rule", ""))), "%s: a hold step names its rule (got %s)" % [id, s.get("hold_rule", "none")])
			elif s.has("hold_rule"):
				fail_test("%s: hold_rule without hold: true" % id)
		for run in _dead_runs(steps):
			assert_lte(run.y, 0.05 + 0.002, "%s: nothing moves for %.3f s from %.3f s (and no named hold covers it)" % [id, run.y, run.x])


func test_IR165_the_plain_match_and_the_cascade_have_no_hold_and_the_invalid_swap_only_the_swap_back() -> void:
	for id in ["plain", "cascade"]:
		for s in JM.run(id).steps:
			assert_false(bool(s.get("hold", false)), "%s: no hold at all (step %s)" % [id, s.type])
	for s in JM.run("invalid").steps:
		if bool(s.get("hold", false)):
			assert_eq(s.get("hold_rule", ""), "IR-01", "the invalid swap's only hold is the swap-back wait")


# ---------------------------------------------------------------- 2. static scan and project settings

## True when this line of code assigns or tweens a position/offset using a rounding or integer-cast function (reading a position to find its cell is fine).
func _is_snap_hit(code: String) -> bool:
	var rounding: RegEx = RegEx.create_from_string("\\b(round|roundf|roundi|snapped|snappedf|snappedi|floor|floorf|floori|ceil|ceilf|ceili|int)\\(")
	var assign: RegEx = RegEx.create_from_string("(position|offset)[^=#\\n]*[^=!<>]=[^=]")
	var rm: RegExMatch = rounding.search(code)
	if rm == null or not (code.contains("position") or code.contains("offset")):
		return false
	if code.contains("tween_property") and (code.contains("\"position\"") or code.contains("\"global_position\"") or code.contains("\"offset\"")):
		return true
	var pm: RegExMatch = assign.search(code)
	return pm != null and rm.get_start() > pm.get_start()


func test_IR165_the_snap_scanner_flags_a_rounded_position_and_not_a_cell_lookup() -> void:
	assert_true(_is_snap_hit("t.position = Vector2(round(p.x), p.y)"), "an assigned, rounded position is a hit")
	assert_true(_is_snap_hit("tw.tween_property(t, \"position\", snapped(p, Vector2.ONE), d)"), "a tweened, snapped position is a hit")
	assert_false(_is_snap_hit("var cell: Vector2i = Vector2i(floori(tile.position.x / cell_size), floori(tile.position.y / cell_size))"), "reading a position is not a hit")
	assert_false(_is_snap_hit("t.position = _center(cell)"), "no rounding, no hit")


func test_IR165_no_snapping_is_applied_to_the_position_of_a_moving_node() -> void:
	var hits: Array[String] = []
	for f in VIEW_FILES:
		var path: String = "res://scenes/greybox/" + f
		var file: FileAccess = FileAccess.open(path, FileAccess.READ)
		assert_not_null(file, "can read %s" % path)
		if file == null:
			continue
		var n: int = 0
		for line in file.get_as_text().split("\n"):
			n += 1
			var code: String = line.split("#")[0]
			if code.strip_edges() != "" and _is_snap_hit(code):
				hits.append("%s:%d: %s" % [f, n, code.strip_edges()])
	assert_eq(hits, [], "round/snapped/floor/int applied to a moving node's position or offset; the engineer must justify or remove each hit")


func test_IR165_the_two_2d_pixel_snapping_settings_are_off() -> void:
	assert_false(bool(ProjectSettings.get_setting("rendering/2d/snap/snap_2d_transforms_to_pixel", false)), "transform snapping off")
	assert_false(bool(ProjectSettings.get_setting("rendering/2d/snap/snap_2d_vertices_to_pixel", false)), "vertex snapping off")


# ---------------------------------------------------------------- 3. jitter

func _reversals(values: Array, min_step: float = 0.0001) -> Array:
	var out: Array = []   # indexes where the direction flips
	var dir: int = 0
	for i in range(1, values.size()):
		var d: float = float(values[i]) - float(values[i - 1])
		if absf(d) < min_step * 0.01:
			continue
		var s: int = 1 if d > 0.0 else -1
		if dir != 0 and s != dir and absf(d) >= min_step:
			out.append(i)
		dir = s
	return out


func test_IR165_a_swap_reverses_only_in_its_designed_overshoot_window() -> void:
	if not R3.need(self, "swap_ease"):
		return
	var values: Array = []
	var k: int = 0
	while float(k) * FRAME <= 0.12 + 0.0001:
		values.append(float(NA.script(R3.AS_PATH).call("swap_ease", minf(float(k) * FRAME / 0.12, 1.0))))
		k += 1
	values.append(1.0)
	var flips: Array = _reversals(values, 0.5 / 112.0)
	assert_lte(flips.size(), 1, "at most one reversal (the overshoot coming back)")
	for i in flips:
		assert_gt(float(values[i - 1]), 1.0, "the reversal happens past the target (inside the overshoot window)")


func test_IR165_a_fall_never_reverses_and_a_pass_through_piece_has_no_second_motion() -> void:
	var values: Array = []
	for k in range(0, 19):
		values.append(AnimationSteps.fall_ease(float(k) * FRAME / 0.3))
	assert_eq(_reversals(values, 0.0001), [], "the fall's path only goes forward")
	var landing: Array = values.duplicate()
	for k in range(1, 10):
		landing.append(1.0 + float(AnimationSteps.land_offset(float(k) * FRAME).drop))
	assert_lte(_reversals(landing, 0.5 / 112.0).size(), 1, "a landing piece reverses once at most: the one overshoot (IR-147)")


func test_IR165_a_crane_flight_never_steps_backwards_along_its_path() -> void:
	var r: Dictionary = JM.run("crane")
	var take: int = PA.step_index(r.steps, "fire", "crane_takeoff")
	assert_gte(take, 0)
	if take < 0:
		return
	var flight: Dictionary = r.steps[take]
	var a: Vector2 = Vector2(flight.from)
	var b: Vector2 = Vector2(flight.to)
	var axis: Vector2 = (b - a).normalized()
	var along: Array = []
	var t: float = 0.0
	while t <= float(flight.duration):
		along.append((AnimationSteps.carried_at(flight, t).pos as Vector2 - a).dot(axis))
		t += FRAME
	assert_eq(_reversals(along, 0.5 / 112.0), [], "no back-and-forth step of 0.5 px or more along the flight")


# ---------------------------------------------------------------- 4. one tween per node and property

func _mr_ready() -> bool:
	for fn in ["claim", "active_count", "max_active_now", "peak_active", "reset"]:
		if not NA.has_fn(MR, fn):
			fail_test("missing API: MotionRegistry.%s (tests/API_CONTRACT.md section 46)" % fn)
			return false
	return true


func test_IR165_starting_a_second_tween_on_a_busy_property_ends_the_first() -> void:
	if not _mr_ready():
		return
	var reg: Script = NA.script(MR)
	reg.call("reset")
	var node: Node2D = Node2D.new()
	add_child_autofree(node)
	var first: Tween = node.create_tween()
	first.tween_property(node, "position", Vector2(100, 0), 1.0)
	reg.call("claim", node, &"position", first)
	assert_eq(int(reg.call("active_count", node, &"position")), 1)
	var second: Tween = node.create_tween()
	second.tween_property(node, "position", Vector2(0, 100), 1.0)
	reg.call("claim", node, &"position", second)
	assert_eq(int(reg.call("active_count", node, &"position")), 1, "still one: the first was ended")
	assert_false(first.is_valid(), "the first tween is gone")
	assert_true(second.is_valid(), "the second runs")
	var other: Tween = node.create_tween()
	other.tween_property(node, "scale", Vector2(2, 2), 1.0)
	reg.call("claim", node, &"scale", other)
	assert_eq(int(reg.call("active_count", node, &"scale")), 1, "another property is independent")
	assert_true(second.is_valid(), "and does not end the position tween")
	assert_lte(int(reg.call("peak_active")), 1, "the peak never passed 1")


## Plays `steps` on a real board view (node, no scene) at `speed` times real time. `check` is called every frame.
func _play(view: GreyboxBoardView, steps: Array, speed: float, check: Callable) -> void:
	var typed: Array[Dictionary] = JM._typed(steps)
	var st: Array[float] = AnimationSteps.start_times(typed)
	var order: Array[int] = AnimationSteps.play_order(typed)
	var end: float = AnimationSteps.still_time(typed) + 0.4
	Engine.time_scale = speed
	var t0: int = Time.get_ticks_usec()
	var next: int = 0
	while true:
		await get_tree().process_frame
		var now: float = float(Time.get_ticks_usec() - t0) / 1000000.0 * speed
		while next < order.size() and st[order[next]] <= now:
			view.play_step(typed[order[next]])
			next += 1
		check.call()
		if next >= order.size() and now >= end:
			break
	Engine.time_scale = 1.0


func _view_for(board: BoardModel) -> GreyboxBoardView:
	var view: GreyboxBoardView = GreyboxBoardView.new()
	add_child_autofree(view)
	view.setup(board)
	return view


func after_each() -> void:
	Engine.time_scale = 1.0


func test_IR165_orb_rocket_a_crane_hit_by_a_blast_and_a_crane_landing_use_one_tween_per_property() -> void:
	if not _mr_ready():
		return
	var reg: Script = NA.script(MR)
	var cases: Array[Dictionary] = [
		{"label": "Orb + Rocket", "board": JM.board_for("orb_rocket"), "move": func(b: BoardModel) -> Array[BoardEvent]: return MatchResolver.swap(b, Vector2i(4, 4), Vector2i(5, 4))},
		{"label": "Crane hit by a blast", "board": R3.board({"RF": [[4, 4]], "RC": [[4, 5]]}), "move": R3.tap_move(Vector2i(4, 4))},
		{"label": "Crane landing", "board": JM.board_for("crane"), "move": R3.tap_move(Vector2i(4, 4))},
	]
	for c in cases:
		reg.call("reset")
		var board: BoardModel = c.board
		var view: GreyboxBoardView = _view_for(board)
		var before: Dictionary = BoardSnapshot.piece_grid(board)
		var events: Array[BoardEvent] = (c.move as Callable).call(board)
		var steps: Array[Dictionary] = AnimationSteps.build(events, before, board)
		var worst: Array[int] = [0]
		await _play(view, steps, 4.0, func() -> void: worst[0] = maxi(worst[0], int(reg.call("max_active_now"))))
		assert_lte(worst[0], 1, "%s: at every frame at most one tween per node and property" % c.label)
		assert_lte(int(reg.call("peak_active")), 1, "%s: the registry's peak" % c.label)
		assert_gt(int(reg.call("peak_active")), 0, "%s: the view really registered its tweens" % c.label)


# ---------------------------------------------------------------- 5. pooling

func _pool_ready() -> bool:
	for fn in ["prepare", "reset_counters", "begin_playback", "end_playback"]:
		if not NA.has_fn(POOL, fn):
			fail_test("missing API: FxPool.%s (tests/API_CONTRACT.md section 46)" % fn)
			return false
	return true


func test_IR165_twenty_moves_with_every_effect_load_nothing_and_make_no_new_effect_nodes() -> void:
	if not _pool_ready():
		return
	var pool: Script = NA.script(POOL)
	pool.call("prepare")
	pool.call("reset_counters")
	var ids: Array[String] = ["plain", "cascade", "invalid", "rocket", "firecracker", "crane", "orb_rocket", "orb_firecracker", "orb_crane", "orb_orb", "crane_crane"]
	var made: int = 0
	pool.call("begin_playback")
	for pass_no in range(2):
		for id in ids:
			if made >= 18:
				break
			var board: BoardModel = JM.board_for(id, 1 + pass_no)
			var view: GreyboxBoardView = _view_for(board)
			var r: Dictionary = JM.play(id, board)
			await _play(view, r.steps, 8.0, func() -> void: pass)
			made += 1
	# a Crane landing on an obstacle (breaking set, dust, swish) and a win finale (two moves)
	var bramble: BoardModel = R3.board({"RC": [[2, 6]], "YF": [[2, 7]]})
	bramble.add_content("OB02", 6, 2, 1)
	bramble.goals = ["OB02"]
	var view2: GreyboxBoardView = _view_for(bramble)
	var before: Dictionary = BoardSnapshot.piece_grid(bramble)
	var ev: Array[BoardEvent] = MatchResolver.swap(bramble, Vector2i(2, 7), Vector2i(2, 6))
	await _play(view2, AnimationSteps.build(ev, before, bramble), 8.0, func() -> void: pass)
	made += 1
	var fin: BoardModel = R3.board()
	fin.moves = 2
	var view3: GreyboxBoardView = _view_for(fin)
	var fb: Dictionary = BoardSnapshot.piece_grid(fin)
	var fev: Array[BoardEvent] = MatchResolver.fire_finale(fin)
	var fsteps: Array[Dictionary] = AnimationSteps.build(fev, fb, fin)
	AnimationSteps.retime_finale(fsteps)
	await _play(view3, fsteps, 8.0, func() -> void: pass)
	made += 1
	pool.call("end_playback")
	assert_gte(made, 20, "20 moves were played")
	assert_eq(int(pool.get("runtime_loads")), 0, "no texture or scene was loaded while moves played")
	assert_eq(int(pool.get("created_during_playback")), 0, "no new effect node was made while moves played")
	gut.p("FxPool pool misses over 20 moves: %d (target 0 with the declared sizes)" % int(pool.get("pool_misses")))


# ---------------------------------------------------------------- 7. nothing else changes

func test_IR165_events_and_the_caps_of_ir128_and_ir130_are_unchanged() -> void:
	for id in ["plain", "cascade", "invalid", "rocket", "firecracker", "orb_rocket", "orb_orb", "crane_crane"]:
		JM.assert_events_unchanged(self, id)
	assert_lte(JM.total(JM.run("plain").steps), 1.0 + EPS, "a plain 3-match stays within 1.0 s")
	assert_lte(JM.total(JM.run("cascade").steps), 1.5 + EPS, "a cascade of 3 stays within 1.5 s")
	for id in ["rocket", "firecracker", "orb_rocket", "orb_orb", "crane_crane"]:
		assert_lte(JM.total(JM.run(id).steps), 3.0 * AnimationSteps.PACE_FACTOR + EPS, "%s: combo cap 3.0 s x1.15 = 3.45 s (IR-171 / IR-285)" % id)


func test_IR165_the_dead_time_check_catches_an_unmarked_wait_and_accepts_a_named_hold() -> void:
	var bad: Array = [{"type": "swap", "duration": 0.12}, {"type": "wait", "duration": 0.25}, {"type": "clear", "duration": 0.12}]
	var runs: Array = _dead_runs(bad)
	assert_eq(runs.size(), 1, "one dead stretch")
	if runs.size() == 1:
		assert_almost_eq(runs[0].y, 0.25, 0.01, "of 0.25 s")
	var good: Array = [{"type": "swap", "duration": 0.12}, {"type": "wait", "duration": 0.25, "hold": true, "hold_rule": "IR-41"}, {"type": "clear", "duration": 0.12}]
	assert_eq(_dead_runs(good).size(), 0, "a named hold covers it")
