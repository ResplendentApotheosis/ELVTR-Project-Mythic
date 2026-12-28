# Plays levels on the real game screen (540 x 960 window, throwaway save) and watches for a freeze or a move that never ends.
# Usage: "$GODOT_BIN" --path . --resolution 540x960 -s res://tools/timing/hang_probe.gd -- <first>-<last> [mode] [moves_per_level]
# Modes: normal | skip_mid (Skip pressed 0.3 s into a long plan) | skip_early (Skip pressed at once) | booster (use the forced booster) | skip_booster
# Check: prints "LEVEL n ..." lines, a table of node/object/memory counts per level, and "DONE"; a line "HANG" means a move never ended.
extends SceneTree

const SCENE: String = "res://scenes/greybox/greybox.tscn"
var _save_path: String = "user://zf_hang_probe_save.json"
var _scene: Control = null
var _levels: Array[int] = []
var _index: int = -1
var _mode: String = "normal"
var _max_moves: int = 60
var _moves: int = 0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _frame: int = 0
var _last_us: int = 0
var _move_start_ms: int = 0
var _stage: String = "boot"
var _wait_frames: int = 0
var _table: Array[String] = []
var _level_started_ms: int = 0
var _watch_note: String = ""
var _skipped: bool = false
var _idle_for: int = -1
var _speed: float = 1.0


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var span: PackedStringArray = String(args[0]).split("-")
	for n in range(int(span[0]), int(span[span.size() - 1]) + 1):
		_levels.append(n)
	if args.size() > 1:
		_mode = args[1]
	if args.size() > 2:
		_max_moves = int(args[2])
	_rng.seed = int(args[3]) if args.size() > 3 else 7
	if args.size() > 4:
		_speed = float(args[4])
	if args.size() > 5:
		_save_path = "user://zf_hang_probe_%s.json" % args[5]
	if OS.get_environment("KEEP_SAVE") != "1":   # KEEP_SAVE=1 reuses a copy of a real save placed at that throwaway path
		DirAccess.remove_absolute(ProjectSettings.globalize_path(_save_path))
	_scene = (load(SCENE) as PackedScene).instantiate() as Control
	_scene.set("save_path", _save_path)
	root.add_child(_scene)
	process_frame.connect(_tick)
	_last_us = Time.get_ticks_usec()


func _log(text: String) -> void:
	print("[f%d %.1fs] %s" % [_frame, float(Time.get_ticks_msec()) / 1000.0, text])


func _bisect() -> void:
	var objs: Callable = func() -> int: return int(Performance.get_monitor(Performance.OBJECT_COUNT))
	print("BISECT end of level: ", objs.call())
	print("BISECT registry size ", MotionRegistry._tweens.size(), " pool idle ", FxPool._idle.size(), " scaled cache ", UiKit._scaled.size(), " fxart ", FxArt._cache.size())
	MotionRegistry.end_everything()
	print("BISECT after MotionRegistry.end_everything", objs.call())
	(_scene.get("queue") as AnimationQueue).current_plan = []
	print("BISECT after current_plan cleared", objs.call())
	_scene.get("board_grid").call("clear")
	print("BISECT after board_grid.clear", objs.call())


