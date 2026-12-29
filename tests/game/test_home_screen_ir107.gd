# GUT tests for IR-107 (home screen decisions; OQ-210 provisional defaults a-g) and the IR-38 "next launch opens the
# home screen" change. Written BEFORE the code. Pure logic: no scene. IR-107 test case 11 (Reset progress) is left to
# tests/greybox/test_debug_reset_progress.gd. Scene-level checks are in tests/greybox/test_home_view_ir107.gd.
# API expected (src/game/home_screen.gd, class_name HomeScreen, all STATIC, every function reads the save only and never
# writes; time comes from the save's own clock):
#   HomeScreen.launch_view() -> String                   "home" (what the game opens on, also after a killed app)
#   HomeScreen.after_quit() -> String                    "home" (a quit applies its fail at once and lands here)
#   HomeScreen.coins(save) -> int / HomeScreen.lives(save) -> int
#   HomeScreen.show_countdown(save) -> bool              lives < 5 and no unlimited lives running
#   HomeScreen.lives_countdown(save) -> int              seconds to the next life; 0 when full or unlimited
#   HomeScreen.show_unlimited_badge(save) -> bool
#   HomeScreen.play_target(save) -> Dictionary           {"level": int, "allowed": bool, "reason": String, "flow": String}
#       level   = save.next_level(), or 0 once level 50 is won; allowed false -> reason "no_lives" | "finished", flow ""
#       flow    = "before_board_story" (level 1 / 15 beat unseen) | "booster_choice" (level 16+) | "board"
#   HomeScreen.buy_refill(save) -> Dictionary            the real SaveService.buy_all_lives() result ({"ok": ...})
#   HomeScreen.result_buttons(won: bool) -> Array[String]   win ["Next","Home"]; failed ["Retry","Home"]
# Check: run the GUT suite; tests/game/test_home_screen_ir107.gd.
extends GutTest

const HOME: String = "res://src/game/home_screen.gd"
const T0: int = 1700000000

class FakeClock:
	extends RefCounted
	var now: int = 1700000000

	func read() -> int:
		return now


var _clock: FakeClock
var _file: String = ""


func before_each() -> void:
	_clock = FakeClock.new()
	_file = "user://zf_home_%d.json" % Time.get_ticks_usec()


func after_each() -> void:
	for f in [_file, _file + ".tmp", _file + ".bak"]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(f))


func _hs() -> Variant:
	var s: Variant = load(HOME)
	if s == null:
		fail_test("src/game/home_screen.gd (HomeScreen) does not exist yet")
	return s


func _save(values: Dictionary = {}) -> SaveService:
	var s: SaveService = SaveService.new(_file, Callable(_clock, "read"))
	if not values.is_empty():
		s.debug_set(values)
	return s


func _open_attempt() -> Dictionary:
	return SaveFile.read(_file).open_attempt


func _session(level: int, s: SaveService) -> LevelSession:
	return LevelSession.new(LevelLoader.level_path(level), s)


# ---------------------------------------------------------------- 1. new save, opening

func test_IR107_launch_opens_the_home_screen() -> void:
	var hs: Variant = _hs()
	if hs == null:
		return
	assert_eq(hs.launch_view(), "home")


func test_IR107_new_save_shows_coins_500_lives_5_no_countdown() -> void:
	var hs: Variant = _hs()
	if hs == null:
		return
	var s: SaveService = _save()
	assert_eq(hs.coins(s), 500)
	assert_eq(hs.lives(s), 5)
	assert_false(hs.show_countdown(s), "no countdown at 5 lives")
	assert_eq(hs.lives_countdown(s), 0)
	assert_false(hs.show_unlimited_badge(s))
	assert_eq(_open_attempt(), {}, "no attempt is open on the home screen")


