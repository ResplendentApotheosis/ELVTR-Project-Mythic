# GUT tests for IR-280 (owner playtest 27 Dec 2026): the cream SkipButton under the board is visible ONLY while a qualifying plan plays
# (finale, combo, or a plan over 1.5 s) and is hidden in the same frame the board settles, on every path that ends or replaces a plan.
# Invariant checked on EVERY frame: skip_button.visible implies queue.is_playing(). No new API: reads GreyboxScene.skip_button and .queue.
# Paths that end a plan without `finished` (queue.abort_playback = the outer watchdog, show_home) are the bugs found in the playtest.
# Check: run res://tests/greybox/test_skip_button_ir280.gd.
extends GutTest

const UF := preload("res://tests/helpers/ui_fixes.gd")

var _paths: Array = []


func after_each() -> void:
	UF.cleanup(_paths)
	_paths = []


func _open(level: int, moves: int = 10, creature: Vector2i = UF.FAR) -> Control:
	var o: Dictionary = await UF.open(self, level, moves, creature)
	_paths.append_array(o.paths)
	return o.scene


func _plan(seconds: float) -> Array[Dictionary]:
	var steps: Array[Dictionary] = []
	for i in range(int(round(seconds / 0.25))):
		steps.append({"type": "wait", "duration": 0.25})
	return steps


## Starts a ready-made plan the way queue.play does: the plan runs, then plan_ready is sent (the screen decides about Skip then).
func _start_plan(scene: Control, seconds: float) -> void:
	var queue: AnimationQueue = scene.get("queue")
	queue.play_steps(_plan(seconds))
	queue.plan_ready.emit()


## Frames for `seconds` of real time; returns the frames where Skip showed while no plan played.
func _watch(scene: Control, seconds: float) -> Array[String]:
	var bad: Array[String] = []
	var queue: AnimationQueue = scene.get("queue")
	var button: Button = UF.skip_button(scene)
	var until: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < until:
		await get_tree().process_frame
		if button.visible and not queue.is_playing():
			bad.append("Skip visible with the queue idle at %d ms" % Time.get_ticks_msec())
	return bad


func test_IR280_T1_level_14_a_short_cascade_never_shows_skip() -> void:
	var scene: Control = await _open(14)
	var queue: AnimationQueue = scene.get("queue")
	var button: Button = UF.skip_button(scene)
	assert_false(button.visible, "precondition: hidden before the move")
	UF.swap(scene)
	assert_true(queue.is_playing(), "the move is playing")
	var steps: Array[Dictionary] = queue.current_plan
	assert_lte(AnimationSteps.total_duration(steps), 1.5, "precondition: a plain 3-match plan is under 1.5 s")
	var frames: int = 0
	while queue.is_playing() and frames < 600:
		assert_false(button.visible, "frame %d: a plan under 1.5 s never shows Skip" % frames)
		await get_tree().process_frame
		frames += 1
	assert_false(button.visible, "settled: hidden")


func test_IR280_T2_a_2_s_plan_shows_skip_from_the_first_frame_and_hides_the_frame_it_settles() -> void:
	var scene: Control = await _open(14)
	var queue: AnimationQueue = scene.get("queue")
	var button: Button = UF.skip_button(scene)
	_start_plan(scene, 2.0)
	assert_true(button.visible, "visible in the first frame of a 2.0 s plan")
	var finished: Array = [false]
	queue.finished.connect(func() -> void: finished[0] = true, CONNECT_ONE_SHOT)
	var frames: int = 0
	while queue.is_playing() and frames < 900:
		assert_true(button.visible, "visible on every frame of the plan (frame %d)" % frames)
		await get_tree().process_frame
		frames += 1
	assert_true(finished[0], "the plan finished")
	assert_false(button.visible, "the frame after the queue reports finished: hidden")
	var bad: Array[String] = await _watch(scene, 1.0)
	assert_eq(bad, [] as Array[String], "1 s of waiting for input: still hidden")
	assert_false(button.visible)


