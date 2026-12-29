# GUT tests for IR-234 (CHANGED 29 Dec 2026, OWNER DECISION, IR-320 to IR-323): after a win the order is: win finale, "Level won!" popup (state WON, NO scene open), "Next level" tapped, every due scene,
# booster choice (from level 16), the level. A scene never starts before "Next level". Level 50: no "Next level"; the popup carries "Thank you, come back soon!" which plays scene 50 then the celebration.
# Beat -> the win it follows (MetaRules.story_beats_after_win): 7 after 6, 15 after 14, 16 and 17 after 16, 20 after 19, 25 after 25, 30 after 29, 35 after 34, 40 after 39, 45 after 44, 50 after 50. Level 1's comic stays at launch (IR-127).
# NEW StoryFlow API (tests/API_CONTRACT_b.md section K): win() adds only finale_done, popup_shown; press_next_level() adds next_level_pressed and then starts the first due scene (chained 16 -> 17); at level 50
# press_see_the_ending() adds see_the_ending_pressed and starts scene 50 (then celebration_shown); see_the_ending_available() is true only at level 50 after the win.
# The real-scene regression gate is tests/story/test_story_timing_ir320_324.gd. Check: run this file with -gselect=test_story_flow_order_ir234.
extends "res://tests/story/story_flow_base.gd"

const NA := preload("res://tests/helpers/new_api.gd")
const MR: String = "res://src/game/meta_rules.gd"
const AFTER_WIN: Dictionary = {7: 6, 15: 14, 16: 16, 17: 16, 20: 19, 25: 25, 30: 29, 35: 34, 40: 39, 45: 44, 50: 50}   # beat -> level whose win plays it (IR-234)


## Every story beat of the game except `unseen`: what a save looks like when exactly those scenes are still to come.
func all_beats_but(unseen: Array) -> Array:
	var seen: Array = []
	for b in [1, 7, 15, 16, 17, 20, 25, 30, 35, 40, 45, 50]:
		if not unseen.has(b):
			seen.append(b)
	return seen


## Opens `level` for real (Play, booster choice, scenes closed), clears the event log, then wins it (the popup shows; NO scene). `unseen` = the beats still to play.
func _won(level: int, unseen: Array) -> Variant:
	var f: Variant = flow_at(level, all_beats_but(unseen))
	if f == null:
		return null
	enter_board(f)
	f.clear_events()
	f.win()
	return f


func test_IR234_0_the_map_of_beats_to_wins_is_in_meta_rules() -> void:
	if not NA.has_fn(MR, "story_beats_after_win"):
		fail_test("missing API: MetaRules.story_beats_after_win(level) (API_CONTRACT_b.md B1)")
		return
	for beat in AFTER_WIN:
		var lv: int = AFTER_WIN[beat]
		var got: Array = NA.script(MR).call("story_beats_after_win", lv)
		assert_true(got.has(beat), "beat %d plays after the win of level %d (got %s)" % [beat, lv, got])
	assert_eq(NA.script(MR).call("story_beats_after_win", 16), [16, 17], "level 16 holds two scenes in beat order")
	for lv in range(1, 51):
		if not AFTER_WIN.values().has(lv):
			assert_eq(NA.script(MR).call("story_beats_after_win", lv), [], "level %d has no scene after its win" % lv)


func test_IR234_1_level_25_first_win_popup_first_then_next_level_then_the_scene_then_the_choice() -> void:
	var f: Variant = _won(25, [25])
	if f == null:
		return
	assert_eq(f.popup_title(), "Level won!")
	assert_null(f.scene(), "no scene opens by itself: the popup waits for Next level (IR-320)")
	assert_eq(f.events(), ["finale_done", "popup_shown"], "only the finale and the popup so far")
	assert_true(f.next_level_enabled(), "Next level is pressable on the visible popup")
	assert_true(f.press_next_level())
	assert_not_null(f.scene(), "the scene starts after the tap")
	tap_through(f)
	assert_true(f.booster_choice_open(), "level 26 has a booster choice (16 or above)")
	assert_true(f.confirm_booster_choice())
	assert_eq(f.events(), ["finale_done", "popup_shown", "next_level_pressed", "scene_started:25", "scene_closed:25", "booster_choice_shown:26", "board_shown:26"])


func test_IR234_2_next_level_is_not_pressable_while_a_scene_is_open() -> void:
	var f: Variant = _won(25, [25])
	if f == null:
		return
	assert_true(f.press_next_level())
	assert_not_null(f.scene())
	assert_false(f.next_level_enabled(), "Next level disabled during the scene")
	assert_false(f.press_next_level(), "the press is ignored")
	assert_eq(f.events().count("next_level_pressed"), 1)
	assert_eq(save.next_level(), 26, "the win itself is already saved")


func test_IR234_3_level_12_no_scene_no_booster_choice() -> void:
	var f: Variant = _won(12, [])
	if f == null:
		return
	assert_null(f.scene())
	assert_true(f.press_next_level())
	assert_false(f.booster_choice_open(), "13 is below 16")
	assert_eq(f.events(), ["finale_done", "popup_shown", "next_level_pressed", "board_shown:13"])


