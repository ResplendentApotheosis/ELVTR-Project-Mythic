# Measures why movement looks jerky. Two modes (read-only: it never changes src/ or scenes/).
#   plans : lists, for each move, the steps of its AnimationSteps plan and the stretches where nothing moves (no window needed).
#   frames: opens the real game screen (540 x 960 window, throwaway save), plays each move and records every frame's time.
# Usage: "$GODOT_BIN" --path . -s res://tools/timing/jerk_probe.gd -- plans
#        "$GODOT_BIN" --path . -s res://tools/timing/jerk_probe.gd -- frames [novsync]   (add --disable-vsync to Godot for uncapped times)
# Check: prints one block per move; "frames" ends with a line "DONE".
extends SceneTree

const SCENE: String = "res://scenes/greybox/greybox.tscn"
const LEVEL: String = "res://levels/level_010.json"
const COLORS: Array[String] = ["R", "Y", "B", "G"]
const GAP_LIMIT: float = 0.05
const MOVES: Array[String] = ["swap_plain", "cascade", "rocket", "firecracker", "crane", "orb_rocket", "orb_firecracker", "orb_crane", "orb_orb", "crane_crane"]
# types whose picture moves from their start (the rest are bookkeeping)
const MOVING: Array[String] = ["swap", "invalid_swap", "wave", "special", "convert", "fall", "spawn", "spin", "special_bounce", "crane_react",
	"crane_knock", "crane_thud", "pop_in", "hit", "collect", "shuffle", "light_up", "ally_free", "dew_given", "gourd_opened", "debris", "finale_intro"]

var _mode: String = "plans"
var _scene: Control = null
var _proxy: Node = null
var _state: String = "boot"
var _frames_in_state: int = 0
var _queue_pass: int = 0          # 0 = cold pass (first time anything is used), 1 = warm pass
var _move_index: int = 0
var _rec: Array[Dictionary] = []   # one dict per recorded frame
var _last_us: int = 0
var _step_log: Array[Dictionary] = []
var _results: Array[Dictionary] = []
var _prev_nodes: int = 0
var _save_path: String = "user://zf_jerk_probe_save.json"
var _t_play_us: int = 0
var _off_plain: Vector2i = Vector2i.ZERO   # frames mode moves the test pieces away from level 10's shrine
var _off_special: Vector2i = Vector2i.ZERO
var _t_start: int = 0
var _t_pre: int = 0
var _t_post: int = 0
var _do_us: int = 0


# ---------------------------------------------------------------- start

func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_mode = args[0] if not args.is_empty() else "plans"
	if _mode == "frames":
		_off_plain = Vector2i(0, -3)
		_off_special = Vector2i(-3, 2)
	if _mode == "plans":
		_run_plans()
		quit(0)
		return
	var packed: PackedScene = load(SCENE) as PackedScene
	_scene = packed.instantiate() as Control
	_scene.set("save_path", _save_path)   # a throwaway save: the real one is never opened
	process_frame.connect(func() -> void: _t_start = Time.get_ticks_usec())
	RenderingServer.frame_pre_draw.connect(func() -> void: _t_pre = Time.get_ticks_usec())
	RenderingServer.frame_post_draw.connect(func() -> void: _t_post = Time.get_ticks_usec())
	root.add_child(_scene)
	_state = "boot"


# ---------------------------------------------------------------- plans mode

