# Measures flicker on the real window (IR-179): a piece sliding steadily across an empty background, then one real move on level 3.
# It films every drawn frame, crops to the moving area and prints FlickerProbe.return_share (0 % = smooth; target 1 % or less).
# Usage: "$GODOT_BIN" --path . --resolution 540x960 -s res://tools/timing/flicker_run.gd     Check: prints "FLICKER steady x.xx %", "FLICKER move x.xx %", "DONE".
extends SceneTree

var _frames: Array = []
var _phase: String = "boot"
var _tile: Node2D = null
var _scene: Control = null
var _count: int = 0
var _crop: Rect2i = Rect2i(0, 0, 10, 10)
var _results: Dictionary = {}
var _wait: int = 0
var _dts: Array[float] = []
var _last_us: int = 0
var _trace: Array = []   # per frame: node id -> [pos, scale, alpha]


func _initialize() -> void:
	process_frame.connect(_tick)


func _grab() -> void:
	var now_us: int = Time.get_ticks_usec()
	if _last_us > 0:
		_dts.append(float(now_us - _last_us) / 1000.0)
	_last_us = now_us
	if _phase == "move" and _scene != null:
		var snap: Dictionary = {}
		for n in get_nodes_in_group("piece_pictures"):
			var d: Node2D = n as Node2D
			snap[d.get_instance_id()] = [d.global_position, d.scale, d.modulate.a, d.rotation]
		_trace.append(snap)
	var img: Image = root.get_texture().get_image()
	_frames.append(img.get_region(_crop))


func _tick() -> void:
	_count += 1
	match _phase:
		"boot":
			var bg: ColorRect = ColorRect.new()
			bg.color = Color(0.93, 0.87, 0.74)
			bg.size = Vector2(1080, 1920)
			root.add_child(bg)
			var look: Dictionary = {"kind": "plain", "color": "R", "item": ""}
			var t: GreyboxPieceTile = GreyboxPieceTile.new()
			t.size = 110.0
			t.set_look(look)
			t.position = Vector2(100, 400)
			root.add_child(t)
			_tile = t
			_phase = "steady_start"
			_wait = 10
		"steady_start":
			_wait -= 1
			if _wait > 0:
				return
			_crop = Rect2i(20, 190, 350, 80)   # window pixels (the window is half the 1080 wide layout)
			_frames.clear()
			var tw: Tween = _tile.create_tween()
			var speed: float = float(OS.get_environment("FLICKER_SPEED")) if OS.get_environment("FLICKER_SPEED") != "" else 300.0
			tw.tween_property(_tile, "position:x", 100.0 + speed * 2.0, 2.0)   # a steady slide (layout pixels a second, default 300)
			_phase = "steady"
			_wait = 120
		"steady":
			_grab()
			_wait -= 1
			if _wait <= 0:
				_results["steady"] = FlickerProbe.return_share(_frames)
				_report_order(_frames)
				print("FLICKER steady %.2f %%" % (100.0 * float(_results["steady"])))
				_tile.queue_free()
				_phase = "scene"
		"scene":
			_scene = (load("res://scenes/greybox/greybox.tscn") as PackedScene).instantiate() as Control
			_scene.set("save_path", "user://zf_flicker_run.json")
			DirAccess.remove_absolute(ProjectSettings.globalize_path("user://zf_flicker_run.json"))
			root.add_child(_scene)
			_phase = "scene_wait"
			_wait = 30
		"scene_wait":
			_wait -= 1
			if _wait > 0:
				return
			_scene.call("_debug_load_level", 3)
			var guard: int = 0
			while _scene.get("_story") != null and guard < 6:
				_scene.call("_on_story_skip")   # the level opens with a story page: close it so the board is on screen
				guard += 1
			_phase = "move_start"
			_wait = 90
		"move_start":
			_wait -= 1
			if _wait > 0:
				return
			var view: Node2D = _scene.get("board_grid")
			var half: Vector2 = view.global_position * 0.5
			_crop = Rect2i(int(half.x), int(half.y), 300, 300)   # the top-left of the board in window pixels
			_crop = _crop.intersection(Rect2i(0, 0, int(root.size.x), int(root.size.y)))
			_dts.clear()
			_last_us = 0
			_frames.clear()
			var rng: RandomNumberGenerator = RandomNumberGenerator.new()
			rng.seed = 5
			var move: Dictionary = LevelBot.choose_move((_scene.get("session") as LevelSession).attempt, rng)   # the real bot picks a real move
			_scene.call("_do", move)
			_phase = "move"
			_wait = 90
		"move":
			_grab()
			_wait -= 1
			if _wait <= 0:
				_results["move"] = FlickerProbe.return_share(_frames)
				print("FLICKER move %.2f %%" % (100.0 * float(_results["move"])))
				_report_frames()
				_report_where()
				_report_returns()
				_report_doubles()
				var rep: Dictionary = FlickerProbe.report(_results)
				print("FLICKER worst %s %.2f %% ok=%s" % [rep.worst, 100.0 * float(rep.worst_share), rep.ok])
				print("DONE")
				quit(0)


