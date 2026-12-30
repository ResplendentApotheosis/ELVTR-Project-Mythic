# Prints the logic events of one bot move. Usage: -s res://tools/timing/events_probe.gd -- <level> <seed> <move>
# Check: prints one line per event.
extends SceneTree

const PB := preload("res://tests/helpers/picture_bare.gd")


func _initialize() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var m: Dictionary = PB.move_of(int(a[0]), int(a[1]), int(a[2]))
	var i: int = 0
	for e in m.events:
		print("EV %02d %s cells %s data %s" % [i, e.type, str(e.cells).substr(0, 120), str(e.data).substr(0, 300)])
		i += 1
	if a.size() > 3:
		var c: Vector2i = Vector2i(int(a[3].split(":")[0]), int(a[3].split(":")[1]))
		print("BEFORE ", m.before.get(c), " AFTER ", BoardSnapshot.piece_grid(m.after_board).get(c))
	quit()
