# GUT scene tests for IR-107 (home screen) in scenes/greybox/greybox.tscn. Written BEFORE the code. IR-107 case 11
# (Reset progress) is in test_debug_reset_progress.gd. API expected:
#   greybox.gd: var home_view (a GreyboxHomeView, node "HomeView", child of the scene root); func show_home() -> void
#     (shows the home view, hides the board / board frame / HUD / pop-ups / story, refreshes its labels from `save`,
#     clears the message); func play_next(path: String = "") -> void (what PlayButton does: HomeScreen.play_target(save);
#     "" = LevelLoader.level_path(level), else that file is used for the level; refused at 0 lives -> pop-up page
#     "refill"; level 50 won -> nothing). The scene opens on the home view at launch and starts no attempt.
#   GreyboxHomeView (scenes/greybox/greybox_home_view.gd) descendants: PlayButton (Button), TitleLabel, CoinsLabel,
#     LivesLabel, CountdownLabel (visible only while lives < 5 and no unlimited lives), UnlimitedBadge (visible only while
#     unlimited lives run), MessageLabel (the "This level couldn't be loaded" text), LevelsLabel "W / 50", FragmentsLabel
#     "F / 8", GuardiansLabel (contains "Rat" once restored), container AreasRow with children Area1..Area5, each
#     holding NameLabel and ProgressLabel ("A / 10"; empty when not visited; a not-visited area has no thumbnail).
#   GreyboxPopups: win_home_button and retry_home_button (Buttons, text "Home"), page "refill" with refill_buy_button,
#     refill_wait_button, refill_message (Label); show_page("refill") / current_page().
#   Next button (popups.next_button) uses the same path as Play (refill offer at 0 lives).
# Throwaway saves are swapped into scene.save; scene.save_path is set to a throwaway before _ready, so the real user://greybox_save.json is never touched.
extends GutTest

const SCENE: String = "res://scenes/greybox/greybox.tscn"
const BAD: String = "res://tests/greybox/fixtures/level_fixture_bad_012.json"

var _scratch: Array[String] = []   # throwaway saves under user://; the real user://greybox_save.json is never opened


func after_each() -> void:
	for p in _scratch:
		for f in [p, p + ".tmp", p + ".bak"]:
			if FileAccess.file_exists(f):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	_scratch = []


func _path() -> String:
	var p: String = "user://zf_homeview_%d_%d.json" % [Time.get_ticks_usec(), _scratch.size()]
	_scratch.append(p)
	return p


func _scene() -> Control:
	var scene: Control = (load(SCENE) as PackedScene).instantiate() as Control
	var boot: String = _path()
	SaveService.new(boot, func() -> int: return 1700000000).debug_set({"seen_beats": [1]})   # the level 1 comic would otherwise open at launch
	scene.set("save_path", boot)   # before _ready, so the real save is never opened
	add_child_autofree(scene)
	return scene


## Swaps a throwaway save (the scene's own clock) into the scene, then shows the home view.
func _home_with(scene: Control, values: Dictionary, path: String = "") -> SaveService:
	if path == "":
		path = _path()
	var s: SaveService = SaveService.new(path, Callable(scene, "_now"))
	if not values.has("seen_beats"):   # StoryFlow.catch_up_beat opens the lowest unseen earlier beat at Play: seed every beat below the next level
		values = values.duplicate()
		var lvl: int = int(values.get("next_level", 1))
		var seen: Array = [1]
		for beat in MetaRules.STORY_AFTER_WIN_OF:
			if int(MetaRules.STORY_AFTER_WIN_OF[beat]) < lvl:
				seen.append(int(beat))
		values["seen_beats"] = seen
	if not values.is_empty():
		s.debug_set(values)
	scene.save = s
	scene.session = LevelSession.new(LevelLoader.level_path(maxi(s.next_level(), 1)), s)
	scene.call("show_home")
	return s


func _node(scene: Control, node_name: String) -> Node:
	var home: Node = scene.get("home_view")
	if home == null:
		fail_test("scene.home_view is missing")
		return null
	var n: Node = home.find_child(node_name, true, false)
	if n == null:
		fail_test("HomeView has no node named " + node_name)
	return n


