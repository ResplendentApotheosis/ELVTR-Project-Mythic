# IR-385 report: one Level 1 column of the first move (28 moves left to 27), per-frame y and speed of one piece through all its fall segments, BEFORE (FallJoin off) and AFTER (on).
# Usage: godot --headless --path . -s res://tools/timing/join_report.gd -- find [seeds]   (lists the chain length of each seed's first move)
#        godot --headless --path . -s res://tools/timing/join_report.gd -- report <seed> [move]   (prints the report text; writes screenshots/fall_join_speed_level1.png)
# Throwaway save only. Check: "find" prints a 4-segment seed; "report" prints BEFORE and AFTER tables with the minimum join ratio and the upward frames.
extends SceneTree

const T := preload("res://tests/presentation/test_fall_join_ir385.gd")
const FG := preload("res://tests/helpers/frame_gate.gd")
const R10 := preload("res://tests/helpers/round10.gd")


func _initialize() -> void:
	_run.call_deferred()


## Plays the bot's moves of `seed` up to `move` and returns {session, chosen}.
func _prepare(sd: int, mv: int) -> Dictionary:
	var session: LevelSession = FG.new_session(1, sd)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = sd * 1000 + 1
	var n: int = 0
	while session.state == LevelSession.PLAYING and n < mv:
		n += 1
		var move: Dictionary = LevelBot.choose_move(session.attempt, rng)
		if move.is_empty():
			break
		if n == mv:
			return {"session": session, "chosen": move}
		if move.action == "tap":
			session.tap(move.cell)
		else:
			session.swap(move.from, move.to)
	return {}


func _run() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var test: Node = T.new()
	if a[0] == "find":
		for sd in range(1, int(a[1]) + 1):
			var p: Dictionary = _prepare(sd, 1)
			if p.is_empty():
				continue
			var session: LevelSession = p.session
			var board: BoardModel = session.board()
			var before: Dictionary = BoardSnapshot.piece_grid(board)
			var ev: Array[BoardEvent] = session.tap(p.chosen.cell) if p.chosen.action == "tap" else session.swap(p.chosen.from, p.chosen.to)
			var steps: Array[Dictionary] = AnimationSteps.build(ev, before, board)
			print("seed %d move 1: chain %d, plan %.2f s, %s" % [sd, test.max_chain(steps), AnimationSteps.total_duration(steps), steps.any(func(x: Dictionary) -> bool: return String(x.type) == "outcome")])
		DirAccess.remove_absolute(ProjectSettings.globalize_path(FG.SAVE_PATH))
		quit()
		return
	var sd2: int = int(a[1])
	var mv: int = int(a[2]) if a.size() > 2 else 1
	var runs: Dictionary = {}
	for mode in ["before", "after"]:
		FallJoin.enabled = mode == "after"
		runs[mode] = await _play(sd2, mv)
	# the column with the most chained pieces (after run), one piece with the most moving spans
	var best_key: String = ""
	var best_spans: int = -1
	var best_ratio: float = 2.0
	for key in (runs.before as Dictionary):   # the piece with the most separate fall spans before the fix (ties: the lowest join ratio), present in both runs
		if not (runs.after as Dictionary).has(key):
			continue
		var spans_n: int = _count_spans(runs.before[key])
		var ratio_n: float = float(test.analyse(_to_landing(runs.before[key])).min_ratio)
		if spans_n > best_spans or (spans_n == best_spans and ratio_n < best_ratio):
			best_spans = spans_n
			best_ratio = ratio_n
			best_key = key
	var lines: PackedStringArray = []
	lines.append("IR-385 fall join speed report: Level 1, seed %d, move %d (28 moves left to 27 in the owner's recording; the recording's seed is not known, this is the closest 4-segment first move from a seed sweep, OQ-408 (c)). Cells per second; frame = 1/60 s." % [sd2, mv])
	lines.append("Piece: %s (column %s), the piece with the most separate fall spans before the fix (ties: the lowest join ratio); the column is the one it falls in." % [best_key, best_key.split(",")[0]])
	var graph: Dictionary = {}
	for mode in ["before", "after"]:
		var xs: Array = (runs[mode] as Dictionary).get(best_key, [])
		var r: Dictionary = test.analyse(_to_landing(xs))
		lines.append("")
		lines.append("%s (%s): min join-speed ratio %.2f, upward frames %d, frames below 70 percent %d, frames at rest between first motion and landing %d, fall spans %d" % [mode.to_upper(), "FallJoin off = the build before this fix" if mode == "before" else "FallJoin on = the combined build", float(r.min_ratio), int(r.up), int(r.drops), int(r.zero), _count_spans(xs)])
		lines.append("  spans: " + _spans(xs))
		lines.append("frame   t(s)     y(cells)  speed(cells/s)")
		var sp: Array = []
		for i in range(xs.size()):
			var v: float = (float(xs[i].y) - float(xs[i - 1].y)) / maxf(float(xs[i].t) - float(xs[i - 1].t), 0.0001) if i > 0 else 0.0
			sp.append(v)
			lines.append("%d   %.3f   %.3f   %.2f" % [i, float(xs[i].t), float(xs[i].y), v])
		graph[mode] = {"t": xs.map(func(p: Dictionary) -> float: return float(p.t)), "v": sp}
		var col_min: float = 1.0
		var col_up: int = 0
		var col_bad: int = 0
		var col_n: int = 0
		for key in (runs[mode] as Dictionary):
			if String(key).split(",")[0] != best_key.split(",")[0]:
				continue
			var rr: Dictionary = test.analyse(_to_landing(runs[mode][key]))
			col_n += 1
			col_min = minf(col_min, float(rr.min_ratio))
			col_up += int(rr.up)
			if int(rr.drops) + int(rr.zero) + int(rr.up) > 0:
				col_bad += 1
		lines.insert(lines.find("") + 0, "")
		lines.append("COLUMN %s: %d pieces, min ratio %.2f, upward frames %d, pieces failing the join rule %d" % [mode.to_upper(), col_n, col_min, col_up, col_bad])
	_draw(graph)
	lines.append("")
	lines.append("Graph: screenshots/fall_join_speed_level1.png (red = before, green = after; x = time, y = speed).")
	print("\n".join(lines))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(FG.SAVE_PATH))
	quit()


