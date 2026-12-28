# Lists every falling or spawning piece of a combo plan whose start is not within 0..1/60 s of the pop it waits for (IR-224 / IR-131), using the test's own metric.
# Usage: "$GODOT_BIN" --headless --path . -s res://tools/timing/fall_pop_probe.gd -- orb_rocket [step indexes to print, like 7,8]
# Check: prints one line per violator, then DONE.
extends SceneTree

const JM := preload("res://tests/helpers/juice_moves.gd")
const P := preload("res://tests/helpers/p2p4.gd")


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var id: String = args[0] if not args.is_empty() else "orb_rocket"
	var r: Dictionary = JM.run(id)
	var steps: Array = r.steps
	var st: Array[float] = AnimationSteps.start_times(steps)
	var sv: Dictionary = P.start_versus_pop(steps)
	for v in sv.violators:
		if float(v.delta) > 1.0 / 60.0 + 0.0001 or float(v.delta) < -0.0001:
			var held: bool = false
			for c in P.falling_pieces(steps):
				if String(c.what) == String(v.what) and absf(float(c.start) - float(v.start)) < 0.0001:
					for cell in c.path:
						var fr: float = AnimationSteps.cell_free_at(steps, cell)
						if AnimationSteps.special_visible_at(steps, cell, float(v.start)) or AnimationSteps.special_visible_at(steps, cell, float(v.pop)):
							held = true
						if fr > float(v.pop) and fr <= float(v.start) + 0.0001:
							held = true
			print("BAD %s start %.4f pop %.4f delta %+.4f %s" % [v.what, v.start, v.pop, v.delta, "HELD(IR-140)" if held else ""])
	print("checked ", sv.checked)
	if args.size() > 1:
		for i in range(steps.size()):
			var s: Dictionary = steps[i]
			print("STEP %d %s start %.3f dur %.3f with %s off %s %s" % [i, s.type, st[i], float(s.get("duration", 0.0)), s.get("with"), s.get("offset"), str(s.get("cells", s.get("name", "")))])
		for k in args[1].split(","):
			print("DETAIL ", k, " ", steps[int(k)])
	if args.size() > 2:
		var want: Vector2i = Vector2i(int(args[2].split(":")[0]), int(args[2].split(":")[1]))
		for pc in P.falling_pieces(steps):
			if pc.to == want:
				print("PIECE ", pc.what, " start %.4f land %s" % [pc.start, str(pc.get("land"))])
		print("POPS ", P.pop_starts(steps, want))
	print("DONE")
	quit(0)
