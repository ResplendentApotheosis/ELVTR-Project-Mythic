# Scratch: prints the plan steps of one fuzz move and every cell empty over 0.4 s. Usage: -s res://tools/timing/slow_one.gd -- <level> <seed> <move>
extends SceneTree

const FP := preload("res://tools/timing/fuzz_debug.gd")


func _initialize() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	for m in FP.run(int(a[0]), int(a[1]), int(a[2])):
		if int(m.move) != int(a[2]):
			continue
		var st: Array[float] = AnimationSteps.start_times(m.steps)
		for dd in m.m.detail: print("DETAIL ", dd)
		print("empty=%.3f total=%.3f still2=%.2f@%.2f" % [float(m.m.empty), float(m.m.total), float(m.m.still2), float(m.m.still2_at)])
		for e in []:
			print("  EV ", e.type, " ", e.kind, " ", e.cell, " ", e.cells.size() if e.cells.size() > 1 else "", " ", e.data if e.data.size() < 4 else "")
		for i in range(m.steps.size()):
			var s: Dictionary = m.steps[i]
			var ex: String = ""
			for k in ["name", "hold_rule", "cell", "from", "with", "at", "delays", "column_delays", "move_delays", "fall_time", "kind", "reason", "finale"]:
				if s.has(k): ex += " %s=%s" % [k, str(s[k])]
			if s.has("moves"): ex += " mv=" + str((s.moves as Array).map(func(x: Dictionary) -> String: return "%s>%s" % [x["from"], x["to"]]))
			if s.has("cells"): ex += " cells=%s" % str(s.cells)
			print("#%-2d %-14s %.2f-%.2f%s%s" % [i, s.type, st[i], st[i] + float(s.get("duration", 0.0)), "" if s.get("blocks", true) else " nb", ex.substr(0, 110)])
		var run: Dictionary = {}
		var tm: float = 0.0
		var total: float = AnimationSteps.total_duration(m.steps)
		while tm <= total:
			var pics: Array = PictureTimeline.all_pictures_at(m.steps, tm, m.before)
			for y in range(9):
				for x in range(9):
					var c: Vector2i = Vector2i(x, y)
					var covered: bool = false
					for p in pics:
						if FP.overlap(p.cell, c) > 0.25:
							covered = true
							break
					if not covered:
						if not run.has(c): run[c] = tm
					elif run.has(c):
						if tm - float(run[c]) > 0.4: print("EMPTY %s %.2f-%.2f (%.2f)" % [c, float(run[c]), tm, tm - float(run[c])])
						run.erase(c)
			tm += 0.02
		for c in run:
			if total - float(run[c]) > 0.4: print("EMPTY-till-end %s from %.2f" % [c, float(run[c])])
	quit(0)
