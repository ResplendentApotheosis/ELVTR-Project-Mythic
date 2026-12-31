# Plays seeded bot moves through the REAL game screen (real window, throwaway save) and logs frame times: (a) a frame over 50 ms = hitch, (b) nothing drawn changing in the board for more than 0.3 s while the queue is playing (input closed).
# Run (not headless, nothing else running): "$GODOT_BIN" --path . --resolution 540x960 -s res://tools/timing/hang_log_live.gd -- v1 [--levels=1,5,9,15,22,25,35,36,38] [--seeds=1-3] [--moves=15] -> reports/timing/hang_log_live_<label>.txt
# "Drawn" = position, scale, rotation, alpha, visibility of every CanvasItem under the board view, compared frame to frame (so effects outside the board view are not seen). The bot's rng uses the seed; the game's own board seed is the session's, so the boards differ from the plan-only log.
# Check: file starts "# hang log live" and ends with the summary and the line "measured with nothing else running".
extends SceneTree

const SCENE: String = "res://scenes/greybox/greybox.tscn"
const SAVE: String = "user://zf_hang_live_save.json"
const HITCH_MS: float = 50.0
var LIMIT: float = 0.3
var _scene: Control = null
var _rows: Array[String] = []
var _hitches: int = 0
var _hangs: int = 0
var _longest: float = 0.0
var _worst_ms: float = 0.0
var _frames: int = 0
var _moves_done: int = 0


func _parse_list(text: String) -> Array[int]:
	var out: Array[int] = []
	for part in text.split(","):
		if part.contains("-"):
			var ab: PackedStringArray = part.split("-")
			for n in range(int(ab[0]), int(ab[1]) + 1):
				out.append(n)
		elif part != "":
			out.append(int(part))
	return out


func _initialize() -> void:
	_run()


func _run() -> void:
	var label: String = "run"
	var levels: Array[int] = _parse_list("1,5,9,15,22,25,35,36,38")
	var seeds: Array[int] = _parse_list("1-3")
	var moves: int = 15
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--levels="):
			levels = _parse_list(a.substr(9))
		elif a.begins_with("--seeds="):
			seeds = _parse_list(a.substr(8))
		elif a.begins_with("--moves="):
			moves = int(a.substr(8))
		elif a.begins_with("--limit="):
			LIMIT = float(a.substr(8))
		elif not a.begins_with("--"):
			label = a
	for level in levels:
		if not FileAccess.file_exists(LevelLoader.level_path(level)):
			continue
		for sd in seeds:
			await _play_level(level, sd, moves)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	var lines: PackedStringArray = []
	lines.append("# hang log live %s" % label)
	lines.append("# sweep: levels=%s seeds=%s moves<=%d; real window; a row is a hitch (one frame over %.0f ms) or a still (nothing drawn changes in the board for more than %.1f s while the queue plays)" % [str(levels), str(seeds), moves, HITCH_MS, LIMIT])
	lines.append("# columns: level seed move kind start_s length_s frame_ms | plan step(s) active then, and the step before / next | open = queue still playing")
	lines.append_array(_rows)
	if _rows.is_empty():
		lines.append("none")
	lines.append("# summary: moves swept %d, frames %d, hitches %d, stills %d, longest still %.2f s, worst frame %.1f ms" % [_moves_done, _frames, _hitches, _hangs, _longest, _worst_ms])
	lines.append("# machine note: measured with nothing else running; %s, %s" % [OS.get_name(), RenderingServer.get_video_adapter_name()])
	var path: String = ProjectSettings.globalize_path("res://reports/timing/hang_log_live_%s.txt" % label)
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	f.store_string("\n".join(lines) + "\n")
	f.close()
	print("HANG LOG LIVE %s: moves %d hitches %d stills %d longest %.2f worst frame %.1f ms" % [label, _moves_done, _hitches, _hangs, _longest, _worst_ms])
	quit(0)


func _fresh_scene(level: int) -> void:
	if _scene != null:
		_scene.queue_free()
		await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	_scene = (load(SCENE) as PackedScene).instantiate() as Control
	_scene.set("save_path", SAVE)
	root.add_child(_scene)
	for i in range(5):
		await process_frame
	var save: SaveService = SaveService.new(SAVE, Callable(_scene, "_now"))
	var beats: Array = []
	for i in range(1, 61):
		beats.append(i)
	save.debug_set({"next_level": level, "coins": 1000, "lives": 5, "seen_beats": beats, "booster_tutorial_done": ["hoof_tap", "tail_slam", "peach_toss", "feather_fan"]})
	_scene.set("save", save)


func _play_level(level: int, sd: int, max_moves: int) -> void:
	await _fresh_scene(level)
	_scene.call("_open_level", LevelLoader.level_path(level), false)
	for i in range(40):
		await process_frame
	var guard: int = 0
	while _scene.get("_story") != null and guard < 8:
		_scene.call("_on_story_skip")
		guard += 1
		await process_frame
	if bool(_scene.get("_choosing")):
		_scene.call("_start_with", [], false)
	for i in range(30):
		await process_frame
	var session: LevelSession = _scene.get("session")
	var queue: AnimationQueue = _scene.get("queue")
	var view: Node = _scene.get("board_grid")
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = sd * 1000 + level
	var n: int = 0
	while session.state == LevelSession.PLAYING and n < max_moves:
		var move: Dictionary = LevelBot.choose_move(session.attempt, rng)
		if move.is_empty():
			break
		n += 1
		_scene.call("_do", move)
		if not queue.is_playing():
			await process_frame
			if not queue.is_playing():
				break
		await _watch(level, sd, n, queue, view)
		_moves_done += 1
		for i in range(10):
			await process_frame