func _run_plans() -> void:
	var out: Array[String] = []
	for id in MOVES:
		var board: BoardModel = _plain_board(id, 3)
		var before: Dictionary = BoardSnapshot.piece_grid(board)
		var t0: int = Time.get_ticks_usec()
		var events: Array[BoardEvent] = _do_move(id, board)
		var t1: int = Time.get_ticks_usec()
		var steps: Array[Dictionary] = AnimationSteps.build(events, before, board)
		var t2: int = Time.get_ticks_usec()
		var starts: Array[float] = AnimationSteps.start_times(steps)
		out.append("## %s  total %.2f s, steps %d, resolve %.1f ms, build plan %.1f ms (headless)" % [id, AnimationSteps.total_duration(steps), steps.size(), float(t1 - t0) / 1000.0, float(t2 - t1) / 1000.0])
		for i in range(steps.size()):
			var s: Dictionary = steps[i]
			out.append("  #%d %-13s start %.3f dur %.3f%s%s%s" % [i, String(s.type), starts[i], float(s.get("duration", 0.0)),
				(" with=%d" % int(s.with)) if s.has("with") else "", (" name=%s" % String(s.name)) if s.has("name") else "", (" blast_at=%.3f (view fires it at start+blast_at = %.3f)" % [float(s.blast_at), starts[i] + float(s.blast_at)]) if s.has("blast_at") else ""])
		var spans: Array[Vector2] = _motion_spans(steps, starts)
		var gaps: Array[Vector3] = _gaps(spans, AnimationSteps.total_duration(steps))
		var total: float = 0.0
		for g in gaps:
			total += g.z
			out.append("  GAP %.3f -> %.3f  = %.3f s" % [g.x, g.y, g.z])
		out.append("  idle total (gaps over %.2f s): %.3f s" % [GAP_LIMIT, total])
	print("\n".join(out))


## The seconds during which something visibly moves (see MOVING; a Firecracker's blast_at wait and a lift-only clear are not motion).
func _motion_spans(steps: Array[Dictionary], starts: Array[float]) -> Array[Vector2]:
	var spans: Array[Vector2] = []
	for i in range(steps.size()):
		var s: Dictionary = steps[i]
		var d: float = float(s.get("duration", 0.0))
		var t: String = String(s.type)
		if d <= 0.0:
			continue
		if t == "clear":
			var lifted: Array = s.get("lifted", [])
			if bool(s.get("skip_pop", false)) or lifted.size() >= (s.cells as Array).size():
				continue
			spans.append(Vector2(starts[i], starts[i] + d))
		elif t == "fire":
			var nm: String = String(s.get("name", ""))
			if nm == "crane_target":
				continue
			var wait: float = float(s.get("blast_at", 0.0)) - starts[i]
			if wait > 0.0 and nm == "blast":   # blast_at is absolute seconds
				spans.append(Vector2(starts[i], starts[i] + float(s.get("swell", 0.0))))
				spans.append(Vector2(starts[i] + wait, starts[i] + d))
			else:
				spans.append(Vector2(starts[i], starts[i] + d))
		elif MOVING.has(t):
			spans.append(Vector2(starts[i], starts[i] + d))
	spans.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	return spans


func _gaps(spans: Array[Vector2], end_all: float) -> Array[Vector3]:
	var gaps: Array[Vector3] = []
	var covered: float = 0.0
	for s in spans:
		if s.x - covered > GAP_LIMIT:
			gaps.append(Vector3(covered, s.x, s.x - covered))
		covered = maxf(covered, s.y)
	return gaps


func _plain_board(id: String, seed_value: int) -> BoardModel:
	var board: BoardModel = BoardModel.new(9, 9, seed_value)
	board.auto_shuffle = false
	board.palette = COLORS.duplicate()
	for y in range(9):
		for x in range(9):
			board.set_piece(x, y, "plain", COLORS[(x + 2 * y) % 4])
	_place(board, id)
	return board


