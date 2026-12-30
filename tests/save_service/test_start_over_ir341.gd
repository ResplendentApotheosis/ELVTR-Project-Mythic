# GUT tests for IR-341 (30 Dec 2026): "Yes, start over" sets every progress field to a brand-new player's, keeps the player's settings, in one save write.
# Expected values come from SaveFile.new_save() (the fresh-install defaults), never from a copy of the numbers here.
# Names (tests/API_CONTRACT_b.md R): SaveService.reset_progress(), SaveFile.set_test_defaults(d), SaveFile.writes_done(), HomeScreen.start_over(save, confirmed, level_playing).
# Throwaway saves only (user://zf_startover_*). Check: run with -gselect=test_start_over_ir341.
extends GutTest

const Api: Script = preload("res://tests/helpers/start_over_api.gd")

var _paths: Array[String] = []
var _real_before: Dictionary = {}


func before_all() -> void:
	_real_before = Api.real_snapshot()


func after_all() -> void:
	assert_eq(Api.real_snapshot(), _real_before, "IR-343: the real save has the same existence, size and modified time")
	assert_eq(Api.leftovers("zf_startover_"), [], "IR-343: no throwaway save is left behind")


func before_each() -> void:
	Api.guard_on(true)


func after_each() -> void:
	Api.guard_check(self)
	Api.guard_on(false)
	if Api.has_static(Api.SAVE_FILE, "set_test_defaults"):
		(load(Api.SAVE_FILE) as Script).call("set_test_defaults", {})   # always put the real defaults back
	for p in _paths:
		for f in [p, p + ".tmp", p + ".bak"]:
			if FileAccess.file_exists(f):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	_paths = []


func _path() -> String:
	var p: String = "user://zf_startover_%d_%d.json" % [Time.get_ticks_usec(), _paths.size()]
	_paths.append(p)
	return p


func _service(path: String) -> SaveService:
	return SaveService.new(path, func() -> int: return 1700000000)


## A save far from a new player's: level 30, coins, lives, hero boosters, beats, tutorial marks, fragments, streak, chest, pre-level items, switches changed.
func _progressed(path: String) -> SaveService:
	var s: SaveService = _service(path)
	var seen: Array = TutorialPrompts.valid_ids().slice(0, 12)
	s.debug_set({
		"next_level": 30, "coins": 900, "lives": 2, "streak": 3, "chest_waiting": true, "fragments_rat": 4,
		"hero_unlocked": ["hoof_tap", "tail_slam"], "booster_uses": {"hoof_tap": 2}, "pre_unlocked": true,
		"pre_owned": {"rocket": 2, "crane": 1}, "tutorial_seen": seen, "seen_beats": [1, 7, 15, 16, 17, 20, 25],
	})
	s.set_setting("music", false)
	s.set_setting("pangolin_bubble", false)
	return s


func _expected(settings: Dictionary) -> Dictionary:
	var d: Dictionary = SaveFile.new_save()
	d["settings"] = settings.duplicate()
	return d


func _reset(s: SaveService) -> void:
	Api.icall(self, s, "reset_progress")


func test_IR341_1_every_progress_field_equals_the_fresh_install_defaults_and_settings_stay() -> void:
	var path: String = _path()
	var s: SaveService = _progressed(path)
	var settings: Dictionary = (SaveFile.read(path).settings as Dictionary).duplicate()
	assert_ne(SaveFile.read(path), _expected(settings), "sanity: the save is not a new player's before the reset")
	_reset(s)
	assert_eq(SaveFile.read(path), _expected(settings), "every field is the new-player default; the settings (music off, bubble off) are kept")
	assert_false(bool(s.setting("music")), "music switch kept")
	assert_false(bool(s.setting("pangolin_bubble")), "any other player setting kept (OQ-385 b)")
	assert_eq([s.next_level(), s.coins(), s.lives(), s.streak(), s.fragments("rat")], [1, MetaRules.START_COINS, MetaRules.MAX_LIVES, 0, 0])


func test_IR341_2_the_file_on_disk_reloads_to_the_same_values_after_one_write() -> void:
	var path: String = _path()
	var s: SaveService = _progressed(path)
	var settings: Dictionary = (SaveFile.read(path).settings as Dictionary).duplicate()
	var before: Variant = Api.scall(self, Api.SAVE_FILE, "writes_done")
	_reset(s)
	var after: Variant = Api.scall(self, Api.SAVE_FILE, "writes_done")
	if before != null and after != null:
		assert_eq(int(after) - int(before), 1, "the reset is ONE save write (no half-reset state on disk)")
	var again: SaveService = _service(path)
	assert_eq(SaveFile.read(path), _expected(settings))
	assert_eq([again.next_level(), again.coins(), again.lives(), again.seen_story_beats(), again.tutorial_seen_ids(), again.restored()], [1, 500, 5, [], [], []])
	assert_true(again.should_play_story_beat(1), "the level 1 opening story is due again (IR-138)")
	assert_false(FileAccess.file_exists(path + ".tmp"), "no temp file left")


