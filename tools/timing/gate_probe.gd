# Prints the IR-232 gate numbers per bot move (uses the test helper tests/helpers/fuzz_plan.gd, so it measures exactly what the gate measures).
# Usage: "$GODOT_BIN" --headless --path . -s res://tools/timing/gate_probe.gd -- <level list a,b,c> <seed first>-<seed last> <max moves> [focus "L:seed:move"]
# Check: prints "BREAK ..." lines (plan over 2.5 s, empty over 0.25 s, standstill over 0.4 s, snapped steps) and a SUMMARY; with a focus, its step timeline.
extends SceneTree

const FP := preload("res://tests/helpers/fuzz_plan.gd")


func _initialize() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var sp: PackedStringArray = String(a[1]).split("-")
	var max_moves: int = int(a[2])
	var focus: PackedStringArray = String(a[3]).split(":") if a.size() > 3 else PackedStringArray()
	var tot: Dictionary = {"moves": 0, "long": 0, "empty": 0, "still": 0, "snap_moves": 0, "heavy": 0}
	for ls in String(a[0]).split(","):
		for seed_value in range(int(sp[0]), int(sp[sp.size() - 1]) + 1):
			for m in FP.run(int(ls), seed_value, max_moves):
				if bool(m.win):
					continue
				tot.moves += 1
				var bad: PackedStringArray = []
				var mm: Dictionary = m.m
				if float(mm.total) > 2.5005:
					bad.append("PLAN %.2f" % mm.total); tot.long += 1
				if float(mm.empty) > 0.2505:
					bad.append("EMPTY %.2f at %s (%d)" % [mm.empty, str(mm.empty_cell), mm.empty_n]); tot.empty += 1
				if float(mm.still2) > 0.4005:
					bad.append("STILL %.2f at %.2f" % [mm.still2, mm.still2_at]); tot.still += 1
				var sn: int = 0
				for k in ["fall", "spawn", "clear"]:
					sn += int((mm.snap_kinds as Dictionary).get(k, 0))
				if sn > 0:
					bad.append("SNAP %d (%d steps %s)" % [sn, mm.snaps, JSON.stringify(mm.snap_kinds)]); tot.snap_moves += 1
				if int(mm.snaps) >= 10:
					tot.heavy += 1
				var kinds: PackedStringArray = []
				for e in m.events:
					if ["crane_takeoff", "rocket_fire", "blast", "orb_fire", "combo", "booster"].has(e.type) and not kinds.has(e.type):
						kinds.append(e.type)
				if not bad.is_empty():
					print("BREAK L%d seed %d move %d | %s | falls %d | %s" % [m.level, m.seed, m.move, "; ".join(bad), mm.falls, ",".join(kinds)])
				if focus.size() == 3 and int(focus[0]) == m.level and int(focus[1]) == m.seed and int(focus[2]) == m.move:
					var st: Array[float] = AnimationSteps.start_times(m.steps)
					for e in m.events:
						var cs: String = "" if e.cells.is_empty() else str(e.cells).substr(0, 150)
						print("  EV %s %s %s %s" % [e.type, str(e.cell), cs, str(e.data).substr(0, 120) if e.type == "fall" else ""])
					for i in range(m.steps.size()):
						var s: Dictionary = m.steps[i]
						var ex: String = ""
						if s.has("with"): ex += " with#%d+%.3f" % [int(s.with), float(s.get("offset", 0.0))]
						if bool(s.get("snap", false)): ex += " SNAP"
						if s.has("fall_time"): ex += " ft=%.3f" % float(s.fall_time)
						if s.has("moves"): ex += " mv=" + ",".join((s.moves as Array).map(func(q: Dictionary) -> String: return "%d,%d>%d,%d" % [q["from"].x, q["from"].y, q["to"].x, q["to"].y]).slice(0, 40))
						if s.has("move_delays"): ex += " md=" + ",".join((s.move_delays as Dictionary).values().map(func(v: float) -> String: return "%.2f" % v).slice(0, 8))
						if s.has("cells"): ex += " cells=%d" % (s.cells as Array).size()
						if s.has("cell"): ex += " cell=%s" % str(s.cell)
						print("  #%-2d %-16s %.3f-%.3f %s%s" % [i, s.type, st[i], st[i] + float(s.get("duration", 0.0)), "" if s.get("blocks", true) else "nb", ex])
					for dl in mm.detail:
						print("   EMPTY ", dl)
	print("SUMMARY non-win moves %d | plan>2.5 %d | empty>0.25 %d | still>0.4 %d | moves with snapped fall/spawn/clear %d | 10+ snapped %d" % [tot.moves, tot.long, tot.empty, tot.still, tot.snap_moves, tot.heavy])
	quit(0)
