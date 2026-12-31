# GUT tests for IR-182 (owner round 9 item 7, 23 Dec 2026; origin cells PROVISIONAL, OQ-269): after a swap of two specials both pictures stay on their cells, at their size, until each one's
# own first motion starts; no combo step removes or hides a special before that; the first motion starts within 0.05 s of the swap's end (IR-170). PRESENTATION ONLY (R3.check_events).
# The check is frame by frame on the plan: PictureTimeline.pictures_at for the two cells after the swap's slide. No new API (tests/API_CONTRACT.md section 48.7).
# Check: run res://tests/presentation/test_merged_specials_ir182.gd.
extends GutTest

const R3 := preload("res://tests/helpers/round3.gd")
const OR := preload("res://tests/helpers/orb_rocket.gd")
const PA := preload("res://tests/helpers/picture_api.gd")
const BB := preload("res://tests/helpers/board_builder.gd")
const JM := preload("res://tests/helpers/juice_moves.gd")
const FRAME: float = 1.0 / 60.0
const EPS: float = 0.0005


## The plan's first-motion step, the swap's end and the first step of any real motion.
func _times(steps: Array) -> Dictionary:
	var st: Array[float] = R3.starts(steps)
	var swap: int = PA.step_index(steps, "swap")
	var swap_end: float = st[swap] + float(steps[swap].duration) if swap >= 0 else 0.0
	var first: float = -1.0
	for i in range(steps.size()):
		if bool(steps[i].get("first_motion", false)):
			first = st[i]
	return {"swap_end": swap_end, "first": first}


## From the swap's end until `until` both cells show exactly one standing picture of the expected special at about its normal size.
func _assert_both_visible(r: Dictionary, a: Vector2i, b: Vector2i, until: float, label: String) -> void:
	var after: Dictionary = {a: r.before[b].kind, b: r.before[a].kind}   # the swap exchanges the two pictures
	var t0: float = float(_times(r.steps).swap_end)
	assert_lte(t0, until + EPS, "%s: the swap ends before the first motion" % label)
	var t: float = t0 + 0.002
	var samples: Array[float] = []
	while t < until - 0.001:
		samples.append(t)
		t += FRAME
	if until - 0.0005 > t0:
		samples.append(until - 0.0005)   # the last instant before the first motion
	for t2 in samples:
		t = t2
		for cell in after:
			var pics: Array = PA.pictures_at(r.steps, cell, t, r.before)
			assert_eq(pics.size(), 1, "%s t=%.3f: exactly one picture on %s (never gone, never twice)" % [label, t, cell])
			if pics.size() == 1:
				assert_eq(String(pics[0].kind), String(after[cell]), "%s t=%.3f: it is the %s" % [label, t, after[cell]])
				assert_between(float(pics[0].scale), 0.98, 1.031, "%s t=%.3f: at its own size" % [label, t])
		t += FRAME
		if get_fail_count() > 5:
			return


func _merged(label: String, tokens: Dictionary, a: Vector2i, b: Vector2i, stub: bool = false) -> Dictionary:
	var build: Callable = func() -> BoardModel:
		var bd: BoardModel = R3.board(tokens)
		if stub:
			OR.stub(bd, OR.all_of(OR.ROW))
		return bd
	var r: Dictionary = R3.check_events(self, build, R3.swap_move(a, b), label)
	var tm: Dictionary = _times(r.steps)
	assert_gte(float(tm.first), 0.0, "%s: the plan marks its first motion" % label)
	if float(tm.first) >= 0.0:
		assert_lte(float(tm.first) - float(tm.swap_end), 0.05 + EPS, "%s: the first motion starts within 0.05 s of the swap's end" % label)
	return r


func test_IR182_T1_rocket_plus_rocket_both_stay_until_their_own_beam_starts_from_their_own_cell() -> void:   # CHANGED 31 Dec 2026 (IR-371): two rocket_fire steps, each Rocket stays until ITS OWN beam starts
	var a: Vector2i = Vector2i(3, 3)
	var b: Vector2i = Vector2i(4, 3)
	var r: Dictionary = _merged("Rocket + Rocket", {"R-": [[3, 3]], "Y|": [[4, 3]]}, a, b)
	var fires: Array[int] = R3.idx(r.steps, "fire", "rocket_fire")
	assert_eq(fires.size(), 2, "IR-371: the combo plays two rocket_fire steps (a zero-length combo step with ghosts is the old bug)")
	if fires.size() != 2:
		return
	var st: Array[float] = R3.starts(r.steps)
	var earliest: float = minf(st[fires[0]], st[fires[1]])
	_assert_both_visible(r, a, b, earliest, "Rocket + Rocket (until the first beam)")
	var origins: Array = [r.steps[fires[0]].get("cell", Vector2i(-9, -9)), r.steps[fires[1]].get("cell", Vector2i(-9, -9))]
	origins.sort()
	var own: Array = [a, b]
	own.sort()
	assert_eq(origins, own, "each beam fires from its own Rocket cell (OQ-269, OQ-397 a): %s" % [origins])
	for i in fires:
		var cell: Vector2i = r.steps[i].cell
		var t: float = float(_times(r.steps).swap_end) + 0.002
		while t < st[i] - 0.001:
			assert_eq(PA.pictures_at(r.steps, cell, t, r.before).size(), 1, "t=%.3f: its Rocket picture is on %s until its own beam starts" % [t, cell])
			t += FRAME
			if get_fail_count() > 5:
				return
		assert_eq(PA.pictures_at(r.steps, cell, st[i] + FRAME * 1.01, r.before).size(), 0, "and it is gone within one frame of its own beam starting")


