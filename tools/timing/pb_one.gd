# Scratch: prints the plan steps of one fuzz move and its bare runs by picture (PB.measure). Usage: -s res://tools/timing/pb_one.gd -- <level> <seed> <move> [nosteps]
extends SceneTree

const PB := preload("res://tests/helpers/picture_bare.gd")


func _initialize() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var m: Dictionary = PB.move_of(int(a[0]), int(a[1]), int(a[2]))
	if m.is_empty():
		print("no such move")
		quit(0)
		return
	var st: Array[float] = AnimationSteps.start_times(m.steps)
	print("total=%.3f" % AnimationSteps.total_duration(m.steps))
	if a.size() < 4:
		for i in range(m.steps.size()):
			var s: Dictionary = m.steps[i]
			var ex: String = ""
			for k in ["name", "hold_rule", "cell", "from", "with", "at", "delays", "kind", "reason", "depends_on", "cause", "set_off_by"]:
				if s.has(k): ex += " %s=%s" % [k, str(s[k])]
			if s.has("moves"): ex += " mv=" + str((s.moves as Array).map(func(x: Dictionary) -> String: return "%s>%s" % [x["from"], x["to"]]))
			if s.has("cells"): ex += " cells=%s" % str(s.cells)
			print("#%-2d %-14s %.3f-%.3f%s%s" % [i, s.type, st[i], st[i] + float(s.get("duration", 0.0)), "" if s.get("blocks", true) else " nb", ex.substr(0, 230)])
	var pb: Dictionary = PB.of_move(m)
	for r in pb.runs:
		if float(r.len) >= 0.2:
			print("BARE %s %.2f-%.2f len %.2f" % [str(r.cell), float(r.from), float(r.end), float(r.len)])
	print("worst %.2f at %s" % [float(pb.worst), str(pb.cell)])
	quit(0)
