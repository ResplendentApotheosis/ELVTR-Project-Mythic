# Prints every key of the steps of type given as the first argument (default fall) of the 3-Rocket finale plan. Check: prints dictionaries.
extends SceneTree

const PA := preload("res://tests/helpers/picture_api.gd")
const BB := preload("res://tests/helpers/board_builder.gd")


func _initialize() -> void:
	var want: String = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "fall"
	var p: Dictionary = PA.finale_plan(func() -> BoardModel:
		var b: BoardModel = BB.blank(9, 9, 1)
		b.palette = BB.spread_palette()
		b.moves = 1
		return b, ["rocket_row"], [Vector2i(4, 6)])
	var st: Array[float] = AnimationSteps.start_times(p.steps)
	for i in range(p.steps.size()):
		var s: Dictionary = p.steps[i]
		if String(s.type) != want:
			continue
		var copy: Dictionary = s.duplicate()
		for k in ["moves", "grid", "pieces"]:
			if copy.has(k):
				copy[k] = "<%d>" % (copy[k] as Variant).size()
		print("#%d start %.3f %s" % [i, st[i], str(copy).substr(0, 900)])
	quit()
