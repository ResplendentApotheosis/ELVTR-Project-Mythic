# Clip view probe (animation playtest B, Phase A): plays N level-bot moves on the REAL game screen (540 x 960 window, throwaway save) and, every drawn frame,
# reads every picture (groups piece_pictures = live, dying_pictures = fading). Per move it prints: wall time, plan total, longest stretch where nothing on the board changed,
# longest time a cell had NO live picture on it (counted from the first frame it was uncovered = the pop start), hard vanishes (a full-size opaque picture that is
# gone the next frame), hard appearances (a full-size opaque picture that shows up inside the board with no fade), and the slowest frame.
# Usage: "$GODOT_BIN" --path . --resolution 540x960 -s res://tools/timing/clip_view.gd -- <level> <moves> <seed>
# Check: ends with "CLIP VIEW DONE". Read-only for the game; the save is a throwaway (user://zf_clip_view.json).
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
var _t0_us: int = 0
var _last_us: int = 0
var _still_run: float = 0.0
var _still_max: float = 0.0
var _moved_once: bool = false
var _vanish: int = 0
var _appear: int = 0
var _uncovered_since: Dictionary = {}
var _empty_max: float = 0.0
var _empty_cell: Vector2i = Vector2i(-1, -1)
var _worst_frame: float = 0.0
var _plan_total: float = 0.0
var _cells0: Array[Vector2i] = []
var _move_desc: String = ""
var _left: int = 0
var _kinds: String = ""
var _ev: PackedStringArray = []
var _obs_prev: Dictionary = {}
var _obs_swap: int = 0
var _trace_id: int = 0
var _obs_cut: int = 0
var _obs_fade: int = 0
var _strip_move: int = int(OS.get_environment("STRIP_MOVE")) if OS.get_environment("STRIP_MOVE") != "" else -1   # STRIP_MOVE=<n> STRIP_OUT=<png>: contact sheet of move n (a frame every STRIP_EVERY frames, default 3)
var _strip: Array[Image] = []
var _strip_frame: int = 0


func _initialize() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	_level = int(a[0])
	_max_moves = int(a[1])
	_rng.seed = int(a[2]) * 1000 + _level
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://zf_clip_view.json"))
	_scene = (load(SCENE) as PackedScene).instantiate() as Control
	_scene.set("save_path", "user://zf_clip_view.json")
	root.add_child(_scene)
	process_frame.connect(_tick)
	_wait = 30
	_stage = "boot"


func _cell_of(pic: Node2D, view: Node2D) -> Vector2:
	var p: Vector2 = view.to_local(pic.global_position)
	var cs: float = float(view.get("cell_size"))
	return Vector2(p.x / cs - 0.5, p.y / cs - 0.5)   # a picture sits at its cell centre