func test_IR182_T2_rocket_plus_firecracker_both_stay_visible_through_the_0_4_s_spin() -> void:
	var a: Vector2i = Vector2i(3, 3)
	var b: Vector2i = Vector2i(4, 3)
	var r: Dictionary = _merged("Rocket + Firecracker", {"R-": [[3, 3]], "YF": [[4, 3]]}, a, b)
	var spin: int = PA.step_index(r.steps, "spin")
	assert_gte(spin, 0, "the spin step exists")
	if spin < 0:
		return
	var st: Array[float] = R3.starts(r.steps)
	_assert_both_visible(r, a, b, st[spin] + float(r.steps[spin].duration), "Rocket + Firecracker (spin)")
	var clear: Array[int] = R3.idx(r.steps, "clear")
	assert_false(clear.is_empty(), "the lines clear pieces")
	if not clear.is_empty():
		assert_gte(st[clear[0]], st[spin] + float(r.steps[spin].duration) - 0.02, "the six lines act at the spin's end, not before")


func test_IR182_T3_crane_plus_firecracker_both_stay_until_the_take_off_and_the_carried_copy_takes_over() -> void:
	var p: Dictionary = PA.crane_firecracker()
	var take: int = PA.step_index(p.steps, "fire", "crane_takeoff")
	assert_gte(take, 0, "the Crane takes off")
	if take < 0:
		return
	var st: Array[float] = R3.starts(p.steps)
	var tm: Dictionary = _times(p.steps)
	assert_lte(st[take] - float(tm.swap_end), 0.05 + EPS + 0.35, "the Crane is in the air soon after the swap")
	_assert_both_visible(p, Vector2i(2, 7), Vector2i(2, 6), st[take], "Crane + Firecracker")
	var carried: int = 0
	for m in PA.moving_at(p.steps, st[take] + 0.05, p.before):
		if String(m.kind) == "firecracker":
			carried += 1
	assert_eq(carried, 1, "from the take-off frame the Firecracker exists once, as the carried copy")
	assert_eq(PA.pictures_at(p.steps, Vector2i(2, 6), st[take] + 0.0001, p.before).size(), 0, "and its cell picture is gone in that frame")


func test_IR182_T4_orb_plus_rocket_the_orb_stays_until_the_first_ball_leaves() -> void:
	var a: Vector2i = Vector2i(4, 4)
	var b: Vector2i = Vector2i(5, 4)
	var r: Dictionary = _merged("Orb + Rocket", {"O": [[4, 4]], "Y|": [[5, 4]], "R": [[1, 1], [7, 1], [1, 7]]}, a, b, true)
	var balls: Array = R3.projectiles(r.steps)
	assert_gte(balls.size(), 3, "three balls")
	if balls.is_empty():
		return
	var first_ball: float = INF
	for p in balls:
		first_ball = minf(first_ball, float(p.at))
	var orb_cell: Vector2i = b   # the Orb was swapped onto (5,4)
	var t: float = float(_times(r.steps).swap_end) + 0.002
	while t < first_ball - 0.001:
		var kinds: Array = PA.keys(PA.pictures_at(r.steps, orb_cell, t, r.before))
		assert_true(kinds.has("orb:"), "t=%.3f: the Orb is visible on its cell while the balls are about to leave (got %s)" % [t, kinds])
		t += FRAME
		if get_fail_count() > 4:
			return


func test_IR182_T5_crane_crane_crane_orb_firecracker_firecracker_and_orb_orb_keep_both_visible_until_the_first_motion() -> void:
	var cases: Array[Dictionary] = [
		{"label": "Crane + Crane", "tokens": {"RC": [[3, 3], [4, 3]]}},
		{"label": "Crane + Jade Orb", "tokens": {"RC": [[3, 3]], "O": [[4, 3]], "R": [[1, 1]]}},
		{"label": "Firecracker + Firecracker", "tokens": {"RF": [[3, 3]], "YF": [[4, 3]]}},
		{"label": "Orb + Orb", "tokens": {"O": [[3, 3], [4, 3]]}},
	]
	for c in cases:
		var a: Vector2i = Vector2i(3, 3)
		var b: Vector2i = Vector2i(4, 3)
		var r: Dictionary = _merged(c.label, c.tokens, a, b)
		var tm: Dictionary = _times(r.steps)
		if float(tm.first) >= 0.0:
			_assert_both_visible(r, a, b, float(tm.first), c.label)
		assert_lte(JM.total(r.steps), 3.0 + EPS, "%s: the 3.0 s cap of IR-171 holds" % c.label)
