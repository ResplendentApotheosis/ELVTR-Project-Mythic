# Scratch: fall records into/through a cell. Usage: -s res://tools/timing/pb_recs.gd -- level seed move cx cy
extends SceneTree
const PB := preload("res://tests/helpers/picture_bare.gd")
func _initialize() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var m: Dictionary = PB.move_of(int(a[0]), int(a[1]), int(a[2]))
	var c: Vector2i = Vector2i(int(a[3]), int(a[4]))
	for r in AnimationSteps.piece_moves(m.steps):
		if r.to == c or r.from == c or (r.legs as Array).has(c):
			print("REC step=%d refill=%s %s>%s legs=%s %.3f-%.3f" % [r.step, str(r.refill), str(r.from), str(r.to), str(r.legs), float(r.start), float(r.end)])
	var st: Array[float] = AnimationSteps.start_times(m.steps)
	for i in range(m.steps.size()):
		var s: Dictionary = m.steps[i]
		if s.has("cells") and (s.cells as Array).has(c):
			print("STEP #%d %s %.3f cells has it; delays=%s" % [i, s.type, st[i], str(s.get("delays", []))])
	quit(0)
