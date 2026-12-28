# GUT tests for IR-248 and IR-249 (NEW 28 Dec 2026, owner art handoff handoffs/cart-wheel.md; PRESENTATION ONLY; dust and wheel radius are OQ-364 defaults):
# the carts are drawn from wheel-less body pictures, and two squashed wheel pictures sit behind each body and turn only during the roll-away.
# NEW API (tests/API_CONTRACT.md section 61):
#   ObstacleTheme.TEXTURES["CART_tied"] / ["CART_open"] point at the body pictures; CartView.WHEEL_TEXTURE, CartView.DUST_TEXTURE, CartView.BODY_DRAW_ORDER
#   _layout(picture_rect: Rect2, spin: float = 0.0) -> Array[Dictionary]          (left wheel first, then right)
#   _poses(footprint, board_rect, roll_to, t) -> Array[Dictionary]                 (the layout of the roll-off at time t)
#   _dust(footprint, board_rect, roll_to, t) -> Array[Dictionary]
# Check: run res://tests/presentation/test_cart_wheel_ir248_249.gd.
extends "res://tests/helpers/cart_test_base.gd"

const AF := preload("res://tests/helpers/art_files.gd")
const NA := preload("res://tests/helpers/new_api.gd")
const CV: String = "res://src/presentation/cart_view.gd"
const BODY_TIED: String = "res://assets/board/obstacle_cart_body_tied.png"
const BODY_OPEN: String = "res://assets/board/obstacle_cart_body_open.png"
const WHEEL: String = "res://assets/board/cart_wheel.png"
const DUST: String = "res://assets/fx/fx_dust_puff.png"
const OLD: Array[String] = ["res://assets/board/obstacle_cart_open.png", "res://assets/board/obstacle_cart_tied.png"]
const CELL: float = 64.0
const K: float = 0.25   # picture factor for a 64 px cell: footprint 128 / 512


func _footprint(x: int = 3, y: int = 3) -> Rect2:
	return Rect2(x * CELL, y * CELL, 2 * CELL, 2 * CELL)


func _board_rect() -> Rect2:
	return Rect2(0.0, 0.0, 9.0 * CELL, 9.0 * CELL)


func _has(fn: String) -> bool:
	if not NA.has_fn(CV, fn):
		fail_test("missing API: CartView.%s (tests/API_CONTRACT.md section 61)" % fn)
		return false
	return true


func _const(name: String) -> Variant:
	var s: Script = NA.script(CV)
	if s == null:
		return null
	return s.get_script_constant_map().get(name, null)


func _roll_beat() -> Dictionary:
	for b in CartView.beats():
		if String(b.name) == "roll":
			return b
	return {}


func _picture_corners_size(pose: Dictionary) -> Vector2:
	# on-screen size of the 384 px picture: the parent's squash is applied AFTER the child's rotation and scale
	var child: Transform2D = Transform2D(float(pose.child_rotation), pose.child_scale as Vector2, 0.0, Vector2.ZERO)
	var parent: Transform2D = Transform2D(float(pose.parent_rotation), pose.parent_scale as Vector2, 0.0, Vector2.ZERO)
	var whole: Transform2D = parent * child
	var lo: Vector2 = Vector2(INF, INF)
	var hi: Vector2 = Vector2(-INF, -INF)
	for c in [Vector2(-192, -192), Vector2(192, -192), Vector2(192, 192), Vector2(-192, 192)]:
		var p: Vector2 = whole * (c as Vector2)
		lo = Vector2(minf(lo.x, p.x), minf(lo.y, p.y))
		hi = Vector2(maxf(hi.x, p.x), maxf(hi.y, p.y))
	return hi - lo


# ---------------------------------------------------------------- IR-248

func test_IR248_T1_body_and_wheel_files_exist_with_their_sizes() -> void:
	assert_eq(AF.png_size(BODY_OPEN), Vector2i(640, 640), "open body 640x640")
	assert_eq(AF.png_size(BODY_TIED), Vector2i(640, 640), "tied body 640x640")
	assert_eq(AF.png_size(WHEEL), Vector2i(384, 384), "wheel 384x384")


