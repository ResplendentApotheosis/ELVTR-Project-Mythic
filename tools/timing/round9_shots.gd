# Saves contact sheets from the real screen (540 x 960 window, throwaway save): "finale" = a real winning move with moves left over, "stall" = a frozen board repaired by the watchdog.
# Usage: "$GODOT_BIN" --path . --resolution 540x960 -s res://tools/timing/round9_shots.gd -- finale|stall     Check: prints "DONE" and writes screenshots/2026-12-24/r10a_<name>_<n>.png (15 frames per sheet).
extends SceneTree

var _name: String = "finale"
var _scene: Control = null
var _frame: int = 0
var _shots: Array[Image] = []
var _state: String = "boot"
var _wait: int = 0
var _moves: int = 0
var _level: int = 1
var _crop: Rect2i = Rect2i(0, 130, 540, 560)
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() > 0:
		_name = args[0]
	_rng.seed = int(args[2]) if args.size() > 2 else 11
	_level = int(args[1]) if args.size() > 1 else 1
	_scene = (load("res://scenes/greybox/greybox.tscn") as PackedScene).instantiate() as Control
	_scene.set("save_path", "user://zf_round9_shots.json")
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://zf_round9_shots.json"))
	root.add_child(_scene)
	process_frame.connect(_tick)


func _grab() -> void:
	_shots.append(root.get_texture().get_image().get_region(_crop))


func _tick() -> void:
	_frame += 1
	var queue: AnimationQueue = _scene.get("queue")
	var session: LevelSession = _scene.get("session")
	match _state:
		"boot":
			if _frame < 20:
				return
			_scene.call("_debug_load_level", _level)
			_state = "story"
			_wait = 10
		"story":
			_wait -= 1
			if _wait > 0:
				return
			var guard: int = 0
			while _scene.get("_story") != null and guard < 6:
				_scene.call("_on_story_skip")
				guard += 1
			_state = "play"
			_wait = 60
		"play":
			_wait -= 1
			if _wait > 0 or queue.is_playing():
				return
			if _name == "stall":
				_start_stall()
				return
			if session.state != LevelSession.PLAYING:
				print("ended without a finale, state ", session.state)
				_finish()
				return
			var move: Dictionary = LevelBot.choose_move(session.attempt, _rng)
			if move.is_empty():
				_finish()
				return
			_moves += 1
			_scene.call("_do", move)
			_state = "watch"
			_wait = 3
		"watch":
			if queue.finale_playing and queue.is_playing():
				_state = "finale"
				_wait = 0
				return
			if not queue.is_playing():
				_wait -= 1
				if _wait <= 0:
					_state = "play"
					_wait = 20
		"finale":
			if _frame % 2 == 0:
				_grab()
			if not queue.is_playing() or _shots.size() >= 90:
				_grab()
				_finish()
		"stall_run":
			if _frame % 6 == 0:
				_grab()
			_wait -= 1
			if _wait <= 0:
				print("STALL repaired count ", MoveWatchdog.stall_count, " offcell ", MoveWatchdog.offcell_count)
				_finish()


func _start_stall() -> void:
	var view: GreyboxBoardView = _scene.get("board_grid")
	var session: LevelSession = _scene.get("session")
	session.set_busy(true)   # input is locked but nothing plays: the frozen board
	(_scene.get("watchdog") as MoveWatchdog).begin_lock(2.0)
	var n: int = 0
	for cell in view._tiles:
		if (cell as Vector2i).x == 4 and n < 6:
			(view._tiles[cell] as Node2D).position += Vector2(0, -50.0 - 8.0 * float(n))   # pieces frozen mid-fall
			n += 1
	_state = "stall_run"
	_wait = 90


func _finish() -> void:
	if _shots.is_empty():
		print("no frames")
		quit(1)
		return
	var cols: int = 5
	var tile_w: int = 300
	var tile_h: int = int(float(_shots[0].get_height()) * 300.0 / float(_shots[0].get_width()))
	var per_sheet: int = 15   # a sheet holds 15 frames (3 rows of 5) so each one stays readable
	var sheets: int = int(ceil(float(_shots.size()) / float(per_sheet)))
	for s in range(sheets):
		var count: int = mini(per_sheet, _shots.size() - s * per_sheet)
		var rows: int = int(ceil(float(count) / float(cols)))
		var sheet: Image = Image.create(cols * tile_w, rows * tile_h, false, Image.FORMAT_RGB8)
		for i in range(count):
			var img: Image = _shots[s * per_sheet + i].duplicate()
			img.convert(Image.FORMAT_RGB8)
			img.resize(tile_w, tile_h)
			sheet.blit_rect(img, Rect2i(0, 0, tile_w, tile_h), Vector2i((i % cols) * tile_w, (i / cols) * tile_h))
		sheet.save_png(ProjectSettings.globalize_path("res://screenshots/2026-12-24/r10a_%s_%d.png" % [_name, s + 1]))
	print("moves played ", _moves, " frames ", _shots.size(), " sheets ", sheets)
	print("DONE")
	quit(0)
