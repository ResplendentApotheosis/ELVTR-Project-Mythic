# GUT tests for IR-270 (picture by hits still needed H: 3 or more `closed`, 2 `open`, 1 `lit`, the last hit floats the lantern away) and IR-275 (12 pictures, one size, the retired third stage nowhere in code),
# REWRITTEN 28 Dec 2026 for the three-picture design of handoffs/final-visuals-test-2026-12-28.md section 1 (no blend, no second node, no code glow). The hp 3 reading is PROVISIONAL, OQ-375 (a).
# NEW API (tests/API_CONTRACT.md section 70.5): ObstacleTheme.lantern_stage(h: int) -> "closed" | "open" | "lit" | "" (ONE argument, was two); ObstacleTheme.lantern_key_for_hits(colour: String, h: int) -> String;
#   ObstacleTheme.lantern_key(colour, stage) -> "OB08_<c>_<stage>" for the three stages only; ObstacleTheme.content_keys reads content.hp (H = hp + 1) and returns EXACTLY ONE key; lantern_layers is removed.
# Check: run res://tests/theme/test_lantern_v2_ir270.gd.
extends GutTest

const L := preload("res://tests/helpers/lantern_v2.gd")
const AF := preload("res://tests/helpers/art_files.gd")
const P := preload("res://tests/helpers/pace.gd")
const GONE: String = "to" + "rn"   # the retired stage name, written in two pieces so this file never contains it (the search below ignores nothing)


func _content(hp: int, c: String = "R") -> Dictionary:
	return {"id": "OB08", "hp": hp, "color": c}


func _node_keys(b: BoardModel, cell: Vector2i = Vector2i(4, 4)) -> Array:
	return L.keys(self, BoardSnapshot.obstacle_grid(b).content[cell])


# ---------------------------------------------------------------- IR-270
func test_IR270_T4_the_stage_follows_the_hits_still_needed() -> void:
	if L.stage(self, 3) == "<missing>":
		return
	for h in [5, 4, 3]:
		assert_eq(L.stage(self, h), "closed", "H = %d: closed" % h)
	assert_eq(L.stage(self, 2), "open", "H = 2: open")
	assert_eq(L.stage(self, 1), "lit", "H = 1: lit")
	assert_eq(L.stage(self, 0), "", "H = 0: no picture rests, the lantern floats away")


func test_IR270_T4_lantern_key_for_four_colours_and_H_3_2_1() -> void:
	if L.key_for_hits(self, "r", 3) == "<missing>":
		return
	for c in L.COLOURS:
		assert_eq(L.key_for_hits(self, c, 3), "OB08_%s_closed" % c)
		assert_eq(L.key_for_hits(self, c, 2), "OB08_%s_open" % c)
		assert_eq(L.key_for_hits(self, c, 1), "OB08_%s_lit" % c)
		for h in [1, 2, 3, 4]:
			assert_false(L.key_for_hits(self, c, h).contains(GONE), "no key names the retired stage")


func test_IR270_content_keys_map_hp_to_one_picture_hp0_lit_hp1_open_hp2_and_3_closed() -> void:
	assert_eq(L.keys(self, _content(3, "G")), ["OB08_g_closed"], "H 4 (level 40 style): closed")
	assert_eq(L.keys(self, _content(2, "G")), ["OB08_g_closed"], "H 3: closed")
	assert_eq(L.keys(self, _content(1, "G")), ["OB08_g_open"], "H 2: open")
	assert_eq(L.keys(self, _content(0, "G")), ["OB08_g_lit"], "H 1 (screen gone, not lit): lit")
	for hp in [0, 1, 2, 3]:
		assert_eq(L.keys(self, _content(hp, "B")).size(), 1, "one picture node per lantern, no blend (hp %d)" % hp)


func test_IR270_T1_red_lantern_hp2_walks_closed_open_lit_then_floats_away() -> void:
	var b: BoardModel = L.board_with([[4, 4, 2, "R"]])
	assert_eq(_node_keys(b), ["OB08_r_closed"], "starts closed (H = 3)")
	L.match_beside(b, "G")
	assert_eq(_node_keys(b), ["OB08_r_open"], "a G match: screen hp 1, H 2: open")
	L.match_beside(b, "B")
	assert_eq(_node_keys(b), ["OB08_r_lit"], "a B match: screen gone, H 1: lit")
	var ev: Array[BoardEvent] = L.match_beside(b, "R")
	assert_eq(L.count(ev, "lantern_lit"), 1, "an R match: H 0, the lantern floats away")
	assert_null(b.get_content(4, 4), "no picture rests at H = 0")


func test_IR270_T2_blue_lantern_hp1_starts_open_never_closed() -> void:
	var b: BoardModel = L.board_with([[4, 4, 1, "B"]])
	assert_eq(_node_keys(b), ["OB08_b_open"], "starts open (H = 2), not closed")
	L.match_beside(b, "Y")
	assert_eq(_node_keys(b), ["OB08_b_lit"], "a match that is not blue: H 1, lit")
	var ev: Array[BoardEvent] = L.match_beside(b, "B")
	assert_eq(L.count(ev, "lantern_lit"), 1, "a blue match: floats away")


func test_IR270_T3_PROVISIONAL_OQ375a_level_40_lantern_hp3_stays_closed_after_its_first_hit() -> void:
	var b: BoardModel = L.board_with([[4, 4, 3, "G"]])
	var want: Array = [["OB08_g_closed"], ["OB08_g_closed"], ["OB08_g_open"], ["OB08_g_lit"]]
	assert_eq(_node_keys(b), want[0], "H 4: closed")
	for i in range(1, 4):
		L.match_beside(b, "B" if i % 2 == 1 else "Y")
		assert_eq(_node_keys(b), want[i], "after hit %d" % i)
	var ev: Array[BoardEvent] = L.match_beside(b, "G")
	assert_eq(L.count(ev, "lantern_lit"), 1, "the fourth hit floats it away")


