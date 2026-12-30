# GUT tests for IR-307 (Settings) and IR-308 (audio switches only in Settings, each on its own channel), 28 Dec 2026.
# Logic: AudioSwitches (src/game/audio_switches.gd), settings keys "music", "sfx", "vibration" in SaveService (default on), buses "Music" and "SFX".
# Scene: SettingsView and its nodes (tests/API_CONTRACT_b.md C2), GreyboxScene.show_screen(name) / current_screen().
# Throwaway saves only. Check: run this file with -gselect=test_settings_audio_ir307_308.
extends "res://tests/helpers/screen_base.gd"

const AS: String = "res://src/game/audio_switches.gd"
const R9 := preload("res://tests/helpers/round9.gd")
const SWITCH_NODES: Array[String] = ["MusicSwitch", "SfxSwitch", "VibrationSwitch"]


func _save() -> SaveService:
	return SaveService.new(scratch_path("audio"), func() -> int: return 1700000000)


func _muted(bus: String) -> bool:
	var i: int = AudioServer.get_bus_index(bus)
	if i < 0:
		fail_test("audio bus %s does not exist" % bus)
		return false
	return AudioServer.is_bus_mute(i)


func test_IR308_1_the_three_switches_default_to_on_and_the_buses_exist_after_apply() -> void:
	var s: SaveService = _save()
	for key in ["music", "sfx", "vibration"]:
		assert_true(bool(s.setting(key)), "%s defaults to on (OQ-374 (b))" % key)
	static_call(AS, "apply", [s])
	assert_gte(AudioServer.get_bus_index("Music"), 0, "the Music bus exists (created at start when missing)")
	assert_gte(AudioServer.get_bus_index("SFX"), 0, "the SFX bus exists")
	assert_false(_muted("Music"))
	assert_false(_muted("SFX"))


func test_IR308_2_each_switch_changes_only_its_own_channel() -> void:
	var s: SaveService = _save()
	static_call(AS, "apply", [s])
	static_call(AS, "set_switch", [s, "music", false])
	assert_true(_muted("Music"), "Music off mutes the Music bus")
	assert_false(_muted("SFX"), "and not SFX")
	assert_true(truthy(static_call(AS, "haptic", [s, 40])), "the haptic call still runs (vibration is on)")
	static_call(AS, "set_switch", [s, "music", true])
	static_call(AS, "set_switch", [s, "sfx", false])
	assert_true(_muted("SFX"), "Sound effects off mutes SFX")
	assert_false(_muted("Music"), "and not Music")
	static_call(AS, "set_switch", [s, "sfx", true])
	static_call(AS, "set_switch", [s, "vibration", false])
	assert_false(truthy(static_call(AS, "haptic", [s, 40])), "Vibration off: the haptic call is skipped")
	assert_false(_muted("Music"))
	assert_false(_muted("SFX"))
	assert_true(bool(s.setting("music")) and bool(s.setting("sfx")), "the other two values are unchanged")
	assert_false(bool(s.setting("vibration")))


func test_IR307_2_a_switch_is_remembered_between_sessions() -> void:
	var path: String = scratch_path("remember")
	var s: SaveService = SaveService.new(path, func() -> int: return 1700000000)
	static_call(AS, "set_switch", [s, "music", false])
	var again: SaveService = SaveService.new(path, func() -> int: return 1700000000)
	assert_false(bool(again.setting("music")), "Music is still off after reopening")
	assert_true(bool(again.setting("sfx")) and bool(again.setting("vibration")), "the others are unchanged")


func test_IR308_3_the_saved_values_are_applied_when_the_scene_starts_before_any_sound() -> void:
	var boot: String = scratch_path("boot")
	var s: SaveService = SaveService.new(boot, func() -> int: return 1700000000)
	s.debug_set({"seen_beats": ALL_BEATS.duplicate()})
	s.set_setting("music", false)
	s.set_setting("sfx", false)
	var scene: Control = (load(SCENE) as PackedScene).instantiate() as Control
	scene.set("save_path", boot)
	add_child_autofree(scene)
	await frames(2)
	assert_true(_muted("Music"), "Music was off in the save: the bus is muted from the start")
	assert_true(_muted("SFX"), "SFX was off in the save: the bus is muted from the start")


func test_IR308_4_no_source_file_keeps_the_retired_pause_switch_flag() -> void:
	var hits: Array[String] = []
	for root in ["res://src", "res://scenes"]:
		hits.append_array(_files_containing(root, "AUDIO_SWITCHES_VISIBLE"))
	assert_eq(hits, [] as Array[String], "AUDIO_SWITCHES_VISIBLE is retired (IR-283, IR-308)")


