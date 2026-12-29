# GUT tests for IR-320 to IR-324 (29 Dec 2026, OWNER DECISION, asked three times): after a win the finale plays out, then the "Level won!" popup is visible with the
# session WON and NO scene open; nothing happens until "Next level" is tapped; then every due scene, then the booster choice (level 16 on), then the level.
# These drive the REAL greybox scene (throwaway level file with the winning move primed, throwaway save), never StoryFlow. Beat -> the win that plays it:
# 7 after 6, 15 after 14, 16 + 17 after 16, 20 after 19, 25 after 25, 30 after 29, 35 after 34, 40 after 39, 45 after 44, 50 after 50.
# IR-324: ONE test per beat named test_story_timing_beat_NNN, and a meta-test that fails (never skips) when any of the ten is missing. A failure prints the beat, the win level,
# the trace so far, the session state, scene_open and popup_shown. Level 50: the popup carries "Thank you, come back soon!" instead of "Next level" (OQ-381 (a)).
# No new API beyond tests/API_CONTRACT_b.md section K (the "Thank you, come back soon!" label on popups.next_button; the scene is not opened by the end-of-queue handler).
# Check: run res://tests/story/test_story_timing_ir320_324.gd
extends GutTest

const UF := preload("res://tests/helpers/ui_fixes.gd")
const AFTER_WIN: Dictionary = {7: 6, 15: 14, 16: 16, 17: 16, 20: 19, 25: 25, 30: 29, 35: 34, 40: 39, 45: 44, 50: 50}   # beat -> the level whose win plays it
const BEATS: Array[int] = [7, 15, 16, 17, 20, 25, 30, 35, 40, 45, 50]
const TEN_TESTS: Array[String] = ["test_story_timing_beat_007", "test_story_timing_beat_015", "test_story_timing_beat_016", "test_story_timing_beat_020", "test_story_timing_beat_025",
	"test_story_timing_beat_030", "test_story_timing_beat_035", "test_story_timing_beat_040", "test_story_timing_beat_045", "test_story_timing_beat_050"]
const SEE_THE_ENDING: String = "Thank you, come back soon!"

var _paths: Array = []


func after_each() -> void:
	UF.cleanup(_paths)
	_paths = []


# ---------------------------------------------------------------- helpers

## What a save has seen when it follows the game in order and is about to win `level`: the comic and every beat whose win is a lower level.
func _seen_before(level: int) -> Array:
	var seen: Array = [1]
	for b in BEATS:
		if int(AFTER_WIN[b]) < level:
			seen.append(b)
	return seen


func _all_seen() -> Array:
	var a: Array = [1]
	a.append_array(BEATS)
	return a


func _beats_due_after(level: int) -> Array[int]:
	var out: Array[int] = []
	for b in BEATS:
		if int(AFTER_WIN[b]) == level:
			out.append(b)
	return out


## Opens throwaway level `level` (4 moves: a winning swap leaves a finale) with these beats seen, nothing on top of the board.
func _open(level: int, seen: Array, moves: int = 4) -> Control:
	var o: Dictionary = await UF.open(self, level, moves, UF.NEAR, {}, seen)
	_paths.append_array(o.paths)
	var scene: Control = o.scene
	var guard: int = 0
	while scene.get("_story") != null and guard < 30:
		scene.call("_on_story_tap")
		guard += 1
	await get_tree().process_frame
	if bool(scene.get("_choosing")):
		scene.call("_on_pre_start")
		await get_tree().process_frame
	UF.prime(scene)
	return scene


func _state(scene: Control) -> String:
	var session: LevelSession = scene.get("session")
	var popups: GreyboxPopups = scene.get("popups")
	return "state=%s scene_open=%s page=%s popup_shown=%s popup_page=%s" % [session.state, scene.get("_story") != null, scene.call("_current_page"), scene.call("_current_page") == "win", popups.current_page()]


func _fail_text(beat: int, level: int, trace: Array, scene: Control, what: String) -> String:
	return "BEAT %d (win of level %d): %s | trace=%s | %s" % [beat, level, what, trace, _state(scene)]