func test_IR280_T3a_a_skip_press_hides_it_at_once_and_it_stays_hidden() -> void:
	var scene: Control = await _open(14)
	var button: Button = UF.skip_button(scene)
	_start_plan(scene, 2.0)
	assert_true(button.visible)
	button.pressed.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	assert_false(button.visible, "hidden right after the Skip press")
	var bad: Array[String] = await _watch(scene, 0.5)
	assert_eq(bad, [] as Array[String], "not shown again until a new qualifying plan starts")
	_start_plan(scene, 2.0)
	assert_true(button.visible, "a new qualifying plan shows it again")


func test_IR280_T3b_the_outer_watchdog_ending_a_plan_hides_it_at_once() -> void:
	var scene: Control = await _open(14)
	var queue: AnimationQueue = scene.get("queue")
	var button: Button = UF.skip_button(scene)
	_start_plan(scene, 2.0)
	assert_true(button.visible)
	queue.abort_playback()   # what the IR-176 outer watchdog calls: no `finished` is sent
	await get_tree().process_frame
	assert_false(queue.is_playing(), "the plan ended")
	assert_false(button.visible, "hidden in the frame after the plan was ended without `finished`")


func test_IR280_T3c_the_inner_watchdog_snap_hides_it() -> void:
	var scene: Control = await _open(14)
	var queue: AnimationQueue = scene.get("queue")
	var button: Button = UF.skip_button(scene)
	_start_plan(scene, 2.0)
	queue.call("_snap_to_final")   # the queue's own watchdog path (it sends `finished`)
	await get_tree().process_frame
	assert_false(button.visible, "hidden after a watchdog snap")


func test_IR280_T3d_going_home_while_a_plan_plays_hides_it() -> void:
	var scene: Control = await _open(14)
	var button: Button = UF.skip_button(scene)
	_start_plan(scene, 2.0)
	assert_true(button.visible)
	scene.call("show_home")
	await get_tree().process_frame
	await get_tree().process_frame
	assert_false(button.visible, "Skip is not drawn on the home screen")


func test_IR280_T3e_a_new_plan_replacing_a_running_one_never_leaves_it_on_a_settled_board() -> void:
	var scene: Control = await _open(14)
	var queue: AnimationQueue = scene.get("queue")
	var button: Button = UF.skip_button(scene)
	_start_plan(scene, 2.0)
	assert_true(button.visible)
	queue.abort_playback()
	queue.play_steps(_plan(0.5))   # a short plan replaces it (no plan_ready, as no qualifying plan is ready)
	var bad: Array[String] = await _watch(scene, 1.2)
	assert_eq(bad, [] as Array[String], "after the short plan ends the button is off")
	assert_false(button.visible)


func test_IR280_T4_win_finale_shows_skip_for_its_whole_length_and_hides_it_when_the_popup_shows() -> void:
	var scene: Control = await _open(10, 10, UF.NEAR)
	var queue: AnimationQueue = scene.get("queue")
	var button: Button = UF.skip_button(scene)
	UF.swap(scene)
	assert_true(queue.finale_playing or queue.is_playing(), "the winning move plays")
	assert_true(button.visible, "visible from the first frame of the win move with a finale (9 leftover moves)")
	var frames: int = 0
	while queue.is_playing() and frames < 1200:
		assert_true(button.visible, "visible on every frame of the finale (frame %d)" % frames)
		await get_tree().process_frame
		frames += 1
	await get_tree().process_frame
	assert_eq(scene.call("_current_page"), "win", "the win popup shows")
	assert_false(button.visible, "hidden when the win popup shows")


func test_IR280_T5_settled_board_never_shows_skip_for_5_s_on_levels_14_16_18_25_31_37_38() -> void:
	for level in [14, 16, 18, 25, 31, 37, 38]:
		var o: Dictionary = await R9Open.real(self, level)
		_paths.append(o.path)
		var scene: Control = o.scene
		assert_false((scene.get("queue") as AnimationQueue).is_playing(), "level %d: queue idle" % level)
		var bad: Array[String] = await _watch(scene, 5.0)
		assert_eq(bad, [] as Array[String], "level %d: Skip never visible on a settled board" % level)
		assert_false(UF.skip_button(scene).visible, "level %d" % level)
		scene.queue_free()
		await get_tree().process_frame


## Opens a real level file (round 9 helper) for the settled-board check.
class R9Open:
	static func real(test: GutTest, level: int) -> Dictionary:
		return await load("res://tests/helpers/round9.gd").open_scene(test, level)
