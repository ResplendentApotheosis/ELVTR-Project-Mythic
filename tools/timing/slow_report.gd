# Writes tools/timing/slow_moves_report.txt (IR-351, IR-356, tests/API_CONTRACT_b.md section W): every non-win fuzz move with a cell bare 0.50 s or more BY PICTURE (PictureTimeline, tests/helpers/picture_bare.gd),
# or bare by the tracker, or standing still 0.5 s or more; rows with the exempt hold marked "hold" (they do not count). Cause rule: the picture that finally fills the longest bare cell is a fall or refill; if it starts within
# 0.03 s of the end of the last logic step before it (clear, fire, landing, hit, special) the plan has no avoidable wait = "logic"; if it starts later the animation layer added the wait = "presentation".
# Usage: godot --headless --path . -s res://tools/timing/slow_report.gd -- [out_path] [levels=1,2,..] [seeds=1,2,..] [moves=30]   (default: the producer's 30 Dec set: levels 1-10,15,17,18,20,21,24,25,30,35, seeds 1-8, 30 moves)
# Check: the file starts with "# slow moves report"; run test_slow_moves_report_ir351 to compare its counts with the test's own.
extends SceneTree

const PB := preload("res://tests/helpers/picture_bare.gd")
const FP := preload("res://tests/helpers/fuzz_plan.gd")
const FR := preload("res://tests/helpers/fall_records.gd")
const LIMIT: float = 0.50


func _cause(m: Dictionary, cell: Vector2i, run_end: float) -> String:
	var steps: Array = m.steps
	var st: Array[float] = AnimationSteps.start_times(steps)
	var arrival: Dictionary = {}
	for r in FR.records(steps):
		if r.to == cell and float(r.start) <= run_end + 0.02 and float(r.end) >= run_end - 0.02:
			if arrival.is_empty() or float(r.start) > float(arrival.start):
				arrival = r
	if arrival.is_empty():
		return "presentation"
	var ready: float = 0.0
	for i in range(int(arrival.step)):
		var ty: String = String(steps[i].type)
		if ["clear", "wave", "fire", "swap", "convert", "special", "collect", "shuffle", "light_up", "spin", "hit", "obstacle_cleared", "crane_react"].has(ty):
			ready = maxf(ready, st[i] + float(steps[i].get("duration", 0.0)))
	return "logic" if float(arrival.start) - ready <= 0.03 else "presentation"


func _initialize() -> void:
	var out_path: String = "res://tools/timing/slow_moves_report.txt"
	var levels: Array[int] = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 15, 17, 18, 20, 21, 24, 25, 30, 35]
	var seeds: Array[int] = [1, 2, 3, 4, 5, 6, 7, 8]
	var moves: int = 30
	for a in OS.get_cmdline_user_args():
		if a.begins_with("levels="):
			levels = []
			for x in a.substr(7).split(","):
				levels.append(int(x))
		elif a.begins_with("seeds="):
			seeds = []
			for x in a.substr(6).split(","):
				seeds.append(int(x))
		elif a.begins_with("moves="):
			moves = int(a.substr(6))
		else:
			out_path = a
	var rows: Array[String] = []
	var measured: int = 0
	var long_plans: int = 0
	var long_cap: int = 0
	var violations: int = 0
	var over1: int = 0
	var cause_n: Dictionary = {}
	var longest: float = 0.0
	for level in levels:
		for sd in seeds:
			for m in FP.run(level, sd, moves):
				measured += 1
				if bool(m.win):
					continue
				if AnimationSteps.total_duration(m.steps) > 2.875:
					long_cap += 1
				if AnimationSteps.total_duration(m.steps) > 2.5:
					long_plans += 1
				var pb: Dictionary = PB.of_move(m)
				var fail_pic: bool = PB.fails(float(pb.worst), float(m.m.empty))
				var still: float = float(m.m.still2)
				var raw_hold: bool = false
				for run in pb.runs:
					if float(run.raw) >= LIMIT - 0.0005 and float(run.len) < LIMIT - 0.0005:
						raw_hold = true
				if not fail_pic and still < LIMIT and not raw_hold:
					continue
				var cells: String = "whole board"
				var length: float = still
				var at: float = float(m.m.still2_at)
				var cause: String = "presentation"
				var ir: String = "IR-232"
				if fail_pic or raw_hold:
					var worst: float = float(pb.worst) if fail_pic else 0.0
					var wcell: Vector2i = pb.cell
					var wrun_end: float = float(pb.from) + worst
					if not fail_pic:
						for run in pb.runs:
							if float(run.raw) >= LIMIT - 0.0005 and float(run.raw) > worst:
								worst = float(run.raw)
								wcell = run.cell
								wrun_end = float(run.end)
								at = float(run.from)
					var list: PackedStringArray = []
					for run in pb.runs:
						if float(run.len if fail_pic else run.raw) >= LIMIT - 0.0005 and list.size() < 6:
							list.append("%d,%d" % [(run.cell as Vector2i).x, (run.cell as Vector2i).y])
					if list.is_empty():
						list.append("%d,%d" % [wcell.x, wcell.y])
					cells = ";".join(list)
					if fail_pic:
						length = worst
						at = float(pb.from)
						cause = _cause(m, wcell, wrun_end)
						ir = "IR-352"
					else:
						length = worst
						cause = "hold"
						ir = "IR-296"
				if not fail_pic and still < LIMIT and cause == "hold":
					pass
				elif not fail_pic and still >= LIMIT:
					cause = "presentation"
					ir = "IR-232"
				if cause != "hold":
					violations += 1
					if length >= 1.0:
						over1 += 1
				longest = maxf(longest, length)
				cause_n[cause] = int(cause_n.get(cause, 0)) + 1
				rows.append("%d\t%d\t%d\t%.2f\t%.2f\t%s\t%s\t%s" % [level, sd, int(m.move), at, length, cells, cause, ir])
	var lines: PackedStringArray = []
	lines.append("# slow moves report")
	lines.append("runs: levels=%s seeds=%s moves=%d" % [",".join(PackedStringArray(levels.map(func(x: int) -> String: return str(x)))), ",".join(PackedStringArray(seeds.map(func(x: int) -> String: return str(x)))), moves])
	lines.append("moves measured: %d" % measured)
	lines.append("plans over 2.5 s: %d" % long_plans)
	lines.append("# plans over 2.875 s (IR-232 cap, 2.5 s x pace 1.15): %d; over a raw 2.5 s: %d" % [long_cap, long_plans])
	if rows.is_empty():
		lines.append("none")
	else:
		lines.append_array(rows)
	lines.append("violations: %d" % violations)
	var f: FileAccess = FileAccess.open(out_path, FileAccess.WRITE)
	f.store_string("\n".join(lines) + "\n")
	f.close()
	print("REPORT measured %d, violations %d (over 1 s: %d), longest %.2f, plans over 2.5 s %d, causes %s" % [measured, violations, over1, longest, long_plans, str(cause_n)])
	quit()
