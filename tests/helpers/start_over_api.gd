# Helper for the Start over tests (IR-340 to IR-343, 30 Dec 2026). Calls every NEW name through call()/callv() so a missing name fails ONE test
# with a clear message instead of breaking the whole file. Also snapshots the real save (size and modified time only, never its content).
# Names: tests/API_CONTRACT_b.md section R. Check: used by tests/screens/test_start_over_ir340_342.gd, tests/save_service/test_start_over_ir341.gd, tests/test_save_guard_ir343.gd.
extends RefCounted

const REAL_SAVE: String = "user://greybox_save.json"
const SAVE_FILE: String = "res://src/game/save_file.gd"
const SETTINGS_VIEW: String = "res://src/ui/settings_view.gd"
const HOME_SCREEN: String = "res://src/game/home_screen.gd"


## Calls a static function of the script at `path`; a missing script or function fails `t` and returns null.
static func scall(t: GutTest, path: String, fn: String, args: Array = []) -> Variant:
	var s: Script = load(path) as Script
	if s == null:
		t.fail_test("missing script %s (API_CONTRACT_b.md R)" % path)
		return null
	for m in s.get_script_method_list():
		if String(m.name) == fn:
			return s.callv(fn, args)
	t.fail_test("missing API: %s.%s (API_CONTRACT_b.md R)" % [path.get_file(), fn])
	return null


## True when the static function exists (used by the quiet guard hooks, so a missing guard fails only the IR-343 tests).
static func has_static(path: String, fn: String) -> bool:
	var s: Script = load(path) as Script
	if s == null:
		return false
	for m in s.get_script_method_list():
		if String(m.name) == fn:
			return true
	return false


## Switches the save-path guard (IR-343) on or off, quietly: nothing happens while SaveFile has no guard yet.
static func guard_on(on: bool) -> void:
	if has_static(SAVE_FILE, "set_test_guard"):
		(load(SAVE_FILE) as Script).call("set_test_guard", on)


## Fails `t` with the test's own name for every save path outside the throwaway areas that the guard saw. Quiet while there is no guard.
static func guard_check(t: GutTest) -> void:
	if not has_static(SAVE_FILE, "guard_violations"):
		return
	var bad: Array = (load(SAVE_FILE) as Script).call("guard_violations")
	if not bad.is_empty():
		t.fail_test("IR-343: test '%s' used a save path that is not throwaway (user://zf_* or user://test_saves/): %s" % [t.gut.get_current_test_object().name if t.gut != null else "?", bad])
	if has_static(SAVE_FILE, "clear_guard_violations"):
		(load(SAVE_FILE) as Script).call("clear_guard_violations")


## A constant of the script at `path`, or null (and a failed test) when missing.
static func const_of(t: GutTest, path: String, const_name: String) -> Variant:
	var s: Script = load(path) as Script
	var map: Dictionary = s.get_script_constant_map() if s != null else {}
	if not map.has(const_name):
		t.fail_test("missing API: %s.%s (API_CONTRACT_b.md R)" % [path.get_file(), const_name])
		return null
	return map[const_name]


## The three Start over labels {"button", "yes", "keep"} from the ONE constant SettingsView.START_OVER_LABELS.
static func labels(t: GutTest) -> Dictionary:
	var v: Variant = const_of(t, SETTINGS_VIEW, "START_OVER_LABELS")
	if v is Dictionary and (v as Dictionary).has_all(["button", "yes", "keep"]):
		return v as Dictionary
	if v != null:
		t.fail_test("SettingsView.START_OVER_LABELS needs the keys button, yes, keep")
	return {"button": "", "yes": "", "keep": ""}


## Calls an instance method; a missing one fails `t` and returns null.
static func icall(t: GutTest, obj: Object, fn: String, args: Array = []) -> Variant:
	if obj == null or not obj.has_method(fn):
		t.fail_test("missing API: %s.%s (API_CONTRACT_b.md R)" % [obj.get_class() if obj != null else "null", fn])
		return null
	return obj.callv(fn, args)


## What the real save looks like from outside: {"exists", "size", "mtime"}. Its content is never read.
static func real_snapshot() -> Dictionary:
	var out: Dictionary = {"exists": FileAccess.file_exists(REAL_SAVE), "size": -1, "mtime": 0}
	if bool(out.exists):
		var f: FileAccess = FileAccess.open(REAL_SAVE, FileAccess.READ)   # opened only to ask its length
		if f != null:
			out.size = f.get_length()
			f.close()
		out.mtime = FileAccess.get_modified_time(REAL_SAVE)
	return out


## Files left in user:// whose name starts with `prefix` (a test that forgot to delete its throwaway save).
static func leftovers(prefix: String) -> Array[String]:
	var out: Array[String] = []
	var d: DirAccess = DirAccess.open("user://")
	if d == null:
		return out
	for f in d.get_files():
		if f.begins_with(prefix):
			out.append(f)
	return out
