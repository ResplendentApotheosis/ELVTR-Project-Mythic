# Prints the plan of the first move the rocket_wait search finds for a kind ("wait", "landed", "other", "none"), step by step, plus the Rocket's expected and real fire time.
# Usage: "$GODOT_BIN" --headless --path . -s res://tools/timing/rocket_wait_probe.gd -- wait [min_total]
# Check: prints one line per step and a "fire/expected" line.
extends SceneTree

const R3 := preload("res://tests/helpers/round3.gd")
const RW := preload("res://tests/helpers/rocket_wait.gd")


func _initialize() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var kind: String = String(a[0])
	var min_total: float = float(a[1]) if a.size() > 1 else 0.0
	var c: Dictionary = RW.find(kind, min_total)
	if kind == "a":
		var r0: Dictionary = R3.play(R3.builder({"R-": [[0, 4]], "Y|": [[3, 4]]}), R3.tap_move(Vector2i(0, 4)))
		var fi0: int = RW.set_off(r0.steps)[0]
		c = {"label": "a", "r": r0, "a": RW.analyze(r0.steps, fi0)}
	if c.is_empty():
		print("nothing found")
		quit(1)
		return
	print(c.label)
	var steps: Array = c.r.steps
	var st: Array[float] = R3.starts(steps)
	for i in range(steps.size()):
		var s: Dictionary = steps[i]
		var extra: String = ""
		if s.has("with"): extra += " with#%d+%.3f" % [int(s.with), float(s.get("offset", 0.0))]
		if s.has("at"): extra += " at %.3f" % float(s.at)
		if s.has("depends_on"): extra += " dep#%d" % int(s.depends_on)
		if s.has("snap"): extra += " SNAP"
		if s.has("fall_time"): extra += " ft=%.3f" % float(s.fall_time)
		if s.has("move_delays"): extra += " md=" + str(s.move_delays)
		if s.has("column_delays"): extra += " cd=" + str(s.column_delays)
		if s.has("delays"): extra += " delays=" + str(s.delays)
		if s.has("moves"): extra += " mv=" + str((s.moves as Array).map(func(m: Dictionary) -> String: return "%s>%s" % [m["from"], m["to"]]))
		if s.has("cell"): extra += " cell=" + str(s.cell)
		if s.has("name"): extra += " name=" + String(s.name)
		print("#%-2d %-14s %.3f-%.3f %s%s" % [i, s.type, st[i], st[i] + float(s.get("duration", 0.0)), "" if s.get("blocks", true) else "nb", extra])
	print("total %.3f" % AnimationSteps.total_duration(steps))
	for pc in c.a.waiting:
		print("  waiting ", pc)
	print("fire %.4f expected %.4f base %.4f" % [c.a.start, c.a.expected, c.a.base])
	quit(0)