func test_IR127_play_on_a_new_save_opens_the_board_at_once_the_comic_played_at_launch() -> void:
	var hs: Variant = _hs()
	if hs == null:
		return
	var s: SaveService = _save()
	var t: Dictionary = hs.play_target(s)
	assert_eq(int(t.level), 1)
	assert_true(bool(t.allowed))
	assert_eq(String(t.flow), "board", "CHANGED 21 Dec 2026 (IR-127): level 1 shows the board at once")
	assert_eq(_open_attempt(), {}, "choosing the target opens nothing")
	var session: LevelSession = _session(1, s)
	assert_eq(session.story_beat_due("before_board"), 0, "no comic between Play and the board")
	assert_true(session.start({"seed": 7}), session.last_error)
	assert_eq(int(_open_attempt().get("level", 0)), 1, "the save has an attempt open on level 1")


# ---------------------------------------------------------------- 2. what Play leads to

func test_IR107_play_from_level_16_goes_to_the_booster_choice_only() -> void:
	var hs: Variant = _hs()
	if hs == null:
		return
	var s: SaveService = _save({"next_level": 16, "seen_beats": [1, 7, 15]})
	var t: Dictionary = hs.play_target(s)
	assert_eq(int(t.level), 16)
	assert_eq(String(t.flow), "booster_choice")
	assert_eq(_session(16, s).story_beat_due("before_board"), 0, "no story scene before the board")


func test_IR107_level_15_unseen_plays_the_scene_then_the_board_no_booster_choice() -> void:
	pending("IR-234/IR-302 (28 Dec 2026): every scene now plays after the win of the level before it; replaced by tests/story/test_story_slot_ir302.gd and test_story_flow_order_ir234.gd")
	return
	var hs: Variant = _hs()
	if hs == null:
		return
	var s: SaveService = _save({"next_level": 15, "seen_beats": [1, 7]})
	assert_eq(String(hs.play_target(s).flow), "before_board_story")
	assert_false(PreLevelChoice.is_offered(15))


func test_IR107_level_20_unseen_goes_to_the_booster_choice_scene_comes_after_the_board() -> void:
	pending("IR-234/IR-302 (28 Dec 2026): every scene now plays after the win of the level before it; replaced by tests/story/test_story_slot_ir302.gd and test_story_flow_order_ir234.gd")
	return
	var hs: Variant = _hs()
	if hs == null:
		return
	var s: SaveService = _save({"next_level": 20, "seen_beats": [1, 7, 15, 17]})
	assert_eq(String(hs.play_target(s).flow), "booster_choice")
	assert_eq(MetaRules.story_moment(20), "after_play")


func test_IR107_level_4_unseen_goes_straight_to_the_board() -> void:
	var hs: Variant = _hs()
	if hs == null:
		return
	var s: SaveService = _save({"next_level": 4, "seen_beats": [1]})
	assert_eq(String(hs.play_target(s).flow), "board")
	assert_eq(MetaRules.story_moment(4), "", "level 4 has no beat (IR-87, 26 Dec 2026)")


func test_IR107_level_1_and_15_beats_seen_go_to_the_board() -> void:
	var hs: Variant = _hs()
	if hs == null:
		return
	assert_eq(String(hs.play_target(_save({"next_level": 1, "seen_beats": [1]})).flow), "board")
	assert_eq(String(hs.play_target(_save({"next_level": 15, "seen_beats": [1, 15]})).flow), "board")


func test_IR107_plain_level_12_goes_to_the_board() -> void:
	var hs: Variant = _hs()
	if hs == null:
		return
	var t: Dictionary = hs.play_target(_save({"next_level": 12}))
	assert_eq(int(t.level), 12)
	assert_eq(String(t.flow), "board")


# ---------------------------------------------------------------- 3. coins, lives, countdown (fake clock)

func test_IR107_lives_3_five_minutes_ago_shows_15_minutes_then_lives_4_after_20() -> void:
	var hs: Variant = _hs()
	if hs == null:
		return
	var s: SaveService = _save({"lives": 3, "coins": 410, "refill_started_at": T0 - 300})
	assert_eq(hs.lives(s), 3)
	assert_eq(hs.coins(s), 410)
	assert_true(hs.show_countdown(s))
	assert_eq(hs.lives_countdown(s), 900, "15 minutes to the next life")
	_clock.now = T0 + 1200
	assert_eq(hs.lives(s), 4, "20 minutes later")
	assert_true(hs.show_countdown(s))
	assert_eq(hs.lives_countdown(s), 900)


