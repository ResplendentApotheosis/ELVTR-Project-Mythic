# Checks StoryLine (handoff section 18): splitting a story line into speaker and words, ribbon colours, ribbon and
# text placement. Pure logic. Check: run the GUT suite; this file is tests/story/test_story_line.gd.
extends GutTest


func _story_text(beat: String, index: int) -> String:
	var file := FileAccess.open("res://data/story/%s.json" % beat, FileAccess.READ)
	assert_not_null(file, "open %s" % beat)
	if file == null:
		return ""
	var data: Variant = JSON.parse_string(file.get_as_text())
	var panels: Array = []
	if data is Dictionary:
		panels = (data as Dictionary).get("panels", [])
	elif data is Array:
		panels = data
	assert_gt(panels.size(), index, "%s has panel %d" % [beat, index])
	if panels.size() <= index:
		return ""
	return str((panels[index] as Dictionary).get("text", ""))


func _check_parse(text: String, speaker: String, words: String) -> void:
	var r: Dictionary = StoryLine.parse(text)
	assert_eq(r.get("speaker", "?"), speaker, "speaker of: %s" % text)
	assert_eq(r.get("words", "?"), words, "words of: %s" % text)


func test_parse_simple_quote() -> void:
	_check_parse("Peafowl: \"Our forest is fading!\"", "Peafowl", "Our forest is fading!")


func test_parse_stage_direction() -> void:
	_check_parse("Red Panda, already running: \"The Jade Temple is upriver. We go now!\"", "Red Panda",
		"The Jade Temple is upriver. We go now!")


func test_parse_beat_001_panels() -> void:
	var expected: Array = [
		["Peafowl", "Our forest is fading!"],
		["Binturong", "Oh no, what do we do?"],
		["Kancil", "We need to get to the Zodiac guardians. They can stop this!"],
		["Red Panda", "The Jade Temple is upriver. We go now!"],
	]
	for i in 4:
		var r: Dictionary = StoryLine.parse(_story_text("beat_001", i))
		assert_eq(r.get("speaker", "?"), expected[i][0])
		assert_eq(r.get("words", "?"), expected[i][1])


func test_parse_colon_without_quotes_is_narration() -> void:
	var t: String = "Jade Temple. Proboscis Monkey: the Nian defeated all 12 guardians; their bodies are stone."
	_check_parse(t, "", t)
	# Owner decision 20 Dec 2026: beat 25 is a scene with a "speaker" field; panel_line uses it as it is.
	var r: Dictionary = StoryLine.panel_line({"speaker": "Red Panda", "text": "The Jade Temple... but it's so quiet."})
	assert_eq(r.get("speaker", "?"), "Red Panda")
	assert_eq(r.get("words", "?"), "The Jade Temple... but it's so quiet.")


func test_panel_line_speaker_field_wins_and_text_is_unchanged() -> void:
	var r: Dictionary = StoryLine.panel_line({"speaker": "Kancil", "text": "Binturong,"})
	assert_eq(r.get("speaker", "?"), "Kancil")
	assert_eq(r.get("words", "?"), "Binturong,")
	var q: Dictionary = StoryLine.panel_line({"speaker": "Kancil", "text": "Peafowl: \"hi\""})
	assert_eq(q.get("words", "?"), "Peafowl: \"hi\"", "text is not parsed when a speaker is given")


func test_panel_line_without_speaker_parses_the_text() -> void:
	var a: Dictionary = StoryLine.panel_line({"text": "Peafowl: \"Our forest is fading!\""})
	assert_eq(a.get("speaker", "?"), "Peafowl")
	assert_eq(a.get("words", "?"), "Our forest is fading!")
	var b: Dictionary = StoryLine.panel_line({"speaker": "", "text": "Plain narration."})
	assert_eq(b.get("speaker", "?"), "")
	assert_eq(b.get("words", "?"), "Plain narration.")


func test_parse_plain_narration() -> void:
	var t: String = _story_text("beat_030", 0)
	_check_parse(t, "", t)
	_check_parse("The first freed creature tells of a dark beast at the river.", "",
		"The first freed creature tells of a dark beast at the river.")


