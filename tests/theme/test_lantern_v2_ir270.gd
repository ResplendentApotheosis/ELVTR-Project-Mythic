# GUT tests for IR-270 (picture by hits still needed: 3 closed, 2 torn, 1 open, 0 lit; hp-3 lanterns blend closed+torn at 0.5 each at H = 3)
# and IR-275 (16 pictures, one size). SUPERSEDE tests 1 to 3 of IR-204 (OQ-360 option A, default in use). OQ-363 defaults are PROVISIONAL (tests carry OQ363).
# NEW API (tests/API_CONTRACT.md section 61.1): ObstacleTheme.lantern_stage(start_hp, h) -> "closed"|"blend"|"torn"|"open"|"lit";
#   ObstacleTheme.lantern_key(colour: String, stage: String) -> String (NEW signature); ObstacleTheme.lantern_layers(colour, start_hp, h) -> Array[{"key","alpha"}];
#   ObstacleTheme.content_keys reads content.hp and content.hp_start (H = hp + 1). TEXTURES gets the 4 `lit` keys.
# Check: run res://tests/theme/test_lantern_v2_ir270.gd
extends GutTest

const L := preload("res://tests/helpers/lantern_v2.gd")
const AF := preload("res://tests/helpers/art_files.gd")


func _content(hp: int, start: int, c: String = "R") -> Dictionary:
	return {"id": "OB08", "hp": hp, "hp_start": start, "color": c}


# ---------------------------------------------------------------- IR-270
func test_IR270_T5_stage_table_for_every_starting_hp_and_h() -> void:
	# H = hits still needed. Start hp 1 = H 2, hp 2 = H 3, hp 3 = H 4.
	for start in [1, 2, 3]:
		for h in range(0, start + 2):
			var want: String
			match h:
				0: want = "lit"
				1: want = "open"
				2: want = "torn"
				3: want = "blend" if start == 3 else "closed"
				_: want = "closed"
			assert_eq(L.stage(self, start, h), want, "start hp %d, H %d" % [start, h])


func test_IR270_T1_red_lantern_hp2_walks_closed_torn_open_in_content_keys() -> void:
	assert_eq(L.keys(self, _content(2, 2)), ["OB08_r_closed"])
	assert_eq(L.keys(self, _content(1, 2)), ["OB08_r_torn"])
	assert_eq(L.keys(self, _content(0, 2)), ["OB08_r_open"], "screen gone, not lit")


func test_IR270_T2_hp1_lantern_starts_on_torn_not_closed() -> void:
	assert_eq(L.keys(self, _content(1, 1, "B")), ["OB08_b_torn"])
	assert_eq(L.keys(self, _content(0, 1, "B")), ["OB08_b_open"])


func test_IR270_T3_level_40_lantern_hp3_closed_blend_torn_open() -> void:
	assert_eq(L.keys(self, _content(3, 3, "G")), ["OB08_g_closed"], "H 4: closed")
	var blend: Array = L.keys(self, _content(2, 3, "G"))
	blend.sort()
	assert_eq(blend, ["OB08_g_closed", "OB08_g_torn"], "H 3 of a screen-hp-3 lantern: closed and torn drawn together (OQ363 b: two nodes)")
	assert_eq(L.keys(self, _content(1, 3, "G")), ["OB08_g_torn"], "H 2")
	assert_eq(L.keys(self, _content(0, 3, "G")), ["OB08_g_open"], "H 1")


func test_IR270_T3_PROVISIONAL_OQ363a_blend_is_held_at_alpha_half_each() -> void:
	var ls: Array = L.layers(self, "g", 3, 3)
	assert_eq(ls.size(), 2)
	var by_key: Dictionary = {}
	for e in ls:
		by_key[String(e.key)] = float(e.alpha)
	assert_almost_eq(float(by_key.get("OB08_g_closed", -1.0)), 0.5, 0.0001, "closed at 0.5")
	assert_almost_eq(float(by_key.get("OB08_g_torn", -1.0)), 0.5, 0.0001, "torn at 0.5")
	var one: Array = L.layers(self, "g", 3, 4)
	assert_eq(one.size(), 1)
	if one.size() == 1:
		assert_eq(String(one[0].key), "OB08_g_closed")
		assert_almost_eq(float(one[0].alpha), 1.0, 0.0001)
	var same: Array = L.layers(self, "r", 2, 3)
	assert_eq(same.size(), 1, "a hp-2 lantern at H 3 is plain closed, no blend (the stage depends on the starting hp)")


