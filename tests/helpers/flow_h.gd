# Helper for the combined-build rules IR-380 to IR-390 (1 Jan 2027): scene recorder with held-layer and per-piece positions, stretch-without-motion scan, a grep of the source, report-file reader.
# Pure parts (still_run, speeds, report_rows) need no scene. Contract: tests/API_CONTRACT_h.md. Check: used by tests/presentation/test_*_ir38*.gd and tests/input/test_refused_taps_ir389.gd.
extends RefCounted

const FP := preload("res://tests/helpers/fuzz_plan.gd")
const R10 := preload("res://tests/helpers/round10.gd")
const P := preload("res://tests/helpers/pace.gd")
const FRAME: float = 1.0 / 60.0


## Longest run (s) in [from, to] with nothing moving on the board (no moving picture, no lantern float, no strict step running), sampled every 1/60 s.
static func still_run(steps: Array, before: Dictionary, from: float, to: float) -> float:
	var typed: Array[Dictionary] = []
	for s in steps:
		typed.append(s)
	var starts: Array[float] = AnimationSteps.start_times(typed)
	var worst: float = 0.0
	var run_from: float = -1.0
	var t: float = from
	while t <= to + 0.0001:
		var moving: bool = not PictureTimeline.moving_at(steps, t, before).is_empty() or not PictureTimeline.lantern_floats_at(steps, t).is_empty()
		if not moving:
			for i in range(typed.size()):
				var ty: String = String(typed[i].type)
				var d: float = float(typed[i].get("duration", 0.0))
				if d > 0.0 and (FP.STRICT.has(ty) or ty == "pop_in") and starts[i] <= t + 0.0001 and t < starts[i] + d - 0.0001:
					moving = true
					break
		if moving:
			run_from = -1.0
		else:
			if run_from < 0.0:
				run_from = t
			worst = maxf(worst, t - run_from + FRAME)
		t += FRAME
	return worst


## Per-frame speeds (cells per second) of one track: frames = Array of {t, y}. Returns Array of {t, v} (v = dy / dt, positive = down).
static func speeds(track: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i in range(1, track.size()):
		var dt: float = float(track[i].t) - float(track[i - 1].t)
		if dt <= 0.0:
			continue
		out.append({"t": float(track[i].t), "v": (float(track[i].y) - float(track[i - 1].y)) / dt})
	return out


## Every .gd / .tscn line under `dirs` matching the regex (same as pace.gd grep).
static func grep(dirs: Array, pattern: String) -> Array[Dictionary]:
	return P.grep(dirs, pattern)


## A report file under res://reports/timing as text, or "" when missing.
static func report_text(name: String) -> String:
	var path: String = "res://reports/timing/%s" % name
	if not FileAccess.file_exists(path):
		return ""
	return FileAccess.get_file_as_string(path)


## Number of lines of `text` that start (after blanks) with a number: the data rows of a table.
static func numeric_rows(text: String) -> int:
	var re: RegEx = RegEx.new()
	re.compile("^\\s*-?\\d+(\\.\\d+)?[\\s,|]")
	var n: int = 0
	for line in text.split("\n"):
		if re.search(line) != null:
			n += 1
	return n


## Plays one move through a real board view and queue and records every frame: {"t", "pics": {node id: {pos, alpha, kind, visible, y}}, "held": [{alpha, modulate, kind}], "dying": ...}.
## `move` is a Callable(board) -> Array[BoardEvent]. Restores Engine.max_fps. Headless: frames come from process_frame.
static func record(test: GutTest, s: Dictionary, move: Callable, limit: float = 6.0) -> Dictionary:
	var board: BoardModel = s.board
	var view: GreyboxBoardView = s.view
	var q: AnimationQueue = s.q
	var old_fps: int = Engine.max_fps
	Engine.max_fps = 60
	var before: Dictionary = BoardSnapshot.piece_grid(board)
	var events: Array[BoardEvent] = move.call(board)
	var frames: Array[Dictionary] = []
	var t0: int = Time.get_ticks_usec()
	q.play(events, before, board)
	var plan_seen: Array = []
	var prev_snap: Dictionary = {}
	while true:
		var t: float = float(Time.get_ticks_usec() - t0) / 1000000.0
		var held: Array[Dictionary] = []
		var layer: Node = view.find_child("Held", false, false)
		if layer != null:
			for c in layer.get_children():
				var item: CanvasItem = c as CanvasItem
				if item == null or not item.visible:
					continue
				var look: Dictionary = {}
				if "look" in c:
					look = c.get("look") as Dictionary
				held.append({"alpha": item.modulate.a, "modulate": item.modulate, "kind": String(look.get("kind", ""))})
		if plan_seen.is_empty() and not q.current_plan.is_empty():
			plan_seen = q.current_plan.duplicate()
		var pics: Dictionary = R10._snapshot(view)
		var dying: Dictionary = R10._snapshot(view, R10.DYING_GROUP)
		var moving: bool = not dying.is_empty()
		for id in pics:
			if not prev_snap.has(id):
				moving = true
			else:
				var a: Dictionary = prev_snap[id]
				var b: Dictionary = pics[id]
				if (a.pos as Vector2).distance_to(b.pos) > 0.3 or absf(float(a.scale) - float(b.scale)) > 0.01 or bool(a.visible) != bool(b.visible):
					moving = true   # a 3 percent idle pulse changes the scale by far less than 0.01 per frame
		for id in prev_snap:
			if not pics.has(id):
				moving = true
		prev_snap = pics
		frames.append({"t": t, "pics": pics, "dying": dying, "held": held, "moving": moving})
		if not q.is_playing() or t > limit:
			break
		await test.get_tree().process_frame
	Engine.max_fps = old_fps
	return {"frames": frames, "events": events, "before": before, "steps": plan_seen}
