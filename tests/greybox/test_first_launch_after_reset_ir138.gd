# Regression tests (IR-138, IR-127): after "New game (reset)" or the F2 "Reset progress" button, the level 1 comic must be VISIBLE
# (it once opened hidden, so the board ignored input and the 1.start prompt never showed). Real greybox scene, throwaway save.
# Flow: reset -> story view visible -> tap it (its own gui_input, like a real tap) until it closes -> home with the hand on Play
# -> Play -> level 1 PLAYING, 1.start prompt showing, a real swap (2,5)->(3,5) accepted (moves 30 -> 29).
# Check: run res://tests/greybox/test_first_launch_after_reset_ir138.gd.
extends GutTest

const SCENE: String = "res://scenes/greybox/greybox.tscn"
const REAL_SAVE: String = "user://greybox_save.json"

var _scratch: Array[String] = []
var _backup: Dictionary = {}


func before_all() -> void:
	for suffix in ["", ".tmp", ".bak"]:
		var f: String = REAL_SAVE + suffix
		if FileAccess.file_exists(f):
			_backup[f] = FileAccess.get_file_as_bytes(f)


func after_all() -> void:
	for suffix in ["", ".tmp", ".bak"]:
		var f: String = REAL_SAVE + suffix
		if _backup.has(f):
			var h: FileAccess = FileAccess.open(f, FileAccess.WRITE)
			h.store_buffer(_backup[f])
			h.close()
		elif FileAccess.file_exists(f):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(f))


func after_each() -> void:
	for p in _scratch:
		for f in [p, p + ".tmp", p + ".bak"]:
			if FileAccess.file_exists(f):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	_scratch = []


func _home_with_progress() -> Control:
	var scene: Control = (load(SCENE) as PackedScene).instantiate() as Control
	add_child_autofree(scene)
	var path: String = "user://zf_ir138f_%d.json" % Time.get_ticks_usec()
	_scratch.append(path)
	var s: SaveService = SaveService.new(path, Callable(scene, "_now"))
	s.debug_set({"next_level": 31, "coins": 1234, "lives": 2, "seen_beats": [1, 4, 15], "tutorial_seen": ["1.start", "2.start"]})
	scene.save = s
	scene.session = LevelSession.new(LevelLoader.level_path(31), s)
	(scene.get("session") as LevelSession).debug_enabled = true
	scene.call("show_home")
	return scene


func _click(scene: Control, pos: Vector2, pressed: bool) -> void:
	var e: InputEventMouseButton = InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = pressed
	e.position = pos
	e.global_position = pos
	scene.call("_unhandled_input", e)


func _tap_story_view(scene: Control) -> void:
	var e: InputEventMouseButton = InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	(scene.get("story_view") as Control).call("_on_input", e)


## The whole first launch after a reset has been started by `start_reset`; checks every step from there.
func _check_first_launch(scene: Control) -> void:
	var story_view: Control = scene.get("story_view") as Control
	assert_not_null(scene.get("_story"), "the level 1 comic is open")
	assert_true(story_view.is_visible_in_tree(), "the comic is VISIBLE, not open but hidden")
	var taps: int = 0
	while scene.get("_story") != null and taps < 40:
		_tap_story_view(scene)
		taps += 1
	assert_null(scene.get("_story"), "tapping the comic closes it (%d taps)" % taps)
	assert_false(story_view.is_visible_in_tree(), "the comic is gone")
	await get_tree().process_frame
	await get_tree().process_frame
	var home: Node = scene.get("home_view")
	assert_true((home as Control).is_visible_in_tree(), "then the home page")
	assert_eq(String(home.call("welcome_kind")), "first_visit")
	assert_true(bool(home.call("welcome_hand_visible")), "the hand is on Play")
	var play: Button = home.find_child("PlayButton", true, false) as Button
	play.pressed.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	var session: LevelSession = scene.get("session") as LevelSession
	assert_eq(session.level_id(), 1)
	assert_eq(session.state, LevelSession.PLAYING, "level 1 is PLAYING")
	assert_false((home as Control).is_visible_in_tree(), "home is gone")
	assert_eq(String(session.tutorial_prompt_showing().get("id", "")), "1.start", "the 1.start prompt shows")
	assert_eq(session.moves_left(), 30)
	var grid: Node2D = scene.get("board_grid") as Node2D
	var size: float = float(grid.get("cell_size"))
	var xf: Transform2D = grid.get_global_transform()
	var from: Vector2 = xf * BoardInput.cell_center(Vector2i(2, 5), size)
	var to: Vector2 = xf * BoardInput.cell_center(Vector2i(3, 5), size)
	_click(scene, from, true)   # click the piece (selects it), then click its neighbour (swaps)
	_click(scene, from, false)
	_click(scene, to, true)
	_click(scene, to, false)
	assert_eq(session.moves_left(), 29, "the swap (2,5)->(3,5) was accepted: moves 30 -> 29")


func test_IR138_IR127_new_game_yes_reset_shows_the_comic_then_play_works() -> void:
	var scene: Control = _home_with_progress()
	await get_tree().process_frame
	(scene.get("home_view").find_child("NewGameResetButton", true, false) as Button).pressed.emit()
	(scene.get("home_view").find_child("NewGameConfirmButton", true, false) as Button).pressed.emit()
	await _check_first_launch(scene)


func test_IR138_IR127_f2_reset_progress_shows_the_comic_then_play_works() -> void:
	var scene: Control = _home_with_progress()
	await get_tree().process_frame
	var key: InputEventKey = InputEventKey.new()
	key.keycode = KEY_F2
	key.pressed = true
	scene.call("_unhandled_input", key)
	assert_true((scene.get_node("DebugPanel") as Control).visible, "F2 opens the debug panel")
	(scene.get("reset_progress_button") as Button).pressed.emit()
	await _check_first_launch(scene)