func test_IR234_4_level_16_first_win_holds_scenes_16_and_17_chained_after_next_level() -> void:
	var f: Variant = _won(16, [16, 17])
	if f == null:
		return
	assert_eq(f.events(), ["finale_done", "popup_shown"], "neither scene starts before Next level")
	assert_null(f.scene())
	assert_true(f.press_next_level())
	assert_eq(scene_level(f), 16)
	tap_through_one_scene(f)
	assert_not_null(f.scene(), "scene 17 follows scene 16 at once")
	assert_eq(scene_level(f), 17)
	tap_through(f)
	assert_true(f.confirm_booster_choice())
	assert_eq(f.events(), ["finale_done", "popup_shown", "next_level_pressed", "scene_started:16", "scene_closed:16", "scene_started:17", "scene_closed:17", "booster_choice_shown:17", "board_shown:17"])
	assert_false(save.can_start(16), "level 16 can't be played again (IR-79)")


## Taps until the CURRENT scene closes (the one open now), without opening more.
func tap_through_one_scene(f: Variant) -> void:
	var beat: int = scene_level(f)
	var n: int = 0
	while f.scene() != null and scene_level(f) == beat and n < 60:
		f.tap()
		n += 1


func test_IR234_5_level_50_see_the_ending_scene_celebration_then_home_button() -> void:
	var f: Variant = _won(50, [50])
	if f == null:
		return
	assert_null(f.scene(), "no scene before the tap (IR-323)")
	assert_false(f.next_level_available(), "level 50 has no Next level")
	assert_true(f.see_the_ending_available() if f.has_method("see_the_ending_available") else false, "the popup carries Thank you, come back soon! (StoryFlow.see_the_ending_available)")
	assert_true(f.press_see_the_ending() if f.has_method("press_see_the_ending") else false)
	assert_not_null(f.scene())
	assert_false(f.home_button_enabled(), "the popup's home button waits for the scene")
	tap_through(f)
	assert_eq(f.events(), ["finale_done", "popup_shown", "see_the_ending_pressed", "scene_started:50", "scene_closed:50", "celebration_shown"])
	assert_false(f.booster_choice_open())
	assert_true(f.home_button_enabled())


func test_IR234_6_level_25_with_the_scene_already_seen_has_no_scene() -> void:
	var f: Variant = _won(25, [])
	if f == null:
		return
	assert_null(f.scene())
	assert_true(f.press_next_level())
	assert_true(f.confirm_booster_choice())
	assert_eq(f.events(), ["finale_done", "popup_shown", "next_level_pressed", "booster_choice_shown:26", "board_shown:26"])


func test_IR234_7_start_of_level_scenes_sit_in_the_slot_after_next_level() -> void:
	# level 6 won -> popup -> Next level -> scene 7 -> board 7, and level 7's own Play shows no scene
	var f: Variant = _won(6, [7])
	if f == null:
		return
	assert_eq(f.events(), ["finale_done", "popup_shown"])
	assert_true(f.press_next_level())
	assert_eq(scene_level(f), 7)
	tap_through(f)
	assert_eq(f.events(), ["finale_done", "popup_shown", "next_level_pressed", "scene_started:7", "scene_closed:7", "board_shown:7"])
	var g: Variant = _won(14, [15])   # level 14 -> scene 15, no booster choice (15 < 16)
	if g == null:
		return
	assert_true(g.press_next_level())
	tap_through(g)
	assert_false(g.booster_choice_open())
	assert_eq(g.events(), ["finale_done", "popup_shown", "next_level_pressed", "scene_started:15", "scene_closed:15", "board_shown:15"])
	var h: Variant = _won(19, [20])   # level 19 -> scene 20, booster choice 20, board 20
	if h == null:
		return
	assert_true(h.press_next_level())
	tap_through(h)
	assert_true(h.booster_choice_open())
	assert_true(h.confirm_booster_choice())
	assert_eq(h.events(), ["finale_done", "popup_shown", "next_level_pressed", "scene_started:20", "scene_closed:20", "booster_choice_shown:20", "board_shown:20"])


func test_IR234_7b_every_remaining_beat_plays_after_next_level_of_the_win_before_it() -> void:
	for beat in [30, 35, 40, 45]:
		var lv: int = AFTER_WIN[beat]
		var f: Variant = _won(lv, [beat])
		if f == null:
			return
		assert_eq(f.events(), ["finale_done", "popup_shown"], "beat %d: no scene before Next level" % beat)
		assert_true(f.press_next_level())
		assert_eq(f.events().slice(0, 4), ["finale_done", "popup_shown", "next_level_pressed", "scene_started:%d" % beat], "beat %d follows the win of level %d after Next level" % [beat, lv])


func test_IR234_scene_changes_no_coins_lives_or_goals() -> void:
	var f: Variant = flow_at(25, all_beats_but([25]), {"coins": 700})
	if f == null:
		return
	enter_board(f)
	f.win()
	var coins: int = save.coins()
	var lives: int = save.lives()
	var next: int = save.next_level()
	f.press_next_level()
	tap_through(f)
	assert_eq(save.coins(), coins)
	assert_eq(save.lives(), lives)
	assert_eq(save.next_level(), next)
