# Plays one move through a real GreyboxBoardView and AnimationQueue (throwaway board, no save file) and prints, frame by frame, which of the chosen cells a live picture covers,
# how many dying pictures sit on the fade layer and how many booster effect pictures play. With "shots" it also saves a frame strip (every 4th frame, cropped to the board)
# as screenshots/2026-12-26/<case>_strip.png; that needs a real window, so do NOT pass --headless.
# Usage headless:  "$GODOT_BIN" --headless --path . -s res://tools/timing/scene_probe.gd -- <case> [cells like 1:4,8:4]
# Usage window:    "$GODOT_BIN" --path . --resolution 540x960 -s res://tools/timing/scene_probe.gd -- <case> - shots
# Check: prints "SCENE PROBE DONE". Cases: plain3, row_rocket, col_rocket, firecracker, hoof, tail, peach_row, peach_diag, fan, bramble, pangolin, orb_tap.
extends SceneTree

const R3 := preload("res://tests/helpers/round3.gd")
const P := preload("res://tests/helpers/p2p4.gd")
const SHOT_DIR: String = "res://screenshots/2026-12-26/"
const STRIP_COLUMNS: int = 4

var _view: GreyboxBoardView = null
var _queue: AnimationQueue = null


func _cases() -> Dictionary:
	return {
		"plain3": [P.patterned_builder({"R": [[2, 5], [3, 5], [4, 6]]}), R3.swap_move(Vector2i(4, 6), Vector2i(4, 5))],
		"row_rocket": [P.patterned_builder({"R-": [[0, 4]]}), R3.tap_move(Vector2i(0, 4))],
		"col_rocket": [P.patterned_builder({"R|": [[4, 4]]}), R3.tap_move(Vector2i(4, 4))],
		"firecracker": [P.patterned_builder({"RF": [[4, 4]]}), R3.tap_move(Vector2i(4, 4))],
		"hoof": [P.patterned_builder({}), R3.hoof_move(Vector2i(4, 4))],
		"tail": [P.patterned_builder({}), P.tail_move(Vector2i(4, 4))],
		"peach_row": [P.patterned_builder({}), P.peach_move(Vector2i(4, 4), "row")],
		"peach_diag": [P.patterned_builder({}), P.peach_move(Vector2i(4, 4), "diag_down_right")],
		"fan": [P.patterned_builder(), P.fan_move()],
		"bramble": [_obstacle_board.bind("OB02"), R3.tap_move(Vector2i(0, 4))],
		"pangolin": [_obstacle_board.bind("OB07"), R3.tap_move(Vector2i(0, 4))],
		"orb_tap": [P.patterned_builder({"O": [[4, 4]], "R": [[0, 0], [2, 1], [7, 1], [1, 3], [7, 5], [0, 7], [5, 8]]}), R3.tap_move(Vector2i(4, 4))],
	}


