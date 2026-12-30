# Scratch: plan of the scripted Orb + Rocket case of test_orb_fall_after_pop_ir355 (tap=1 for the Orb tap case). Usage: -s res://tools/timing/orb_rk_one.gd -- [tap]
extends SceneTree
const R3 := preload("res://tests/helpers/round3.gd")
const OR := preload("res://tests/helpers/orb_rocket.gd")
const PB := preload("res://tests/helpers/picture_bare.gd")

func _initialize() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var rk: Dictionary
	if a.size() > 0 and a[0] == "tap":
		rk = R3.play(R3.builder({"O": [[4, 4]], "R": [[0, 8], [2, 7], [6, 5], [7, 5], [1, 2], [5, 2], [8, 8]]}), R3.tap_move(Vector2i(4, 4)))
	else:
		rk = R3.play(func() -> BoardModel: return OR.board_with_r(OR.SIX_CELLS, OR.COL), R3.swap_move(Vector2i(4, 5), Vector2i(4, 4)))
	var steps: Array = rk.steps
	var st: Array[float] = AnimationSteps.start_times(rk.steps)
	print("total=%.3f" % AnimationSteps.total_duration(rk.steps))
	for i in range(steps.size()):
		var s: Dictionary = steps[i]
		var ex: String = ""
		for k in ["name", "hold_rule", "cell", "with", "at", "delays", "kind", "depends_on", "set_off_by"]:
			if s.has(k): ex += " %s=%s" % [k, str(s[k])]
		if s.has("moves"): ex += " mv=" + str((s.moves as Array).map(func(x: Dictionary) -> String: return "%s>%s" % [x["from"], x["to"]]))
		if s.has("cells"): ex += " cells=%s" % str(s.cells)
		print("#%-2d %-14s %.3f-%.3f%s%s" % [i, s.type, st[i], st[i] + float(s.get("duration", 0.0)), "" if s.get("blocks", true) else " nb", ex.substr(0, 260)])
	var r: Dictionary = PB.measure(rk.steps, rk.before, BoardSnapshot.piece_grid(rk.board))
	for rr in r.runs:
		if float(rr.len) >= 0.2: print("BARE %s %.2f-%.2f len %.2f" % [str(rr.cell), float(rr.from), float(rr.end), float(rr.len)])
	for tt in [0.48, 0.5, 0.52, 0.54, 0.56]:
		var o: String = ""
		for pic in PictureTimeline.all_pictures_at(rk.steps, tt, rk.before):
			if absf(pic.cell.x - 6.0) < 0.6 and absf(pic.cell.y - 5.0) < 0.6:
				o += " %s" % str(pic)
		print("PICS %.2f%s" % [tt, o.substr(0, 700)])
	quit(0)
