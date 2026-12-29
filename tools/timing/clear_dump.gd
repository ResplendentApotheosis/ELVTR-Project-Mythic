# Prints the first steps of one bot move with their cell lists and pop delays: -- <level> <seed> <move> <count>. Check: -s res://tools/timing/clear_dump.gd -- 30 4 8 12
extends SceneTree

const FP := preload("res://tests/helpers/fuzz_plan.gd")


func _initialize() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	for m in FP.run(int(a[0]), int(a[1]), int(a[2])):
		if int(m.move) != int(a[2]):
			continue
		var st: Array[float] = AnimationSteps.start_times(m.steps)
		for ev in m.events:
			print("EV %s" % str(ev.type), " cell=", str(ev.cell), " cells=", str(ev.cells).substr(0, 200), " data=", str(ev.data).substr(0, 300) if ev.type == "fall" else "")
		for i in range(int(a[3])):
			var s: Dictionary = m.steps[i]
			print("#%d %s %.3f dur=%.3f cells=%s delays=%s skip=%s" % [i, s.type, st[i], float(s.get("duration", 0.0)), str(s.get("cells", s.get("cell", ""))).substr(0, 260), str(s.get("delays", [])).substr(0, 200), str(s.get("skip_pop", false))])
	quit()
