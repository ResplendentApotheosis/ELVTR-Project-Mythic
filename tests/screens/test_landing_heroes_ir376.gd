# GUT tests for IR-376 (31 Dec 2026): the landing page shows the four friends in one row: Red Panda, Kancil, Binturong, Peafowl (left to right), feet on one line,
# Binturong and Peafowl mirrored, drawn back to front Binturong, Red Panda, Peafowl, Kancil, a gap of about 30/540 of the screen width between Kancil and Binturong.
# Measured on the OPAQUE part of each picture (alpha of assets/heroes/<key>_idle.png), at 412x915 and 538x802. Node names asked of the engineer: tests/API_CONTRACT_f.md section F4.
# Check: run this file with -gselect=test_landing_heroes_ir376.
extends "res://tests/screens/main_pages_base.gd"

const KEYS: Array[String] = ["red_panda", "kancil", "binturong", "peafowl"]   # left to right
const DRAW_ORDER: Array[String] = ["binturong", "red_panda", "peafowl", "kancil"]   # back to front
const MIRRORED: Dictionary = {"red_panda": false, "kancil": false, "binturong": true, "peafowl": true}

var _used: Dictionary = {}


func _hero(home: Node, key: String) -> TextureRect:
	return home.find_child("LandingHero_" + key, true, false) as TextureRect


## The opaque part of the picture in GLOBAL px: the image's used rect, scaled by the drawn size over the 512 px canvas, centred, flipped when the node is flipped.
func _opaque(h: TextureRect) -> Rect2:
	var tex: Texture2D = h.texture
	if not _used.has(tex):
		_used[tex] = tex.get_image().get_used_rect()
	var u: Rect2i = _used[tex]
	var canvas: float = float(tex.get_width())
	var side: float = minf(h.size.x, h.size.y)
	var s: float = side / canvas
	var origin: Vector2 = h.global_position + (h.size - Vector2(side, side)) / 2.0
	var x0: float = float(u.position.x)
	var x1: float = float(u.end.x)
	if h.flip_h:
		var t: float = x0
		x0 = canvas - x1
		x1 = canvas - t
	return Rect2(origin + Vector2(x0, float(u.position.y)) * s, Vector2(x1 - x0, float(u.size.y)) * s)


func _open(size_name: String) -> Node:
	scene = await open_home({"next_level": 7}, vp_of(size_name))
	await frames(2)
	return scene.get("home_view") as Node


func _all_heroes(home: Node, size_name: String) -> Dictionary:
	var out: Dictionary = {}
	for key in KEYS:
		var h: TextureRect = _hero(home, key)
		if h == null:
			fail_test("%s: no TextureRect named LandingHero_%s on the landing page (API_CONTRACT_f.md F4)" % [size_name, key])
			return {}
		out[key] = h
	return out


func test_IR376_1_four_heroes_in_the_written_order_with_mirror_flags_and_draw_order() -> void:
	for size_name in PRIMARY:
		var home: Node = await _open(size_name)
		var heroes: Dictionary = _all_heroes(home, size_name)
		if heroes.is_empty():
			return
		var centres: Array = []
		for key in KEYS:
			var h: TextureRect = heroes[key]
			assert_true(h.texture != null and h.texture.resource_path.ends_with("assets/heroes/%s_idle.png" % key), "%s: %s uses its revised idle picture" % [size_name, key])
			assert_eq(h.flip_h, bool(MIRRORED[key]), "%s: %s flip_h is %s" % [size_name, key, MIRRORED[key]])
			centres.append(_opaque(h).get_center().x)
		for i in range(3):
			assert_lt(float(centres[i]), float(centres[i + 1]), "%s: %s is left of %s" % [size_name, KEYS[i], KEYS[i + 1]])
		var order: Array[String] = []
		var parent: Node = (heroes["kancil"] as Node).get_parent()
		for key in KEYS:
			assert_eq((heroes[key] as Node).get_parent(), parent, "%s: the four heroes share one parent (their child index is the draw order)" % size_name)
		for c in parent.get_children():
			for key in KEYS:
				if c == heroes[key]:
					order.append(key)
		assert_eq(order, DRAW_ORDER, "%s: back to front Binturong, Red Panda, Peafowl, Kancil" % size_name)
		assert_null(home.find_child("HeroPicture", true, false), "%s: the single large Kancil picture is gone" % size_name)


func test_IR376_2_feet_on_one_line_and_everything_inside_the_viewport() -> void:
	for size_name in PRIMARY:
		var k: float = to_phone(size_name)
		var home: Node = await _open(size_name)
		var heroes: Dictionary = _all_heroes(home, size_name)
		if heroes.is_empty():
			return
		var view: Rect2 = Rect2(Vector2.ZERO, vp_of(size_name)).grow(1.0)
		var feet: Array[float] = []
		for key in KEYS:
			var r: Rect2 = _opaque(heroes[key])
			feet.append(r.end.y)
			assert_true(view.encloses(r), "%s: %s %s is inside the viewport" % [size_name, key, r])
		for i in range(1, 4):
			assert_almost_eq(feet[i] * k, feet[0] * k, TOL, "%s: %s stands on the same ground line as %s" % [size_name, KEYS[i], KEYS[0]])


