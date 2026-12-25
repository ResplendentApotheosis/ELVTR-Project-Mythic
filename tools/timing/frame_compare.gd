# Plays the same scripted moves on Level 1 and Level 17 in the real game screen (a real 540 x 960 window, throwaway save) and writes a frame-time report (IR-190).
# Order: Level 1, Level 17, Level 1 again, Level 17 again, then Level 17 in a fresh screen. The numbers and flags come from tools/timing/frame_log.gd (FrameLog).
# Usage: "$GODOT_BIN" --path . --resolution 540x960 -s res://tools/timing/frame_compare.gd -- [reports/timing/frame_compare.md]
# Check: it prints "DONE" and writes the report; the report has a Level 1 block, a Level 17 block and the difference lines. Never touches the real save.
extends SceneTree

const SCENE: String = "res://scenes/greybox/greybox.tscn"
const LEVEL_1: String = "res://levels/level_001.json"
const LEVEL_17: String = "res://levels/level_017.json"
const DEFAULT_OUT: String = "res://reports/timing/frame_compare.md"
const SAVE: String = "user://zf_frame_compare_save.json"
const COLORS: Array[String] = ["R", "Y", "B", "G"]
const MAX_FRAMES: int = 600

var _scene: Control = null
var _out: String = DEFAULT_OUT


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if not args.is_empty():
		_out = args[0] if args[0].begins_with("res://") else "res://" + args[0]
	_run()


func _run() -> void:
	var blocks: Dictionary = {}
	for key in FrameLog.ORDER:
		var path: String = LEVEL_17 if key.begins_with("l17") else LEVEL_1
		if key == "l17_fresh" or _scene == null:
			await _fresh_scene()
		blocks[key] = await _play_block(key, path)
		print("BLOCK ", key, " ", blocks[key].summary)
	var machine: String = "%s, %s" % [OS.get_name(), RenderingServer.get_video_adapter_name()]
	var build: String = "%s, Godot %s" % ["debug" if OS.is_debug_build() else "release", Engine.get_version_info().string]
	var text: String = FrameLog.report(blocks, machine, build)
	print(text)
	var path_out: String = ProjectSettings.globalize_path(_out)
	DirAccess.make_dir_recursive_absolute(path_out.get_base_dir())
	var f: FileAccess = FileAccess.open(path_out, FileAccess.WRITE)
	if f != null:
		f.store_string(text)
		f.close()
	print("saved ", path_out)
	print("DONE")
	quit(0)


## A new game screen with a throwaway save (a "fresh session").
func _fresh_scene() -> void:
	if _scene != null:
		_scene.queue_free()
		await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	_scene = (load(SCENE) as PackedScene).instantiate() as Control
	_scene.set("save_path", SAVE)
	root.add_child(_scene)
	for i in range(5):
		await process_frame
	_new_save(17)


## One block: open the level, play every move of FrameLog.MOVES, log every frame's time.
func _play_block(key: String, path: String) -> Dictionary:
	_new_save(1 if path == LEVEL_1 else 17)   # a fresh throwaway save that points at this level (a won level cannot be played again)
	_scene.call("_open_level", path, false)
	for i in range(40):
		await process_frame
	var guard: int = 0
	while _scene.get("_story") != null and guard < 8:
		_scene.call("_on_story_skip")
		guard += 1
		await process_frame
	if bool(_scene.get("_choosing")):   # the pre-level booster choice: start with no boosters
		_scene.call("_start_with", [], false)
	for i in range(30):
		await process_frame
	var frame_ms: Array = []
	var slow: Array = []
	var counts: Array = []
	var played: Array[String] = []
	var first_pictures: int = -1
	for move in FrameLog.MOVES:
		var board: BoardModel = (_scene.get("session") as LevelSession).board()
		if board == null:
			break
		_prepare(board, String(move))
		var view: GreyboxBoardView = _scene.get("board_grid")
		view.sync_to_board()
		await process_frame
		var start_counts: Dictionary = FrameLog.node_counts(view)
		if first_pictures < 0:
			first_pictures = int(start_counts.pictures)
		counts.append(start_counts)
		var queue: AnimationQueue = _scene.get("queue")
		var t_start: int = Time.get_ticks_usec()
		_start_move(board, String(move))
		var last: int = Time.get_ticks_usec()
		var frames: int = 0
		while frames < MAX_FRAMES:
			await process_frame
			var now: int = Time.get_ticks_usec()
			var ms: float = float(now - last) / 1000.0
			last = now
			frames += 1
			if frames > 1 or queue.is_playing():
				frame_ms.append(ms)
				if ms > FrameLog.SLOW_MS:
					slow.append({"ms": ms, "step": _step_at(queue, float(now - t_start) / 1000000.0, String(move))})
			if not queue.is_playing() and frames > 4:
				break
		counts.append(FrameLog.node_counts(view))
		played.append(String(move))
		for i in range(20):
			await process_frame
	return {"label": "Level 17" if key.begins_with("l17") else "Level 1", "summary": FrameLog.summarise(frame_ms), "slow": slow, "moves": played, "counts": counts, "pictures_at_start": first_pictures}


