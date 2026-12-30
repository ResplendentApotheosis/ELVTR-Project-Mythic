# Lists the "logic" rows of tools/timing/slow_moves_report.txt with WHY the bare cell stays empty: what fills it in the end (a straight fall, a sideways slide, a refill), when, and the plan step that decides it
# (an obstacle hit, a Crane landing, a Rocket/Orb clear, a cascade clear). For the rules question: the logic leaves the cell empty until that step. Usage: -s res://tools/timing/logic_rows.gd -- [report_path]
# Check: prints one line per logic row and a count per class at the end.
extends SceneTree

const PB := preload("res://tests/helpers/picture_bare.gd")
const FR := preload("res://tests/helpers/fall_records.gd")


func _initialize() -> void:
	var path: String = "res://tools/timing/slow_moves_report.txt"
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() > 0:
		path = args[0]
	var classes: Dictionary = {}
	for line in FileAccess.get_file_as_string(path).split("\n"):
		var c: PackedStringArray = String(line).split("\t")
		if c.size() < 8 or String(c[6]) != "logic":
			continue
		var m: Dictionary = PB.move_of(int(c[0]), int(c[1]), int(c[2]))
		if m.is_empty():
			continue
		var cell_s: PackedStringArray = String(c[5]).split(";")[0].split(",")
		var cell: Vector2i = Vector2i(int(cell_s[0]), int(cell_s[1]))
		var pb: Dictionary = PB.of_move(m)
		var run_end: float = 0.0
		for r in pb.runs:
			if r.cell == cell and float(r.len) >= PB.LIMIT - 0.001:
				run_end = float(r.end)
		var st: Array[float] = AnimationSteps.start_times(m.steps)
		var arrival: Dictionary = {}
		for r in FR.records(m.steps):
			if r.to == cell and float(r.start) <= run_end + 0.03 and float(r.end) >= run_end - 0.03:
				arrival = r
		var kind: String = "no arrival record"
		var before_step: String = ""
		if not arrival.is_empty():
			kind = "refill from the top" if bool(arrival.refill) else ("sideways slide from %s" % str(arrival.from) if (arrival.from as Vector2i).x != cell.x else "straight fall from %s" % str(arrival.from))
			var best: int = -1
			var best_end: float = -1.0
			for i in range(int(arrival.step)):
				var ty: String = String(m.steps[i].type)
				if ["clear", "fire", "hit", "obstacle_cleared", "collect", "wave", "convert", "special", "spin", "light_up", "crane_react"].has(ty):
					var e: float = st[i] + float(m.steps[i].get("duration", 0.0))
					if e > best_end:
						best_end = e
						best = i
			if best >= 0:
				before_step = "%s%s ends %.2f" % [m.steps[best].type, (":" + String(m.steps[best].get("name", ""))) if m.steps[best].has("name") else "", best_end]
		var cls: String = kind.split(" ")[0] + " " + kind.split(" ")[1] if kind.contains(" ") else kind
		var bs: String = before_step.split(" ")[0]
		classes[cls + " <- " + bs] = int(classes.get(cls + " <- " + bs, 0)) + 1
		print("LOGIC L%s s%s m%s cell %s bare %.2f s (until %.2f): %s; decided by %s; arrival start %s" % [c[0], c[1], c[2], str(cell), float(c[4]), run_end, kind, before_step, ("%.2f" % float(arrival.start)) if not arrival.is_empty() else "-"])
	print("CLASSES ", classes)
	quit(0)
