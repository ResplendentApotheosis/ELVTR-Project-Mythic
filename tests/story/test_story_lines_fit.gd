# Build-time check: every story line is at most 140 characters and fits its dialogue box at the minimum text size.
# Check: run the GUT suite; this file is tests/story/test_story_lines_fit.gd.
extends GutTest


func test_every_story_line_fits_its_box() -> void:
	var dir := DirAccess.open("res://data/story")
	assert_not_null(dir, "open res://data/story")
	if dir == null:
		return
	var view := Vector2(1080, 1920)
	var boxes: Dictionary = {
		"scene box": UiLayout.scene_box_rect(view),
		"dialogue box": UiLayout.dialogue_box_rect(view),
	}
	for f: String in dir.get_files():
		if not (f.begins_with("beat_") and f.ends_with(".json")):
			continue
		var file := FileAccess.open("res://data/story/" + f, FileAccess.READ)
		var data: Variant = JSON.parse_string(file.get_as_text())
		var panels: Array = []
		if data is Dictionary:
			panels = (data as Dictionary).get("panels", [])
		elif data is Array:
			panels = data
		for i in panels.size():
			var words: String = str(StoryLine.panel_line(panels[i] as Dictionary).get("words", ""))
			assert_lte(words.length(), StoryLine.MAX_LINE_CHARS,
				"%s page %d is %d characters (max 140): split it into two pages" % [f, i + 1, words.length()])
			for label: String in boxes:
				assert_gt(StoryLine.fit_text_size(words, boxes[label] as Rect2), 0,
					"%s page %d (%d characters) does not fit the %s at the minimum size: split it into two pages" % [f, i + 1, words.length(), label])
