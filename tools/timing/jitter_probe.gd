# Jitter probe: plays level-bot moves on the REAL game screen and, every frame, samples every picture's place, scale and turn (view-local).
# Reports (a) reversals: a picture that moved >0.5 px one way, then >0.5 px back next frame, (b) idle motion: pictures that change while no move plays,
# (c) the board view's own place. Use --fixed-fps 60 so frames are steady. Read-only for the game; throwaway save.
# Usage: "$GODOT_BIN" --path . --resolution 412x915 --fixed-fps 60 -s res://tools/timing/jitter_probe.gd -- <level> <moves> <seed>
# Check: ends with "JITTER DONE".
extends SceneTree

const SCENE: String = "res://scenes/greybox/greybox.tscn"
var _scene: Control = null
var _level: int = 0
var _max_moves: int = 0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _stage: String = "boot"
var _wait: int = 0
var _moves: int = 0
var _prev: Dictionary = {}
var _prev2: Dictionary = {}
var _frame: int = 0
var _move_frame: int = 0
var _idle_frames: int = 0
var _rev_log: Array[String] = []
var _idle_stats: Dictionary = {}
var _rev_by_frame: Dictionary = {}
var _view_prev: Vector2 = Vector2.ZERO
var _view_moves: int = 0
var _idle_pre: Dictionary = {}
var _idle_total: int = 0
var _rev_total: int = 0
var _desc: String = ""
var _mstart: int = 0
var _hist: Dictionary = {}


func _initialize() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	_level = int(a[0])
	_max_moves = int(a[1])
	_rng.seed = int(a[2]) * 1000 + _level
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://zf_jitter.json"))
	_scene = (load(SCENE) as PackedScene).instantiate() as Control
	_scene.set("save_path", "user://zf_jitter.json")
	root.add_child(_scene)
	process_frame.connect(_tick)
	_wait = 30


func _snap(view: Node2D) -> Dictionary:
	var out: Dictionary = {}
	for g in ["piece_pictures", "dying_pictures"]:
		for n in get_nodes_in_group(g):
			var d: Node2D = n as Node2D
			if d == null or not d.is_inside_tree() or d.is_queued_for_deletion():
				continue
			out[d.get_instance_id()] = {"p": view.to_local(d.global_position), "s": d.scale.x, "r": d.rotation, "k": String(d.get("look").get("kind", "")) if d.get("look") != null else "?", "par": d.get_parent().name}
	return out


