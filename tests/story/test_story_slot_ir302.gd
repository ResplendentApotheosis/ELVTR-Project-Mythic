# GUT tests for IR-302 (28 Dec 2026) and the IR-236 / IR-237 cases moved by IR-234: no story scene ever plays between Play and the board or before a result popup;
# every scene except the level 1 comic sits in the slot after "Level won!" and before "Next level". Flow-level (StoryFlow), plus LevelSession.story_beat_due.
# NEW API (tests/API_CONTRACT_b.md B1): MetaRules.story_beats_after_win(level), STORY_AFTER_WIN_OF; story_moment() is "launch" for 1, "after_win" for every other beat.
# Check: run this file with -gselect=test_story_slot_ir302.
extends "res://tests/story/story_flow_base.gd"

const AFTER_WIN: Dictionary = {7: 6, 15: 14, 16: 16, 17: 16, 20: 19, 25: 25, 30: 29, 35: 34, 40: 39, 45: 44, 50: 50}   # beat -> level whose win plays it
const BEATS: Array[int] = [7, 15, 16, 17, 20, 25, 30, 35, 40, 45, 50]


## What a save has seen when it follows the game in order and is about to press Play for `level`: every beat whose win is below `level` (and the comic).
func seen_before(level: int) -> Array:
	var seen: Array = [1]
	for b in BEATS:
		if int(AFTER_WIN[b]) < level:
			seen.append(b)
	return seen


func test_IR302_1_no_scene_between_play_and_the_board_for_any_level_2_to_50() -> void:
	for level in range(2, 51):
		save.debug_set({"next_level": level, "lives": 5, "coins": 500, "seen_beats": seen_before(level)})
		var f: Variant = make_flow(save)
		if f == null:
			return
		assert_true(f.press_play(), "level %d: Play is accepted" % level)
		if f.booster_choice_open():
			assert_true(f.confirm_booster_choice())
		var ev: Array = f.events()
		var board: int = ev.find("board_shown:%d" % level)
		assert_gte(board, 0, "level %d: the board shows" % level)
		for i in range(ev.size()):
			assert_false(String(ev[i]).begins_with("scene_started"), "level %d: no scene starts after Play (events %s)" % [level, ev])
		assert_null(f.scene(), "level %d: no scene is open on the board" % level)
		save.end_attempt("fail")   # leave no open attempt for the next level


func test_IR302_2_level_16_scenes_wait_for_the_finale_and_the_popup() -> void:
	save.debug_set({"next_level": 16, "lives": 5, "coins": 500, "seen_beats": seen_before(16)})
	var f: Variant = make_flow(save)
	if f == null:
		return
	enter_board(f)
	f.clear_events()
	win_then_next(f)
	var ev: Array = f.events()
	assert_eq(ev.slice(0, 4), ["finale_done", "popup_shown", "next_level_pressed", "scene_started:16"])
	tap_through(f)
	var all: Array = f.events()
	assert_lt(all.find("scene_closed:16"), all.find("scene_started:17"), "16 closes before 17 starts")
	assert_lt(all.find("next_level_pressed"), all.find("scene_closed:17"), "Next level comes first, then both scenes (IR-321)")
	assert_false(all.has("board_shown:17"), "no board before Next level")


func test_IR302_3_a_fresh_save_plays_the_level_1_comic_at_launch_before_the_home_screen() -> void:
	save.debug_set({"seen_beats": []})
	var plan: Dictionary = HomeScreen.launch_plan(save)
	assert_true(bool(plan.get("comic", false)), "the comic plays at launch on a fresh save (IR-127)")
	assert_eq(MetaRules.story_moment(1), "launch")
	for b in BEATS:
		assert_eq(MetaRules.story_moment(b), "after_win", "beat %d plays in the after-win slot" % b)


func test_IR302_4_before_board_and_after_play_are_never_due_in_a_level_session() -> void:
	for level in [7, 15, 17, 20, 30, 35, 40, 45]:
		save.debug_set({"next_level": level, "lives": 5, "coins": 500, "seen_beats": [1], "hero_unlocked": ["hoof_tap", "tail_slam", "peach_toss"]})
		var s: LevelSession = LevelSession.new(LevelLoader.level_path(level), save)
		assert_eq(s.story_beat_due("before_board"), 0, "level %d: nothing before the board" % level)
		if not s.start({"seed": 7}):
			continue
		assert_eq(s.story_beat_due("after_play"), 0, "level %d: nothing right after Play" % level)
		assert_eq(s.story_beat_due("before_board"), 0)
		save.end_attempt("fail")


func test_IR302_5_an_unseen_beat_from_an_earlier_win_plays_at_the_next_play_before_the_board_provisional() -> void:
	# OQ-367 (c) default A: a save past level 29 with beat 30 unseen plays it at Play, from page 1, before the booster choice and the board.
	save.debug_set({"next_level": 31, "lives": 5, "coins": 500, "seen_beats": seen_before(31).filter(func(b: int) -> bool: return b != 30)})
	var f: Variant = make_flow(save)
	if f == null:
		return
	assert_true(f.press_play())
	assert_not_null(f.scene(), "beat 30 plays first")
	assert_eq(scene_level(f), 30)
	assert_eq(scene_index(f), 0)
	assert_false(f.scene_skip_visible(), "30 is a key scene: no Skip")
	tap_through(f)
	if f.booster_choice_open():
		assert_true(f.confirm_booster_choice())
	var ev: Array = f.events()
	assert_lt(ev.find("scene_closed:30"), ev.find("board_shown:31"), "the scene ends before the board")


# ---------------------------------------------------------------- IR-236 and IR-237 cases moved by IR-234

func test_IR236_5_key_scene_7_after_level_6s_popup_has_no_skip_and_scene_15_after_level_14s_has_skip() -> void:
	save.debug_set({"next_level": 6, "lives": 5, "coins": 500, "seen_beats": seen_before(6)})
	var f: Variant = make_flow(save)
	if f == null:
		return
	enter_board(f)
	win_then_next(f)
	assert_eq(scene_level(f), 7)
	assert_false(f.scene_skip_visible(), "7 on its first viewing: no Skip")
	save.debug_set({"next_level": 14, "lives": 5, "coins": 500, "seen_beats": seen_before(14)})
	var g: Variant = make_flow(save)
	if g == null:
		return
	enter_board(g)
	win_then_next(g)
	assert_eq(scene_level(g), 15)
	assert_true(g.scene_skip_visible(), "15 is not key: Skip")


func test_IR237_2_level_19_won_scene_20_is_in_seen_beats_as_soon_as_it_starts() -> void:
	save.debug_set({"next_level": 19, "lives": 5, "coins": 500, "seen_beats": seen_before(19)})
	var f: Variant = make_flow(save)
	if f == null:
		return
	enter_board(f)
	assert_false(is_seen(20))
	win_then_next(f)
	assert_not_null(f.scene())
	assert_eq(scene_level(f), 20)
	assert_true(is_seen(20), "a non-key beat is marked when its scene starts (IR-237)")


func test_IR87_the_beat_levels_are_still_exactly_the_twelve() -> void:
	assert_eq(MetaRules.STORY_BEAT_LEVELS, [1, 7, 15, 16, 17, 20, 25, 30, 35, 40, 45, 50] as Array[int])
