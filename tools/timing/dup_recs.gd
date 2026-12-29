# Lists piece records that continue each other inside one stage (record A ends where record B starts): -- <level> <seed> <move>. Check: -s res://tools/timing/dup_recs.gd -- 25 4 12
extends SceneTree

const FP := preload("res://tests/helpers/fuzz_plan.gd")


func _initialize() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	for m in FP.run(int(a[0]), int(a[1]), int(a[2])):
		if int(m.move) != int(a[2]):
			continue
		var recs: Array[Dictionary] = AnimationSteps.piece_moves(m.steps)
		for r in recs:
			for q in recs:
				if q.stage == r.stage and q.from == r.to and q != r:
					print("PAIR stage %d: step %d %s>%s %.3f-%.3f  then step %d %s>%s %.3f-%.3f" % [r.stage, r.step, str(r.from), str(r.to), r.start, r.end, q.step, str(q.from), str(q.to), q.start, q.end])
		var st: Array[float] = AnimationSteps.start_times(m.steps)
		for i in range(m.steps.size()):
			var s: Dictionary = m.steps[i]
			if ["fall", "spawn", "clear"].has(String(s.type)):
				print("#%d %s start %.3f with=%s moves=%s" % [i, s.type, st[i], str(s.get("with", "-")), str((s.get("moves", s.get("pieces", s.get("cells", []))) as Array).size())])
	quit()
