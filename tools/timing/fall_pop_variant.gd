# The IR-224 start-versus-pop metric of tests/helpers/p2p4.gd with ONE change: a pop counts as "refilled" as soon as a piece has STARTED to enter the cell (its start is between the pop and the piece's start), not only when it has landed.
# Usage: "$GODOT_BIN" --headless --path . -s res://tools/timing/fall_pop_variant.gd -- orb_rocket
# Check: prints the violators of the variant metric, then DONE.
extends SceneTree

const JM := preload("res://tests/helpers/juice_moves.gd")
const P := preload("res://tests/helpers/p2p4.gd")
const FRAME: float = 1.0 / 60.0


func _initialize() -> void:
	var id: String = OS.get_cmdline_user_args()[0]
	var steps: Array = JM.run(id).steps
	var pieces: Array[Dictionary] = P.falling_pieces(steps)
	var n: int = 0
	for pc in pieces:
		var last_p: float = -INF
		for c in pc.path:
			for p in P.pop_starts(steps, c):
				if p > float(pc.start) + FRAME + 0.0001:
					continue
				var refilled: bool = false
				for q in pieces:
					if q != pc and q.to == c and float(q.start) >= p - 0.0001 and float(q.start) <= float(pc.start) + 0.0001:
						refilled = true
						break
				if not refilled:
					last_p = maxf(last_p, p)
		if last_p == -INF:
			continue
		var late: float = float(pc.start) - last_p
		if late > FRAME + 0.0001 or late < -0.0001:
			n += 1
			print("BAD %s start %.4f pop %.4f delta %+.4f" % [pc.what, pc.start, last_p, late])
	print("variant violators: ", n)
	print("DONE")
	quit(0)