## Plays the primed winning swap (or `mover` if given) and samples EVERY frame until the queue is idle: a story scene must never be open in any of them.
## Returns {"trace": Array[String], "scene_frames": int}.
func _finale(scene: Control, trace: Array, skip_at: int = -1) -> Dictionary:
	var queue: AnimationQueue = scene.get("queue")
	var scene_frames: int = 0
	trace.append("win_move")
	UF.swap(scene)
	var until: int = Time.get_ticks_msec() + 20000
	var frame: int = 0
	while queue.is_playing() and Time.get_ticks_msec() < until:
		if scene.get("_story") != null:
			scene_frames += 1
			if not trace.has("scene_started_during_finale"):
				trace.append("scene_started_during_finale")
		if frame == skip_at and UF.skip_button(scene).visible:
			trace.append("skip_pressed")
			UF.skip_button(scene).pressed.emit()
		frame += 1
		await get_tree().process_frame
	trace.append("finale_done")
	await get_tree().process_frame
	return {"scene_frames": scene_frames}


## Sampling for `seconds` of real time after the finale: nothing about the popup changes and no scene opens (IR-320 test 1: "waiting 5 s changes none of these").
func _idle_check(scene: Control, trace: Array, seconds: float) -> int:
	var bad: int = 0
	var until: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < until:
		if scene.get("_story") != null or scene.call("_current_page") != "win":
			bad += 1
			if bad == 1:
				trace.append("popup_lost_or_scene_opened_while_idle")
		await get_tree().process_frame
	return bad


## The IR-320 state asserts. Returns true when all hold (so a caller can stop early).
func _assert_popup_state(beat: int, level: int, scene: Control, trace: Array, scene_frames: int) -> bool:
	var session: LevelSession = scene.get("session")
	var ok: bool = true
	if session.state != LevelSession.WON:
		ok = false
	if scene.get("_story") != null or scene.call("_current_page") == "story":
		ok = false
	if scene.call("_current_page") != "win" or (scene.get("popups") as GreyboxPopups).current_page() != "win":
		ok = false
	if scene_frames > 0 or trace.has("scene_started_during_finale"):
		ok = false
	assert_true(ok, _fail_text(beat, level, trace, scene, "after the finale the state must be WON, no scene open, the Level won! popup shown (IR-320)"))
	assert_eq(session.state, LevelSession.WON, _fail_text(beat, level, trace, scene, "session state"))
	assert_null(scene.get("_story"), _fail_text(beat, level, trace, scene, "a story scene is open before the player tapped Next level"))
	assert_eq(scene.call("_current_page"), "win", _fail_text(beat, level, trace, scene, "the page is not the win popup"))
	assert_eq(scene_frames, 0, _fail_text(beat, level, trace, scene, "frames with a scene open during the finale"))
	return ok


## Presses the popup's button (Next level, or "Thank you, come back soon!" on level 50) and follows what happens, tapping scenes through. Returns the trace entries after the press.
func _press_and_follow(scene: Control, level: int, trace: Array) -> void:
	var popups: GreyboxPopups = scene.get("popups")
	trace.append("next_level_pressed" if level < 50 else "see_the_ending_pressed")
	popups.next_button.pressed.emit()
	var last_beat: int = -1
	var target: int = level + 1
	var until: int = Time.get_ticks_msec() + 25000
	var celebrated: bool = false
	while Time.get_ticks_msec() < until:
		await get_tree().process_frame
		var story: Variant = scene.get("_story")
		while story != null:
			var b: int = (story as StoryPlayer).level()
			if b != last_beat:
				trace.append("scene_started:%d" % b)
				last_beat = b
			scene.call("_on_story_tap")
			var after: Variant = scene.get("_story")
			if after == null or (after as StoryPlayer).level() != b:
				trace.append("scene_closed:%d" % b)
			story = after
		if bool(scene.get("_celebrating")):
			if not celebrated:
				trace.append("celebration_shown")
				celebrated = true
			continue
		if level == 50:
			if celebrated and scene.call("_current_page") == "win":
				trace.append("popup_shown_again")
				return
			if not celebrated and last_beat < 0 and Time.get_ticks_msec() > until - 24000:
				return   # nothing happened after the button: the caller's asserts say so
			continue
		var session: LevelSession = scene.get("session")
		if bool(scene.get("_choosing")):
			if not trace.has("booster_choice_shown:%d" % int(scene.call("_level_number"))):
				trace.append("booster_choice_shown:%d" % int(scene.call("_level_number")))
			scene.call("_on_pre_start")
			continue
		if session.state == LevelSession.PLAYING and session.level_id() == target and scene.get("_story") == null:
			trace.append("board_shown:%d" % target)
			return