func test_ribbon_tint_green_speakers_are_white() -> void:
	assert_eq(StoryLine.ribbon_tint("Peafowl"), Color.WHITE)
	assert_eq(StoryLine.ribbon_tint("Monkey"), Color.WHITE)
	assert_eq(StoryLine.ribbon_tint("Proboscis Monkey"), Color.WHITE)


func test_ribbon_tint_other_heroes_differ() -> void:
	var b: Color = StoryLine.ribbon_tint("Binturong")
	var k: Color = StoryLine.ribbon_tint("Kancil")
	var r: Color = StoryLine.ribbon_tint("Red Panda")
	for c in [b, k, r]:
		assert_ne(c, Color.WHITE)
	assert_ne(b, k)
	assert_ne(b, r)
	assert_ne(k, r)


func test_ribbon_tint_unknown_is_white() -> void:
	assert_eq(StoryLine.ribbon_tint("Somebody"), Color.WHITE)
	assert_eq(StoryLine.ribbon_tint(""), Color.WHITE)


func test_ribbon_rect_left() -> void:
	var box := Rect2(40, 1400, 1000, 400)
	var r: Rect2 = StoryLine.ribbon_rect(box, false)
	var h: float = 380.0 * 183.0 / 528.0
	assert_almost_eq(r.size.x, 380.0, 0.01)
	assert_almost_eq(r.size.y, h, 0.01)
	assert_almost_eq(r.position.x, 70.0, 0.01)
	assert_almost_eq(r.position.y, 1400.0 - h / 2.0, 0.01)


func test_ribbon_rect_right() -> void:
	var box := Rect2(40, 1400, 1000, 400)
	var r: Rect2 = StoryLine.ribbon_rect(box, true)
	var h: float = 380.0 * 183.0 / 528.0
	assert_almost_eq(r.size.x, 380.0, 0.01)
	assert_almost_eq(r.size.y, h, 0.01)
	assert_almost_eq(r.position.x, 1040.0 - 30.0 - 380.0, 0.01)
	assert_almost_eq(r.position.y, 1400.0 - h / 2.0, 0.01)


func test_text_width_still_740() -> void:
	assert_eq(StoryLine.text_width(), 740.0)


func test_max_and_min_text_size() -> void:
	assert_eq(StoryLine.max_text_size(940.0), 43)
	assert_eq(StoryLine.min_text_size(940.0), 32)
	assert_eq(StoryLine.MAX_LINE_CHARS, 140)


func test_text_rect_is_centred_in_lower_part_of_box() -> void:
	var box := Rect2(70, 1000, 940, 500)
	var t: Rect2 = StoryLine.text_rect(box)
	assert_almost_eq(t.size.x, 740.0, 0.01)
	assert_almost_eq(t.position.x, 170.0, 0.01)
	assert_almost_eq(t.position.y, 1085.0, 0.01)
	assert_almost_eq(t.size.y, 365.0, 0.01)


func test_fit_text_size_short_line_fits_at_max() -> void:
	var box: Rect2 = UiLayout.scene_box_rect(Vector2(1080, 1920))
	assert_eq(StoryLine.fit_text_size("Hello? Is anybody here?", box), 43)


func test_fit_text_size_very_long_text_returns_zero() -> void:
	var box: Rect2 = UiLayout.scene_box_rect(Vector2(1080, 1920))
	var words: String = ""
	while words.length() < 600:
		words += "forest "
	assert_eq(StoryLine.fit_text_size(words, box), 0)


func test_fit_text_size_stays_in_range() -> void:
	var box: Rect2 = UiLayout.dialogue_box_rect(Vector2(1080, 1920))
	var words: String = ""
	for n in range(1, 40):
		words += "word%d " % n
		var s: int = StoryLine.fit_text_size(words, box)
		if s != 0:
			assert_lte(s, 43)
			assert_gte(s, 32)


func test_is_right_side() -> void:
	assert_false(StoryLine.is_right_side({"text": "x"}))
	assert_true(StoryLine.is_right_side({"text": "x", "side": "right"}))
	assert_false(StoryLine.is_right_side({"text": "x", "side": "left"}))
