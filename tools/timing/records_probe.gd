# Prints the IR-337 fall records of one bot move that end in a cell. Usage: -s res://tools/timing/records_probe.gd -- <level> <seed> <move> <x>:<y>
# Check: prints one line per record.
extends SceneTree

const PB := preload("res://tests/helpers/picture_bare.gd")
const FR := preload("res://tests/helpers/fall_records.gd")


func _initialize() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var m: Dictionary = PB.move_of(int(a[0]), int(a[1]), int(a[2]))
	var want: Vector2i = Vector2i(int(a[3].split(":")[0]), int(a[3].split(":")[1]))
	for r in FR.records(m.steps):
		if r.to == want or (r.legs as Array).has(want):
			print("REC step %d stage %d from %s to %s start %.3f end %.3f legs %s" % [r.step, r.stage, str(r.from), str(r.to), r.start, r.end, str(r.legs)])
	quit()
