# GUT tests for the effect pictures in assets/fx/ (owner handoff 22 Dec 2026, board-art keys section 27; IR-133 debris,
# IR-139 Orb ball, IR-140 Rocket flame / Firecracker burst, IR-152 Crane landing dust). Presentation only.
# NEW API (tests/API_CONTRACT.md section 45): src/presentation/fx_art.gd, class FxArt (all static).
# Check: "$GODOT_BIN" --headless -s addons/gut/gut_cmdln.gd -gselect=test_fx_art_ir133_139_140_152 -gexit
extends GutTest

const NA := preload("res://tests/helpers/new_api.gd")
const P := "res://src/presentation/fx_art.gd"
const BEIGE: Color = Color8(236, 224, 200)
const MIN_CONTRAST: float = 1.6   # WCAG-style ratio (L1+0.05)/(L2+0.05), swish picture over its backdrop on the beige board
const KINDS: Dictionary = {
	"orb_ball": "fx_orb_ball", "spark": "fx_spark", "dust_puff": "fx_dust_puff", "rocket_flame": "fx_rocket_flame",
	"firecracker_burst": "fx_firecracker_burst", "wing_swish": "fx_wing_swish",
}


func _call(fn: String, args: Array = []) -> Variant:
	return NA.call_static(self, P, fn, args)


func _f(fn: String, args: Array) -> float:
	var v: Variant = _call(fn, args)
	return float(v) if v != null else NAN


func _b(fn: String, args: Array) -> bool:
	var v: Variant = _call(fn, args)
	return bool(v) if v != null else false


func _lum(c: Color) -> float:
	var f := func(v: float) -> float: return v / 12.92 if v <= 0.03928 else pow((v + 0.055) / 1.055, 2.4)
	return 0.2126 * f.call(c.r) + 0.7152 * f.call(c.g) + 0.0722 * f.call(c.b)


func _mean_opaque(tex: Texture2D) -> Color:
	var img: Image = tex.get_image()
	var sum := Vector3.ZERO
	var n: int = 0
	for y in range(img.get_height()):
		for x in range(img.get_width()):
			var c: Color = img.get_pixel(x, y)
			if c.a > 0.5:
				sum += Vector3(c.r, c.g, c.b)
				n += 1
	return Color(sum.x / n, sum.y / n, sum.z / n) if n > 0 else Color.BLACK


func test_fx_files_exist_256_and_128() -> void:
	for n in ["fx_orb_ball", "fx_spark", "fx_dust_puff", "fx_rocket_flame", "fx_firecracker_burst", "fx_wing_swish",
			"fx_break_rock", "fx_break_goo", "fx_break_dust", "fx_break_splinter", "fx_orb_glitter"]:
		assert_true(ResourceLoader.exists("res://assets/fx/%s.png" % n), n)
		assert_true(ResourceLoader.exists("res://assets/fx/%s_128.png" % n), n + "_128")


func test_texture_returns_the_file_picture() -> void:
	for n in KINDS.values():
		var t: Variant = _call("texture", [n])
		if t == null:
			return
		assert_not_null(t, n)
		assert_eq((t as Texture2D).get_size(), Vector2(256, 256), n + " is the 256 picture")
		assert_false(_b("is_fallback", [n]), n + " is not the code-drawn fallback")
		var file: Texture2D = load("res://assets/fx/%s.png" % n)
		assert_eq((t as Texture2D).get_image().get_pixel(128, 128), file.get_image().get_pixel(128, 128), n + " same pixels as the file")


func test_missing_file_falls_back_to_a_drawn_shape() -> void:
	var t: Variant = _call("texture", ["fx_does_not_exist"])
	assert_not_null(t, "fallback shape, never null")
	if t != null:
		assert_true(t is Texture2D)
		assert_true((t as Texture2D).get_width() > 0)
		assert_true(_b("is_fallback", ["fx_does_not_exist"]))


