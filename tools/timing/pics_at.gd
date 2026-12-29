# Prints the pictures that overlap one cell at a list of times: -- <level> <seed> <move> <x> <y> <t0> <t1> <step>. Check: -s res://tools/timing/pics_at.gd -- 30 4 8 6 3 0.2 0.8 0.04
extends SceneTree

const FP := preload("res://tests/helpers/fuzz_plan.gd")


func _initialize() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var c: Vector2i = Vector2i(int(a[3]), int(a[4]))
	for m in FP.run(int(a[0]), int(a[1]), int(a[2])):
		if int(m.move) != int(a[2]):
			continue
		var t: float = float(a[5])
		while t <= float(a[6]):
			var line: String = "t=%.3f" % t
			for p in PictureTimeline.all_pictures_at(m.steps, t, m.before):
				if FP.overlap(p.cell, c) > 0.05:
					line += " | cell=(%.2f,%.2f) ov=%.2f %s" % [p.cell.x, p.cell.y, FP.overlap(p.cell, c), str(p.get("look", p.get("kind", "")))]
			print(line)
			t += float(a[7])
	quit()
