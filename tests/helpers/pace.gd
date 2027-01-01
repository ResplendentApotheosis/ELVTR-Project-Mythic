# Helper for the final-visuals pace rules (IR-285 to IR-288, 28 Dec 2026): reads the ONE pace constant, the swap-wobble switch and the empty limit from AnimationSteps
# (a missing constant falls back to the spec value, so the old numbers in a test fail for the right reason), and pins the OLD numbers (the build of 28 Dec 2026, before IR-285).
# Contract: tests/API_CONTRACT.md section 70. Check: used by tests/presentation/test_pace_ir285_288.gd and the updated IR-130 ... IR-243 tests.
extends RefCounted

const JS := preload("res://tests/helpers/juice_switch.gd")

const AS_PATH: String = "res://src/presentation/animation_steps.gd"
const PT_PATH: String = "res://src/presentation/plan_timing.gd"
const FACTOR_SPEC: float = 1.0   # CHANGED 1 Jan 2027 (IR-390): the combined build reads PACE_FACTOR 1.0
const EMPTY_SPEC: float = 0.29
## The old numbers, measured on the build before IR-285 with tests/helpers/juice_moves.gd (a plain 3-match: swap 0.12, fall_time 0.25 for 1 cell, grow_time 0.15, invalid 0.2).
const OLD: Dictionary = {
	"swap": 0.12, "invalid_swap": 0.2, "fall_time": 0.25, "spawn_grow": 0.15, "fall_cps": 4.0,
	"ball": 0.25, "hop": 0.20, "flap": 0.15, "react": 0.35, "takeoff_floor": 0.40, "arc": 0.5, "launch_gap": 0.10,
	"grow": 0.35, "glide": 0.15, "beam": 0.35, "link_cap": 0.4, "move_cap": 3.0, "plan_cap": 2.5, "empty_limit": 0.25,
	"lantern_float": 0.4, "cart_roll_cap": 1.0, "rocket_travel": 0.25,
	"plain_total": 0.49, "cascade_total": 0.78,
}


static func _const(path: String, name: String) -> Variant:
	if not ResourceLoader.exists(path):
		return null
	var s: Script = load(path) as Script
	if s == null:
		return null
	var m: Dictionary = s.get_script_constant_map()
	return m.get(name, null)


## True when AnimationSteps declares the constant `name`.
static func has_const(name: String, path: String = AS_PATH) -> bool:
	return _const(path, name) != null


## AnimationSteps.PACE_FACTOR (1.15), or the spec value when the constant does not exist yet.
static func factor() -> float:
	var v: Variant = _const(AS_PATH, "PACE_FACTOR")
	return FACTOR_SPEC if v == null else float(v)


## AnimationSteps.EMPTY_LIMIT (0.29), or the spec value.
static func empty_limit() -> float:
	var v: Variant = _const(AS_PATH, "EMPTY_LIMIT")
	return EMPTY_SPEC if v == null else float(v)


## AnimationSteps.SWAP_WOBBLE_ENABLED read by name (const or static var), true when it does not exist yet. (IR-359: the default is false now.)
static func wobble_on() -> bool:
	var v: Variant = JS.get_switch(AS_PATH, "SWAP_WOBBLE_ENABLED")
	return true if v == null else bool(v)


## An OLD movement time read at the new pace (old x PACE_FACTOR, read from the constant).
static func s(old: float) -> float:
	return old * factor()


## The text of every .gd / .tscn file under `dirs` (res:// paths) that matches `pattern`: [{file, line, text}]. Used by the "one definition" searches.
static func grep(dirs: Array, pattern: String) -> Array[Dictionary]:
	var re: RegEx = RegEx.new()
	re.compile(pattern)
	var out: Array[Dictionary] = []
	for d in dirs:
		_grep_dir(String(d), re, out)
	return out


static func _grep_dir(dir: String, re: RegEx, out: Array[Dictionary]) -> void:
	var da: DirAccess = DirAccess.open(dir)
	if da == null:
		return
	for sub in da.get_directories():
		_grep_dir(dir.path_join(sub), re, out)
	for f in da.get_files():
		if not (f.ends_with(".gd") or f.ends_with(".tscn")):
			continue
		var fa: FileAccess = FileAccess.open(dir.path_join(f), FileAccess.READ)
		if fa == null:
			continue
		var n: int = 0
		while not fa.eof_reached():
			var line: String = fa.get_line()
			n += 1
			if re.search(line) != null:
				out.append({"file": dir.path_join(f), "line": n, "text": line.strip_edges()})