func test_IR376_3_the_gap_between_kancil_and_binturong_is_about_30_px_per_540() -> void:
	for size_name in PRIMARY:
		var vp: Vector2 = vp_of(size_name)
		var home: Node = await _open(size_name)
		var heroes: Dictionary = _all_heroes(home, size_name)
		if heroes.is_empty():
			return
		var kancil: Rect2 = _opaque(heroes["kancil"])
		var bin: Rect2 = _opaque(heroes["binturong"])
		var gap: float = bin.position.x - kancil.end.x
		var want: float = vp.x * 30.0 / 540.0
		assert_almost_eq(gap, want, vp.x * 0.02, "%s: gap %.1f virtual px, wanted %.1f +- 2 percent of the width (OQ-400 b); a negative gap means the faces overlap" % [size_name, gap, want])


func test_IR376_4_every_hero_is_drawn_at_the_one_hero_scale() -> void:
	for size_name in PRIMARY:
		var vp: Vector2 = vp_of(size_name)
		var home: Node = await _open(size_name)
		var heroes: Dictionary = _all_heroes(home, size_name)
		if heroes.is_empty():
			return
		var want: float = HeroScale.screen_scale("landing") * HeroScale.view_factor(vp)
		for key in KEYS:
			var h: TextureRect = heroes[key]
			var got: float = minf(h.size.x, h.size.y) * absf(h.get_global_transform().get_scale().x) / float(h.texture.get_width())
			assert_almost_eq(got, want, want * 0.002, "%s: %s drawn scale %.4f = HERO_PICTURE_SCALE x landing x view factor %.4f" % [size_name, key, got, want])


func test_IR376_5_kancil_is_in_front_and_nothing_covers_his_face() -> void:
	var home: Node = await _open("412x915")
	var heroes: Dictionary = _all_heroes(home, "412x915")
	if heroes.is_empty():
		return
	var parent: Node = (heroes["kancil"] as Node).get_parent()
	var last: Node = null
	for c in parent.get_children():
		if (c as Node) in heroes.values():
			last = c
	assert_eq(last, heroes["kancil"], "Kancil is drawn last of the four, so no other hero covers him")
	assert_lt((heroes["binturong"] as Node).get_index(), (heroes["peafowl"] as Node).get_index(), "Peafowl stands in front of Binturong's tail")
	assert_lt((heroes["red_panda"] as Node).get_index(), (heroes["peafowl"] as Node).get_index())


func test_IR376_6_the_welcome_ribbon_still_reads_Kancil() -> void:
	var home: Node = await _open("412x915")
	var found: bool = false
	for t in all_texts(home):
		if t.strip_edges() == "Kancil":
			found = true
	for n in home.find_children("*", "", true, false):
		if n is Label and (n as Label).text == "Kancil":
			found = true
	assert_true(found, "a label 'Kancil' (the welcome box ribbon) is on the landing page")


## IR-376 (CHANGED 31 Dec 2026, OQ-394 c): the landing factor is 0.6 (hero 0.63) and the four heroes fit: Red Panda and Binturong are not hidden by the heroes drawn in front of them.
func test_IR376_7_landing_factor_is_0_6_and_no_hero_is_hidden() -> void:
	assert_almost_eq(float(HeroScale.SCREEN_FACTOR["landing"]), 0.6, 0.0001, "landing factor 0.6 (PROVISIONAL)")
	assert_almost_eq(HeroScale.screen_scale("landing"), 0.63, 0.0001, "landing drawn scale 1.05 x 0.6 = 0.63")
	for size_name in PRIMARY:
		var home: Node = await _open(size_name)
		var heroes: Dictionary = _all_heroes(home, size_name)
		if heroes.is_empty():
			return
		for key in KEYS:
			var h: TextureRect = heroes[key]
			var got: float = minf(h.size.x, h.size.y) * absf(h.get_global_transform().get_scale().x) / float(h.texture.get_width())
			assert_almost_eq(got, 0.63 * HeroScale.view_factor(vp_of(size_name)), 0.63 * 0.003, "%s: %s drawn at 0.63 x view factor" % [size_name, key])
		for key in ["red_panda", "binturong"]:
			var mine: Rect2 = _opaque(heroes[key])
			var covered: float = 0.0
			for other in KEYS:
				if other != key and (heroes[other] as Node).get_index() > (heroes[key] as Node).get_index():
					var o: Rect2 = mine.intersection(_opaque(heroes[other]))
					covered += maxf(o.size.x, 0.0) * maxf(o.size.y, 0.0)
			assert_lt(covered, 0.5 * mine.size.x * mine.size.y, "%s: %s is not hidden (under half of its opaque rect is covered by heroes in front)" % [size_name, key])