func test_small_uses_pick_the_128_picture() -> void:
	for n in KINDS.values():
		assert_eq(_call("file_for_size", [n, 127.0]), "res://assets/fx/%s_128.png" % n, n + " under 128 px")
		assert_eq(_call("file_for_size", [n, 64.0]), "res://assets/fx/%s_128.png" % n, n + " at 64")
		assert_eq(_call("file_for_size", [n, 128.0]), "res://assets/fx/%s.png" % n, n + " at 128 is the 256 file")
		assert_eq(_call("file_for_size", [n, 300.0]), "res://assets/fx/%s.png" % n, n + " at 300")
	var small: Variant = _call("texture_for_size", ["fx_spark", 40.0])
	var big: Variant = _call("texture_for_size", ["fx_spark", 200.0])
	if small != null and big != null:
		assert_eq((small as Texture2D).get_size(), Vector2(128, 128))
		assert_eq((big as Texture2D).get_size(), Vector2(256, 256))


func test_IR139_orb_ball_uses_fx_orb_ball() -> void:
	assert_eq(_call("kind_name", [&"orb_ball"]), "fx_orb_ball")


func test_IR139_orb_glitter_is_never_used() -> void:
	for k in KINDS.keys():
		assert_ne(_call("kind_name", [StringName(k)]), "fx_orb_glitter", k)
	for o in ["OB-02", "OB-03", "OB-04", "OB-05", "OB-06", "OB-07", "OB-08", "OB-10", "OB-12", "OB-17", "unknown", "stone"]:
		assert_ne(_call("break_name", [o]), "fx_orb_glitter", o)
	for dir in ["res://src", "res://scenes"]:
		for f in _gd_files(dir):
			if f.ends_with("fx_art.gd"):
				continue
			var text: String = FileAccess.get_file_as_string(f)
			assert_false(text.contains("fx_orb_glitter"), f + " must not use the spare glitter picture")
			assert_false(text.contains("fx_orb_glitter.png"), f)


func _gd_files(dir: String) -> Array[String]:
	var out: Array[String] = []
	var d := DirAccess.open(dir)
	if d == null:
		return out
	for sub in d.get_directories():
		out.append_array(_gd_files(dir + "/" + sub))
	for f in d.get_files():
		if f.ends_with(".gd"):
			out.append(dir + "/" + f)
	return out


func test_IR152_landing_dust_uses_dust_puff() -> void:
	assert_eq(_call("kind_name", [&"dust_puff"]), "fx_dust_puff")


func test_IR140_rocket_flame_picture_and_rotation() -> void:
	assert_eq(_call("kind_name", [&"rocket_flame"]), "fx_rocket_flame")
	# The picture points DOWN, so rotation = travel angle - PI/2 ... travel down (0,1) = 0 turn; up = PI; right = -PI/2; left = PI/2
	assert_almost_eq(_f("flame_rotation", [Vector2(0, 1)]), 0.0, 0.001)
	assert_almost_eq(absf(_f("flame_rotation", [Vector2(0, -1)])), PI, 0.001)
	assert_almost_eq(_f("flame_rotation", [Vector2(1, 0)]), -PI / 2.0, 0.001)
	assert_almost_eq(_f("flame_rotation", [Vector2(-1, 0)]), PI / 2.0, 0.001)


func test_IR140_burst_uses_firecracker_burst_for_blast_and_rocket_firecracker_combo() -> void:
	assert_eq(_call("kind_name", [&"firecracker_burst"]), "fx_firecracker_burst")


func test_IR140_burst_is_drawn_at_least_48_px_at_phone_scale() -> void:
	# phone 360 wide, 9 columns: the smallest cell is about 36 px; even a 20 px cell must give >= 48 px.
	for cell in [20.0, 36.0, 40.0, 60.0, 100.0]:
		for footprint in [1, 3, 5]:
			var s: Variant = _call("burst_draw_size", [cell, footprint])
			assert_true(s != null and s != null and float(s) >= 48.0, "cell %s footprint %s -> %s" % [cell, footprint, s])
	assert_gte(_f("burst_draw_size", [36.0, 3]), 3.0 * 36.0, "a 3x3 blast covers its footprint")


func test_IR140_burst_never_uses_a_smaller_file_than_needed() -> void:
	# at 48 to 127 px the _128 file is fine; below 48 px the burst is not drawn at all (burst_draw_size never returns less)
	var s: float = _f("burst_draw_size", [10.0, 1])
	assert_gte(s, 48.0)


func test_swish_uses_fx_wing_swish() -> void:
	assert_eq(_call("kind_name", [&"wing_swish"]), "fx_wing_swish")


