# Probe for the owner's question (IR-378, OQ-402 e): does 1.5 times (factor 0.9, drawn 0.945) fit on two staggered levels?
# Red Panda and Peafowl stand on a line raised/lowered by `lift` px, Kancil and Binturong on the main line; same overlap and cheek-gap priorities as IR-378.
# Needs a real window. Run: godot --path . -s res://tools/screens/landing_2level_probe.gd   Writes screenshots/landing_2level_<w>x<h>.png and prints the numbers. Nothing here is used by the game.
extends SceneTree

const SIZES: Array[Vector2i] = [Vector2i(412, 915), Vector2i(538, 802)]
const KEYS: Array[String] = ["binturong", "peafowl", "kancil", "red_panda"]   # draw order, back to front
const MIRRORED: Array[String] = ["binturong", "peafowl"]
const FACTOR: float = 0.9   # drawn 1.05 x 0.9 = 0.945
const TAIL: float = 0.30
const BAND: float = 0.40
const CHEEK: float = 0.012


func _initialize() -> void:
	var shots: Array = []
	for size in SIZES:
		var vp: Vector2 = _view_for(size)
		print("---- %dx%d (design view %.0f x %.0f)" % [size.x, size.y, vp.x, vp.y])
		var best_lift: float = 0.0
		var best_over: float = INF
		for lift in [0.0, 60.0, 120.0, 180.0, 240.0, 300.0, -120.0, -240.0]:
			var r: Dictionary = _solve(vp, lift)
			print("lift %4.0f: opaque span %.0f px of %.0f, left edge %.0f, right edge %.0f, top %.0f, bottom %.0f -> %s" % [lift, r.span, vp.x, r.lo, r.hi, r.top, r.bottom, "FITS" if r.fits else "does not fit by %.0f px" % r.over])
			if lift == -120.0:
				best_over = r.over
				best_lift = lift
		shots.append([size, vp, best_lift])
	for s in shots:
		await _shoot(s[0], s[1], s[2])
	quit()


## Opaque edges of one hero at scale `sc` (screen px per canvas px): left/right opaque x of every row, plus the opaque rect.
func _edges(key: String, sc: float) -> Dictionary:
	var img: Image = (load("res://assets/heroes/%s_idle.png" % key) as Texture2D).get_image()
	if img.is_compressed():
		img.decompress()
	var n: int = roundi(512.0 * sc)
	img.resize(n, n, Image.INTERPOLATE_NEAREST)
	if MIRRORED.has(key):
		img.flip_x()
	var l: PackedFloat32Array = PackedFloat32Array()
	var r: PackedFloat32Array = PackedFloat32Array()
	var top: int = -1
	var bottom: int = -1
	var left: float = INF
	var right: float = -INF
	for y in range(n):
		var lo: int = -1
		var hi: int = -1
		for x in range(n):
			if img.get_pixel(x, y).a > 0.5:
				if lo < 0:
					lo = x
				hi = x
		if lo < 0:
			l.append(INF)
			r.append(-INF)
		else:
			l.append(float(lo))
			r.append(float(hi + 1))
			left = minf(left, float(lo))
			right = maxf(right, float(hi + 1))
			if top < 0:
				top = y
			bottom = y + 1
	return {"l": l, "r": r, "rect": Rect2(left, float(top), right - left, float(bottom - top)), "n": n}