## Frame time over the real move: mean, standard deviation, 99th percentile and worst, in milliseconds.
func _report_frames() -> void:
	var sorted: Array[float] = _dts.duplicate()
	sorted.sort()
	if sorted.is_empty():
		return
	var mean: float = 0.0
	for d in sorted:
		mean += d
	mean /= float(sorted.size())
	var var_sum: float = 0.0
	for d in sorted:
		var_sum += (d - mean) * (d - mean)
	print("FRAMES n=%d mean=%.2f ms stddev=%.2f p99=%.2f max=%.2f vsync_mode=%d" % [sorted.size(), mean, sqrt(var_sum / float(sorted.size())), sorted[int(float(sorted.size() - 1) * 0.99)], sorted[sorted.size() - 1], DisplayServer.window_get_vsync_mode()])


## Which picture goes back to a value it had two frames ago (position, scale, alpha, rotation)? Counts per property.
func _report_returns() -> void:
	var counts: Dictionary = {"pos": 0, "scale": 0, "alpha": 0, "rot": 0}
	var moves: int = 0
	var born_dead: int = 0
	var worst: Array[String] = []
	for n in range(2, _trace.size()):
		for id in _trace[n]:
			if not _trace[n - 1].has(id) or not _trace[n - 2].has(id):
				born_dead += 1
				continue
			var a: Array = _trace[n - 2][id]
			var b: Array = _trace[n - 1][id]
			var c: Array = _trace[n][id]
			if (a[0] as Vector2).distance_to(b[0]) > 0.6:
				moves += 1
				if (a[0] as Vector2).distance_to(c[0]) < 0.3 and (b[0] as Vector2).distance_to(c[0]) > 0.6:
					counts["pos"] += 1
					if worst.size() < 6:
						worst.append("frame %d node %d pos %s -> %s -> %s" % [n, id, str(a[0]), str(b[0]), str(c[0])])
			if absf((a[1] as Vector2).x - (b[1] as Vector2).x) > 0.01 and absf((a[1] as Vector2).x - (c[1] as Vector2).x) < 0.003 and absf((b[1] as Vector2).x - (c[1] as Vector2).x) > 0.01:
				counts["scale"] += 1
			if absf(float(a[2]) - float(b[2])) > 0.02 and absf(float(a[2]) - float(c[2])) < 0.005 and absf(float(b[2]) - float(c[2])) > 0.02:
				counts["alpha"] += 1
			if absf(float(a[3]) - float(b[3])) > 0.002 and absf(float(a[3]) - float(c[3])) < 0.001 and absf(float(b[3]) - float(c[3])) > 0.002:
				counts["rot"] += 1
	print("RETURNS (node went back to its value of 2 frames ago): ", counts, " moving-samples=", moves, " nodes appearing/vanishing=", born_dead)
	for w in worst:
		print("  RETURN ", w)


## Where is the sliding piece's left edge in each captured frame? Counts frames where it is NOT further right than the frame before (a capture that shows an older picture).
func _report_order(frames: Array) -> void:
	var bg: Color = (frames[0] as Image).get_pixel(2, 2)
	var back: int = 0
	var same: int = 0
	var last: int = -1
	var xs: Array[int] = []
	for img in frames:
		var left: int = -1
		for x in range(img.get_width()):
			for y in range(0, img.get_height(), 4):
				var c: Color = img.get_pixel(x, y)
				if absf(c.r - bg.r) > 0.05 or absf(c.g - bg.g) > 0.05:
					left = x
					break
			if left >= 0:
				break
		xs.append(left)
		if last >= 0:
			if left < last:
				back += 1
			elif left == last:
				same += 1
		last = left
	print("ORDER steady: frames=%d going-back=%d standing-still=%d first xs=%s" % [frames.size(), back, same, str(xs.slice(10, 30))])


