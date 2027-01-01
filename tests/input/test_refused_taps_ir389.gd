# GUT tests for IR-389 (owner chat 1 Jan 2027, item 8): the combined build keeps early input (INPUT_EARLY_ENABLED true); every tap refused while input is closed is logged, one line per tap, to the throwaway file
# user://refused_taps.txt (time_s, level, move, cell, step that holds input closed, reason closed | moving_tile), never to the save; the hang report prints "refused taps: <n>" equal to the lines of the file; a refused tap changes nothing.
# Uses a throwaway save (tests/helpers/ui_fixes.gd, user://zf_uifix_*), never user://greybox_save.json.
# NEW API (tests/API_CONTRACT_h.md H8): class RefusedTaps (src/presentation/refused_taps.gd): PATH, reset(), count(), lines() -> PackedStringArray, format_line(time_s, level, move, cell, step, reason) -> String,
# report_lines() -> PackedStringArray (contains "refused taps: <n>" and the 10 most frequent holding steps); GreyboxScene logs in _unhandled_input when it refuses a tap. Check: run with -gselect=test_refused_taps_ir389.
extends GutTest

const UF := preload("res://tests/helpers/ui_fixes.gd")
const R10 := preload("res://tests/helpers/round10.gd")
const RT_PATH: String = "res://src/presentation/refused_taps.gd"
const FILE: String = "user://refused_taps.txt"
var _paths: Array = []


func after_each() -> void:
	UF.cleanup(_paths)
	_paths = []


func _rt(fn: String, args: Array = []) -> Variant:
	var s: GDScript = load(RT_PATH)
	if s == null:
		fail_test("missing file src/presentation/refused_taps.gd (tests/API_CONTRACT_h.md H8)")
		return null
	for m in s.get_script_method_list():
		if String(m.name) == fn:
			return s.callv(fn, args)
	fail_test("missing API: RefusedTaps.%s (tests/API_CONTRACT_h.md H8)" % fn)
	return null


func _file_lines() -> PackedStringArray:
	var out: PackedStringArray = []
	if not FileAccess.file_exists(FILE):
		return out
	for l in FileAccess.get_file_as_string(FILE).split("\n"):
		if String(l).strip_edges() != "":
			out.append(String(l))
	return out


func _click(scene: Control, cell: Vector2i) -> void:
	var grid: GreyboxBoardView = scene.get("board_grid")
	var pos: Vector2 = grid.to_global(BoardInput.cell_center(cell, grid.cell_size))
	for pressed in [true, false]:
		var ev: InputEventMouseButton = InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = pressed
		ev.position = pos
		ev.global_position = pos
		scene.call("_unhandled_input", ev)


func _open(id: int, moves: int) -> Control:
	var o: Dictionary = await UF.open(self, id, moves, UF.FAR)
	_paths.append_array(o.paths)
	var scene: Control = o.scene
	var guard: int = 0
	while scene.get("_story") != null and guard < 30:
		if (scene.get("_story") as StoryPlayer).skip_available():
			scene.call("_on_story_skip")
		else:
			scene.call("_on_story_tap")
		guard += 1
	await get_tree().process_frame
	UF.prime(scene)
	return scene


const LINE_RE: String = "^time_s=\\d+(\\.\\d+)? level=\\d+ move=\\d+ cell=\\d+,\\d+ step=\\S+ reason=(closed|moving_tile)$"


func test_IR389_1_early_input_is_on_by_default_and_the_file_is_not_the_save() -> void:
	assert_true(AnimationSteps.INPUT_EARLY_ENABLED, "INPUT_EARLY_ENABLED is true in the combined build (IR-389 (1))")
	var p: Variant = load(RT_PATH).get_script_constant_map().get("PATH", "") if load(RT_PATH) != null else ""
	assert_eq(String(p), FILE, "RefusedTaps.PATH is user://refused_taps.txt")
	assert_ne(String(p), "user://greybox_save.json", "never the save file")
	var src: String = FileAccess.get_file_as_string(RT_PATH) if FileAccess.file_exists(RT_PATH) else ""
	assert_false(src.contains("SaveService") or src.contains("greybox_save"), "the refused-tap code does not touch the save")


func test_IR389_format_one_line_per_tap_with_time_level_move_cell_step_reason() -> void:
	var line: Variant = _rt("format_line", [1.234, 7, 3, Vector2i(4, 5), "fall#2", "closed"])
	if line == null:
		return
	var re: RegEx = RegEx.new()
	re.compile(LINE_RE)
	assert_true(re.search(String(line)) != null, "the line reads time_s=... level=... move=... cell=c,r step=... reason=closed|moving_tile, got '%s'" % String(line))
	assert_true(String(line).contains("level=7") and String(line).contains("move=3") and String(line).contains("cell=4,5") and String(line).contains("step=fall#2"), "it carries the values")


