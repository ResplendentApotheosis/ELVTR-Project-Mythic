# Saves close-up frame strips from the real screen (540 x 960 window, throwaway save) for level-order-v2 step 1 (art wiring):
# a pillar hit three times and collapsing, a gourd opening with its water burst, and the four lantern colours in three states.
# Usage: "$GODOT_BIN" --path . --resolution 540x960 -s res://tools/timing/step1_shots.gd -- pillar|collapse|gourd|lantern22|lanterns
# Check: prints "DONE" and writes screenshots/2026-12-25/step1_<name>.png (never touches the real save).
extends SceneTree

const COLORS: Array[String] = ["R", "Y", "B", "G"]
const SAVE: String = "user://zf_step1_shots.json"
var _name: String = "pillar"
var _scene: Control = null
var _frame: int = 0
var _shots: Array[Image] = []
var _state: String = "boot"
var _wait: int = 0
var _crop: Rect2i = Rect2i(0, 0, 540, 960)
var _every: int = 3
var _taps: Array[Vector2i] = []
var _tap_shots: int = 0
var _per_tap: int = 8
var _level: int = 1


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() > 0:
		_name = args[0]
	_level = 22 if _name == "lantern22" else 1
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	_scene = (load("res://scenes/greybox/greybox.tscn") as PackedScene).instantiate() as Control
	_scene.set("save_path", SAVE)
	root.add_child(_scene)
	process_frame.connect(_tick)


func _grab() -> void:
	_shots.append(root.get_texture().get_image().get_region(_crop))


func _view() -> GreyboxBoardView:
	return _scene.get("board_grid")


func _rect_of(x0: int, y0: int, x1: int, y1: int) -> Rect2i:
	var v: GreyboxBoardView = _view()
	var xf: Transform2D = v.get_global_transform_with_canvas()
	var cs: float = v.cell_size * xf.get_scale().x
	var r: Rect2 = Rect2(xf.origin + Vector2(x0, y0) * cs - Vector2(cs * 0.2, cs * 0.2), Vector2(x1 - x0 + 1, y1 - y0 + 1) * cs + Vector2(cs * 0.4, cs * 0.4))
	r = Rect2(r.position * 0.5, r.size * 0.5)   # the game fills the top-left 540 x 960 of the captured picture
	return Rect2i(Vector2i(maxi(int(r.position.x), 0), maxi(int(r.position.y), 0)), Vector2i(mini(int(r.size.x), 540 - maxi(int(r.position.x), 0)), mini(int(r.size.y), 960 - maxi(int(r.position.y), 0))))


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
			DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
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
				_state = "prepare"
				return
			if _state == "story":
				_state = "prepare"
				_wait = 40
				return
			_prepare(_scene.get("session"))
			_state = "go"
			_wait = 20
		"go":
			_wait -= 1
			if _wait > 0:
				return
			if _taps.is_empty():
				_state = "hold"
				_wait = 3
				return
			_next_tap()
		"watch":
			if _frame % _every == 0 and _tap_shots < _per_tap:
				_grab()
				_tap_shots += 1
			if not queue.is_playing():
				_wait = 100
				_state = "settle"
		"settle":
			_wait -= 1
			if _wait > 0:
				return
			_grab()   # the picture at rest after the move
			if _taps.is_empty():
				_finish()
			else:
				_next_tap()
		"hold":
			_wait -= 1
			if _wait == 0:
				_grab()
				_finish()


func _next_tap() -> void:
	var cell: Vector2i = _taps.pop_front()
	_tap_shots = 0
	_grab()
	_scene.call("_do", {"action": "tap", "cell": cell})
	_state = "watch"


func _prepare(session: LevelSession) -> void:
	var board: BoardModel = session.board()
	board.auto_shuffle = false
	board.palette = COLORS.duplicate()
	if _name != "lantern22":
		for y in range(board.height):
			for x in range(board.width):
				if board.is_playable(x, y) and board.content_id(x, y) == "" and board.overlay_id(x, y) == "" and board.underlay_id(x, y) == "" and not board.is_locked(x, y):
					board.set_piece(x, y, "plain", COLORS[(x + 2 * y) % 4])
	match _name:
		"pillar":   # a 1 x 4 pillar with 3 hp; three row Rockets, one per row, each hit it once: cracked, crumbling, collapse
			board.add_content("OB06", 4, 0, 3, 1, 4)
			for y in [1, 2, 3]:
				board.set_piece(0, y, "rocket_row", "")
			_taps = [Vector2i(0, 1), Vector2i(0, 2), Vector2i(0, 3)]
			_crop = _rect_of(2, 0, 6, 4)
		"collapse":   # the last hit only: a crumbling pillar (hp 1 of 3) hit by one Rocket, many frames
			board.add_content("OB06", 4, 0, 3, 1, 4)
			board.get_content(4, 0).hp = 1
			board.set_piece(0, 1, "rocket_row", "")
			_taps = [Vector2i(0, 1)]
			_every = 2
			_per_tap = 34
			_crop = _rect_of(3, 0, 5, 4)
		"gourd":
			board.add_content("OB17", 4, 4, 1)
			board.set_piece(0, 4, "rocket_row", "")
			_taps = [Vector2i(0, 4)]
			_every = 2
			_per_tap = 10
			_crop = _rect_of(2, 2, 6, 6)
		"lanterns":   # rows: closed (3 hits), torn (1), open (0); columns: R, B, G, Y
			var letters: Array[String] = ["R", "B", "G", "Y"]
			for k in range(4):
				for row in range(3):
					board.add_content("OB08", 1 + 2 * (k % 2) + (0), 1 + row + 4 * (k / 2), [3, 1, 0][row])
					board.set_content_color(1 + 2 * (k % 2), 1 + row + 4 * (k / 2), letters[k])
			_crop = _rect_of(0, 0, 5, 8)
		"lantern22":
			_crop = _rect_of(0, 2, 8, 6)
	_view().sync_to_board()


func _finish() -> void:
	if _shots.is_empty():
		print("no frames")
		quit(1)
		return
	var cols: int = 6 if _shots.size() > 3 else _shots.size()
	var tile_w: int = 270 if _shots.size() > 3 else 540
	var tile_h: int = int(float(_shots[0].get_height()) * float(tile_w) / float(_shots[0].get_width()))
	var rows: int = int(ceil(float(_shots.size()) / float(cols)))
	var sheet: Image = Image.create(cols * tile_w, rows * tile_h, false, Image.FORMAT_RGB8)
	for i in range(_shots.size()):
		var img: Image = _shots[i].duplicate()
		img.convert(Image.FORMAT_RGB8)
		img.resize(tile_w, tile_h, Image.INTERPOLATE_BILINEAR)
		sheet.blit_rect(img, Rect2i(0, 0, tile_w, tile_h), Vector2i((i % cols) * tile_w, (i / cols) * tile_h))
	var out: String = ProjectSettings.globalize_path("res://screenshots/2026-12-25/step1_%s.png" % _name)
	DirAccess.make_dir_recursive_absolute(out.get_base_dir())
	sheet.save_png(out)
	print("frames ", _shots.size(), " saved ", out)
	print("DONE")
	quit(0)
