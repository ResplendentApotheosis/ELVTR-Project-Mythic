# Test helper for playtest round 9 (IR-176 to IR-185; API_CONTRACT.md section 48): a line logger, the "settled state" check of IR-176 (every picture
# on its cell, no tween running), the piece-picture group scan of IR-177, and a scene opener for the real greybox screen.
# Pure helpers; a missing API makes ONE test fail with a clear message. Check: used by tests/presentation/test_*_ir176 to _ir185 and tests/greybox/*_ir178, _ir184.
extends RefCounted

const NA := preload("res://tests/helpers/new_api.gd")
const SCENE: String = "res://scenes/greybox/greybox.tscn"
const GROUP: String = "piece_pictures"
const FRAME: float = 1.0 / 60.0


## Collects every printed line (Godot 4.5+ Logger), to read the WATCHDOG / STALL / OFFCELL / PICTURES lines.
class LineLog:
	extends Logger
	var lines: Array[String] = []
	func _log_message(message: String, _error: bool) -> void:
		lines.append(message)

	func with_prefix(prefix: String) -> Array[String]:
		var out: Array[String] = []
		for l in lines:
			if l.begins_with(prefix):
				out.append(l)
		return out


## The picture nodes of the view: every node of group "piece_pictures" under the view (an orphan the view's dictionary lost is still found),
## not counting nodes already queued for deletion.
static func pictures(view: Node) -> Array[Node2D]:
	var out: Array[Node2D] = []
	for n in view.get_tree().get_nodes_in_group(GROUP):
		if view.is_ancestor_of(n) and not n.is_queued_for_deletion():
			out.append(n as Node2D)
	return out


## Number of cells the logic board occupies (a plain piece, special, fragment, drop item or hatchling), read the way the view reads it.
static func occupied(board: BoardModel) -> int:
	return BoardSnapshot.piece_grid(board).size()


## The cell centre in the view's own pixels.
static func centre(view: GreyboxBoardView, cell: Vector2i) -> Vector2:
	return BoardInput.cell_center(cell, view.cell_size)


## Problems with the "settled state" of IR-176 (1): each entry is a short text. Empty = settled.
## Checks the cell tiles the view knows (position within 0.01 px of the cell centre, scale 1, rotation 0, alpha 1, no live tween on them).
static func settled_problems(view: GreyboxBoardView, ignore_scale_pulse: bool = true) -> Array[String]:
	var out: Array[String] = []
	for cell in view._tiles:
		var t: Node2D = view._tiles[cell]
		var want: Vector2 = centre(view, cell)
		if t.position.distance_to(want) > 0.01:
			out.append("%s off its cell by %.2f px" % [cell, t.position.distance_to(want)])
		var is_special: bool = BoardModel.SPECIAL_KINDS.has(String((t as GreyboxPieceTile).look.get("kind", "")))
		if not (ignore_scale_pulse and is_special):   # a still special breathes 100% to 103% (IR-166 (5))
			if not t.scale.is_equal_approx(Vector2.ONE):
				out.append("%s scale %s" % [cell, t.scale])
		elif t.scale.x < 0.999 or t.scale.x > 1.031 or not is_equal_approx(t.scale.x, t.scale.y):
			out.append("%s special scale %s" % [cell, t.scale])
		if absf(t.rotation) > 0.0001:
			out.append("%s rotation %.3f" % [cell, t.rotation])
		if t.modulate.a < 0.999:
			out.append("%s alpha %.2f" % [cell, t.modulate.a])
		for prop in [&"position", &"scale", &"rotation", &"modulate"]:
			if MotionRegistry.active_count(t, prop) > 0:
				out.append("%s has a live tween on %s" % [cell, prop])
	return out


## A greybox screen on `level` at a viewport size with every story beat seen and the earlier boosters past their tutorial step.
## Returns {"scene", "path"}; the caller deletes the throwaway save (see `cleanup`).
static func open_scene(test: GutTest, level: int, vp: Vector2 = Vector2(1080, 1920), extra: Dictionary = {}, tutorial_seen: Array = []) -> Dictionary:
	var scene: Control = (load(SCENE) as PackedScene).instantiate() as Control
	var path: String = "user://zf_r9_%d.json" % Time.get_ticks_usec()
	scene.set("save_path", path)
	test.add_child_autofree(scene)
	var s: SaveService = SaveService.new(path, Callable(scene, "_now"))
	var beats: Array = []
	for i in range(1, 51):
		beats.append(i)
	var data: Dictionary = {"next_level": level, "seen_beats": beats, "tutorial_seen": tutorial_seen, "coins": 1000, "lives": 5}
	data.merge(earlier_boosters(level), true)
	data.merge(extra, true)
	s.debug_set(data)
	scene.set("save", s)
	scene.set("session", LevelSession.new(LevelLoader.level_path(level), s))
	if scene.has_method("set_view_size"):
		scene.call("set_view_size", vp)
	scene.call("show_home")
	((scene.get("home_view") as Node).find_child("PlayButton", true, false) as Button).pressed.emit()
	await test.get_tree().process_frame
	await test.get_tree().process_frame
	if bool(scene.get("_choosing")):
		scene.call("_on_pre_start")
		await test.get_tree().process_frame
	if scene.has_method("set_view_size"):
		scene.call("set_view_size", vp)
	await test.get_tree().process_frame
	await test.get_tree().process_frame
	return {"scene": scene, "path": path}


