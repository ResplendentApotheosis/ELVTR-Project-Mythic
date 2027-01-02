# GUT tests for IR-392 (1 Jan 2027, AMENDED 2 Jan 2027, OQ-412 AI PROVISIONAL defaults): on the landing page Kancil and Binturong each move 0.5F toward each other (F = Binturong front-foot width, total F),
# Kancil may cover Binturong's fan (no limit), never his face; Red Panda and Peafowl keep their original positions; everything else of IR-378 is unchanged. Same measuring as test_landing_heroes_ir376.gd (opaque pixels of assets/heroes/<key>_idle.png).
# The helpers are copied from that file (a subclass would re-run all of its tests). NEW API asked of the engineer: GreyboxHomeView.binturong_foot_px() (tests/API_CONTRACT_h.md H11).
# Check: run this file with -gselect=test_landing_gap_ir392.
extends "res://tests/screens/main_pages_base.gd"

const KEYS: Array[String] = ["red_panda", "kancil", "binturong", "peafowl"]   # left to right
const DRAWN: float = 0.819
const TAIL_ZONE: float = 0.30
const HEAD_BAND: float = 0.40
const ALPHA: float = 0.5
const CHEEK_GAP_OLD: float = 0.012   # IR-378 build: D_old = 0.012 x view width (the number is written here on purpose: the engineer may change the view's constant)
const OLD_NON_FAN_COVERED: int = 0   # IR-392 (5): opaque Binturong pixels outside the fan and outside the head band that Kancil may cover: the IR-378 build covered none (gap > 0 in the head band; AI assumption, say so if the old build differs)
const FOOT_ROW_ABOVE: float = 3.0    # OQ-412 (d): F is read 3 phone px above the lowest opaque row
const FAN_GROW: int = 3              # the fan class is the blue pixels grown by 3 drawn (virtual) px, so the outline and ribs count as fan

## the three widths of IR-392: name -> [view size in virtual px, phone width in px]
const SIZES: Dictionary = {
	"412x915": [Vector2(1080, 1080.0 * 915.0 / 412.0), 412.0],
	"538x802": [Vector2(1920.0 * 538.0 / 802.0, 1920), 538.0],
	"540x960": [Vector2(1080, 1920), 540.0],
}

var _images: Dictionary = {}


func _vp(size_name: String) -> Vector2:
	return (SIZES[size_name] as Array)[0]


## Phone px per virtual px.
func _k(size_name: String) -> float:
	var a: Array = SIZES[size_name]
	return float(a[1]) / (a[0] as Vector2).x


func _hero(home: Node, key: String) -> TextureRect:
	return home.find_child("LandingHero_" + key, true, false) as TextureRect


func _image(tex: Texture2D) -> Image:
	if not _images.has(tex):
		var img: Image = tex.get_image()
		if img.is_compressed():
			img.decompress()
		_images[tex] = img
	return _images[tex]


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


## Pixel map of one hero on the integer global grid. `blue` true: only blue-dominant pixels (the fan), else all opaque pixels.
func _mask(h: TextureRect, blue: bool = false) -> Dictionary:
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
			if px >= 0 and py >= 0 and px < img.get_width() and py < img.get_height():
				var c: Color = img.get_pixel(px, py)
				if c.a > ALPHA and (not blue or (c.b > c.r + 0.25 and c.b > c.g + 0.10)):
					bits[j * w + i] = 1
	return {"x0": x0, "y0": y0, "w": w, "h": hh, "bits": bits}


## The fan class: the blue pixels grown by FAN_GROW px, cut to the hero's opaque pixels.
func _fan_mask(h: TextureRect, opaque: Dictionary) -> Dictionary:
	var blue: Dictionary = _mask(h, true)
	var w: int = int(blue.w)
	var hh: int = int(blue.h)
	var bits: PackedByteArray = PackedByteArray()
	bits.resize(w * hh)
	for j in range(hh):
		for i in range(w):
			if (blue.bits as PackedByteArray)[j * w + i] == 0:
				continue
			for dj in range(-FAN_GROW, FAN_GROW + 1):
				for di in range(-FAN_GROW, FAN_GROW + 1):
					var ii: int = i + di
					var jj: int = j + dj
					if ii >= 0 and jj >= 0 and ii < w and jj < hh:
						bits[jj * w + ii] = 1
	for n in range(bits.size()):
		if bits[n] == 1 and (opaque.bits as PackedByteArray)[n] == 0:
			bits[n] = 0
	return {"x0": blue.x0, "y0": blue.y0, "w": w, "h": hh, "bits": bits}


