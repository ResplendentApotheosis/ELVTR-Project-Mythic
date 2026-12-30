# GUT tests for IR-340 to IR-342 and IR-344 (30 Dec 2026): the Settings "Start over" button, its "Are you sure?" dialog (Yes, start over / Keep my progress),
# the reset to a new player (settings kept, opening story plays: OQ-385 c default), and the safety rules (modal, default focus on Keep, not during a level).
# All labels are read from the ONE constant SettingsView.START_OVER_LABELS. Names: tests/API_CONTRACT_b.md section R. Throwaway saves only.
# Check: run this file with -gselect=test_start_over_ir340_342.
extends "res://tests/helpers/screen_base.gd"

const Api: Script = preload("res://tests/helpers/start_over_api.gd")
const PROGRESS: Dictionary = {"next_level": 12, "coins": 1234, "lives": 2, "streak": 3, "fragments_rat": 3, "seen_beats": [1, 7, 15], "tutorial_seen": ["1.start", "2.start"]}

var _real_before: Dictionary = {}


func before_all() -> void:
	_real_before = Api.real_snapshot()


func after_all() -> void:
	assert_eq(Api.real_snapshot(), _real_before, "IR-343: the real save has the same existence, size and modified time")
	assert_eq(Api.leftovers("zf_boot_") + Api.leftovers("zf_save_"), [],"IR-343: no throwaway save is left behind")


func before_each() -> void:
	Api.guard_on(true)


func after_each() -> void:
	Api.guard_check(self)
	Api.guard_on(false)
	super.after_each()


func _open_settings(values: Dictionary = PROGRESS) -> Array:
	var scene: Control = await open_home(values)
	if not scene_has(scene, "show_screen"):
		return [scene, null]
	scene.call("show_screen", "settings")
	await frames(2)
	return [scene, scene.find_child("SettingsView", true, false)]


func _bytes(scene: Control) -> String:
	return FileAccess.get_file_as_string(str(scene.get("save_path")))


func _writes() -> int:
	var v: Variant = Api.scall(self, Api.SAVE_FILE, "writes_done")
	return int(v) if v != null else -1


func _dialog_open(view: Node) -> Control:
	press(find(view, "StartOverButton"))
	await frames(2)
	return find(view, "StartOverDialog") as Control


# ---------------------------------------------------------------- IR-340

func test_IR340_1_the_start_over_button_exists_with_the_constant_label_and_nothing_is_written() -> void:
	var r: Array = await _open_settings()
	var scene: Control = r[0]
	var view: Node = r[1]
	if view == null:
		return
	var btn: Node = find(view, "StartOverButton")
	if btn == null:
		return
	assert_true((btn as Control).is_visible_in_tree(), "the Start over button shows in Settings")
	assert_false((btn as BaseButton).disabled, "and is enabled when no level is in play")
	assert_eq(text_of(btn), String(Api.labels(self).button), "its label is read from SettingsView.START_OVER_LABELS")
	assert_ne(text_of(btn), "", "the label is not empty")
	var dialog: Node = find(view, "StartOverDialog")
	if dialog != null:
		assert_false((dialog as Control).is_visible_in_tree(), "the dialog is closed until asked")
	assert_eq((scene.get("save") as SaveService).next_level(), 12, "level 12 reached")


func test_IR340_2_tapping_start_over_opens_the_dialog_with_both_buttons_and_changes_nothing() -> void:
	var r: Array = await _open_settings()
	var scene: Control = r[0]
	var view: Node = r[1]
	if view == null:
		return
	var text: String = _bytes(scene)
	var w: int = _writes()
	var save: SaveService = scene.get("save") as SaveService
	# The save is written with a fixed 2023 clock but the scene uses the real clock, so lives regenerate to 5. Compare with the values before the tap.
	var before_vals: Array = [save.next_level(), save.coins(), save.lives(), save.streak(), save.fragments("rat")]
	var dialog: Control = await _dialog_open(view)
	if dialog == null:
		return
	assert_true(dialog.is_visible_in_tree(), "the dialog shows")
	var labels: Dictionary = Api.labels(self)
	assert_eq(text_of(find(dialog, "StartOverYesButton")), String(labels.yes))
	assert_eq(text_of(find(dialog, "StartOverKeepButton")), String(labels.keep))
	assert_eq(_bytes(scene), text, "the save file is byte-identical")
	assert_eq(_writes(), w, "no save write happened")
	assert_eq([save.next_level(), save.coins(), save.lives(), save.streak(), save.fragments("rat")], before_vals)