func _snapshot(view: Node2D) -> Dictionary:
	var snap: Dictionary = {}
	for g in ["piece_pictures", "dying_pictures"]:
		for n in get_nodes_in_group(g):
			var d: Node2D = n as Node2D
			if d == null or not d.is_inside_tree() or d.is_queued_for_deletion():
				continue
			snap[d.get_instance_id()] = {"cell": _cell_of(d, view), "scale": d.scale.x, "alpha": d.modulate.a * (d.get_parent() as CanvasItem).modulate.a if d.get_parent() is CanvasItem else d.modulate.a, "vis": d.visible, "live": g == "piece_pictures"}
	return snap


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
			if _wait > 0:
				return
			if OS.get_environment("SESSION_SEED") != "":   # same board as tests/helpers/fuzz_plan.gd (level, seed): start the session with the fuzz seed, rng as the fuzz bot
				_scene.get("session").start({"pre_boosters": [], "seed": int(OS.get_environment("SESSION_SEED")) * 7919 + _level})
				_scene.call("_show_board")
				_scene.call("_refresh")
				_wait = 30
				_stage = "settle2"
			else:
				_stage = "next"
		"next":
			var queue: AnimationQueue = _scene.get("queue")
			var sess: LevelSession = _scene.get("session")
			if queue.is_playing():
				return
			if _moves >= _max_moves or sess.state != LevelSession.PLAYING:
				print("CLIP VIEW DONE")
				quit(0)
				return
			var view: Node2D = _scene.get("board_grid")
			var move: Dictionary = LevelBot.choose_move(sess.attempt, _rng)
			if move.is_empty():
				print("no move")
				quit(0)
				return
			_moves += 1
			_left = sess.moves_left()
			_move_desc = JSON.stringify(move)
			_prev = _snapshot(view)
			_cells0 = []
			for id in _prev:
				var c: Vector2 = _prev[id].cell
				_cells0.append(Vector2i(roundi(c.x), roundi(c.y)))
			_still_run = 0.0
			_still_max = 0.0
			_moved_once = false
			_vanish = 0
			_appear = 0
			_uncovered_since.clear()
			_ev = []
			_obs_swap = 0
			_obs_cut = 0
			_obs_fade = 0
			_obs_prev = _obs_state(view)
			_empty_max = 0.0
			_empty_cell = Vector2i(-1, -1)
			_worst_frame = 0.0
			_t0_us = Time.get_ticks_usec()
			_last_us = _t0_us
			_scene.call("_do", move)
			var q2: AnimationQueue = _scene.get("queue")
			_plan_total = AnimationSteps.total_duration(q2.current_plan)
			var ks: Dictionary = {}
			for st in q2.current_plan:
				ks[String(st.type)] = int(ks.get(String(st.type), 0)) + 1
			_kinds = JSON.stringify(ks)
			_stage = "playing"
		"playing":
			var queue2: AnimationQueue = _scene.get("queue")
			var view2: Node2D = _scene.get("board_grid")
			var now: int = Time.get_ticks_usec()
			var dt: float = float(now - _last_us) / 1e6
			_last_us = now
			_worst_frame = maxf(_worst_frame, dt)
			var snap: Dictionary = _snapshot(view2)
			var changed: bool = false
			var t: float = float(now - _t0_us) / 1e6
			for id in snap:
				if not _prev.has(id):
					changed = true
					var s: Dictionary = snap[id]
					var c: Vector2 = s.cell
					if bool(s.live) and float(s.alpha) > 0.95 and absf(float(s.scale) - 1.0) < 0.06 and c.y > -0.3 and c.y < 8.7 and c.x > -0.3 and c.x < 8.7:
						_appear += 1
						_ev.append("+%.2f(%.1f,%.1f)" % [t, c.x, c.y])
				else:
					var p: Dictionary = _prev[id]
					var s2: Dictionary = snap[id]
					if (p.cell as Vector2).distance_to(s2.cell) > 0.003 or absf(float(p.scale) - float(s2.scale)) > 0.003 or absf(float(p.alpha) - float(s2.alpha)) > 0.003 or p.vis != s2.vis:
						changed = true
			for id in _prev:
				if not snap.has(id):
					changed = true
					var p2: Dictionary = _prev[id]
					if float(p2.alpha) > 0.95 and float(p2.scale) > 0.95 and bool(p2.vis):
						_vanish += 1
						_ev.append("-%.2f(%.1f,%.1f)" % [t, (p2.cell as Vector2).x, (p2.cell as Vector2).y])
			if changed:
				if _moved_once:
					_still_max = maxf(_still_max, _still_run)
				_moved_once = true
				_still_run = 0.0
			else:
				_still_run += dt
			# cells with no live picture within 0.75 cell
			for c0 in _cells0:
				var covered: bool = false
				for id in snap:
					var s3: Dictionary = snap[id]
					if not bool(s3.live) or not bool(s3.vis):
						continue
					var cc: Vector2 = s3.cell
					if absf(cc.x - float(c0.x)) < 0.75 and absf(cc.y - float(c0.y)) < 0.75:
						covered = true
						break
				if covered:
					if _uncovered_since.has(c0):
						var gap: float = t - float(_uncovered_since[c0])
						if gap > _empty_max:
							_empty_max = gap
							_empty_cell = c0
						_uncovered_since.erase(c0)
				elif not _uncovered_since.has(c0):
					_uncovered_since[c0] = t
			if OS.get_environment("TRACE_DYING") == "1":
				for id in snap:
					if not bool(snap[id].live) and _moves == 1:
						if _trace_id == 0:
							_trace_id = id
						if id == _trace_id:
							print("DYING t=%.3f scale %.3f alpha %.3f cell %s" % [t, snap[id].scale, snap[id].alpha, str(snap[id].cell)])
				if _trace_id != 0 and not snap.has(_trace_id) and _trace_id != -1:
					print("DYING gone at t=%.3f" % t)
					_trace_id = -1
			var obs: Dictionary = _obs_state(view2)
			for k in obs:
				var o: Dictionary = obs[k]
				if o.fading:
					_obs_fade += 1
				if _obs_prev.has(k):
					var q: Dictionary = _obs_prev[k]
					if q.keys != o.keys and not q.fading and not o.fading:
						_obs_swap += 1
						_ev.append("SWAP%.2f%s>%s" % [t, q.keys, o.keys])
			for k in _obs_prev:
				if not obs.has(k) and not _obs_prev[k].fading:
					_obs_cut += 1
			_obs_prev = obs
			_prev = snap
			if _moves == _strip_move:
				_strip_frame += 1
				if _strip_frame % maxi(int(OS.get_environment("STRIP_EVERY")) if OS.get_environment("STRIP_EVERY") != "" else 3, 1) == 0:
					_strip.append(_grab(view2))
			if not queue2.is_playing():
				if _moves == _strip_move and not _strip.is_empty():
					_save_strip()
				print("L%d move %d (left before %d) %s | wall %.2f plan %.2f still %.2f empty %.2f at %s vanish %d appear %d obs_swap %d obs_cut %d obs_fade_frames %d worst_frame %.0f ms | %s | ev %s" % [_level, _moves, _left, _move_desc, t, _plan_total, _still_max, _empty_max, str(_empty_cell), _vanish, _appear, _obs_swap, _obs_cut, _obs_fade, _worst_frame * 1000.0, _kinds, " ".join(_ev.slice(0, 14))])
				_stage = "gap"
				_wait = 20
		"settle2":
			_wait -= 1
			if _wait <= 0:
				_stage = "next"
		"gap":
			_wait -= 1
			if _wait <= 0:
				_stage = "next"


