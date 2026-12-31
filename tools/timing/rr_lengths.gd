# Probe: longest Rocket + Rocket plan (seconds) over plain 9x9 seeds 1..20 (horizontal and vertical swaps at several cells) and level 36's ten pairs x seeds 1..8. Compares with the 2.5 s * 1.15 move cap.
# Usage: -s res://tools/timing/rr_lengths.gd. Check: prints "longest ..." lines.
extends SceneTree

const RC := preload("res://tests/helpers/rr_cases.gd")

func _initialize() -> void:
	var worst: float = 0.0
	var worst_label: String = ""
	var n: int = 0
	for sd in range(1, 21):
		for pair in [[Vector2i(3, 3), Vector2i(4, 3)], [Vector2i(4, 5), Vector2i(4, 4)], [Vector2i(0, 0), Vector2i(1, 0)], [Vector2i(7, 8), Vector2i(8, 8)], [Vector2i(2, 6), Vector2i(2, 7)]]:
			var c: Dictionary = RC.plain_rr(sd, pair[0], pair[1])
			var d: float = AnimationSteps.total_duration(c.steps)
			n += 1
			if d > worst:
				worst = d
				worst_label = "plain seed %d %s" % [sd, str(pair)]
	print("plain: %d cases, longest %.3f s (%s)" % [n, worst, worst_label])
	var worst2: float = 0.0
	var label2: String = ""
	var n2: int = 0
	for sd in range(1, 21):
		for pair in RC.PAIRS:
			var c2: Dictionary = RC.level36_rr(sd, pair)
			if c2.is_empty():
				continue
			n2 += 1
			var d2: float = AnimationSteps.total_duration(c2.steps)
			if d2 > worst2:
				worst2 = d2
				label2 = "l36 seed %d %s" % [sd, str(pair)]
	print("level 36: %d cases, longest %.3f s (%s)" % [n2, worst2, label2])
	print("cap 2.5 s * 1.15 = %.3f s" % AnimationSteps.MOVE_PLAN_CAP)
	quit(0)
