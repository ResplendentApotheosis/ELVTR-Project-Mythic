# Prints the plan of one match beside a lantern (event, start, end, cell) so the lantern fade and float timing can be read.
# Run: godot --headless --path . -s res://tools/timing/lantern_probe.gd -- <screen_hp> <lantern colour R|B|G|Y> <match colour>
extends SceneTree

const L := preload("res://tests/helpers/lantern_v2.gd")


func _init() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var hp: int = int(args[0]) if args.size() > 0 else 1
	var col: String = args[1] if args.size() > 1 else "R"
	var m: String = args[2] if args.size() > 2 else "R"
	var r: Dictionary = L.play(L.board_with([[4, 4, hp, col]]), m)
	var st: Array[float] = AnimationSteps.start_times(L._typed(r.steps))
	for i in range(r.steps.size()):
		var s: Dictionary = r.steps[i]
		print("%2d %-14s start %.3f end %.3f cell %s blocks %s lead %s fade_delay %s" % [i, s.type, st[i], st[i] + float(s.get("duration", 0.0)), s.get("cell", ""), s.get("blocks", true), s.get("lead", ""), s.get("fade_delay", "")])
	print("total ", AnimationSteps.total_duration(r.steps))
	quit()