## Places the four with Red Panda and Peafowl `lift` px above the main line (negative: below). Returns positions (picture top-left, view px) and the fit numbers.
func _solve(vp: Vector2, lift: float) -> Dictionary:
	var sc: float = 1.05 * FACTOR * minf(vp.x / 1080.0, vp.y / 1920.0)
	var e: Dictionary = {}
	for key in KEYS:
		e[key] = _edges(key, sc)
	var feet: float = 1000.0   # any number: only differences matter
	var top: Dictionary = {}
	for key in KEYS:
		var lifted: bool = key == "red_panda" or key == "peafowl"
		top[key] = feet - (lift if lifted else 0.0) - (e[key].rect as Rect2).end.y
	var kr: Rect2 = e.kancil.rect
	var br: Rect2 = e.binturong.rect
	var kx: float = 0.0
	# cheek gap: head band rows of both, matched on screen y
	var y0: float = maxf(float(top.kancil) + kr.position.y, float(top.binturong) + br.position.y)
	var y1: float = minf(float(top.kancil) + kr.position.y + BAND * kr.size.y, float(top.binturong) + br.position.y + BAND * br.size.y)
	var tight: float = INF
	for y in range(int(y0), int(y1)):
		var kk: float = (e.kancil.r as PackedFloat32Array)[y - int(top.kancil)]
		var bb: float = (e.binturong.l as PackedFloat32Array)[y - int(top.binturong)]
		if kk > -INF and bb < INF:
			tight = minf(tight, bb - kk)
	var bx: float = kx + vp.x * CHEEK - tight
	# Red Panda: nothing over Kancil's head band, only the tail zone elsewhere, nothing over Binturong
	var tail_end: float = kx + kr.position.x + TAIL * kr.size.x
	var band_end: float = float(top.kancil) + kr.position.y + BAND * kr.size.y
	var px: float = tail_end - (e.red_panda.rect as Rect2).end.x
	var pn: int = int(e.red_panda.n)
	for j in range(pn):
		var pr: float = (e.red_panda.r as PackedFloat32Array)[j]
		if pr == -INF:
			continue
		var y: int = int(float(top.red_panda)) + j
		var ki: int = y - int(top.kancil)
		if ki >= 0 and ki < int(e.kancil.n):
			var kl: float = (e.kancil.l as PackedFloat32Array)[ki]
			if kl < INF and float(y) < band_end + 3.0:
				px = minf(px, kx + kl - 1.0 - pr)
		var bi: int = y - int(top.binturong)
		if bi >= 0 and bi < int(e.binturong.n):
			var bl: float = (e.binturong.l as PackedFloat32Array)[bi]
			if bl < INF:
				px = minf(px, bx + bl - 1.0 - pr)
	# Peafowl: nothing over Kancil, only Binturong's tail zone
	var tail_start: float = bx + br.end.x - TAIL * br.size.x
	var fx: float = tail_start - (e.peafowl.rect as Rect2).position.x
	for j in range(int(e.peafowl.n)):
		var pl: float = (e.peafowl.l as PackedFloat32Array)[j]
		if pl == INF:
			continue
		var y: int = int(float(top.peafowl)) + j
		var ki: int = y - int(top.kancil)
		if ki >= 0 and ki < int(e.kancil.n):
			var kk: float = (e.kancil.r as PackedFloat32Array)[ki]
			if kk > -INF:
				fx = maxf(fx, kx + kk + 1.0 - pl)
	var x: Dictionary = {"kancil": kx, "binturong": bx, "red_panda": px, "peafowl": fx}
	var lo: float = INF
	var hi: float = -INF
	var t: float = INF
	var b: float = -INF
	for key in KEYS:
		var rc: Rect2 = e[key].rect
		lo = minf(lo, float(x[key]) + rc.position.x)
		hi = maxf(hi, float(x[key]) + rc.end.x)
		t = minf(t, float(top[key]) + rc.position.y)
		b = maxf(b, float(top[key]) + rc.end.y)
	var shift: float = (vp.x - (hi - lo)) / 2.0 - lo
	for key in KEYS:
		x[key] = float(x[key]) + shift
	var over: float = maxf(0.0, (hi - lo) - vp.x)
	return {"x": x, "top": t, "bottom": b, "lo": lo + shift, "hi": hi + shift, "span": hi - lo, "fits": over <= 0.0, "over": over, "ytop": top, "scale": sc, "side": 512.0 * sc, "height": b - t}


func _shoot(size: Vector2i, vp: Vector2, lift: float) -> void:
	var r: Dictionary = _solve(vp, lift)
	var holder: SubViewport = SubViewport.new()
	holder.size = Vector2i(roundi(vp.x), roundi(vp.y))
	holder.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(holder)
	var scene: Control = (load("res://scenes/greybox/greybox.tscn") as PackedScene).instantiate() as Control
	var path: String = "user://zf_probe_%d.json" % Time.get_ticks_usec()
	scene.set("save_path", path)
	holder.add_child(scene)
	await process_frame
	var s: SaveService = SaveService.new(path, Callable(scene, "_now"))
	s.debug_set({"next_level": 7, "seen_beats": [], "tutorial_seen": [], "coins": 1000, "lives": 5})
	scene.set("save", s)
	scene.call("set_view_size", vp)
	scene.call("show_home")
	for i in range(4):
		await process_frame
	var home: Node = scene.get("home_view") as Node
	var row: Control = home.find_child("HeroRow", true, false) as Control
	row.custom_minimum_size.y = float(r.height)
	for i in range(4):
		await process_frame
	var origin: Vector2 = row.global_position - (home as Control).global_position
	var base: float = float(r.top)
	for key in KEYS:
		var h: TextureRect = home.find_child("LandingHero_" + key, true, false) as TextureRect
		h.size = Vector2(float(r.side), float(r.side))
		h.position = Vector2(float(r.x[key]) - origin.x, float(r.ytop[key]) - base)   # row top is the highest opaque pixel
	for i in range(6):
		await process_frame
	var file: String = "landing_2level_%dx%d.png" % [size.x, size.y]
	var img: Image = holder.get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path("res://screenshots/" + file))
	print("saved %s (lift %.0f, row top y %.0f, height %.0f of %.0f)" % [file, lift, origin.y, r.height, vp.y])
	for f in [path, path + ".tmp", path + ".bak"]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	holder.queue_free()
	await process_frame


func _view_for(size: Vector2i) -> Vector2:
	var aspect: float = float(size.x) / float(size.y)
	if aspect < 1080.0 / 1920.0:
		return Vector2(1080.0, 1080.0 / aspect)
	return Vector2(1920.0 * aspect, 1920.0)
