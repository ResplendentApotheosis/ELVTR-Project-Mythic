# Prints the plan of one move of the IR-232 fuzz run (level, seed, move number), step by step, with its measure line.
# Usage: "$GODOT_BIN" --headless --path . -s res://tools/timing/fuzz_move_dump.gd -- <level> <seed> <move>
# Check: one line per step, then the empty-time summary and the falling pieces.
extends SceneTree

const FP := preload("res://tools/timing/fuzz_debug.gd")
const R3 := preload("res://tests/helpers/round3.gd")
const P := preload("res://tests/helpers/p2p4.gd")
const RW := preload("res://tests/helpers/rocket_wait.gd")


func _initialize() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var level: int = int(a[0])
	var sd: int = int(a[1])
	var mv: int = int(a[2])
	if a.size() > 4:
		FP.DEBUG_CELL = Vector2i(int(a[4]), int(a[5]))
	for m in FP.run(level, sd, mv):
		if int(m.move) != mv:
			continue
		var steps: Array = m.steps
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
			if s.has("moves"): extra += " mv=" + str((s.moves as Array).map(func(mm: Dictionary) -> String: return "%s>%s" % [mm["from"], mm["to"]]))
			if s.has("cell"): extra += " cell=" + str(s.cell)
			if s.has("cells") and (s.cells as Array).size() < 12: extra += " cells=" + str(s.cells)
			if s.has("name"): extra += " name=" + String(s.name)
			if s.has("slot_early"): extra += " EARLY"
			print("#%-2d %-14s %.3f-%.3f %s%s" % [i, s.type, st[i], st[i] + float(s.get("duration", 0.0)), "" if s.get("blocks", true) else "nb", extra])
		print("empty %.3f at %s (%s) total %.3f still2 %.3f" % [m.m.empty, str(m.m.empty_cell), m.m.empty_kind, m.m.total, m.m.still2])
		for fi in RW.set_off(steps):
			var an: Dictionary = RW.analyze(steps, fi)
			print("SETOFF #%d start %.4f expected %.4f base %.4f waiting %d landed %d later %d" % [fi, an.start, an.expected, an.base, an.waiting.size(), an.landed.size(), an.later.size()])
			for pc in an.waiting:
				print("   waiting ", pc.what, " start %.3f land %.3f" % [pc.start, pc.land])
		if a.size() > 3:
			for pc in P.falling_pieces(steps):
				print("  piece %s start %.3f land %.3f" % [pc.what, pc.start, pc.land])
	quit(0)
