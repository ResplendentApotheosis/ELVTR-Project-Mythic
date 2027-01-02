# GUT tests for IR-376 (31 Dec 2026) as CHANGED by IR-378 (31 Dec 2026): the landing page shows the four friends in one row: Red Panda, Kancil, Binturong, Peafowl (left to right), feet on one line,
# Binturong and Peafowl mirrored, each drawn at 1.05 x 0.78 = 0.819, a small cheek gap (2..12 px at 540 wide) between Kancil and Binturong, an overlap matrix and a draw-order priority list.
# Measured on the OPAQUE pixels (alpha of assets/heroes/<key>_idle.png), at 412x915 and 538x802. Node names asked of the engineer: tests/API_CONTRACT_f.md F4 and tests/API_CONTRACT_g.md.
# If the four cannot fit at 0.819 the tests below FAIL with the measured numbers (IR-378: the engineer then reports the largest factor that passes). The 1.5x two-level report is manual.
# Check: run this file with -gselect=test_landing_heroes_ir376.
extends "res://tests/screens/main_pages_base.gd"

const KEYS: Array[String] = ["red_panda", "kancil", "binturong", "peafowl"]   # left to right
const MIRRORED: Dictionary = {"red_panda": false, "kancil": false, "binturong": true, "peafowl": true}
const FACTOR: float = 0.78
const DRAWN: float = 0.819
const TAIL_ZONE: float = 0.30   # outer 30 percent of the rect width on the tail side (OQ-402 b)
const HEAD_BAND: float = 0.40   # top 40 percent of the opaque rect
const GAP_MIN_540: float = 2.0
const GAP_MAX_540: float = 12.0
const ALPHA: float = 0.5

var _images: Dictionary = {}


func _hero(home: Node, key: String) -> TextureRect:
	return home.find_child("LandingHero_" + key, true, false) as TextureRect


func _image(tex: Texture2D) -> Image:
	if not _images.has(tex):
		var img: Image = tex.get_image()
		if img.is_compressed():
			img.decompress()
		_images[tex] = img
	return _images[tex]


## The opaque part of the picture in GLOBAL px: the image's used rect, scaled by the drawn size over the 512 px canvas, centred, flipped when the node is flipped.
func _opaque(h: TextureRect) -> Rect2:
	var tex: Texture2D = h.texture
	var u: Rect2i = _image(tex).get_used_rect()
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


## Opaque pixel map of one hero on the integer global pixel grid: {"x0", "y0", "w", "h", "bits": PackedByteArray}.
func _mask(h: TextureRect) -> Dictionary:
	var r: Rect2 = _opaque(h)
	var img: Image = _image(h.texture)
	var canvas: float = float(h.texture.get_width())
	var side: float = minf(h.size.x, h.size.y)
	var s: float = side / canvas
	var origin: Vector2 = h.global_position + (h.size - Vector2(side, side)) / 2.0
	var x0: int = int(floor(r.position.x))
	var y0: int = int(floor(r.position.y))
	var w: int = int(ceil(r.end.x)) - x0 + 1
	var hh: int = int(ceil(r.end.y)) - y0 + 1
	var bits: PackedByteArray = PackedByteArray()
	bits.resize(w * hh)
	for j in range(hh):
		for i in range(w):
			var u: float = (float(x0 + i) + 0.5 - origin.x) / s
			var v: float = (float(y0 + j) + 0.5 - origin.y) / s
			if h.flip_h:
				u = canvas - u
			var px: int = int(floor(u))
			var py: int = int(floor(v))
			if px >= 0 and py >= 0 and px < img.get_width() and py < img.get_height() and img.get_pixel(px, py).a > ALPHA:
				bits[j * w + i] = 1
	return {"x0": x0, "y0": y0, "w": w, "h": hh, "bits": bits}


func _on(m: Dictionary, x: int, y: int) -> bool:
	var i: int = x - int(m.x0)
	var j: int = y - int(m.y0)
	if i < 0 or j < 0 or i >= int(m.w) or j >= int(m.h):
		return false
	return (m.bits as PackedByteArray)[j * int(m.w) + i] == 1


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


func test_IR376_1_four_heroes_in_the_written_order_with_mirror_flags_and_one_parent() -> void:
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
		var parent: Node = (heroes["kancil"] as Node).get_parent()
		for key in KEYS:
			assert_eq((heroes[key] as Node).get_parent(), parent, "%s: the four heroes share one parent (their child index is the draw order)" % size_name)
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
			assert_true(view.encloses(r), "%s: %s %s is inside the viewport %s (IR-378 h; at factor 0.78 the four may not fit: then report the largest factor)" % [size_name, key, r, view])
		for i in range(1, 4):
			assert_almost_eq(feet[i] * k, feet[0] * k, TOL, "%s: %s stands on the same ground line as %s" % [size_name, KEYS[i], KEYS[0]])


