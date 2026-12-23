# GUT tests for the save part of IR-174 (owner round 8 item 8; wiring PROVISIONAL, OQ-259): a boolean setting `pangolin_bubble`, default true, kept under `settings` in the save.
# NEW API (tests/API_CONTRACT.md section 47.6): SaveService.setting(key: String) -> Variant, SaveService.set_setting(key: String, value: Variant) (written at once);
# file key "settings": Dictionary {"pangolin_bubble": bool}; a missing key (or a missing map in an older save) reads as true; schema_version one higher than the IR-125 value (3 -> 4);
# an older save gets `settings` with the default once; a corrupt save still starts a new player (IR-78). No UI toggle now: the flag only.
# Check: run the GUT suite on res://tests/save_service.
extends "res://tests/save_service/save_test_base.gd"

const OLD_VERSION: int = 3   # the schema_version before IR-174 (IR-125's)


func _need(s: Object) -> bool:
	for fn in ["setting", "set_setting"]:
		if not s.has_method(fn):
			fail_test("missing API: SaveService.%s() (API_CONTRACT.md section 47.6)" % fn)
			return false
	return true


func _bubble(s: Object) -> Variant:
	return s.call("setting", "pangolin_bubble")


## A save written as the version just before IR-174: schema_version 3 and no `settings` key.
func _write_old_save() -> bool:
	var s: Variant = save_with({"next_level": 7, "coins": 640})
	if s == null:
		return false
	var data: Variant = read_file_json()
	if not (data is Dictionary):
		return false
	var d: Dictionary = data
	d.erase("settings")
	d["schema_version"] = OLD_VERSION
	var f: FileAccess = FileAccess.open(_file, FileAccess.WRITE)
	f.store_string(JSON.stringify(d))
	f.close()
	return true


func test_IR174_a_new_save_has_the_bubble_on() -> void:
	var s: Variant = open_save()
	if s == null or not _need(s):
		return
	assert_eq(_bubble(s), true, "default on")


func test_IR174_an_older_save_loads_with_the_bubble_on_and_the_schema_goes_up_by_one() -> void:
	if not _write_old_save():
		return
	var s: Variant = reopen()
	if s == null or not _need(s):
		return
	assert_eq(_bubble(s), true, "a missing settings map reads as true")
	assert_eq(int(s.next_level()), 7, "progress untouched")
	assert_eq(int(s.coins()), 640, "coins untouched")
	var raw: Variant = read_file_json()
	assert_true(raw is Dictionary)
	if raw is Dictionary:
		assert_eq(int((raw as Dictionary).get("schema_version", -1)), OLD_VERSION + 1, "the version is one higher")
		assert_eq(((raw as Dictionary).get("settings", {}) as Dictionary).get("pangolin_bubble"), true, "the file now holds settings with the default")


func test_IR174_set_false_is_written_at_once_read_back_after_restart_and_not_migrated_again() -> void:
	if not _write_old_save():
		return
	var s: Variant = reopen()
	if s == null or not _need(s):
		return
	s.call("set_setting", "pangolin_bubble", false)
	var raw: Variant = read_file_json()
	if raw is Dictionary:
		assert_eq(((raw as Dictionary).get("settings", {}) as Dictionary).get("pangolin_bubble"), false, "in the file at once")
	var again: Variant = reopen()
	assert_eq(_bubble(again), false, "false after restart")
	var first: String = JSON.stringify(read_file_json())
	var third: Variant = reopen()
	assert_eq(_bubble(third), false, "loading again changes nothing")
	assert_eq(JSON.stringify(read_file_json()), first, "not migrated twice")
	again.call("set_setting", "pangolin_bubble", true)
	assert_eq(_bubble(reopen()), true, "and back to true")


func test_IR174_a_settings_map_without_the_key_reads_as_true() -> void:
	var s: Variant = save_with({"next_level": 3})
	if s == null:
		return
	var data: Variant = read_file_json()
	if not (data is Dictionary):
		return
	var d: Dictionary = data
	d["settings"] = {}
	var f: FileAccess = FileAccess.open(_file, FileAccess.WRITE)
	f.store_string(JSON.stringify(d))
	f.close()
	var r: Variant = reopen()
	if r == null or not _need(r):
		return
	assert_eq(_bubble(r), true)


func test_IR174_a_corrupt_save_still_starts_a_new_player_with_the_bubble_on() -> void:
	var f: FileAccess = FileAccess.open(_file, FileAccess.WRITE)
	f.store_string("{ this is not json ][")
	f.close()
	var s: Variant = open_save()
	if s == null or not _need(s):
		return
	assert_eq(int(s.next_level()), 1)
	assert_eq(_bubble(s), true)


func test_IR174_the_schema_constant_is_4_and_no_ui_toggle_exists_yet() -> void:
	var consts: Dictionary = (load("res://src/game/save_file.gd") as GDScript).get_script_constant_map()
	assert_eq(int(consts.get("SCHEMA_VERSION", -1)), OLD_VERSION + 1, "SaveFile.SCHEMA_VERSION is one higher")
	for path in ["res://scenes/greybox/greybox_home_view.gd", "res://scenes/greybox/greybox_popups.gd"]:
		assert_false(FileAccess.get_file_as_string(path).contains("pangolin_bubble"), "%s has no toggle (default LATER: flag only)" % path)