## Save fields that make every booster before `level` unlocked and past its tutorial step (as the IR-119 tests do).
static func earlier_boosters(level: int) -> Dictionary:
	var unlocked: Array = []
	var uses: Dictionary = {}
	for b in ["hoof_tap", "tail_slam", "peach_toss", "feather_fan"]:
		if MetaRules.booster_unlock_level(b) < level:
			unlocked.append(b)
			uses[b] = 2
	return {"hero_unlocked": unlocked, "booster_uses": uses, "booster_tutorial_done": unlocked.duplicate()}


static func cleanup(path: String) -> void:
	for f in [path, path + ".tmp", path + ".bak"]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(f))


## Total nodes in the subtree (the node itself included).
static func subtree(n: Node) -> int:
	var c: int = 1
	for ch in n.get_children():
		c += subtree(ch)
	return c


## True when `obj` has a method of that name; otherwise fails the test ONCE with the contract name and returns false.
static func need_method(test: GutTest, obj: Object, fn: String, what: String) -> bool:
	if obj != null and obj.has_method(fn):
		return true
	test.fail_test("missing API: %s.%s (tests/API_CONTRACT.md section 48)" % [what, fn])
	return false


## True when the script at `path` has a static function `fn`; otherwise fails the test ONCE.
static func need_static(test: GutTest, path: String, fn: String, what: String) -> bool:
	if NA.has_fn(path, fn):
		return true
	test.fail_test("missing API: %s.%s (tests/API_CONTRACT.md section 48)" % [what, fn])
	return false


## A real board view and queue on `level` (bot play). Game time runs `fast` times faster (Engine.time_scale; the caller resets it to 1.0).
## Returns {"att", "view", "q", "rng"}.
static func bot_scene(test: GutTest, level: int, seed_value: int, fast: float) -> Dictionary:
	Engine.time_scale = fast
	var att: LevelAttempt = LevelLoader.load_file(LevelLoader.level_path(level), {"seed": seed_value})
	var view: GreyboxBoardView = GreyboxBoardView.new()
	test.add_child_autofree(view)
	view.setup(att.board)
	var q: AnimationQueue = AnimationQueue.new()
	q.stage = view
	q.slow_motion = 1.0 / fast
	test.add_child_autofree(q)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = level * 100 + seed_value
	return {"att": att, "view": view, "q": q, "rng": rng}


## One real bot move resolved at once, then played through the queue until `finished`. Returns false when no move was possible.
static func bot_move(test: GutTest, s: Dictionary) -> bool:
	var att: LevelAttempt = s.att
	att.board.moves = maxi(att.board.moves, 5)
	var move: Dictionary = LevelBot.choose_move(att, s.rng)
	if move.is_empty():
		return false
	var before: Dictionary = BoardSnapshot.piece_grid(att.board)
	var events: Array[BoardEvent] = []
	if move.has("from"):
		events = MatchResolver.swap(att.board, move.get("from", Vector2i.ZERO), move.get("to", Vector2i.ZERO))
	else:
		events = MatchResolver.tap(att.board, move.cell)
	if events.is_empty():
		return false
	var q: AnimationQueue = s.q
	q.play(events, before, att.board)
	var t0: int = Time.get_ticks_msec()
	while q.is_playing() and Time.get_ticks_msec() - t0 < 8000:
		await test.get_tree().process_frame
	return true


## MotionRegistry.total_active() read through load(), so a missing function fails ONE test (returns -1) and not the whole script.
static func total_active(test: GutTest) -> int:
	var path: String = "res://src/presentation/motion_registry.gd"
	if not NA.has_fn(path, "total_active"):
		test.fail_test("missing API: MotionRegistry.total_active (tests/API_CONTRACT.md section 48.1)")
		return -1
	return int(NA.script(path).call("total_active"))


## Cells that hold a picture tile now (reading order). Levels have holes and pillars, so tests pick cells from here and never hard-code them.
static func tile_cells(view: GreyboxBoardView) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for y in range(view.board.height):
		for x in range(view.board.width):
			if view._tiles.has(Vector2i(x, y)):
				out.append(Vector2i(x, y))
	return out


## `n` vertically consecutive cells that all hold a tile (a column of pieces); the first n tile cells when no such run exists.
static func column_run(view: GreyboxBoardView, n: int) -> Array[Vector2i]:
	for x in range(view.board.width):
		var run: Array[Vector2i] = []
		for y in range(view.board.height):
			if view._tiles.has(Vector2i(x, y)):
				run.append(Vector2i(x, y))
				if run.size() == n:
					return run
			else:
				run = []
	return tile_cells(view).slice(0, n)
