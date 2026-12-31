# Saves a frame strip of a Rocket + Rocket swap from the real screen (540 x 960 window, throwaway save): "rr" on level 1, "rr36" on level 36 (void block in the centre).
# Usage: "$GODOT_BIN" --path . --resolution 540x960 -s res://tools/timing/rr_shots.gd -- rr|rr36
# Check: prints "DONE" and writes screenshots/2026-12-31/rr_<name>.png (never touches the real save).
extends SceneTree

const COLORS: Array[String] = ["R", "Y", "B", "G"]
const SAVE: String = "user://zf_rr_shots.json"
var _name: String = "special"
var _scene: Control = null
var _frame: int = 0
var _shots: Array[Image] = []
var _state: String = "boot"
var _wait: int = 0
var _crop: Rect2i = Rect2i(0, 0, 540, 960)
var _every: int = 2
var _max_shots: int = 14
var _level: int = 1


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() > 0:
		_name = args[0]
	_level = {"rr": 1, "rr36": 36}[_name]
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	_scene = (load("res://scenes/greybox/greybox.tscn") as PackedScene).instantiate() as Control
	_scene.set("save_path", SAVE)
	root.add_child(_scene)
	process_frame.connect(_tick)


func _grab() -> void:
	_shots.append(root.get_texture().get_image().get_region(_crop))


func _view() -> GreyboxBoardView:
	return _scene.get("board_grid")


## A screen rectangle around cells x0..x1, y0..y1 of the board (a little margin).
func _rect_of(x0: int, y0: int, x1: int, y1: int) -> Rect2i:
	var v: GreyboxBoardView = _view()
	var xf: Transform2D = v.get_global_transform_with_canvas()
	var cs: float = v.cell_size * xf.get_scale().x
	var origin: Vector2 = xf.origin
	var r: Rect2 = Rect2(origin + Vector2(x0, y0) * cs - Vector2(cs * 0.3, cs * 0.3), Vector2(x1 - x0 + 1, y1 - y0 + 1) * cs + Vector2(cs * 0.6, cs * 0.6))
	r = Rect2(r.position * 0.5, r.size * 0.5)   # the game fills the top-left 540 x 960 of the captured picture
	return Rect2i(Vector2i(maxi(int(r.position.x), 0), maxi(int(r.position.y), 0)), Vector2i(mini(int(r.size.x), 540 - maxi(int(r.position.x), 0)), mini(int(r.size.y), 960 - maxi(int(r.position.y), 0))))


func _tick() -> void:
	_frame += 1
	var queue: AnimationQueue = _scene.get("queue")
	var session: LevelSession = _scene.get("session")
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
			var extra: Dictionary = {"next_level": _level, "coins": 1000, "lives": 5, "seen_beats": beats, "booster_tutorial_done": ["hoof_tap", "tail_slam", "peach_toss", "feather_fan"]}
			if _name == "peach":
				extra["hero_unlocked"] = ["hoof_tap", "tail_slam", "peach_toss"]
				extra["booster_uses"] = {"hoof_tap": 2, "tail_slam": 2, "peach_toss": 2}
				extra["booster_tutorial_done"] = ["hoof_tap", "tail_slam", "peach_toss"]
			elif _name == "lantern":
				extra["booster_tutorial_done"] = ["hoof_tap", "tail_slam", "peach_toss", "feather_fan"]
			save.debug_set(extra)
			_scene.set("save", save)
			_scene.call("_open_level", "res://levels/level_%03d.json" % _level, false)
			_state = "story"
			_wait = 40
		"story":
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
			_state = "prepare"
			_wait = 40
		"prepare":
			_wait -= 1
			if _wait > 0:
				return
			if bool(_scene.get("_choosing")):   # the pre-level booster choice is still open: start with no boosters, then look again
				_scene.set("_pre_selected", [])
				_scene.call("_on_pre_start")
				_wait = 40
				return
			if _scene.get("_story") != null:
				_scene.call("_on_story_skip")
				_wait = 20
				return
			_prepare(_scene.get("session"))
			_state = "go"
			_wait = 20
		"go":
			_wait -= 1
			if _wait > 0:
				return
			_go(session)
		"watch":
			if _frame % _every == 0:
				_grab()
			if (not queue.is_playing() and _shots.size() >= 10) or _shots.size() >= _max_shots:
				_finish()
		"hold":
			_wait -= 1
			if _wait == 0:
				_grab()
				_finish()


func _prepare(session: LevelSession) -> void:
	var board: BoardModel = session.board()
	board.auto_shuffle = false
	board.palette = COLORS.duplicate()
	for y in range(board.height):
		for x in range(board.width):
			if board.is_playable(x, y) and board.content_id(x, y) == "" and board.overlay_id(x, y) == "" and board.underlay_id(x, y) == "" and not board.is_locked(x, y):
				board.set_piece(x, y, "plain", COLORS[(x + 2 * y) % 4])
	var a: Vector2i = _cells()[0]
	var t: Vector2i = _cells()[1]
	board.set_piece(a.x, a.y, "rocket_row", "")
	board.set_piece(t.x, t.y, "rocket_col", "")
	_crop = _rect_of(0, 0, board.width - 1, board.height - 1)
	_every = 2
	_max_shots = 30
	_view().sync_to_board()


func _cells() -> Array[Vector2i]:
	return [Vector2i(3, 6), Vector2i(4, 6)] if _name == "rr36" else [Vector2i(3, 4), Vector2i(4, 4)]


func _go(_session: LevelSession) -> void:
	_grab()
	_scene.call("_do", {"action": "swap", "from": _cells()[0], "to": _cells()[1]})
	_state = "watch"


func _finish() -> void:
	if _shots.is_empty():
		print("no frames")
		quit(1)
		return
	var cols: int = 6 if _shots.size() > 1 else 1
	var scale_to: int = 200 if _shots.size() > 1 else 900
	var tile_w: int = scale_to
	var tile_h: int = int(float(_shots[0].get_height()) * float(tile_w) / float(_shots[0].get_width()))
	var rows: int = int(ceil(float(_shots.size()) / float(cols)))
	var sheet: Image = Image.create(cols * tile_w, rows * tile_h, false, Image.FORMAT_RGB8)
	for i in range(_shots.size()):
		var img: Image = _shots[i].duplicate()
		img.convert(Image.FORMAT_RGB8)
		img.resize(tile_w, tile_h, Image.INTERPOLATE_BILINEAR)
		sheet.blit_rect(img, Rect2i(0, 0, tile_w, tile_h), Vector2i((i % cols) * tile_w, (i / cols) * tile_h))
	var out: String = ProjectSettings.globalize_path("res://screenshots/2026-12-31/rr_%s.png" % _name)
	DirAccess.make_dir_recursive_absolute(out.get_base_dir())
	sheet.save_png(out)
	print("frames ", _shots.size(), " saved ", out)
	print("DONE")
	quit(0)