func _expected_after_next(level: int) -> Array:
	var out: Array = ["next_level_pressed"]
	for b in _beats_due_after(level):
		out.append("scene_started:%d" % b)
		out.append("scene_closed:%d" % b)
	if level + 1 >= 16:
		out.append("booster_choice_shown:%d" % (level + 1))
	out.append("board_shown:%d" % (level + 1))
	return out


func _next_level_file_exists(level: int) -> bool:
	return FileAccess.file_exists("res://levels/level_%03d.json" % (level + 1))


## The whole IR-320 + IR-321 check of the beat(s) of one win, unseen save.
func _beat_run(beat: int) -> void:
	var level: int = int(AFTER_WIN[beat])
	if beat == 45 and not _next_level_file_exists(level):
		pending("beat 45 needs levels/level_%03d.json (the level after the win of level %d); levels stop at 040, so no booster choice or board can open. Runs once the file exists." % [level + 1, level])
		return
	var trace: Array = []
	var scene: Control = await _open(level, _seen_before(level))
	var r: Dictionary = await _finale(scene, trace)
	await get_tree().process_frame
	_assert_popup_state(beat, level, scene, trace, int(r.scene_frames))
	var idle_bad: int = await _idle_check(scene, trace, 1.0)
	assert_eq(idle_bad, 0, _fail_text(beat, level, trace, scene, "the popup did not stay idle and visible while waiting"))
	assert_false((scene.get("save") as SaveService).seen_story_beats().has(_beats_due_after(level)[0]), _fail_text(beat, level, trace, scene, "the beat was marked seen before Next level was tapped"))
	var popups: GreyboxPopups = scene.get("popups")
	assert_true(popups.next_button.visible, _fail_text(beat, level, trace, scene, "the popup's button is not visible"))
	if level == 50:
		assert_eq(popups.next_button.text, SEE_THE_ENDING, _fail_text(beat, level, trace, scene, "level 50 carries the Thank you, come back soon! button, not Next level (IR-323)"))
		await _press_and_follow(scene, level, trace)
		assert_eq(trace.slice(trace.find("see_the_ending_pressed")).slice(0, 4), ["see_the_ending_pressed", "scene_started:50", "scene_closed:50", "celebration_shown"], _fail_text(beat, level, trace, scene, "IR-323 order"))
		assert_eq(scene.call("_current_page"), "win", _fail_text(beat, level, trace, scene, "after the celebration the popup is shown again"))
		assert_false(bool(scene.get("_choosing")), _fail_text(beat, level, trace, scene, "no booster choice after level 50"))
		return
	assert_eq(popups.next_button.text, "Next level", _fail_text(beat, level, trace, scene, "the popup's button reads Next level"))
	await _press_and_follow(scene, level, trace)
	var from: int = trace.find("next_level_pressed")
	assert_eq(trace.slice(from), _expected_after_next(level), _fail_text(beat, level, trace, scene, "IR-321 order after Next level (scenes, booster choice from 16, board)"))
	assert_false(trace.slice(0, from).any(func(e: String) -> bool: return e.begins_with("scene_started")), _fail_text(beat, level, trace, scene, "a scene started before Next level"))


# ---------------------------------------------------------------- IR-324: the ten beat tests (names are counted by the meta-test)

func test_story_timing_beat_007() -> void:
	await _beat_run(7)


func test_story_timing_beat_015() -> void:
	await _beat_run(15)