## The name of the step playing `elapsed` seconds into the move ("move:step type").
func _step_at(queue: AnimationQueue, elapsed: float, move: String) -> String:
	var plan: Array[Dictionary] = queue.current_plan
	if plan.is_empty():
		return "%s:none" % move
	var starts: Array[float] = AnimationSteps.start_times(plan)
	var found: int = 0
	for i in range(plan.size()):
		if starts[i] <= elapsed:
			found = i
	return "%s:%s" % [move, String(plan[found].get("type", "?"))]


# ---------------------------------------------------------------- the scripted moves (rows 6 to 8 only: free on both levels)

## Resets every free cell to a pattern with no line of three, then sets up the move.
func _prepare(board: BoardModel, move: String) -> void:
	board.auto_shuffle = false
	board.palette = COLORS.duplicate()
	board.moves = maxi(board.moves, 12)
	for y in range(board.height):
		for x in range(board.width):
			if _free(board, x, y):
				board.set_piece(x, y, "plain", COLORS[(x + 2 * y) % 4])
	match move:
		"plain_3":
			_paint(board, "R", [Vector2i(2, 7), Vector2i(3, 7), Vector2i(4, 8)])
		"cascade_3":
			_paint(board, "R", [Vector2i(2, 7), Vector2i(3, 7), Vector2i(4, 8)])
			_paint(board, "Y", [Vector2i(0, 7), Vector2i(1, 7), Vector2i(2, 6)])
		"rocket_tap":
			board.set_piece(4, 7, "rocket_row", "")
		"firecracker_tap":
			board.set_piece(4, 7, "firecracker", "")
		"crane_firecracker":
			board.set_piece(3, 7, "crane", "")
			board.set_piece(4, 7, "firecracker", "")
		"orb_rocket_7":
			board.set_piece(4, 7, "orb", "")
			board.set_piece(5, 7, "rocket_col", "")
		"orb_crane":
			board.set_piece(4, 7, "orb", "")
			board.set_piece(5, 7, "crane", "")
		"orb_orb":
			board.set_piece(4, 7, "orb", "")
			board.set_piece(5, 7, "orb", "")
		"finale_10":
			board.moves = 10


func _free(board: BoardModel, x: int, y: int) -> bool:
	return board.is_playable(x, y) and board.content_id(x, y) == "" and board.overlay_id(x, y) == "" and board.underlay_id(x, y) == "" and not board.is_locked(x, y)


func _paint(board: BoardModel, color: String, cells: Array) -> void:
	for c in cells:
		board.set_piece(c.x, c.y, "plain", color)


## The real game path: LevelSession, coins, queue (finale: the queue plays the finale events directly).
func _start_move(board: BoardModel, move: String) -> void:
	match move:
		"plain_3", "cascade_3":
			_scene.call("_do", {"action": "swap", "from": Vector2i(4, 7), "to": Vector2i(4, 8)})
		"invalid_swap":
			_scene.call("_do", {"action": "swap", "from": Vector2i(0, 6), "to": Vector2i(1, 6)})
		"rocket_tap", "firecracker_tap":
			_scene.call("_do", {"action": "tap", "cell": Vector2i(4, 7)})
		"crane_firecracker":
			_scene.call("_do", {"action": "swap", "from": Vector2i(3, 7), "to": Vector2i(4, 7)})
		"orb_rocket_7", "orb_crane", "orb_orb":
			_scene.call("_do", {"action": "swap", "from": Vector2i(4, 7), "to": Vector2i(5, 7)})
		"finale_10":
			var queue: AnimationQueue = _scene.get("queue")
			var before: Dictionary = BoardSnapshot.piece_grid(board)
			var events: Array[BoardEvent] = MatchResolver.fire_finale(board)
			queue.play(events, before, board)


## A new throwaway save file with every story beat seen, 5 lives and 1000 coins, pointing at `level`.
func _new_save(level: int) -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	var save: SaveService = SaveService.new(SAVE, Callable(_scene, "_now"))
	var beats: Array = []
	for i in range(1, 61):
		beats.append(i)
	save.debug_set({"next_level": level, "coins": 1000, "lives": 5, "seen_beats": beats})
	_scene.set("save", save)