func _on(m: Dictionary, x: int, y: int) -> bool:
	var i: int = x - int(m.x0)
	var j: int = y - int(m.y0)
	if i < 0 or j < 0 or i >= int(m.w) or j >= int(m.h):
		return false
	return (m.bits as PackedByteArray)[j * int(m.w) + i] == 1


func _open(size_name: String) -> Node:
	scene = await open_home({"next_level": 7}, _vp(size_name))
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


## IR-392 (1) D: signed smallest horizontal distance Kancil's rightmost opaque pixel to Binturong's leftmost, per row inside both head bands, in VIRTUAL px (negative = overlap).
func _distance(heroes: Dictionary) -> float:
	var kr: Rect2 = _opaque(heroes["kancil"])
	var br: Rect2 = _opaque(heroes["binturong"])
	var km: Dictionary = _mask(heroes["kancil"])
	var bm: Dictionary = _mask(heroes["binturong"])
	var k_band_end: int = int(kr.position.y + HEAD_BAND * kr.size.y)
	var b_band_end: int = int(br.position.y + HEAD_BAND * br.size.y)
	var d: float = INF
	for y in range(int(maxf(kr.position.y, br.position.y)), int(minf(k_band_end, b_band_end)) + 1):
		var kx: int = -100000
		for x in range(int(km.x0) + int(km.w) - 1, int(km.x0) - 1, -1):
			if _on(km, x, y):
				kx = x + 1
				break
		var bx: int = 100000
		for x in range(int(bm.x0), int(bm.x0) + int(bm.w)):
			if _on(bm, x, y):
				bx = x
				break
		if kx > -100000 and bx < 100000:
			d = minf(d, float(bx - kx))
	return d


## IR-392 (2) F in PHONE px: width of the unbroken opaque run that holds Binturong's lowest opaque pixel, read on the row 3 phone px above the lowest opaque row.
func _foot(h: TextureRect, k: float) -> float:
	var m: Dictionary = _mask(h)
	var low: int = -1
	for j in range(int(m.h) - 1, -1, -1):
		for i in range(int(m.w)):
			if (m.bits as PackedByteArray)[j * int(m.w) + i] == 1:
				low = j
				break
		if low >= 0:
			break
	if low < 0:
		return -1.0
	var row: int = low - int(round(FOOT_ROW_ABOVE / k))
	var w: int = int(m.w)
	var bits: PackedByteArray = m.bits
	# the lowest pixel: the first one (from the left, in the drawn orientation) on the lowest row; its column picks the run
	var col: int = -1
	for i in range(w):
		if bits[low * w + i] == 1:
			col = i
			break
	# the run on the read row that holds (or, if the column is empty there, is nearest to) that column
	var best: float = -1.0
	var best_dist: int = 1000000
	var i: int = 0
	while i < w:
		if bits[row * w + i] == 1:
			var j: int = i
			while j < w and bits[row * w + j] == 1:
				j += 1
			var dist: int = 0 if (col >= i and col < j) else mini(absi(col - i), absi(col - (j - 1)))
			if dist < best_dist:
				best_dist = dist
				best = float(j - i)
			i = j
		else:
			i += 1
	return best * k


## The hero's opaque-rect centre x in GLOBAL virtual px in the ORIGINAL IR-378 layout (both IR-392 shifts at 0), asked of the engineer; NAN if the hook is missing.
func _original_centre(home: Node, key: String) -> float:
	if not home.has_method("landing_original_centre_x"):
		return NAN
	return float(home.call("landing_original_centre_x", key))