## Puts the pieces for move `id` on any board (works for the real level board too).
func _place(board: BoardModel, id: String) -> void:
	match id:
		"swap_plain", "cascade":
			for c in [_p(2, 5), _p(3, 5), _p(4, 6)]:
				board.set_piece(c.x, c.y, "plain", "R")
			if id == "cascade":
				for c in [_p(0, 5), _p(1, 5), _p(2, 4)]:
					board.set_piece(c.x, c.y, "plain", "Y")
		"rocket":
			board.set_piece(_s(4, 4).x, _s(4, 4).y, "rocket_row", "")
		"firecracker":
			board.set_piece(_s(4, 4).x, _s(4, 4).y, "firecracker", "")
		"crane":
			board.set_piece(_s(4, 4).x, _s(4, 4).y, "crane", "")
		"orb_rocket":
			board.set_piece(_s(4, 4).x, _s(4, 4).y, "orb", "")
			board.set_piece(_s(5, 4).x, _s(5, 4).y, "rocket_col", "")
		"orb_firecracker":
			board.set_piece(_s(4, 4).x, _s(4, 4).y, "orb", "")
			board.set_piece(_s(5, 4).x, _s(5, 4).y, "firecracker", "")
		"orb_crane":
			board.set_piece(_s(4, 4).x, _s(4, 4).y, "orb", "")
			board.set_piece(_s(5, 4).x, _s(5, 4).y, "crane", "")
		"orb_orb":
			board.set_piece(_s(4, 4).x, _s(4, 4).y, "orb", "")
			board.set_piece(_s(5, 4).x, _s(5, 4).y, "orb", "")
		"crane_crane":
			board.set_piece(_s(4, 4).x, _s(4, 4).y, "crane", "")
			board.set_piece(_s(5, 4).x, _s(5, 4).y, "crane", "")


func _intent(id: String) -> Dictionary:
	match id:
		"swap_plain", "cascade":
			return {"action": "swap", "from": _p(4, 5), "to": _p(4, 6)}
		"rocket", "firecracker", "crane":
			return {"action": "tap", "cell": _s(4, 4)}
	return {"action": "swap", "from": _s(4, 4), "to": _s(5, 4)}


func _do_move(id: String, board: BoardModel) -> Array[BoardEvent]:
	var it: Dictionary = _intent(id)
	if String(it.action) == "tap":
		return MatchResolver.tap(board, it.cell)
	return MatchResolver.swap(board, it.from, it.to)


# ---------------------------------------------------------------- frames mode

## Stands in for the board view as the queue's stage: logs each step and how long the view took to start it.
class StageProxy:
	extends Node
	var target: Node = null
	var log: Array[Dictionary] = []
	func play_step(step: Dictionary) -> void:
		var t0: int = Time.get_ticks_usec()
		var n0: int = int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
		target.play_step(step)
		log.append({"frame": Engine.get_process_frames(), "type": String(step.type), "name": String(step.get("name", "")),
			"us": Time.get_ticks_usec() - t0, "nodes": int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)) - n0})


func _process(_delta: float) -> bool:
	if _mode != "frames":
		return false
	var now: int = Time.get_ticks_usec()
	var interval_ms: float = float(now - _last_us) / 1000.0 if _last_us > 0 else 0.0
	_last_us = now
	_frames_in_state += 1
	match _state:
		"boot":
			if _frames_in_state == 5:
				_open_level()
				_state = "wait_level"
				_frames_in_state = 0
		"wait_level":
			if _frames_in_state == 30:
				_dismiss_overlays()
				_state = "prepare"
				_frames_in_state = 0
		"prepare":
			if _frames_in_state == 1 and (_move_index > 0 or _queue_pass > 0):
				var sv: SaveService = _scene.get("save")
				sv.cancel_attempt()
				sv.debug_set({"next_level": 10, "lives": 5})
				_scene.call("_open_level", LEVEL, false)
			if _frames_in_state == 30:
				_dismiss_overlays()
				_prepare_move(MOVES[_move_index])
			if _frames_in_state == 70:
				_rec.clear()
				_proxy.log.clear()
				_prev_nodes = int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
				var _s: LevelSession = _scene.get("session")
				if _move_index == 0 and _queue_pass == 0:
					print("DIAG state=", _s.state, " busy-queue=", (_scene.get("queue") as AnimationQueue).is_playing(), " home=", (_scene.get("home_view") as Control).visible, " input=", _scene.get("input") != null, " story=", _scene.get("_story") != null, " lvl=", _s.level_id())
				if _queue_pass == 1 and MOVES[_move_index].begins_with("orb"):
					_breakdown(MOVES[_move_index])
					_state = "record"
					_frames_in_state = 0
					return false
				var t_do: int = Time.get_ticks_usec()
				_scene.call("_do", _intent(MOVES[_move_index]))
				_do_us = Time.get_ticks_usec() - t_do
				print("DIAG after do playing=", (_scene.get("queue") as AnimationQueue).is_playing())
				_state = "record"
				_frames_in_state = 0
		"record":
			_record(interval_ms)
			var q: AnimationQueue = _scene.get("queue")
			if not q.is_playing() and _frames_in_state > 25:
				_finish_move()
	return false


