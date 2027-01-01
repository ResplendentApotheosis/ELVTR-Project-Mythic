# Probe for the test_instant_chains_ir169 failure: Firecracker over a row Rocket. Prints the fall/spawn steps and where the picture model and the event model disagree.
# Run: -s res://tools/timing/join_regress_probe.gd. Check: prints STEP and DIFF rows.
extends SceneTree

const R3 := preload("res://tests/helpers/round3.gd")
const PA := preload("res://tests/helpers/picture_api.gd")


func _initialize() -> void:
	var r: Dictionary = R3.check_events(null, R3.builder({"RF": [[4, 4]], "Y-": [[3, 3]]}), R3.tap_move(Vector2i(4, 4)), "x") if false else R3.play(R3.builder({"RF": [[4, 4]], "Y-": [[3, 3]]}), R3.tap_move(Vector2i(4, 4)))
	var st: Array[float] = R3.starts(r.steps)
	for i in range(r.steps.size()):
		var s: Dictionary = r.steps[i]
		print("STEP %2d %-12s t=%.3f dur=%.3f with=%s off=%s times=%s carry=%s" % [i, s.type, st[i], float(s.get("duration", 0)), s.get("with", "-"), s.get("offset", "-"), s.get("move_times", "-"), s.get("move_carry", "-")])
	var t: float = 0.45
	while t < 0.8:
		var a: Dictionary = PA.flatten(PA.board_at(r.steps, t, r.before))
		var b: Dictionary = PA.flatten(PA.expected_board_at(r.events, t, r.steps, r.before))
		print("DIFF t=%.3f %s" % [t, PA.first_diff(a, b)])
		t += 0.05
	quit()
