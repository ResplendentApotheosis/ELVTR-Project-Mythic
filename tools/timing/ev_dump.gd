# Prints the events of one bot move of the IR-232 fuzz run (level, seed, move). Run: -s res://tools/timing/ev_dump.gd -- <level> <seed> <move>
# Check: one line per event.
extends SceneTree

const FP := preload("res://tools/timing/fuzz_debug.gd")


func _initialize() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	for m in FP.run(int(a[0]), int(a[1]), int(a[2])):
		if int(m.move) != int(a[2]):
			continue
		for e in m.events:
			print("%s cell=%s cells=%s data=%s" % [e.type, str(e.cell), str(e.cells), str(e.data).substr(0, 900)])
	quit()