func _next_level() -> void:
	if _index >= 0 and (_scene.get("queue") as AnimationQueue).is_playing() and _stage != "retry_next":
		(_scene.get("queue") as AnimationQueue).skip()
		_stage = "retry_next"
		_wait_frames = 3
		return
	if _mode == "bisect" and _index == 0:
		_bisect()
		quit(0)
		return
	if _index >= 0:
		_record()
	_index += 1
	if _index >= _levels.size():
		if _mode.begins_with("objs") and _stage != "tail":
			_stage = "tail"
			_wait_frames = 400
			_index = _levels.size() - 1
			return
		print("\n".join(_table))
		print("DONE")
		quit(0)
		return
	var n: int = _levels[_index]
	_moves = 0
	_level_started_ms = Time.get_ticks_msec()
	_log("LEVEL %d start" % n)
	var sess: LevelSession = _scene.get("session")
	if _mode.begins_with("natural"):
		(_scene.get("save") as SaveService).debug_refill_lives()
		var guard: int = 0
		while _scene.get("_story") != null and guard < 5:
			_scene.call("_on_story_skip")
			guard += 1
		print("natural: next is level ", (_scene.get("save") as SaveService).next_level(), " state ", sess.state)
		if sess.state == LevelSession.RETRY:
			_scene.call("_on_retry")
		elif sess.state == LevelSession.OFFER:
			_scene.call("_on_decline")
			_scene.call("_on_retry")
		else:
			_scene.call("play_next")
		_stage = "enter"
		_wait_frames = 3
		return
	if sess.state == LevelSession.PLAYING or sess.state == LevelSession.OFFER:
		_scene.get("save").cancel_attempt()
	_scene.call("_debug_load_level", n)
	_stage = "enter"
	_wait_frames = 3


func _record() -> void:
	var nodes: int = int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	var orph: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var objs: int = int(Performance.get_monitor(Performance.OBJECT_COUNT))
	var res: int = int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT))
	var mem: float = float(Performance.get_monitor(Performance.MEMORY_STATIC)) / 1048576.0
	var tex: float = float(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)) / 1048576.0
	var fps: float = Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
	var line: String = "run#%d level %d: nodes %d orphans %d objects %d resources %d static_mem %.1f MB tex_mem %.1f MB process %.2f ms tweens %d" % [
		_index + 1, _levels[_index], nodes, orph, objs, res, mem, tex, fps, get_processed_tween_count()]
	_table.append(line)
	_log(line)


func get_processed_tween_count() -> int:
	return get_processed_tweens().size() if has_method("get_processed_tweens") else 0


var _prev_tick_ms: int = 0
var _miss_seen: int = 0
var _load_seen: int = 0


## Which plan steps ran during the frame that just ended (types with counts, and the level's move number), plus pool misses and first-use loads since the last frame.
func _running_note() -> String:
	var queue: AnimationQueue = _scene.get("queue") as AnimationQueue
	var out: String = "moves %d" % _moves
	if queue != null and queue.is_playing() and not queue.current_plan.is_empty():
		var plan: Array[Dictionary] = queue.current_plan
		var starts: Array[float] = AnimationSteps.start_times(plan)
		var t1: float = float(Time.get_ticks_msec() - int(queue.get("_started_ms"))) / 1000.0
		var t0: float = float(_prev_tick_ms - int(queue.get("_started_ms"))) / 1000.0
		var counts: Dictionary = {}
		for i in range(plan.size()):
			var d: float = float(plan[i].get("duration", 0.0))
			if starts[i] <= t1 and starts[i] + d >= t0:
				var key: String = String(plan[i].type)
				if plan[i].has("name"):
					key += ":" + String(plan[i].name)
				counts[key] = int(counts.get(key, 0)) + 1
		out += " plan_t=%.2f steps=%s" % [t1, str(counts)]
	if FxPool.pool_misses != _miss_seen or FxPool.runtime_loads != _load_seen:
		out += " POOL_MISS+%d (%s) LOAD+%d" % [FxPool.pool_misses - _miss_seen, str(FxPool.misses_by_kind), FxPool.runtime_loads - _load_seen]
	return out


