# Prints the plan of a single Crane move (like IR-224 tests 12 and 13) or a named juice move, step by step.
# Usage: "$GODOT_BIN" --headless --path . -s res://tools/timing/crane_slot_probe.gd -- <x> <y> | crane_crane | crane_firecracker
# Check: prints one line per step, and the column-4 pieces with start and landing.
extends SceneTree

const R3 := preload("res://tests/helpers/round3.gd")
const JM := preload("res://tests/helpers/juice_moves.gd")
const P := preload("res://tests/helpers/p2p4.gd")


func _initialize() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var steps: Array = []
	if a[0] == "crane_crane":
		steps = JM.run("crane_crane").steps
	else:
		var want: Vector2i = Vector2i(int(a[0]), int(a[1]))
		for sd in range(1, 1501):
			var b: BoardModel = JM.board_for("crane", sd)
			var ev: Array[BoardEvent] = MatchResolver.tap(b, Vector2i(4, 4))
			var types: Array[String] = []
			var tgt: Vector2i = Vector2i(-1, -1)
			for e in ev:
				types.append(String(e.type))
				if e.type == "crane_target":
					tgt = e.cell
			if " ".join(types).begins_with("crane_target crane_takeoff clear crane_landing clear fall refill") and tgt == want:
				print("seed ", sd, " ", " ".join(types))
				steps = R3.play(func() -> BoardModel: return JM.board_for("crane", sd), R3.tap_move(Vector2i(4, 4))).steps
				break
	var st: Array[float] = R3.starts(steps)
	for i in range(steps.size()):
		var s: Dictionary = steps[i]
		var extra: String = ""
		if s.has("with"): extra += " with#%d+%.3f" % [int(s.with), float(s.get("offset", 0.0))]
		if s.has("at"): extra += " at %.3f" % float(s.at)
		if s.has("fall_time"): extra += " ft=%.3f" % float(s.fall_time)
		if s.has("moves"): extra += " mv=" + str((s.moves as Array).map(func(m: Dictionary) -> String: return "%s>%s" % [m["from"], m["to"]]))
		if s.has("cell"): extra += " cell=" + str(s.cell)
		if s.has("cells") and (s.cells as Array).size() < 5: extra += " cells=" + str(s.cells)
		if s.has("name"): extra += " name=" + String(s.name)
		if s.has("slot_early"): extra += " EARLY"
		print("#%-2d %-14s %.3f-%.3f %s%s" % [i, s.type, st[i], st[i] + float(s.get("duration", 0.0)), "" if s.get("blocks", true) else "nb", extra])
	for pc in P.falling_pieces(steps):
		print("  piece %s start %.3f land %.3f" % [pc.what, pc.start, pc.land])
	print("total %.3f" % AnimationSteps.total_duration(steps))
	quit(0)
