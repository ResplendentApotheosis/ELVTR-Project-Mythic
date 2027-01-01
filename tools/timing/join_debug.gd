# Prints the plan steps (time, moves, move_times, move_carry, spawn pieces) of one Level 1 move between two plan times. Usage: godot --headless --path . -s res://tools/timing/join_debug.gd -- <seed> <move> <from s> <to s>
extends SceneTree

const PB := preload("res://tests/helpers/picture_bare.gd")


func _initialize() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var m: Dictionary = PB.move_of(int(a[4]) if a.size() > 4 else 1, int(a[0]), int(a[1]))
	var steps: Array = m.steps
	var st: Array[float] = AnimationSteps.start_times(steps)
	var lo: float = float(a[2])
	var hi: float = float(a[3])
	for i in range(steps.size()):
		var s: Dictionary = steps[i]
		if st[i] > hi or st[i] + float(s.get("duration", 0.0)) < lo:
			continue
		var ex: String = ""
		if s.has("move_times"): ex += " mt=" + str(s.move_times)
		if s.has("move_carry"): ex += " carry=" + str((s.move_carry as Dictionary).keys())
		if s.has("move_delays"): ex += " md=" + str(s.move_delays)
		if s.has("cell_delays"): ex += " cd=" + str(s.cell_delays)
		if s.has("cells"): ex += " cells=" + str(s.cells)
		if s.has("at"): ex += " AT"
		if s.has("pieces"): ex += " pcs=" + str((s.pieces as Array).map(func(pp: Dictionary) -> String: return "%s t=%s legs=%s start=%s" % [str(pp.cell), str(pp.get("time", "-")), str(pp.get("legs", "-")), str(pp.get("start", "-"))]))
		if s.has("moves"): ex += " mv=" + str((s.moves as Array).map(func(mm: Dictionary) -> String: return "%s>%s%s" % [mm["from"], mm["to"], "L" if mm.has("legs") else ""]))
		print("#%d %s %.3f-%.3f%s" % [i, s.type, st[i], st[i] + float(s.get("duration", 0.0)), ex])
	quit()
