# Lists the pictures near one cell at given times of one bot move. Run: -s res://tools/timing/ir337_pics.gd -- L S M x y t1 t2 ...
# Check: prints picture cell, scale, key and flags.
extends SceneTree
const FP := preload("res://tests/helpers/fuzz_plan.gd")
func _initialize() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var c: Vector2 = Vector2(float(a[3]), float(a[4]))
	for m in FP.run(int(a[0]), int(a[1]), 20):
		if int(m.move) != int(a[2]):
			continue
		for i in range(5, a.size()):
			var t: float = float(a[i])
			print("t=%.3f" % t)
			for pic in PictureTimeline.all_pictures_at(m.steps, t, m.before):
				if (pic.cell as Vector2).distance_to(c) < 1.2:
					print("   ", pic)
	quit(0)
