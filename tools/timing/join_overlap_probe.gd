# Probe for test_stuck_moments_ir292 S14: prints the piece-move records of columns 3 and 5 around 1.2 s with their carry, for L31 at move 18.
# Run: -s res://tools/timing/join_overlap_probe.gd. Check: prints REC rows.
extends SceneTree

const ST := preload("res://tests/helpers/stuck.gd")


func _initialize() -> void:
	var r: Dictionary = ST.position(31, 18, "cascade")
	var st: Array[float] = AnimationSteps.start_times(r.steps)
	for i in range(r.steps.size()):
		var s: Dictionary = r.steps[i]
		if ["fall", "spawn", "clear", "fire"].has(String(s.type)) and st[i] > 0.5 and st[i] < 1.6:
			print("STEP %2d %-8s t=%.3f dur=%.3f with=%s off=%s cd=%s md=%s mt=%s" % [i, s.type, st[i], float(s.get("duration", 0)), s.get("with", "-"), s.get("offset", "-"), s.get("column_delays", "-"), s.get("move_delays", "-"), s.get("move_times", "-")])
	for rc in AnimationSteps.piece_moves(r.steps):
		if int(rc.to.x) == 3 and float(rc.end) > 0.6 and float(rc.start) < 1.6:
			print("REC ", rc)
	var t: float = 1.1
	while t < 1.25:
		var s2: String = ""
		for p in PictureTimeline.all_pictures_at(r.steps, t, r.before):
			if absf((p.cell as Vector2).x - 3.0) < 0.5 and String(p.layer) != "fading":
				s2 += " [%s %s %s y=%.3f]" % [p.kind, p.color, p.layer, (p.cell as Vector2).y]
		print("T %.3f%s" % [t, s2])
		t += 0.0167
	quit()
