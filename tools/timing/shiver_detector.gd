# The shiver detector (IR-360): finds a piece that moves one way and then back for a frame (a "shiver") that no plan step asked for, and says which code wrote that position.
# detect() works on a recorded track; scan_plan() samples the plan's pictures at 1/60 s the way the board draws them (PictureTimeline). report_text / write_report make the owner's file.
# Check: run tests/presentation/test_shiver_tool_ir360.gd in GUT; or write a report with write_report(lines, moves).
class_name ShiverDetector
extends RefCounted

const REPORT_PATH: String = "res://tools/timing/shiver_report.txt"
const CELL_PX: float = 64.0
const FRAME: float = 1.0 / 60.0
const MIN_STEP_PX: float = 0.5      # smaller moves are standing still
const EXCURSION_FRAMES: int = 4     # a move against the old direction that lasts this many frames is a real turn, not a shiver
## Plan steps that move a picture: the first of these active at a time is named as the writer.
const MOVERS: Array[String] = ["fall", "spawn", "swap", "invalid_swap", "special_bounce", "crane_react", "crane_thud", "orb_whirl", "crane_knock", "collect", "convert", "special", "cart_roll_off", "shuffle", "debris"]


## Every reversal outside a planned window. `track` = [{t, cell, pos, writer}] in time order (one tile per cell key); `planned` = [{cell, start, end}].
static func detect(track: Array, planned: Array, level: int, move: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var by_cell: Dictionary = {}
	for s in track:
		var key: Variant = (s as Dictionary).cell
		if not by_cell.has(key):
			by_cell[key] = []
		(by_cell[key] as Array).append(s)
	for cell in by_cell:
		var samples: Array = by_cell[cell]
		for axis in ["x", "y"]:
			out.append_array(_reversals(samples, axis, planned, level, move))
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.t) < float(b.t))
	return out


static func _coord(p: Vector2, axis: String) -> float:
	return p.x if axis == "x" else p.y