func _text(scene: Control, node_name: String) -> String:
	var n: Node = _node(scene, node_name)
	return (n as Label).text if n != null else ""


func _press_play(scene: Control) -> void:
	var b: Node = _node(scene, "PlayButton")
	if b != null:
		(b as Button).pressed.emit()


func _home_visible(scene: Control) -> bool:
	var h: Node = scene.get("home_view")
	return h != null and (h as Control).is_visible_in_tree()


func _open_attempt(path: String) -> Dictionary:
	return SaveFile.read(path).open_attempt


func _page(scene: Control) -> String:
	return (scene.get("popups") as GreyboxPopups).current_page()


# ---------------------------------------------------------------- 1. opening

func test_IR107_scene_opens_on_the_home_view_with_no_board_and_no_attempt() -> void:
	var scene: Control = _scene()
	assert_not_null(scene.get_node_or_null("HomeView"), "a HomeView node under the scene root")
	assert_true(_home_visible(scene), "the home view is the first screen")
	assert_false((scene.get("board_view") as Control).is_visible_in_tree(), "no board")
	assert_false((scene.get("board_frame") as Control).is_visible_in_tree())
	assert_false((scene.get("hud") as Control).is_visible_in_tree(), "no HUD")
	assert_eq(_page(scene), "", "no pop-up")
	assert_null(scene.get("_story"), "no story scene")
	assert_eq((scene.get("session") as LevelSession).attempt, null, "no attempt started")
	assert_eq(_open_attempt(String(scene.get("save_path"))), {}, "the saved file has no attempt open")


func test_IR107_scene_new_save_shows_title_play_coins_500_lives_5_no_countdown() -> void:
	var scene: Control = _scene()
	_home_with(scene, {})
	assert_not_null(_node(scene, "TitleLabel"))
	assert_true((_node(scene, "PlayButton") as Button).is_visible_in_tree())
	assert_true(_text(scene, "CoinsLabel").contains("500"), _text(scene, "CoinsLabel"))
	assert_true(_text(scene, "LivesLabel").contains("5"), _text(scene, "LivesLabel"))
	assert_false((_node(scene, "CountdownLabel") as Control).is_visible_in_tree())
	assert_false((_node(scene, "UnlimitedBadge") as Control).is_visible_in_tree())


# ---------------------------------------------------------------- 3. coins, lives, countdown

func test_IR107_scene_lives_3_shows_coins_lives_and_the_countdown() -> void:
	pending("IR-306 (28 Dec 2026): the countdown now sits inside the heart pill text (LivesLabel); see tests/screens/test_landing_ir306.gd")
	return
	var scene: Control = _scene()
	_home_with(scene, {"lives": 3, "coins": 410, "refill_started_at": int(Time.get_unix_time_from_system()) - 300})
	assert_true(_text(scene, "CoinsLabel").contains("410"))
	assert_true(_text(scene, "LivesLabel").contains("3"))
	var c: Control = _node(scene, "CountdownLabel") as Control
	assert_true(c.is_visible_in_tree())
	assert_ne((c as Label).text, "")


func test_IR107_scene_unlimited_lives_hide_the_countdown_and_show_the_badge() -> void:
	var scene: Control = _scene()
	_home_with(scene, {"lives": 3, "unlimited_until": int(Time.get_unix_time_from_system()) + 120})
	assert_false((_node(scene, "CountdownLabel") as Control).is_visible_in_tree())
	assert_true((_node(scene, "UnlimitedBadge") as Control).is_visible_in_tree())


# ---------------------------------------------------------------- 2. Play paths

