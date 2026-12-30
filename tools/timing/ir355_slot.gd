# Scratch: PB.drawn_at of the converted slots (1,2),(5,2) in the scripted Orb + Rocket case, 0.50 to 0.62 s. Run: -s res://tools/timing/ir355_slot.gd
extends SceneTree
const R3 := preload("res://tests/helpers/round3.gd")
const OR := preload("res://tests/helpers/orb_rocket.gd")
const PB := preload("res://tests/helpers/picture_bare.gd")

func _initialize() -> void:
	var rk: Dictionary = R3.play(func() -> BoardModel: return OR.board_with_r(OR.SIX_CELLS, OR.COL), R3.swap_move(Vector2i(4, 5), Vector2i(4, 4)))
	var st: Array[float] = AnimationSteps.start_times(rk.steps)
	var tm: float = st[2] + float(rk.steps[2].duration)
	print("T0 conv end %.4f" % tm)
	for i in range(8):
		var d: Dictionary = PB.drawn_at(rk.steps, tm, rk.before)
		print("T %.4f (1,2) all=%s live=%s held=%s | (5,2) all=%s" % [tm, (d.all as Dictionary).has(Vector2i(1, 2)), (d.live as Dictionary).has(Vector2i(1, 2)), d.held.get(Vector2i(1, 2), ""), (d.all as Dictionary).has(Vector2i(5, 2))])
		tm += 0.02
	quit(0)
