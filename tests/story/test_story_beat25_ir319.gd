# GUT tests for IR-319 (NEW 29 Dec 2026, OWNER DECISION, owner round item 5): data/story/beat_025.json panel 13 (the Monkey's line about the scattered souls) has exactly the owner's
# new text (125 characters) and the beat keeps exactly 14 panels; no other panel's text changes. The old text (150 characters) did not fit, so this also makes
# tests/story/test_story_lines_fit.gd pass again. DATA ONLY. Check: run with -gselect=test_story_beat25_ir319.
extends GutTest

const NEW_TEXT: String = "Their souls lie scattered across the forest. Some are loose on the ground; others cling to nearby creatures, so look closely."
## The texts of the other 13 panels as they were on 28 Dec 2026 (index 0 = panel 1); panel 13 (index 12) is the one that changes.
const OTHER_TEXTS: Dictionary = {
	0: "The Jade Temple... but it's so quiet. The lanterns are dark, and the roof is falling in.",
	1: "Hello? Is anybody here?",
	2: "Oh my! Who are you? Come in.",
	3: "We come from the village below. I am Kancil, and these are my friends:",
	4: "Binturong,",
	5: "Red Panda,",
	6: "and Peafowl.",
	7: "The Creep has attacked our village, and our friends have all gone to sleep.",
	8: "I am the Proboscis Monkey, keeper of this temple. And the news is not good.",
	9: "The Nian has unleashed his forces and defeated all 12 guardians. Their bodies are now stone, and their souls are scattered.",
	10: "I survived only because the temple's red lanterns kept the Nian out. The guardians fell because he caught them away from the temple.",
	11: "But a soul can be gathered again, and a guardian whose soul is whole will wake.",
	13: "Then we will gather them, one by one, and bring our friends back.",
}


func _panels() -> Array:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/story/beat_025.json"))
	assert_true(data is Dictionary, "beat_025.json parses")
	return (data as Dictionary).get("panels", []) if data is Dictionary else []


func test_IR319_1_panel_13_has_exactly_the_new_text_of_125_characters() -> void:
	var panels: Array = _panels()
	assert_gte(panels.size(), 13)
	var text: String = String((panels[12] as Dictionary).get("text", ""))
	assert_eq(text, NEW_TEXT, "panel 13 text, character for character")
	assert_eq(text.length(), 125, "125 characters")
	assert_eq(String((panels[12] as Dictionary).get("speaker", "")), "Proboscis Monkey", "who speaks it is unchanged")


func test_IR319_2_the_beat_keeps_14_panels_and_the_other_texts_are_unchanged() -> void:
	var panels: Array = _panels()
	assert_eq(panels.size(), 14, "no panel added or removed")
	for i in OTHER_TEXTS:
		assert_eq(String((panels[i] as Dictionary).get("text", "")), String(OTHER_TEXTS[i]), "panel %d text is unchanged" % (int(i) + 1))


func test_IR319_3_the_new_line_fits_both_boxes_and_is_within_140_characters() -> void:
	var panels: Array = _panels()
	if panels.size() < 13:
		return
	var words: String = String(StoryLine.panel_line(panels[12] as Dictionary).get("words", ""))
	assert_lte(words.length(), StoryLine.MAX_LINE_CHARS, "at most 140 characters")
	var view: Vector2 = Vector2(1080, 1920)
	assert_gt(StoryLine.fit_text_size(words, UiLayout.scene_box_rect(view)), 0, "fits the scene box at the minimum size")
	assert_gt(StoryLine.fit_text_size(words, UiLayout.dialogue_box_rect(view)), 0, "fits the dialogue box at the minimum size")
