# Probe: dumps the plan of a Rocket + Rocket swap (plain 9x9 or level 36) with start times, and the Rocket/mark pictures per frame.
# Usage: -s res://tools/timing/rr_dump.gd -- [plain|l36] [seed] [pics]
extends SceneTree

const RC := preload("res://tests/helpers/rr_cases.gd")

func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var mode: String = args[0] if args.size() > 0 else "plain"
	var sd: int = int(args[1]) if args.size() > 1 else 1
	var pics: bool = args.size() > 2 and args[2] == "pics"
	var c: Dictionary = RC.plain_rr(sd, Vector2i(3, 3), Vector2i(4, 3)) if mode == "plain" else RC.level36_rr(sd, RC.PAIRS[int(args[3]) if args.size() > 3 else 4])
	for e in c.events:
		print("EV %s cell=%s cells=%s" % [e.type, str(e.cell), str(e.cells).substr(0, 90)])
	var steps: Array = c.steps
	var st: Array[float] = AnimationSteps.start_times(steps)
	for i in range(steps.size()):
		var s: Dictionary = steps[i]
		print("#%d %s %s %.3f+%.3f cell=%s dir=%s at=%s with=%s" % [i, s.type, s.get("name", ""), st[i], float(s.get("duration", 0)), str(s.get("cell", "")), str(s.get("direction", "")), str(s.get("at", "-")), str(s.get("with", "-"))])
	print("total %.3f" % AnimationSteps.total_duration(steps))
	if pics:
		var t: float = 0.0
		while t < 0.7:
			var line: Array = []
			for p in PictureTimeline.all_pictures_at(steps, t, c.before):
				if String(p.kind).begins_with("rocket"):
					line.append("%s %s %s" % [p.id, p.kind, p.cell])
			print("%.3f %s" % [t, str(line)])
			t += 1.0 / 60.0
	quit(0)
