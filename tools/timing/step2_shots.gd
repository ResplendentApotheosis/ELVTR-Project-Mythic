# Saves close-up frame strips from the real screen (540 x 960 window, throwaway save) for the harvest cart display (IR-214):
# stand (4 tied pieces, close-up), free (a match beside the cart frees 2 pieces), roll (the last pieces freed: the cart rolls off), tap (a tap shakes the tied pieces).
# Usage: "$GODOT_BIN" --path . --resolution 540x960 -s res://tools/timing/step2_shots.gd -- stand|free|roll|tap
# Check: prints "DONE" and writes screenshots/2026-12-25/step2_<name>.png (never touches the real save).
extends SceneTree

const COLORS: Array[String] = ["R", "Y", "B", "G"]
const SAVE: String = "user://zf_step2_shots.json"
var _name: String = "pillar"
var _scene: Control = null
var _frame: int = 0
var _shots: Array[Image] = []
var _state: String = "boot"
var _wait: int = 0
var _crop: Rect2i = Rect2i(0, 0, 540, 960)
var _every: int = 3
var _taps: Array[Dictionary] = []
var _tap_shots: int = 0
var _per_tap: int = 8
var _level: int = 1


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() > 0:
		_name = args[0]
	_level = 1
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
			if not queue.is_playing() and (_name != "tap" or _tap_shots >= _per_tap):   # a tap on the cart plays no queue: keep grabbing while it wobbles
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
	var intent: Dictionary = _taps.pop_front()
	_tap_shots = 0
	_grab()
	if intent.has("cart"):
		_view().cart_tap(intent.cell)   # what a click on a cart cell does in the real screen
	else:
		_scene.call("_do", intent)
	_state = "watch"


## Plain pieces everywhere except under the cart, a cart at (3, 3) tied with `needs`, and (for the match scenes) three R pieces that
## one swap lines up on row 5 right under the cart: (2,5), (3,5) and (4,6) -> (4,5).
func _prepare(session: LevelSession) -> void:
	var board: BoardModel = session.board()
	board.auto_shuffle = false
	board.palette = COLORS.duplicate()
	var needs: Dictionary = {"R": 1, "Y": 1, "B": 1, "G": 1}
	if _name == "free" or _name == "tap":
		needs = {"R": 2, "B": 1, "Y": 1}
	elif _name == "roll":
		needs = {"R": 2}
	board.add_content("OB05", 3, 3, 1, 2, 2)
	board.set_shrine_needs(3, 3, needs)
	for y in range(board.height):
		for x in range(board.width):
			if board.is_playable(x, y) and board.content_id(x, y) == "" and board.overlay_id(x, y) == "" and board.underlay_id(x, y) == "" and not board.is_locked(x, y):
				board.set_piece(x, y, "plain", COLORS[(x + 2 * y) % 4])
	match _name:
		"stand":
			_crop = _rect_of(2, 2, 5, 5)
		"tap":
			_taps = [{"action": "deselect", "cell": Vector2i(4, 4), "cart": true}]
			_every = 2
			_per_tap = 14
			_crop = _rect_of(2, 2, 5, 5)
		"free", "roll":
			for p in [Vector2i(2, 5), Vector2i(3, 5), Vector2i(4, 6)]:
				board.set_piece(p.x, p.y, "plain", "R")
			_taps = [{"action": "swap", "from": Vector2i(4, 6), "to": Vector2i(4, 5)}]
			_every = 3
			_per_tap = 24 if _name == "roll" else 12
			_crop = _rect_of(0, 0, 8, 7) if _name == "roll" else _rect_of(1, 1, 6, 6)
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
	var out: String = ProjectSettings.globalize_path("res://screenshots/2026-12-25/step2_%s.png" % _name)
	DirAccess.make_dir_recursive_absolute(out.get_base_dir())
	sheet.save_png(out)
	print("frames ", _shots.size(), " saved ", out)
	print("DONE")
	quit(0)
