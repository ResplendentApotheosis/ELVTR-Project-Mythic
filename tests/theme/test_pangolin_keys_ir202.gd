# GUT tests for IR-202 (25 Dec 2026): the pangolin picture keys stay (OB07_3..OB07_1, PANGOLIN_BALL, PANGOLIN_freed); only the files are new (256x256). No API is new.
# Check: run res://tests/theme/test_pangolin_keys_ir202.gd.
extends GutTest

const AF := preload("res://tests/helpers/art_files.gd")


func test_IR202_T1_the_wrapped_keys_map_to_their_files_at_256() -> void:
	for n in [1, 2, 3]:
		AF.check_key(self, "OB07_%d" % n, "res://assets/board/obstacle_ob07_%d.png" % n)


func test_IR202_T1b_the_ball_and_freed_pictures_keep_their_keys_and_are_256() -> void:
	for pair in [["PANGOLIN_BALL", "res://assets/board/pangolin_ball.png"], ["PANGOLIN_freed", "res://assets/board/pangolin_freed.png"]]:
		var key: String = pair[0]
		var path: String = pair[1]
		assert_true(CharacterArt.TEXTURES.has(key), "%s is in the character art table" % key)
		assert_eq(String(CharacterArt.TEXTURES.get(key, "")), path, "file of %s" % key)
		assert_true(FileAccess.file_exists(path), "%s exists" % path)
		assert_eq(AF.png_size(path), Vector2i(256, 256), "%s is 256x256" % path)


func test_IR202_T2_wrapped_hp_draws_the_matching_key() -> void:
	for hp in [3, 2, 1]:
		assert_eq(ObstacleTheme.art_key("OB07", hp), "OB07_%d" % hp)
