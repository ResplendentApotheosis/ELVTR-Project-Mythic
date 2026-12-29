# GUT tests for IR-238 (quit or kill mid key scene leaves it unseen; level 25 replays at the next Play press) and
# IR-239 (fail, quit and cancelled levels play no after-win scene). Placeholder API: tests/API_CONTRACT.md section 54.
extends "res://tests/story/story_flow_base.gd"


# ---------------------------------------------------------------- IR-238

func test_IR238_1_level_6_won_scene_7_open_on_page_2_app_closed_stays_unseen_and_replays_from_page_1_at_the_next_play() -> void:
	# CHANGED 28 Dec 2026 (IR-234): scene 7 plays in the slot after level 6's win, so a close costs no life and level 6 stays won.
	var f: Variant = flow_at(6, [1, 15, 16, 17, 20, 25, 30, 35, 40, 45, 50])
	if f == null:
		return
	enter_board(f)
	var lives: int = save.lives()
	win_then_next(f)
	assert_not_null(f.scene(), "scene 7 opens after the popup")
	assert_eq(scene_level(f), 7)
	assert_false(f.scene_skip_visible(), "7 is a key scene: no Skip on its first viewing")
	f.tap()
	assert_eq(scene_index(f), 1, "on page 2")
	var f2: Variant = kill_and_reopen()
	if f2 == null:
		return
	assert_false(is_seen(7), "closed mid-scene: 7 stays unseen")
	assert_eq(save.next_level(), 7, "level 6 is won")
	assert_eq(save.lives(), lives, "no life lost")
	assert_true(f2.press_play(), "Play for level 7")
	assert_not_null(f2.scene(), "the scene plays again before the board (OQ-367 (c) default A)")
	assert_eq(scene_level(f2), 7)
	assert_eq(scene_index(f2), 0, "from page 1")
	assert_false(f2.scene_skip_visible(), "with no Skip")
	assert_false(has_event_prefix(f2.events(), "board_shown"), "no board yet")
	tap_through(f2)
	assert_true(is_seen(7))
	assert_true(has_event_prefix(f2.events(), "board_shown:7"), "then the board")
func test_IR238_2_level_25_scene_killed_mid_way_stays_unseen_and_costs_nothing() -> void:
	var f: Variant = flow_at(25, [1, 7, 15, 16, 17, 20])
	if f == null:
		return
	enter_board(f)
	var lives: int = save.lives()
	win_then_next(f)
	tap_through_pages(f, 2)   # on page 3
	assert_eq(f.scene().current_index(), 2)
	var f2: Variant = kill_and_reopen()
	if f2 == null:
		return
	assert_false(is_seen(25), "25 not seen after the kill")
	assert_eq(save.next_level(), 26, "level 25 is won")
	assert_eq(save.lives(), lives, "no life lost")


func test_IR238_3_level_19_won_scene_20_not_key_open_app_closed_is_seen_and_the_next_play_has_no_scene() -> void:
	# CHANGED 28 Dec 2026 (IR-234): scene 20 plays after level 19's win.
	var f: Variant = flow_at(19, [1, 7, 15, 16, 17, 25, 30, 35, 40, 45, 50])
	if f == null:
		return
	enter_board(f)
	win_then_next(f)
	assert_not_null(f.scene())
	assert_eq(scene_level(f), 20)
	assert_true(f.scene_skip_visible(), "20 is not key: Skip shows on the first viewing")
	assert_true(is_seen(20), "marked at the start (IR-87)")
	var f2: Variant = kill_and_reopen()
	if f2 == null:
		return
	assert_true(is_seen(20))
	assert_true(f2.press_play())
	if f2.booster_choice_open():
		assert_true(f2.confirm_booster_choice())
	assert_null(f2.scene())
	assert_false(has_event_prefix(f2.events(), "scene_"))
