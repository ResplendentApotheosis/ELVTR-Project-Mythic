# Prints, for named moves, the empty times of cleared cells measured from the START of the pop (IR-224) and the pieces that start before / long after the pop of their path.
# Usage: "$GODOT_BIN" --headless --path . -s res://tools/timing/p2_probe.gd -- <case|all>   (reads only: no window, no save file)
# Check: ends with "P2 PROBE DONE"; each case prints longest empty time, the worst fall-start offsets and the three worst windows.
extends SceneTree

const R3 := preload("res://tests/helpers/round3.gd")
const P := preload("res://tests/helpers/p2p4.gd")
const PA := preload("res://tests/helpers/picture_api.gd")
const JM := preload("res://tests/helpers/juice_moves.gd")


func _cases() -> Dictionary:
	return {
		"plain3": [R3.builder({"R": [[2, 5], [3, 5], [4, 6]]}), R3.swap_move(Vector2i(4, 6), Vector2i(4, 5))],
		"row_rocket": [R3.builder({"R-": [[0, 4]]}), R3.tap_move(Vector2i(0, 4))],
		"col_rocket": [R3.builder({"R|": [[4, 0]]}), R3.tap_move(Vector2i(4, 0))],
		"peach_row": [R3.builder({}), P.peach_move(Vector2i(4, 4), "row")],
		"fan": [P.patterned_builder(), P.fan_move()],
		"col_mid": [R3.builder({"R|": [[4, 4]]}), R3.tap_move(Vector2i(4, 4))],
		"firecracker": [R3.builder({"RF": [[4, 4]]}), R3.tap_move(Vector2i(4, 4))],
		"orb_tap": [R3.builder({"O": [[4, 4]], "R": [[0, 0], [2, 1], [7, 1], [1, 3], [7, 5], [0, 7], [5, 8]]}), R3.tap_move(Vector2i(4, 4))],
		"orb_orb": [R3.builder({"O": [[4, 4], [5, 4]]}), R3.swap_move(Vector2i(4, 4), Vector2i(5, 4))],
		"rocket_firecracker": [R3.builder({"R-": [[4, 4]], "RF": [[5, 4]]}), R3.swap_move(Vector2i(4, 4), Vector2i(5, 4))],
		"crane_crane": [R3.builder({"RC": [[4, 4]], "YC": [[5, 4]]}), R3.swap_move(Vector2i(4, 4), Vector2i(5, 4))],
		"tail": [R3.builder({}), P.tail_move(Vector2i(4, 4))],
		"hoof": [R3.builder({}), R3.hoof_move(Vector2i(4, 4))],
	}


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var want: String = args[0] if not args.is_empty() else "all"
	var cases: Dictionary = _cases()
	for id in cases:
		if want != "all" and want != id:
			continue
		var c: Array = cases[id]
		var r: Dictionary = R3.play(c[0], c[1])
		var steps: Array = r.steps
		var ws: Array[Dictionary] = P.windows(steps, r.before)
		ws.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.f) - float(a.g) > float(b.f) - float(b.g))
		var sv: Dictionary = P.start_versus_pop(steps)
		print("== %s: plan end %.3f, longest empty %.3f, worst late %.4f (%s), worst early %.4f (%s), idle %.3f" % [id, PA.plan_end(steps), P.longest_empty(steps, r.before), float(sv.worst_late), sv.late_what, float(sv.worst_early), sv.early_what, JM.longest_idle(steps)])
		for k in range(mini(3, ws.size())):
			print("   window %s pop %.3f fall %.3f g %.3f empty %.3f" % [ws[k].cell, float(ws[k].r), float(ws[k].f), float(ws[k].g), float(ws[k].f) - float(ws[k].g)])
		if want == id:
			var st: Array[float] = R3.starts(steps)
			for i in range(steps.size()):
				var s: Dictionary = steps[i]
				print("   #%d %s %s start %.3f dur %.3f blocks %s %s %s %s" % [i, s.type, s.get("name", s.get("id", "")), st[i], float(s.get("duration", 0.0)), s.get("blocks", true), s.get("with", ""), s.get("cells", s.get("moves", s.get("cell", ""))), s.get("lifted", "")])
				if s.type == "spawn":
					print("      cell_delays ", s.get("cell_delays"), " in_place ", s.get("in_place"), " col ", s.get("column_delays"), " rise ", s.get("rise"))
	print("P2 PROBE DONE")
	quit(0)
