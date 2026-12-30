# Prints the plan steps (type, start, key fields) of one bot move plus why FallFlow kept the old structure. Run: -s res://tools/timing/ir337_why.gd -- 25 1 8
# Check: prints one line per step and the why_not list.
extends SceneTree
const FP := preload("res://tests/helpers/fuzz_plan.gd")
const FR := preload("res://tests/helpers/fall_records.gd")

func _initialize() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	FallFlow.why_not.clear()
	var moves: Array[Dictionary] = FP.run(int(a[0]), int(a[1]), 20)
	print("WHY ", FallFlow.why_not)
	for m in moves:
		if int(m.move) == int(a[2]):
			var st: Array[float] = AnimationSteps.start_times(m.steps)
			for i in range(m.steps.size()):
				var s: Dictionary = m.steps[i]
				var line: String = "%2d %-14s %.3f" % [i, s.type, st[i]]
				if s.type == "fall":
					line += " moves=%s md=%s at=%s ft=%s mt=%s" % [s.moves, s.get("move_delays", {}), s.get("at", "-"), s.get("fall_time", "-"), s.get("move_times", {})]
				elif s.type == "clear":
					line += " cells=%s delays=%s" % [s.cells, s.get("delays", [])]
				elif s.type == "spawn":
					var cs: Array = []
					for p in s.pieces: cs.append(p.cell)
					line += " cells=%s cd=%s" % [cs, s.get("cell_delays", {})]
				else:
					line += " " + str(s).substr(0, 140)
				print(line)
			for r in FR.records(m.steps):
				print("REC st%d %s>%s legs=%s %.3f-%.3f refill=%s" % [r.stage, r.from, r.to, r.legs, r.start, r.end, r.refill])
	quit(0)
