# GUT tests for IR-257 and IR-259 (scene part): the idle hint is a wiggle of the two hint tiles in place; no hand, no arrow, no swap demo; a touch
# restores every tile exactly; nothing at all shows when no legal swap exists. The clock (5 s, touch and move reset) is IR-110, unchanged.
# NEW API (tests/API_CONTRACT.md section 54.4):
#   GreyboxBoardView.wiggle_tick(delta: float) -> void   advances the wiggle by delta seconds; the board view's _process calls it; tests call it with fixed steps
#   GreyboxBoardView.wiggle_cells() -> Array[Vector2i]    the cells that wiggle now ([] when idle)
# Existing API read: GreyboxScene.idle (IdleHint), hand, prompt_hand, board_grid.cell_picture(cell), swap_demo_running(), _hint_cells.
# Check: run this file; the wiggle tests fail until godot-engineer builds section 54.4.
extends "res://tests/helpers/tutorial_view_base.gd"

const BB := preload("res://tests/helpers/board_builder.gd")
const STEP: float = 0.05


func _quiet(level: int) -> Control:
	return await open_quiet(level, SIZES[0])


## Rest transforms of every cell picture.
func _rest(scene: Control) -> Dictionary:
	var out: Dictionary = {}
	var board: BoardModel = (scene.get("session") as LevelSession).board()
	var grid: Node = scene.get("board_grid")
	for y in range(board.height):
		for x in range(board.width):
			var n: Node2D = grid.call("cell_picture", Vector2i(x, y)) as Node2D
			if n != null:
				out[Vector2i(x, y)] = {"pos": n.position, "rot": n.rotation}
	return out


func _moved(scene: Control, rest: Dictionary, cell: Vector2i) -> bool:
	var n: Node2D = (scene.get("board_grid") as Node).call("cell_picture", cell) as Node2D
	return n != null and (n.position.distance_to(rest[cell].pos) > 0.01 or absf(n.rotation - float(rest[cell].rot)) > 0.0001)


func _start_hint(scene: Control, at: float = 4.9) -> void:
	scene.call("_process", 0.0)
	await get_tree().process_frame
	# the idle clock already ran ~0.14 s while the scene opened: reset it so 4.9 s really is 4.9 s
	(scene.get("idle") as IdleHint).touch()
	(scene.get("idle") as IdleHint).tick(at)
	scene.call("_process", 0.0)


func _run_wiggle(scene: Control, seconds: float) -> void:
	var grid: Node = scene.get("board_grid")
	var t: float = 0.0
	while t < seconds:
		scene.call("_process", STEP)
		if grid.has_method("wiggle_tick"):
			grid.call("wiggle_tick", STEP)
		t += STEP


