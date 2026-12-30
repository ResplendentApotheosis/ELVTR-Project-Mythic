# Writes tools/timing/slow_moves_report.txt in the IR-367 format (tests/API_CONTRACT_d.md D3) and reports/timing/logic_rows_127.txt: every non-win fuzz move whose drawn reading `bare` FAILS (PB.fails_move) or that has a cell
# without a live picture for 0.50 s or more (information: a held picture covers it). One row per move, naming the longest cell; `held` says what is drawn there, `group` a|b is the diagnostic of IR-363.
# Cause rule: the picture that finally fills the cell is a fall or refill; if it starts within 0.03 s of the end of the last logic step before it the plan has no avoidable wait = "logic", else the animation added the wait = "presentation".
# Also prints the crane_lift_frame count per level and every BUG row (PB.crane_lift_summary), the longest bare, the plans over a raw 2.5 s and over 2.875 s.
# Usage: godot --headless --path . -s res://tools/timing/slow_report.gd -- [out_path] [levels=1,2,..] [seeds=1,2,..] [moves=30] [logic_path=...]   (default: levels 1-10,15,17,18,20,21,24,25,30,35, seeds 1-8, 30 moves)
# Check: the file starts with "# slow moves report"; run test_slow_moves_report_ir351 to compare its counts with the test's own.
extends SceneTree

const PB := preload("res://tests/helpers/picture_bare.gd")
const FP := preload("res://tests/helpers/fuzz_plan.gd")
const FR := preload("res://tests/helpers/fall_records.gd")
const LIMIT: float = 0.50
const CLASS_OF_KIND: Dictionary = {"lantern": "lantern", "special_slot": "special_fire", "crane_slot": "crane_flight", "obstacle": "crane_clears_first", "fading": "other_visible", "floor": "other_visible"}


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
	var logic_path: String = "res://reports/timing/logic_rows_127.txt"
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
		elif a.begins_with("logic_path="):
			logic_path = a.substr(11)
		else:
			out_path = a
	var rows: Array[String] = []
	var logic_rows: Array[String] = []
	var measured: int = 0
	var long_plans: int = 0
	var long_cap: int = 0
	var fail_moves: int = 0
	var live_half: int = 0   # moves with a cell without a live picture for 0.50 s or more
	var longest_bare: float = 0.0
	var longest_live: float = 0.0
	var a_cov: int = 0
	var a_bare: int = 0
	var b_n: int = 0
	var lift_by_level: Dictionary = {}
	var bugs: Array[String] = []
	for level in levels:
		var level_measures: Array = []
		for sd in seeds:
			for m in FP.run(level, sd, moves):
				measured += 1
				if bool(m.win):
					continue
				var total: float = AnimationSteps.total_duration(m.steps)
				if total > 2.875:
					long_cap += 1
				if total > 2.5:
					long_plans += 1
				var pb: Dictionary = PB.of_move(m)
				level_measures.append(pb)
				longest_bare = maxf(longest_bare, float(pb.worst))
				var fails: bool = PB.fails_move(pb)
				var live_cell: Vector2i = Vector2i(-1, -1)
				var live_len: float = 0.0
				for c in pb.live_by_cell:
					if float(pb.live_by_cell[c]) > live_len:
						live_len = float(pb.live_by_cell[c])
						live_cell = c
				longest_live = maxf(longest_live, live_len)
				var info: bool = live_len >= LIMIT - 0.0005
				if info:
					live_half += 1
				if not fails and not info:
					continue
				var cell: Vector2i = live_cell
				var bare_len: float = 0.0
				var run_end: float = 0.0
				if fails:
					for run in PB.failing_runs(pb):
						if float(run.len) > bare_len:
							bare_len = float(run.len)
							cell = run.cell
							run_end = float(run.end)
				else:
					bare_len = PB.bare_of(pb, cell)
					run_end = total
				var kinds: Array = (pb.held_by_cell as Dictionary).get(cell, [])
				var held: String = String(kinds[0]) if not kinds.is_empty() else "none"
				var cls: String = String(CLASS_OF_KIND.get(held, "hang"))
				var group: String = "b" if held == "none" else "a"
				var live_of_cell: float = float((pb.live_by_cell as Dictionary).get(cell, 0.0))
				var cause: String = _cause(m, cell, run_end if fails else minf(total, live_of_cell + 0.2))
				if fails:
					fail_moves += 1
					if group == "a":
						a_bare += 1
					else:
						b_n += 1
				else:
					a_cov += 1
				rows.append("L%d seed %d move %d col %d row %d bare %.2f live_bare %.2f held %s group %s class %s cause %s rule IR-367" % [level, sd, int(m.move), cell.x, cell.y, bare_len, live_of_cell, held, group, cls, cause])
				if cause == "logic":
					logic_rows.append("L%d seed %d move %d cell (%d,%d) %.2f s class %s drawn_now %s" % [level, sd, int(m.move), cell.x, cell.y, live_of_cell, cls, held])
		var summary: Dictionary = PB.crane_lift_summary(level_measures)
		lift_by_level[level] = int(summary.count)
		for b in summary.bug_rows:
			bugs.append("BUG L%d crane takeoff: cell %s t %.2f frames %d" % [level, str(b.cell), float(b.t), int(b.frames)])
	var lines: PackedStringArray = []
	lines.append("# slow moves report")
	lines.append("runs: levels=%s seeds=%s moves=%d" % [",".join(PackedStringArray(levels.map(func(x: int) -> String: return str(x)))), ",".join(PackedStringArray(seeds.map(func(x: int) -> String: return str(x)))), moves])
	lines.append("moves measured: %d" % measured)
	lines.append("plans over 2.5 s: %d" % long_plans)
	lines.append("# plans over 2.875 s (IR-232 cap, 2.5 s x pace 1.15): %d; over a raw 2.5 s: %d" % [long_cap, long_plans])
	lines.append("# crane_lift_frame frames per level (IR-367 (5a), at most 1 frame each): %s; BUG rows: %d" % [str(lift_by_level), bugs.size()])
	for b in bugs:
		lines.append("# " + b)
	if rows.is_empty():
		lines.append("none")
	else:
		lines.append_array(rows)
	lines.append("violations: %d" % (a_bare + b_n))
	lines.append("group a covered (information): %d" % a_cov)
	lines.append("group a bare (failures): %d" % a_bare)
	lines.append("group b (failures): %d" % b_n)
	var f: FileAccess = FileAccess.open(out_path, FileAccess.WRITE)
	f.store_string("\n".join(lines) + "\n")
	f.close()
	var lf: FileAccess = FileAccess.open(logic_path, FileAccess.WRITE)
	lf.store_string("# rows whose cause is 'logic' (the next piece waits for the logic order), IR-367 report run. level seed move cell seconds(live_bare) class drawn_now\n" + "\n".join(logic_rows) + "\n# count: %d\n" % logic_rows.size())
	lf.close()
	print("REPORT measured %d, failing moves %d, live_bare>=0.5 moves %d, longest bare %.2f, longest live_bare %.2f, a covered %d a bare %d b %d, plans over 2.5 s %d over 2.875 s %d, logic rows %d, crane_lift %s bugs %d" % [measured, fail_moves, live_half, longest_bare, longest_live, a_cov, a_bare, b_n, long_plans, long_cap, logic_rows.size(), str(lift_by_level), bugs.size()])
	quit()
