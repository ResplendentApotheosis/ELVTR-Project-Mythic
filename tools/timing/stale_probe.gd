# Replays the crane_crane combo of the IR-164 fuzz and prints the first frame where the pictures differ from the logic (cell, got, want), plus the steps.
# Usage: "$GODOT_BIN" --headless --path . -s res://tools/timing/stale_probe.gd
# Check: prints "ok" or the first differing frame.
extends SceneTree

const PA := preload("res://tests/helpers/picture_api.gd")
const JM := preload("res://tests/helpers/juice_moves.gd")


func _initialize() -> void:
	var b: BoardModel = JM.board_for("crane_crane", 3)
	var before: Dictionary = BoardSnapshot.piece_grid(b)
	var events: Array[BoardEvent] = MatchResolver.swap(b, Vector2i(4, 4), Vector2i(5, 4))
	var steps: Array[Dictionary] = AnimationSteps.build(events, before, b)
	var end: float = PA.plan_end(steps)
	var k: int = 0
	var t: float = 0.0
	while t <= end:
		var got: Dictionary = PA.flatten(PA.board_at(steps, t, before))
		var want: Dictionary = PA.flatten(PA.expected_board_at(events, t, steps, before))
		var d: String = PA.first_diff(got, want)
		if d != "":
			print("t=%.3f diff %s" % [t, d])
			break
		k += 1
		t = float(k) / 60.0
	var st: Array[float] = AnimationSteps.start_times(steps)
	for i in range(steps.size()):
		var s: Dictionary = steps[i]
		var extra: String = ""
		if s.has("moves"): extra += " mv=" + str((s.moves as Array).map(func(m: Dictionary) -> String: return "%s>%s" % [m["from"], m["to"]]))
		if s.has("cells") and (s.cells as Array).size() < 6: extra += " cells=" + str(s.cells)
		if s.has("pieces"): extra += " pieces=" + str((s.pieces as Array).map(func(p: Dictionary) -> Vector2i: return p.cell))
		if s.has("name"): extra += " " + String(s.name)
		print("#%d %s %.3f-%.3f%s" % [i, s.type, st[i], st[i] + float(s.get("duration", 0.0)), extra])
	quit(0)