## IR-378 (d) as AMENDED by IR-392 (1 Jan 2027): the cheek gap (signed, row by row inside the head bands) is no longer 2 to 12 px; Kancil stands 2F closer and may overlap the fan (negative gap).
## What stays here: the distance is never larger than the old 12 px at 540 wide. The "2F closer", the fan depth and "0 px over his face" are in test_landing_gap_ir392.gd.
func test_IR378_d_IR392_the_cheek_gap_between_kancil_and_binturong_is_at_most_12_px_per_540() -> void:
	for size_name in PRIMARY:
		var vp: Vector2 = vp_of(size_name)
		var home: Node = await _open(size_name)
		var heroes: Dictionary = _all_heroes(home, size_name)
		if heroes.is_empty():
			return
		var kr: Rect2 = _opaque(heroes["kancil"])
		var br: Rect2 = _opaque(heroes["binturong"])
		var km: Dictionary = _mask(heroes["kancil"])
		var bm: Dictionary = _mask(heroes["binturong"])
		var k_band_end: int = int(kr.position.y + HEAD_BAND * kr.size.y)
		var b_band_end: int = int(br.position.y + HEAD_BAND * br.size.y)
		var gap: float = INF
		for y in range(int(maxf(kr.position.y, br.position.y)), int(minf(k_band_end, b_band_end)) + 1):
			var kx: int = -100000
			for x in range(int(km.x0) + int(km.w) - 1, int(km.x0) - 1, -1):
				if _on(km, x, y):
					kx = x + 1   # right edge of his rightmost pixel
					break
			var bx: int = 100000
			for x in range(int(bm.x0), int(bm.x0) + int(bm.w)):
				if _on(bm, x, y):
					bx = x
					break
			if kx > -100000 and bx < 100000:
				gap = minf(gap, float(bx - kx))
		var per540: float = gap * 540.0 / vp.x
		print("IR378 %s: cheek gap %.1f px (%.1f at 540 wide)" % [size_name, gap, per540])
		assert_ne(gap, INF, "%s: the two head bands share at least one row with opaque pixels in both" % size_name)
		# IR-392: no lower bound any more (a negative gap is Kancil's body over Binturong's fan)
		assert_lte(per540, GAP_MAX_540 + 0.5, "%s: cheek gap %.1f px at 540 wide is at most %.1f" % [size_name, per540, GAP_MAX_540])


func test_IR376_4_IR378_c_every_hero_is_drawn_at_0_819() -> void:
	assert_almost_eq(float(HeroScale.SCREEN_FACTOR["landing"]), FACTOR, 0.0001, "landing factor 0.78 (IR-378)")
	assert_almost_eq(HeroScale.screen_scale("landing"), DRAWN, 0.0001, "landing drawn scale 1.05 x 0.78 = 0.819")
	for size_name in PRIMARY:
		var vp: Vector2 = vp_of(size_name)
		var home: Node = await _open(size_name)
		var heroes: Dictionary = _all_heroes(home, size_name)
		if heroes.is_empty():
			return
		var want: float = DRAWN * HeroScale.view_factor(vp)
		for key in KEYS:
			var h: TextureRect = heroes[key]
			var got: float = minf(h.size.x, h.size.y) * absf(h.get_global_transform().get_scale().x) / float(h.texture.get_width())
			assert_almost_eq(got, want, want * 0.002, "%s: %s drawn scale %.4f = 0.819 x view factor %.4f" % [size_name, key, got, want])


## IR-378 (e): draw order priorities. Kancil above Binturong, Peafowl above Binturong, Red Panda above Kancil.
func test_IR378_e_draw_order_follows_the_priority_list() -> void:
	var home: Node = await _open("412x915")
	var heroes: Dictionary = _all_heroes(home, "412x915")
	if heroes.is_empty():
		return
	var idx: Dictionary = {}
	for key in KEYS:
		idx[key] = (heroes[key] as Node).get_index()
	assert_gt(int(idx.kancil), int(idx.binturong), "Kancil is above Binturong")
	assert_gt(int(idx.peafowl), int(idx.binturong), "Peafowl is above Binturong")
	assert_gt(int(idx.red_panda), int(idx.kancil), "Red Panda is above Kancil")


