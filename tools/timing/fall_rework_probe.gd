# Fall rework probe (IR-336 to IR-339): over levels x seeds, measures the longest empty cell from AnimationSteps.piece_moves (the true path of every piece, one record each)
# and from the old step-based helper (FuzzPlan.measure, which reads each fall step's single fall_time and so over-counts a stage whose pieces take different times).
# Prints the moves over 0.50 s, the counts over 0.29 s and 0.50 s, and why a stage kept the older structure.
# Check: godot --headless --path . -s res://tools/timing/fall_rework_probe.gd -- 17 18 25 30 35   (win moves and lantern cells are listed but not counted)
extends SceneTree

const FP := preload("res://tests/helpers/fuzz_plan.gd")


## Longest time a cleared cell stays empty, from its pop start to the first moment a moving piece covers more than a quarter of it (cell -> seconds).
func _empties(m: Dictionary) -> Dictionary:
	var steps: Array[Dictionary] = m.steps
	var starts: Array[float] = AnimationSteps.start_times(steps)
	var recs: Array[Dictionary] = AnimationSteps.piece_moves(steps)
	var out: Dictionary = {}
	for i in range(steps.size()):
		if String(steps[i].type) != "clear" or bool(steps[i].get("skip_pop", false)):
			continue
		var delays: Array = steps[i].get("delays", [])
		for k in range(steps[i].cells.size()):
			var c: Vector2i = steps[i].cells[k]
			if (steps[i].get("lifted", []) as Array).has(c) or not BoardSnapshot.piece_grid(m.after_board).has(c):
				continue
			var t0: float = starts[i] + (float(delays[k]) if k < delays.size() else 0.0)
			# the stage this cell is filled in: the first record that arrives over it at or after the pop
			var best: float = INF
			for r in recs:
				if float(r.end) < t0 - 0.0001:
					continue
				var t: float = maxf(t0, float(r.start))
				while t <= float(r.end) + 0.0001:
					var u: float = clampf((t - float(r.start)) / maxf(float(r.end) - float(r.start), 0.0001), 0.0, 1.0)
					var p: Vector2 = FallFlow.path_point(r.legs, u * u)
					if maxf(0.0, 1.0 - absf(p.x - c.x)) * maxf(0.0, 1.0 - absf(p.y - c.y)) > 0.25:
						best = minf(best, t)
						break
					t += 0.005
			# a special made in the cell fills it from its first frame
			for j in range(steps.size()):
				if String(steps[j].type) == "special" and steps[j].get("cell", Vector2i(-1, -1)) == c and starts[j] >= t0 - 0.001:
					best = minf(best, starts[j])
			if best < INF:
				out[c] = maxf(float(out.get(c, 0.0)), best - t0)
	return out


func _initialize() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var levels: Array = [2, 3, 6, 10, 15, 17, 18, 20, 21, 25, 30, 35]
	if a.size() > 0:
		levels = []
		for x in a:
			levels.append(int(x))
	FallFlow.why_not.clear()
	var total: int = 0
	var over29: int = 0
	var over50: int = 0
	var helper50: int = 0
	var worst: float = 0.0
	var worst_tag: String = ""
	var worst_still: float = 0.0
	var worst_still_tag: String = ""
	var lines: Array[String] = []
	for level in levels:
		for seed_value in range(1, 9):
			for m in FP.run(level, seed_value, 60):
				total += 1
				var lamp: bool = false
				for s0 in m.steps:
					if String(s0.type) == "light_up":
						lamp = true
				var e: Dictionary = _empties(m)
				var longest: float = 0.0
				var at: Vector2i = Vector2i(-1, -1)
				for c in e:
					if float(e[c]) > longest:
						longest = float(e[c])
						at = c
				if float(m.m.empty) >= 0.5 and not bool(m.win):
					helper50 += 1
				if bool(m.win) or lamp:
					continue
				if longest > 0.2905:
					over29 += 1
				if longest >= 0.5:
					over50 += 1
					lines.append("L%d s%d m%d empty %.3f at %s" % [level, seed_value, m.move, longest, str(at)])
				if longest > worst:
					worst = longest
					worst_tag = "L%d s%d m%d at %s" % [level, seed_value, m.move, str(at)]
				if float(m.m.still) > worst_still:
					worst_still = float(m.m.still)
					worst_still_tag = "L%d s%d m%d" % [level, seed_value, m.move]
	for l in lines:
		print(l)
	var why: Dictionary = {}
	for r in FallFlow.why_not:
		why[r] = int(why.get(r, 0)) + 1
	print("levels %s: moves %d (win and lantern moves not counted), over 0.29 s: %d, over 0.50 s: %d, longest %.3f (%s); longest nothing-moves gap %.3f (%s); old helper over 0.50 s: %d; stages that kept the old structure: %s" % [str(levels), total, over29, over50, worst, worst_tag, worst_still, worst_still_tag, helper50, str(why)])
	quit()
