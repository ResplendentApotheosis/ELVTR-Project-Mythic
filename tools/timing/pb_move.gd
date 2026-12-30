# Prints one fuzz move: its steps (start-end, moves, cells) and the cells that no picture covers for 0.30 s or more (PictureTimeline reading, IR-352).
# Usage: godot --headless --path . -s res://tools/timing/pb_move.gd -- <level> <seed> <move> [nosteps]
# Check: a step table, then "BARE" rows (cell, from, length).
extends SceneTree

const PB := preload("res://tests/helpers/picture_bare.gd")
const R3 := preload("res://tests/helpers/round3.gd")


func _initialize() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var m: Dictionary = PB.move_of(int(a[0]), int(a[1]), int(a[2]))
	if m.is_empty():
		print("no such move")
		quit()
		return
	var steps: Array = m.steps
	var st: Array[float] = R3.starts(steps)
	if a.size() < 4:
		for i in range(steps.size()):
			var s: Dictionary = steps[i]
			var extra: String = ""
			if s.has("with"): extra += " with#%d+%.3f" % [int(s.with), float(s.get("offset", 0.0))]
			if s.has("at"): extra += " at %.3f" % float(s.at)
			if s.has("fall_time"): extra += " ft=%.3f" % float(s.fall_time)
			if s.has("move_delays"): extra += " md=" + str(s.move_delays)
			if s.has("column_delays"): extra += " cd=" + str(s.column_delays)
			if s.has("delays") and not bool(s.get("blast", false)): extra += " delays=" + str(s.delays)
			if s.has("moves"): extra += " mv=" + str((s.moves as Array).map(func(mm: Dictionary) -> String: return "%s>%s" % [mm["from"], mm["to"]]))
			if s.has("cell"): extra += " cell=" + str(s.cell)
			if s.has("target"): extra += " target=" + str(s.target)
			if s.has("cells") and (s.cells as Array).size() < 12: extra += " cells=" + str(s.cells)
			if s.has("name"): extra += " name=" + String(s.name)
			if s.has("hold_rule"): extra += " hold=" + String(s.hold_rule)
			print("#%-2d %-14s %.3f-%.3f %s%s" % [i, s.type, st[i], st[i] + float(s.get("duration", 0.0)), "" if s.get("blocks", true) else "nb", extra])
	if a.size() >= 4 and a[3] == "ev":
		for e in m.events:
			print("EV %s kind=%s cell=%s cells=%s %s" % [e.type, e.kind, str(e.cell), str((e.cells as Array).slice(0, 12)), str(e.data).substr(0, int(a[4]) if a.size() > 4 else 200)])
	var r: Dictionary = PB.of_move(m)
	print("plan %.3f worst bare %.2f at %s from %.2f; tracker empty %.2f" % [AnimationSteps.total_duration(steps), r.worst, str(r.cell), r.from, float(m.m.empty)])
	for run in r.runs:
		if float(run.len) >= 0.30:
			print("BARE %s from %.2f len %.2f" % [str(run.cell), run.from, run.len])
	quit()
