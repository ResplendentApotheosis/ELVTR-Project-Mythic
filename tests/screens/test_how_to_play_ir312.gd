# CHANGED 31 Dec 2026 (IR-375): the Boosters tab texts (pre-level line, during-level line, no footer, booster descriptions as the handoff writes them). Layout: test_how_to_play_ir375.gd.
# GUT tests for IR-312 (28 Dec 2026): How to play has three tabs, Specials, Combos and Boosters, and every text comes from ONE data file, data/ui/how_to_play.json.
# Texts are pinned word for word from handoffs/screen-texts-2026-12-29.md section 1 (29 Dec 2026). The Combos tab now has 8 rows: the handoff merges the GDD's
# Crane+Firecracker and Crane+Rocket rows into "Crane + Rocket or Firecracker". The earlier test required the GDD's 9. (Spec IR-312 still says "one per GDD row": see the report.)
# Logic: HowToPlayModel (src/game/how_to_play_model.gd); scene: HowToPlayView (tests/API_CONTRACT_b.md C5).
# Check: run this file with -gselect=test_how_to_play_ir312.
extends "res://tests/helpers/screen_base.gd"

const HM: String = "res://src/game/how_to_play_model.gd"
const FILE: String = "res://data/ui/how_to_play.json"
const COMBO_ROWS: int = 8

const SPECIALS_INTRO: String = "Match shapes to make special pieces. Swap a special, or tap it (a tap costs a move), to set it off. Specials have no colour."
const SPECIALS_FOOTER: String = "Cranes next to each other set each other off."
const COMBOS_INTRO: String = "Swap two specials together for a bigger effect."
const PRE_LEVEL: String = "Pick any mix. Each costs 150 coins and is placed on the board as a special piece."   # CHANGED 31 Dec 2026 (IR-375)
const DURING_LINE: String = "Tap the button, then tap the board. Each costs coins every time you use it, except three free uses on the level that unlocks it."   # IR-375; the old footer is gone

# name, make (how to make it), text (what it does)
const SPECIAL_ROWS: Array = [
	["Bamboo Rocket", "Match 4 in a line", "Clears its whole row or column"],
	["Firecracker", "Match 5 in an L or T shape", "A 3×3 blast"],
	["Paper Crane", "Match a 2×2 square", "Flies to a goal tile. A dotted path shows where it will land"],
	["Jade Orb", "Match 5 in a line", "Swap it with a colour to clear every piece of that colour"],
]
# swap, result
const COMBO_TEXTS: Array = [
	["Rocket + Rocket", "A row and a column cross"],
	["Rocket + Firecracker", "A 3-wide row and a 3-wide column"],
	["Firecracker + Firecracker", "One 5×5 blast"],
	["Crane + Rocket or Firecracker", "The Crane carries it to its goal and sets it off there"],
	["Crane + Crane", "Three Cranes fly"],
	["Jade Orb + any special", "The most common colour turns into that special, and they all go off"],
	["Crane + Jade Orb", "The most common colour turns into Cranes that fly to goals"],
	["Jade Orb + Jade Orb", "Clears the whole board"],
]
# name, hero, level, text
const BOOSTER_ROWS: Array = [
	["Hoof Tap", "Kancil", 11, "taps a piece to remove it"],
	["Tail Slam", "Binturong", 23, "smashes a 3x3 block"],
	["Peach Toss", "Red Panda", 29, "clears one full line in any direction"],
	["Feather Fan", "Peafowl", 36, "shuffles the board"],
]


func _txt(fn: String) -> String:
	var v: Variant = static_call(HM, fn, [])
	return v if v is String else ""


func _list(fn: String) -> Array:
	var v: Variant = static_call(HM, fn, [])
	return v if v is Array else []


