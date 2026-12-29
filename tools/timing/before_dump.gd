# Prints the piece grid before one bot move (level, seed, move) as rows. Run: -s res://tools/timing/before_dump.gd -- <level> <seed> <move>
# Check: nine rows of kind letters.
extends SceneTree

const FP := preload("res://tools/timing/fuzz_debug.gd")


func _initialize() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	for m in FP.run(int(a[0]), int(a[1]), int(a[2])):
		if int(m.move) != int(a[2]):
			continue
		for y in range(9):
			var row: String = ""
			for x in range(9):
				var c: Vector2i = Vector2i(x, y)
				row += (String(m.before[c].color) + String(m.before[c].kind).substr(0, 1) if m.before.has(c) else "--") + " "
			print(row)
	quit()