func test_IR248_T2_tied_cart_resolves_to_the_tied_body_picture_and_the_rect_is_unchanged() -> void:
	assert_eq(String(ObstacleTheme.TEXTURES.get("CART_tied", "")), BODY_TIED)
	assert_true(ObstacleTheme.has_art("CART_tied"), "body art imported (run --import once)")
	assert_eq(ObstacleTheme.content_keys({"id": "OB05", "hp": 3, "slots": ["R", "R", "B"]}, _footprint()), ["CART_tied"] as Array[String])
	var r: Rect2 = CartView.draw_rect(_footprint())
	assert_eq(r.size, Vector2(160, 160))
	assert_eq(r.position, Vector2(176, 176))


func test_IR248_T3_open_and_partly_freed_and_roll_off_never_resolve_to_an_old_picture() -> void:
	assert_eq(String(ObstacleTheme.TEXTURES.get("CART_open", "")), BODY_OPEN)
	assert_true(ObstacleTheme.has_art("CART_open"))
	for slots in [["R", "B", "R"], ["", "B", "R"], ["", "", "R"], ["", "", ""]]:
		for key in ObstacleTheme.content_keys({"id": "OB05", "hp": 3, "slots": slots}, _footprint()):
			assert_false(OLD.has(String(ObstacleTheme.TEXTURES.get(key, ""))), "%s at rest is not an old picture (slots %s)" % [key, slots])
	for key in ObstacleTheme.TEXTURES:
		assert_false(OLD.has(String(ObstacleTheme.TEXTURES[key])), "%s does not point at an old cart file" % key)
	var board: BoardModel = cart_board({"R": 3})
	BB.put(board, "R", [[2, 5], [3, 5], [4, 6]])
	var before: Dictionary = BoardSnapshot.piece_grid(board)
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(4, 6), Vector2i(4, 5))
	var steps: Array[Dictionary] = AnimationSteps.build(events, before, board)
	var found: bool = false
	for s in steps:
		if s.type == "cart_roll_off":
			found = true
			assert_eq(String(ObstacleTheme.TEXTURES.get(String(s.key), "")), BODY_OPEN, "the roll-off shows the open body")
	assert_true(found, "a roll-off step exists")


func test_IR248_T4_old_cart_files_and_their_imports_still_exist() -> void:
	for p in OLD:
		assert_true(FileAccess.file_exists(p), "%s still exists" % p)
		assert_true(FileAccess.file_exists(p + ".import"), "%s.import still exists" % p)


func test_IR248_T4b_no_game_script_loads_an_old_cart_picture() -> void:
	var stack: Array[String] = ["res://src"]
	while not stack.is_empty():
		var dir: String = stack.pop_back()
		for d in DirAccess.get_directories_at(dir):
			stack.append(dir + "/" + d)
		for f in DirAccess.get_files_at(dir):
			if f.ends_with(".gd"):
				var text: String = FileAccess.get_file_as_string(dir + "/" + f)
				for p in OLD:
					assert_false(text.contains(p), "%s/%s names %s" % [dir, f, p])


# ---------------------------------------------------------------- IR-249

func test_IR249_T1_wheel_centres_and_size_on_the_board() -> void:
	if not _has("wheel_layout"):
		return
	var w: Array = _layout(CartView.draw_rect(_footprint()))
	assert_eq(w.size(), 2, "two wheels")
	if w.size() != 2:
		return
	assert_almost_eq((w[0].center as Vector2).x, 191.75, 1.0)
	assert_almost_eq((w[0].center as Vector2).y, 255.0, 1.0)
	assert_almost_eq((w[1].center as Vector2).x, 320.25, 1.0)
	assert_almost_eq((w[1].center as Vector2).y, 255.0, 1.0)
	for p in w:
		assert_true(_board_rect().has_point(p.center), "wheel centre on the board")
		var s: Vector2 = _picture_corners_size(p)
		assert_almost_eq(s.x, 21.5, 1.0, "drawn width after the squash")
		assert_almost_eq(s.y, 48.0, 1.0, "drawn height")
	assert_eq(String(_const("WHEEL_TEXTURE")), WHEEL, "CartView.WHEEL_TEXTURE")


