# GUT tests for IR-234: after a win the order is finale, "Level won!" popup, scene (levels 16, 25, 50 when unseen),
# "Next level", booster choice (from level 16), level. Start-of-level scenes keep their moments.
# Written BEFORE the code (placeholder API: tests/API_CONTRACT.md section 54, StoryFlow). Check: run the GUT suite.
extends "res://tests/story/story_flow_base.gd"


## Opens level `level` for real (Play, booster choice, scenes closed), clears the event log, then wins it.
func _won(level: int, seen: Array = []) -> Variant:
	var f: Variant = flow_at(level, seen)
	if f == null:
		return null
	enter_board(f)
	f.clear_events()
	f.win()
	return f


func test_IR234_1_level_25_first_win_order() -> void:
	var f: Variant = _won(25)
	if f == null:
		return
	assert_eq(f.popup_title(), "Level won!")
	assert_true(f.scene() != null, "the scene opens by itself after the popup")
	tap_through(f)
	assert_true(f.press_next_level(), "Next level works once the scene is closed")
	assert_true(f.booster_choice_open(), "level 26 has a booster choice (16 or above)")
	assert_true(f.confirm_booster_choice())
	assert_eq(f.events(), ["finale_done", "popup_shown", "scene_started:25", "scene_closed:25", "next_level_pressed",
		"booster_choice_shown:26", "board_shown:26"])


func test_IR234_1_scene_never_starts_before_the_popup() -> void:
	var f: Variant = _won(25)
	if f == null:
		return
	var ev: Array = f.events()
	assert_gt(ev.find("scene_started:25"), ev.find("popup_shown"), "scene_started after popup_shown")
	assert_gt(ev.find("popup_shown"), ev.find("finale_done"), "popup after the finale")


func test_IR234_2_next_level_is_not_pressable_while_a_scene_is_open() -> void:
	var f: Variant = _won(25)
	if f == null:
		return
	assert_not_null(f.scene())
	assert_false(f.next_level_enabled(), "Next level disabled during the scene")
	assert_false(f.press_next_level(), "the press is ignored")
	assert_false(f.events().has("next_level_pressed"), "no next_level_pressed event")
	assert_eq(save.next_level(), 26, "the win itself is already saved")
	tap_through(f)
	assert_true(f.next_level_enabled(), "enabled once the scene has closed")
	assert_true(f.press_next_level())


func test_IR234_3_level_12_no_scene_no_booster_choice() -> void:
	var f: Variant = _won(12)
	if f == null:
		return
	assert_null(f.scene())
	assert_true(f.press_next_level())
	assert_false(f.booster_choice_open(), "13 is below 16")
	assert_eq(f.events(), ["finale_done", "popup_shown", "next_level_pressed", "board_shown:13"])
	assert_false(has_event_prefix(f.events(), "scene_"), "no scene event")


func test_IR234_4_level_16_first_win_scene_then_next_then_choice() -> void:
	# 17 is seeded as seen: its key scene is due right after Play (IR-234 case 7, IR-87) and would follow board_shown:17.
	var f: Variant = _won(16, [17])
	if f == null:
		return
	tap_through(f)
	assert_true(f.press_next_level())
	assert_true(f.confirm_booster_choice())
	assert_eq(f.events(), ["finale_done", "popup_shown", "scene_started:16", "scene_closed:16", "next_level_pressed",
		"booster_choice_shown:17", "board_shown:17"])
	assert_false(save.can_start(16), "level 16 can't be won or played again (IR-79)")


func test_IR234_5_level_50_scene_celebration_then_home_button() -> void:
	var f: Variant = _won(50)
	if f == null:
		return
	assert_not_null(f.scene())
	assert_false(f.home_button_enabled(), "the popup's home button waits for the scene too")
	tap_through(f)
	assert_eq(f.events(), ["finale_done", "popup_shown", "scene_started:50", "scene_closed:50", "celebration_shown"])
	assert_false(f.next_level_available(), "level 50 has no next level")
	assert_false(f.press_next_level())
	assert_false(f.booster_choice_open())
	assert_true(f.home_button_enabled())
	f.press_home()
	assert_eq((f.events() as Array).back(), "home_shown")


func test_IR234_6_level_25_with_the_scene_already_seen_has_no_scene() -> void:
	var f: Variant = _won(25, [25])
	if f == null:
		return
	assert_null(f.scene())
	assert_true(f.press_next_level())
	assert_true(f.confirm_booster_choice())
	assert_eq(f.events(), ["finale_done", "popup_shown", "next_level_pressed", "booster_choice_shown:26", "board_shown:26"])


func test_IR234_7_start_of_level_scenes_keep_their_moments() -> void:
	# level 6's win shows no scene; level 7's scene comes after Next/Play
	var f: Variant = _won(6)
	if f == null:
		return
	assert_eq(f.events(), ["finale_done", "popup_shown"], "level 6: popup only")
	f.clear_events()
	assert_true(f.press_next_level())
	assert_not_null(f.scene(), "level 7's scene plays after Play")
	assert_eq(f.scene().level(), 7)
	tap_through(f)
	var ev: Array = f.events()
	assert_lt(ev.find("scene_started:7"), ev.find("scene_closed:7"))
	assert_true(ev.has("board_shown:7"), "then the board")
	assert_gt(ev.find("scene_started:7"), ev.find("next_level_pressed"))


func test_IR234_7_level_15_scene_comes_before_the_board() -> void:
	var f: Variant = flow_at(15, [1, 7])
	if f == null:
		return
	assert_true(f.press_play())
	assert_not_null(f.scene())
	assert_eq(f.scene().level(), 15)
	assert_false(f.events().has("board_shown:15"), "no board yet")
	tap_through(f)
	assert_eq(f.events(), ["scene_started:15", "scene_closed:15", "board_shown:15"])


func test_IR234_7_level_20_scene_comes_after_play() -> void:
	var f: Variant = flow_at(20, [1, 7, 15, 17])
	if f == null:
		return
	assert_true(f.press_play())
	if f.booster_choice_open():
		assert_true(f.confirm_booster_choice())
	assert_not_null(f.scene())
	assert_eq(f.scene().level(), 20)
	tap_through(f)
	var ev: Array = f.events()
	assert_lt(ev.find("scene_started:20"), ev.find("scene_closed:20"))
	assert_true(ev.has("board_shown:20"))
	assert_true(is_seen(20))


func test_IR234_scene_changes_no_coins_lives_or_goals() -> void:
	var f: Variant = flow_at(25, [], {"coins": 700})
	if f == null:
		return
	enter_board(f)
	f.win()
	var coins: int = save.coins()
	var lives: int = save.lives()
	var next: int = save.next_level()
	tap_through(f)
	assert_eq(save.coins(), coins)
	assert_eq(save.lives(), lives)
	assert_eq(save.next_level(), next)