## Obstacle pictures per "layer:cell": the sorted picture keys and whether a cross-fade is running (role old/new) this frame.
func _obs_state(view: Node2D) -> Dictionary:
	var out: Dictionary = {}
	for p in view.call("obstacle_pictures"):
		var k: String = "%s" % [str(p.cell)]
		var e: Dictionary = out.get(k, {"keys": [], "fading": false})
		(e.keys as Array).append(String(p.key))
		if String(p.role) != "only":
			e.fading = true
		out[k] = e
	for k in out:
		(out[k].keys as Array).sort()
	return out


## The board area of the current frame (a copy).
func _grab(view: Node2D) -> Image:
	var img: Image = root.get_viewport().get_texture().get_image()
	var xf: Transform2D = view.get_global_transform_with_canvas()
	var cs: float = float(view.get("cell_size")) * xf.get_scale().x
	var bd: BoardModel = (_scene.get("session") as LevelSession).board()
	var k: float = float(img.get_width()) / root.get_viewport().get_visible_rect().size.x
	var r: Rect2i = Rect2i(Vector2i(int((xf.origin.x - cs * 0.2) * k), int((xf.origin.y - cs * 0.2) * k)), Vector2i(int(cs * (float(bd.width) + 0.4) * k), int(cs * (float(bd.height) + 0.4) * k)))
	return img.get_region(r.intersection(Rect2i(0, 0, img.get_width(), img.get_height())))   # the whole board (a probe aid)


## Writes the grabbed frames as one contact sheet, 8 per row, each shrunk to 160 px, with the frame number in the file's neighbour .txt.
func _save_strip() -> void:
	var size: int = 200
	var cols: int = 6
	var rows: int = int(ceil(float(_strip.size()) / float(cols)))
	var sheet: Image = Image.create(cols * size, rows * size * 3 / 4, false, Image.FORMAT_RGBA8)
	sheet.fill(Color(0.1, 0.1, 0.1))
	for i in range(_strip.size()):
		var im: Image = _strip[i]
		im.resize(size, size * 3 / 4, Image.INTERPOLATE_BILINEAR)
		sheet.blit_rect(im, Rect2i(0, 0, size, size * 3 / 4), Vector2i((i % cols) * size, (i / cols) * size * 3 / 4))
	var out: String = OS.get_environment("STRIP_OUT") if OS.get_environment("STRIP_OUT") != "" else "screenshots/2026-12-27/strip.png"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out).get_base_dir())
	sheet.save_png(ProjectSettings.globalize_path(out))
	print("STRIP saved ", out, " frames ", _strip.size())
	_strip.clear()
