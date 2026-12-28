# Prints the lantern pictures drawn at a few plan times. Run: godot --headless --path . -s res://tools/timing/lantern_probe2.gd -- <hp> <colour> <match colour>
extends SceneTree

const L := preload("res://tests/helpers/lantern_v2.gd")


func _init() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var r: Dictionary = L.play(L.board_with([[4, 4, int(a[0]), a[1]]]), a[2])
	var st: Array[float] = AnimationSteps.start_times(L._typed(r.steps))
	for i in range(r.steps.size()):
		print(i, " ", r.steps[i].type, " ", st[i], " ", r.steps[i].get("fade_delay", ""))
	var t: float = 0.0
	while t < 0.9:
		var pics: Array = PictureTimeline.obstacle_pictures_at(r.steps, t, r.obstacles)
		var line: String = ""
		for p in pics:
			if String(p.key).begins_with("OB08"):
				line += " %s@%.2f(%s)" % [p.key, p.alpha, p.role]
		for p in PictureTimeline.lantern_floats_at(r.steps, t):
			line += " FLOAT %s a%.2f rise%.2f" % [p.key, p.alpha, p.rise_cells]
		print("t=%.2f%s" % [t, line])
		t += 0.04
	quit()
