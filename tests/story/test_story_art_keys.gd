# Checks StoryArt (handoff section 18): the four level 1 comic panels load at 1080 x 1920 and comic_key maps them.
# Check: run the GUT suite; this file is tests/story/test_story_art_keys.gd.
extends GutTest

const KEYS: Array[String] = ["STORY_COMIC_01_A", "STORY_COMIC_01_B", "STORY_COMIC_01_C", "STORY_COMIC_01_D"]
const FILES: Array[String] = ["a", "b", "c", "d"]


func test_comic_keys_load_1080x1920() -> void:
	for i in KEYS.size():
		var key: String = KEYS[i]
		assert_true(StoryArt.TEXTURES.has(key), "TEXTURES has %s" % key)
		assert_eq(StoryArt.TEXTURES.get(key, ""), "res://assets/story/comic_01_%s.jpg" % FILES[i])
		assert_true(StoryArt.has_art(key), "has_art(%s)" % key)
		var tex: Texture2D = StoryArt.texture(key)
		assert_not_null(tex, "%s loads" % key)
		if tex != null:
			assert_eq(tex.get_width(), 1080, "%s width" % key)
			assert_eq(tex.get_height(), 1920, "%s height" % key)


func test_comic_key_level_one_panels() -> void:
	for i in KEYS.size():
		assert_eq(StoryArt.comic_key(1, i), KEYS[i])


func test_comic_key_other_is_empty() -> void:
	assert_eq(StoryArt.comic_key(1, 4), "")
	assert_eq(StoryArt.comic_key(1, -1), "")
	assert_eq(StoryArt.comic_key(2, 0), "")
	assert_eq(StoryArt.comic_key(0, 0), "")


func test_unknown_key_has_no_art() -> void:
	assert_false(StoryArt.has_art("NOPE"))