func _tick() -> void:
	_frame += 1
	if _mode.begins_with("objs") and _frame % 60 == 0:
		_log("tick: objects %d nodes %d tweens %d" % [int(Performance.get_monitor(Performance.OBJECT_COUNT)), int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)), get_processed_tweens().size()])
	var now: int = Time.get_ticks_usec()
	var dt: float = float(now - _last_us) / 1000000.0
	_last_us = now
	if dt > 0.05 and dt <= 0.3:
		_log("SLOW frame %.0f ms at stage %s %s %s" % [dt * 1000.0, _stage, _watch_note, _running_note()])
	if dt > 0.3:
		_log("HITCH frame took %.2f s at stage %s %s %s" % [dt, _stage, _watch_note, _running_note()])
	_prev_tick_ms = Time.get_ticks_msec()
	_miss_seen = FxPool.pool_misses
	_load_seen = FxPool.runtime_loads
	if _wait_frames > 0:
		_wait_frames -= 1
		return
	if _stage == "tail":
		_next_level()
		return
	if _stage == "retry_next":
		_next_level()
		return
	if _stage == "boot":
		(_scene.get("queue") as AnimationQueue).slow_motion = _speed
		if OS.get_environment("ONLY") != "":
			var proxy: OnlyStage = OnlyStage.new()
			proxy.target = (_scene.get("queue") as AnimationQueue).stage
			proxy.allowed = OS.get_environment("ONLY").split(",")
			(_scene.get("queue") as AnimationQueue).stage = proxy
		if _mode == "objs_nostage":
			(_scene.get("queue") as AnimationQueue).stage = null
		_next_level()
		return
	var sess: LevelSession = _scene.get("session")
	var queue: AnimationQueue = _scene.get("queue")
	if _stage == "enter":
		if _scene.get("_story") != null:
			_scene.call("_on_story_skip")
			_wait_frames = 2
			return
		if bool(_scene.get("_choosing")):
			_scene.call("_on_pre_start")
			_wait_frames = 2
			return
		if sess.state != LevelSession.PLAYING:
			_log("level not playing, state %s" % sess.state)
			_next_level()
			return
		_stage = "play"
		return
	if _stage == "mouse_after_booster":
		if sess.armed_hero_booster() != "":
			_log("mouse: armed, clicking cell")
			_click(_cell_px(Vector2i(4, 4)), true)
			_click(_cell_px(Vector2i(4, 4)), false)
			_move_start_ms = Time.get_ticks_msec()
			_stage = "playing_move"
		else:
			_log("mouse: booster did not arm")
			_scene.call("_on_skip_booster_tutorial")
			_stage = "play"
		return
	if _stage == "playing_move":
		var run_ms: int = Time.get_ticks_msec() - _move_start_ms
		if _mode.begins_with("skip") and not _skipped and queue.is_playing():
			var want_ms: int = 0 if _mode == "skip_early" else 300
			if run_ms >= want_ms and (_mode == "skip_early" or queue.current_plan.size() > 0):
				_skipped = true
				_log("pressing Skip (skip button visible: %s) after %d ms" % [str((_scene.get("skip_button") as Button).visible), run_ms])
				_scene.call("_on_skip_finale")
		if not queue.is_playing():
			if _mode.begins_with("objs"):
				_log("move done: objects %d nodes %d orphans %d plan_steps %d" % [int(Performance.get_monitor(Performance.OBJECT_COUNT)), int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)), int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)), queue.current_plan.size()])
			if float(run_ms) > AnimationSteps.still_time(queue.current_plan) * _speed * 1000.0 + 800.0:
				var kinds: Dictionary = {}
				for st2 in queue.current_plan:
					kinds[String(st2.type)] = int(kinds.get(String(st2.type), 0)) + 1
				_log("SLOW move took %d ms (plan %.2f s, still %.2f s, %d steps) %s" % [run_ms, AnimationSteps.total_duration(queue.current_plan), AnimationSteps.still_time(queue.current_plan), queue.current_plan.size(), str(kinds)])
			_stage = "play"
			_wait_frames = 1
		elif run_ms > 20000:
			_log("HANG move still playing after %d ms; plan size %d" % [run_ms, queue.current_plan.size()])
			quit(2)
		return
	if _stage == "play":
		var st: String = sess.state
		if st != LevelSession.PLAYING:
			_log("level %d ended, state %s after %d moves, %d ms" % [_levels[_index], st, _moves, Time.get_ticks_msec() - _level_started_ms])
			_next_level()
			return
		if _mode == "monkey":
			_moves += 1
			if _moves >= _max_moves:
				_next_level()
				return
			_monkey(sess)
			return
		if _moves >= _max_moves:
			_next_level()
			return
		if _scene.get("_story") != null:
			_scene.call("_on_story_skip")
			return
		if not bool(_scene.call("_can_play")):
			return
		if _mode == "idle" and _moves < 3 and _idle_for != _moves:
			_idle_for = _moves
			_wait_frames = 600
			_log("idling 10 s (hint, prompt bubble)")
			return
		_skipped = false
		var pending: String = sess.booster_tutorial_pending()
		if _mode == "mouse" or _mode == "naturalmouse":
			_mouse_turn(sess, pending)
			return
		if pending != "":
			if _mode == "skip_booster":
				_scene.call("_on_skip_booster_tutorial")
				return
			_log("forced booster step: %s, booster_needed=%s" % [pending, str(_scene.call("booster_needed"))])
			_scene.call("_on_hero_button", pending)
			if sess.armed_hero_booster() == "":
				_log("could not arm %s" % pending)
				_scene.call("_on_skip_booster_tutorial")
				return
			_scene.call("_use_hero_booster", Vector2i(4, 4))
			if sess.armed_hero_booster() != "":
				sess.cancel_hero_booster()
				_scene.call("_on_skip_booster_tutorial")
			_move_start_ms = Time.get_ticks_msec()
			_moves += 1
			_stage = "playing_move"
			return
		var move: Dictionary = {}
		if _mode.begins_with("force_") and _moves % 3 == 0 and _forced_for != _moves:
			_forced_for = _moves
			move = _force_move(sess)
			if not move.is_empty():
				_log("forced %s move (move %d)" % [_mode, _moves + 1])
		if move.is_empty():
			move = LevelBot.choose_move(sess.attempt, _rng)
		if move.is_empty():
			_log("bot found no move")
			_next_level()
			return
		_moves += 1
		_move_start_ms = Time.get_ticks_msec()
		var do_t0: int = Time.get_ticks_usec()
		_scene.call("_do", move)
		var do_ms: float = float(Time.get_ticks_usec() - do_t0) / 1000.0
		if do_ms > 30.0:
			_log("SLOW _do %.0f ms (logic resolve + HUD + queue start) move %d" % [do_ms, _moves])
		if queue.is_playing():
			_stage = "playing_move"