func test_IR389_1_a_swap_tapped_while_input_is_closed_writes_one_line_and_does_nothing() -> void:
	_rt("reset")
	var scene: Control = await _open(5, 10)
	var session: LevelSession = scene.get("session")
	var grid_before: Dictionary = BoardSnapshot.piece_grid(session.board())
	var save_md5: String = FileAccess.get_md5(String(scene.get("save_path")))
	UF.swap(scene)   # the primed 3-match: a plan plays, input is closed right now
	var moves_after_swap: int = session.moves_left()
	var board_after_swap: Dictionary = BoardSnapshot.piece_grid(session.board())
	assert_true((scene.get("queue") as AnimationQueue).is_playing(), "precondition: the plan is playing")
	var before_lines: int = _file_lines().size()
	_click(scene, Vector2i(1, 1))
	await get_tree().process_frame
	var lines: PackedStringArray = _file_lines()
	assert_eq(lines.size(), before_lines + 1, "one new line in user://refused_taps.txt for the refused tap (got %d lines)" % lines.size())
	if lines.size() > before_lines:
		var last: String = lines[lines.size() - 1]
		var re: RegEx = RegEx.new()
		re.compile(LINE_RE)
		assert_true(re.search(last) != null, "the line has the fixed columns: '%s'" % last)
		assert_true(last.contains("level=5") and last.contains("cell=1,1"), "it names the level and the cell: '%s'" % last)
		assert_false(last.contains("step= ") or last.contains("step=none") or last.contains("step=unknown"), "and the plan step that holds input closed: '%s'" % last)
	assert_eq(session.moves_left(), moves_after_swap, "a refused tap changes no moves (IR-389 (5))")
	assert_eq(BoardSnapshot.piece_grid(session.board()), board_after_swap, "and no board")
	assert_eq(grid_before.size(), board_after_swap.size(), "same board size")
	assert_eq(FileAccess.get_md5(String(scene.get("save_path"))), save_md5, "the throwaway save is byte-identical: the log is a separate file")
	scene.queue_free()
	await get_tree().process_frame


func test_IR389_3_twenty_refused_taps_leave_the_save_byte_identical_and_the_count_matches_the_file() -> void:
	_rt("reset")
	var scene: Control = await _open(5, 10)
	var save_path: String = String(scene.get("save_path"))
	var md5: String = FileAccess.get_md5(save_path)
	UF.swap(scene)
	var n: int = 0
	while n < 20 and (scene.get("queue") as AnimationQueue).is_playing():
		_click(scene, Vector2i(n % 9, 2))
		n += 1
		await get_tree().process_frame
	assert_gte(n, 5, "several taps were made while the plan played")
	assert_eq(FileAccess.get_md5(save_path), md5, "the save file is byte-identical before and after the refused taps")
	var lines: PackedStringArray = _file_lines()
	assert_gte(lines.size(), n - 2, "about one line per refused tap (%d taps, %d lines)" % [n, lines.size()])
	var rep: Variant = _rt("report_lines")
	if rep != null:
		var text: String = "\n".join(rep as PackedStringArray)
		assert_true(text.contains("refused taps: %d" % lines.size()), "the hang report prints 'refused taps: %d' equal to the lines in the file: %s" % [lines.size(), text])
	scene.queue_free()
	await get_tree().process_frame


func test_IR389_2_a_tap_on_a_piece_that_is_still_moving_is_refused_as_moving_tile_when_early_input_is_open() -> void:
	_rt("reset")
	var scene: Control = await _open(5, 10)
	var session: LevelSession = scene.get("session")
	var queue: AnimationQueue = scene.get("queue")
	UF.swap(scene)
	var grid: GreyboxBoardView = scene.get("board_grid")
	var taps: int = 0
	var early_window: bool = false
	var guard: int = 0
	while queue.is_playing() and guard < 400:
		guard += 1
		var steps: Array[Dictionary] = []
		steps.assign(queue.current_plan)
		if not steps.is_empty() and AnimationSteps.INPUT_EARLY_ENABLED:
			var moving_cell: Vector2i = BoardInput.NO_CELL
			for id in R10._snapshot(grid):
				var p: Dictionary = R10._snapshot(grid)[id]
				if int(p.tweens) > 0 and bool(p.visible) and float(p.scale) > 0.5:
					moving_cell = BoardInput.pixel_to_cell(p.pos, grid.cell_size, session.board().width, session.board().height)
					break
			if moving_cell != BoardInput.NO_CELL and taps < 6:
				var moves_before: int = session.moves_left()
				_click(scene, moving_cell)
				taps += 1
				assert_eq(session.moves_left(), moves_before, "a tap on a moving piece does not play (IR-172, IR-176)")
				if not _file_lines().is_empty():
					early_window = true
		await get_tree().process_frame
	assert_gt(taps, 0, "a moving piece was found to tap")
	var moving_lines: int = 0
	for l in _file_lines():
		if l.contains("reason=moving_tile"):
			moving_lines += 1
	assert_gt(moving_lines, 0, "a tap on a moving piece is logged reason=moving_tile (%d taps, lines: %s)" % [taps, str(_file_lines())])
	scene.queue_free()
	await get_tree().process_frame


func test_IR389_4_the_hang_log_tool_prints_the_refused_tap_count() -> void:
	var src: String = FileAccess.get_file_as_string("res://tools/timing/hang_log.gd")
	assert_true(src.contains("RefusedTaps") or src.contains("refused_taps"), "tools/timing/hang_log.gd reads the refused-tap log (IR-389 (3))")
	assert_true(src.contains("refused taps:"), "and prints 'refused taps: <n>'")


func test_IR389_5_early_input_opens_before_the_plan_ends_on_a_cascade_and_never_after_it() -> void:
	var PB := load("res://tests/helpers/picture_bare.gd")
	var early: int = 0
	var moves: Array[Dictionary] = []
	for lv in [2, 3, 6, 10, 15, 20]:
		moves.append_array(PB.replay(lv, 1, 20))
	for m in moves:
		var open_t: float = AnimationSteps.input_open_time(m.steps)
		var total: float = AnimationSteps.total_duration(m.steps)
		assert_lte(open_t, total + 0.0001, "input never opens after the plan ends")
		if open_t < total - 0.05:
			early += 1
	assert_gt(early, 0, "with INPUT_EARLY_ENABLED some move opens input before the plan ends (effect-only tails)")
