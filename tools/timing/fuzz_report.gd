# Prints every move of the IR-232 fuzz run that breaks a limit (plan over 2.5 s, empty over 0.25 s, standstill over 0.4 s, snapped steps), one line each, plus a totals line.
# Usage: "$GODOT_BIN" --headless --path . -s res://tools/timing/fuzz_report.gd [-- <level> ...]   (no level = the gate's nine levels)
# Check: the last line "TOTAL" gives the counts the gate tests use.
extends SceneTree

const FP := preload("res://tools/timing/fuzz_debug.gd")


func _initialize() -> void:
	var levels: Array[int] = [2, 3, 6, 10, 15, 18, 20, 21, 25]
	var a: PackedStringArray = OS.get_cmdline_user_args()
	if a.size() > 0:
		levels = []
		for x in a:
			levels.append(int(x))
	var n_plan: int = 0
	var n_empty: int = 0
	var n_still: int = 0
	var n_snapmoves: int = 0
	var n_heavy: int = 0
	var n: int = 0
	for level in levels:
		for sd in [1, 2, 3, 4, 5, 6, 7, 8]:

			for m in FP.run(level, sd, 60):
				if bool(m.win):
					continue
				n += 1
				var mm: Dictionary = m.m
				var tags: PackedStringArray = []
				var sn: int = 0
				for k in ["fall", "spawn", "clear"]:
					sn += int((mm.snap_kinds as Dictionary).get(k, 0))
				if float(mm.total) > 2.5005:
					n_plan += 1
					tags.append("PLAN %.2f" % mm.total)
				if float(mm.empty) > 0.2505:
					n_empty += 1
					tags.append("EMPTY %.2f %s n%d <%s>" % [mm.empty, str(mm.empty_cell), mm.empty_n, mm.empty_kind])
				if float(mm.still2) > 0.4005:
					n_still += 1
					tags.append("STILL %.2f@%.2f" % [mm.still2, mm.still2_at])
				if sn > 0:
					n_snapmoves += 1
					tags.append("SNAP %d (%d steps)" % [sn, mm.snaps])
				if int(mm.snaps) >= 10:
					n_heavy += 1
				if int(mm.lost) > 0:
					tags.append("LOST %d" % mm.lost)
				if not tags.is_empty():
					print("L%d s%d m%d: %s" % [level, sd, m.move, " | ".join(tags)])
	print("TOTAL moves %d plan>2.5 %d empty>0.25 %d still>0.4 %d snapmoves %d heavy %d" % [n, n_plan, n_empty, n_still, n_snapmoves, n_heavy])
	quit(0)