func test_IR107_countdown_ticks_down_with_the_clock() -> void:
	var hs: Variant = _hs()
	if hs == null:
		return
	var s: SaveService = _save({"lives": 2, "refill_started_at": T0})
	assert_eq(hs.lives_countdown(s), 1200)
	_clock.now = T0 + 90
	assert_eq(hs.lives_countdown(s), 1110)


func test_IR107_no_countdown_at_5_lives() -> void:
	var hs: Variant = _hs()
	if hs == null:
		return
	var s: SaveService = _save({"lives": 5})
	assert_false(hs.show_countdown(s))
	assert_eq(hs.lives_countdown(s), 0)


func test_IR107_unlimited_lives_show_the_badge_and_no_countdown() -> void:
	var hs: Variant = _hs()
	if hs == null:
		return
	var s: SaveService = _save({"next_level": 25, "lives": 3})
	assert_true(bool(s.start_attempt(25).ok))
	s.end_attempt("win")
	_clock.now = T0 + 120
	assert_true(s.unlimited_lives_active())
	assert_true(hs.show_unlimited_badge(s))
	assert_false(hs.show_countdown(s), "no refill countdown while unlimited lives run")
	assert_eq(hs.lives_countdown(s), 0)
	_clock.now = T0 + MetaRules.UNLIMITED_SECONDS + 1
	assert_false(hs.show_unlimited_badge(s), "the badge goes when they end")


# ---------------------------------------------------------------- 4. 0 lives

func test_IR107_zero_lives_play_starts_nothing_and_changes_nothing() -> void:
	var hs: Variant = _hs()
	if hs == null:
		return
	var s: SaveService = _save({"next_level": 14, "lives": 0, "coins": 500, "streak": 2})
	var before: Dictionary = SaveFile.read(_file)
	var t: Dictionary = hs.play_target(s)
	assert_false(bool(t.allowed))
	assert_eq(String(t.reason), "no_lives", "the refill offer is shown instead")
	assert_eq(int(t.level), 14)
	assert_eq(SaveFile.read(_file), before, "the save is unchanged")
	assert_eq(_open_attempt(), {})


func test_IR107_buy_refill_gives_5_lives_for_150_then_play_starts_the_level() -> void:
	var hs: Variant = _hs()
	if hs == null:
		return
	var s: SaveService = _save({"next_level": 14, "lives": 0, "coins": 500})
	var r: Dictionary = hs.buy_refill(s)
	assert_true(bool(r.get("ok", false)))
	assert_eq(s.lives(), 5)
	assert_eq(s.coins(), 350)
	var t: Dictionary = hs.play_target(s)
	assert_true(bool(t.allowed))
	var session: LevelSession = _session(int(t.level), s)
	assert_true(session.start({"seed": 7}), session.last_error)
	assert_eq(int(_open_attempt().get("level", 0)), 14)


func test_IR107_buy_refill_with_149_coins_is_refused_and_play_still_starts_nothing() -> void:
	var hs: Variant = _hs()
	if hs == null:
		return
	var s: SaveService = _save({"next_level": 14, "lives": 0, "coins": 149})
	var r: Dictionary = hs.buy_refill(s)
	assert_false(bool(r.get("ok", true)))
	assert_eq(s.coins(), 149)
	assert_eq(s.lives(), 0)
	assert_false(bool(hs.play_target(s).allowed))


func test_IR107_buy_refill_at_5_lives_is_refused() -> void:
	var hs: Variant = _hs()
	if hs == null:
		return
	var s: SaveService = _save({"lives": 5, "coins": 500})
	assert_false(bool(hs.buy_refill(s).get("ok", true)))
	assert_eq(s.coins(), 500)


func test_IR107_zero_lives_level_25_finale_play_works() -> void:
	var hs: Variant = _hs()
	if hs == null:
		return
	var s: SaveService = _save({"next_level": 25, "lives": 0})
	var t: Dictionary = hs.play_target(s)
	assert_true(bool(t.allowed))
	assert_eq(int(t.level), 25)
	assert_eq(String(t.flow), "booster_choice")