func test_IR107_scene_play_on_level_1_goes_straight_to_the_board_with_an_attempt() -> void:
	# IR-127: the level 1 comic plays at launch, before the home page; Play never shows it.
	assert_eq(MetaRules.story_moment(1), "launch")
	var scene: Control = _scene()
	var path: String = _path()
	_home_with(scene, {}, path)
	_press_play(scene)
	assert_false(_home_visible(scene))
	assert_null(scene.get("_story"), "no comic after Play")
	assert_eq(int(_open_attempt(path).get("level", 0)), 1, "the attempt is open at once")
	assert_eq((scene.get("session") as LevelSession).state, LevelSession.PLAYING)
	assert_true((scene.get("board_view") as Control).is_visible_in_tree())


func test_IR107_scene_play_on_level_15_unseen_shows_the_scene_then_the_board_no_choice() -> void:
	pending("IR-234/IR-302 (28 Dec 2026): every scene now plays after the win of the level before it; replaced by tests/story/test_story_slot_ir302.gd and test_story_flow_order_ir234.gd")
	return
	var scene: Control = _scene()
	var path: String = _path()
	_home_with(scene, {"next_level": 15, "seen_beats": [1, 7]}, path)
	_press_play(scene)
	assert_not_null(scene.get("_story"))
	assert_eq(int((scene.get("_story") as StoryPlayer).level()), 15)
	scene.call("_on_story_skip")
	assert_eq(_page(scene), "", "no booster choice at level 15")
	assert_eq(int(_open_attempt(path).get("level", 0)), 15)


func test_IR107_scene_play_on_level_16_shows_only_the_booster_choice() -> void:
	var scene: Control = _scene()
	var path: String = _path()
	_home_with(scene, {"next_level": 16, "seen_beats": [1, 7, 15]}, path)
	_press_play(scene)
	assert_null(scene.get("_story"), "no story scene")
	assert_eq(_page(scene), "pre", "the booster choice is the only screen")
	assert_false(_home_visible(scene))
	assert_eq(_open_attempt(path), {}, "the attempt opens when the choice is made")


func test_IR107_scene_play_on_level_20_choice_then_board_then_the_scene() -> void:
	pending("IR-234/IR-302 (28 Dec 2026): every scene now plays after the win of the level before it; replaced by tests/story/test_story_slot_ir302.gd and test_story_flow_order_ir234.gd")
	return
	var scene: Control = _scene()
	var path: String = _path()
	_home_with(scene, {"next_level": 20, "seen_beats": [1, 7, 15, 17]}, path)
	_press_play(scene)
	assert_eq(_page(scene), "pre")
	assert_null(scene.get("_story"))
	scene.call("_on_pre_start")
	assert_eq(int(_open_attempt(path).get("level", 0)), 20)
	assert_not_null(scene.get("_story"), "the level 20 scene plays on the board")
	assert_eq(int((scene.get("_story") as StoryPlayer).level()), 20)


func test_IR107_scene_play_on_level_7_goes_to_the_board_then_the_scene() -> void:
	pending("IR-234/IR-302 (28 Dec 2026): every scene now plays after the win of the level before it; replaced by tests/story/test_story_slot_ir302.gd and test_story_flow_order_ir234.gd")
	return
	var scene: Control = _scene()
	var path: String = _path()
	_home_with(scene, {"next_level": 7, "seen_beats": [1]}, path)
	_press_play(scene)
	assert_eq(int(_open_attempt(path).get("level", 0)), 7, "the board at once")
	assert_not_null(scene.get("_story"))
	assert_eq(int((scene.get("_story") as StoryPlayer).level()), 7)


# ---------------------------------------------------------------- 4. 0 lives

func test_IR107_scene_play_at_0_lives_starts_nothing_and_offers_the_refill() -> void:
	var scene: Control = _scene()
	var path: String = _path()
	var s: SaveService = _home_with(scene, {"next_level": 14, "lives": 0, "coins": 500}, path)
	var before: Dictionary = SaveFile.read(path)
	_press_play(scene)
	assert_eq(SaveFile.read(path), before, "nothing changed")
	assert_eq(_open_attempt(path), {})
	assert_eq(_page(scene), "refill", "the refill offer shows")
	var buy: Button = (scene.get("popups") as GreyboxPopups).get("refill_buy_button") as Button
	assert_not_null(buy)
	if buy == null:
		return
	buy.pressed.emit()
	assert_eq(s.lives(), 5)
	assert_eq(s.coins(), 350)
	assert_eq(_page(scene), "")
	assert_true(_home_visible(scene), "back on the home screen")
	_press_play(scene)
	assert_eq(int(_open_attempt(path).get("level", 0)), 14, "Play now starts level 14")