func test_IR249_T1b_numbers_scale_with_a_512_footprint() -> void:
	if not _has("wheel_layout"):
		return
	var w: Array = _layout(CartView.draw_rect(Rect2(0, 0, 512, 512)))
	if w.size() != 2:
		fail_test("two wheels expected")
		return
	assert_almost_eq((w[0].center as Vector2).x, -64.0 + 63.0, 0.5)
	assert_almost_eq((w[1].center as Vector2).x, -64.0 + 577.0, 0.5)
	assert_almost_eq((w[0].center as Vector2).y, -64.0 + 316.0, 0.5)
	var s: Vector2 = _picture_corners_size(w[0])
	assert_almost_eq(s.x, 86.0, 1.0)
	assert_almost_eq(s.y, 192.0, 1.0)


func test_IR249_T2_wheels_are_drawn_behind_the_body_and_stick_out_43_px() -> void:
	if not _has("wheel_layout"):
		return
	var w: Array = _layout(CartView.draw_rect(_footprint()))
	if w.size() != 2:
		fail_test("two wheels expected")
		return
	var body_order: Variant = _const("BODY_DRAW_ORDER")
	assert_not_null(body_order, "CartView.BODY_DRAW_ORDER")
	for p in w:
		assert_lt(int(p.draw_order), int(body_order), "wheel draw order is below the body")
	# the body edge passes through the wheel centre: the outer half shows
	var out_l: float = (w[0].center as Vector2).x - (176.0 + 0.0) - 0.0
	var width_l: float = _picture_corners_size(w[0]).x
	assert_almost_eq(width_l / 2.0, 43.0 * K, 1.0, "about 43 px (scaled) sticks out")
	assert_gt(out_l, 0.0)
	assert_lt((w[0].center as Vector2).x, (w[1].center as Vector2).x, "left wheel first")


func test_IR249_T3_rotation_is_0_at_rest_and_in_the_settle_and_tip_beats() -> void:
	if not (_has("wheel_layout") and _has("wheel_poses")):
		return
	for p in _layout(CartView.draw_rect(_footprint())):
		assert_eq(float(p.child_rotation), 0.0, "rest")
	var tip: Dictionary
	for b in CartView.beats():
		if String(b.name) == "tip":
			tip = b
	var t: float = 0.0
	while t <= float(tip.start) + float(tip.duration):
		for p in _poses(_footprint(1, 3), _board_rect(), "left", t):
			assert_eq(float(p.child_rotation), 0.0, "no turning at t=%s" % t)
		t += 0.01


func test_IR249_T3b_both_wheels_turn_the_same_way_and_the_direction_follows_travel() -> void:
	if not _has("wheel_poses"):
		return
	var rb: Dictionary = _roll_beat()
	for side in ["left", "right"]:
		var fp: Rect2 = _footprint(1, 3) if side == "left" else _footprint(6, 3)
		var prev: Array = _poses(fp, _board_rect(), side, float(rb.start) + 0.05)
		var t: float = float(rb.start) + 0.06
		while t < float(rb.start) + float(rb.duration):
			var cur: Array = _poses(fp, _board_rect(), side, t)
			var d0: float = float(cur[0].child_rotation) - float(prev[0].child_rotation)
			var d1: float = float(cur[1].child_rotation) - float(prev[1].child_rotation)
			assert_ne(d0, 0.0, "turns every frame")
			assert_almost_eq(d0, d1, 0.00001, "both wheels by the same amount")
			if side == "left":
				assert_lt(d0, 0.0, "counter-clockwise (negative) when rolling left")
			else:
				assert_gt(d0, 0.0, "clockwise (positive) when rolling right")
			prev = cur
			t += 0.04


func test_IR249_T4_rim_speed_equals_cart_speed_within_5_percent() -> void:
	if not _has("wheel_poses"):
		return
	var rb: Dictionary = _roll_beat()
	var fp: Rect2 = _footprint(6, 3)
	var t: float = float(rb.start) + 0.05
	var checked: int = 0
	while t < float(rb.start) + float(rb.duration) - 0.03:
		var a: Dictionary = CartView.roll_frame(fp, _board_rect(), "right", t)
		var b: Dictionary = CartView.roll_frame(fp, _board_rect(), "right", t + 0.01)
		var dx: float = float(b.center_x) - float(a.center_x)
		var pa: Array = _poses(fp, _board_rect(), "right", t)
		var pb: Array = _poses(fp, _board_rect(), "right", t + 0.01)
		var dth: float = float(pb[0].child_rotation) - float(pa[0].child_rotation)
		var want: float = dx / (96.0 * K)
		assert_gt(dx, 0.0)
		assert_almost_eq(dth, want, absf(want) * 0.05, "rim speed at t=%s" % t)
		checked += 1
		t += 0.07
	assert_gt(checked, 3)