func test_IR312_1_three_tabs_and_the_four_specials_word_for_word() -> void:
	assert_eq(_list("tabs"), ["Specials", "Combos", "Boosters"])
	assert_eq(_txt("specials_intro"), SPECIALS_INTRO)
	assert_eq(_txt("specials_footer"), SPECIALS_FOOTER)
	var specials: Array = _list("specials")
	assert_eq(specials.size(), 4)
	for i in range(mini(4, specials.size())):
		var d: Dictionary = specials[i]
		var w: Array = SPECIAL_ROWS[i]
		assert_eq(String(d.get("name", "")), w[0], "special %d name" % i)
		assert_eq(String(d.get("make", "")), w[1], "%s: how to make it" % w[0])
		assert_eq(String(d.get("text", "")), w[2], "%s: what it does" % w[0])
		assert_ne(String(d.get("picture", "")), "", "%s has a small picture of the shape" % w[0])


func test_IR312_2_the_boosters_tab_word_for_word_with_unlock_levels() -> void:
	assert_eq(_txt("boosters_pre_level"), PRE_LEVEL)
	assert_eq(_txt("boosters_during_line"), DURING_LINE)
	var boosters: Array = _list("boosters")
	assert_eq(boosters.size(), 4)
	for i in range(mini(4, boosters.size())):
		var d: Dictionary = boosters[i]
		var w: Array = BOOSTER_ROWS[i]
		assert_eq(String(d.get("name", "")), w[0])
		assert_eq(String(d.get("hero", "")), w[1], "%s belongs to %s" % [w[0], w[1]])
		assert_eq(int(d.get("level", 0)), w[2], "%s unlocks at level %d" % [w[0], w[2]])
		assert_eq(String(d.get("text", "")).to_lower().replace("×", "x"), w[3], "IR-375 wording; capital first letter and x or × are free")


func test_IR312_2b_the_pre_level_paragraph_agrees_with_the_economy_constants() -> void:
	assert_eq(MetaRules.PRE_BOOSTER_PRICE, 150, "the paragraph says 150 coins")
	assert_eq(MetaRules.PRE_BOOSTER_LEVEL, 16, "the paragraph says from level 16 (the heading line of the tab)")
	assert_true(_txt("boosters_pre_level").contains("%d coins" % MetaRules.PRE_BOOSTER_PRICE))


func test_IR312_3_the_combos_tab_has_eight_rows_word_for_word() -> void:
	assert_eq(_txt("combos_intro"), COMBOS_INTRO)
	var combos: Array = _list("combos")
	assert_eq(combos.size(), COMBO_ROWS, "8 rows (handoff 29 Dec 2026), not the GDD's 9")
	for i in range(mini(COMBO_ROWS, combos.size())):
		var d: Dictionary = combos[i]
		assert_eq(String(d.get("name", "")), COMBO_TEXTS[i][0])
		assert_eq(String(d.get("text", "")), COMBO_TEXTS[i][1])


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
	assert_gte(texts.size(), 16, "4 + 8 + 4 texts in the file")
	for k in ["specials_intro", "specials_footer", "combos_intro", "boosters_pre_level", "boosters_during_line"]:
		assert_ne(String((data as Dictionary).get(k, "")), "", "the file holds %s" % k)
		texts.append(String((data as Dictionary).get(k, "")))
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


func test_IR312_scene_the_three_tabs_exist_and_open_and_show_the_texts() -> void:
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
	for row in [["SpecialsIntro", SPECIALS_INTRO], ["SpecialsFooter", SPECIALS_FOOTER], ["CombosIntro", COMBOS_INTRO], ["BoostersPreLevel", PRE_LEVEL], ["BoostersDuringLine", DURING_LINE]]:
		var l: Node = find(view, String(row[0]))
		assert_true(l is Label, "%s label exists" % row[0])
		if l is Label:
			assert_eq((l as Label).text, String(row[1]), "%s shows the handoff text" % row[0])
	press(find(view, "BackButton"))
	await frames(2)
	assert_eq(String(scene.call("current_screen")), "home")
