# IR-386: writes reports/timing/crane_flight_speed.txt, the per-frame speed of every flying Paper Crane (frame, speed in cells per second, speed / mean) for a tapped Crane,
# a Crane + Rocket carry, Crane + Crane, Jade Orb + Crane and the Crane flights of a bot sweep (the flights that wait for earlier falls). Reads the plan only (PictureTimeline), no window.
# Usage: "$GODOT_BIN" --headless --path . -s res://tools/timing/crane_speed_report.gd
# Check: prints "REPORT DONE" and the file holds a "min ratio" line per section.
extends SceneTree

const BB := preload("res://tests/helpers/board_builder.gd")
const PB := preload("res://tests/helpers/picture_bare.gd")
const CG := preload("res://tests/helpers/crane_group.gd")
const R3 := preload("res://tests/helpers/round3.gd")
const FRAME: float = 1.0 / 60.0
const SKIP_FRAMES: int = 2


func _flights(steps: Array[Dictionary], before: Dictionary) -> Array[Array]:
	var st: Array[float] = AnimationSteps.start_times(steps)
	var out: Array[Array] = []
	for i in range(steps.size()):
		var s: Dictionary = steps[i]
		if String(s.type) != "fire" or String(s.get("name", "")) != "crane_takeoff":
			continue
		var t0: float = st[i]
		var d: float = float(s.duration)
		var series: Array[Dictionary] = []
		var k: int = 0
		while t0 + float(k) * FRAME < t0 + d - FRAME * 0.5:
			var t: float = t0 + float(k) * FRAME
			var best: Dictionary = {}
			var best_dist: float = INF
			for pic in PictureTimeline.all_pictures_at(steps, t, before):
				if String(pic.kind) != "crane" or String(pic.layer) != "flying" or bool(pic.get("hidden", false)):
					continue
				var dist: float = (pic.cell as Vector2).distance_to(Vector2(s.from)) if series.is_empty() else (pic.cell as Vector2).distance_to(series[series.size() - 1].pos)
				if dist < best_dist:
					best_dist = dist
					best = pic
			if not best.is_empty():
				series.append({"t": t, "pos": best.cell, "start": t0})
			k += 1
		out.append(series)
	return out


func _judge(series: Array) -> Dictionary:
	var speeds: Array[float] = []
	var length: float = 0.0
	for i in range(1, series.size()):
		var d: float = (series[i].pos as Vector2).distance_to(series[i - 1].pos)
		speeds.append(d / (float(series[i].t) - float(series[i - 1].t)))
		length += d
	var time: float = float(series[series.size() - 1].t) - float(series[0].t) if series.size() > 1 else 0.0
	var mean: float = length / time if time > 0.0 else 0.0
	var min_ratio: float = 99.0
	var zero: int = 0
	for i in range(speeds.size()):
		if speeds[i] < 0.0001:
			zero += 1
		if i >= SKIP_FRAMES and mean > 0.0:
			min_ratio = minf(min_ratio, speeds[i] / mean)
	return {"speeds": speeds, "mean": mean, "min_ratio": min_ratio, "zero": zero, "frames": series.size(), "time": time}


func _section(lines: PackedStringArray, title: String, flights: Array[Array], rows: bool) -> float:
	lines.append("")
	lines.append("== %s: %d flights" % [title, flights.size()])
	var worst: float = 99.0
	for k in range(flights.size()):
		if flights[k].size() < 3:
			continue
		var j: Dictionary = _judge(flights[k])
		worst = minf(worst, float(j.min_ratio))
		lines.append("flight %d: %d frames, %.3f s, mean %.2f cells/s, frames at speed 0: %d, min ratio after frame 2: %.2f" % [k, int(j.frames), float(j.time), float(j.mean), int(j.zero), float(j.min_ratio)])
		if rows:
			lines.append("frame, speed (cells/s), speed / mean")
			for i in range((j.speeds as Array).size()):
				lines.append("%d, %.3f, %.3f" % [i + 1, float(j.speeds[i]), float(j.speeds[i]) / maxf(float(j.mean), 0.0001)])
	lines.append("min ratio (%s): %.2f (must be at least 0.50)" % [title, worst])
	return worst


