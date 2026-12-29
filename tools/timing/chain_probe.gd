# Prints the plan of fuzz case 198 of the chain-start test (steps with start, duration, depends_on, cause_done). Run: -s res://tools/timing/chain_probe.gd
extends SceneTree

const R8 := preload("res://tests/helpers/round8.gd")
const R3 := preload("res://tests/helpers/round3.gd")


func _initialize() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var c: Dictionary = R8.fuzz_case(int(a[0]))
	var r: Dictionary = R3.play(c.build, c.move)
	var st: Array[float] = AnimationSteps.start_times(r.steps)
	for i in range(r.steps.size()):
		var s: Dictionary = r.steps[i]
		print("#%-2d %-14s %s %.3f dur=%.3f dep=%s cd=%s with=%s off=%s cell=%s" % [i, s.type, s.get("name", ""), st[i], float(s.get("duration", 0)), s.get("depends_on", -1), s.get("cause_done", "-"), s.get("with", "-"), s.get("offset", "-"), s.get("cell", "")])
	quit()