func test_IR107_scene_refill_with_149_coins_is_refused() -> void:
	var scene: Control = _scene()
	var s: SaveService = _home_with(scene, {"next_level": 14, "lives": 0, "coins": 149})
	_press_play(scene)
	assert_eq(_page(scene), "refill")
	var buy: Button = (scene.get("popups") as GreyboxPopups).get("refill_buy_button") as Button
	assert_not_null(buy)
	if buy == null:
		return
	buy.pressed.emit()
	assert_eq(s.coins(), 149)
	assert_eq(s.lives(), 0)
	assert_ne(((scene.get("popups") as GreyboxPopups).get("refill_message") as Label).text, "", "a message says why")
	assert_eq(_page(scene), "refill")


func test_IR107_scene_wait_closes_the_offer_and_stays_home() -> void:
	var scene: Control = _scene()
	_home_with(scene, {"next_level": 14, "lives": 0})
	_press_play(scene)
	var wait: Button = (scene.get("popups") as GreyboxPopups).get("refill_wait_button") as Button
	assert_not_null(wait)
	if wait == null:
		return
	wait.pressed.emit()
	assert_eq(_page(scene), "")
	assert_true(_home_visible(scene))


func test_IR107_scene_zero_lives_unlimited_running_play_starts_the_level() -> void:
	var scene: Control = _scene()
	var path: String = _path()
	_home_with(scene, {"next_level": 26, "lives": 0, "unlimited_until": int(Time.get_unix_time_from_system()) + 480,
		"seen_beats": [1, 7, 15, 16, 17, 20, 25]}, path)
	_press_play(scene)
	assert_eq(_page(scene), "pre", "Play works: booster choice for level 26")


func test_IR107_scene_zero_lives_level_25_finale_play_starts_it() -> void:
	var scene: Control = _scene()
	_home_with(scene, {"next_level": 25, "lives": 0})
	_press_play(scene)
	assert_eq(_page(scene), "pre")


# ---------------------------------------------------------------- 5. fail -> Home

func test_IR107_scene_failed_level_12_retry_screen_has_home_which_costs_nothing() -> void:
	var scene: Control = _scene()
	var path: String = _path()
	var s: SaveService = _home_with(scene, {"next_level": 12, "lives": 4, "coins": 800, "streak": 3}, path)
	_press_play(scene)
	var session: LevelSession = scene.get("session")
	assert_eq(session.state, LevelSession.PLAYING)
	session.attempt.board.moves = 0
	session.attempt.tracker.moves_ran_out(session.attempt.board)
	session.state = LevelSession.OFFER
	scene.call("_refresh")
	(scene.get("popups") as GreyboxPopups).decline_button.pressed.emit()
	assert_eq(_page(scene), "retry")
	var after_fail: Dictionary = SaveFile.read(path)
	assert_eq(s.lives(), 3)
	var home_btn: Button = (scene.get("popups") as GreyboxPopups).get("retry_home_button") as Button
	assert_not_null(home_btn, "the retry screen has a Home button")
	if home_btn == null:
		return
	assert_true(home_btn.is_visible_in_tree())
	home_btn.pressed.emit()
	assert_true(_home_visible(scene))
	assert_eq(_page(scene), "")
	assert_eq(SaveFile.read(path), after_fail, "Home changes nothing")
	assert_true(_text(scene, "LivesLabel").contains("3"))
	assert_eq(s.attempt_log().size(), 1)
	_press_play(scene)
	assert_eq(int(_open_attempt(path).get("level", 0)), 12, "level 12 is a new attempt")