func test_IR270_T4_same_hits_different_pictures_by_starting_hp() -> void:
	var a: Array = L.keys(self, _content(1, 2))   # hp 2 lantern, hit once
	var b: Array = L.keys(self, _content(2, 3))   # hp 3 lantern, hit once
	assert_eq(a, ["OB08_r_torn"])
	b.sort()
	assert_eq(b, ["OB08_r_closed", "OB08_r_torn"])
	assert_ne(a, b)


func test_IR270_pictures_are_deterministic_and_draw_no_random_number() -> void:
	seed(5)
	var expected: int = randi()
	seed(5)
	var first: Array = L.keys(self, _content(2, 3))
	for i in range(5):
		assert_eq(L.keys(self, _content(2, 3)), first)
	assert_eq(randi(), expected, "no random draw")


# ---------------------------------------------------------------- IR-270 through the real model (T1 and T3 sequences, restart)
func test_IR270_T1_real_board_hp2_lantern_G_then_B_then_R_match() -> void:
	var b: BoardModel = L.board_with([[4, 4, 2, "R"]])
	assert_eq(L.keys(self, BoardSnapshot.obstacle_grid(b).content[Vector2i(4, 4)]), ["OB08_r_closed"])
	L.match_beside(b, "G")
	assert_eq(L.keys(self, BoardSnapshot.obstacle_grid(b).content[Vector2i(4, 4)]), ["OB08_r_torn"], "G match: screen hp 1, H 2")
	L.match_beside(b, "B")
	assert_eq(L.keys(self, BoardSnapshot.obstacle_grid(b).content[Vector2i(4, 4)]), ["OB08_r_open"], "B match: screen open, H 1")
	var ev: Array[BoardEvent] = L.match_beside(b, "R")
	assert_eq(L.count(ev, "lantern_lit"), 1, "R match: H 0, lit")
	assert_null(b.get_content(4, 4))


func test_IR270_T3_real_board_hp3_lantern_blend_then_torn_then_open() -> void:
	var b: BoardModel = L.board_with([[4, 4, 3, "G"]])
	var steps_expected: Array = [["OB08_g_closed", "OB08_g_torn"], ["OB08_g_torn"], ["OB08_g_open"]]
	for i in range(3):
		L.match_beside(b, "B" if i % 2 == 0 else "Y")
		var got: Array = L.keys(self, BoardSnapshot.obstacle_grid(b).content[Vector2i(4, 4)])
		got.sort()
		assert_eq(got, steps_expected[i], "after hit %d" % (i + 1))


func test_IR270_T5_a_copy_of_a_damaged_board_draws_the_same_picture() -> void:
	var b: BoardModel = L.board_with([[4, 4, 3, "G"]])
	L.match_beside(b, "B")
	var copy: BoardModel = b.copy()
	var a: Array = L.keys(self, BoardSnapshot.obstacle_grid(b).content[Vector2i(4, 4)])
	var c: Array = L.keys(self, BoardSnapshot.obstacle_grid(copy).content[Vector2i(4, 4)])
	a.sort()
	c.sort()
	assert_eq(c, a, "restart/copy keeps hp_start, so the blend stays a blend")
	assert_eq(a.size(), 2)


# ---------------------------------------------------------------- IR-275
func test_IR275_T1_sixteen_paths_exist_and_sixteen_keys_in_textures() -> void:
	for c in L.COLOURS:
		for s in L.STAGES:
			var key: String = "OB08_%s_%s" % [c, s]
			var path: String = "res://assets/board/obstacle_ob08_%s_%s.png" % [c, s]
			assert_true(FileAccess.file_exists(path), path)
			assert_true(ObstacleTheme.TEXTURES.has(key), "TEXTURES has %s" % key)
			assert_eq(String(ObstacleTheme.TEXTURES.get(key, "")), path)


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
	assert_eq(sizes.size(), 1, "one size for all 16")


func test_IR275_T3_lantern_key_for_every_colour_and_stage_and_unknown_colour() -> void:
	for c in L.COLOURS:
		for s in L.STAGES:
			assert_eq(L.key(self, c, s), "OB08_%s_%s" % [c, s])
	assert_eq(L.key(self, "P", "closed"), "", "unknown colour: empty key, no error")
	assert_eq(L.key(self, "", "lit"), "")
	assert_eq(L.key(self, "red", "open"), "")


func test_IR275_T4_lit_pictures_have_a_halo_that_reaches_near_the_edge() -> void:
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
		assert_true(hit, "%s: a non-transparent pixel within 8 px of an edge (the halo is not cropped; PROVISIONAL art fact)" % path)
