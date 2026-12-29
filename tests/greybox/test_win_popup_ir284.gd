# GUT tests for IR-284 (owner playtest 27 Dec 2026, "add a test that the popup always appears after every win"; OQ-351 Option B: the
# "Level won!" popup comes BEFORE the level 25 / 50 story scene (OQ-351 B, now IR-234 order: popup, then the scene opens by itself and covers it), owner decision 28 Dec 2026 in OQ-314): after every win on levels 1 to 50
# (last-move win, finale win, win with Skip pressed) the win popup is the page on screen once the queue is done, and the game has not gone
# to the next level, home or a story scene. Uses throwaway level files (one creature goal, a primed 3-match) and throwaway saves.
# No new API. Reads GreyboxScene._current_page(), .popups, .home_view, ._story, ._celebrating, .session.
# Check: run res://tests/greybox/test_win_popup_ir284.gd (the 50-level loop plays at 0.2 x animation speed).
extends GutTest

const UF := preload("res://tests/helpers/ui_fixes.gd")

var _paths: Array = []


func after_each() -> void:
	UF.cleanup(_paths)
	_paths = []


## Every beat below this level: StoryFlow.catch_up_beat opens any lower unseen beat at Play, so only the level own scene (25 / 50) stays unseen.
func _beats_before(id: int) -> Array:
	var a: Array = []
	for i in range(1, id):
		a.append(i)
	return a


func _all_beats() -> Array:
	var a: Array = []
	for i in range(1, 51):
		a.append(i)
	return a


## Opens throwaway level `id` ready for the primed winning swap. `beats_seen` false leaves the story beats unseen (levels 25 / 50).
func _open(id: int, moves: int, beats_seen: bool = true) -> Control:
	var o: Dictionary = await UF.open(self, id, moves, UF.NEAR, {}, _all_beats() if beats_seen else _beats_before(id))
	_paths.append_array(o.paths)
	var scene: Control = o.scene
	var guard: int = 0
	while scene.get("_story") != null and guard < 30:   # a launch comic / replayed key scene is not what these tests are about
		if (scene.get("_story") as StoryPlayer).skip_available():
			scene.call("_on_story_skip")
		else:
			scene.call("_on_story_tap")   # an unseen key scene has no Skip (IR-236): tap through
		guard += 1
	await get_tree().process_frame
	if bool(scene.get("_choosing")):
		scene.call("_on_pre_start")
		await get_tree().process_frame
	UF.prime(scene)
	return scene


func _win_problems(scene: Control, id: int) -> Array[String]:
	var out: Array[String] = []
	var session: LevelSession = scene.get("session")
	if session.state != LevelSession.WON:
		out.append("level %d: state is %s, not won (the test move did not win)" % [id, session.state])
	if scene.call("_current_page") != "win":
		out.append("level %d: page is '%s', not 'win'" % [id, scene.call("_current_page")])
	if (scene.get("popups") as GreyboxPopups).current_page() != "win":
		out.append("level %d: the pop-up panel shows '%s'" % [id, (scene.get("popups") as GreyboxPopups).current_page()])
	if (scene.get("home_view") as Control).visible:
		out.append("level %d: the home screen replaced the popup" % id)
	if scene.get("_story") != null:
		out.append("level %d: a story scene is on screen before the popup" % id)
	if bool(scene.get("_celebrating")):
		out.append("level %d: the celebration plays before the popup" % id)
	if session.level_id() != id:
		out.append("level %d: another level (%d) was loaded" % [id, session.level_id()])
	return out


func test_IR284_T1_every_level_1_to_50_won_on_its_last_move_shows_the_win_popup() -> void:
	var bad: Array[String] = []
	for id in range(1, 51):
		var scene: Control = await _open(id, 1)
		(scene.get("queue") as AnimationQueue).slow_motion = 0.2
		UF.swap(scene)
		var done: bool = await UF.settle(self, scene, 10.0)
		await get_tree().process_frame
		if not done:
			bad.append("level %d: the queue never settled" % id)
		bad.append_array(_win_problems(scene, id))
		scene.queue_free()
		await get_tree().process_frame
	assert_eq(bad, [] as Array[String], "the popup shows after every last-move win")