func test_IR107_scene_retry_screen_at_0_lives_has_home_as_the_way_to_wait() -> void:
	var scene: Control = _scene()
	var s: SaveService = _home_with(scene, {"next_level": 12, "lives": 1})
	_press_play(scene)
	var session: LevelSession = scene.get("session")
	assert_true(session.quit())
	scene.call("_refresh")
	assert_eq(s.lives(), 0)
	assert_true(_home_visible(scene), "a quit lands home even at 0 lives")


# ---------------------------------------------------------------- 6. quit

func test_IR107_scene_quit_applies_the_fail_and_lands_on_home_with_no_retry_screen() -> void:
	var scene: Control = _scene()
	var path: String = _path()
	var s: SaveService = _home_with(scene, {"next_level": 12, "lives": 5, "streak": 3, "coins": 1000}, path)
	_press_play(scene)
	scene.call("_on_pause")
	(scene.get("popups") as GreyboxPopups).quit_button.pressed.emit()
	assert_true(_home_visible(scene))
	assert_eq(_page(scene), "", "no retry screen")
	assert_eq(s.lives(), 4)
	assert_eq(s.streak(), 0)
	assert_eq(s.coins(), 1000)
	var log: Array = s.attempt_log()
	assert_eq(log.size(), 1)
	assert_true(bool(log[0].quit))
	assert_false(bool(log[0].won))
	assert_true(bool(log[0].first_try))
	assert_eq(_open_attempt(path), {})
	assert_true(_text(scene, "LivesLabel").contains("4"))
	assert_false((scene.get("board_view") as Control).is_visible_in_tree())


func test_IR107_scene_quit_on_finale_25_costs_no_life() -> void:
	var scene: Control = _scene()
	var s: SaveService = _home_with(scene, {"next_level": 25, "lives": 2})
	_press_play(scene)
	scene.call("_on_pre_start")
	scene.call("_on_pause")
	(scene.get("popups") as GreyboxPopups).quit_button.pressed.emit()
	assert_true(_home_visible(scene))
	assert_eq(s.lives(), 2)


# ---------------------------------------------------------------- 7. win

func test_IR107_scene_win_popup_has_next_and_home_home_shows_the_win_coins() -> void:
	var scene: Control = _scene()
	var path: String = _path()
	var s: SaveService = _home_with(scene, {"next_level": 12, "lives": 5, "streak": 3, "coins": 1000}, path)
	_press_play(scene)
	var session: LevelSession = scene.get("session")
	s.end_attempt("win", 0)
	session.state = LevelSession.WON
	scene.call("_refresh")
	var popups: GreyboxPopups = scene.get("popups")
	assert_eq(_page(scene), "win")
	assert_true(popups.next_button.is_visible_in_tree(), "Next")
	var home_btn: Button = popups.get("win_home_button") as Button
	assert_not_null(home_btn, "the win screen has a Home button")
	if home_btn == null:
		return
	assert_true(home_btn.is_visible_in_tree())
	home_btn.pressed.emit()
	assert_true(_home_visible(scene))
	assert_eq(_page(scene), "")
	assert_true(_text(scene, "CoinsLabel").contains(str(1000 + GoalTracker.win_coins(0))), _text(scene, "CoinsLabel"))
	assert_eq(s.streak(), 4)
	assert_eq(s.lives(), 5)
	_press_play(scene)
	assert_eq(int(_open_attempt(path).get("level", 0)), 13, "Play starts level 13")


func test_IR107_scene_next_after_a_win_starts_level_13_through_the_play_path() -> void:
	var scene: Control = _scene()
	var path: String = _path()
	var s: SaveService = _home_with(scene, {"next_level": 12, "lives": 5}, path)
	_press_play(scene)
	s.end_attempt("win", 0)
	(scene.get("session") as LevelSession).state = LevelSession.WON
	scene.call("_refresh")
	(scene.get("popups") as GreyboxPopups).next_button.pressed.emit()
	assert_eq(int(_open_attempt(path).get("level", 0)), 13)
	assert_false(_home_visible(scene))