## Frame by frame while the queue plays: logs hitches and stills.
func _watch(level: int, sd: int, n: int, queue: AnimationQueue, view: Node) -> void:
	var t0: int = Time.get_ticks_usec()
	var last: int = t0
	var prev_sig: Array = _signature(view)
	var still_from: float = -1.0
	var guard: int = 0
	while queue.is_playing() and guard < 1500:
		guard += 1
		await process_frame
		var now: int = Time.get_ticks_usec()
		var ms: float = float(now - last) / 1000.0
		var t: float = float(now - t0) / 1000000.0
		_frames += 1
		_worst_ms = maxf(_worst_ms, ms)
		if ms > HITCH_MS:
			_hitches += 1
			_rows.append("L%d seed %d move %d hitch start %.2f len %.3f frame %.1f ms | %s" % [level, sd, n, t - ms / 1000.0, ms / 1000.0, ms, _steps_at(queue, t - ms / 1000.0, t)])
		var sig: Array = _signature(view)
		if sig == prev_sig:
			if still_from < 0.0:
				still_from = float(last - t0) / 1000000.0
		else:
			if still_from >= 0.0 and float(last - t0) / 1000000.0 - still_from > LIMIT:
				_still_row(level, sd, n, still_from, float(last - t0) / 1000000.0, queue, ms)
			still_from = -1.0
		prev_sig = sig
		last = Time.get_ticks_usec()   # the scan time is not counted in the next frame's delta
	if still_from >= 0.0:
		var end: float = float(Time.get_ticks_usec() - t0) / 1000000.0
		if end - still_from > LIMIT:
			_still_row(level, sd, n, still_from, end, queue, 0.0)


func _still_row(level: int, sd: int, n: int, a: float, b: float, queue: AnimationQueue, ms: float) -> void:
	_hangs += 1
	_longest = maxf(_longest, b - a)
	_rows.append("L%d seed %d move %d still start %.2f len %.2f frame %.1f ms | %s | open: queue playing" % [level, sd, n, a, b - a, ms, _steps_at(queue, a, b)])


## Two numbers per frame (a sum and a count) over every visible CanvasItem under `view`; any move, scale, turn or fade changes them.
func _signature(view: Node) -> Array:
	var sum: float = 0.0
	var count: int = 0
	var stack: Array[Node] = [view]
	while not stack.is_empty():
		var nd: Node = stack.pop_back()
		for c in nd.get_children():
			stack.append(c)
		if nd is CanvasItem and (nd as CanvasItem).is_visible_in_tree():
			count += 1
			var ci: CanvasItem = nd as CanvasItem
			var p: Vector2 = ci.get_global_transform().origin
			var sc: Vector2 = ci.get_global_transform().get_scale()
			sum += p.x * 1.0 + p.y * 1.7 + ci.modulate.a * 301.0 + sc.x * 53.0 + sc.y * 71.0 + ci.get_global_transform().get_rotation() * 97.0 + float(count % 7) * 0.0
			if nd is Sprite2D or nd is TextureRect:
				sum += float(((nd as Sprite2D).texture.get_rid().get_id() % 1000) if nd is Sprite2D and (nd as Sprite2D).texture != null else 0)
	return [snappedf(sum, 0.001), count]


## Active plan steps in [a, b] (type, name, cell), plus the step ending just before and the one starting next.
func _steps_at(queue: AnimationQueue, a: float, b: float) -> String:
	var plan: Array[Dictionary] = queue.current_plan
	if plan.is_empty():
		return "no plan"
	var starts: Array[float] = AnimationSteps.start_times(plan)
	var active: PackedStringArray = []
	var before_i: int = -1
	var next_i: int = -1
	var before_end: float = -1.0
	var next_start: float = 1.0e9
	for i in range(plan.size()):
		var d: float = float(plan[i].get("duration", 0.0))
		if starts[i] < b and starts[i] + d > a and d > 0.0:
			if active.size() < 4:
				active.append(_name(plan, i))
		if starts[i] + d <= a + 0.02 and starts[i] + d > before_end:
			before_end = starts[i] + d
			before_i = i
		if starts[i] >= b - 0.02 and starts[i] < next_start:
			next_start = starts[i]
			next_i = i
	return "active: %s | before: %s | next: %s" % [", ".join(active) if not active.is_empty() else "none", _name(plan, before_i), _name(plan, next_i)]


func _name(steps: Array[Dictionary], i: int) -> String:
	if i < 0:
		return "none"
	var s: Dictionary = steps[i]
	var txt: String = "%s#%d" % [String(s.type), i]
	for k in ["name", "label", "hold_rule"]:
		if s.has(k):
			txt += " %s=%s" % [k, str(s[k])]
	for k in ["cell", "from"]:
		if s.has(k):
			txt += " %s=%s" % [k, str(s[k])]
	if s.has("with"):
		txt += " with=%d" % int(s.with)
	return txt