## Splits the returning pixels of the move into: under a piece that moved in that frame pair, under a piece that stood still, or on no piece (effects, background, frame).
func _report_where() -> void:
	var near_moving: int = 0
	var turning_px: int = 0
	var near_still: int = 0
	var elsewhere: int = 0
	var changed: int = 0
	var origin: Vector2 = Vector2(_crop.position)
	var heat: Image = Image.create(_crop.size.x, _crop.size.y, false, Image.FORMAT_RGB8)
	heat.copy_from((_frames[0] as Image).duplicate())
	heat.convert(Image.FORMAT_RGB8)
	for n in range(1, _frames.size() - 1):
		if n >= _trace.size() - 1:
			break
		var tr: Dictionary = _trace[n]
		var tp: Dictionary = _trace[n - 1]
		var before: Image = _frames[n - 1]
		var now: Image = _frames[n]
		var a1: Image = _frames[n + 1]
		var a2: Image = _frames[n + 2] if n + 2 < _frames.size() else null
		var centres: Array = []   # [centre in crop pixels, moved]
		for id in tr:
			var moved: bool = tp.has(id) and ((tp[id][0] as Vector2).distance_to(tr[id][0]) > 0.6 or absf((tp[id][1] as Vector2).x - (tr[id][1] as Vector2).x) > 0.005)
			var turning: bool = false
			if n >= 2 and tp.has(id) and _trace[n - 2].has(id):
				var d1: Vector2 = (tp[id][0] as Vector2) - (_trace[n - 2][id][0] as Vector2)
				var d2: Vector2 = (tr[id][0] as Vector2) - (tp[id][0] as Vector2)
				var s1: float = (tp[id][1] as Vector2).y - (_trace[n - 2][id][1] as Vector2).y
				var s2: float = (tr[id][1] as Vector2).y - (tp[id][1] as Vector2).y
				turning = d1.dot(d2) < -0.01 or s1 * s2 < -0.00001
			centres.append([(tr[id][0] as Vector2) * 0.5 - origin, moved, turning])
		for y in range(0, now.get_height(), 1):
			for x in range(0, now.get_width(), 1):
				var c0: Color = before.get_pixel(x, y)
				var c1: Color = now.get_pixel(x, y)
				if FlickerProbe._same(c0, c1):
					continue
				changed += 1
				if not (FlickerProbe._same(c0, a1.get_pixel(x, y)) or (a2 != null and FlickerProbe._same(c0, a2.get_pixel(x, y)))):
					continue
				heat.set_pixel(x, y, Color(1, 0, 0))
				var tag: int = 2
				for c in centres:
					if (c[0] as Vector2).distance_to(Vector2(x, y)) < 34.0:
						tag = (3 if bool(c[2]) else 0) if bool(c[1]) else mini(tag, 1)
						if tag == 0 or tag == 3:
							break
				if tag == 3:
					turning_px += 1
				elif tag == 0:
					near_moving += 1
				elif tag == 1:
					near_still += 1
				else:
					elsewhere += 1
	heat.save_png("C:/Users/aquam/AppData/Local/Temp/claude/s/655202801632/scratchpad/heat.png")
	print("WHERE returning pixels: changed=%d  under a piece that is turning around (bounce, overshoot)=%d  under a piece moving one way=%d  under still piece=%d  elsewhere=%d" % [changed, turning_px, near_moving, near_still, elsewhere])


## One picture per piece: in how many captured frames do two piece pictures stand on the same spot (a stale copy under the live one)?
func _report_doubles() -> void:
	var frames_with: int = 0
	var most: int = 0
	for snap in _trace:
		var ids: Array = snap.keys()
		var pairs: int = 0
		for i in range(ids.size()):
			for j in range(i + 1, ids.size()):
				if (snap[ids[i]][0] as Vector2).distance_to(snap[ids[j]][0]) < 1.5 and ((snap[ids[i]][1] as Vector2).x > 0.3 and (snap[ids[j]][1] as Vector2).x > 0.3):
					pairs += 1
		if pairs > 0:
			frames_with += 1
		most = maxi(most, pairs)
	print("DOUBLES frames with two pictures on one spot: %d of %d (most pairs in one frame: %d)" % [frames_with, _trace.size(), most])
