# GUT tests for IR-277 (level 10 wording, OQ-362 option A in use: PROVISIONAL): data/tutorial/prompts.json level "10" carries the owner's line, and no level 10 text
# says "tear" or "open the screen". Reads the JSON file only. Tests 3 and 4 of IR-277 are covered by the IR-123/IR-124 tests (once per level, 140 characters).
# Check: run res://tests/presentation/test_lantern_text_ir277.gd
extends GutTest

const PATH: String = "res://data/tutorial/prompts.json"
const LINE: String = "The creep has drained the colour from these lanterns. Clear it, then light each one with its own colour."


func _levels() -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	assert_true(parsed is Dictionary, "prompts.json parses")
	return (parsed as Dictionary).get("levels", {}) if parsed is Dictionary else {}


func _texts(entry: Variant) -> Array[String]:
	var out: Array[String] = []
	if entry is Dictionary:
		for k in entry:
			if entry[k] is Dictionary and (entry[k] as Dictionary).has("text"):
				out.append(String(entry[k].text))
	return out


func test_IR277_T1_level_10_start_text_is_the_owners_line_within_140_characters() -> void:
	var lv: Dictionary = _levels()
	assert_true(lv.has("10"), "level 10 has a prompt")
	var start: Dictionary = (lv.get("10", {}) as Dictionary).get("start", {})
	assert_eq(String(start.get("text", "")), LINE)
	assert_eq(String(start.get("speaker", "")), "Binturong", "speaker unchanged")
	assert_lte(String(start.get("text", "")).length(), 140, "IR-123 length check")


func test_IR277_T2_no_text_on_level_10_says_tear_or_open_the_screen() -> void:
	for text in _texts(_levels().get("10", {})):
		var low: String = text.to_lower()
		assert_false(low.contains("tear"), "no 'tear': " + text)
		assert_false(low.contains("open the screen"), "no 'open the screen': " + text)


func test_IR277_T2_no_other_level_says_them_either() -> void:
	var lv: Dictionary = _levels()
	for id in lv:
		for text in _texts(lv[id]):
			var low: String = text.to_lower()
			assert_false(low.contains("open the screen") or low.contains("tear"), "level %s: %s" % [id, text])