func test_IR107_scene_next_at_0_lives_starts_nothing_and_shows_the_refill_offer() -> void:
	var scene: Control = _scene()
	var path: String = _path()
	var s: SaveService = _home_with(scene, {"next_level": 12, "lives": 5}, path)
	_press_play(scene)
	s.end_attempt("win", 0)
	s.debug_set({"lives": 0})
	(scene.get("session") as LevelSession).state = LevelSession.WON
	scene.call("_refresh")
	(scene.get("popups") as GreyboxPopups).next_button.pressed.emit()
	assert_eq(_open_attempt(path), {})
	assert_eq(_page(scene), "refill")


# ---------------------------------------------------------------- 8. level 25 and 9. level 50

func test_IR107_scene_level_25_win_is_result_screen_then_scene_then_home_with_the_badge() -> void:
	var scene: Control = _scene()
	var path: String = _path()
	var s: SaveService = _home_with(scene, {"next_level": 25, "lives": 3, "seen_beats": [1, 7, 15, 16, 17, 20]}, path)
	_press_play(scene)
	scene.call("_on_pre_start")
	assert_eq((scene.get("session") as LevelSession).state, LevelSession.PLAYING)
	s.end_attempt("win", 0)
	(scene.get("session") as LevelSession).state = LevelSession.WON
	scene.call("_on_queue_finished")
	# IR-320/IR-321 (29 Dec 2026): the finale's end opens NO scene; the pop-up is visible; the scene opens only after Next level.
	assert_null(scene.get("_story"), "the end of the finale opens no scene")
	assert_eq(_page(scene), "win", "the Level won! pop-up is visible")
	(scene.get("popups") as GreyboxPopups).next_button.pressed.emit()
	assert_not_null(scene.get("_story"), "the level 25 scene opens after Next level")
	assert_eq(int((scene.get("_story") as StoryPlayer).level()), 25)
	(scene.get("popups") as GreyboxPopups).next_button.pressed.emit()
	assert_not_null(scene.get("_story"), "Next level is ignored while the scene is open")
	assert_eq(_open_attempt(path), {}, "no next level started")
	scene.call("_on_story_skip")   # IR-236: an unseen key scene has no Skip
	assert_not_null(scene.get("_story"), "skip does nothing on an unseen key scene")
	var taps: int = 0
	while scene.get("_story") != null and taps < 60:
		scene.call("_on_story_tap")
		taps += 1
	assert_true(s.seen_story_beats().has(25), "marked seen when the scene ends")
	# IR-321 (29 Dec 2026): after the scene comes the booster choice of level 26, not the pop-up again
	assert_eq(_page(scene), "pre", "after the scene the booster choice of level 26 shows")
	assert_false(_home_visible(scene))
	scene.call("show_home")
	assert_true(_home_visible(scene))
	assert_true((_node(scene, "UnlimitedBadge") as Control).is_visible_in_tree(), "the reward shows as a badge")
	assert_eq(_page(scene), "", "not as a pop-up")


func test_IR107_scene_level_50_won_play_does_nothing() -> void:
	var scene: Control = _scene()
	var path: String = _path()
	var s: SaveService = _home_with(scene, {"next_level": 50}, path)
	assert_true(bool(s.start_attempt(50).ok))
	s.end_attempt("win", 0)
	scene.call("show_home")
	var before: Dictionary = SaveFile.read(path)
	_press_play(scene)
	assert_true(_home_visible(scene))
	assert_eq(_page(scene), "")
	assert_null(scene.get("_story"))
	assert_eq((scene.get("session") as LevelSession).attempt, null)
	assert_eq(_open_attempt(path), {})
	assert_eq(SaveFile.read(path), before)




# ---------------------------------------------------------------- 10. board build failure