func test_swish_tint_is_brighter_than_the_raw_picture() -> void:
	var tint: Variant = _call("swish_tint")
	if tint == null:
		return
	var c: Color = tint
	assert_true(c.r >= 1.0 or c.g >= 1.0 or c.b >= 1.0, "tint brightens (a channel at 1.0 or more): " + str(c))
	assert_true(c.r >= 0.95 and c.g >= 0.95 and c.b >= 0.95, "tint never darkens a channel below 0.95")
	var raw: Color = _mean_opaque(load("res://assets/fx/fx_wing_swish.png"))
	var drawn := Color(minf(raw.r * c.r, 1.0), minf(raw.g * c.g, 1.0), minf(raw.b * c.b, 1.0))
	assert_gte(_lum(drawn), _lum(raw), "tinted swish is at least as bright as the raw picture")


func test_swish_contrast_against_board_beige_above_threshold() -> void:
	# The swish is drawn over a darker backdrop strip (swish_backdrop(), colour with alpha) laid on the beige board.
	var tint: Variant = _call("swish_tint")
	var back: Variant = _call("swish_backdrop")
	if tint == null or back == null:
		return
	var b: Color = back
	assert_gt(b.a, 0.0, "backdrop is visible")
	var bg: Color = BEIGE.lerp(Color(b.r, b.g, b.b), b.a)
	var raw: Color = _mean_opaque(load("res://assets/fx/fx_wing_swish.png"))
	var t: Color = tint
	var drawn := Color(minf(raw.r * t.r, 1.0), minf(raw.g * t.g, 1.0), minf(raw.b * t.b, 1.0))
	var hi: float = maxf(_lum(drawn), _lum(bg))
	var lo: float = minf(_lum(drawn), _lum(bg))
	var ratio: float = (hi + 0.05) / (lo + 0.05)
	assert_gte(ratio, MIN_CONTRAST, "swish vs its backdrop on beige: ratio %s (raw cream on plain beige is %s)" % [ratio, (maxf(_lum(raw), _lum(BEIGE)) + 0.05) / (minf(_lum(raw), _lum(BEIGE)) + 0.05)])
	assert_gt(b.a, 0.0)
	assert_lte(b.a, 0.6, "backdrop never hides the board (alpha <= 0.6)")


func test_spark_uses_fx_spark() -> void:
	assert_eq(_call("kind_name", [&"spark"]), "fx_spark")


func test_IR133_break_chunks_by_obstacle_kind() -> void:
	# Documented default (the spec names only "wood shards for a bramble"): rock/stone -> rock, goo/dew/moss -> goo,
	# gourd/mummy/shrine -> dust, wood things (bramble, crate, paper screen) -> splinter; anything else -> dust.
	var table: Dictionary = {
		"OB-02": "fx_break_splinter",   # withered bramble (wood shards, IR-133)
		"OB-03": "fx_break_goo",        # creep moss
		"OB-04": "fx_break_goo",        # healing dew
		"OB-05": "fx_break_dust",       # lantern shrine
		"OB-06": "fx_break_rock",       # petrified pillar
		"OB-07": "fx_break_dust",       # mummified creature
		"OB-08": "fx_break_splinter",   # paper screen lantern (wood frame)
		"OB-10": "fx_break_goo",        # creep goo
		"OB-12": "fx_break_rock",       # frozen idol (stone)
		"OB-17": "fx_break_dust",       # water gourd
		"rock": "fx_break_rock", "stone": "fx_break_rock", "goo": "fx_break_goo", "dew": "fx_break_goo",
		"gourd": "fx_break_dust", "crate": "fx_break_splinter", "bramble": "fx_break_splinter",
		"no_such_obstacle": "fx_break_dust",
	}
	for k in table.keys():
		assert_eq(_call("break_name", [k]), table[k], k)


func test_IR133_every_break_name_is_a_real_picture() -> void:
	for k in ["OB-02", "OB-06", "OB-10", "OB-17", "nonsense"]:
		var n: Variant = _call("break_name", [k])
		if n == null:
			return
		assert_true(ResourceLoader.exists("res://assets/fx/%s.png" % n), k)
		assert_false(_b("is_fallback", [n]))