func _open_level() -> void:
	var save: SaveService = SaveService.new(_save_path, Callable(_scene, "_now"))
	var beats: Array = []
	for i in range(1, 61):
		beats.append(i)
	save.debug_set({"next_level": 10, "coins": 1000, "lives": 5, "seen_beats": beats})
	_scene.set("save", save)
	_scene.call("_open_level", LEVEL, false)
	var queue: AnimationQueue = _scene.get("queue")
	var grid: GreyboxBoardView = _scene.get("board_grid")
	_proxy = StageProxy.new()
	(_proxy as StageProxy).target = grid
	_scene.add_child(_proxy)
	queue.stage = _proxy


func _dismiss_overlays() -> void:
	if _scene.get("_story") != null:
		_scene.call("_on_story_skip")


func _prepare_move(id: String) -> void:
	var session: LevelSession = _scene.get("session")
	var board: BoardModel = session.board()
	board.auto_shuffle = false
	board.palette = COLORS.duplicate()
	for y in range(board.height):
		for x in range(board.width):
			if board.is_playable(x, y):
				board.set_piece(x, y, "plain", COLORS[(x + 2 * y) % 4])
	_place(board, id)
	(_scene.get("board_grid") as GreyboxBoardView).sync_to_board()


func _record(interval_ms: float) -> void:
	var nodes: int = int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	_rec.append({"f": Engine.get_process_frames(), "ms": interval_ms, "proc": float(_t_pre - _t_start) / 1000.0, "sub": float(_t_post - _t_pre) / 1000.0,
		"nodes": nodes, "dn": nodes - _prev_nodes, "obj": int(Performance.get_monitor(Performance.OBJECT_COUNT)),
		"draw": int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		"tex": float(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)) / 1048576.0})
	_prev_nodes = nodes


func _finish_move() -> void:
	var id: String = MOVES[_move_index]
	var n: int = _rec.size()
	var max_ms: float = 0.0
	var over20: int = 0
	var over33: int = 0
	var max_proc: float = 0.0
	var max_draw: int = 0
	var max_nodes: int = 0
	var sum_ms: float = 0.0
	var tex_a: float = 0.0
	var tex_b: float = 0.0
	for r in _rec:
		var ms: float = float(r.ms)
		sum_ms += ms
		max_ms = maxf(max_ms, ms)
		if ms > 20.0:
			over20 += 1
		if ms > 33.4:
			over33 += 1
		max_proc = maxf(max_proc, float(r.proc))
		max_draw = maxi(max_draw, int(r.draw))
		max_nodes = maxi(max_nodes, int(r.nodes))
	if n > 0:
		tex_a = float(_rec[0].tex)
		tex_b = float(_rec[n - 1].tex)
	var ranked: Array[Dictionary] = _rec.duplicate()
	ranked.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.ms) > float(b.ms))
	var lines: Array[String] = []
	lines.append("[%s] %s: %d frames, %.0f ms, avg %.1f, max %.1f ms, >20ms: %d, >33ms: %d, _do() call %.1f ms, max script+tween time in a frame %.2f ms, max draw calls %d, max nodes %d (start %d), tex mem %.1f -> %.1f MB" % [
		"cold" if _queue_pass == 0 else "warm", id, n, sum_ms, sum_ms / maxf(n, 1), max_ms, over20, over33, float(_do_us) / 1000.0, max_proc, max_draw, max_nodes,
		int(_rec[0].nodes) - int(_rec[0].dn) if n > 0 else 0, tex_a, tex_b])
	for k in range(mini(4, ranked.size())):
		var r: Dictionary = ranked[k]
		var steps: Array[String] = []
		for l in _proxy.log:
			if int(l.frame) == int(r.f):
				steps.append("%s%s %dus +%dn" % [l.type, ("/" + l.name) if l.name != "" else "", l.us, l.nodes])
		lines.append("    worst%d: frame+%d  %.1f ms  script %.2f ms  render-submit %.2f ms  draw %d  dNodes %d  steps this frame: %s" % [k + 1, int(r.f) - int(_rec[0].f), float(r.ms), float(r.proc), float(r.sub), int(r.draw), int(r.dn), ", ".join(steps) if not steps.is_empty() else "-"])
	var slow_steps: Array[String] = []
	for l in _proxy.log:
		if int(l.us) > 1500:
			slow_steps.append("%s%s %.1fms" % [l.type, ("/" + l.name) if l.name != "" else "", float(l.us) / 1000.0])
	if not slow_steps.is_empty():
		lines.append("    play_step calls over 1.5 ms: " + ", ".join(slow_steps))
	print("\n".join(lines))
	_move_index += 1
	if _move_index >= MOVES.size():
		_move_index = 0
		_queue_pass += 1
		if _queue_pass >= 2:
			_micro()
			print("DONE")
			quit(0)
			return
	_state = "prepare"
	_frames_in_state = 0


