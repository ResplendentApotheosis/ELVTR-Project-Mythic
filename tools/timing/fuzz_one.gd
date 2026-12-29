# Prints the plan of one bot move: -- <level> <seed> <move>. Check: run with -s res://tools/timing/fuzz_one.gd -- 10 2 3 (prints steps with start-end and the empty time).
extends SceneTree

const FP := preload("res://tests/helpers/fuzz_plan.gd")


func _initialize() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var moves: Array[Dictionary] = FP.run(int(a[0]), int(a[1]), int(a[2]))
	for m in moves:
		if int(m.move) != int(a[2]):
			continue
		var st: Array[float] = AnimationSteps.start_times(m.steps)
		print("empty=%.3f total=%.3f" % [float(m.m.empty), float(m.m.total)])
		for i in range(m.steps.size()):
			var s: Dictionary = m.steps[i]
			var extra: String = ""
			if s.has("moves"):
				extra += " mv=" + str((s.moves as Array).map(func(x: Dictionary) -> String: return "%s>%s" % [x["from"], x["to"]]))
			if s.has("pieces"):
				extra += " pieces=" + str((s.pieces as Array).map(func(p: Dictionary) -> String: return str(p.cell)))
			if s.has("cell"):
				extra += " cell=%s" % str(s.cell)
			if s.has("cells"):
				extra += " cells=%s" % str(s.cells)
			print("#%-2d %-14s %.3f-%.3f%s%s" % [i, s.type, st[i], st[i] + float(s.get("duration", 0.0)), "" if s.get("blocks", true) else " nb", extra])

		# which cells are empty (no picture overlapping by more than a quarter) and for how long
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
						if not run.has(c):
							run[c] = tm
					elif run.has(c):
						if tm - float(run[c]) > 0.25:
							print("empty %s from %.2f to %.2f" % [c, float(run[c]), tm])
						run.erase(c)
			tm += 0.02
	quit()
