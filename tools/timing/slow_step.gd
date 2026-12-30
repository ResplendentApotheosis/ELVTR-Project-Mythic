# Scratch: prints one step of one fuzz move in full. -- <level> <seed> <move> <step#> [<step#>...]
extends SceneTree
const FP := preload("res://tools/timing/fuzz_debug.gd")
func _initialize() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	for m in FP.run(int(a[0]), int(a[1]), int(a[2])):
		if int(m.move) != int(a[2]): continue
		var st: Array[float] = AnimationSteps.start_times(m.steps)
		for k in range(3, a.size()):
			var s: Dictionary = m.steps[int(a[k])]
			print("STEP #", a[k], " start=", st[int(a[k])], " ", s)
	quit(0)
