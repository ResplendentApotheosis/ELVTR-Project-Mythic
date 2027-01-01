# GUT tests for IR-333 (29 Dec 2026) as CHANGED by IR-358 (30 Dec 2026, OWNER DECISION): the rolling cart is the ONLY cart. There is no style constant, no "old" option and no "if style" branch.
# The rolling cart: the wheels visibly TURN (rotation changes in at least 90 percent of the moving frames, at least 360 degrees in all), the BODY BOUNCES on the ground (its y goes up and down at least twice,
# each swing above 0 and at most 0.15 cell), x moves monotonically away from the board centre, the box is past the board edge before alpha reaches 0, gone by 1.15 s.
# IR-358 test 1 is a source scan of src/, scenes/, tests/ and tools/ for the removed style constant (named below in two halves so this file does not match its own scan).
# Check: run res://tests/presentation/test_cart_style_ir333.gd
extends GutTest

const CELL: float = 64.0
const FRAME: float = 1.0 / 60.0


func _gd_files(folder: String) -> Array[String]:
	var out: Array[String] = []
	var d: DirAccess = DirAccess.open(folder)
	if d == null:
		return out
	for f in d.get_files():
		if f.ends_with(".gd") or f.ends_with(".tscn"):
			out.append(folder + "/" + f)
	for sub in d.get_directories():
		out.append_array(_gd_files(folder + "/" + sub))
	return out


## IR-358 test 1: nothing in src/, scenes/, tests/ or tools/ names the old style constant, and CartView has no such constant.
func test_IR358_1_no_cart_style_constant_and_no_old_option_anywhere() -> void:
	var word: String = "CART" + "_STYLE"
	var hits: Array[String] = []
	for folder in ["res://src", "res://scenes", "res://tests", "res://tools"]:
		for path in _gd_files(folder):
			if FileAccess.get_file_as_string(path).contains(word):
				hits.append(path)
	assert_eq(hits, [] as Array[String], "no file names %s (IR-358)" % word)
	assert_false((load("res://src/presentation/cart_view.gd") as GDScript).get_script_constant_map().has(word), "CartView has no %s constant" % word)


func _fp(x: int) -> Rect2:
	return Rect2(x * CELL, 3 * CELL, 2 * CELL, 2 * CELL)


func _board() -> Rect2:
	return Rect2(0.0, 0.0, 9.0 * CELL, 9.0 * CELL)


func _roll_beat() -> Dictionary:
	for b in CartView.beats():
		if String(b.name) == "roll":
			return b
	return {}


func test_IR333_1_the_wheels_turn_the_body_bounces_and_the_cart_goes_off_the_board() -> void:
	for side in ["left", "right"]:
		var fp: Rect2 = _fp(1) if side == "left" else _fp(6)
		var rb: Dictionary = _roll_beat()
		var t: float = float(rb.start)
		var end: float = float(rb.start) + float(rb.duration)
		var prev: Dictionary = CartView.roll_frame(fp, _board(), side, t)
		var moving: int = 0
		var turning: int = 0
		var turned: float = 0.0
		var ys: Array[float] = [float(prev.rect.position.y)]
		var xs_ok: bool = true
		t += FRAME
		while t <= end:
			var cur: Dictionary = CartView.roll_frame(fp, _board(), side, t)
			var dx: float = float(cur.center_x) - float(prev.center_x)
			if absf(dx) > 0.0001:
				moving += 1
				if absf(float(cur.wheel_rotation) - float(prev.wheel_rotation)) > 0.0001:
					turning += 1
				turned += absf(float(cur.wheel_rotation) - float(prev.wheel_rotation))
				if (side == "left" and dx > 0.0001) or (side == "right" and dx < -0.0001):
					xs_ok = false
			ys.append(float(cur.rect.position.y))
			prev = cur
			t += FRAME
		assert_gt(moving, 10, "%s: the cart moves during the roll beat" % side)
		assert_gte(float(turning), 0.9 * float(moving), "%s: the wheels turn in at least 90 percent of the moving frames (%d of %d)" % [side, turning, moving])
		assert_gte(rad_to_deg(turned), 360.0, "%s: the wheels turn at least 360 degrees (%.0f)" % [side, rad_to_deg(turned)])
		assert_true(xs_ok, "%s: x moves monotonically away from the board centre" % side)
		# the body y: count the up-down changes and the largest swing
		var changes: int = 0
		var last_dir: float = 0.0
		var lo: float = INF
		var hi: float = -INF
		for k in range(1, ys.size()):
			var d: float = ys[k] - ys[k - 1]
			lo = minf(lo, ys[k])
			hi = maxf(hi, ys[k])
			if absf(d) > 0.001:
				if last_dir != 0.0 and signf(d) != last_dir:
					changes += 1
				last_dir = signf(d)
		assert_gte(changes, 2, "%s: the body goes up and down at least twice during the roll (%d direction changes; flat = a floating carpet)" % [side, changes])
		assert_gt(hi - lo, 0.0, "%s: the bounce amplitude is above 0" % side)
		assert_lte(hi - lo, 0.15 * CELL + 0.001, "%s: at most 0.15 cell (%.2f px of %.1f)" % [side, hi - lo, 0.15 * CELL])
		var gone: Dictionary = CartView.roll_frame(fp, _board(), side, CartView.ROLL_SECONDS)
		assert_eq(float(gone.alpha), 0.0, "alpha is 0 at the end")
		var box: Rect2 = gone.rect
		if side == "left":
			assert_lte(box.end.x, _board().position.x + 0.5, "the box has left past the left board edge before alpha reaches 0")
		else:
			assert_gte(box.position.x, _board().end.x - 0.5, "the box has left past the right board edge")
		assert_lte(float(CartView.ROLL_SECONDS), AnimationSteps.PACE_FACTOR, "the cart node is gone by 1.15 s")




func test_IR333_4_no_moving_frame_has_wheels_at_rotation_zero_for_the_whole_roll() -> void:
	var rb: Dictionary = _roll_beat()
	var t: float = float(rb.start) + 0.05
	var any_turn: bool = false
	while t < float(rb.start) + float(rb.duration):
		for w in CartView.wheel_poses(_fp(1), _board(), "left", t):
			if absf(float(w.child_rotation)) > 0.01:
				any_turn = true
		t += FRAME
	assert_true(any_turn, "the wheels leave rotation 0 while the cart moves (not a floating carpet)")
