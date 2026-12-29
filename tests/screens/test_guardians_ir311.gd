# GUT tests for IR-311 (28 Dec 2026): the Guardians screen. The Rat card ("F of 8 soul fragments", "(8 - F) more to wake the Rat", eight pips with the first F filled)
# and the other 11 guardians as locked, non-tappable chips that show their names. At F = 8 the line reads "The Rat is awake" (OQ-374 (f) default A).
# Logic: GuardiansModel (src/game/guardians_model.gd): card(save), locked_names(). Scene: GuardiansView with CountLabel, MoreLabel, PipRow, ChipRow (tests/API_CONTRACT_b.md C4).
# Check: run this file with -gselect=test_guardians_ir311.
extends "res://tests/helpers/screen_base.gd"

const GM: String = "res://src/game/guardians_model.gd"


func _card(f: int) -> Dictionary:
	var s: SaveService = make_save({"fragments_rat": f})
	var v: Variant = static_call(GM, "card", [s])
	return v if v is Dictionary else {}


func _filled(card: Dictionary) -> int:
	var n: int = 0
	for p in card.get("pips", []):
		if bool(p):
			n += 1
	return n


func test_IR311_1_three_fragments() -> void:
	var c: Dictionary = _card(3)
	assert_eq(String(c.get("count_line", "")), "3 of 8 soul fragments")
	assert_eq(String(c.get("more_line", "")), "5 more to wake the Rat")
	assert_eq((c.get("pips", []) as Array).size(), 8, "eight pips")
	assert_eq(_filled(c), 3, "the first three are filled")
	var pips: Array = c.get("pips", [])
	if pips.size() == 8:
		assert_eq([pips[0], pips[1], pips[2], pips[3]], [true, true, true, false], "the first F pips, in order")


func test_IR311_2_no_fragments() -> void:
	var c: Dictionary = _card(0)
	assert_eq(String(c.get("count_line", "")), "0 of 8 soul fragments")
	assert_eq(String(c.get("more_line", "")), "8 more to wake the Rat")
	assert_eq(_filled(c), 0)


func test_IR311_4_eight_fragments_the_rat_is_awake() -> void:
	var c: Dictionary = _card(8)
	assert_eq(_filled(c), 8, "all eight pips are filled")
	assert_eq(String(c.get("count_line", "")), "8 of 8 soul fragments")
	assert_eq(String(c.get("more_line", "")), "The Rat is awake")


func test_IR311_3_eleven_locked_chips_with_names() -> void:
	var names: Variant = static_call(GM, "locked_names", [])
	if not names is Array:
		return
	assert_eq((names as Array).size(), 11, "the other 11 guardians")
	var seen: Dictionary = {}
	for n in names:
		assert_ne(String(n), "", "a non-empty name")
		assert_ne(String(n).to_lower(), "rat", "the Rat is the card, not a chip")
		seen[String(n)] = true
	assert_eq(seen.size(), 11, "11 different names")


func test_IR311_scene_the_screen_shows_the_card_the_pips_and_the_chips() -> void:
	var scene: Control = await open_home({"fragments_rat": 3})
	if not scene_has(scene, "show_screen"):
		return
	scene.call("show_screen", "guardians")
	await frames(2)
	var view: Node = scene.find_child("GuardiansView", true, false)
	assert_not_null(view, "GuardiansView exists")
	if view == null:
		return
	assert_eq(text_of(find(view, "CountLabel")), "3 of 8 soul fragments")
	assert_eq(text_of(find(view, "MoreLabel")), "5 more to wake the Rat")
	var pips: Node = find(view, "PipRow")
	if pips != null:
		assert_eq(pips.get_child_count(), 8)
		var filled: int = 0
		for p in pips.get_children():
			assert_true(p.has_meta("filled"), "every pip carries meta `filled`")
			if bool(p.get_meta("filled", false)):
				filled += 1
		assert_eq(filled, 3)
	var chips: Node = find(view, "ChipRow")
	if chips != null:
		assert_eq(chips.get_child_count(), 11)
		for c in chips.get_children():
			assert_false(c is BaseButton, "a chip is not tappable (%s)" % c.name)
			assert_gt(all_texts(c).size() + (1 if c is Label and (c as Label).text != "" else 0), 0, "a chip shows its name")
	press(find(view, "BackButton"))
	await frames(2)
	assert_eq(String(scene.call("current_screen")), "home")