func _obstacle_board(id: String) -> BoardModel:
	var b: BoardModel = P.patterned({"R-": [[0, 4]]})
	b.add_content(id, 4, 4, 3)
	return b


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var id: String = args[0] if not args.is_empty() else "row_rocket"
	var watch: Array[Vector2i] = []
	if args.size() > 1 and args[1] != "-" and args[1] != "shots":
		for part in args[1].split(","):
			var xy: PackedStringArray = part.split(":")
			watch.append(Vector2i(int(xy[0]), int(xy[1])))
	var shots: bool = args.has("shots")
	var shot_every: int = 1 if args.has("dense") else 4   # "dense": every frame (use with "from=0.3")
	var shot_from: float = 0.0
	var zoom_cell: Vector2i = Vector2i(-1, -1)   # "cell=4:4": crop to that cell (3 x 3 cells) instead of the whole board
	for a in args:
		if a.begins_with("cell="):
			var xy2: PackedStringArray = a.substr(5).split(":")
			zoom_cell = Vector2i(int(xy2[0]), int(xy2[1]))
	for a in args:
		if a.begins_with("from="):
			shot_from = float(a.substr(5))
	Engine.max_fps = 60   # the tests record at 60 fps
	await process_frame
	var c: Array = _cases()[id]
	var board: BoardModel = (c[0] as Callable).call()
	board.palette.assign(["R", "Y", "B", "G"])   # real piece colours, so the pictures show
	FxPool.prepare()
	_view = GreyboxBoardView.new()
	root.add_child(_view)
	_view.setup(board)
	_queue = AnimationQueue.new()
	_queue.stage = _view
	root.add_child(_queue)
	await process_frame
	await process_frame
	var before: Dictionary = BoardSnapshot.piece_grid(board)
	var events: Array[BoardEvent] = (c[1] as Callable).call(board)
	var t0: int = Time.get_ticks_usec()
	_queue.play(events, before, board)
	var frame_no: int = 0
	var lines: Array[String] = []
	var crops: Array[Image] = []
	while _queue.is_playing() or frame_no < 4:
		var t: float = float(Time.get_ticks_usec() - t0) / 1000000.0
		var cov: String = ""
		for w in watch:
			var any: bool = false
			for n in get_nodes_in_group("piece_pictures"):
				var node: Node2D = n as Node2D
				if node != null and _view.is_ancestor_of(node) and node.is_visible_in_tree() and node.scale.x >= 0.2:
					var d: Vector2 = node.position - BoardInput.cell_center(w, _view.cell_size)
					if absf(d.x) <= _view.cell_size * 0.5 * node.scale.x and absf(d.y) <= _view.cell_size * 0.5 * node.scale.x:
						any = true
			cov += "%s=%s " % [w, "Y" if any else "-"]
		var effects: int = 0
		for n in get_nodes_in_group("booster_fx"):
			if _view.is_ancestor_of(n) and (n as CanvasItem).visible:
				effects += 1
		var fading: int = _view.obstacle_pictures().filter(func(p: Dictionary) -> bool: return String(p.role) != "only").size()
		lines.append("t=%.3f fade=%d booster_fx=%d obstacle_fades=%d %s" % [t, _view.fade_layer_count(), effects, fading, cov])
		if shots and t >= shot_from and frame_no % shot_every == 0 and crops.size() < (8 if args.has("few") else 24):
			var img: Image = root.get_viewport().get_texture().get_image()
			var origin: Vector2 = _view.get_global_transform_with_canvas().origin
			var board_rect: Rect2 = Rect2(origin, Vector2(board.width, board.height) * _view.cell_size)
			if zoom_cell.x >= 0:
				board_rect = Rect2(origin + Vector2(zoom_cell - Vector2i(1, 1)) * _view.cell_size, Vector2(3, 3) * _view.cell_size)
			var rect: Rect2i = Rect2i(board_rect).intersection(Rect2i(Vector2i.ZERO, img.get_size()))
			if rect.size.x > 0 and rect.size.y > 0:
				crops.append(img.get_region(rect))
		frame_no += 1
		await process_frame
	print("\n".join(lines))
	if shots and not crops.is_empty():
		_save_strip(id, crops)
	print("SCENE PROBE DONE")
	quit(0)


## One PNG with the crops side by side, STRIP_COLUMNS per row, each shrunk to 40%.
func _save_strip(id: String, crops: Array[Image]) -> void:
	var shrink: float = 1.0 if crops[0].get_width() < 300 or crops.size() <= 8 else 0.4
	var w: int = int(crops[0].get_width() * shrink)
	var h: int = int(crops[0].get_height() * shrink)
	var rows: int = int(ceil(float(crops.size()) / float(STRIP_COLUMNS)))
	var sheet: Image = Image.create(w * mini(crops.size(), STRIP_COLUMNS), h * rows, false, Image.FORMAT_RGBA8)
	sheet.fill(Color(0.1, 0.1, 0.1, 1.0))
	for k in range(crops.size()):
		var small: Image = crops[k].duplicate()
		small.resize(w, h, Image.INTERPOLATE_BILINEAR)
		sheet.blit_rect(small, Rect2i(0, 0, w, h), Vector2i((k % STRIP_COLUMNS) * w, (k / STRIP_COLUMNS) * h))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SHOT_DIR))
	sheet.save_png(ProjectSettings.globalize_path(SHOT_DIR + "%s_strip.png" % id))
	print("saved ", SHOT_DIR, id, "_strip.png (", crops.size(), " frames)")