func _files_containing(dir_path: String, needle: String) -> Array[String]:
	var out: Array[String] = []
	var d: DirAccess = DirAccess.open(dir_path)
	if d == null:
		return out
	for f in d.get_files():
		if f.ends_with(".gd") and FileAccess.get_file_as_string(dir_path + "/" + f).contains(needle):
			out.append(dir_path + "/" + f)
	for sub in d.get_directories():
		out.append_array(_files_containing(dir_path + "/" + sub, needle))
	return out


func test_IR308_1_walk_the_scenes_only_settings_holds_the_three_switches() -> void:
	# the landing page
	var home_scene: Control = await open_home({"next_level": 12})
	for n in SWITCH_NODES:
		assert_false(has_node_named(home_scene.get("home_view"), n), "the landing page has no %s" % n)
	# a level: the HUD, the pause menu and every pop-up page
	var o: Dictionary = await R9.open_scene(self, 14)
	var scene: Control = o.scene
	var popups: GreyboxPopups = scene.get("popups") as GreyboxPopups
	for page in ["win", "offer", "retry", "refill", "pre", "pause"]:
		popups.show_page(page)
		await get_tree().process_frame
		for n in scene.find_children("*", "", true, false):
			if _inside_settings(n):
				continue
			assert_false(SWITCH_NODES.has(String(n.name)), "page %s: %s is outside Settings" % [page, n.name])
			assert_false(n is CheckButton or n is CheckBox, "page %s: no toggle switch (%s) outside Settings" % [page, n.name])
	R9.cleanup(o.path)


func _inside_settings(n: Node) -> bool:
	var p: Node = n
	while p != null:
		if String(p.name) == "SettingsView":
			return true
		p = p.get_parent()
	return false


# ---------------------------------------------------------------- the Settings screen

func _settings(values: Dictionary = {}) -> Array:
	var scene: Control = await open_home(values)
	if not scene_has(scene, "show_screen"):
		return [scene, null]
	scene.call("show_screen", "settings")
	await frames(2)
	return [scene, scene.find_child("SettingsView", true, false)]


func test_IR307_1_the_screen_lists_the_six_entries_and_the_version_footer() -> void:
	var r: Array = await _settings()
	var view: Node = r[1]
	if view == null:
		fail_test("no SettingsView node (API_CONTRACT_b.md C2)")
		return
	for n in SWITCH_NODES:
		var sw: Node = find(view, n)
		if sw != null:
			assert_true(sw is BaseButton and (sw as BaseButton).toggle_mode, "%s is a toggle" % n)
			assert_true((sw as BaseButton).button_pressed, "%s is on for a new player" % n)
	for n in ["ReplayOpeningButton", "CreditsButton", "AiUseButton", "StartOverButton"]:
		find(view, n)
	var version: String = str(ProjectSettings.get_setting("application/config/version", ""))
	assert_ne(version, "", "project.godot sets application/config/version")
	var footer: Node = find(view, "VersionLabel")
	if footer != null:
		assert_true((footer as Label).text.contains(version), "the footer shows the version %s (got '%s')" % [version, (footer as Label).text])
	var texts: Array[String] = all_texts(view)
	assert_true(texts.has("Replay the opening story"), "entry text: Replay the opening story")
	assert_true(texts.has("Credits"))
	assert_true(texts.has("How the art and story were made (AI use)"))
	# withdrawn 30 Dec 2026: the "New game (erases progress)" text is replaced by IR-340..343 (Start over; see test_start_over_ir340_342.gd)


func test_IR307_2_toggling_a_switch_changes_its_own_setting_and_its_bus() -> void:
	var r: Array = await _settings()
	var scene: Control = r[0]
	var view: Node = r[1]
	if view == null:
		return
	var music: BaseButton = find(view, "MusicSwitch") as BaseButton
	if music == null:
		return
	music.button_pressed = false
	await frames(1)
	var save: SaveService = scene.get("save") as SaveService
	assert_false(bool(save.setting("music")), "Music is saved off")
	assert_true(bool(save.setting("sfx")) and bool(save.setting("vibration")), "the others stay on")
	assert_true(_muted("Music"))
	assert_false(_muted("SFX"))
	var reopened: SaveService = SaveService.new(str(scene.get("save_path")), func() -> int: return 1700000000)
	assert_false(bool(reopened.setting("music")), "still off after closing and reopening")


