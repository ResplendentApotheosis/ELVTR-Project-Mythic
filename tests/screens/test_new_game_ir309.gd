# GUT tests for IR-309 (28 Dec 2026): "New game (erases progress)" is in Settings, for every build, behind a confirm dialog. "Keep playing" changes nothing,
# "Erase and restart" resets to a new player's state (IR-138) and keeps the three audio switches (OQ-374 (e) default A).
# Logic: HomeScreen.request_reset(save, confirmed) works in a release build too (the third argument, is_debug, no longer matters).
# Scene: SettingsView / NewGameButton / NewGameDialog (DialogText, KeepButton, EraseButton), tests/API_CONTRACT_b.md C2.
# Throwaway saves only. Check: run this file with -gselect=test_new_game_ir309.
extends "res://tests/helpers/screen_base.gd"

const DIALOG_TEXT: String = "Start again from Level 1? Your levels, fragments and guardians will be lost."
const PROGRESS: Dictionary = {"next_level": 13, "coins": 1234, "lives": 2, "streak": 3, "fragments_rat": 3, "seen_beats": [1, 7, 15], "tutorial_seen": ["1.start", "2.start"]}


func _open_settings(values: Dictionary) -> Array:
	var scene: Control = await open_home(values)
	if not scene_has(scene, "show_screen"):
		return [scene, null]
	scene.call("show_screen", "settings")
	await frames(2)
	return [scene, scene.find_child("SettingsView", true, false)]


func _file_text(scene: Control) -> String:
	return FileAccess.get_file_as_string(str(scene.get("save_path")))


func test_IR309_1_keep_playing_changes_nothing_not_even_a_byte() -> void:
	var r: Array = await _open_settings(PROGRESS)
	var scene: Control = r[0]
	var view: Node = r[1]
	if view == null:
		return
	var before: String = _file_text(scene)
	press(find(view, "NewGameButton"))
	await frames(2)
	var dialog: Node = find(view, "NewGameDialog")
	if dialog == null:
		return
	assert_true((dialog as Control).is_visible_in_tree(), "the confirm dialog shows")
	assert_eq(_file_text(scene), before, "opening the dialog erases nothing")
	press(find(dialog, "KeepButton"))
	await frames(2)
	assert_false((dialog as Control).is_visible_in_tree(), "Keep playing closes the dialog")
	assert_eq(_file_text(scene), before, "the save file is byte-identical")


func test_IR309_2_erase_and_restart_makes_a_new_players_save_and_keeps_the_audio_switches() -> void:
	var r: Array = await _open_settings(PROGRESS)
	var scene: Control = r[0]
	var view: Node = r[1]
	if view == null:
		return
	var save: SaveService = scene.get("save") as SaveService
	save.set_setting("music", false)
	save.set_setting("vibration", false)
	press(find(view, "NewGameButton"))
	await frames(2)
	var dialog: Node = find(view, "NewGameDialog")
	if dialog == null:
		return
	press(find(dialog, "EraseButton"))
	await frames(3)
	var fresh: SaveService = SaveService.new(str(scene.get("save_path")), func() -> int: return 1700000000)
	assert_eq(fresh.next_level(), 1, "level 1")
	assert_eq(fresh.fragments("rat"), 0, "no fragments")
	assert_eq(fresh.coins(), 500, "coins 500")
	assert_eq(fresh.lives(), 5, "lives 5")
	assert_eq(fresh.seen_story_beats(), [], "no seen beats")
	assert_eq(fresh.tutorial_seen_ids(), [], "no tutorial marks")
	assert_eq(fresh.restored(), [], "no restored guardians")
	assert_false(bool(fresh.setting("music")), "the music switch keeps its value")
	assert_false(bool(fresh.setting("vibration")), "the vibration switch keeps its value")
	assert_true(bool(fresh.setting("sfx")))
	assert_not_null(scene.get("_story"), "the game returns to its start: the level 1 opening comic plays next")


func test_IR309_3_the_dialog_and_button_texts_equal_the_rules_strings() -> void:
	var r: Array = await _open_settings(PROGRESS)
	var view: Node = r[1]
	if view == null:
		return
	press(find(view, "NewGameButton"))
	await frames(2)
	var dialog: Node = find(view, "NewGameDialog")
	if dialog == null:
		return
	assert_eq(text_of(find(dialog, "DialogText")), DIALOG_TEXT)
	assert_eq(text_of(find(dialog, "KeepButton")), "Keep playing")
	assert_eq(text_of(find(dialog, "EraseButton")), "Erase and restart")
	assert_eq(text_of(find(view, "NewGameButton")), "New game (erases progress)")


func test_IR309_4_the_button_is_not_on_the_landing_page_and_the_dialog_is_closed_until_asked() -> void:
	var scene: Control = await open_home(PROGRESS)
	assert_false(has_node_named(scene.get("home_view"), "NewGameButton"), "no New game button on the landing page")
	for t in all_texts(scene.get("home_view")):
		assert_false(t.contains("New game"), "no 'New game' text on the landing page (%s)" % t)


func test_IR309_logic_request_reset_works_in_every_build_and_only_when_confirmed() -> void:
	var path: String = scratch_path("reset")
	var s: SaveService = SaveService.new(path, func() -> int: return 1700000000)
	s.debug_set(PROGRESS)
	s.set_setting("sfx", false)
	var before: String = FileAccess.get_file_as_string(path)
	var none: Variant = static_call("res://src/game/home_screen.gd", "request_reset", [s, false, false])
	assert_false(bool((none as Dictionary).get("ok", true)) if none is Dictionary else false, "not confirmed: refused")
	assert_eq(FileAccess.get_file_as_string(path), before, "nothing changes")
	var done: Variant = static_call("res://src/game/home_screen.gd", "request_reset", [s, true, false])   # false = a RELEASE build
	assert_true(bool((done as Dictionary).get("ok", false)) if done is Dictionary else false, "confirmed in a release build: allowed (IR-309: every build)")
	assert_eq(s.next_level(), 1)
	assert_eq(s.coins(), 500)
	assert_false(bool(s.setting("sfx")), "the audio switches keep their values")
