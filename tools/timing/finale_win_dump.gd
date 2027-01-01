# Prints the plan of the real winning move of a level with the finale laid out (IR-384 debugging). Usage: -s res://tools/timing/finale_win_dump.gd -- 2
# Check: prints one line per step after the first finale appearance.
extends SceneTree

const FG := preload("res://tests/helpers/frame_gate.gd")


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var level: int = int(args[0]) if args.size() > 0 else 2
	var win: Dictionary = FG.find_win(level)
	var session: LevelSession = FG.session_before_win(level, win)
	var move: Dictionary = (win.moves as Array)[(win.moves as Array).size() - 1]
	var before: Dictionary = BoardSnapshot.piece_grid(session.board())
	var events: Array[BoardEvent] = session.tap(move.cell) if move.action == "tap" else session.swap(move.from, move.to)
	var steps: Array[Dictionary] = AnimationSteps.build(events, before, session.board(), 0)
	if args.size() > 1:
		for i in range(steps.size()):
			if String(steps[i].type) == "fall" or String(steps[i].type) == "spawn":
				var fs: Dictionary = steps[i]
				var dd: Array = []
				for key in ["column_delays", "move_delays", "cell_delays"]:
					if fs.has(key):
						var mx: float = 0.0
						for c in fs[key]:
							mx = maxf(mx, float(fs[key][c]))
						dd.append("%s max %.3f" % [key, mx])
				print("PRE #", i, " ", fs.type, " dur ", fs.duration, " ", dd, " fall_time ", fs.get("fall_time", -1), " with ", fs.get("with", -1), " keys ", fs.keys())
	if args.size() > 2:
		var st0: Array[float] = AnimationSteps.start_times(steps)
		for i in range(steps.size()):
			var s0: Dictionary = steps[i]
			print("RAW #%-3d %-15s %.3f-%.3f %s %s with=%s off=%s at=%s" % [i, s0.type, st0[i], st0[i] + float(s0.get("duration", 0.0)), s0.get("name", ""), s0.get("cell", ""), s0.get("with", "-"), s0.get("offset", "-"), s0.get("at", "-")])
	AnimationSteps.retime_finale(steps)
	var st: Array[float] = AnimationSteps.start_times(steps)
	for i in range(steps.size()):
		var s: Dictionary = steps[i]
		var extra: String = ""
		for k in ["with", "at", "offset", "finale_index", "cell", "name"]:
			if s.has(k):
				extra += " %s=%s" % [k, str(s[k]).substr(0, 40)]
		print("#%-3d %-15s %.3f-%.3f%s" % [i, s.type, st[i], st[i] + float(s.get("duration", 0.0)), extra])
	print("total ", AnimationSteps.total_duration(steps))
	quit()
