# GUT tests for IR-283 (owner playtest 27 Dec 2026): the pause menu hides the Sound and Music switches while the single const
# AUDIO_SWITCHES_VISIBLE (default false) is false; true brings both back unchanged. Resume and Quit stay and the layout has no gap.
# NEW API (tests/API_CONTRACT.md section 54):
#   GreyboxPopups.AUDIO_SWITCHES_VISIBLE: bool = false      the ONE const, read by the pause page only (GreyboxPopups.show_page("pause"))
#   GreyboxPopups.audio_switches_override: int = -1         test seam: -1 = use the const, 0 = hide, 1 = show (read each time show_page("pause") runs)
# Check: run res://tests/greybox/test_pause_audio_switches_ir283.gd.
extends GutTest

const R9 := preload("res://tests/helpers/round9.gd")
const POPUPS: String = "res://scenes/greybox/greybox_popups.gd"


func _popups() -> GreyboxPopups:
	var p: GreyboxPopups = GreyboxPopups.new()
	add_child_autofree(p)
	return p


func _has_seam(p: GreyboxPopups) -> bool:
	if not ("audio_switches_override" in p):
		fail_test("GreyboxPopups.audio_switches_override (int, default -1) is missing (API_CONTRACT.md section 54)")
		return false
	return true


func test_IR283_T0_the_single_const_exists_and_defaults_to_false() -> void:
	pending("IR-283 (28 Dec 2026, CHANGED by IR-308/IR-313): AUDIO_SWITCHES_VISIBLE and the pause Sound/Music buttons are retired; see tests/screens/test_settings_audio_ir307_308.gd and test_pause_ir313.gd")
	return
	var map: Dictionary = (load(POPUPS) as GDScript).get_script_constant_map()
	assert_true(map.has("AUDIO_SWITCHES_VISIBLE"), "GreyboxPopups.AUDIO_SWITCHES_VISIBLE exists")
	assert_eq(map.get("AUDIO_SWITCHES_VISIBLE", true), false, "default false")


func test_IR283_T1_with_the_const_false_the_pause_menu_has_no_switches_and_no_gap() -> void:
	pending("IR-283 (28 Dec 2026, CHANGED by IR-308/IR-313): AUDIO_SWITCHES_VISIBLE and the pause Sound/Music buttons are retired; see tests/screens/test_settings_audio_ir307_308.gd and test_pause_ir313.gd")
	return
	var p: GreyboxPopups = _popups()
	if not _has_seam(p):
		return
	p.show_page("pause")
	await get_tree().process_frame
	assert_false(p.sound_button.is_visible_in_tree(), "Sound switch not in the visible tree")
	assert_false(p.music_button.is_visible_in_tree(), "Music switch not in the visible tree")
	assert_true(p.resume_button.is_visible_in_tree(), "Resume stays")
	assert_true(p.quit_button.is_visible_in_tree(), "Quit stays")
	var page: Control = p.get("_pages")["pause"]
	var short: float = page.get_combined_minimum_size().y
	p.audio_switches_override = 1
	p.show_page("pause")
	await get_tree().process_frame
	var tall: float = page.get_combined_minimum_size().y
	assert_gte(tall - short, p.sound_button.get_combined_minimum_size().y + p.music_button.get_combined_minimum_size().y, "the layout closes the gap: the page is two switch rows shorter without them")


func test_IR283_T2_with_the_switch_true_both_show_with_their_text() -> void:
	pending("IR-283 (28 Dec 2026, CHANGED by IR-308/IR-313): AUDIO_SWITCHES_VISIBLE and the pause Sound/Music buttons are retired; see tests/screens/test_settings_audio_ir307_308.gd and test_pause_ir313.gd")
	return
	var p: GreyboxPopups = _popups()
	if not _has_seam(p):
		return
	p.audio_switches_override = 1
	p.show_page("pause")
	await get_tree().process_frame
	assert_true(p.sound_button.is_visible_in_tree(), "Sound shows")
	assert_true(p.music_button.is_visible_in_tree(), "Music shows")
	assert_eq(p.sound_button.text, "Sound: on")
	assert_eq(p.music_button.text, "Music: on")
	p.audio_switches_override = 0
	p.show_page("pause")
	assert_false(p.sound_button.is_visible_in_tree(), "override 0 hides them again")


func test_IR283_T3_in_the_real_scene_pause_hides_the_switches() -> void:
	pending("IR-283 (28 Dec 2026, CHANGED by IR-308/IR-313): AUDIO_SWITCHES_VISIBLE and the pause Sound/Music buttons are retired; see tests/screens/test_settings_audio_ir307_308.gd and test_pause_ir313.gd")
	return
	var o: Dictionary = await R9.open_scene(self, 14)
	var scene: Control = o.scene
	scene.call("_on_pause")
	await get_tree().process_frame
	assert_eq(scene.call("_current_page"), "pause", "precondition: the pause page is up")
	var popups: GreyboxPopups = scene.get("popups")
	assert_false(popups.sound_button.is_visible_in_tree(), "no Sound switch in the pause menu")
	assert_false(popups.music_button.is_visible_in_tree(), "no Music switch in the pause menu")
	assert_true(popups.resume_button.is_visible_in_tree() and popups.quit_button.is_visible_in_tree(), "Resume and Quit stay")
	R9.cleanup(o.path)


func test_IR283_T4_only_one_flag_for_the_switches_in_src_and_scenes() -> void:
	pending("IR-283 (28 Dec 2026, CHANGED by IR-308/IR-313): AUDIO_SWITCHES_VISIBLE and the pause Sound/Music buttons are retired; see tests/screens/test_settings_audio_ir307_308.gd and test_pause_ir313.gd")
	return
	var decls: int = 0
	var other: Array[String] = []
	var rx: RegEx = RegEx.new()
	rx.compile("(?i)(const|var)\\s+\\w*(audio|sound|music)\\w*(visible|show|hide|hidden|switch)\\w*")
	for root in ["res://src", "res://scenes"]:
		for path in _scripts(root):
			var text: String = FileAccess.get_file_as_string(path)
			for line in text.split("\n"):
				if line.contains("AUDIO_SWITCHES_VISIBLE") and line.strip_edges().begins_with("const"):
					decls += 1
				elif rx.search(line) != null and not line.contains("AUDIO_SWITCHES_VISIBLE") and not line.contains("audio_switches_override"):
					other.append("%s: %s" % [path, line.strip_edges()])
	assert_eq(decls, 1, "exactly one `const AUDIO_SWITCHES_VISIBLE`")
	assert_eq(other, [] as Array[String], "no second flag for the switches")


func _scripts(dir_path: String) -> Array[String]:
	var out: Array[String] = []
	var d: DirAccess = DirAccess.open(dir_path)
	if d == null:
		return out
	for f in d.get_files():
		if f.ends_with(".gd"):
			out.append(dir_path + "/" + f)
	for sub in d.get_directories():
		out.append_array(_scripts(dir_path + "/" + sub))
	return out