## Overlap in opaque pixels of two heroes: {"count", "min_x", "max_x"} over the global pixel grid.
func _overlap(a: Dictionary, b: Dictionary) -> Dictionary:
	var n: int = 0
	var lo: int = 1000000
	var hi: int = -1000000
	var xs: int = maxi(int(a.x0), int(b.x0))
	var xe: int = mini(int(a.x0) + int(a.w), int(b.x0) + int(b.w))
	var ys: int = maxi(int(a.y0), int(b.y0))
	var ye: int = mini(int(a.y0) + int(a.h), int(b.y0) + int(b.h))
	for y in range(ys, ye):
		for x in range(xs, xe):
			if _on(a, x, y) and _on(b, x, y):
				n += 1
				lo = mini(lo, x)
				hi = maxi(hi, x)
	return {"count": n, "min_x": lo, "max_x": hi}


## IR-378 (f): the overlap matrix, on opaque pixels. Zero pixels for every pair except the three allowed ones, and the allowed ones stay in their zone.
func test_IR378_f_overlap_matrix() -> void:
	for size_name in PRIMARY:
		var home: Node = await _open(size_name)
		var heroes: Dictionary = _all_heroes(home, size_name)
		if heroes.is_empty():
			return
		var masks: Dictionary = {}
		for key in KEYS:
			masks[key] = _mask(heroes[key])
		for pair in [["red_panda", "binturong"], ["red_panda", "peafowl"], ["kancil", "peafowl"]]:
			var o: Dictionary = _overlap(masks[pair[0]], masks[pair[1]])
			print("IR378 %s overlap %s/%s: %d px" % [size_name, pair[0], pair[1], o.count])
			assert_eq(int(o.count), 0, "%s: %s and %s overlap by 0 opaque px (got %d)" % [size_name, pair[0], pair[1], o.count])
		var kr: Rect2 = _opaque(heroes["kancil"])
		var br: Rect2 = _opaque(heroes["binturong"])
		var rk: Dictionary = _overlap(masks.red_panda, masks.kancil)
		print("IR378 %s overlap red_panda/kancil: %d px" % [size_name, rk.count])
		if int(rk.count) > 0:
			assert_lte(float(rk.max_x), kr.position.x + TAIL_ZONE * kr.size.x + 1.0, "%s: Red Panda covers only Kancil's tail zone (left 30 percent, x <= %.1f), got up to x %d" % [size_name, kr.position.x + TAIL_ZONE * kr.size.x, rk.max_x])
		var pb: Dictionary = _overlap(masks.peafowl, masks.binturong)
		print("IR378 %s overlap peafowl/binturong: %d px" % [size_name, pb.count])
		if int(pb.count) > 0:
			assert_gte(float(pb.min_x), br.end.x - TAIL_ZONE * br.size.x - 1.0, "%s: Peafowl covers only Binturong's tail zone (right 30 percent, x >= %.1f), got from x %d" % [size_name, br.end.x - TAIL_ZONE * br.size.x, pb.min_x])


## IR-378 (g) as AMENDED by IR-392: no pixel of another hero is drawn over Kancil outside his tail zone (his head band included). Binturong (drawn behind) never covers him;
## the reverse (Kancil over Binturong's fan) is now allowed, see test_landing_gap_ir392.gd.
func test_IR378_g_IR392_nothing_is_drawn_over_kancils_face_or_body_and_binturong_is_behind_him() -> void:
	for size_name in PRIMARY:
		var home: Node = await _open(size_name)
		var heroes: Dictionary = _all_heroes(home, size_name)
		if heroes.is_empty():
			return
		var kr: Rect2 = _opaque(heroes["kancil"])
		var km: Dictionary = _mask(heroes["kancil"])
		var tail_end: float = kr.position.x + TAIL_ZONE * kr.size.x
		var band_end: float = kr.position.y + HEAD_BAND * kr.size.y
		var kidx: int = (heroes["kancil"] as Node).get_index()
		var covered_face: int = 0
		var covered_body: int = 0
		for key in KEYS:
			if key == "kancil" or (heroes[key] as Node).get_index() < kidx:
				continue
			var m: Dictionary = _mask(heroes[key])
			for y in range(int(km.y0), int(km.y0) + int(km.h)):
				for x in range(int(km.x0), int(km.x0) + int(km.w)):
					if _on(km, x, y) and _on(m, x, y):
						if float(x) <= tail_end and key == "red_panda":
							continue   # IR-378 (f): Red Panda may cover the tail zone, but not the head band
						if float(y) < band_end:
							covered_face += 1
						else:
							covered_body += 1
		assert_eq(covered_face, 0, "%s: %d Kancil head band pixels are covered by a hero drawn in front of him" % [size_name, covered_face])
		assert_eq(covered_body, 0, "%s: %d Kancil opaque pixels (outside Red Panda's tail zone) are covered by heroes drawn in front of him" % [size_name, covered_body])
		# Red Panda in the tail zone must not reach the head band either
		var rm: Dictionary = _mask(heroes["red_panda"])
		var rk_head: int = 0
		for y in range(int(km.y0), int(band_end)):
			for x in range(int(km.x0), int(km.x0) + int(km.w)):
				if _on(km, x, y) and _on(rm, x, y) and (heroes["red_panda"] as Node).get_index() > kidx:
					rk_head += 1
		assert_eq(rk_head, 0, "%s: Red Panda covers %d px of Kancil's head band" % [size_name, rk_head])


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


