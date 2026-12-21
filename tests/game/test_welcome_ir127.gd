# GUT tests for IR-127 (welcome page): the level 1 comic plays at launch before the home page; the home page then shows a hand on Play and
# Kancil's first-visit line; later visits "welcome back"; Peafowl at 0 lives. Pure logic, no scene.
# NEW API (tests/API_CONTRACT.md section 39.7), HomeScreen (src/game/home_screen.gd), static, lines read from data/tutorial/prompts.json:
#   launch_plan(save: SaveService) -> Dictionary    {"comic": bool, "beat": 1}. comic is true when beat 1 is not in the seen list; it marks beat 1
#                                                   seen at once (the comic starts); a second call (the next launch) gives comic false.
#   welcome(save: SaveService, prompts_path: String = "", mark: bool = true) -> Dictionary
#       {"kind": "first_visit"|"welcome_back"|"no_lives", "speaker": String, "text": String, "hand_on_play": bool,
#        "next_level": int, "next_level_text": String (holds the number)}. Priority no_lives > first_visit > welcome_back.
#       With mark true, kind first_visit adds "home.first_visit" to tutorial_seen at once (the moment it shows); no_lives and welcome_back mark nothing.
# Check: run the GUT suite on res://tests/game.
extends GutTest

const TA := preload("res://tests/helpers/tutorial_api.gd")
const HOME: String = "res://src/game/home_screen.gd"


class FakeClock:
	extends RefCounted
	var now: int = 1700000000

	func read() -> int:
		return now


var _clock: FakeClock
var _file: String = ""
var _scratch: Array[String] = []


func before_each() -> void:
	_clock = FakeClock.new()
	_file = "user://zf_welcome_%d.json" % Time.get_ticks_usec()


func after_each() -> void:
	for f in [_file, _file + ".tmp", _file + ".bak"]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	for p in _scratch:
		TA.remove(p)
	_scratch = []


func _save(values: Dictionary = {}) -> SaveService:
	var s: SaveService = SaveService.new(_file, Callable(_clock, "read"))
	if not values.is_empty():
		s.debug_set(values)
	return s


func _hs() -> Script:
	if not ResourceLoader.exists(HOME):
		fail_test("HomeScreen missing")
		return null
	return load(HOME) as Script


func _call(fn: String, args: Array) -> Variant:
	var s: Script = _hs()
	if s == null:
		return null
	var has: bool = false
	for m in s.get_script_method_list():
		if String(m.name) == fn:
			has = true
	if not has:
		fail_test("missing API: HomeScreen.%s() (API_CONTRACT.md section 39.7)" % fn)
		return null
	return s.callv(fn, args)


func _welcome(s: SaveService, mark: bool = true) -> Dictionary:
	var r: Variant = _call("welcome", [s, "", mark])
	return r if r is Dictionary else {}


func _plan(s: SaveService) -> Dictionary:
	var r: Variant = _call("launch_plan", [s])
	return r if r is Dictionary else {}


func test_IR127_first_launch_plays_the_comic_first_then_the_first_visit_page_with_the_hand() -> void:
	var s: SaveService = _save()
	var plan: Dictionary = _plan(s)
	assert_true(bool(plan.get("comic", false)), "the comic plays before any home page")
	assert_eq(int(plan.get("beat", 0)), 1)
	assert_true(s.seen_story_beats().has(1), "beat 1 is marked seen when it starts")
	var w: Dictionary = _welcome(s)
	assert_eq(String(w.get("kind", "")), "first_visit")
	assert_eq(String(w.get("speaker", "")), "Kancil")
	assert_eq(String(w.get("text", "")), "Tap Play and let's save the forest!")
	assert_true(bool(w.get("hand_on_play", false)), "a hand points at Play")
	assert_true(s.is_tutorial_seen("home.first_visit") if s.has_method("is_tutorial_seen") else false, "marked the moment it shows")
	assert_eq(int(w.get("next_level", 0)), 1)
	assert_true(String(w.get("next_level_text", "")).contains("1"), "the small line under the title names the next level")


func test_IR127_play_after_the_comic_opens_the_level_1_board_at_once() -> void:
	var s: SaveService = _save()
	_plan(s)
	_welcome(s)
	var hs: Variant = _hs()
	if hs == null:
		return
	var t: Dictionary = hs.call("play_target", s)
	assert_eq(int(t.level), 1)
	assert_eq(String(t.flow), "board")
	var session: LevelSession = LevelSession.new(LevelLoader.level_path(1), s)
	assert_eq(session.story_beat_due("before_board"), 0, "no comic again")


