# Throwaway: plays N moves on a level in a real window, then 1.0 s and 3.0 s after the plan ends dumps every dim CanvasItem on the board and saves a picture.
# Usage: GODOT --path <proj> --resolution 540x960 -s <this file> -- <level> [moves]
extends SceneTree

const SAVE: String = "user://zf_shadow.json"
var _level: int = 5
var _moves: int = 4
var _scene: Control = null
var _frame: int = 0
var _state: String = "boot"
var _wait: int = 0
var _made: int = 0
var _t_end: int = 0
var _got1: bool = false
var _tag: String = ""
var _pending: Array = []

func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() > 0:
		_level = int(args[0])
	if args.size() > 1:
		_moves = int(args[1])
	_tag = args[2] if args.size() > 2 else "x"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	_scene = (load("res://scenes/greybox/greybox.tscn") as PackedScene).instantiate() as Control
	_scene.set("save_path", SAVE)
	root.add_child(_scene)
	process_frame.connect(_tick)

func _view() -> GreyboxBoardView:
	return _scene.get("board_grid")

func _tick() -> void:
	_frame += 1
	var queue: AnimationQueue = _scene.get("queue")
	match _state:
		"boot":
			if _frame < 6:
				return
			var beats: Array = []
			for i in range(1, 61):
				beats.append(i)
			(_scene.get("save") as SaveService).cancel_attempt()
			var save: SaveService = SaveService.new(SAVE, Callable(_scene, "_now"))
			save.debug_set({"next_level": _level, "coins": 1000, "lives": 5, "seen_beats": beats, "booster_tutorial_done": ["hoof_tap", "tail_slam", "peach_toss", "feather_fan"]})
			_scene.set("save", save)
			_scene.call("_open_level", "res://levels/level_%03d.json" % _level, false)
			_state = "story"
			_wait = 40
		"story", "prepare":
			_wait -= 1
			if _wait > 0:
				return
			var guard: int = 0
			while _scene.get("_story") != null and guard < 6:
				_scene.call("_on_story_skip")
				guard += 1
			if bool(_scene.get("_choosing")):
				_scene.set("_pre_selected", [])
				_scene.call("_on_pre_start")
				_wait = 40
				return
			if _state == "story":
				_state = "prepare"
				_wait = 40
				return
			_state = "move"
		"move":
			if queue.is_playing():
				return
			if _made >= _moves:
				quit(0)
				return
			var session: LevelSession = _scene.get("session")
			var hint: Dictionary = HintFinder.find(session.board(), {})
			if String(hint.kind) != "swap":
				print("no swap")
				quit(0)
				return
			_made += 1
			print("--- level %d move %d swap %s" % [_level, _made, str(hint.cells)])
			_scene.call("_do", {"action": "swap", "from": hint.cells[0], "to": hint.cells[1]})
			_state = "play"
			_wait = 10
		"play":
			_sample()
			_wait -= 1
			if _wait > 0 or queue.is_playing():
				return
			_t_end = Time.get_ticks_msec()
			for c in _seen.keys():
				if _seen[c][1] - _seen[c][0] > 350:
					print("  HELD cell ", c, " lasted ", _seen[c][1] - _seen[c][0], " ms (to plan end)")
			_seen.clear()
			_got1 = false
			_state = "after"
		"after":
			var dt: int = Time.get_ticks_msec() - _t_end
			if dt >= 1000 and not _got1:
				_got1 = true
				_report("1s", _made)
			if dt >= 3000:
				_report("3s", _made)
				_state = "resync"
				_wait = 6
		"resync":
			_wait -= 1
			if _wait > 0:
				return
			var img2: Image = root.get_texture().get_image()
			var a: Image = _pending[0]
			var diff: int = 0
			var minx: int = 9999
			var maxx: int = -1
			var miny: int = 9999
			var maxy: int = -1
			for y in range(0, 480, 2):
				for x in range(0, 540, 2):
					var c1: Color = a.get_pixel(x, y)
					var c2: Color = img2.get_pixel(x, y)
					if absf(c1.r - c2.r) + absf(c1.g - c2.g) + absf(c1.b - c2.b) > 0.15:
						diff += 1
						minx = mini(minx, x)
						maxx = maxi(maxx, x)
						miny = mini(miny, y)
						maxy = maxi(maxy, y)
			print("  RESYNC diff samples=", diff, " bbox=", minx, ",", miny, " - ", maxx, ",", maxy)
			img2.save_png(String(_pending[1]).replace("_3s", "_resync"))
			_state = "move"

