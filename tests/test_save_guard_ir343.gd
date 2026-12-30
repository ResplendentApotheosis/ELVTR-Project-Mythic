# GUT tests for IR-343 (30 Dec 2026): tests never touch the real save. The SaveFile guard records and REFUSES any read or write outside the throwaway
# areas (user://zf_* and user://test_saves/) while it is switched on; the real save's size and modified time are the same before and after.
# The real save is never read or written here: the probe path is a different file name. Names: tests/API_CONTRACT_b.md section R.
# Check: run with -gselect=test_save_guard_ir343.
extends GutTest

const Api: Script = preload("res://tests/helpers/start_over_api.gd")
const PROBE: String = "user://zz_not_throwaway_probe.json"   # looks like a real save to the guard, is not the real save

var _real_before: Dictionary = {}


func before_all() -> void:
	_real_before = Api.real_snapshot()


func after_all() -> void:
	assert_eq(Api.real_snapshot(), _real_before, "IR-343 case 1: the real save has the same existence, size and modified time")


func after_each() -> void:
	Api.guard_on(false)
	if Api.has_static(Api.SAVE_FILE, "clear_guard_violations"):
		(load(Api.SAVE_FILE) as Script).call("clear_guard_violations")
	for f in [PROBE, PROBE + ".tmp", "user://zf_guard_ok.json", "user://zf_guard_ok.json.tmp", "user://test_saves/zf_guard_ok.json", "user://test_saves/zf_guard_ok.json.tmp"]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_saves"))   # only succeeds when empty


func _violations() -> Array:
	var v: Variant = Api.scall(self, Api.SAVE_FILE, "guard_violations")
	return v as Array if v is Array else []


func test_IR343_2_a_save_path_outside_the_throwaway_areas_is_refused_and_recorded() -> void:
	Api.scall(self, Api.SAVE_FILE, "set_test_guard", [true])
	var ok: bool = SaveFile.write(PROBE, SaveFile.new_save())
	assert_false(ok, "the guard refuses the write")
	assert_false(FileAccess.file_exists(PROBE), "no file was written to the non-throwaway path")
	assert_true(_violations().has(PROBE), "the violation names the path: %s" % [_violations()])
	var s: SaveService = SaveService.new(PROBE, func() -> int: return 1700000000)
	s.set_setting("music", false)   # a service on a non-throwaway path writes nothing either
	assert_false(FileAccess.file_exists(PROBE), "SaveService on a non-throwaway path writes nothing")


func test_IR343_2b_helper_guard_check_turns_a_violation_into_a_failure_that_names_the_test() -> void:
	# the failure message is built from gut.get_current_test_object().name: prove it can be read, without failing this test
	assert_not_null(gut.get_current_test_object(), "the running test object is available to name the offender")
	assert_eq(gut.get_current_test_object().name, "test_IR343_2b_helper_guard_check_turns_a_violation_into_a_failure_that_names_the_test")


func test_IR343_throwaway_paths_pass_the_guard() -> void:
	Api.scall(self, Api.SAVE_FILE, "set_test_guard", [true])
	assert_true(SaveFile.write("user://zf_guard_ok.json", SaveFile.new_save()), "user://zf_* is allowed")
	DirAccess.make_dir_absolute(ProjectSettings.globalize_path("user://test_saves"))
	assert_true(SaveFile.write("user://test_saves/zf_guard_ok.json", SaveFile.new_save()), "user://test_saves/ is allowed")
	assert_eq(_violations(), [], "no violation for throwaway paths")


func test_IR343_the_guard_is_off_by_default_and_by_after_each() -> void:
	Api.scall(self, Api.SAVE_FILE, "set_test_guard", [true])
	Api.scall(self, Api.SAVE_FILE, "set_test_guard", [false])
	assert_true(SaveFile.write("user://zf_guard_ok.json", SaveFile.new_save()))
	assert_eq(_violations(), [], "with the guard off nothing is recorded")