func test_IR340_3_keep_my_progress_closes_the_dialog_keeps_settings_open_and_the_save_identical() -> void:
	var r: Array = await _open_settings()
	var scene: Control = r[0]
	var view: Node = r[1]
	if view == null:
		return
	var text: String = _bytes(scene)
	var dialog: Control = await _dialog_open(view)
	if dialog == null:
		return
	press(find(dialog, "StartOverKeepButton"))
	await frames(2)
	assert_false(dialog.is_visible_in_tree(), "the dialog closes")
	assert_eq(str(scene.call("current_screen")), "settings", "Settings stays open")
	assert_eq(_bytes(scene), text, "byte-identical")


func test_IR340_4_the_back_key_and_a_tap_outside_count_as_keep_my_progress() -> void:
	var r: Array = await _open_settings()
	var scene: Control = r[0]
	var view: Node = r[1]
	if view == null:
		return
	var text: String = _bytes(scene)
	var dialog: Control = await _dialog_open(view)
	if dialog == null:
		return
	var cancel: InputEventAction = InputEventAction.new()
	cancel.action = "ui_cancel"
	cancel.pressed = true
	Input.parse_input_event(cancel)
	await frames(2)
	assert_false(dialog.is_visible_in_tree(), "the back key closes the dialog")
	assert_eq(str(scene.call("current_screen")), "settings", "the back key closed only the dialog, not Settings")
	assert_eq(_bytes(scene), text, "byte-identical after the back key")
	dialog = await _dialog_open(view)
	var tap: InputEventMouseButton = InputEventMouseButton.new()
	tap.button_index = MOUSE_BUTTON_LEFT
	tap.pressed = true
	tap.position = Vector2(4, 4)   # the corner, far from the centred panel
	dialog.gui_input.emit(tap)
	await frames(2)
	assert_false(dialog.is_visible_in_tree(), "a tap outside the panel closes the dialog")
	assert_eq(_bytes(scene), text, "byte-identical after the outside tap")


# ---------------------------------------------------------------- IR-341 (scene side)

func test_IR341_scene_yes_start_over_resets_keeps_switches_and_plays_the_opening_story_on_home() -> void:
	var r: Array = await _open_settings()
	var scene: Control = r[0]
	var view: Node = r[1]
	if view == null:
		return
	var save: SaveService = scene.get("save") as SaveService
	save.set_setting("music", false)
	save.set_setting("sfx", false)
	save.set_setting("vibration", false)
	var settings: Dictionary = (SaveFile.read(str(scene.get("save_path"))).settings as Dictionary).duplicate()
	var dialog: Control = await _dialog_open(view)
	if dialog == null:
		return
	press(find(dialog, "StartOverYesButton"))
	await frames(3)
	var expected: Dictionary = SaveFile.new_save()
	expected["settings"] = settings
	var disk: Dictionary = SaveFile.read(str(scene.get("save_path")))
	# the opening story plays next, so its beat may be marked seen by now: compare everything else with the defaults
	disk.erase("seen_beats")
	expected.erase("seen_beats")
	assert_eq(disk, expected, "every progress field is the fresh-install default (SaveFile.new_save())")
	assert_false(bool(save.setting("music")), "music off kept")
	assert_false(bool(save.setting("sfx")), "sound effects off kept")
	assert_false(bool(save.setting("vibration")), "vibration off kept")
	assert_not_null(scene.get("_story"), "the opening story plays as on first launch (OQ-385 c, default A)")
	assert_false(scene.call("current_screen") == "settings", "Settings is no longer on top: the player is on the home screen flow")
	var home_texts: Array[String] = all_texts(scene.get("home_view"))
	var found: bool = false
	for t in home_texts:
		if t.contains("Play Level 1") or t.contains("Level 1"):
			found = true
	assert_true(found, "the home screen offers Play Level 1 (%s)" % [home_texts])


# ---------------------------------------------------------------- IR-342

func test_IR342_1_one_tap_on_start_over_never_resets() -> void:
	var r: Array = await _open_settings()
	var scene: Control = r[0]
	var view: Node = r[1]
	if view == null:
		return
	var w: int = _writes()
	var text: String = _bytes(scene)
	press(find(view, "StartOverButton"))
	await frames(3)
	assert_eq(_bytes(scene), text, "one tap: byte-identical")
	assert_eq(_writes(), w, "one tap: no save write at all")
	assert_eq((scene.get("save") as SaveService).next_level(), 12)


