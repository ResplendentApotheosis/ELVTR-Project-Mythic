# Prints the plan of one bot move of the fuzz run (same bot, seeds and measure as tests/presentation/test_acceptance_fuzz_ir232.gd): step, start, end, links, snaps.
# Usage: "$GODOT_BIN" --headless --path . -s res://tools/timing/move_dump.gd -- <level> <seed> <move> [summary]   (summary = one line per move of that level and seed)
# Check: prints one line per step and the measure line (total, empty, still, snaps).
extends SceneTree

const FP := preload("res://tools/timing/fuzz_debug.gd")


func _initialize() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var level: int = int(a[0])
	var seed_value: int = int(a[1])
	var want: int = int(a[2])
	var summary: bool = a.size() > 3 and a[3] == "summary"
	if a.size() > 4:
		FP.DEBUG_CELL = Vector2i(int(a[3]), int(a[4]))
	for m in FP.run(level, seed_value, maxi(want, 60) if summary else want):
		if summary:
			var mm: Dictionary = m.m
			print("move %d win=%s total=%.2f empty=%.2f at %s still2=%.2f snaps=%d" % [m.move, m.win, mm.total, mm.empty, str(mm.empty_cell), mm.still2, mm.snaps])
			continue
		if int(m.move) != want:
			continue
		for e in (m.events as Array):
			print("EV ", e.type, " ", e.cell, " ", str(e.data).substr(0, 160))
		var steps: Array[Dictionary] = m.steps
		var st: Array[float] = AnimationSteps.start_times(steps)
		for i in range(steps.size()):
			var s: Dictionary = steps[i]
			var extra: String = ""
			if s.has("with"): extra += " with#%d+%.3f" % [int(s.with), float(s.get("offset", 0.0))]
			if s.has("at"): extra += " at %.3f" % float(s.at)
			if s.has("snap"): extra += " SNAP"
			if s.has("fall_time"): extra += " ft=%.3f" % float(s.fall_time)
			if s.has("move_delays"): extra += " md=" + str(s.move_delays)
			if s.has("column_delays") and not (s.column_delays as Dictionary).is_empty(): extra += " cd=" + str(s.column_delays)
			if s.has("moves"): extra += " mv=" + str((s.moves as Array).map(func(mv: Dictionary) -> String: return "%s>%s" % [mv["from"], mv["to"]]))
			if s.has("cells") and (s.cells as Array).size() < 8: extra += " cells=" + str(s.cells)
			if s.has("depends_on"): extra += " dep#%d" % int(s.depends_on)
			print("#%-2d %-16s %.3f-%.3f %s%s" % [i, s.type, st[i], st[i] + float(s.get("duration", 0.0)), "" if s.get("blocks", true) else "nb", extra])
		var mm2: Dictionary = m.m
		print("total %.3f empty %.2f at %s detail %s still2 %.2f at %.2f snaps %d kinds %s" % [mm2.total, mm2.empty, str(mm2.empty_cell), str(mm2.detail), mm2.still2, mm2.still2_at, mm2.snaps, str(mm2.snap_kinds)])
	quit(0)
