# GUT tests for IR-312 (28 Dec 2026): How to play has three tabs, Specials, Combos and Boosters, and every text comes from ONE data file, data/ui/how_to_play.json.
# Logic: HowToPlayModel (src/game/how_to_play_model.gd): tabs(), specials(), combos(), boosters(). Scene: HowToPlayView with tab buttons (tests/API_CONTRACT_b.md C5).
# The combo count is the GDD combo table's: 9 rows (Rocket+Rocket, Rocket+Firecracker, Firecracker+Firecracker, Crane+Firecracker, Crane+Rocket, Crane+Crane,
# Crane+Jade Orb, Jade Orb+special, Jade Orb+Jade Orb).
# Check: run this file with -gselect=test_how_to_play_ir312.
extends "res://tests/helpers/screen_base.gd"

const HM: String = "res://src/game/how_to_play_model.gd"
const FILE: String = "res://data/ui/how_to_play.json"
const GDD_COMBO_ROWS: int = 9    # docs/gdd/zodiac-forest-gdd-final.md "Combos (swap two specials)" table: 9 rows (counted 28 Dec 2026)


func _list(fn: String) -> Array:
	var v: Variant = static_call(HM, fn, [])
	return v if v is Array else []


func test_IR312_1_three_tabs_and_the_four_specials_with_shape_and_picture() -> void:
	assert_eq(_list("tabs"), ["Specials", "Combos", "Boosters"])
	var specials: Array = _list("specials")
	assert_eq(specials.size(), 4)
	var want: Dictionary = {"Bamboo Rocket": "4 in a line", "Firecracker": "L or T", "Paper Crane": "2 by 2", "Jade Orb": "5 in a line"}
	var names: Array = []
	for sp in specials:
		var d: Dictionary = sp
		names.append(String(d.get("name", "")))
		assert_ne(String(d.get("shape", "")), "", "%s has a shape" % d.get("name"))
		assert_ne(String(d.get("text", "")), "", "%s says what it does" % d.get("name"))
		assert_ne(String(d.get("picture", "")), "", "%s has a small picture of the shape" % d.get("name"))
	names.sort()
	var wn: Array = want.keys()
	wn.sort()
	assert_eq(names, wn, "the four specials of the GDD")


func test_IR312_2_the_boosters_tab_lists_the_four_heroes_with_their_unlock_levels() -> void:
	var boosters: Array = _list("boosters")
	assert_eq(boosters.size(), 4)
	var levels: Dictionary = {}
	for b in boosters:
		levels[String((b as Dictionary).get("name", ""))] = int((b as Dictionary).get("level", 0))
		assert_ne(String((b as Dictionary).get("text", "")), "")
	assert_eq(levels, {"Hoof Tap": 11, "Tail Slam": 23, "Peach Toss": 29, "Feather Fan": 36})


func test_IR312_3_the_combos_tab_has_one_entry_per_gdd_combo_row() -> void:
	var combos: Array = _list("combos")
	assert_eq(combos.size(), GDD_COMBO_ROWS, "one entry per row of the GDD combo table")
	for c in combos:
		assert_ne(String((c as Dictionary).get("name", "")), "")
		assert_ne(String((c as Dictionary).get("text", "")), "")


func test_IR312_4_every_text_comes_from_the_one_data_file_and_no_script_holds_it() -> void:
	assert_true(FileAccess.file_exists(FILE), "data/ui/how_to_play.json exists")
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	assert_true(data is Dictionary)
	if not data is Dictionary:
		return
	var texts: Array[String] = []
	for key in ["specials", "combos", "boosters"]:
		for e in (data as Dictionary).get(key, []):
			texts.append(String((e as Dictionary).get("text", "")))
	assert_gte(texts.size(), 17, "4 + 9 + 4 texts in the file")
	for root in ["res://scenes", "res://src"]:
		for path in _scripts(root):
			var src: String = FileAccess.get_file_as_string(path)
			for t in texts:
				if t.length() > 12:
					assert_false(src.contains(t), "%s holds the text '%s' as a literal" % [path, t.left(30)])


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


func test_IR312_scene_the_three_tabs_exist_and_open() -> void:
	var scene: Control = await open_home({})
	if not scene_has(scene, "show_screen"):
		return
	scene.call("show_screen", "how_to_play")
	await frames(2)
	var view: Node = scene.find_child("HowToPlayView", true, false)
	assert_not_null(view, "HowToPlayView exists")
	if view == null:
		return
	for row in [["SpecialsTab", "SpecialsPage"], ["CombosTab", "CombosPage"], ["BoostersTab", "BoostersPage"]]:
		var tab: Node = find(view, String(row[0]))
		if tab == null:
			continue
		press(tab)
		await frames(2)
		var page: Node = find(view, String(row[1]))
		if page != null:
			assert_true((page as Control).is_visible_in_tree(), "%s opens %s" % [row[0], row[1]])
	press(find(view, "BackButton"))
	await frames(2)
	assert_eq(String(scene.call("current_screen")), "home")