# ---- mouse mode: real clicks and drags sent through the viewport
func _click(p: Vector2, pressed: bool) -> void:
	var e: InputEventMouseButton = InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = pressed
	e.position = p * 0.5
	e.global_position = p * 0.5
	e.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
	root.push_input(e)


func _motion(p: Vector2) -> void:
	var e: InputEventMouseMotion = InputEventMouseMotion.new()
	e.position = p * 0.5
	e.global_position = p * 0.5
	e.button_mask = MOUSE_BUTTON_MASK_LEFT
	root.push_input(e)


func _cell_px(c: Vector2i) -> Vector2:
	return _scene.call("_cell_point", c)


func _mouse_turn(sess: LevelSession, pending: String) -> void:
	var hud: Node = _scene.get("hud")
	if pending != "":
		var r: Rect2 = hud.call("booster_rect", pending)
		_log("mouse: click booster %s at %s (needed=%s)" % [pending, str(r), str(_scene.call("booster_needed"))])
		_click(r.get_center(), true)
		_click(r.get_center(), false)
		_wait_frames = 3
		_stage = "mouse_after_booster"
		return
	var move: Dictionary = LevelBot.choose_move(sess.attempt, _rng)
	if move.is_empty():
		_next_level()
		return
	_moves += 1
	_move_start_ms = Time.get_ticks_msec()
	var a: Vector2i = move.get("from", move.get("cell", Vector2i.ZERO))
	var b: Vector2i = move.get("to", a)
	_click(_cell_px(a), true)
	_motion(_cell_px(a).lerp(_cell_px(b), 0.5))
	_motion(_cell_px(b))
	_click(_cell_px(b), false)
	_stage = "playing_move"


