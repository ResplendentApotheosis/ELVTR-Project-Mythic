# GUT tests for IR-333 (29 Dec 2026, OWNER DECISION, GDD row 184): the finished cart leaves in EXACTLY one of two styles, chosen by one constant CartView.CART_STYLE ("wheels" or "old", default "wheels"):
#  "wheels": the wheels visibly TURN (rotation changes in at least 90 percent of the moving frames, at least 360 degrees in all, counter-clockwise when moving left), the BODY BOUNCES on the ground (its y goes
#   up and down at least twice during the roll, each swing above 0 and at most 0.15 cell), the x moves monotonically away from the board centre and the box is past the board edge before alpha reaches 0;
#  "old": the old wheel-less cart pictures, NO wheel at all (wheel_layout / wheel_poses / dust_puffs are empty), the cart still moves off the board and is gone by 1.15 s.
# It never slides with still wheels and never floats like a carpet. Skip, abort, board setup and ten identical runs stay in test_cart_roll_ir297.gd. Existing API: CartView.roll_frame / wheel_poses / beats.
# NEW API (tests/API_CONTRACT_b.md section L): CartView.CART_STYLE (String const), and roll_frame()'s "rect" y carries the body's bounce during the roll beat (today it is flat after the settle).
# Check: run res://tests/presentation/test_cart_style_ir333.gd
extends GutTest

const CELL: float = 64.0
const FRAME: float = 1.0 / 60.0


func _style() -> String:
	var c: Dictionary = (load("res://src/presentation/cart_view.gd") as GDScript).get_script_constant_map()
	return String(c.get("CART_STYLE", ""))


## The style the measurements run under: the constant, or the default "wheels" while the constant does not exist yet (so the measurement tests fail today instead of skipping).
func _effective() -> String:
	return _style() if _style() != "" else "wheels"


func _fp(x: int) -> Rect2:
	return Rect2(x * CELL, 3 * CELL, 2 * CELL, 2 * CELL)


func _board() -> Rect2:
	return Rect2(0.0, 0.0, 9.0 * CELL, 9.0 * CELL)


func _roll_beat() -> Dictionary:
	for b in CartView.beats():
		if String(b.name) == "roll":
			return b
	return {}


func test_IR333_0_the_style_constant_exists_and_is_one_of_the_two_styles() -> void:
	assert_true(["wheels", "old"].has(_style()), "CartView.CART_STYLE is \"wheels\" or \"old\" (got \"%s\")" % _style())


func test_IR333_1_wheels_style_the_wheels_turn_the_body_bounces_and_the_cart_goes_off_the_board() -> void:
	if _effective() != "wheels":
		pass_test("style is %s: the other style's test does not apply" % _effective())
		return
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
		assert_lte(float(CartView.ROLL_SECONDS), 1.15, "the cart node is gone by 1.15 s")


func test_IR333_2_old_style_has_no_wheel_node_and_the_old_cart_still_moves_off_the_board() -> void:
	if _effective() != "old":
		pass_test("style is wheels: the old-style test does not apply")
		return
	for t in [0.0, 0.3, 0.5, 0.7, 0.9]:
		assert_eq(CartView.wheel_poses(_fp(1), _board(), "left", t).size(), 0, "no wheel at t=%s" % t)
		assert_eq(CartView.dust_puffs(_fp(1), _board(), "left", t).size(), 0, "no dust (it belongs to the wheels)")
	assert_eq(CartView.wheel_layout(CartView.draw_rect(_fp(1))).size(), 0, "no wheel layout at rest")
	for key in ["CART_tied", "CART_open"]:
		assert_true(String(ObstacleTheme.TEXTURES.get(key, "")).ends_with("obstacle_cart_tied.png") or String(ObstacleTheme.TEXTURES.get(key, "")).ends_with("obstacle_cart_open.png"), "%s uses an old wheel-less picture" % key)
	var gone: Dictionary = CartView.roll_frame(_fp(1), _board(), "left", CartView.ROLL_SECONDS)
	assert_lte((gone.rect as Rect2).end.x, _board().position.x + 0.5, "the old cart still moves off the board")
	assert_lte(float(CartView.ROLL_SECONDS), 1.15)


func test_IR333_4_in_wheels_style_no_moving_frame_has_wheels_at_rotation_zero_for_the_whole_roll() -> void:
	if _effective() != "wheels":
		pass_test("style is old")
		return
	var rb: Dictionary = _roll_beat()
	var t: float = float(rb.start) + 0.05
	var any_turn: bool = false
	while t < float(rb.start) + float(rb.duration):
		for w in CartView.wheel_poses(_fp(1), _board(), "left", t):
			if absf(float(w.child_rotation)) > 0.01:
				any_turn = true
		t += FRAME
	assert_true(any_turn, "the wheels leave rotation 0 while the cart moves (not a floating carpet)")
