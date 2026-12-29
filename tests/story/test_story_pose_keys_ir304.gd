# GUT tests for IR-304 (28 Dec 2026): the pose keys HERO_kancil_ready1 and HERO_peafowl_fan are registered and load at 512 x 512 with transparency.
# Reads CharacterArt (src/theme/character_art.gd). The table row of the facing table (case 2) is in tests/story/test_story_facing_ir305.gd.
# Check: run this file with -gselect=test_story_pose_keys_ir304.
extends GutTest

const KEYS: Dictionary = {"HERO_kancil_ready1": "res://assets/heroes/kancil_ready1.png", "HERO_peafowl_fan": "res://assets/heroes/peafowl_fan.png"}


func test_IR304_1_both_keys_map_to_their_file_and_the_picture_is_512_with_alpha() -> void:
	for key in KEYS:
		assert_true(CharacterArt.TEXTURES.has(key), "%s is registered in CharacterArt.TEXTURES" % key)
		assert_eq(String(CharacterArt.TEXTURES.get(key, "")), String(KEYS[key]), "%s maps to %s" % [key, KEYS[key]])
		assert_true(FileAccess.file_exists(String(KEYS[key])), "%s exists" % KEYS[key])
		assert_true(CharacterArt.has_art(key), "%s loads through CharacterArt.texture" % key)
		var tex: Texture2D = CharacterArt.texture(key)
		if tex == null:
			continue
		assert_eq(tex.get_size(), Vector2(512, 512), "%s is 512 x 512" % key)
		var img: Image = tex.get_image()
		assert_true(img.detect_alpha() != Image.ALPHA_NONE, "%s has transparency" % key)


func test_IR304_3_no_story_file_uses_a_backup_picture() -> void:
	var d: DirAccess = DirAccess.open("res://data/story")
	assert_not_null(d)
	for f in d.get_files():
		if f.ends_with(".json"):
			var text: String = FileAccess.get_file_as_string("res://data/story/" + f)
			assert_false(text.contains("backup-idles"), "%s does not reference art/backup-idles-2026-12-28" % f)
	for path in CharacterArt.TEXTURES.values():
		assert_false(String(path).contains("backup-idles"), "no registered picture comes from the backup folder (%s)" % path)
