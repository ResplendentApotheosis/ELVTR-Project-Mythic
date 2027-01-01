# IR-385 probe on the BUILT scene: plays one Level 1 move (seed, move) through a real board view and prints, per falling piece, the per-frame y (cells) and speed; problem pieces marked.
# Usage: godot --headless --path . -s res://tools/timing/join_scene_probe.gd -- <seed> <move> [off] [all]  (off = FallJoin disabled = the "before" numbers). Throwaway save only.
# Check: prints "pieces N, problem M" and, for the piece with the most segments, the table.
extends SceneTree

const T := preload("res://tests/presentation/test_fall_join_ir385.gd")
const FG := preload("res://tests/helpers/frame_gate.gd")
const R10 := preload("res://tests/helpers/round10.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var sd: int = int(a[0])
	var mv: int = int(a[1])
	FallJoin.enabled = not a.has("off")
	var session: LevelSession = FG.new_session(1, sd)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = sd * 1000 + 1
	var n: int = 0
	var chosen: Dictionary = {}
	while session.state == LevelSession.PLAYING and n < mv:
		n += 1
		var move: Dictionary = LevelBot.choose_move(session.attempt, rng)
		if move.is_empty():
			break
		if n == mv:
			chosen = move
			break
		if move.action == "tap":
			session.tap(move.cell)
		else:
			session.swap(move.from, move.to)
	var view: GreyboxBoardView = GreyboxBoardView.new()
	root.add_child(view)
	view.setup(session.board())
	var q: AnimationQueue = AnimationQueue.new()
	q.stage = view
	root.add_child(q)
	Engine.max_fps = 60
	var board: BoardModel = session.board()
	var before: Dictionary = BoardSnapshot.piece_grid(board)
	var events: Array[BoardEvent] = session.tap(chosen.cell) if chosen.action == "tap" else session.swap(chosen.from, chosen.to)
	var frames: Array = []
	var t0: int = Time.get_ticks_usec()
	q.play(events, before, board)
	while true:
		var t: float = float(Time.get_ticks_usec() - t0) / 1000000.0
		frames.append({"t": t, "pics": R10._snapshot(view)})
		if not q.is_playing() or t > 6.0:
			break
		await process_frame
	print("plan steps %d, total %.3f s, played until %.3f s, outcome steps %d" % [q.current_plan.size(), AnimationSteps.total_duration(q.current_plan), float(frames[frames.size() - 1].t), q.current_plan.filter(func(x: Dictionary) -> bool: return String(x.type) == "outcome").size()])
	var t_out: float = 99.0
	var st_all: Array[float] = AnimationSteps.start_times(q.current_plan)
	for k in range(q.current_plan.size()):
		if String(q.current_plan[k].type) == "outcome":
			t_out = st_all[k]
	print("outcome step starts at %.3f" % t_out)
	if a.has("plan"):
		for k in range(q.current_plan.size()):
			var sk: Dictionary = q.current_plan[k]
			if st_all[k] < 1.0 and ["fall", "spawn", "clear", "squash"].has(String(sk.type)):
				var ex: String = ""
				if sk.has("move_times"): ex += " mt=" + str(sk.move_times)
				if sk.has("move_carry"): ex += " carry=" + str((sk.move_carry as Dictionary).keys())
				if sk.has("move_delays"): ex += " md=" + str(sk.move_delays)
				if sk.has("cell_delays"): ex += " cd=" + str(sk.cell_delays)
				if sk.has("cells"): ex += " cells=" + str(sk.cells)
				if sk.has("pieces"): ex += " pcs=" + str((sk.pieces as Array).map(func(pp: Dictionary) -> String: return "%s t=%s legs=%s" % [str(pp.cell), str(pp.get("time", "-")), str(pp.get("legs", "-"))]))
				if sk.has("moves"): ex += " mv=" + str((sk.moves as Array).map(func(mm: Dictionary) -> String: return "%s>%s" % [mm["from"], mm["to"]]))
				print("#%d %s %.3f-%.3f%s" % [k, sk.type, st_all[k], st_all[k] + float(sk.get("duration", 0.0)), ex])
	var test: Node = T.new()
	var cell_px: float = float(view.cell_size)
	var series: Dictionary = {}
	for f in frames:
		for id in f.pics:
			var p: Dictionary = f.pics[id]
			if not bool(p.visible):
				continue
			if not series.has(id):
				series[id] = []
			series[id].append({"t": float(f.t), "y": (p.pos as Vector2).y / cell_px, "x": (p.pos as Vector2).x / cell_px})
	var count: int = 0
	var bad: int = 0
	var worst_id: Variant = null
	var worst_len: int = 0
	var worst_ratio: float = 2.0
	var minr: float = 1.0
	var up_total: int = 0
	for id in series:
		var xs: Array = series[id]
		if xs.size() < 6:
			continue
		var vertical: bool = true
		var moved: bool = false
		for p in xs:
			if absf(float(p.x) - float(xs[0].x)) > 0.02:
				vertical = false
			if float(p.y) > float(xs[0].y) + 0.5:
				moved = true
		if not (vertical and moved):
			continue
		count += 1
		var r: Dictionary = test.analyse(xs)
		if a.has("pre") and float(xs[xs.size() - 1].t) > t_out + 0.3:
			continue
		minr = minf(minr, float(r.min_ratio))
		up_total += int(r.up)
		if int(r.up) > 0 or int(r.drops) > 0 or int(r.zero) > 0:
			bad += 1
			if a.has("all"):
				print("PROBLEM ", r, " ", spans(xs))
			if a.has("tab"):
				for i in range(xs.size()):
					if float(xs[i].t) < 1.0:
						print("   %d t=%.3f y=%.3f v=%.1f" % [i, float(xs[i].t), float(xs[i].y), (float(xs[i].y) - float(xs[i - 1].y)) / (float(xs[i].t) - float(xs[i - 1].t)) if i > 0 else 0.0])
		if int(r.drops) + int(r.zero) + int(r.up) > 0 and 100.0 - float(r.zero) * 10.0 - float(r.drops) < worst_ratio:
			worst_ratio = 100.0 - float(r.zero) * 10.0 - float(r.drops)
			worst_len = xs.size()
			worst_id = id
	print("pieces %d, problem %d, min ratio %.2f, upward frames %d, FallJoin %s" % [count, bad, minr, up_total, str(FallJoin.enabled)])
	if worst_id != null:
		var xs2: Array = series[worst_id]
		for i in range(xs2.size()):
			var v: float = (float(xs2[i].y) - float(xs2[i - 1].y)) / (float(xs2[i].t) - float(xs2[i - 1].t)) if i > 0 else 0.0
			print("  %d t=%.3f y=%.4f v=%.2f cells/s" % [i, float(xs2[i].t), float(xs2[i].y), v])
	DirAccess.remove_absolute(ProjectSettings.globalize_path(FG.SAVE_PATH))
	quit()


## Compact text of one series: the moving spans "t0-t1 y0>y1" and the rests between them (frames).
static func spans(xs: Array) -> String:
	var out: PackedStringArray = []
	var i: int = 1
	while i < xs.size():
		var moving: bool = absf(float(xs[i].y) - float(xs[i - 1].y)) > 0.0005
		var j: int = i
		while j < xs.size() and (absf(float(xs[j].y) - float(xs[j - 1].y)) > 0.0005) == moving:
			j += 1
		if moving:
			out.append("move %.2f-%.2f y %.2f>%.2f" % [float(xs[i - 1].t), float(xs[j - 1].t), float(xs[i - 1].y), float(xs[j - 1].y)])
		else:
			out.append("rest %d" % (j - i))
		i = j
	return " | ".join(out)