func test_IR342_2_the_dialog_is_modal_and_keep_my_progress_has_the_default_focus() -> void:
	var r: Array = await _open_settings()
	var view: Node = r[1]
	if view == null:
		return
	var btn: Control = find(view, "StartOverButton") as Control
	var dialog: Control = await _dialog_open(view)
	if dialog == null or btn == null:
		return
	assert_eq(dialog.mouse_filter, Control.MOUSE_FILTER_STOP, "the dialog backdrop stops taps")
	assert_true(dialog.get_global_rect().encloses(btn.get_global_rect()), "the backdrop covers the Start over button and every other Settings button")
	var keep: Control = find(dialog, "StartOverKeepButton") as Control
	var yes: Control = find(dialog, "StartOverYesButton") as Control
	assert_true(keep != null and keep.has_focus(), "Keep my progress has the default focus")
	assert_true(yes != null and not yes.has_focus(), "Yes, start over does not")
	var enter: InputEventAction = InputEventAction.new()
	enter.action = "ui_accept"
	enter.pressed = true
	Input.parse_input_event(enter)   # Enter on the default focus must be 'keep', never the wipe
	await frames(2)
	assert_eq(((r[0] as Control).get("save") as SaveService).next_level(), 12, "Enter right after opening does not reset")


func test_IR342_3_no_enabled_start_over_while_a_level_is_in_play() -> void:
	var scene: Control = await open_home(PROGRESS)
	if not scene_has(scene, "show_screen"):
		return
	var session: Object = scene.get("session")
	session.call("start")
	assert_eq(str(session.get("state")), "playing", "sanity: a level is in play")
	scene.call("show_screen", "settings")
	await frames(2)
	var view: Node = scene.find_child("SettingsView", true, false)
	if view != null and (view as Control).is_visible_in_tree():
		var btn: Node = view.find_child("StartOverButton", true, false)
		assert_true(btn == null or not (btn as Control).is_visible_in_tree() or (btn as BaseButton).disabled, "if Settings opens during a level, Start over is hidden or disabled")
	assert_eq((scene.get("save") as SaveService).next_level(), 12, "nothing changed")


func test_IR342_3b_settings_view_hides_or_disables_start_over_while_a_level_is_in_play() -> void:
	var save: SaveService = make_save(PROGRESS)
	var view: Control = SettingsView.new()
	add_child_autofree(view)
	view.call("refresh", save)
	if not view.has_method("set_level_playing"):
		fail_test("missing API: SettingsView.set_level_playing(bool) (API_CONTRACT_b.md R)")
		return
	view.call("set_level_playing", true)
	await frames(1)
	var btn: BaseButton = find(view, "StartOverButton") as BaseButton
	if btn != null:
		assert_true(btn.disabled or not btn.is_visible_in_tree(), "hidden or disabled in play")
	view.call("set_level_playing", false)
	await frames(1)
	if btn != null:
		assert_true(btn.is_visible_in_tree() and not btn.disabled, "back to normal when no level is in play")


func test_IR342_4_the_app_going_to_the_background_or_a_rotation_counts_as_keep_my_progress() -> void:
	var r: Array = await _open_settings()
	var scene: Control = r[0]
	var view: Node = r[1]
	if view == null:
		return
	var text: String = _bytes(scene)
	for what in [Node.NOTIFICATION_APPLICATION_PAUSED, Node.NOTIFICATION_APPLICATION_FOCUS_OUT]:
		var dialog: Control = await _dialog_open(view)
		if dialog == null:
			return
		view.notification(what)
		await frames(2)
		assert_false(dialog.is_visible_in_tree(), "notification %d closes the dialog as Keep my progress" % what)
		assert_eq(_bytes(scene), text, "byte-identical")
	var dialog2: Control = await _dialog_open(view)
	if dialog2 == null:
		return
	scene.call("set_view_size", Vector2(1920, 1080))   # a rotation
	await frames(2)
	assert_false(dialog2.is_visible_in_tree(), "a rotation closes the dialog as Keep my progress")
	assert_eq(_bytes(scene), text, "byte-identical after the rotation")


# ---------------------------------------------------------------- IR-344: FUTURE, not built

func test_IR344_coming_soon_message_is_not_built_yet() -> void:
	pending("IR-344 (FUTURE, 30 Dec 2026): Play with no next level file shows a friendly 'coming soon' message; not built now, no test written (OQ-385 d)")
