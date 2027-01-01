# IR-387: plays the Crane + Firecracker board of tests/presentation/test_crane_firecracker_ir387.gd in a REAL window, takes a picture while the blast is drawn,
# checks that one FireFx blast node sits on the landing cell, and writes reports/timing/crane_firecracker_case.txt (throwaway board, never the real save).
# Usage: "$GODOT_BIN" --path . --resolution 540x960 -s res://tools/timing/crane_firecracker_probe.gd
# Check: prints "PROBE DONE"; open screenshots/crane_firecracker/blast.png.
extends SceneTree

const BB := preload("res://tests/helpers/board_builder.gd")
const SHOT_DIR: String = "res://screenshots/crane_firecracker"


func _initialize() -> void:
	var b: BoardModel = BB.blank(9, 9, 1)
	b.palette = BB.spread_palette()
	b.moves = 10
	BB.put(b, "RC", [[2, 6]])
	BB.put(b, "YF", [[2, 7]])
	for c in [[6, 2], [5, 2], [7, 2], [6, 3]]:
		b.add_content("OB02", c[0], c[1], 1)
	b.goals = ["OB02"]
	var bg: ColorRect = ColorRect.new()
	bg.color = Color(0.2, 0.3, 0.2)
	bg.size = Vector2(1080, 1920)
	root.add_child(bg)
	var view: GreyboxBoardView = GreyboxBoardView.new()
	root.add_child(view)
	await process_frame
	view.setup(b)
	var q: AnimationQueue = AnimationQueue.new()
	q.stage = view
	root.add_child(q)
	await process_frame
	var before: Dictionary = BoardSnapshot.piece_grid(b)
	var events: Array[BoardEvent] = MatchResolver.swap(b, Vector2i(2, 7), Vector2i(2, 6))
	var land: Vector2i = Vector2i(-9, -9)
	var blasts: int = 0
	var cleared: int = 0
	for e in events:
		if e.type == "crane_landing":
			land = e.cell
		if e.type == "blast":
			blasts += 1
			cleared += (e.cells as Array).size()
	var steps: Array[Dictionary] = AnimationSteps.build(events, before, b)
	var st: Array[float] = AnimationSteps.start_times(steps)
	var t_blast: float = -1.0
	for i in range(steps.size()):
		if String(steps[i].type) == "fire" and String(steps[i].get("name", "")) == "blast":
			t_blast = st[i]
	DirAccess.make_dir_recursive_absolute(SHOT_DIR)
	var t0: int = Time.get_ticks_usec()
	q.play(events, before, b)
	var shot: bool = false
	var drawn_on: Array[Vector2] = []
	while q.is_playing():
		var t: float = float(Time.get_ticks_usec() - t0) / 1000000.0
		if not shot and t >= t_blast + 0.06:
			shot = true
			for n in view.get_children():
				for c in n.get_children():
					if c is FireFx and (c as FireFx).kind == "blast":
						drawn_on.append((c as Node2D).position)
			root.get_texture().get_image().save_png(SHOT_DIR + "/blast.png")
		await process_frame
	var want: Vector2 = view.call("_center", land)
	var ok: int = 0
	for p in drawn_on:
		if p.distance_to(want) < 2.0:
			ok += 1
	print("landing ", land, " blast start ", t_blast, " FireFx nodes ", drawn_on.size(), " on the landing cell ", ok, " (centre ", want, ")")
	var lines: PackedStringArray = PackedStringArray()
	lines.append("IR-387 Crane + Firecracker case (written by tools/timing/crane_firecracker_probe.gd)")
	lines.append("level 0 (a test board: blank 9x9, Crane at (2,6), Firecracker at (2,7), four brambles OB02 at (6,2) (5,2) (7,2) (6,3); not a level file)")
	lines.append("seed 1")
	lines.append("move 1 (swap (2,7) with (2,6))")
	lines.append("landing cell (%d,%d) (chosen by IR-196)" % [land.x, land.y])
	lines.append("blast count: %d" % blasts)
	lines.append("cleared cells: %d (the 3x3 around the landing cell)" % cleared)
	lines.append("blast start in the plan: %.3f s; FireFx blast nodes on screen at +0.06 s: %d, of them centred on the landing cell: %d" % [t_blast, drawn_on.size(), ok])
	lines.append("screenshot: screenshots/crane_firecracker/blast.png")
	DirAccess.make_dir_recursive_absolute("res://reports/timing")
	var f: FileAccess = FileAccess.open("res://reports/timing/crane_firecracker_case.txt", FileAccess.WRITE)
	f.store_string("\n".join(lines) + "\n")
	f.close()
	print("PROBE DONE")
	quit(0)