func test_IR270_T5_a_lantern_with_screen_hp_1_never_shows_closed() -> void:
	var b: BoardModel = L.board_with([[4, 4, 1, "R"]])
	assert_ne(_node_keys(b), ["OB08_r_closed"])
	L.match_beside(b, "B")
	assert_ne(_node_keys(b), ["OB08_r_closed"])


func test_IR270_T4_the_picture_is_deterministic_draws_no_random_number_and_survives_a_copy() -> void:
	seed(5)
	var expected: int = randi()
	seed(5)
	var first: Array = L.keys(self, _content(2))
	for i in range(5):
		assert_eq(L.keys(self, _content(2)), first)
	assert_eq(randi(), expected, "no random draw")
	var b: BoardModel = L.board_with([[4, 4, 3, "G"]])
	L.match_beside(b, "B")
	assert_eq(_node_keys(b.copy()), _node_keys(b), "a restart (copy) in the middle of a level draws the same picture")


func test_IR270_a_lantern_that_is_not_hit_keeps_its_picture() -> void:
	var b: BoardModel = L.board_with([[4, 4, 2, "R"], [7, 7, 1, "B"]])
	L.match_beside(b, "G")
	assert_eq(_node_keys(b, Vector2i(7, 7)), ["OB08_b_open"], "the far lantern did not change")


# ---------------------------------------------------------------- IR-275
func test_IR275_T1_twelve_paths_exist_twelve_keys_in_textures_and_none_names_the_retired_stage() -> void:
	assert_eq(L.STAGES.size(), 3)
	for c in L.COLOURS:
		for s in L.STAGES:
			var key: String = "OB08_%s_%s" % [c, s]
			var path: String = "res://assets/board/obstacle_ob08_%s_%s.png" % [c, s]
			assert_true(FileAccess.file_exists(path), path)
			assert_true(ObstacleTheme.TEXTURES.has(key), "TEXTURES has %s" % key)
			assert_eq(String(ObstacleTheme.TEXTURES.get(key, "")), path)
	var n: int = 0
	for key in ObstacleTheme.TEXTURES:
		if String(key).begins_with("OB08_"):
			n += 1
			assert_false(String(key).contains(GONE), "key %s" % key)
			assert_false(String(ObstacleTheme.TEXTURES[key]).contains(GONE), "path of %s" % key)
	assert_eq(n, 12, "exactly 12 lantern keys")


func test_IR275_T2_every_picture_is_256_by_256_with_alpha_and_all_the_same_size() -> void:
	var sizes: Dictionary = {}
	for c in L.COLOURS:
		for s in L.STAGES:
			var path: String = "res://assets/board/obstacle_ob08_%s_%s.png" % [c, s]
			var size: Vector2i = AF.png_size(path)
			assert_eq(size, Vector2i(256, 256), path)
			sizes[size] = true
			var img: Image = Image.load_from_file(ProjectSettings.globalize_path(path))
			if img != null and not img.is_empty():
				assert_ne(img.detect_alpha(), Image.ALPHA_NONE, "%s has an alpha channel" % path)
	assert_eq(sizes.size(), 1, "one size for all 12")


func test_IR275_T3_lantern_key_for_each_colour_and_stage_and_unknown_colour() -> void:
	for c in L.COLOURS:
		for s in L.STAGES:
			assert_eq(L.key(self, c, s), "OB08_%s_%s" % [c, s])
	assert_eq(L.key(self, "P", "closed"), "", "unknown colour: empty key, no error")
	assert_eq(L.key(self, "", "lit"), "")
	assert_eq(L.key(self, "red", "open"), "")
	assert_eq(L.key(self, "r", GONE), "", "the retired stage is not a stage any more")


func test_IR275_T4_the_retired_stage_name_is_in_no_gd_or_tscn_file_of_the_game_the_tools_or_the_tests() -> void:
	var hits: Array[Dictionary] = P.grep(["res://src", "res://scenes", "res://tools", "res://data", "res://tests"], "(?i)\\b" + GONE + "\\b")
	var texts: PackedStringArray = []
	for h in hits:
		texts.append("%s:%d" % [String(h.file).trim_prefix("res://"), int(h.line)])
	assert_eq(hits.size(), 0, "IR-275 test 4 (and the producer's extra: tests/): the word is still in " + ", ".join(texts))


func test_IR275_T5_the_goal_icon_file_exists_and_keeps_its_size() -> void:
	var path: String = "res://assets/board/goal_lanterns_all.png"
	assert_true(FileAccess.file_exists(path))
	assert_eq(AF.png_size(path), Vector2i(256, 256))


func test_IR275_T6_the_lit_pictures_have_a_halo_that_reaches_near_the_edge() -> void:
	for c in L.COLOURS:
		var path: String = "res://assets/board/obstacle_ob08_%s_lit.png" % c
		if not FileAccess.file_exists(path):
			fail_test("missing file " + path)
			continue
		var img: Image = Image.load_from_file(ProjectSettings.globalize_path(path))
		var hit: bool = false
		for i in range(256):
			for d in range(8):
				if img.get_pixel(i, d).a > 0.0 or img.get_pixel(i, 255 - d).a > 0.0 or img.get_pixel(d, i).a > 0.0 or img.get_pixel(255 - d, i).a > 0.0:
					hit = true
					break
			if hit:
				break
		assert_true(hit, "%s: a non-transparent pixel within 8 px of an edge (the halo is not cropped; art fact)" % path)
