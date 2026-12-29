# GUT tests for IR-317 (28 Dec 2026): every screen of item 8 opens from the landing page and has a way back with the landing page unchanged; inside a level the pause
# menu and the Out of moves, Level won and Level failed popups open at their own moments (OQ-371 (c) default A: no Journal/Guardians/How to play/Settings mid-level).
# Scene API (tests/API_CONTRACT_b.md C): GreyboxScene.show_screen(name), current_screen(), the bottom row buttons JournalButton, GuardiansButton, HowToPlayButton, SettingsButton.
# Check: run this file with -gselect=test_screen_reach_ir317.
extends "res://tests/helpers/screen_base.gd"

const UF := preload("res://tests/helpers/ui_fixes.gd")
const R9 := preload("res://tests/helpers/round9.gd")
const SCREENS: Array = [["JournalButton", "journal", "JournalView"], ["GuardiansButton", "guardians", "GuardiansView"], ["HowToPlayButton", "how_to_play", "HowToPlayView"], ["SettingsButton", "settings", "SettingsView"]]

var _paths: Array = []


func after_each() -> void:
	UF.cleanup(_paths)
	_paths = []
	super.after_each()


func test_IR317_1_each_screen_opens_from_the_landing_page_and_goes_back_unchanged() -> void:
	var scene: Control = await open_home({"next_level": 7, "coins": 321, "lives": 4, "fragments_rat": 2})
	if not scene_has(scene, "current_screen"):
		return
	var home: Control = scene.get("home_view") as Control
	var texts_before: Array[String] = all_texts(home)
	var file_before: String = FileAccess.get_file_as_string(str(scene.get("save_path")))
	assert_eq(String(scene.call("current_screen")), "home")
	for row in SCREENS:
		press(find(find(home, "BottomRow"), String(row[0])))
		await frames(2)
		assert_eq(String(scene.call("current_screen")), String(row[1]), "%s opens the %s screen" % [row[0], row[1]])
		var view: Node = scene.find_child(String(row[2]), true, false)
		assert_not_null(view, "%s exists" % row[2])
		if view == null:
			continue
		assert_true((view as Control).is_visible_in_tree(), "%s is on screen" % row[2])
		assert_false(home.is_visible_in_tree(), "the landing page is covered while %s shows" % row[1])
		press(find(view, "BackButton"))
		await frames(2)
		assert_eq(String(scene.call("current_screen")), "home", "back from %s" % row[1])
		assert_true(home.is_visible_in_tree(), "the landing page shows again")
		assert_eq(all_texts(home), texts_before, "its state is unchanged after %s" % row[1])
	assert_eq(FileAccess.get_file_as_string(str(scene.get("save_path"))), file_before, "opening and closing the screens wrote nothing to the save")


func test_IR317_2_in_a_level_the_pause_menu_opens_and_resume_leaves_the_board_unchanged() -> void:
	var o: Dictionary = await R9.open_scene(self, 12)
	var scene: Control = o.scene
	var session: LevelSession = scene.get("session") as LevelSession
	var grid: Dictionary = BoardSnapshot.piece_grid(session.board())
	scene.call("_on_pause")
	await get_tree().process_frame
	assert_eq(String(scene.call("_current_page")), "pause")
	scene.call("_on_resume")
	await get_tree().process_frame
	assert_eq(BoardSnapshot.piece_grid(session.board()), grid)
	if scene_has(scene, "current_screen"):
		assert_eq(String(scene.call("current_screen")), "level", "mid-level no item 8 screen is open (OQ-371 (c) default A)")
	R9.cleanup(o.path)


func test_IR317_3_a_win_a_fail_and_an_out_of_moves_each_show_their_popup() -> void:
	# win: the primed 3-match on the creature
	var w: Dictionary = await UF.open(self, 12, 5, UF.NEAR)
	_paths.append_array(w.paths)
	var scene: Control = w.scene
	UF.swap(scene)
	await UF.settle(self, scene)
	var guard: int = 0
	while String(scene.call("_current_page")) != "win" and guard < 400:
		if scene.get("skip_button") != null and (scene.get("skip_button") as Button).is_visible_in_tree():
			(scene.get("skip_button") as Button).pressed.emit()
		await get_tree().process_frame
		guard += 1
	assert_eq(String(scene.call("_current_page")), "win", "a win shows the Level won popup")
	# out of moves, then decline: the offer, then the failed popup
	var f: Dictionary = await UF.open(self, 12, 1, UF.FAR, {"coins": 1000})
	_paths.append_array(f.paths)
	var s2: Control = f.scene
	UF.swap(s2)
	await UF.settle(self, s2)
	assert_eq(String(s2.call("_current_page")), "offer", "running out of moves shows the Out of moves popup")
	(s2.get("popups") as GreyboxPopups).decline_button.pressed.emit()
	await frames(3)
	assert_eq(String(s2.call("_current_page")), "retry", "declining shows the Level failed popup")
