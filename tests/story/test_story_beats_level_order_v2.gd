# GUT tests for the story data of level order v2 (owner decision 26 Dec 2026): the goo scene is beat_007, the water-gourd scene is
# folded into beat_030, and level 4 no longer has a scene. The game decides which levels have scenes with MetaRules.STORY_BEAT_LEVELS
# (plus STORY_AFTER_PLAY / story_moment). Check: run res://tests/story.
extends GutTest

const FOLDER: String = "res://data/story/"


func _beat(level: int) -> Dictionary:
	var path: String = FOLDER + "beat_%03d.json" % level
	assert_true(FileAccess.file_exists(path), "beat file exists: " + path)
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	return d if d is Dictionary else {}


func _speakers(panels: Array) -> Array:
	var out: Array = []
	for p in panels:
		out.append(String((p as Dictionary).get("speaker", "")))
	return out


func _texts(panels: Array) -> Array:
	var out: Array = []
	for p in panels:
		out.append(String((p as Dictionary).get("text", "")))
	return out


func test_beat_007_is_a_scene_for_level_7_with_the_five_goo_panels() -> void:
	var b: Dictionary = _beat(7)
	assert_eq(int(b.get("level", 0)), 7)
	assert_eq(b.get("delivered_as", ""), _beat(30).get("delivered_as", "x"), "delivered_as matches the other beat files")
	var panels: Array = b.get("panels", [])
	assert_eq(panels.size(), 5)
	assert_eq(_speakers(panels), ["Peafowl", "Red Panda", "Binturong", "Kancil", "Peafowl"])
	assert_eq(_texts(panels), [
		"Look! Something purple is oozing across the ground.",
		"There, over the trees! A sulky little ghost. Wherever it floats, it drips goo.",
		"Why would it do that?",
		"That is the Nian's Creep Wraith. Its trail spoils the ground. But goo can't stand a good match on top of it!",
		"Then let's scrub it clean!"])


func test_beat_030_keeps_its_panels_and_has_the_four_gourd_panels_after_kancils_line() -> void:
	var texts: Array = _texts(_beat(30).get("panels", []))
	var speakers: Array = _speakers(_beat(30).get("panels", []))
	var kancil: int = texts.find("We will. The four of us will wake the guardians ourselves.")
	assert_gte(kancil, 0, "Kancil's panel is still there")
	if kancil < 0:
		return
	var monkey: String = "Proboscis Monkey"   # the speaker name already used by the other Monkey panels in beat_030
	assert_eq(texts.slice(kancil + 1, kancil + 5), [
		"Then take these. They are filled with water from the temple's spring.",
		"Water gourds! Will it really wash the goo away?",
		"Purifying Water heals what the creep has spoiled. Break one open with a special and see.",
		"We will use every drop well."])
	assert_eq(speakers.slice(kancil + 1, kancil + 5), [monkey, "Binturong", monkey, "Kancil"])


func test_beat_030_original_panels_stay_in_order() -> void:
	var texts: Array = _texts(_beat(30).get("panels", []))
	var original: Array = [
		"If the guardians are stone, who will save the forest now?",
		"We will. The four of us will wake the guardians ourselves.",
		"Then I shall guide you. Look, here is one of the Rat's soul fragments already. The Rat must have been nearby!",
		"Thank you, Master Monkey! We will use it well."]
	var at: int = -1
	for t in original:
		var i: int = texts.find(t)
		assert_gt(i, at, "original panel kept, in order: " + t)
		at = i
	assert_false(texts.has("Take more Purifying Water, Binturong. It heals what the Nian has hurt."), "the old Monkey line is removed (owner decision)")
	assert_eq(texts.size(), 8, "beat_030 has 8 panels")


func test_level_4_has_no_story_scene_and_level_7_has_one() -> void:
	pending("IR-234/IR-302 (28 Dec 2026): every scene now plays after the win of the level before it; replaced by tests/story/test_story_slot_ir302.gd and test_story_flow_order_ir234.gd")
	return
	assert_false(MetaRules.STORY_BEAT_LEVELS.has(4), "level 4 is not a beat level any more")
	assert_false(MetaRules.STORY_AFTER_PLAY.has(4))
	assert_true(MetaRules.STORY_BEAT_LEVELS.has(7), "level 7 is a beat level")
	assert_true(MetaRules.STORY_AFTER_PLAY.has(7), "plays right after Play, as the level 4 scene did (assumed; beat_007 is delivered like beat_004 was)")
	assert_true(MetaRules.STORY_BEAT_LEVELS.has(30))


func test_level_4_save_never_asks_for_a_scene() -> void:
	var path: String = "user://zf_beats_v2_%d.json" % Time.get_ticks_usec()
	var s: SaveService = SaveService.new(path, func() -> int: return 1700000000)
	assert_false(s.should_play_story_beat(4), "level 4: no scene due")
	assert_true(s.should_play_story_beat(7), "level 7: scene due on a new save")
	for f in [path, path + ".tmp", path + ".bak"]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
