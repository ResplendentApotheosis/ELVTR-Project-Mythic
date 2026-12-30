# withdrawn 30 Dec 2026: replaced by IR-340..343 (Start over in Settings); the pending tests below stay withdrawn, the "no such node" test still holds.
# GUT scene tests for IR-138 (CLARIFIES IR-107 (a)): a small "New game (reset)" button on the HOME screen in debug builds, visible
# without opening the F2 panel, with a confirm tap; release builds have no such node. NEW API (tests/API_CONTRACT.md section 41.4):
#   GreyboxHomeView descendants (found with find_child): NewGameResetButton (Button, text contains "New game (reset)"),
#     NewGameConfirmButton and NewGameCancelButton (Buttons; both hidden until NewGameResetButton is pressed, cancel hides them again),
#     and the accessors welcome_kind() -> String and welcome_hand_visible() -> bool.
#   greybox.gd show_home(): builds/keeps NewGameResetButton when session.debug_enabled, otherwise the node does not exist (freed, not hidden).
#   Confirm: HomeScreen.request_reset, then the home page is shown and the level 1 comic plays over it (scene._story level 1);
#   after the comic (_on_story_skip) the home page shows the first-visit line with the hand on Play and NO attempt is open.
# Throwaway saves are swapped in; the real user://greybox_save.json is never touched (save_path is set before _ready). Check: run res://tests/greybox.
extends GutTest

const TA := preload("res://tests/helpers/tutorial_api.gd")
const SCENE: String = "res://scenes/greybox/greybox.tscn"

var _scratch: Array[String] = []


func after_each() -> void:
	for p in _scratch:
		for f in [p, p + ".tmp", p + ".bak"]:
			if FileAccess.file_exists(f):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	_scratch = []


func _scene() -> Control:
	var scene: Control = (load(SCENE) as PackedScene).instantiate() as Control
	var path: String = "user://zf_ir138s_boot_%d_%d.json" % [Time.get_ticks_usec(), _scratch.size()]
	_scratch.append(path)
	scene.set("save_path", path)   # before _ready, so the real user://greybox_save.json is never opened
	add_child_autofree(scene)
	return scene


func _twelve_ids() -> Array:
	var ids: Array = []
	for lv in TA.MOMENTS:
		for m in TA.MOMENTS[lv]:
			if ids.size() < 12:
				ids.append("%s.%s" % [lv, m])
	return ids


## Home screen showing a throwaway save: levels 1 to 30 won, 12 tutorial ids seen, beats 1, 4 and 15 seen.
func _home(scene: Control, debug: bool = true) -> SaveService:
	var path: String = "user://zf_ir138s_%d_%d.json" % [Time.get_ticks_usec(), _scratch.size()]
	_scratch.append(path)
	var s: SaveService = SaveService.new(path, Callable(scene, "_now"))
	s.debug_set({"next_level": 31, "coins": 1234, "lives": 2, "seen_beats": [1, 7, 15], "tutorial_seen": _twelve_ids()})
	scene.save = s
	scene.session = LevelSession.new(LevelLoader.level_path(31), s)
	(scene.get("session") as LevelSession).debug_enabled = debug
	scene.call("show_home")
	return s


func _node(scene: Control, node_name: String) -> Node:
	return (scene.get("home_view") as Node).find_child(node_name, true, false)


func _press(scene: Control, node_name: String) -> void:
	var b: Node = _node(scene, node_name)
	if b == null:
		fail_test("HomeView has no node named " + node_name)
		return
	(b as Button).pressed.emit()


func test_IR138_debug_home_shows_the_button_with_the_panel_closed_and_clear_of_play() -> void:
	pending("IR-138 / IR-309 (28 Dec 2026): the debug-only home button is retired; New game lives in Settings behind a confirm step for every build; see tests/screens/test_new_game_ir309.gd")
	return
	var scene: Control = _scene()
	_home(scene)
	await get_tree().process_frame
	await get_tree().process_frame
	assert_false((scene.get_node("DebugPanel") as Control).visible, "the F2 panel is closed")
	var b: Node = _node(scene, "NewGameResetButton")
	assert_not_null(b, "a NewGameResetButton on the home screen")
	if b == null:
		return
	assert_true((b as Button).text.contains("New game (reset)"), (b as Button).text)
	assert_true((b as Button).is_visible_in_tree(), "visible without opening any panel")
	var play: Button = _node(scene, "PlayButton") as Button
	assert_false((b as Button).get_global_rect().intersects(play.get_global_rect()), "it does not overlap Play")
	assert_true(play.is_visible_in_tree())


