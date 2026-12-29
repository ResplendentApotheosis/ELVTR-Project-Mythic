# Prints the plan (type, start-end, key fields) of one scripted scenario of the final-visuals tests, e.g. the Crane group or the lantern order.
# Usage: "$GODOT_BIN" --headless --path . -s res://tools/timing/final_probe.gd -- <four|two|three|rocket_crane|two_cranes_row|lantern>
# Check: one line per step with its start and end time.
extends SceneTree

const R3 := preload("res://tests/helpers/round3.gd")
const ST := preload("res://tests/helpers/stuck.gd")
const CG := preload("res://tests/helpers/crane_group.gd")
const L := preload("res://tests/helpers/lantern_v2.gd")
const BB := preload("res://tests/helpers/board_builder.gd")


func _initialize() -> void:
	var name: String = OS.get_cmdline_user_args()[0]
	var r: Dictionary = {}
	match name:
		"four": r = R3.play(CG.four_builder(), CG.pull(Vector2i(4, 5), Vector2i(4, 4)))
		"three": r = R3.play(CG.three_builder(1), CG.pull(Vector2i(4, 5), Vector2i(4, 4)))
		"two": r = R3.play(CG.two_builder(), CG.pull(Vector2i(4, 4), Vector2i(3, 4)))
		"rocket_crane": r = R3.play(R3.builder({"R-": [[0, 4]], "RC": [[6, 4]]}), R3.tap_move(Vector2i(0, 4)))
		"two_cranes_row": r = R3.play(R3.builder({"R-": [[0, 4]], "RC": [[4, 4], [7, 4]]}), R3.tap_move(Vector2i(0, 4)))
		"toprow":
			var b2: BoardModel = L.board_with([[4, 0, 0, "R"]])
			b2.set_piece(3, 0, "plain", "P1")
			BB.put(b2, "R", [[3, 0], [3, 1], [2, 2]])
			var before2: Dictionary = BoardSnapshot.piece_grid(b2)
			var events2: Array[BoardEvent] = MatchResolver.swap(b2, Vector2i(2, 2), Vector2i(3, 2))
			r = {"steps": AnimationSteps.build(events2, before2, b2), "before": before2, "board": b2, "events": events2}
		"pos":
			var pa: PackedStringArray = OS.get_cmdline_user_args()
			r = ST.position(int(pa[1]), int(pa[2]), pa[3])
		"lantern":
			var b: BoardModel = L.board_with([[4, 4, 0, "R"]])
			var before: Dictionary = BoardSnapshot.piece_grid(b)
			var events: Array[BoardEvent] = L.match_beside(b, "R")
			r = {"steps": AnimationSteps.build(events, before, b), "before": before, "board": b, "events": events}
	var steps: Array = r.steps
	if OS.get_cmdline_user_args().has("events"):
		for e in r.events:
			print("EVENT %s cell=%s cells=%s" % [e.type, e.cell, str(e.cells) if e.cells.size() < 8 else "..."])
	var st: Array[float] = R3.starts(steps)
	for i in range(steps.size()):
		var s: Dictionary = steps[i]
		var extra: String = ""
		for k in ["rise", "cell_delays", "name", "cell", "from", "to", "at", "start", "hold", "fall_time", "travel", "take_off", "contact", "hitter", "takeoff", "from_view", "pick_up", "slot_early", "from_slot", "extra", "grow"]:
			if s.has(k):
				extra += " %s=%s" % [k, str(s[k])]
		if s.has("cells") and (s.cells as Array).size() < 10:
			extra += " cells=" + str(s.cells)
		if s.has("pieces"):
			extra += " pieces=" + str((s.pieces as Array).map(func(p: Dictionary) -> String: return str(p.cell)))
		if s.has("moves"):
			extra += " mv=" + str((s.moves as Array).map(func(m: Dictionary) -> String: return "%s>%s" % [m["from"], m["to"]]))
		print("#%-2d %-14s %.3f-%.3f%s%s" % [i, s.type, st[i], st[i] + float(s.get("duration", 0.0)), "" if s.get("blocks", true) else " nb", extra])
	var args: PackedStringArray = OS.get_cmdline_user_args()
	for k in range(1 if name != "pos" else 4, args.size()):   # extra arguments are times: print every picture of the plan at that time
		var tm: float = float(args[k])
		print("-- pictures at %.3f" % tm)
		for p in PictureTimeline.all_pictures_at(steps, tm, r.before):
			if true:
				print("   %s %s %s cell=%s home=%s layer=%s scale=%.2f hidden=%s" % [p.id, p.kind, p.color, p.cell, p.home, p.layer, float(p.scale), p.get("hidden", false)])
	quit()
