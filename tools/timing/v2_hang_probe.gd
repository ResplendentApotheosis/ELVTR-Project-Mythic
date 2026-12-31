# v2-4 hang probe: over the bot's moves of some levels, per move: the longest empty cell BY PICTURE (PB.measure worst, held pictures count as drawn), the longest empty cell by live pictures only,
# the longest strict no-motion gap (FP still2), the plan end (still_time) and the TAIL = how long after the last fall / spawn / swap lands the plan still holds input.
# Moves with 3 or more fall steps are tagged "staircase" and counted apart. Writes reports/timing/v2_hang_probe.txt (when a path argument is given) and prints it.
# Usage: godot --headless --path . -s res://tools/timing/v2_hang_probe.gd -- [out_path] [levels=24,25,35,..] [seeds=6] [moves=30]
# Check: prints "ROW" lines per group (all, staircase, one per level) and a "TAIL histogram".
extends SceneTree

const PB := preload("res://tests/helpers/picture_bare.gd")
const FP := preload("res://tests/helpers/fuzz_plan.gd")
const LANDERS: Array[String] = ["fall", "spawn", "swap", "invalid_swap", "shuffle"]


func _initialize() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var out_path: String = a[0] if a.size() > 0 else ""
	var levels: Array[int] = []
	for p in (a[1] if a.size() > 1 else "2,10,17,24,25,35").split(","):
		levels.append(int(p))
	AnimationSteps.INPUT_EARLY_ENABLED = true
	var seeds: int = int(a[2]) if a.size() > 2 else 6
	var moves_n: int = int(a[3]) if a.size() > 3 else 30
	var groups: Dictionary = {}
	var tails: Array[float] = []
	var tails_by_type: Dictionary = {}
	for level in levels:
		for sd in range(1, seeds + 1):
			for m in FP.run(level, sd, moves_n):
				if bool(m.win):
					continue
				var steps: Array[Dictionary] = m.steps
				var starts: Array[float] = AnimationSteps.start_times(steps)
				var falls: int = 0
				var land_end: float = 0.0
				var last_type: String = ""
				var tail_types: Dictionary = {}
				for i in range(steps.size()):
					var t: String = String(steps[i].type)
					if t == "fall":
						falls += 1
					if LANDERS.has(t):
						land_end = maxf(land_end, starts[i] + float(steps[i].get("duration", 0.0)))
				var still: float = AnimationSteps.still_time(steps)
				for i in range(steps.size()):
					var t2: String = String(steps[i].type)
					if starts[i] + float(steps[i].get("duration", 0.0)) > land_end + 0.001 and not LANDERS.has(t2) and t2 != "debris" and t2 != "cart_roll_off" and t2 != "cart_free":
						tail_types[t2] = true
				var tail: float = maxf(0.0, still - land_end)
				var tail_after: float = maxf(0.0, AnimationSteps.input_open_time(steps) - land_end)
				var pb: Dictionary = PB.of_move(m)
				var live_worst: float = 0.0
				for c in (pb.live_by_cell as Dictionary):
					live_worst = maxf(live_worst, float(pb.live_by_cell[c]))
				var row: Dictionary = {"bare": float(pb.worst), "live": live_worst, "still2": float(m.m.still2), "total": float(m.m.total), "tail": tail, "tail_after": tail_after, "tag": "L%d s%d m%d" % [level, sd, int(m.move)]}
				for g in ["all", "L%d" % level] + (["staircase"] if falls >= 3 else []):
					if not groups.has(g):
						groups[g] = []
					(groups[g] as Array).append(row)
				tails.append(tail)
				for tt in tail_types:
					tails_by_type[tt] = int(tails_by_type.get(tt, 0)) + (1 if tail > 0.05 else 0)
	var lines: Array[String] = ["# v2 hang probe: levels %s, seeds 1-%d, %d moves each, non-win moves only" % [str(levels), seeds, moves_n]]
	lines.append("# bare = longest empty cell by picture (held pictures count as drawn); live = same by live pictures only; still2 = longest strict no-motion gap; tail = plan end minus last landing (input is held back this long)")
	for g in groups:
		var rows: Array = groups[g]
		var wb: Dictionary = {"bare": -1.0}
		var wl: float = 0.0
		var ws: Dictionary = {"still2": -1.0}
		var wt: Dictionary = {"tail": -1.0}
		var sum_tail: float = 0.0
		var sum_after: float = 0.0
		var over_after: int = 0
		var worst_after: float = 0.0
		var over_tail: int = 0
		for r in rows:
			if float(r.bare) > float(wb.bare): wb = r
			wl = maxf(wl, float(r.live))
			if float(r.still2) > float(ws.still2): ws = r
			if float(r.tail) > float(wt.tail): wt = r
			sum_tail += float(r.tail)
			sum_after += float(r.tail_after)
			worst_after = maxf(worst_after, float(r.tail_after))
			if float(r.tail_after) > 0.15: over_after += 1
			if float(r.tail) > 0.15: over_tail += 1
		lines.append("ROW %-9s moves %4d | longest empty by picture %.3f s (%s) | by live picture %.3f s | longest no-motion gap %.3f s (%s) | tail BEFORE mean %.3f s, longest %.3f s (%s), over 0.15 s: %d | tail AFTER mean %.3f s, longest %.3f s, over 0.15 s: %d" % [g, rows.size(), float(wb.bare), String(wb.get("tag", "")), wl, float(ws.still2), String(ws.get("tag", "")), sum_tail / maxf(1.0, float(rows.size())), float(wt.tail), String(wt.get("tag", "")), over_tail, sum_after / maxf(1.0, float(rows.size())), worst_after, over_after])
	lines.append("TAIL step types present after the last landing (moves with tail over 0.05 s): %s" % str(tails_by_type))
	for l in lines:
		print(l)
	if out_path != "":
		var f: FileAccess = FileAccess.open(out_path, FileAccess.WRITE)
		f.store_string("\n".join(lines) + "\n")
		f.close()
	quit()