## Cost of the calls that run again and again (microseconds per call, warm cache).
func _micro() -> void:
	var n: int = 3000
	var t0: int = Time.get_ticks_usec()
	for i in range(n):
		PieceArt.fly_texture(i)
	var a: float = float(Time.get_ticks_usec() - t0) / n
	t0 = Time.get_ticks_usec()
	for i in range(n):
		FxArt.texture_for_size("fx_spark", 60.0)
	var b: float = float(Time.get_ticks_usec() - t0) / n
	t0 = Time.get_ticks_usec()
	for i in range(n):
		ResourceLoader.exists("res://assets/board/crane_fly_a.png")
	var c: float = float(Time.get_ticks_usec() - t0) / n
	t0 = Time.get_ticks_usec()
	for i in range(n):
		PieceArt.wing_texture("crane_closed")
	var d: float = float(Time.get_ticks_usec() - t0) / n
	print("MICRO us/call: PieceArt.fly_texture %.2f, FxArt.texture_for_size %.2f, ResourceLoader.exists %.2f, PieceArt.wing_texture(closed) %.2f" % [a, b, c, d])


func _p(x: int, y: int) -> Vector2i:
	return Vector2i(x, y) + _off_plain


func _s(x: int, y: int) -> Vector2i:
	return Vector2i(x, y) + _off_special


## Where the first-frame stall of an Orb combo goes: resolving, snapshot, building the plan, then the screen's own start-up.
func _breakdown(id: String) -> void:
	var session: LevelSession = _scene.get("session")
	var it: Dictionary = _intent(id)
	var t0: int = Time.get_ticks_usec()
	var before: Dictionary = BoardSnapshot.piece_grid(session.board())
	var t1: int = Time.get_ticks_usec()
	var events: Array[BoardEvent] = session.swap(it.from, it.to, false)
	var t2: int = Time.get_ticks_usec()
	var steps: Array[Dictionary] = AnimationSteps.build(events, before, session.board())
	var t3: int = Time.get_ticks_usec()
	AnimationSteps.retime_finale(steps)
	AnimationSteps.needs_skip(steps)
	var t4: int = Time.get_ticks_usec()
	_scene.call("_play", events, before)   # builds the plan again, starts it and refreshes the HUD
	var t5: int = Time.get_ticks_usec()
	_scene.call("_refresh")
	var t6: int = Time.get_ticks_usec()
	print("BREAKDOWN %s: snapshot %.1f ms, session.swap (resolve) %.1f ms, build plan %.1f ms, retime+skip checks %.1f ms, scene._play total %.1f ms (of which _refresh alone %.1f ms), events %d, steps %d" % [
		id, (t1 - t0) / 1000.0, (t2 - t1) / 1000.0, (t3 - t2) / 1000.0, (t4 - t3) / 1000.0, (t5 - t4) / 1000.0, (t6 - t5) / 1000.0, events.size(), steps.size()])