## Forwards only the step types named in the ONLY environment variable (plus "sync") to the real board view: used to find which kind of step leaks.
class OnlyStage:
	extends Node
	var target: Node = null
	var allowed: PackedStringArray = PackedStringArray()
	func play_step(step: Dictionary) -> void:
		var t: String = String(step.type)
		if t == "sync" or allowed.has(t):
			target.play_step(step)
	func cancel_effects() -> void:
		target.cancel_effects()
	func sync_to_board() -> void:
		target.sync_to_board()


# ---- monkey mode: random clicks, drags, booster taps, Skip and pause presses, like a restless player
func _monkey(sess: LevelSession) -> void:
	var r: float = _rng.randf()
	var hud: Node = _scene.get("hud")
	if r < 0.18:
		var move: Dictionary = LevelBot.choose_move(sess.attempt, _rng)
		if not move.is_empty():
			var a: Vector2i = move.get("from", move.get("cell", Vector2i.ZERO))
			var b: Vector2i = move.get("to", a)
			_click(_cell_px(a), true)
			_motion(_cell_px(a).lerp(_cell_px(b), 0.5))
			_motion(_cell_px(b))
			_click(_cell_px(b), false)
	elif r < 0.45:
		var p: Vector2 = Vector2(_rng.randf_range(0.0, 1080.0), _rng.randf_range(0.0, 1920.0))
		_click(p, true)
		_click(p, false)
	elif r < 0.6:
		var board: BoardModel = sess.board()
		var a2: Vector2i = Vector2i(_rng.randi_range(0, board.width - 1), _rng.randi_range(0, board.height - 1))
		var b2: Vector2i = a2 + [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN][_rng.randi_range(0, 3)]
		_click(_cell_px(a2), true)
		_motion(_cell_px(b2))
		_click(_cell_px(b2), false)
	elif r < 0.75:
		var names: Array = ["hoof_tap", "tail_slam", "peach_toss", "feather_fan"]
		var rect: Rect2 = hud.call("booster_rect", names[_rng.randi_range(0, 3)])
		if rect.size.x > 0.0:
			_click(rect.get_center(), true)
			_click(rect.get_center(), false)
	elif r < 0.85:
		_scene.call("_on_skip_finale")
	elif r < 0.9:
		_scene.call("_on_skip_booster_tutorial")
	elif r < 0.93:
		_scene.call("_on_pause")
	elif r < 0.96:
		_scene.call("_on_resume")
	else:
		var board2: BoardModel = sess.board()
		_scene.call("_use_hero_booster", Vector2i(_rng.randi_range(0, board2.width - 1), _rng.randi_range(0, board2.height - 1)))


var _forced_for: int = -1
const FG := preload("res://tests/helpers/frame_gate.gd")


## Modes force_crane (Orb swapped with a Crane: the crane fill), force_rocket (a Row Rocket tapped: the sideways rocket). Puts the pieces on the live board and redraws it.
func _force_move(sess: LevelSession) -> Dictionary:
	var board: BoardModel = sess.board()
	var move: Dictionary = {}
	if _mode == "force_crane":
		var cells: Array[Vector2i] = FG._free_pair(board)
		if cells.is_empty():
			return {}
		board.set_piece(cells[0].x, cells[0].y, "orb", "")
		board.set_piece(cells[1].x, cells[1].y, "crane", "")
		move = {"action": "swap", "from": cells[0], "to": cells[1]}
	elif _mode == "force_rocket":
		var c: Vector2i = FG._free_cell(board)
		if c == Vector2i(-1, -1):
			return {}
		board.set_piece(c.x, c.y, "rocket_row", "")
		move = {"action": "tap", "cell": c}
	if not move.is_empty():
		_scene.get("board_grid").call("setup", board)
		_wait_frames = 10
	return move