func test_IR238_4_next_play_press_replays_the_interrupted_level_25_scene_before_the_choice() -> void:
	var f: Variant = flow_at(25, [1, 7, 15, 16, 17, 20])
	if f == null:
		return
	enter_board(f)
	win_then_next(f)
	tap_through_pages(f, 2)
	var f2: Variant = kill_and_reopen()
	if f2 == null:
		return
	assert_true(f2.press_play(), "Play for level 26")
	assert_not_null(f2.scene(), "the scene comes first")
	assert_eq(f2.scene().level(), 25)
	assert_eq(f2.scene().current_index(), 0, "from page 1")
	assert_false(f2.scene_skip_visible(), "no Skip")
	assert_false(f2.booster_choice_open(), "the choice waits for the scene")
	tap_through(f2)
	assert_true(is_seen(25), "marked when it ends")
	assert_true(f2.booster_choice_open())
	assert_true(f2.confirm_booster_choice())
	assert_eq(f2.events(), ["scene_started:25", "scene_closed:25", "booster_choice_shown:26", "board_shown:26"])
	# Play again later: no scene
	f2.quit_level()
	f2.clear_events()
	assert_true(f2.press_play())
	assert_null(f2.scene())
	assert_false(has_event_prefix(f2.events(), "scene_"))


func test_IR238_5_killed_again_during_the_replay_stays_unseen_and_plays_again() -> void:
	var f: Variant = flow_at(26, [1, 7, 15, 16, 17, 20])   # 25 won, scene never finished
	if f == null:
		return
	assert_true(f.press_play())
	assert_eq(f.scene().level(), 25)
	f.tap()
	var f2: Variant = kill_and_reopen()
	if f2 == null:
		return
	assert_false(is_seen(25))
	assert_true(f2.press_play())
	assert_not_null(f2.scene(), "plays again")
	assert_eq(f2.scene().level(), 25)
	assert_eq(f2.scene().current_index(), 0)
	assert_false(f2.scene_skip_visible())


func tap_through_pages(f: Variant, pages: int) -> void:
	for i in range(pages):
		f.tap()


# ---------------------------------------------------------------- IR-239

func test_IR239_1_level_25_fail_shows_no_scene_then_the_second_attempt_won_plays_it() -> void:
	var f: Variant = flow_at(25, [1, 7, 15, 16, 17, 20])
	if f == null:
		return
	enter_board(f)
	f.clear_events()
	f.fail()
	assert_null(f.scene())
	assert_false(has_event_prefix(f.events(), "scene_"), "fail screen with no scene event")
	assert_false(is_seen(25))
	enter_board(f)
	f.clear_events()
	win_then_next(f)
	assert_eq(f.events(), ["finale_done", "popup_shown", "next_level_pressed", "scene_started:25"])
	tap_through(f)
	assert_true(is_seen(25))


func test_IR239_2_level_16_quit_plays_no_scene_and_marks_nothing() -> void:
	var f: Variant = flow_at(16, [1, 7, 15])
	if f == null:
		return
	enter_board(f)
	f.clear_events()
	f.quit_level()
	assert_false(has_event_prefix(f.events(), "scene_"))
	assert_null(f.scene())
	assert_false(is_seen(16))


func test_IR239_3_a_won_level_is_refused_so_no_scene_event() -> void:
	var f: Variant = flow_at(26, [1, 7, 15, 16, 17, 20, 25])
	if f == null:
		return
	assert_false(save.can_start(25), "starting level 25 again is refused")
	assert_false(bool(save.start_attempt(25).get("ok", false)))
	assert_false(has_event_prefix(f.events(), "scene_"))


func test_IR239_4_cancelled_attempt_plays_no_scene_and_keeps_the_seen_list() -> void:
	var f: Variant = flow_at(25, [1, 7, 15, 16, 17, 20])
	if f == null:
		return
	var before: Array = save.seen_story_beats()
	assert_true(f.press_play())
	if f.booster_choice_open():
		assert_true(f.confirm_booster_choice())
	f.clear_events()
	f.cancel_level()   # the board failed to build (IR-88)
	assert_false(has_event_prefix(f.events(), "scene_"))
	assert_null(f.scene())
	assert_eq(save.seen_story_beats(), before)
	assert_eq(save.next_level(), 25)