func test_IR107_zero_lives_level_26_with_unlimited_lives_left_play_works() -> void:
	var hs: Variant = _hs()
	if hs == null:
		return
	var s: SaveService = _save({"next_level": 26, "lives": 0, "unlimited_until": T0 + 480})
	var t: Dictionary = hs.play_target(s)
	assert_true(bool(t.allowed))
	assert_eq(int(t.level), 26)


func test_IR107_zero_lives_level_50_finale_play_works() -> void:
	var hs: Variant = _hs()
	if hs == null:
		return
	var s: SaveService = _save({"next_level": 50, "lives": 0})
	assert_true(bool(hs.play_target(s).allowed))


# ---------------------------------------------------------------- 5. retry screen -> Home

func test_IR107_failed_level_12_then_home_costs_nothing_more_and_play_restarts_it() -> void:
	var hs: Variant = _hs()
	if hs == null:
		return
	var s: SaveService = _save({"next_level": 12, "lives": 5, "coins": 800, "streak": 3})
	assert_true(bool(s.start_attempt(12).ok))
	s.end_attempt("fail")
	var after_fail: Dictionary = SaveFile.read(_file)
	assert_eq(hs.lives(s), 4, "the life was lost when the attempt ended")
	assert_eq(hs.result_buttons(false).size(), 2)
	assert_eq(",".join(hs.result_buttons(false)), "Retry,Home")
	# going home: only reads
	hs.coins(s)
	hs.lives(s)
	hs.play_target(s)
	assert_eq(SaveFile.read(_file), after_fail, "Home changes nothing in the save")
	assert_eq(s.attempt_log().size(), 1, "no second log entry")
	assert_eq(s.streak(), 0, "reset by the fail, not by Home")
	assert_eq(s.coins(), 800)
	var t: Dictionary = hs.play_target(s)
	assert_true(bool(t.allowed))
	assert_eq(int(t.level), 12)
	var session: LevelSession = _session(12, s)
	assert_true(session.start({"seed": 9}), session.last_error)
	assert_eq(int(_open_attempt().get("level", 0)), 12, "a new attempt")


func test_IR107_result_buttons_on_the_win_screen_are_next_and_home() -> void:
	var hs: Variant = _hs()
	if hs == null:
		return
	assert_eq(",".join(hs.result_buttons(true)), "Next,Home")


# ---------------------------------------------------------------- 6. quit

func test_IR107_quit_level_12_costs_a_life_streak_0_one_log_entry_coins_kept_and_lands_home() -> void:
	var hs: Variant = _hs()
	if hs == null:
		return
	var s: SaveService = _save({"next_level": 12, "lives": 5, "streak": 3, "coins": 1000})
	var session: LevelSession = _session(12, s)
	assert_true(session.start({"seed": 7}), session.last_error)
	assert_eq(s.lives(), 5, "nothing is taken before the attempt ends")
	assert_true(session.quit())
	assert_eq(hs.after_quit(), "home")
	assert_eq(hs.lives(s), 4)
	assert_eq(s.streak(), 0)
	assert_eq(hs.coins(s), 1000)
	assert_eq(s.attempt_log().size(), 1)
	var e: Dictionary = s.attempt_log()[0]
	assert_eq(int(e.level), 12)
	assert_false(bool(e.won))
	assert_true(bool(e.quit))
	assert_true(bool(e.first_try))
	assert_eq(_open_attempt(), {})
	hs.play_target(s)
	assert_eq(s.attempt_log().size(), 1, "arriving home logs nothing more")
	assert_eq(s.lives(), 4)


func test_IR107_quit_on_finale_25_costs_no_life() -> void:
	var hs: Variant = _hs()
	if hs == null:
		return
	var s: SaveService = _save({"next_level": 25, "lives": 2})
	var session: LevelSession = _session(25, s)
	assert_true(session.start({"seed": 7}), session.last_error)
	assert_true(session.quit())
	assert_eq(hs.after_quit(), "home")
	assert_eq(hs.lives(s), 2)