## Plays the move on a real view and queue; returns {"x,y0": series} of vertical movers (series = [{t, y, x}] in cells).
func _play(sd: int, mv: int) -> Dictionary:
	var p: Dictionary = _prepare(sd, mv)
	var session: LevelSession = p.session
	var view: GreyboxBoardView = GreyboxBoardView.new()
	root.add_child(view)
	view.setup(session.board())
	var q: AnimationQueue = AnimationQueue.new()
	q.stage = view
	root.add_child(q)
	Engine.max_fps = 60
	var board: BoardModel = session.board()
	var before: Dictionary = BoardSnapshot.piece_grid(board)
	var events: Array[BoardEvent] = session.tap(p.chosen.cell) if p.chosen.action == "tap" else session.swap(p.chosen.from, p.chosen.to)
	var frames: Array = []
	var t0: int = Time.get_ticks_usec()
	q.play(events, before, board)
	while true:
		var t: float = float(Time.get_ticks_usec() - t0) / 1000000.0
		frames.append({"t": t, "pics": R10._snapshot(view)})
		if not q.is_playing() or t > 6.0:
			break
		await process_frame
	var cell_px: float = float(view.cell_size)
	var series: Dictionary = {}
	for f in frames:
		for id in f.pics:
			var pic: Dictionary = f.pics[id]
			if not bool(pic.visible):
				continue
			if not series.has(id):
				series[id] = []
			series[id].append({"t": float(f.t), "y": (pic.pos as Vector2).y / cell_px, "x": (pic.pos as Vector2).x / cell_px})
	var out: Dictionary = {}
	for id in series:
		var xs: Array = series[id]
		if xs.size() < 6:
			continue
		var vertical: bool = true
		var moved: bool = false
		for pt in xs:
			if absf(float(pt.x) - float(xs[0].x)) > 0.02:
				vertical = false
			if float(pt.y) > float(xs[0].y) + 0.5:
				moved = true
		if vertical and moved:
			out["%d,%.1f" % [int(float(xs[0].x)), float(xs[0].y)]] = xs
	view.queue_free()
	q.queue_free()
	await process_frame
	return out


func _count_spans(xs: Array) -> int:
	var n: int = 0
	var moving_before: bool = false
	for i in range(1, xs.size()):
		var moving: bool = absf(float(xs[i].y) - float(xs[i - 1].y)) > 0.0005
		if moving and not moving_before:
			n += 1
		moving_before = moving
	return n


func _spans(xs: Array) -> String:
	var out: PackedStringArray = []
	var i: int = 1
	while i < xs.size():
		var moving: bool = absf(float(xs[i].y) - float(xs[i - 1].y)) > 0.0005
		var j: int = i
		while j < xs.size() and (absf(float(xs[j].y) - float(xs[j - 1].y)) > 0.0005) == moving:
			j += 1
		out.append(("move %.3f-%.3f y %.2f>%.2f" % [float(xs[i - 1].t), float(xs[j - 1].t), float(xs[i - 1].y), float(xs[j - 1].y)]) if moving else ("rest %d frames" % (j - i)))
		i = j
	return " | ".join(out)


func _draw(graph: Dictionary) -> void:
	var w: int = 720
	var h: int = 320
	var img: Image = Image.create(w, h, false, Image.FORMAT_RGB8)
	img.fill(Color.WHITE)
	var vmax: float = 1.0
	var tmax: float = 0.1
	for mode in graph:
		for v in graph[mode].v:
			vmax = maxf(vmax, float(v))
		for t in graph[mode].t:
			tmax = maxf(tmax, float(t))
	for mode in graph:
		var col: Color = Color(0.85, 0.15, 0.15) if mode == "before" else Color(0.1, 0.6, 0.2)
		var ts: Array = graph[mode].t
		var vs: Array = graph[mode].v
		var prev: Vector2 = Vector2(-1, -1)
		for i in range(ts.size()):
			var pt: Vector2 = Vector2(20.0 + float(ts[i]) / tmax * float(w - 40), float(h - 20) - maxf(float(vs[i]), 0.0) / vmax * float(h - 40))
			if prev.x >= 0.0:
				var steps_n: int = int(maxf(absf(pt.x - prev.x), absf(pt.y - prev.y))) + 1
				for s in range(steps_n + 1):
					var q: Vector2 = prev.lerp(pt, float(s) / float(steps_n))
					img.set_pixel(clampi(int(q.x), 0, w - 1), clampi(int(q.y), 0, h - 1), col)
			prev = pt
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://screenshots"))
	img.save_png(ProjectSettings.globalize_path("res://screenshots/fall_join_speed_level1.png"))


## The series up to the first frame at the piece's final cell (the landing squash after it is not a join).
func _to_landing(xs: Array) -> Array:
	var final_y: float = float(xs[xs.size() - 1].y)
	for i in range(xs.size()):
		if float(xs[i].y) >= final_y - 0.05:
			return xs.slice(0, i + 1)
	return xs