func test_IR127_next_launch_goes_straight_home_with_welcome_back_and_no_hand() -> void:
	var s: SaveService = _save()
	_plan(s)
	_welcome(s)
	var s2: SaveService = _save()
	assert_false(bool(_plan(s2).get("comic", true)), "no comic on the next launch")
	var w: Dictionary = _welcome(s2)
	assert_eq(String(w.get("kind", "")), "welcome_back")
	assert_eq(String(w.get("speaker", "")), "Kancil")
	assert_eq(String(w.get("text", "")), "Welcome back! The forest is waiting.")
	assert_false(bool(w.get("hand_on_play", true)))


func test_IR127_zero_lives_shows_peafowl_instead_and_five_lives_goes_back_to_welcome_back() -> void:
	var s: SaveService = _save({"next_level": 14, "lives": 0, "seen_beats": [1], "tutorial_seen": ["home.first_visit"]})
	var w: Dictionary = _welcome(s)
	assert_eq(String(w.get("kind", "")), "no_lives")
	assert_eq(String(w.get("speaker", "")), "Peafowl")
	assert_eq(String(w.get("text", "")), "We need a rest. A life comes back every 20 minutes.")
	assert_false(bool(w.get("hand_on_play", true)), "no hand at 0 lives")
	s.debug_set({"lives": 5})
	assert_eq(String(_welcome(s).get("kind", "")), "welcome_back")


func test_IR127_no_lives_wins_over_first_visit_and_does_not_use_up_the_first_visit_mark() -> void:
	var s: SaveService = _save({"next_level": 1, "lives": 0, "seen_beats": [1]})
	assert_eq(String(_welcome(s).get("kind", "")), "no_lives")
	assert_false(s.is_tutorial_seen("home.first_visit") if s.has_method("is_tutorial_seen") else true, "first_visit was not shown")
	s.debug_set({"lives": 5})
	assert_eq(String(_welcome(s).get("kind", "")), "first_visit", "it still shows later")


func test_IR127_running_unlimited_lives_at_zero_lives_is_not_out_of_lives() -> void:
	var s: SaveService = _save({"next_level": 14, "lives": 0, "seen_beats": [1], "tutorial_seen": ["home.first_visit"],
		"unlimited_until": 1700000000 + 3600})
	assert_eq(String(_welcome(s).get("kind", "")), "welcome_back")


func test_IR127_after_a_win_the_home_page_says_welcome_back() -> void:
	var s: SaveService = _save({"next_level": 2, "seen_beats": [1], "tutorial_seen": ["home.first_visit"]})
	assert_eq(String(_welcome(s).get("kind", "")), "welcome_back")


func test_IR127_killed_during_the_comic_the_next_launch_opens_home_with_the_first_visit_line() -> void:
	var s: SaveService = _save()
	assert_true(bool(_plan(s).get("comic", false)))
	var after_kill: SaveService = _save()   # the app was killed: nothing else was written
	assert_false(bool(_plan(after_kill).get("comic", true)), "beat 1 was marked seen when the comic started")
	assert_eq(String(_welcome(after_kill).get("kind", "")), "first_visit")


func test_IR127_old_save_with_beat_1_seen_shows_the_first_visit_line_once() -> void:
	var s: SaveService = _save({"next_level": 1, "seen_beats": [1]})
	assert_eq(String(_welcome(s).get("kind", "")), "first_visit")
	assert_eq(String(_welcome(s).get("kind", "")), "welcome_back", "only once")


func test_IR127_peeking_with_mark_false_marks_nothing() -> void:
	var s: SaveService = _save({"next_level": 1, "seen_beats": [1]})
	assert_eq(String(_welcome(s, false).get("kind", "")), "first_visit")
	assert_eq(String(_welcome(s, false).get("kind", "")), "first_visit", "still not seen")


func test_IR127_the_comic_and_the_home_line_change_no_lives_coins_streak_or_log() -> void:
	var s: SaveService = _save()
	var lives: int = s.lives()
	var coins: int = s.coins()
	var streak: int = s.streak()
	var log_size: int = (s.attempt_log() as Array).size()
	_plan(s)
	_welcome(s)
	assert_eq(s.lives(), lives)
	assert_eq(s.coins(), coins)
	assert_eq(s.streak(), streak)
	assert_eq((s.attempt_log() as Array).size(), log_size)


func test_IR127_the_lines_come_from_the_prompts_file() -> void:
	var d: Dictionary = TA.valid_data()
	d.home.welcome_back.text = "Edited welcome."
	var path: String = TA.write(d, "home")
	_scratch.append(path)
	var s: SaveService = _save({"next_level": 14, "seen_beats": [1], "tutorial_seen": ["home.first_visit"]})
	var r: Variant = _call("welcome", [s, path, true])
	assert_eq(String((r as Dictionary).get("text", "")) if r is Dictionary else "", "Edited welcome.")