## Case 1 (amended 2 Jan 2027): D_new = D_old - F within 2 px; Kancil's centre moved 0.5F toward Binturong and Binturong's 0.5F toward Kancil from the original positions, each within 2 px;
## F from the picture equals the engineer's stated F within 2 px.
func test_IR392_1_kancil_and_binturong_each_move_half_a_foot_toward_each_other() -> void:
	for size_name in SIZES:
		var k: float = _k(size_name)
		var vp: Vector2 = _vp(size_name)
		var home: Node = await _open(size_name)
		var heroes: Dictionary = _all_heroes(home, size_name)
		if heroes.is_empty():
			return
		var f: float = _foot(heroes["binturong"], k)
		var d_old: float = CHEEK_GAP_OLD * vp.x * k
		var d_new: float = _distance(heroes) * k
		var want: float = d_old - f
		print("IR392 %s: F %.1f px, D_old %.1f, D_new %.1f, D_old - F = %.1f" % [size_name, f, d_old, d_new, want])
		assert_gt(f, 0.0, "%s: F measured from Binturong's picture (%.1f px)" % [size_name, f])
		assert_lte(absf(d_new - want), 2.0, "%s: D_new %.1f px is within 2 px of D_old %.1f - F (F %.1f) = %.1f" % [size_name, d_new, d_old, f, want])
		var k0: float = _original_centre(home, "kancil")
		var b0: float = _original_centre(home, "binturong")
		if is_nan(k0) or is_nan(b0):
			fail_test("%s: missing API GreyboxHomeView.landing_original_centre_x(key: String) -> float (tests/API_CONTRACT_h.md H11)" % size_name)
		else:
			var dk: float = (_opaque(heroes["kancil"]).get_center().x - k0) * k
			var db: float = (_opaque(heroes["binturong"]).get_center().x - b0) * k
			assert_lte(absf(dk - 0.5 * f), 2.0, "%s: Kancil's centre moved %.1f px toward Binturong, want 0.5F = %.1f" % [size_name, dk, 0.5 * f])
			assert_lte(absf(-db - 0.5 * f), 2.0, "%s: Binturong's centre moved %.1f px toward Kancil, want 0.5F = %.1f" % [size_name, -db, 0.5 * f])
		if not home.has_method("binturong_foot_px"):
			fail_test("%s: missing API GreyboxHomeView.binturong_foot_px() -> float (tests/API_CONTRACT_h.md H11)" % size_name)
		else:
			var stated: float = float(home.call("binturong_foot_px"))
			assert_lte(absf(f - stated), 2.0, "%s: F measured %.1f px equals the stated binturong_foot_px() %.1f within 2 px" % [size_name, f, stated])


## Case 2 (amended 2 Jan 2027): 0 px of Kancil over Binturong's face (hard); fan cover allowed, other fur printed only; Kancil himself stays uncovered outside Red Panda's tail zone.
func test_IR392_2_kancil_covers_only_binturongs_fan_never_his_face_and_nothing_covers_kancil() -> void:
	for size_name in SIZES:
		var k: float = _k(size_name)
		var home: Node = await _open(size_name)
		var heroes: Dictionary = _all_heroes(home, size_name)
		if heroes.is_empty():
			return
		var f: float = _foot(heroes["binturong"], k)
		var kr: Rect2 = _opaque(heroes["kancil"])
		var br: Rect2 = _opaque(heroes["binturong"])
		var km: Dictionary = _mask(heroes["kancil"])
		var bm: Dictionary = _mask(heroes["binturong"])
		var fm: Dictionary = _fan_mask(heroes["binturong"], bm)
		var b_band_end: float = br.position.y + HEAD_BAND * br.size.y
		assert_gt((heroes["kancil"] as Node).get_index(), (heroes["binturong"] as Node).get_index(), "%s: Kancil is drawn in front of Binturong (IR-378 e)" % size_name)
		var face: int = 0
		var other: int = 0
		var fan_rows: Dictionary = {}   # row -> covered fan pixels in that row
		for y in range(maxi(int(km.y0), int(bm.y0)), mini(int(km.y0) + int(km.h), int(bm.y0) + int(bm.h))):
			for x in range(maxi(int(km.x0), int(bm.x0)), mini(int(km.x0) + int(km.w), int(bm.x0) + int(bm.w))):
				if not (_on(km, x, y) and _on(bm, x, y)):
					continue
				if _on(fm, x, y):
					fan_rows[y] = int(fan_rows.get(y, 0)) + 1
				elif float(y) < b_band_end:
					face += 1
				else:
					other += 1
		var depth: float = 0.0
		for y in fan_rows:
			depth = maxf(depth, float(fan_rows[y]) * k)
		# IR-392 (amended 2 Jan 2027): the fan may be covered (not required, no limit); other fur is information only; the face is the one hard limit
		print("IR392 %s: Kancil over Binturong: face %d px, other fur %d px (IR-378 build: %d), fan depth %.1f px (F = %.1f), information only" % [size_name, face, other, OLD_NON_FAN_COVERED, depth, f])
		assert_eq(face, 0, "%s: Kancil covers %d px of Binturong's face (head band, not fan)" % [size_name, face])
		# Kancil's head band and body: nothing of another hero in front of him (Red Panda only inside his tail zone, and not in the head band)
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
						if float(x) <= tail_end and key == "red_panda" and float(y) >= band_end:
							continue
						if float(y) < band_end:
							covered_face += 1
						else:
							covered_body += 1
		assert_eq(covered_face, 0, "%s: %d Kancil head band px are covered by another hero" % [size_name, covered_face])
		assert_eq(covered_body, 0, "%s: %d Kancil body px outside Red Panda's tail zone are covered by another hero" % [size_name, covered_body])