# ---------------------------------------------------------------- IR-388 (1 Jan 2027, OWNER DECISION): the heroes STAND on the path (one ground line), never float
# NEW API (tests/API_CONTRACT_h.md H7): the landing view (GreyboxHomeView) answers landing_ground_line() -> float (global y px of the ground line the heroes' feet stand on) and landing_path_band() -> Rect2 (global px
# of the walkable band of the landing background). The 1.5x two-level report of IR-378 is REPLACED (IR-388 (3)); one row at 0.819 stays (test IR376_4 above).

func _ground(home: Node, size_name: String) -> Dictionary:
	if not home.has_method("landing_ground_line") or not home.has_method("landing_path_band"):
		fail_test("%s: missing API GreyboxHomeView.landing_ground_line() and landing_path_band() (tests/API_CONTRACT_h.md H7)" % size_name)
		return {}
	return {"line": float(home.call("landing_ground_line")), "band": home.call("landing_path_band") as Rect2}


const GROUND_RATIO: float = 0.57   # IR-388 (1): feet y = 0.57 x view height
const GROUND_TOL: float = 0.02     # +-2 percent of the view height


## Heroes whose lowest opaque pixel is outside 0.57 x height +-2 percent of the height (floating above or sunk below).
func _off_band(heroes: Dictionary, height: float) -> Array[String]:
	var out: Array[String] = []
	for key in KEYS:
		var feet: float = _opaque(heroes[key]).end.y
		if absf(feet - GROUND_RATIO * height) > GROUND_TOL * height:
			out.append("%s feet at %.1f, band %.1f +- %.1f" % [key, feet, GROUND_RATIO * height, GROUND_TOL * height])
	return out


## Heroes whose lowest opaque pixel is more than 2 px from the first hero's (one shared ground line).
func _not_same_line(heroes: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var ref: float = _opaque(heroes["red_panda"]).end.y
	for key in KEYS:
		var feet: float = _opaque(heroes[key]).end.y
		if absf(feet - ref) > 2.0:
			out.append("%s feet at %.1f, red_panda %.1f" % [key, feet, ref])
	return out


func test_IR388_1_every_heros_lowest_opaque_pixel_is_at_0_57_of_the_view_height_within_2_percent_and_the_four_share_one_line() -> void:
	for size_name in PRIMARY:
		var home: Node = await _open(size_name)
		var heroes: Dictionary = _all_heroes(home, size_name)
		if heroes.is_empty():
			return
		var h: float = vp_of(size_name).y
		assert_eq(_off_band(heroes, h), [] as Array[String], "%s: every hero's feet y = 0.57 x %.0f +-2 percent" % [size_name, h])
		assert_eq(_not_same_line(heroes), [] as Array[String], "%s: the four share one ground line within 2 px" % size_name)


func test_IR388_2_a_hero_moved_10_px_up_fails_the_same_line_check_and_5_percent_up_fails_the_band() -> void:
	var home: Node = await _open("412x915")
	var heroes: Dictionary = _all_heroes(home, "412x915")
	if heroes.is_empty():
		return
	var h: float = vp_of("412x915").y
	var k: TextureRect = heroes["kancil"]
	k.position.y -= 10.0
	assert_gt(_not_same_line(heroes).size(), 0, "moving Kancil up 10 px fails the 2 px same-line check")
	k.position.y -= 0.05 * h - 10.0
	assert_gt(_off_band(heroes, h).size(), 0, "a hero moved up 5 percent of the height fails the band")


func test_IR388_3_the_screenshots_with_the_ground_line_exist_for_both_sizes() -> void:
	for size_name in PRIMARY:
		var path: String = "res://screenshots/landing_ground_%s.png" % size_name
		assert_true(FileAccess.file_exists(path), "%s exists (IR-388 (5): a PNG with the ground line drawn, never committed)" % path)