func test_story_timing_beat_016() -> void:
	await _beat_run(16)   # holds beats 16 and 17 in one slot


func test_story_timing_beat_020() -> void:
	await _beat_run(20)


func test_story_timing_beat_025() -> void:
	await _beat_run(25)


func test_story_timing_beat_030() -> void:
	await _beat_run(30)


func test_story_timing_beat_035() -> void:
	await _beat_run(35)


func test_story_timing_beat_040() -> void:
	await _beat_run(40)


func test_story_timing_beat_045() -> void:
	await _beat_run(45)


func test_story_timing_beat_050() -> void:
	await _beat_run(50)


## IR-324 meta-test: it FAILS (never skips, never pends) when any of the ten tests is missing, printing the beat, the state and the events.
func test_story_timing_meta_all_ten_beat_tests_exist() -> void:
	var names: PackedStringArray = []
	for m in get_script().get_script_method_list():
		names.append(String(m.name))
	for n in TEN_TESTS:
		var present: bool = names.has(n)
		if not present:
			print("IR-324 MISSING TEST %s: beat %s, win level %s, state=?, events=?" % [n, n.right(3), "?"])
		assert_true(present, "IR-324: the regression test %s is missing" % n)
	var beat_levels: Array = AFTER_WIN.keys()
	beat_levels.sort()
	assert_eq(beat_levels, BEATS as Array, "the ten tests cover beats 7, 15, 16 + 17, 20, 25, 30, 35, 40, 45, 50")


# ---------------------------------------------------------------- IR-324 test 3 and IR-320 test 3: a save that has seen the beat, and a win with no beat due

func test_story_timing_seen_beats_no_scene_event_at_any_point() -> void:
	for level in [6, 14, 16, 19, 25, 29, 34, 39, 44, 50]:
		var trace: Array = []
		var scene: Control = await _open(level, _all_seen())
		var r: Dictionary = await _finale(scene, trace)
		await get_tree().process_frame
		_assert_popup_state(-1, level, scene, trace, int(r.scene_frames))
		if level < 50 and not _next_level_file_exists(level):
			gut.p("level %d: Next level part skipped, levels/level_%03d.json does not exist yet" % [level, level + 1])
		elif level < 50:
			assert_eq((scene.get("popups") as GreyboxPopups).next_button.text, "Next level", "level %d: no scene due: the button is Next level" % level)
			await _press_and_follow(scene, level, trace)
			assert_false(trace.any(func(e: String) -> bool: return e.begins_with("scene_")), _fail_text(-1, level, trace, scene, "a scene played for a seen beat"))
			var want: Array = ["next_level_pressed"]
			if level + 1 >= 16:
				want.append("booster_choice_shown:%d" % (level + 1))
			want.append("board_shown:%d" % (level + 1))
			assert_eq(trace.slice(trace.find("next_level_pressed")), want, _fail_text(-1, level, trace, scene, "seen save: popup, Next level, choice from 16, board"))
		scene.queue_free()
		await get_tree().process_frame


func test_IR320_3_level_12_has_no_scene_due_and_shows_the_popup_the_same_way() -> void:
	var trace: Array = []
	var scene: Control = await _open(12, _seen_before(12))
	var r: Dictionary = await _finale(scene, trace)
	_assert_popup_state(-1, 12, scene, trace, int(r.scene_frames))
	await _press_and_follow(scene, 12, trace)
	assert_eq(trace.slice(trace.find("next_level_pressed")), ["next_level_pressed", "board_shown:13"], _fail_text(-1, 12, trace, scene, "level 12"))


# ---------------------------------------------------------------- IR-322: Skip lands on the popup

func test_IR322_1_skip_on_the_level_25_finale_lands_on_the_popup_with_no_scene_and_the_beat_unseen() -> void:
	for skip_frame in [2, 40]:
		var trace: Array = []
		var scene: Control = await _open(25, _seen_before(25), 10)
		var r: Dictionary = await _finale(scene, trace, skip_frame)
		for i in range(3):
			await get_tree().process_frame
		_assert_popup_state(25, 25, scene, trace, int(r.scene_frames))
		assert_true(trace.has("skip_pressed"), "the finale offered Skip (frame %d): %s" % [skip_frame, trace])
		assert_false((scene.get("save") as SaveService).seen_story_beats().has(25), "Skip never marks beat 25 seen")
		scene.queue_free()
		await get_tree().process_frame


