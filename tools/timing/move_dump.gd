# Prints the plan of one bot move: step, type, name, start, duration, with, at, cells/moves. Usage: -s res://tools/timing/move_dump.gd -- <level> <seed> <move> [detail step indexes]
# Check: prints one line per step.
extends SceneTree

const PB := preload("res://tests/helpers/picture_bare.gd")


func _initialize() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var m: Dictionary = PB.move_of(int(a[0]), int(a[1]), int(a[2]))
	var st: Array[float] = AnimationSteps.start_times(m.steps)
	for i in range(m.steps.size()):
		var s: Dictionary = m.steps[i]
		var what: String = ""
		if s.has("moves"):
			var parts: Array[String] = []
			for mv in s.moves:
				if mv["from"] != mv["to"]:
					parts.append("%d,%d>%d,%d" % [mv["from"].x, mv["from"].y, mv["to"].x, mv["to"].y])
			what = " ".join(parts)
		elif s.has("pieces"):
			var parts2: Array[String] = []
			for p in s.pieces:
				parts2.append("%d,%d" % [p.cell.x, p.cell.y])
			what = "new " + " ".join(parts2)
		elif s.has("cells"):
			what = str(s.cells)
		elif s.has("cell"):
			what = str(s.cell)
		print("S%02d %-14s %-14s st %.3f dur %.3f with %s at %s rule %s %s" % [i, s.type, s.get("name", ""), st[i], float(s.get("duration", 0.0)), s.get("with", "-"), s.get("at", "-"), s.get("hold_rule", ""), what.substr(0, 150)])
	if a.size() > 3:
		for k in a[3].split(","):
			print("DETAIL ", k, " ", m.steps[int(k)])
	quit()