func _sample(view: Node2D, playing: bool, label: String) -> void:
	var snap: Dictionary = _snap(view)
	var vp: Vector2 = view.global_position
	if _frame > 0 and vp.distance_to(_view_prev) > 0.01:
		_view_moves += 1
		if _view_moves < 12:
			print("  VIEW moved frame %d (%s move frame %d) %s -> %s" % [_frame, label, _move_frame, str(_view_prev), str(vp)])
	_view_prev = vp
	var nrev: int = 0
	for id in snap:
		if not _prev.has(id):
			continue
		var c: Dictionary = snap[id]
		var p: Dictionary = _prev[id]
		var dp: Vector2 = c.p - p.p
		var h: Array = _hist.get(id, [])
		h.append(snappedf(c.p.y, 0.01))
		if h.size() > 10:
			h.pop_front()
		_hist[id] = h
		if playing and _prev2.has(id):
			var d0: Vector2 = p.p - (_prev2[id].p as Vector2)
			var rev: bool = (absf(dp.x) > 0.5 and absf(d0.x) > 0.5 and signf(dp.x) != signf(d0.x)) or (absf(dp.y) > 0.5 and absf(d0.y) > 0.5 and signf(dp.y) != signf(d0.y))
			if rev:
				nrev += 1
				_rev_total += 1
				if _rev_log.size() < 40:
					_rev_log.append("%s f%d id%d %s/%s d0=%s d1=%s" % [label, _move_frame, id, c.k, c.par, str(d0.snapped(Vector2(0.01, 0.01))), str(dp.snapped(Vector2(0.01, 0.01)))])
		if not playing:
			var ds: float = absf(float(c.s) - float(p.s))
			var dr: float = absf(float(c.r) - float(p.r))
			if dp.length() > 0.05 or ds > 0.0005 or dr > 0.0005:
				_idle_total += 1
				var key: String = "%s/%s" % [c.k, c.par]
				var e: Dictionary = _idle_stats.get(key, {"n": 0, "maxd": 0.0, "maxs": 0.0, "maxr": 0.0})
				e.n += 1
				e.maxd = maxf(e.maxd, dp.length())
				e.maxs = maxf(e.maxs, ds)
				e.maxr = maxf(e.maxr, dr)
				_idle_stats[key] = e
	if nrev >= 3:
		print("  MASS reversal frame %d of %s: %d pictures" % [_move_frame, label, nrev])
		var nowt: float = float(Time.get_ticks_msec() - _mstart) / 1000.0
		var plan: Array = (_scene.get("queue") as AnimationQueue).current_plan
		var sts: Array[float] = AnimationSteps.start_times(plan)
		var near: PackedStringArray = []
		for i in range(plan.size()):
			if sts[i] > nowt - 0.25 and sts[i] < nowt + 0.03:
				near.append("%s@%.3f" % [plan[i].type, sts[i]])
		print("     t=%.3f steps near: %s" % [nowt, ", ".join(near)])
		for i in range(plan.size()):
			if sts[i] > nowt - 0.25 and sts[i] < nowt + 0.1 or sts[i] + float(plan[i].get("duration", 0.0)) > nowt - 0.1 and sts[i] < nowt + 0.1:
				print("       #%d %s start %.3f dur %.3f" % [i, plan[i].type, sts[i], float(plan[i].get("duration", 0.0))])
		var shown: int = 0
		for id in snap:
			if _prev.has(id) and shown < 3 and absf(snap[id].p.y - _prev[id].p.y) > 0.5 and absf(snap[id].p.y - _prev[id].p.y) < 20:
				shown += 1
				print("     y hist ", _hist.get(id), " scale ", snap[id].s)
	_prev2 = _prev
	_prev = snap
	_frame += 1


func _tick() -> void:
	match _stage:
		"boot":
			_wait -= 1
			if _wait > 0:
				return
			_scene.call("_debug_load_level", _level)
			var guard: int = 0
			while _scene.get("_story") != null and guard < 8:
				_scene.call("_on_story_skip")
				guard += 1
			_stage = "settle"
			_wait = 90
		"settle":
			if _scene.get("_story") != null:
				_scene.call("_on_story_skip")
				return
			if bool(_scene.get("_choosing")):
				_scene.call("_on_pre_start")
				_wait = 60
				return
			_wait -= 1
			if _wait <= 0:
				_stage = "next"
		"next":
			var queue: AnimationQueue = _scene.get("queue")
			var sess: LevelSession = _scene.get("session")
			var view: Node2D = _scene.get("board_grid")
			if queue.is_playing():
				return
			# idle stretch of 90 frames before every move
			if _idle_frames < 90:
				_idle_frames += 1
				_sample(view, false, "idle")
				return
			if _moves >= _max_moves or sess.state != LevelSession.PLAYING:
				print("L%d total reversals %d, idle-changing samples %d, view moved in %d frames, cell_size %s" % [_level, _rev_total, _idle_total, _view_moves, str(view.get("cell_size"))])
				for k in _idle_stats:
					print("  IDLE ", k, " ", _idle_stats[k])
				for l in _rev_log:
					print("  REV ", l)
				print("JITTER DONE")
				quit(0)
				return
			var move: Dictionary = LevelBot.choose_move(sess.attempt, _rng)
			if move.is_empty():
				quit(0)
				return
			_moves += 1
			_idle_frames = 0
			_move_frame = 0
			_desc = "m%d %s" % [_moves, JSON.stringify(move)]
			_mstart = Time.get_ticks_msec()
			_scene.call("_do", move)
			_stage = "playing"
		"playing":
			var queue2: AnimationQueue = _scene.get("queue")
			var view2: Node2D = _scene.get("board_grid")
			_move_frame += 1
			_sample(view2, true, _desc)
			if not queue2.is_playing():
				_stage = "next"
