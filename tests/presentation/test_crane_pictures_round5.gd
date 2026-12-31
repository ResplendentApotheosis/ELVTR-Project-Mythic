# GUT tests for the real Crane wing pictures (owner round 5; IR-136, IR-143, IR-151). Files in assets/board/: crane_fly_a (wings up), _b (level),
# _c (down), crane_fly_hit (wings flung wide, for the hop when a blast hits a Crane); all 256 x 256 transparent.
# NEW API (tests/API_CONTRACT.md section 42.18):
#   PieceArt.hit_texture() -> Texture2D                       crane_fly_hit.png
#   crane_react step gains "hit_texture": "crane_fly_hit"     shown during the hop and the flap
#   "crane_takeoff" fire step gains "fly_textures": ["crane_fly_a", "crane_fly_b", "crane_fly_c", "crane_fly_b"] and "flap_hz" is 8.0 for them
#   AnimationSteps.fly_frame(step, t) -> int                  0..3 = a, b, c, b: floor(t * flap_hz * 4) mod 4 (one a,b,c,b cycle takes 1 / flap_hz s)
#   PieceArt.fit_rect(tex: Texture2D, cell_size: float) -> Rect2   where the picture is drawn in cell-local px (top-left at 0,0):
#       size == cell_size x cell_size (the whole 256 picture fits the cell), centred, never larger
# Check: run with -gselect=test_crane_pictures_round5.
extends GutTest

const R3 := preload("res://tests/helpers/round3.gd")
const NA := preload("res://tests/helpers/new_api.gd")
const PA := "res://src/theme/piece_art.gd"
const KEYS: Array[String] = ["a", "b", "c", "hit"]


func _file(key: String) -> String:
	return "res://assets/board/crane_fly_%s.png" % key


func _data(t: Texture2D) -> PackedByteArray:
	return t.get_image().get_data()


func test_IR143_the_four_art_files_exist_and_are_256_square() -> void:
	for k in KEYS:
		assert_true(ResourceLoader.exists(_file(k)), "%s is imported" % _file(k))
		var t: Texture2D = load(_file(k)) as Texture2D
		assert_not_null(t)
		if t != null:
			assert_eq(t.get_size(), Vector2(256, 256), "%s is 256 x 256" % k)


func test_IR143_fly_texture_frames_are_a_b_c_b_from_the_files_and_repeat() -> void:
	var order: Array[String] = ["a", "b", "c", "b"]
	for i in range(12):
		var t: Variant = NA.call_static(self, PA, "fly_texture", [i])
		assert_true(t is Texture2D, "frame %d" % i)
		if t is Texture2D:
			var want: Texture2D = load(_file(order[i % 4])) as Texture2D
			assert_eq(_data(t as Texture2D), _data(want), "frame %d is crane_fly_%s.png" % [i, order[i % 4]])


func test_IR151_hit_texture_is_crane_fly_hit_png() -> void:
	var t: Variant = NA.call_static(self, PA, "hit_texture", [])
	assert_true(t is Texture2D, "PieceArt.hit_texture() returns a Texture2D")
	if t is Texture2D:
		assert_eq(_data(t as Texture2D), _data(load(_file("hit")) as Texture2D), "it is crane_fly_hit.png")
		for k in ["a", "b", "c"]:
			assert_ne(_data(t as Texture2D), _data(load(_file(k)) as Texture2D), "and not wing picture %s" % k)


func test_IR151_the_crane_reaction_names_the_hit_picture() -> void:
	var r: Dictionary = R3.play(R3.builder({"RF": [[4, 4]], "RC": [[3, 4]]}), R3.tap_move(Vector2i(4, 4)))
	var reacts: Array[int] = R3.idx(r.steps, "crane_react")
	assert_eq(reacts.size(), 1)
	for i in reacts:
		assert_eq(r.steps[i].get("hit_texture", ""), "crane_fly_hit", "shown during the hop and the flap")


func test_IR143_the_flap_loop_a_b_c_b_runs_at_8_cycles_a_second_over_the_0_5_s_arc() -> void:
	var r: Dictionary = R3.play(R3.builder({"RF": [[4, 4]], "RC": [[3, 4]]}), R3.tap_move(Vector2i(4, 4)))
	var offs: Array[int] = R3.idx(r.steps, "fire", "crane_takeoff")
	assert_eq(offs.size(), 1)
	if offs.is_empty() or not R3.need(self, "fly_frame"):
		return
	var step: Dictionary = r.steps[offs[0]]
	assert_eq(step.get("fly_textures", []), ["crane_fly_a", "crane_fly_b", "crane_fly_c", "crane_fly_b"])
	assert_almost_eq(float(step.get("flap_hz", 0.0)), 8.0, 0.0005, "8 cycles a second")
	assert_almost_eq(float(step.duration), 0.5 * AnimationSteps.PACE_FACTOR, 0.01, "the 0.5 s arc x PACE_FACTOR (IR-285)")
	var seen: Array[int] = []
	var t: float = 0.0
	while t < float(step.duration):
		var f: int = int(NA.call_static(self, R3.AS_PATH, "fly_frame", [step, t]))
		if seen.is_empty() or seen.back() != f:
			seen.append(f)
		t += 0.002
	assert_eq(seen.slice(0, 5), [0, 1, 2, 3, 0], "a, b, c, b, then round again")
	assert_eq(seen.size(), ceili(float(step.duration) * 8.0 * 4.0 - 1e-6), "the arc at 8 cycles a second: one picture change every 1/32 s, the one starting exactly at the end is not seen (16 frames at 0.5 s, 19 at 0.575 s) (PACE_FACTOR) (frames seen: %d)" % seen.size())


func test_IR136_the_four_pictures_have_identical_sizes_so_the_beak_does_not_jump() -> void:
	var sizes: Array = []
	for k in KEYS:
		sizes.append((load(_file(k)) as Texture2D).get_size())
	for s in sizes:
		assert_eq(s, sizes[0], "same size for a, b, c and hit")
	for i in range(4):
		var t: Variant = NA.call_static(self, PA, "fly_texture", [i])
		if t is Texture2D:
			assert_eq((t as Texture2D).get_size(), sizes[0], "fly_texture(%d) has that size" % i)
	var h: Variant = NA.call_static(self, PA, "hit_texture", [])
	if h is Texture2D:
		assert_eq((h as Texture2D).get_size(), sizes[0], "hit_texture too")


func test_IR136_the_crane_is_drawn_cell_sized_centred_never_larger() -> void:
	for cell in [48.0, 64.0, 80.0]:
		var textures: Array = []
		for i in range(4):
			textures.append(NA.call_static(self, PA, "fly_texture", [i]))
		textures.append(NA.call_static(self, PA, "hit_texture", []))
		for t in textures:
			if not (t is Texture2D):
				continue
			var rect: Variant = NA.call_static(self, PA, "fit_rect", [t, cell])
			assert_true(rect is Rect2, "fit_rect returns a Rect2")
			if rect is Rect2:
				assert_eq((rect as Rect2).size, Vector2(cell, cell), "the whole 256 picture fits the %d px cell" % int(cell))
				assert_eq((rect as Rect2).get_center(), Vector2(cell, cell) / 2.0, "centred")
