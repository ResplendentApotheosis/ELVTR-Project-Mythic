# GUT tests for IR-235 (the key first-time scenes are exactly beats 7, 17, 25, 30, flagged "key_first_view": true),
# IR-236 (no Skip on an unseen key scene, tap still advances) and IR-237 (seen is stored per beat id; key beats are
# marked when they end). Placeholder API: tests/API_CONTRACT.md section 54 (StoryPlayer.is_key_first_view, skip_available,
# StoryPlayer.check_data). Throwaway saves only.
extends GutTest

const KEY_BEATS: Array[int] = [7, 17, 25, 30]
const FOLDER: String = "res://data/story/"

class FakeClock:
	extends RefCounted
	var now: int = 1700000000

	func read() -> int:
		return now


var _clock: FakeClock
var _file: String = ""
var _save: SaveService


func before_each() -> void:
	_clock = FakeClock.new()
	_file = "user://zf_keyscene_%d.json" % Time.get_ticks_usec()
	_save = SaveService.new(_file, Callable(_clock, "read"))


func after_each() -> void:
	for f in [_file, _file + ".tmp", _file + ".bak"]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(f))


func _data(level: int) -> Dictionary:
	var path: String = FOLDER + "beat_%03d.json" % level
	assert_true(FileAccess.file_exists(path), path + " exists")
	var v: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return v if v is Dictionary else {}


func _player(level: int) -> Variant:
	return StoryPlayer.new(level, _save)


func _tap_all(p: Variant) -> int:
	var n: int = 0
	while p.is_open() and n < 60:
		p.tap()
		n += 1
	return n


# ---------------------------------------------------------------- IR-235

func test_IR235_1_key_flag_is_a_boolean_and_the_true_set_is_exactly_7_17_25_30() -> void:
	var dir: DirAccess = DirAccess.open("res://data/story")
	assert_not_null(dir)
	if dir == null:
		return
	var trues: Array[int] = []
	for name in dir.get_files():
		if not name.begins_with("beat_") or not name.ends_with(".json"):
			continue
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(FOLDER + name))
		assert_true(d is Dictionary, name + " parses")
		if not d is Dictionary:
			continue
		if (d as Dictionary).has("key_first_view"):
			assert_true(typeof((d as Dictionary)["key_first_view"]) == TYPE_BOOL, name + ": key_first_view is a boolean")
			if (d as Dictionary)["key_first_view"] == true:
				trues.append(int(name.substr(5, 3)))
	trues.sort()
	assert_eq(trues, KEY_BEATS, "key beats are exactly 7, 17, 25, 30")


func test_IR235_2_beat_25_is_key_beat_35_is_not() -> void:
	assert_true(_data(25).get("key_first_view", false) == true)
	assert_false(_data(35).get("key_first_view", false) == true)


func test_IR235_3_a_non_boolean_flag_fails_the_build_time_story_check() -> void:
	var bad: Dictionary = _data(25).duplicate(true)
	bad["key_first_view"] = "yes"
	var errors: Array = (load("res://src/story/story_player.gd") as GDScript).call("check_data", bad)
	assert_gt(errors.size(), 0, "the check reports the bad flag")
	var named: bool = false
	for e in errors:
		if String(e).contains("IR-235"):
			named = true
	assert_true(named, "the error names IR-235")
	var good: Dictionary = _data(25).duplicate(true)
	var ok_errors: Array = (load("res://src/story/story_player.gd") as GDScript).call("check_data", good)
	for e in ok_errors:
		assert_false(String(e).contains("IR-235"), "the real beat 25 has no IR-235 error")


func test_IR235_4_story_player_knows_which_beats_are_key() -> void:
	assert_true(_player(25).call("is_key_first_view"))
	assert_false(_player(20).call("is_key_first_view"))
	for lv in KEY_BEATS:
		assert_true(_player(lv).call("is_key_first_view"), "beat %d" % lv)
	for lv in [1, 15, 16, 20, 35, 40, 45, 50]:
		assert_false(_player(lv).call("is_key_first_view"), "beat %d is not key" % lv)


func test_IR235_5_level_1_comic_is_not_key_and_has_skip_on_first_viewing() -> void:
	assert_false(_data(1).get("key_first_view", false) == true)
	var p: Variant = _player(1)
	assert_true(p.call("skip_available"))
	p.skip()
	assert_false(p.is_open())


# ---------------------------------------------------------------- IR-236

func test_IR236_1_unseen_key_scene_has_no_skip_skip_does_nothing_tap_advances() -> void:
	var p: Variant = _player(25)
	assert_false(p.call("skip_available"), "Skip not visible")
	p.skip()
	assert_true(p.is_open(), "still open")
	assert_eq(p.current_index(), 0, "same page")
	assert_false(is_seen(25), "nothing marked")
	p.tap()
	assert_eq(p.current_index(), 1, "tap moves to page 2")


func test_IR236_2_tapping_through_every_page_closes_it_and_marks_it_seen() -> void:
	var p: Variant = _player(25)
	var n: int = p.panel_count()
	for i in range(n - 1):
		p.tap()
		assert_true(p.is_open(), "open after tap %d" % (i + 1))
	assert_true(p.is_open(), "still open on the last page")
	assert_false(is_seen(25), "not seen before the last tap")
	p.tap()
	assert_false(p.is_open())
	assert_true(is_seen(25))


func test_IR236_3_seen_key_scene_shows_skip_and_skip_closes_it() -> void:
	_save.mark_story_beat_seen(25)
	var p: Variant = _player(25)
	assert_true(p.call("skip_available"))
	p.skip()
	assert_false(p.is_open())


func test_IR236_4_non_key_level_20_has_skip_on_the_first_viewing() -> void:
	var p: Variant = _player(20)
	assert_true(p.call("skip_available"))
	p.skip()
	assert_false(p.is_open())
	assert_true(is_seen(20))


func test_IR236_5_key_scene_7_no_skip_level_15_skip() -> void:
	assert_false(_player(7).call("skip_available"))
	assert_true(_player(15).call("skip_available"))
	for lv in [17, 30]:
		assert_false(_player(lv).call("skip_available"), "beat %d unseen" % lv)


# ---------------------------------------------------------------- IR-237

func is_seen(level: int) -> bool:
	return (_save.seen_story_beats() as Array).has(level)


func test_IR237_1_key_beat_is_marked_only_when_it_ends_and_survives_a_reload() -> void:
	var p: Variant = _player(25)
	assert_false(is_seen(25), "not seen while it is open")
	p.tap()
	assert_false(is_seen(25))
	_tap_all(p)
	assert_true(is_seen(25))
	var again: SaveService = SaveService.new(_file, Callable(_clock, "read"))
	assert_true((again.seen_story_beats() as Array).has(25), "still there after reopening")


func test_IR237_1_every_key_beat_ends_marked_not_before() -> void:
	for lv in KEY_BEATS:
		var p: Variant = _player(lv)
		assert_false(is_seen(lv), "beat %d unseen while open" % lv)
		_tap_all(p)
		assert_true(is_seen(lv), "beat %d seen at the end" % lv)


func test_IR237_3_hand_set_seen_list_loads_unchanged() -> void:
	_save.debug_set({"seen_beats": [1, 7]})
	var again: SaveService = SaveService.new(_file, Callable(_clock, "read"))
	assert_eq(again.seen_story_beats(), [1, 7])
	assert_false(again.should_play_story_beat(7))
	assert_true(again.should_play_story_beat(15))
