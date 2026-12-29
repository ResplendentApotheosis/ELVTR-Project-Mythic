# Checks CharacterArt (handoff sections 10-16): every guardian, hero, monkey, background, story and villain key exists,
# its image loads at the right size, and background_key maps levels to the five background pairs. No game rule.
# Check: run the GUT suite; this file is tests/greybox/test_character_art_keys.gd.
extends GutTest

const ANIMALS: Array[String] = ["rat", "ox", "tiger", "rabbit", "dragon", "snake", "horse", "goat", "monkey",
	"rooster", "dog", "pig"]
const GUARDIAN_STATES: Array[String] = ["statue", "cracked", "restored"]
const HEROES: Array[String] = ["kancil", "binturong", "red_panda", "peafowl"]
const POSES: Array[String] = ["idle", "ready", "cheer", "worried", "try_again", "surprised", "booster"]
const MONKEY_POSES: Array[String] = ["idle", "lecturing", "reveal", "pointing", "surprised", "approving"]
const RANGES: Array[String] = ["01_10", "11_20", "21_30", "31_40", "41_50"]
const BG_STATES: Array[String] = ["restored", "decayed"]


func _check(key: String, path: String, width: int, height: int) -> void:
	assert_true(CharacterArt.TEXTURES.has(key), "TEXTURES has %s" % key)
	assert_eq(CharacterArt.TEXTURES.get(key, ""), path, "path for %s" % key)
	assert_true(CharacterArt.has_art(key), "has_art(%s)" % key)
	var tex: Texture2D = CharacterArt.texture(key)
	assert_not_null(tex, "%s loads" % key)
	if tex != null and width > 0:
		assert_eq(tex.get_width(), width, "%s width" % key)
		assert_eq(tex.get_height(), height, "%s height" % key)
	elif tex != null:
		assert_gt(tex.get_width(), 0, "%s width" % key)


func test_guardian_keys_load_512() -> void:
	for animal in ANIMALS:
		for state in GUARDIAN_STATES:
			_check("GUARDIAN_%s_%s" % [animal, state], "res://assets/guardians/guardian_%s_%s.png" % [animal, state], 512, 512)


func test_hero_keys_load_512() -> void:
	for hero in HEROES:
		for pose in POSES:
			_check("HERO_%s_%s" % [hero, pose], "res://assets/heroes/%s_%s.png" % [hero, pose], 512, 512)


func test_mentor_monkey_keys_load_512() -> void:
	for pose in MONKEY_POSES:
		_check("MENTOR_MONKEY_%s" % pose, "res://assets/npcs/mentor_monkey_%s.png" % pose, 512, 512)


func test_background_keys_load_1080_by_1920() -> void:
	for r in RANGES:
		for state in BG_STATES:
			_check("BG_%s_%s" % [r, state], "res://assets/backgrounds/bg_%s_%s.jpg" % [r, state], 1080, 1920)


func test_story_and_villain_keys_load() -> void:
	_check("STORY_SLEEPING_PANGOLIN", "res://assets/story/sleeping_pangolin.png", 512, 512)
	_check("VILLAIN_CREEP_WRAITH", "res://assets/villains/creep_wraith.png", 512, 512)
	_check("VILLAIN_STONE_GOLEM", "res://assets/villains/stone_golem.png", 512, 512)


func test_pangolin_board_keys_load() -> void:
	_check("PANGOLIN_BALL", "res://assets/board/pangolin_ball.png", 0, 0)
	_check("PANGOLIN_freed", "res://assets/board/pangolin_freed.png", 0, 0)
	assert_false(CharacterArt.TEXTURES.has("PANGOLIN_FREED"), "the old spelling is gone")


func test_texture_is_null_for_a_missing_key() -> void:
	assert_null(CharacterArt.texture("NOPE"))
	assert_null(CharacterArt.texture(""))
	assert_false(CharacterArt.has_art("NOPE"))
	assert_false(CharacterArt.has_art(""))


func test_table_has_exactly_the_expected_number_of_keys() -> void:
	# 36 guardians + 28 heroes + 1 gourd pose + 6 monkey + 10 backgrounds + 5 single pictures
	assert_eq(CharacterArt.TEXTURES.size(), 96)   # +2 IR-304 story poses: HERO_kancil_ready1, HERO_peafowl_fan


# ---------------------------------------------------------------- background_key

func test_background_key_inside_each_range() -> void:
	assert_eq(CharacterArt.background_key(1, true), "BG_01_10_restored")
	assert_eq(CharacterArt.background_key(5, false), "BG_01_10_decayed")
	assert_eq(CharacterArt.background_key(15, true), "BG_11_20_restored")
	assert_eq(CharacterArt.background_key(25, false), "BG_21_30_decayed")
	assert_eq(CharacterArt.background_key(35, true), "BG_31_40_restored")
	assert_eq(CharacterArt.background_key(45, false), "BG_41_50_decayed")


func test_background_key_range_edges() -> void:
	assert_eq(CharacterArt.background_key(10, true), "BG_01_10_restored")
	assert_eq(CharacterArt.background_key(11, true), "BG_11_20_restored")
	assert_eq(CharacterArt.background_key(20, false), "BG_11_20_decayed")
	assert_eq(CharacterArt.background_key(21, false), "BG_21_30_decayed")
	assert_eq(CharacterArt.background_key(30, true), "BG_21_30_restored")
	assert_eq(CharacterArt.background_key(31, true), "BG_31_40_restored")
	assert_eq(CharacterArt.background_key(40, false), "BG_31_40_decayed")
	assert_eq(CharacterArt.background_key(41, false), "BG_41_50_decayed")
	assert_eq(CharacterArt.background_key(50, true), "BG_41_50_restored")


func test_background_key_empty_outside_1_to_50() -> void:
	assert_eq(CharacterArt.background_key(0, true), "")
	assert_eq(CharacterArt.background_key(51, false), "")
	assert_eq(CharacterArt.background_key(-3, true), "")


func test_every_background_key_returned_has_art() -> void:
	for level in range(1, 51):
		for restored in [true, false]:
			assert_true(CharacterArt.has_art(CharacterArt.background_key(level, restored)), "level %d" % level)


func test_binturong_gourd_pose_loads_512() -> void:
	# Owner decision 20 Dec 2026: the water-gourd pose used by the level 4 scene.
	_check("HERO_binturong_gourd", "res://assets/heroes/binturong_gourd.png", 512, 512)