static func _reversals(samples: Array, axis: String, planned: Array, level: int, move: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var dir: int = 0
	var excursion: bool = false
	var excursion_frames: int = 0
	for i in range(1, samples.size()):
		var prev: Dictionary = samples[i - 1]
		var cur: Dictionary = samples[i]
		var d: float = _coord(cur.pos, axis) - _coord(prev.pos, axis)
		if absf(d) < MIN_STEP_PX:
			continue
		var s: int = 1 if d > 0.0 else -1
		if dir == 0:
			dir = s
			continue
		if s == dir:
			excursion = false
			continue
		if not excursion:
			excursion = true
			excursion_frames = 1
			var cell: Vector2i = cur.cell
			if not _in_window(planned, cell, float(cur.t)):
				var after: Vector2 = (samples[i + 1] as Dictionary).pos if i + 1 < samples.size() else cur.pos
				out.append({"level": level, "move": move, "t": float(cur.t), "cell": cell, "axis": axis, "before": prev.pos, "at": cur.pos, "after": after,
					"planned": false, "writer": String(cur.get("writer", "unknown")) if String(cur.get("writer", "")) != "" else "unknown"})
		else:
			excursion_frames += 1
			if excursion_frames >= EXCURSION_FRAMES:
				dir = s
				excursion = false
	return out


static func _in_window(planned: Array, cell: Vector2i, t: float) -> bool:
	for w in planned:
		if (w as Dictionary).cell == cell and t >= float(w.start) - FRAME and t <= float(w.end) + FRAME:
			return true
	return false


## The plan windows where a bounce or a hop is asked for: [{cell, start, end}].
static func planned_windows(steps: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var typed: Array[Dictionary] = []
	typed.assign(steps)
	var starts: Array[float] = AnimationSteps.start_times(typed)
	for i in range(typed.size()):
		var s: Dictionary = typed[i]
		var t0: float = starts[i]
		match String(s.type):
			"special_bounce":
				out.append({"cell": s.cell, "start": t0, "end": t0 + float(s.out) + float(s.back)})
			"invalid_swap":
				for c in [s.from, s.to]:
					out.append({"cell": c, "start": t0, "end": t0 + float(s.duration)})
			"crane_react", "crane_thud":
				if s.has("cell"):
					out.append({"cell": s.cell, "start": t0, "end": t0 + float(s.get("duration", 0.5))})
	return out


## Samples the plan's pictures every 1/60 s (as the board draws them) and returns every reversal outside the plan's own bounces. Each line has a writer.
static func scan_plan(steps: Array, before: Dictionary, level: int, move: int) -> Array[Dictionary]:
	var typed: Array[Dictionary] = []
	typed.assign(steps)
	var starts: Array[float] = AnimationSteps.start_times(typed)
	var total: float = AnimationSteps.total_duration(typed)
	var track: Array[Dictionary] = []
	var ids: Dictionary = {}   # picture id -> its own numbered key, so each picture is one track
	var t: float = 0.0
	while t <= total + FRAME:
		var writer: String = _writer_at(typed, starts, t)
		for p in PictureTimeline.all_pictures_at(typed, t, before):
			if bool(p.get("hidden", false)) or not bool(p.get("visible", true)):
				continue
			var id: String = str(p.id)
			if not ids.has(id):
				ids[id] = Vector2i(ids.size(), 0)
			var pos: Vector2 = Vector2(p.cell) * CELL_PX
			track.append({"t": t, "cell": ids[id], "pos": pos, "writer": "%s (%s)" % [writer if writer != "" else "picture layer " + String(p.layer), id]})
		t += FRAME
	# the planned windows are named by board cell; a picture's track key is its own number, so map the windows onto the picture's cell at the time
	var out: Array[Dictionary] = []
	var windows: Array[Dictionary] = planned_windows(typed)
	var found: Array[Dictionary] = detect(track, [], level, move)
	for d in found:
		var near: Vector2i = _board_cell_near(typed, before, float(d.t), d)
		if _in_window(windows, near, float(d.t)):
			continue
		d["cell"] = near
		out.append(d)
	return out


static func _board_cell_near(_steps: Array, _before: Dictionary, _t: float, d: Dictionary) -> Vector2i:
	var p: Vector2 = d.at
	return Vector2i(roundi(p.x / CELL_PX), roundi(p.y / CELL_PX))


static func _writer_at(steps: Array[Dictionary], starts: Array[float], t: float) -> String:
	var best: String = ""
	var best_start: float = -1.0
	for i in range(steps.size()):
		var ty: String = String(steps[i].type)
		if not MOVERS.has(ty):
			continue
		var t0: float = starts[i]
		var d: float = float(steps[i].get("duration", 0.0))
		if t >= t0 - 0.0001 and t <= t0 + maxf(d, 0.05) and t0 >= best_start:
			best = "plan step " + ty
			best_start = t0
	return best


## One printed line for a reversal.
static func format_line(d: Dictionary) -> String:
	return "level %d move %d t=%.3f s cell %s axis %s: before %s at %s after %s, planned %s, writer %s" % [int(d.level), int(d.move), float(d.t), str(d.cell), String(d.axis), str(d.before), str(d.at), str(d.after), str(d.planned), String(d.writer)]


## The report text: a header, the moves measured and one line per shiver, or "none".
static func report_text(lines: Array, moves_measured: int) -> String:
	var out: String = "# shiver report: reversals of a piece's position that no plan step asked for\n"
	out += "moves measured: %d\n" % moves_measured
	if lines.is_empty():
		out += "shivers found: none\n"
		return out
	out += "shivers found: %d\n" % lines.size()
	for d in lines:
		out += format_line(d as Dictionary) + "\n"
	return out


## Writes the report and returns the path.
static func write_report(lines: Array, moves_measured: int, path: String = REPORT_PATH) -> String:
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return ""
	f.store_string(report_text(lines, moves_measured))
	f.close()
	return path