func test_IR307_3_replay_the_opening_story_changes_no_progress_and_returns_to_settings() -> void:
	var r: Array = await _settings({"seen_beats": [1, 7], "next_level": 9, "coins": 321, "lives": 4})
	var scene: Control = r[0]
	var view: Node = r[1]
	if view == null:
		return
	var save: SaveService = scene.get("save") as SaveService
	var before: Dictionary = {"beats": save.seen_story_beats(), "coins": save.coins(), "lives": save.lives(), "level": save.next_level()}
	press(find(view, "ReplayOpeningButton"))
	await frames(2)
	assert_not_null(scene.get("_story"), "the comic plays")
	if scene.get("_story") != null:
		assert_eq((scene.get("_story") as StoryPlayer).level(), 1, "it is the level 1 comic")
	var guard: int = 0
	while scene.get("_story") != null and guard < 40:
		scene.call("_on_story_tap")
		await get_tree().process_frame
		guard += 1
	assert_null(scene.get("_story"), "the comic ended")
	assert_eq(save.seen_story_beats(), before.beats, "no beat marked seen")
	assert_eq(save.coins(), before.coins)
	assert_eq(save.lives(), before.lives)
	assert_eq(save.next_level(), before.level)
	if scene_has(scene, "current_screen"):
		assert_eq(String(scene.call("current_screen")), "settings", "back in Settings")


func test_IR307_4_credits_and_the_ai_use_screens_open_and_have_a_way_back() -> void:
	var r: Array = await _settings()
	var scene: Control = r[0]
	var view: Node = r[1]
	if view == null:
		return
	for row in [["CreditsButton", "credits", "CreditsView"], ["AiUseButton", "ai_use", "AiUseView"]]:
		press(find(view, String(row[0])))
		await frames(2)
		assert_eq(String(scene.call("current_screen")), String(row[1]), "%s opens %s" % [row[0], row[1]])
		var sub: Node = scene.find_child(String(row[2]), true, false)
		assert_not_null(sub, "%s exists" % row[2])
		if sub != null:
			press(find(sub, "BackButton"))
			await frames(2)
			assert_eq(String(scene.call("current_screen")), "settings", "the way back from %s" % row[1])


func test_IR307_5_the_ai_use_text_comes_from_one_data_file() -> void:
	var path: String = "res://data/ui/ai_use.json"
	assert_true(FileAccess.file_exists(path), "data/ui/ai_use.json exists")
	var v: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	assert_true(v is Dictionary and String((v as Dictionary).get("text", "")).length() > 0, "it holds a non-empty text")
	var r: Array = await _settings()
	var scene: Control = r[0]
	var view: Node = r[1]
	if view == null or not v is Dictionary:
		return
	press(find(view, "AiUseButton"))
	await frames(2)
	var label: Node = find(scene.find_child("AiUseView", true, false), "AiUseText")
	if label != null:
		assert_eq((label as Label).text, String((v as Dictionary).get("text", "")), "the screen shows the file's text")


# ---- 29 Dec 2026: exact texts from handoffs/screen-texts-2026-12-29.md sections 4 and 5 ----

const AI_SHORT_LINE: String = "Made with AI tools: pictures with Google Gemini, code and text with Claude. Directed by the owner."
const CREDITS_TEXT: String = "Zodiac Forest\n\nStory, characters and art direction by the owner.\n\nPictures were generated with Google Gemini from the owner's designs,\nthen cut out and prepared with Claude.\nCode and written text were made with Claude by Anthropic,\ndirected by the owner.\n\nMade with Godot.\n\nThank you for playing."


func _file_text(path: String) -> String:
	var v: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return String((v as Dictionary).get("text", "")) if v is Dictionary else ""


func test_IR307_6_the_credits_file_holds_the_handoff_text_word_for_word() -> void:
	assert_eq(_file_text("res://data/ui/credits.json").strip_edges().replace("\r\n", "\n"), CREDITS_TEXT)


func test_IR307_7_the_ai_use_file_holds_the_short_line_word_for_word() -> void:
	assert_eq(_file_text("res://data/ui/ai_use.json").strip_edges(), AI_SHORT_LINE)


func test_IR307_8_the_screens_show_the_credits_text_and_the_short_line() -> void:
	var r: Array = await _settings()
	var scene: Control = r[0]
	var view: Node = r[1]
	if view == null:
		return
	# Settings itself carries the short AI-use line in a Label named AiUseShortLine (API_CONTRACT_b.md C2)
	var short: Node = find(view, "AiUseShortLine")
	assert_true(short is Label, "Settings has an AiUseShortLine label")
	if short is Label:
		assert_eq((short as Label).text, AI_SHORT_LINE)
	press(find(view, "CreditsButton"))
	await frames(2)
	var credits: Node = scene.find_child("CreditsView", true, false)
	var label: Node = find(credits, "CreditsText") if credits != null else null
	assert_true(label is Label, "CreditsText exists")
	if label is Label:
		assert_eq((label as Label).text.strip_edges(), CREDITS_TEXT)
