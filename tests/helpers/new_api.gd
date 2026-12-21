# Test helper for the 21 Dec 2026 rules (IR-108 to IR-115): loads classes that may not exist yet through load(), so a
# missing file or function fails ONE test with a clear message instead of breaking the whole script.
# Check: used by the tests/*/..._ir108 to ..._ir115 files.
extends RefCounted


## The script at `path`, or null.
static func script(path: String) -> Script:
	if not ResourceLoader.exists(path):
		return null
	return load(path) as Script


## True when the script exists and has a (static or instance) method of that name.
static func has_fn(path: String, fn: String) -> bool:
	var s: Script = script(path)
	if s == null:
		return false
	for m in s.get_script_method_list():
		if String(m.name) == fn:
			return true
	return false


## Calls a static function. Fails `test` and returns null when the class or function is missing.
static func call_static(test: GutTest, path: String, fn: String, args: Array = []) -> Variant:
	if not has_fn(path, fn):
		test.fail_test("missing API: %s.%s (see tests/API_CONTRACT.md, section 'IR-108 to IR-115')" % [path, fn])
		return null
	return script(path).callv(fn, args)


## Makes a new instance of the class at `path`; fails `test` and returns null when it is missing.
static func make(test: GutTest, path: String, args: Array = []) -> Object:
	var s: Script = script(path)
	if s == null:
		test.fail_test("missing API: " + path + " (see tests/API_CONTRACT.md, section 'IR-108 to IR-115')")
		return null
	return s.callv("new", args) as Object