func test_IR107_scene_board_build_failure_returns_home_with_the_message_and_changes_nothing() -> void:
	var scene: Control = _scene()
	var path: String = _path()
	var s: SaveService = _home_with(scene, {"next_level": 12, "lives": 5, "streak": 3, "coins": 1000}, path)
	var before: Dictionary = SaveFile.read(path)
	scene.call("play_next", BAD)
	assert_true(_home_visible(scene), "back on the home screen")
	assert_eq(_text(scene, "MessageLabel"), "This level couldn't be loaded")
	assert_eq(_page(scene), "")
	assert_eq(SaveFile.read(path), before, "lives, coins, streak, log and beats as before the press")
	assert_eq(s.attempt_log().size(), 0)
	assert_eq(_open_attempt(path), {})


# ---------------------------------------------------------------- progress and areas

func _won_values(n: int) -> Dictionary:
	var f: int = 0
	for l in [26, 30, 33, 35, 38, 40, 45, 50]:
		if int(l) <= n:
			f += 1
	var v: Dictionary = {"next_level": n + 1, "fragments_rat": f}
	if n >= 50:
		v["restored"] = ["rat"]
	return v


func _area_node(scene: Control, k: int) -> Control:
	var row: Node = _node(scene, "AreasRow")
	if row == null:
		return null
	var a: Node = row.get_node_or_null("Area%d" % k)
	if a == null:
		fail_test("AreasRow has no Area%d" % k)
	return a as Control


func test_IR107_scene_progress_labels_new_save() -> void:
	pending("IR-306 (28 Dec 2026): the landing page no longer shows levels won, fragments, guardians or area tiles; see tests/screens/test_landing_ir306.gd")
	return
	var scene: Control = _scene()
	_home_with(scene, {})
	assert_eq(_text(scene, "LevelsLabel"), "0 / 50")
	assert_eq(_text(scene, "FragmentsLabel"), "0 / 8")
	var row: Node = _node(scene, "AreasRow")
	if row == null:
		return
	assert_eq(row.get_child_count(), 5)
	var a1: Control = _area_node(scene, 1)
	assert_eq((a1.find_child("ProgressLabel", true, false) as Label).text, "0 / 10")
	assert_true((a1.find_child("NameLabel", true, false) as Label).text.contains("1"))
	for k in range(2, 6):
		var a: Control = _area_node(scene, k)
		assert_eq((a.find_child("ProgressLabel", true, false) as Label).text, "", "area %d not visited: no count" % k)


func test_IR107_scene_progress_labels_24_won() -> void:
	pending("IR-306 (28 Dec 2026): the landing page no longer shows levels won, fragments, guardians or area tiles; see tests/screens/test_landing_ir306.gd")
	return
	var scene: Control = _scene()
	_home_with(scene, _won_values(24))
	assert_eq(_text(scene, "LevelsLabel"), "24 / 50")
	assert_eq(_text(scene, "FragmentsLabel"), "0 / 8")
	var want: Array = ["10 / 10", "10 / 10", "4 / 10", "", ""]
	for k in range(1, 6):
		assert_eq((_area_node(scene, k).find_child("ProgressLabel", true, false) as Label).text, want[k - 1], "area %d" % k)


func test_IR107_scene_progress_labels_after_level_50() -> void:
	pending("IR-306 (28 Dec 2026): the landing page no longer shows levels won, fragments, guardians or area tiles; see tests/screens/test_landing_ir306.gd")
	return
	var scene: Control = _scene()
	_home_with(scene, _won_values(50))
	assert_eq(_text(scene, "LevelsLabel"), "50 / 50")
	assert_eq(_text(scene, "FragmentsLabel"), "8 / 8")
	assert_true(_text(scene, "GuardiansLabel").contains("Rat"), "the Rat is named")
	for k in range(1, 6):
		assert_eq((_area_node(scene, k).find_child("ProgressLabel", true, false) as Label).text, "10 / 10")


func test_IR107_scene_opening_and_leaving_home_changes_nothing_in_the_save() -> void:
	var scene: Control = _scene()
	var path: String = _path()
	var v: Dictionary = _won_values(26)
	v["lives"] = 3
	v["coins"] = 777
	_home_with(scene, v, path)
	var before: Dictionary = SaveFile.read(path)
	for i in 3:
		scene.call("show_home")
	assert_eq(SaveFile.read(path), before)