func test_IR341_4_changing_the_fresh_install_defaults_changes_the_reset_so_it_holds_no_copy() -> void:
	var path: String = _path()
	var s: SaveService = _progressed(path)
	Api.scall(self, Api.SAVE_FILE, "set_test_defaults", [{"coins": 777, "lives": 4, "streak": 2}])
	assert_eq(int(SaveFile.new_save().coins), 777, "the seam changes what a fresh install gets")
	_reset(s)
	var disk: Dictionary = SaveFile.read(path)
	assert_eq([int(disk.coins), int(disk.lives), int(disk.streak)], [777, 4, 2], "the reset followed the changed defaults")
	assert_eq(s.coins(), 777, "and so does the live service")


func test_IR341_5_reset_twice_gives_the_same_save() -> void:
	var path: String = _path()
	var s: SaveService = _progressed(path)
	_reset(s)
	var first: Dictionary = SaveFile.read(path)
	_reset(s)
	assert_eq(SaveFile.read(path), first)


func test_IR341_reset_drops_an_open_attempt_and_the_start_works_again() -> void:
	var path: String = _path()
	var s: SaveService = _service(path)
	assert_true(bool(s.start_attempt(1).ok))
	_reset(s)
	assert_true(bool(s.start_attempt(1).ok), "no attempt is left open")
	assert_eq(s.attempt_log(), [], "the dropped attempt is not logged as a quit")


func test_IR341_reset_writes_only_this_services_path() -> void:
	var mine: String = _path()
	var other: String = _path()
	var a: SaveService = _progressed(mine)
	var b: SaveService = _progressed(other)
	var other_text: String = FileAccess.get_file_as_string(other)
	_reset(a)
	assert_eq(FileAccess.get_file_as_string(other), other_text, "IR-343 case 3: another save file is byte-identical")
	assert_eq(b.next_level(), 30)


# ---------------------------------------------------------------- the guard function (IR-342 case 3, IR-340 case 1)

func test_IR342_3_start_over_is_refused_during_a_level_and_without_a_confirm() -> void:
	var path: String = _path()
	var s: SaveService = _progressed(path)
	var text: String = FileAccess.get_file_as_string(path)
	var no: Variant = Api.scall(self, Api.HOME_SCREEN, "start_over", [s, false, false])
	assert_false(bool((no as Dictionary).get("ok", true)) if no is Dictionary else false, "not confirmed: refused")
	var playing: Variant = Api.scall(self, Api.HOME_SCREEN, "start_over", [s, true, true])
	assert_false(bool((playing as Dictionary).get("ok", true)) if playing is Dictionary else false, "level in play: refused")
	assert_eq(FileAccess.get_file_as_string(path), text, "the save is byte-identical after both refusals")
	var yes: Variant = Api.scall(self, Api.HOME_SCREEN, "start_over", [s, true, false])
	assert_true(bool((yes as Dictionary).get("ok", false)) if yes is Dictionary else false, "confirmed from Settings with no level in play: done")
	assert_eq(s.next_level(), 1)
	assert_false(bool(s.setting("music")), "settings kept through the whole path")


func test_IR342_5_the_reset_function_has_exactly_one_caller() -> void:
	var calls: Array[String] = []
	var starts: Array[String] = []
	var emits: Array[String] = []
	for root in ["res://src", "res://scenes", "res://tools"]:
		_scan(root, calls, starts, emits)
	assert_eq(calls, ["res://src/game/home_screen.gd"], "SaveService.reset_progress( is called only from HomeScreen.start_over")
	assert_eq(starts.size(), 1, "HomeScreen.start_over( is called from one place: %s" % [starts])
	assert_eq(emits.size(), 1, "SettingsView emits start_over_confirmed from one place only (the Yes button): %s" % [emits])
	if not emits.is_empty():
		assert_true(emits[0].ends_with("settings_view.gd"), "and that place is settings_view.gd")


func _scan(dir_path: String, calls: Array[String], starts: Array[String], emits: Array[String]) -> void:
	var d: DirAccess = DirAccess.open(dir_path)
	if d == null:
		return
	for sub in d.get_directories():
		_scan(dir_path.path_join(sub), calls, starts, emits)
	for f in d.get_files():
		if not f.ends_with(".gd"):
			continue
		var path: String = dir_path.path_join(f)
		for line in FileAccess.get_file_as_string(path).split("\n"):
			var code: String = line.split("#")[0]
			if code.contains(".reset_progress(") and not calls.has(path):
				calls.append(path)
			if code.contains("HomeScreen.start_over(") or (code.contains(" start_over(") and path.ends_with("home_screen.gd") and not code.contains("func ")):
				starts.append(path)
			if code.contains("start_over_confirmed.emit("):
				emits.append(path)