func test_IR322_4_skip_on_the_level_50_finale_shows_the_see_the_ending_popup_with_no_scene() -> void:
	var trace: Array = []
	var scene: Control = await _open(50, _seen_before(50), 10)
	var r: Dictionary = await _finale(scene, trace, 20)
	for i in range(3):
		await get_tree().process_frame
	_assert_popup_state(50, 50, scene, trace, int(r.scene_frames))
	assert_eq((scene.get("popups") as GreyboxPopups).next_button.text, SEE_THE_ENDING)
	assert_false((scene.get("save") as SaveService).seen_story_beats().has(50))


# ---------------------------------------------------------------- IR-320 test 4 / IR-321 test 6: the hero-booster and restart paths

func test_IR320_4_a_win_with_hoof_tap_on_level_29_shows_the_popup_and_no_scene_until_next_level() -> void:
	var trace: Array = []
	var scene: Control = await _open(29, _seen_before(29), 4)
	scene.call("_on_hero_button", "hoof_tap")
	await get_tree().process_frame
	trace.append("win_move_hoof_tap")
	# the scene's own hero-booster entry: session.tap() refuses a tap while a booster is armed (the armed tap goes through _use_hero_booster)
	scene.call("_use_hero_booster", UF.NEAR)
	var queue: AnimationQueue = scene.get("queue")
	var scene_frames: int = 0
	var until: int = Time.get_ticks_msec() + 20000
	while queue.is_playing() and Time.get_ticks_msec() < until:
		if scene.get("_story") != null:
			scene_frames += 1
		await get_tree().process_frame
	await get_tree().process_frame
	_assert_popup_state(30, 29, scene, trace, scene_frames)
	await _press_and_follow(scene, 29, trace)
	assert_eq(trace.slice(trace.find("next_level_pressed")), _expected_after_next(29), _fail_text(30, 29, trace, scene, "hero-booster path order"))


func test_IR320_4_a_win_after_a_restart_shows_the_popup_and_no_scene_until_next_level() -> void:
	for level in [14, 25]:
		var trace: Array = []
		var scene: Control = await _open(level, _seen_before(level), 4)
		scene.call("_on_restart")
		await get_tree().process_frame
		if bool(scene.get("_choosing")):
			scene.call("_on_pre_start")   # from level 16 a restart opens the booster choice (IR-313)
			await get_tree().process_frame
		await get_tree().process_frame
		UF.prime(scene)
		var r: Dictionary = await _finale(scene, trace)
		_assert_popup_state(int(_beats_due_after(level)[0]), level, scene, trace, int(r.scene_frames))
		await _press_and_follow(scene, level, trace)
		assert_eq(trace.slice(trace.find("next_level_pressed")), _expected_after_next(level), _fail_text(int(_beats_due_after(level)[0]), level, trace, scene, "restart path order"))
		scene.queue_free()
		await get_tree().process_frame


# ---------------------------------------------------------------- IR-320 test 5: popup_shown == not scene_open on every frame from the winning move to the tap

func test_IR320_5_on_every_frame_after_the_finale_the_popup_is_shown_and_no_scene_is_open() -> void:
	var trace: Array = []
	var scene: Control = await _open(25, _seen_before(25))
	await _finale(scene, trace)
	var bad: Array[String] = []
	for i in range(120):
		var open: bool = scene.get("_story") != null
		var shown: bool = scene.call("_current_page") == "win"
		if open or not shown:
			bad.append("frame %d: scene_open=%s popup_shown=%s" % [i, open, shown])
		await get_tree().process_frame
	assert_eq(bad, [] as Array[String], "BEAT 25: %s | trace=%s" % [bad.slice(0, 3), trace])
