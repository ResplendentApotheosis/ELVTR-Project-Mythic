# Prints the plan of a few hand-built moves (the tests' seam boards) step by step: type, start, end, blocks, with. For the playtest B fixes (IR-222 (1a), IR-231).
# Usage: "$GODOT_BIN" --headless --path . -s res://tools/timing/step_dump.gd -- <moss|brambles|plain|staircase|serp7|serp60>
# Check: prints one line per step and a "total" line.
extends SceneTree

const R3 := preload("res://tests/helpers/round3.gd")
const FS := preload("res://tests/helpers/fall_stage.gd")
const JM := preload("res://tests/helpers/juice_moves.gd")


func _initialize() -> void:
	var which: String = String(OS.get_cmdline_user_args()[0])
	var steps: Array = []
	var match_tokens: Dictionary = {"R": [[4, 4], [5, 4], [6, 5]]}
	match which:
		"plain":
			steps = R3.play(R3.builder(match_tokens), R3.swap_move(Vector2i(6, 5), Vector2i(6, 4))).steps
		"moss":
			var build: Callable = func() -> BoardModel:
				var b: BoardModel = R3.board(match_tokens)
				b.set_overlay(3, 4, "OB03", 1)
				return b
			steps = R3.play(build, R3.swap_move(Vector2i(6, 5), Vector2i(6, 4))).steps
		"brambles":
			var build2: Callable = func() -> BoardModel:
				var b: BoardModel = R3.board(match_tokens)
				for c in [[3, 4], [7, 4], [4, 3], [5, 3], [6, 3]]:
					b.add_content("OB02", c[0], c[1], 2)
				return b
			steps = R3.play(build2, R3.swap_move(Vector2i(6, 5), Vector2i(6, 4))).steps
		"crane_crane", "orb_crane", "crane":
			steps = JM.run(which).steps
		"staircase":
			steps = FS.staircase().steps
		"serp7":
			steps = FS.serpentine(7).steps
		"serp60":
			steps = FS.serpentine(60).steps
	var st: Array[float] = R3.starts(steps)
	for i in range(steps.size()):
		var s: Dictionary = steps[i]
		var extra: String = ""
		if s.has("with"): extra += " with#%d+%.3f" % [int(s.with), float(s.get("offset", 0.0))]
		if s.has("at"): extra += " at %.3f" % float(s.at)
		if s.has("snap"): extra += " SNAP"
		if s.has("fall_time"): extra += " ft=%.3f" % float(s.fall_time)
		if s.has("move_delays"): extra += " md=" + str(s.move_delays)
		if s.has("moves"): extra += " mv=" + str((s.moves as Array).map(func(m: Dictionary) -> String: return "%s>%s" % [m["from"], m["to"]]))
		if s.has("cells") and (s.cells as Array).size() < 6: extra += " cells=" + str(s.cells)
		print("#%-2d %-16s %.3f-%.3f %s%s" % [i, s.type, st[i], st[i] + float(s.get("duration", 0.0)), "" if s.get("blocks", true) else "nb", extra])
	print("total %.3f" % AnimationSteps.total_duration(steps))
	quit(0)
