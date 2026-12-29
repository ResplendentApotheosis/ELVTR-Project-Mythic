# Prints the pictures of the touched Firecracker's cell frame by frame during its bounce. Run: -s res://tools/timing/bounce_frames.gd
# Check: rows of t, layer, cell offset.
extends SceneTree

const R3 := preload("res://tests/helpers/round3.gd")


func _initialize() -> void:
	var r: Dictionary = R3.play(R3.builder({"RF": [[4, 4]], "YF": [[5, 4]]}), R3.tap_move(Vector2i(4, 4)))
	for i in r.steps.size():
		if r.steps[i].type == "special_bounce":
			var t: float = float(R3.starts(r.steps)[i])
			print("bounce at ", t, " ", r.steps[i].cell, " dir ", r.steps[i].dir)
			while t < float(R3.starts(r.steps)[i]) + 0.4:
				var line: String = "%.3f" % t
				for p in PictureTimeline.all_pictures_at(r.steps, t, r.before):
					if p.home == r.steps[i].cell:
						line += "  [%s %s %s %s h=%s]" % [p.kind, p.layer, p.cell, p.scale, p.hidden]
				print(line)
				t += 1.0 / 60.0
	quit()