func _report(tag: String, n: int) -> void:
	var v: GreyboxBoardView = _view()
	var img: Image = root.get_texture().get_image()
	var xf: Transform2D = v.get_global_transform_with_canvas()
	var cs: float = v.cell_size * xf.get_scale().x
	var b: BoardModel = (_scene.get("session") as LevelSession).board()
	var r: Rect2 = Rect2(xf.origin * 0.5, Vector2(b.width, b.height) * cs * 0.5)
	var crop: Image = img.get_region(Rect2i(Vector2i(maxi(int(r.position.x), 0), maxi(int(r.position.y), 0)), Vector2i(mini(int(r.size.x), 540), mini(int(r.size.y), 960))))
	var out: String = ProjectSettings.globalize_path("res://screenshots/shadow/%s_L%d_m%d_%s.png" % [_tag, _level, n, tag])
	DirAccess.make_dir_recursive_absolute(out.get_base_dir())
	crop.save_png(out)
	print("[%s] held_tiles=%d held_dead=%d hplan=%d" % [tag, (v.get("_held_tiles") as Dictionary).size(), (v.get("_held_dead") as Dictionary).size(), (v.get("_hplan") as Array).size()])
	_walk(v, v, 0)
	var counts: String = ""
	for ch in v.get_children():
		counts += "%s=%d " % [ch.name, ch.get_child_count()]
	print("  layers: ", counts, " tiles=", (v.get("_tiles") as Dictionary).size(), " fades=", (v.get("_fades") as Array).size(), " lfades=", (v.get("_lantern_fades") as Dictionary).size())
	if tag == "3s":
		v.call("sync_to_board")
		_pending = [img, out]
	for y in range(b.height):
		for x in range(b.width):
			if b.is_playable(x, y) and (b.overlay_id(x, y) != "" or b.underlay_id(x, y) != "" or b.content_id(x, y) != ""):
				print("  CELL ", x, ",", y, " kind=", b.get_kind(x, y), " ov=", b.overlay_id(x, y), " un=", b.underlay_id(x, y), " content=", b.content_id(x, y), " color=", b.get_color(x, y), " tile=", (v.get("_tiles") as Dictionary).has(Vector2i(x, y)), " vis=", ((v.get("_tiles") as Dictionary)[Vector2i(x, y)] as CanvasItem).visible if (v.get("_tiles") as Dictionary).has(Vector2i(x, y)) else "-", " mod=", ((v.get("_tiles") as Dictionary)[Vector2i(x, y)] as CanvasItem).modulate if (v.get("_tiles") as Dictionary).has(Vector2i(x, y)) else "-")

func _walk(n: Node, root_n: Node, depth: int) -> void:
	var ci: CanvasItem = n as CanvasItem
	if ci != null and ci != root_n:
		var vis: bool = ci.is_visible_in_tree()
		if vis and (ci.modulate.a < 0.999 or ci.self_modulate.a < 0.999 or ci.modulate.r < 0.97):
			print("  DIM ", root_n.get_path_to(n), " ", n.get_class(), " mod=", ci.modulate, " self=", ci.self_modulate, " pos=", ci.get("position"))
	for c in n.get_children():
		_walk(c, root_n, depth + 1)

var _seen: Dictionary = {}
func _sample() -> void:
	var v: GreyboxBoardView = _view()
	var now: int = Time.get_ticks_msec()
	var held: Dictionary = v.get("_held_tiles")
	for c in held:
		var tl: GreyboxPieceTile = held[c]
		if not _seen.has(c):
			_seen[c] = [now, now, tl.modulate.a]
		_seen[c][1] = now
		_seen[c][2] = tl.modulate.a
	for c in _seen.keys():
		if not held.has(c) and _seen[c][1] < now - 200:
			var d: int = _seen[c][1] - _seen[c][0]
			if d > 350:
				print("  HELD cell ", c, " lasted ", d, " ms")
			_seen.erase(c)