func test_IR284_T2_finale_wins_show_the_popup_after_the_finale_and_load_no_next_level_until_next_is_pressed() -> void:
	for id in [10, 30, 38]:
		var scene: Control = await _open(id, 10)
		var queue: AnimationQueue = scene.get("queue")
		UF.swap(scene)
		assert_true(queue.is_playing(), "level %d: the winning move plays a finale (9 leftover moves)" % id)
		assert_ne(scene.call("_current_page"), "win", "level %d: no popup while the finale plays" % id)
		var done: bool = await UF.settle(self, scene, 12.0)
		assert_true(done, "level %d: the finale ended" % id)
		assert_eq(_win_problems(scene, id), [] as Array[String], "level %d: the popup shows after the finale" % id)
		var popups: GreyboxPopups = scene.get("popups")
		assert_true(popups.next_button.visible, "level %d: Next level is offered" % id)
		popups.next_button.pressed.emit()
		await get_tree().process_frame
		assert_eq((scene.get("session") as LevelSession).level_id() if (scene.get("session") as LevelSession).attempt != null else id + 1, id + 1, "level %d: level %d loads only after Next level" % [id, id + 1])
		scene.queue_free()
		await get_tree().process_frame


func test_IR284_T3_a_win_with_skip_pressed_during_the_finale_shows_the_popup_in_the_next_frames() -> void:
	var scene: Control = await _open(10, 10)
	var queue: AnimationQueue = scene.get("queue")
	UF.swap(scene)
	for i in range(10):
		await get_tree().process_frame
	assert_true(queue.is_playing(), "precondition: the finale is still playing")
	assert_true(UF.skip_button(scene).visible, "precondition: Skip shows")
	UF.skip_button(scene).pressed.emit()
	for i in range(3):
		await get_tree().process_frame
	assert_eq(_win_problems(scene, 10), [] as Array[String], "the popup shows within 3 frames of the Skip press")
	assert_false(UF.skip_button(scene).visible, "Skip is gone")


## CHANGED 29 Dec 2026 (IR-320 to IR-323, OWNER DECISION): the popup is the page after the win and stays; the scene opens only after "Next level" (level 50: "Thank you, come back soon!"); the old "the scene opens
## by itself and covers the popup" is withdrawn. The per-beat gate is tests/story/test_story_timing_ir320_324.gd.
func test_IR284_T4_levels_16_25_and_50_show_the_popup_and_no_scene_until_next_level_is_tapped() -> void:
	for id in [16, 25, 50]:
		var scene: Control = await _open(id, 1, false)
		UF.swap(scene)
		await UF.settle(self, scene, 10.0)
		for i in range(5):
			await get_tree().process_frame
		var session: LevelSession = scene.get("session")
		assert_eq(session.state, LevelSession.WON, "level %d: won" % id)
		assert_eq(session.level_id(), id, "level %d: no other level loaded" % id)
		assert_eq(scene.get("_story"), null, "level %d: no scene before the tap (IR-320)" % id)
		assert_eq(_win_problems(scene, id), [] as Array[String], "level %d: the win popup is the page" % id)
		var popups: GreyboxPopups = scene.get("popups")
		assert_true(popups.next_button.visible, "level %d: the popup's button shows" % id)
		if id == 50:
			assert_eq(popups.next_button.text, "Thank you, come back soon!", "level 50 has Thank you, come back soon!, not Next level")
		popups.next_button.pressed.emit()
		await get_tree().process_frame
		assert_ne(scene.get("_story"), null, "level %d: the scene opens after the tap" % id)
		assert_eq(scene.call("_current_page"), "story", "level %d: the scene is the page now" % id)
		var guard: int = 0
		while scene.get("_story") != null and guard < 40:
			scene.call("_on_story_tap")
			guard += 1
		var wait: int = 0
		while bool(scene.get("_celebrating")) and wait < 600:   # level 50: the celebration ends the scene
			await get_tree().process_frame
			wait += 1
		for i in range(3):
			await get_tree().process_frame
		if id == 50:
			assert_eq(_win_problems(scene, id), [] as Array[String], "level 50: after the celebration the win popup is the page again")
		scene.queue_free()
		await get_tree().process_frame