## Case 3: the other IR-378 measures (a), (b), (c), (e), (f), (h) still pass at all widths ((h) at the two phone sizes). The Red Panda / Peafowl positions "equal the old build" cannot be measured without the old build: not tested here.
func test_IR392_3_the_other_IR378_measures_are_unchanged() -> void:
	for size_name in SIZES:
		var k: float = _k(size_name)
		var vp: Vector2 = _vp(size_name)
		var home: Node = await _open(size_name)
		var heroes: Dictionary = _all_heroes(home, size_name)
		if heroes.is_empty():
			return
		var mirrored: Dictionary = {"red_panda": false, "kancil": false, "binturong": true, "peafowl": true}
		var centres: Array = []
		var feet: Array[float] = []
		var want: float = DRAWN * HeroScale.view_factor(vp)
		for key in KEYS:
			var h: TextureRect = heroes[key]
			assert_eq(h.flip_h, bool(mirrored[key]), "%s: %s mirror flag" % [size_name, key])
			centres.append(_opaque(h).get_center().x)
			var y: float = _opaque(h).end.y
			feet.append(y)
			assert_lte(absf(y - 0.57 * vp.y), 0.02 * vp.y, "%s: %s feet at 0.57 of the view height +-2 percent (got %.1f, want %.1f)" % [size_name, key, y, 0.57 * vp.y])
			var got: float = minf(h.size.x, h.size.y) * absf(h.get_global_transform().get_scale().x) / float(h.texture.get_width())
			assert_almost_eq(got, want, want * 0.002, "%s: %s drawn scale is 0.819 x view factor" % [size_name, key])
		for i in range(1, 4):
			assert_almost_eq(feet[i] * k, feet[0] * k, 2.0, "%s: %s feet within 2 px of the first" % [size_name, KEYS[i]])
		for i in range(3):
			assert_lt(float(centres[i]), float(centres[i + 1]), "%s: %s centre is left of %s" % [size_name, KEYS[i], KEYS[i + 1]])
		var idx: Dictionary = {}
		for key in KEYS:
			idx[key] = (heroes[key] as Node).get_index()
		assert_gt(int(idx.kancil), int(idx.binturong), "%s: Kancil above Binturong" % size_name)
		assert_gt(int(idx.peafowl), int(idx.binturong), "%s: Peafowl above Binturong" % size_name)
		assert_gt(int(idx.red_panda), int(idx.kancil), "%s: Red Panda above Kancil" % size_name)
		var masks: Dictionary = {}
		for key in KEYS:
			masks[key] = _mask(heroes[key])
		for pair in [["red_panda", "binturong"], ["red_panda", "peafowl"], ["kancil", "peafowl"]]:
			assert_eq(int(_overlap(masks[pair[0]], masks[pair[1]]).count), 0, "%s: %s and %s overlap by 0 px" % [size_name, pair[0], pair[1]])
		var kr: Rect2 = _opaque(heroes["kancil"])
		var br: Rect2 = _opaque(heroes["binturong"])
		var rk: Dictionary = _overlap(masks.red_panda, masks.kancil)
		if int(rk.count) > 0:
			assert_lte(float(rk.max_x), kr.position.x + TAIL_ZONE * kr.size.x + 1.0, "%s: Red Panda covers only Kancil's tail zone" % size_name)
		var pb: Dictionary = _overlap(masks.peafowl, masks.binturong)
		if int(pb.count) > 0:
			assert_gte(float(pb.min_x), br.end.x - TAIL_ZONE * br.size.x - 1.0, "%s: Peafowl covers only Binturong's tail zone" % size_name)
		# IR-392 (6): Red Panda and Peafowl keep their ORIGINAL absolute positions (IR-378 build, both shifts at 0) within 2 px
		for key in ["red_panda", "peafowl"]:
			var c0: float = _original_centre(home, key)
			if is_nan(c0):
				fail_test("%s: missing API GreyboxHomeView.landing_original_centre_x(key: String) -> float (tests/API_CONTRACT_h.md H11)" % size_name)
				break
			var r: Rect2 = _opaque(heroes[key])
			assert_lte(absf(r.get_center().x - c0) * k, 2.0, "%s: %s centre x %.1f equals the IR-378 build's %.1f within 2 px" % [size_name, key, r.get_center().x, c0])
		if PRIMARY.has(size_name):
			var view: Rect2 = Rect2(Vector2.ZERO, vp).grow(1.0)
			for key in KEYS:
				assert_true(view.encloses(_opaque(heroes[key])), "%s: %s inside the viewport (IR-378 h)" % [size_name, key])