func _tapped() -> BoardModel:
	var b: BoardModel = BB.blank()
	b.palette = BB.spread_palette()
	b.moves = 10
	BB.put(b, "RC", [[2, 6]])
	b.add_content("OB02", 6, 2, 1)
	b.goals = ["OB02"]
	return b


func _carry() -> BoardModel:
	var b: BoardModel = _tapped()
	BB.put(b, "Y|", [[2, 7]])
	return b


func _orb_crane() -> BoardModel:
	var b: BoardModel = BB.blank()
	b.palette = BB.spread_palette()
	BB.put(b, "O", [[4, 4]])
	BB.put(b, "BC", [[5, 4]])
	BB.put(b, "R", [[0, 0], [2, 1], [6, 1], [8, 2]])
	return b


func _initialize() -> void:
	var lines: PackedStringArray = PackedStringArray()
	lines.append("IR-386 Crane flight speed profile (tools/timing/crane_speed_report.gd). Plan read at 60 frames per second from take-off to the frame before the landing contact.")
	lines.append("Rule: the speed is never 0 and, after frame 2, never below 0.50 of the flight's mean speed (path length / flight time).")
	var r: Dictionary = R3.play(Callable(self, "_tapped"), R3.tap_move(Vector2i(2, 6)))
	_section(lines, "tapped Crane", _flights(r.steps, r.before), true)
	r = R3.play(Callable(self, "_carry"), R3.swap_move(Vector2i(2, 7), Vector2i(2, 6)))
	_section(lines, "Crane + Rocket carry", _flights(r.steps, r.before), true)
	r = R3.play(CG.three_builder(10), R3.swap_move(Vector2i(4, 5), Vector2i(4, 4)))
	_section(lines, "Crane + Crane (three flights)", _flights(r.steps, r.before), true)
	r = R3.play(Callable(self, "_orb_crane"), R3.swap_move(Vector2i(4, 4), Vector2i(5, 4)))
	_section(lines, "Orb + Crane (four flights)", _flights(r.steps, r.before), true)
	var sweep: Array[Array] = []
	var tags: Array[String] = []
	var durations: Array[float] = []
	var waits: int = 0
	for level in [10, 15, 18, 20, 21, 22, 25]:
		for sd in [1, 2]:
			for m in PB.replay(level, sd, 30):
				var st: Array[float] = AnimationSteps.start_times(m.steps)
				for i in range(m.steps.size()):
					var s: Dictionary = m.steps[i]
					if String(s.type) == "fire" and String(s.get("name", "")) == "crane_takeoff":
						durations.append(float(s.duration))
				for fl in _flights(m.steps, m.before):
					if fl.size() >= 5:
						sweep.append(fl)
						tags.append(PB.tag(m))
	_section(lines, "wait (every Crane flight of the bot sweep, levels 10 to 25, seeds 1 and 2; includes Cranes that wait for earlier falls)", sweep, false)
	durations.sort()
	if not durations.is_empty():
		lines.append("sweep flight durations: shortest %.3f s, longest %.3f s over %d take-offs: a Crane that must wait for an earlier fall waits ON ITS SLOT before take-off (the take-off step starts later); the flight itself is not stretched or paused in the air" % [durations[0], durations[durations.size() - 1], durations.size()])
	DirAccess.make_dir_recursive_absolute("res://reports/timing")
	var f: FileAccess = FileAccess.open("res://reports/timing/crane_flight_speed.txt", FileAccess.WRITE)
	f.store_string("\n".join(lines) + "\n")
	f.close()
	print("REPORT DONE ", lines.size(), " lines")
	quit(0)
