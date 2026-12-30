# Prints, frame by frame, the held pictures and the live cover of the lantern cell (4,4) in the IR-367 lantern test move, plus the fall steps. Check: prints one line per frame.
extends SceneTree

const L := preload("res://tests/helpers/lantern_v2.gd")
const PB := preload("res://tests/helpers/picture_bare.gd")


func _initialize() -> void:
	var b: BoardModel = L.board_with([[4, 4, 0, "R"]])
	var before: Dictionary = BoardSnapshot.piece_grid(b)
	var events: Array[BoardEvent] = L.match_beside(b, "R")
	var steps: Array[Dictionary] = AnimationSteps.build(events, before, b)
	var st: Array[float] = AnimationSteps.start_times(steps)
	for i in range(steps.size()):
		var s: Dictionary = steps[i]
		print("S%02d %s st %.3f dur %.3f with %s off %s %s" % [i, s.type, st[i], float(s.get("duration", 0.0)), s.get("with", "-"), s.get("offset", "-"), str(s.get("moves", s.get("pieces", s.get("cell", ""))))])
	var t: float = 0.30
	while t < 0.80:
		var d: Dictionary = PB.drawn_at(steps, t, before)
		var pics: Array[String] = []
		for p in PictureTimeline.all_pictures_at(steps, t, before):
			if abs(p.cell.x - 4.0) < 0.6 and p.cell.y < 5.0 and p.cell.y > 1.5:
				pics.append("%s@%.2f,%.2f s%.2f %s" % [p.kind, p.cell.x, p.cell.y, p.scale, p.layer])
		print("t %.3f live %s held %s pics %s" % [t, d.live.has(Vector2i(4, 4)), d.held.get(Vector2i(4, 4), "-"), pics])
		t += 1.0 / 60.0
	quit()
