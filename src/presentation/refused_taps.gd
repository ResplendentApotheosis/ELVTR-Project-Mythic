# RefusedTaps (IR-389): logs every tap refused while input is closed, one line each, to user://refused_taps.txt (never the save). Emptied once per run.
# Also gives the hang report its "refused taps: <n>" lines. Check: run tests/input/test_refused_taps_ir389.gd (-gselect=test_refused_taps_ir389).
class_name RefusedTaps
extends RefCounted

const PATH: String = "user://refused_taps.txt"
static var _fresh: bool = false   # true once this run has emptied the file


static func reset() -> void:
	var f: FileAccess = FileAccess.open(PATH, FileAccess.WRITE)
	if f != null:
		f.close()
	_fresh = true


static func format_line(time_s: float, level: int, move: int, cell: Vector2i, step: String, reason: String) -> String:
	return "time_s=%.3f level=%d move=%d cell=%d,%d step=%s reason=%s" % [time_s, level, move, cell.x, cell.y, step.replace(" ", "_"), reason]


## Adds one line. The first call of a run empties the file first (OQ-410 b).
static func log_tap(time_s: float, level: int, move: int, cell: Vector2i, step: String, reason: String) -> void:
	if not _fresh:
		reset()
	var f: FileAccess = FileAccess.open(PATH, FileAccess.READ_WRITE)
	if f == null:
		return
	f.seek_end()
	f.store_line(format_line(time_s, level, move, cell, step, reason))
	f.close()


static func lines() -> PackedStringArray:
	var out: PackedStringArray = []
	if not FileAccess.file_exists(PATH):
		return out
	for l in FileAccess.get_file_as_string(PATH).split("\n"):
		if String(l).strip_edges() != "":
			out.append(String(l))
	return out


static func count() -> int:
	return lines().size()


## The plan step that holds input closed `elapsed` seconds into the plan, as "type#index" (the step playing now, else the next one).
static func holding_step(steps: Array[Dictionary], elapsed: float) -> String:
	if steps.is_empty():
		return "building"
	var starts: Array[float] = AnimationSteps.start_times(steps)
	var next: int = -1
	for i in range(steps.size()):
		var d: float = float(steps[i].get("duration", 0.0))
		if starts[i] <= elapsed and elapsed < starts[i] + d:
			return "%s#%d" % [String(steps[i].type), i]
		if next < 0 and starts[i] > elapsed:
			next = i
	if next >= 0:
		return "%s#%d" % [String(steps[next].type), next]
	return "%s#%d" % [String(steps[steps.size() - 1].type), steps.size() - 1]


## "refused taps: <n>" and the 10 most frequent holding steps.
static func report_lines() -> PackedStringArray:
	var all: PackedStringArray = lines()
	var out: PackedStringArray = ["refused taps: %d" % all.size()]
	var counts: Dictionary = {}
	for l in all:
		for part in l.split(" "):
			if part.begins_with("step="):
				var k: String = part.substr(5).get_slice("#", 0)   # group by step kind, not its index
				counts[k] = int(counts.get(k, 0)) + 1
	var keys: Array = counts.keys()
	keys.sort_custom(func(a: Variant, b: Variant) -> bool: return int(counts[a]) > int(counts[b]))
	for i in range(mini(10, keys.size())):
		out.append("  holding step %s: %d" % [str(keys[i]), int(counts[keys[i]])])
	return out