func test_IR138_release_home_has_no_such_node() -> void:
	var scene: Control = _scene()
	_home(scene, false)
	await get_tree().process_frame
	await get_tree().process_frame
	assert_null(_node(scene, "NewGameResetButton"), "the node is absent, not just hidden")
	assert_null(_node(scene, "NewGameConfirmButton"))


func test_IR138_tap_shows_confirm_cancel_changes_nothing_confirm_resets() -> void:
	pending("IR-138 / IR-309 (28 Dec 2026): the debug-only home button is retired; New game lives in Settings behind a confirm step for every build; see tests/screens/test_new_game_ir309.gd")
	return
	var scene: Control = _scene()
	var s: SaveService = _home(scene)
	await get_tree().process_frame
	var confirm: Node = _node(scene, "NewGameConfirmButton")
	assert_not_null(confirm, "a confirm control exists")
	if confirm == null:
		return
	assert_false((confirm as Button).is_visible_in_tree(), "hidden until the first tap")
	_press(scene, "NewGameResetButton")
	assert_true((confirm as Button).is_visible_in_tree(), "the confirm control shows")
	assert_eq(s.next_level(), 31, "nothing is reset by the first tap")
	assert_eq(s.tutorial_seen_ids().size(), 12)
	_press(scene, "NewGameCancelButton")
	assert_false((confirm as Button).is_visible_in_tree(), "cancel closes it")
	assert_eq(s.next_level(), 31, "cancel leaves the save exactly as it was")
	assert_eq(s.coins(), 1234)
	assert_eq(s.tutorial_seen_ids().size(), 12)
	assert_eq(s.seen_story_beats(), [1, 7, 15])
	_press(scene, "NewGameResetButton")
	_press(scene, "NewGameConfirmButton")
	assert_eq(s.lives(), 5)
	assert_eq(s.coins(), 500)
	assert_eq(s.next_level(), 1)
	assert_eq(s.fragments("rat"), 0)
	assert_eq(s.tutorial_seen_ids(), [], "tutorial_seen = [] (the comic does not mark any prompt)")


func test_IR138_after_confirm_the_comic_plays_then_home_shows_the_hand_on_play_then_play_starts_level_1_with_its_prompt() -> void:
	pending("IR-138 / IR-309 (28 Dec 2026): the debug-only home button is retired; New game lives in Settings behind a confirm step for every build; see tests/screens/test_new_game_ir309.gd")
	return
	var scene: Control = _scene()
	var s: SaveService = _home(scene)
	await get_tree().process_frame
	_press(scene, "NewGameResetButton")
	_press(scene, "NewGameConfirmButton")
	assert_not_null(scene.get("_story"), "the level 1 comic plays first")
	if scene.get("_story") != null:
		assert_eq(int((scene.get("_story") as StoryPlayer).level()), 1)
	assert_true(s.seen_story_beats().has(1), "marked seen when it starts")
	scene.call("_on_story_skip")
	await get_tree().process_frame
	await get_tree().process_frame
	var home: Node = scene.get("home_view")
	assert_true((home as Control).is_visible_in_tree(), "then the home page")
	assert_eq((scene.get("session") as LevelSession).attempt, null, "no attempt is open")
	assert_eq(String(home.call("welcome_kind")), "first_visit")
	assert_true(bool(home.call("welcome_hand_visible")), "the hand is on Play")
	_press(scene, "PlayButton")
	var session: LevelSession = scene.get("session") as LevelSession
	assert_eq(session.level_id(), 1, "Play goes to the level 1 board")
	assert_eq(session.state, LevelSession.PLAYING)
	await get_tree().process_frame
	await get_tree().process_frame
	assert_eq(String(session.tutorial_prompt_showing().get("id", "")), "1.start", "the 1.start prompt shows again")
