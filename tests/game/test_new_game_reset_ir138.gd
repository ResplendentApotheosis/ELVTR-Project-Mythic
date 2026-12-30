# Updated 30 Dec 2026 (IR-340..343): HomeScreen.request_reset is now HomeScreen.start_over(save, confirmed, level_playing) -> {ok, reason: "not_confirmed"|"level_playing"};
# the reset is SaveService.reset_progress(). The release-build "refused" test stays withdrawn (the reset works in every build).
# GUT tests for IR-138 (pure logic): the debug-build "New game (reset)" tool. A confirm tap is needed; on confirm the save is a new
# player's INCLUDING tutorial_seen = [] and beats seen = []; in a release build the call is refused and the save is untouched.
# NEW API (tests/API_CONTRACT.md section 41.4), HomeScreen (src/game/home_screen.gd), static:
#   reset_button_visible(is_debug: bool) -> bool                                 true only in a debug build
#   request_reset(save: SaveService, confirmed: bool, is_debug: bool = DebugGate.enabled()) -> Dictionary
#       {"ok": bool, "reason": ""|"not_confirmed"|"refused"}. Not confirmed -> nothing changes. Release (is_debug false) -> refused,
#       nothing changes. Confirmed in debug -> save.debug_reset() (the save becomes a new player's, written to disk).
# After a confirmed reset the first-launch sequence of IR-127 runs again: launch_plan(save).comic is true, then welcome kind first_visit.
# Check: run the GUT suite on res://tests/game.
extends GutTest

const TA := preload("res://tests/helpers/tutorial_api.gd")
const NOW: int = 1700000000

var _file: String = ""


func _now() -> int:
	return NOW


func before_each() -> void:
	_file = "user://zf_ir138_%d.json" % Time.get_ticks_usec()


func after_each() -> void:
	for f in [_file, _file + ".tmp", _file + ".bak"]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(f))


func _twelve_ids() -> Array:
	var ids: Array = []
	for lv in TA.MOMENTS:
		for m in TA.MOMENTS[lv]:
			if ids.size() < 12:
				ids.append("%s.%s" % [lv, m])
	return ids


## Levels 1 to 30 won, 12 tutorial ids seen, beats 1, 4 and 15 seen, some coins spent.
func _progressed() -> SaveService:
	var s: SaveService = SaveService.new(_file, Callable(self, "_now"))
	s.debug_set({"next_level": 31, "coins": 1234, "lives": 2, "streak": 3, "fragments_rat": 3, "restored": ["rat"],
		"seen_beats": [1, 7, 15], "tutorial_seen": _twelve_ids() + ["home.first_visit"]})
	return s


func _hs() -> Script:
	return load("res://src/game/home_screen.gd") as Script


func _call(fn: String, args: Array) -> Variant:
	var s: Script = _hs()
	for m in s.get_script_method_list():
		if String(m.name) == fn:
			return s.callv(fn, args)
	fail_test("missing API: HomeScreen.%s() (API_CONTRACT.md section 41.4)" % fn)
	return null


func test_IR138_button_shows_in_debug_builds_only() -> void:
	pending("IR-138 / IR-309 (28 Dec 2026): the debug-only home button is retired; New game lives in Settings behind a confirm step for every build; see tests/screens/test_new_game_ir309.gd")
	return
	assert_true(bool(_call("reset_button_visible", [true])))
	assert_false(bool(_call("reset_button_visible", [false])))


func test_IR138_not_confirmed_changes_nothing() -> void:
	var s: SaveService = _progressed()
	var before: Dictionary = SaveFile.read(_file)
	var r: Variant = _call("start_over", [s, false, false])
	assert_eq(String((r as Dictionary).get("reason", "")) if r is Dictionary else "", "not_confirmed")
	assert_false(bool((r as Dictionary).get("ok", true)) if r is Dictionary else true)
	assert_eq(SaveFile.read(_file), before, "the saved file is identical")
	assert_eq(s.next_level(), 31)
	assert_eq(s.tutorial_seen_ids().size(), 13)


func test_IR138_confirmed_in_debug_makes_the_save_a_new_players_with_empty_marks() -> void:
	var s: SaveService = _progressed()
	assert_eq(s.tutorial_seen_ids().size(), 13, "12 ids plus home.first_visit before")
	var r: Variant = _call("start_over", [s, true, false])
	assert_true(bool((r as Dictionary).get("ok", false)) if r is Dictionary else false)
	assert_eq(s.lives(), 5)
	assert_eq(s.coins(), 500)
	assert_eq(s.next_level(), 1)
	assert_eq(s.fragments("rat"), 0)
	assert_eq(s.restored(), [])
	assert_eq(s.streak(), 0)
	assert_eq(s.attempt_log(), [])
	assert_eq(s.tutorial_seen_ids(), [], "tutorial_seen = [] (IR-125)")
	assert_eq(s.seen_story_beats(), [], "beats seen = [] (IR-87)")
	assert_false(s.is_tutorial_seen("home.first_visit"))
	var again: SaveService = SaveService.new(_file, Callable(self, "_now"))
	assert_eq(again.tutorial_seen_ids(), [], "written to disk")
	assert_eq(again.seen_story_beats(), [])
	var fresh_path: String = _file + "_fresh.json"
	SaveService.new(fresh_path, Callable(self, "_now"))
	assert_eq(SaveFile.read(_file), SaveFile.read(fresh_path), "equals a brand-new save")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(fresh_path))


func test_IR138_release_build_refuses_and_leaves_the_save_identical() -> void:
	pending("IR-138 / IR-309 (28 Dec 2026): the debug-only home button is retired; New game lives in Settings behind a confirm step for every build; see tests/screens/test_new_game_ir309.gd")
	return
	var s: SaveService = _progressed()
	var before: Dictionary = SaveFile.read(_file)
	var r: Variant = _call("request_reset", [s, true, false])
	assert_false(bool((r as Dictionary).get("ok", true)) if r is Dictionary else true)
	assert_eq(String((r as Dictionary).get("reason", "")) if r is Dictionary else "", "refused")
	assert_eq(SaveFile.read(_file), before, "identical before and after")
	assert_eq(s.next_level(), 31)
	assert_eq(s.tutorial_seen_ids().size(), 13)


func test_IR138_after_the_reset_the_first_launch_sequence_runs_again() -> void:
	var s: SaveService = _progressed()
	_call("start_over", [s, true, false])
	var plan: Variant = _call("launch_plan", [s])
	assert_true(bool((plan as Dictionary).get("comic", false)), "the level 1 comic plays first")
	var w: Variant = _call("welcome", [s, "", true])
	assert_eq(String((w as Dictionary).get("kind", "")), "first_visit")
	assert_eq(String((w as Dictionary).get("text", "")), "Tap Play and let's save the forest!")
	assert_true(bool((w as Dictionary).get("hand_on_play", false)), "the hand is on Play")
	var t: Variant = _call("play_target", [s])
	assert_eq(int((t as Dictionary).get("level", 0)), 1)
	assert_eq(String((t as Dictionary).get("flow", "")), "board")