func test_IR249_T5_the_parent_holds_the_squash_and_only_the_child_rotates() -> void:
	if not _has("wheel_poses"):
		return
	var rb: Dictionary = _roll_beat()
	for t in [0.0, 0.2, float(rb.start) + 0.2, float(rb.start) + 0.4]:
		for p in _poses(_footprint(6, 3), _board_rect(), "right", t):
			assert_almost_eq((p.parent_scale as Vector2).x, 86.0 / 192.0, 0.01)
			assert_eq((p.parent_scale as Vector2).y, 1.0)
			assert_eq(float(p.parent_rotation), 0.0, "the parent never rotates")
	# a 90 degree child rotation leaves the on-screen width at 21.5 px (the squash is applied after the rotation), not 48 px
	var p0: Dictionary = (_layout(CartView.draw_rect(_footprint()), PI / 2.0) as Array)[0]
	var s: Vector2 = _picture_corners_size(p0)
	assert_almost_eq(s.x, 21.5, 1.0, "width stays squashed")
	assert_almost_eq(s.y, 48.0, 1.0)


func test_IR249_T5b_dust_only_in_the_roll_beat_two_puffs_at_the_wheel_bases() -> void:
	if not (_has("dust_puffs") and _has("wheel_poses")):
		return
	assert_true(FileAccess.file_exists(DUST))
	assert_eq(String(_const("DUST_TEXTURE")), DUST, "CartView.DUST_TEXTURE")
	var rb: Dictionary = _roll_beat()
	var fp: Rect2 = _footprint(6, 3)
	for t in [0.0, 0.1, float(rb.start) - 0.02, float(rb.start) + float(rb.duration) + 0.02, 0.95]:
		assert_eq((_dust(fp, _board_rect(), "right", t) as Array).size(), 0, "no dust at t=%s" % t)
	var mid: float = float(rb.start) + float(rb.duration) * 0.5
	var puffs: Array = _dust(fp, _board_rect(), "right", mid)
	var poses: Array = _poses(fp, _board_rect(), "right", mid)
	assert_eq(puffs.size(), 2, "one puff per wheel")
	if puffs.size() != 2:
		return
	for i in range(2):
		var c: Vector2 = poses[i].center
		var r: float = 96.0 * K
		assert_eq(String(puffs[i].texture), DUST)
		assert_false(bool(puffs[i].blocks), "dust never blocks input")
		assert_almost_eq((puffs[i].center as Vector2).x, c.x, 21.5, "near the wheel's x")
		assert_between((puffs[i].center as Vector2).y, c.y + r * 0.5, c.y + r * 1.5, "at the wheel's base")


func test_IR249_T5c_dust_does_not_change_the_roll_time_or_block_input() -> void:
	var board: BoardModel = cart_board({"R": 3})
	BB.put(board, "R", [[2, 5], [3, 5], [4, 6]])
	var before: Dictionary = BoardSnapshot.piece_grid(board)
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(4, 6), Vector2i(4, 5))
	var steps: Array[Dictionary] = AnimationSteps.build(events, before, board)
	for s in steps:
		if s.type == "cart_roll_off":
			assert_eq(float(s.duration), float(CartView.ROLL_SECONDS), "the step's length is the same as before the wheels")
			assert_false(bool(s.blocks))
			var last: Dictionary = (s.beats as Array)[3]
			assert_lte(float(last.start) + float(last.duration), float(s.duration) + 0.0005)


# CartView calls that may not exist yet go through call_static so a missing function fails tests, not the whole script.
func _layout(rect: Rect2, spin: float = 0.0) -> Array:
	var r: Variant = NA.script(CV).callv("wheel_layout", [rect, spin]) if NA.has_fn(CV, "wheel_layout") else []
	return r as Array


func _poses(fp: Rect2, br: Rect2, to: String, t: float) -> Array:
	var r: Variant = NA.script(CV).callv("wheel_poses", [fp, br, to, t]) if NA.has_fn(CV, "wheel_poses") else []
	return r as Array


func _dust(fp: Rect2, br: Rect2, to: String, t: float) -> Array:
	var r: Variant = NA.script(CV).callv("dust_puffs", [fp, br, to, t]) if NA.has_fn(CV, "dust_puffs") else []
	return r as Array