func _check_wiggle(level: int) -> void:
	var scene: Control = await _quiet(level)
	var grid: Node = scene.get("board_grid")
	if not grid.has_method("wiggle_tick") or not grid.has_method("wiggle_cells"):
		fail_test("missing API: GreyboxBoardView.wiggle_tick / wiggle_cells (API_CONTRACT.md section 54.4)")
		return
	var idle: IdleHint = scene.get("idle") as IdleHint
	# scene._process feeds the idle clock too: start at 4.4 s so the 0.5 s of frames below end at 4.9 s
	await _start_hint(scene, 4.4)
	var rest: Dictionary = _rest(scene)
	var hint: Array = scene.get("_hint_cells")
	assert_eq(hint.size(), 2, "level %d: the finder gave a hint pair" % level)
	assert_false(idle.is_showing(), "4.9 s: the hint does not show yet")
	await _run_wiggle(scene, 0.5)
	for c in rest:
		assert_false(_moved(scene, rest, c), "level %d at 4.9 s: tile %s has not moved" % [level, c])
	assert_eq((grid.call("wiggle_cells") as Array).size(), 0, "4.9 s: nothing wiggles")
	idle.tick(0.11)
	scene.call("_process", 0.0)
	assert_true(idle.is_showing(), "5.0 s: the hint shows")
	var moved_any: Dictionary = {}
	var cs: float = float(grid.get("cell_size"))
	for i in range(30):
		await _run_wiggle(scene, STEP)
		for c in rest:
			var n: Node2D = grid.call("cell_picture", c) as Node2D
			if _moved(scene, rest, c):
				moved_any[c] = true
				assert_lt(absf(n.position.x - rest[c].pos.x), cs * 0.5, "tile %s stays inside its own cell sideways" % c)
				assert_lt(absf(n.position.y - rest[c].pos.y), cs * 0.5, "tile %s stays inside its own cell vertically" % c)
	var want: Array = [Vector2i(hint[0]), Vector2i(hint[1])]
	for c in want:
		assert_true(moved_any.has(c), "level %d: hint tile %s wiggles" % [level, c])
	for c in moved_any:
		assert_true(want.has(c), "level %d: only the hint tiles move, but %s did" % [level, c])
	assert_false((scene.get("hand") as Node2D).visible, "no hand shows")
	assert_false((scene.get("prompt_hand") as Node2D).visible, "no tutorial hand shows")
	assert_false(bool(grid.call("swap_demo_running")), "no swap demo runs")
	assert_eq(scene.get("_demo_owner"), null, "no swap demo has an owner")
	# a touch at 6.0 s restores everything in the same frame
	idle.touch()
	scene.call("_process", 0.0)
	for c in rest:
		var n2: Node2D = grid.call("cell_picture", c) as Node2D
		assert_eq(n2.position, rest[c].pos, "touch: tile %s is at its rest position in the same frame" % c)
		assert_eq(n2.rotation, rest[c].rot, "touch: tile %s is at its rest angle in the same frame" % c)
	assert_eq((grid.call("wiggle_cells") as Array).size(), 0, "touch: no cell wiggles")


func test_IR257_level_9_wiggles_the_two_hint_tiles_after_5_seconds_and_nothing_else() -> void:
	await _check_wiggle(9)


func test_IR257_level_1_uses_the_wiggle_too_with_no_hand_and_no_swap_demo() -> void:
	await _check_wiggle(1)


func test_IR257_the_idle_hint_path_never_starts_a_swap_demo_in_the_scene_source() -> void:
	var src: String = FileAccess.get_file_as_string("res://scenes/greybox/greybox.gd")
	var start: int = src.find("func _update_hand()")
	var end: int = src.find("\nfunc ", start + 10)
	var body: String = src.substr(start, end - start)
	assert_false(body.contains("start_swap_demo"), "the idle hint code runs no start_swap_demo")
	assert_false(body.contains("show_swap"), "the idle hint code draws no swap loop")
	assert_false(body.contains("hand.tap("), "the idle hint code shows no hand")


func test_IR257_a_move_stops_the_wiggle_and_the_clock_restarts() -> void:
	var scene: Control = await _quiet(9)
	var grid: Node = scene.get("board_grid")
	if not grid.has_method("wiggle_tick"):
		fail_test("missing API: GreyboxBoardView.wiggle_tick (API_CONTRACT.md section 54.4)")
		return
	var idle: IdleHint = scene.get("idle") as IdleHint
	await _start_hint(scene)
	var rest: Dictionary = _rest(scene)
	idle.tick(0.1)
	scene.call("_process", 0.0)
	await _run_wiggle(scene, 0.3)
	idle.move_made()
	scene.call("_process", 0.0)
	for c in rest:
		assert_false(_moved(scene, rest, c), "after a move: tile %s is at rest" % c)
	assert_false(idle.is_showing())
	idle.tick(4.9)
	assert_false(idle.is_showing(), "5 s again after the move")


func test_IR259_no_legal_swap_means_no_wiggle_no_hand_no_arrow() -> void:
	var board: BoardModel = BB.blank()
	var found: Dictionary = HintFinder.find(board, {})
	assert_eq(String(found.get("kind", "")), "none", "a board with no legal swap gives kind none")
	assert_eq((found.get("cells", []) as Array).size(), 0, "and no cells")
	var idle: IdleHint = IdleHint.new()
	idle.set_playing(true)
	idle.set_hint_available(false)
	idle.tick(5.0)
	assert_false(idle.is_showing(), "5.0 s idle with no hint available: nothing shows")
