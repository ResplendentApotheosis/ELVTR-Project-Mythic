# Prints the dependent steps of IR-189 fuzz seeds that start late after their cause (the test's own check), with step details. Usage: -s res://tools/timing/chain_late_probe.gd -- 26 37
# Check: prints LATE lines and the step list of each seed.
extends SceneTree

const R3 := preload("res://tests/helpers/round3.gd")
const R8 := preload("res://tests/helpers/round8.gd")


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var c: Dictionary = R8.fuzz_case(int(a))
		var r: Dictionary = R3.play(c.build, c.move)
		var st: Array[float] = R3.starts(r.steps)
		for i in range(r.steps.size()):
			var s: Dictionary = r.steps[i]
			var d: int = int(s.get("depends_on", -1))
			var gap: float = st[i] - float(s.get("cause_done", st[i])) if d >= 0 else 0.0
			var late: bool = d >= 0 and absf(gap) > 0.018 and not String(s.get("hold_rule", "")).begins_with("IR")
			print("%s seed %s step %d %s/%s start %.3f dur %.3f dep %d gap %.3f rule %s at %s" % ["LATE" if late else "    ", a, i, s.type, s.get("name", ""), st[i], float(s.get("duration", 0.0)), d, gap, s.get("hold_rule", ""), s.get("at", "")])
	quit()
