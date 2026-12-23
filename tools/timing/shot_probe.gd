# Plays one move on the real game screen (540 x 960 window, throwaway save) and saves a contact sheet of the board every few frames.
# Usage: "$GODOT_BIN" --path . --resolution 540x960 -s res://tools/timing/shot_probe.gd -- finale_orb|crane_firecracker|orb_firecracker|swap_hint|rocket_crane|rocket_firecracker [out.png] [every_n_frames]
# Check: the sheet is written (default screenshots/2026-12-22/r7_<name>.png) and the last line printed is "DONE". Never touches the real save.
extends SceneTree

const SCENE: String = "res://scenes/greybox/greybox.tscn"
const LEVEL: String = "res://levels/level_010.json"
const LEVEL_ONE: String = "res://levels/level_001.json"
const COLORS: Array[String] = ["R", "Y", "B", "G"]
const COLUMNS: int = 5
const TILE: int = 300

var _name: String = "finale_orb"
var _out: String = ""
var _every: int = 6
var _scene: Control = null
var _state: String = "boot"
var _frames: int = 0
var _shots: Array[Image] = []
var _stamps: Array[float] = []
var _started_us: int = 0
var _save_path: String = "user://zf_shot_probe_save.json"


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() > 0:
		_name = args[0]
	_out = args[1] if args.size() > 1 else "res://screenshots/2026-12-22/r7_%s.png" % _name
	if args.size() > 2:
		_every = int(args[2])
	var packed: PackedScene = load(SCENE) as PackedScene
	_scene = packed.instantiate() as Control
	_scene.set("save_path", _save_path)   # a throwaway save: the real one is never opened
	root.add_child(_scene)


func _process(_delta: float) -> bool:
	_frames += 1
	match _state:
		"boot":
			if _frames == 5:
				var save: SaveService = SaveService.new(_save_path, Callable(_scene, "_now"))
				var beats: Array = []
				for i in range(1, 61):
					beats.append(i)
				save.debug_set({"next_level": 1 if _name == "swap_hint" else 10, "coins": 1000, "lives": 5, "seen_beats": beats})
				_scene.set("save", save)
				_scene.call("_open_level", LEVEL_ONE if _name == "swap_hint" else LEVEL, false)
				_state = "wait"
				_frames = 0
		"wait":
			if _frames == 30:
				if _scene.get("_story") != null:
					_scene.call("_on_story_skip")
			if _frames == 60 and _name != "swap_hint":
				_prepare()
			if _frames == 90 and _name == "swap_hint":
				_start_hint()
				_state = "hint"
				_frames = 0
			if _frames == 90:
				_play()
				_state = "record"
				_frames = 0
		"hint":
			if _frames % _every == 0:
				_grab()
			if _frames == 90:
				_scene.get("board_grid").stop_swap_demo()   # the snap back, then two more frames
			if _frames > 94:
				_grab()
				_finish()
		"record":
			if _frames % _every == 0:
				_grab()
			var q: AnimationQueue = _scene.get("queue")
			if not q.is_playing() and _frames > 30:
				_finish()
	return false


func _prepare() -> void:
	var session: LevelSession = _scene.get("session")
	var board: BoardModel = session.board()
	board.auto_shuffle = false
	board.palette = COLORS.duplicate()
	for y in range(board.height):
		for x in range(board.width):
			if board.is_playable(x, y):
				board.set_piece(x, y, "plain", COLORS[(x + 2 * y) % 4])
	match _name:
		"finale_orb":
			board.set_piece(3, 6, "orb", "")
			board.set_piece(2, 2, "firecracker", "")
			board.set_piece(6, 5, "crane", "")
			board.moves = 3
		"crane_firecracker":
			board.set_piece(4, 2, "crane", "")
			board.set_piece(4, 3, "firecracker", "")
		"rocket_crane":
			board.set_piece(1, 4, "rocket_row", "")
			board.set_piece(5, 4, "crane", "")
		"rocket_firecracker":
			board.set_piece(4, 2, "rocket_row", "")
			board.set_piece(4, 3, "firecracker", "")
		"orb_firecracker":
			board.set_piece(2, 6, "orb", "")
			board.set_piece(3, 6, "firecracker", "")
	(_scene.get("board_grid") as GreyboxBoardView).sync_to_board()


func _play() -> void:
	var session: LevelSession = _scene.get("session")
	var board: BoardModel = session.board()
	var queue: AnimationQueue = _scene.get("queue")
	var before: Dictionary = BoardSnapshot.piece_grid(board)
	_started_us = Time.get_ticks_usec()
	if _name == "finale_orb":
		var events: Array[BoardEvent] = MatchResolver.fire_finale(board)
		queue.play(events, before, board)
		return
	if _name == "rocket_crane":
		_scene.call("_do", {"action": "tap", "cell": Vector2i(1, 4)})
		return
	if _name == "rocket_firecracker":
		_scene.call("_do", {"action": "swap", "from": Vector2i(4, 3), "to": Vector2i(4, 2)})
		return
	var from: Vector2i = Vector2i(4, 3) if _name == "crane_firecracker" else Vector2i(2, 6)
	var to: Vector2i = Vector2i(4, 2) if _name == "crane_firecracker" else Vector2i(3, 6)
	_scene.call("_do", {"action": "swap", "from": from, "to": to})   # the real game path: session, coins, queue


## IR-167: the swap hint of level 1 slides the REAL pieces (the first move's two cells); a frame every `every` frames, the snap back at the end.
func _start_hint() -> void:
	var grid: GreyboxBoardView = _scene.get("board_grid")
	var session: LevelSession = _scene.get("session")
	var hint: Array = HintFinder.find(session.board()).cells
	var a: Vector2i = Vector2i(2, 2)
	var b: Vector2i = Vector2i(3, 2)
	if hint.size() >= 2:
		a = hint[0]
		b = hint[1]
	print("hint cells ", a, " ", b)
	grid.start_swap_demo(a, b)


func _grab() -> void:
	var image: Image = root.get_viewport().get_texture().get_image()
	var grid: GreyboxBoardView = _scene.get("board_grid")
	var gt: Transform2D = grid.get_global_transform()
	var rect: Rect2 = Rect2(gt.origin - Vector2(20, 20), grid.board_pixel_size() * gt.get_scale() + Vector2(40, 40))
	var side: int = mini(image.get_width(), image.get_height() - 200)
	var crop: Image = image.get_region(Rect2i(0, 200, side, side))   # the board sits at the origin of the view; the picture is square
	if _shots.is_empty():
		print("rect ", rect, " image ", image.get_size(), " window ", DisplayServer.window_get_size(), " scale ", gt.get_scale())
	crop.resize(TILE, TILE, Image.INTERPOLATE_BILINEAR)
	_shots.append(crop)
	_stamps.append(float(Time.get_ticks_usec() - _started_us) / 1000000.0)


func _finish() -> void:
	var rows: int = int(ceil(float(_shots.size()) / float(COLUMNS)))
	var sheet: Image = Image.create(COLUMNS * TILE, maxi(rows, 1) * TILE, false, Image.FORMAT_RGBA8)
	sheet.fill(Color(0.1, 0.1, 0.1))
	for i in range(_shots.size()):
		sheet.blit_rect(_shots[i], Rect2i(0, 0, TILE, TILE), Vector2i((i % COLUMNS) * TILE, (i / COLUMNS) * TILE))
	var path: String = ProjectSettings.globalize_path(_out)
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	sheet.save_png(path)
	print("frames ", _shots.size(), " times ", _stamps)
	print("saved ", path)
	print("DONE")
	quit(0)
