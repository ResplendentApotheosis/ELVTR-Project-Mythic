# Why a cell stays empty: prints, for one bot move and one cell, every clear that empties it and every piece path that covers it, with times.
# Check: -s res://tools/timing/cell_why.gd -- <level> <seed> <move> <x> <y>   (e.g. 30 4 8 6 3)
extends SceneTree

const FP := preload("res://tests/helpers/fuzz_plan.gd")


func _initialize() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var c: Vector2i = Vector2i(int(a[3]), int(a[4]))
	for m in FP.run(int(a[0]), int(a[1]), int(a[2])):
		if int(m.move) != int(a[2]):
			continue
		var steps: Array[Dictionary] = m.steps
		var starts: Array[float] = AnimationSteps.start_times(steps)
		print("total %.3f" % AnimationSteps.total_duration(steps))
		for i in range(steps.size()):
			var s: Dictionary = steps[i]
			var t: String = String(s.type)
			if (t == "clear" or t == "fire" or t == "special") and (s.get("cells", []) as Array).has(c):
				var d: float = 0.0
				if s.has("delays"):
					d = float((s.delays as Array)[(s.cells as Array).find(c)]) if (s.cells as Array).find(c) < (s.delays as Array).size() else 0.0
				print("#%d %s covers cell: pop start %.3f (step start %.3f) lifted=%s" % [i, t, starts[i] + d, starts[i], str((s.get("lifted", []) as Array).has(c))])
			elif t == "clear" and false:
				pass
		# the logic's own view: for each clear of the cell, how many other clears happen before a move or refill lands in it
		var evs: Array = m.events
		for q in range(evs.size()):
			var e: BoardEvent = evs[q]
			if e.type == "clear" and e.cells.has(c):
				var between: int = 0
				var filled_at: int = -1
				for r in range(q + 1, evs.size()):
					var e2: BoardEvent = evs[r]
					if e2.type == "clear":
						between += 1
					var hit2: bool = e2.type == "refill" and e2.cells.has(c)
					if e2.type == "fall":
						for mv in e2.data.get("moves", []):
							if mv["to"] == c:
								hit2 = true
					if hit2:
						filled_at = r
						break
				print("LOGIC clear event %d of the cell: filled by event %d, with %d other clear events in between" % [q, filled_at, between])
		var recs: Array[Dictionary] = AnimationSteps.piece_moves(steps)
		for r in recs:
			var hit: bool = false
			for k in range(21):
				var u: float = float(k) / 20.0
				var p: Vector2 = FallFlow.path_point(r.legs, u * u)
				if maxf(0.0, 1.0 - absf(p.x - c.x)) * maxf(0.0, 1.0 - absf(p.y - c.y)) > 0.25:
					hit = true
			if hit or r.to == c:
				print("rec stage %d step %d refill=%s from %s to %s legs=%s %.3f-%.3f" % [r.stage, r.step, str(r.refill), str(r.from), str(r.to), str(r.legs), r.start, r.end])
		var stages: Dictionary = {}
		for i in range(steps.size()):
			if String(steps[i].type) == "clear":
				print("  clear#%d at %.3f n=%d" % [i, starts[i], (steps[i].cells as Array).size()])
	quit()