func test_IR38_IR107_killed_app_next_launch_is_the_home_screen_with_the_life_taken() -> void:
	var hs: Variant = _hs()
	if hs == null:
		return
	var s: SaveService = _save({"next_level": 12, "lives": 5})
	var session: LevelSession = _session(12, s)
	assert_true(session.start({"seed": 7}), session.last_error)
	# killed here: the next launch is a new SaveService on the same file
	var again: SaveService = SaveService.new(_file, Callable(_clock, "read"))
	assert_eq(hs.launch_view(), "home", "the next launch opens the home screen")
	assert_eq(again.next_level(), 12, "level 12 not resumed")
	assert_eq(hs.lives(again), 4)
	assert_eq(_open_attempt(), {})
	assert_eq(again.attempt_log().size(), 1)


# ---------------------------------------------------------------- 7. win 12

func test_IR107_level_12_won_home_shows_win_coins_streak_plus_1_and_play_starts_13() -> void:
	var hs: Variant = _hs()
	if hs == null:
		return
	var s: SaveService = _save({"next_level": 12, "lives": 5, "streak": 3, "coins": 1000})
	var session: LevelSession = _session(12, s)
	assert_true(session.start({"seed": 7}), session.last_error)
	s.end_attempt("win", 0)
	assert_eq(hs.coins(s), 1000 + GoalTracker.win_coins(0))
	assert_eq(hs.lives(s), 5, "lives unchanged")
	assert_eq(s.streak(), 4)
	var t: Dictionary = hs.play_target(s)
	assert_eq(int(t.level), 13)
	assert_true(bool(t.allowed))


# ---------------------------------------------------------------- 8, 9. finales

func test_IR107_level_25_won_shows_the_unlimited_lives_badge_on_home() -> void:
	var hs: Variant = _hs()
	if hs == null:
		return
	var s: SaveService = _save({"next_level": 25, "lives": 3})
	assert_true(bool(s.start_attempt(25).ok))
	s.end_attempt("win", 0)
	assert_true(hs.show_unlimited_badge(s), "a badge, not a pop-up")
	assert_eq(int(hs.play_target(s).level), 26)


func test_IR107_level_50_won_play_does_nothing_and_opens_no_attempt() -> void:
	var hs: Variant = _hs()
	if hs == null:
		return
	var s: SaveService = _save({"next_level": 50})
	assert_true(bool(s.start_attempt(50).ok))
	s.end_attempt("win", 0)
	var before: Dictionary = SaveFile.read(_file)
	var t: Dictionary = hs.play_target(s)
	assert_false(bool(t.allowed))
	assert_eq(int(t.level), 0)
	assert_eq(String(t.reason), "finished")
	assert_eq(SaveFile.read(_file), before)
	assert_eq(_open_attempt(), {})


# ---------------------------------------------------------------- 12. pop-up count

func test_IR107_at_most_one_screen_between_play_and_the_board_for_levels_1_to_50() -> void:
	var hs: Variant = _hs()
	if hs == null:
		return
	for n in range(1, MetaRules.LAST_LEVEL + 1):
		var s: SaveService = _save({"next_level": n, "lives": 5, "seen_beats": []})
		var t: Dictionary = hs.play_target(s)
		assert_true(bool(t.allowed), "level %d" % n)
		var story_first: bool = MetaRules.story_moment(n) == "before_board"
		var choice: bool = PreLevelChoice.is_offered(n)
		assert_false(story_first and choice, "level %d: never two full-screen pop-ups before the board" % n)
		var expected: String = "board"
		if story_first:
			expected = "before_board_story"
		elif choice:
			expected = "booster_choice"
		assert_eq(String(t.flow), expected, "level %d" % n)
		# the other beats never sit between Play and the board
		if MetaRules.story_moment(n) == "after_play" or MetaRules.story_moment(n) == "after_win":
			assert_ne(String(t.flow), "before_board_story", "level %d" % n)
