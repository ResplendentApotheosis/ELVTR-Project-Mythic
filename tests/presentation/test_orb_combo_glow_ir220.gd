# GUT tests for IR-220 (26 Dec 2026, plan P1c, finding 4): in Orb + Orb and in Orb + Rocket / Firecracker / Crane (and Crane + Orb) each Orb glows (state "orb_glow")
# from the swap's end until its first ball or ring, every cleared or converted piece shows its cause (ball, ring or wave), and each Orb's picture is the last to go.
# PRESENTATION ONLY. PROVISIONAL: OQ-306 (g) (Orb removal after the last launch / last pop start).
# NEW API (tests/API_CONTRACT.md section 55): PictureTimeline.all_pictures_at (state, layer).
# Check: run res://tests/presentation/test_orb_combo_glow_ir220.gd
extends GutTest

const SF := preload("res://tests/helpers/specials_frames.gd")
const R3 := preload("res://tests/helpers/round3.gd")
const JM := preload("res://tests/helpers/juice_moves.gd")
const EPS: float = 0.0005
const A: Vector2i = Vector2i(4, 4)
const B: Vector2i = Vector2i(5, 4)


func _orb_orb(extra: Dictionary = {}) -> Dictionary:
	var tokens: Dictionary = {"O": [[4, 4], [5, 4]]}
	for k in extra:
		tokens[k] = extra[k]
	return R3.check_events(self, R3.builder(tokens), R3.swap_move(A, B), "orb + orb")


# ---------------------------------------------------------------- 1
func test_IR220_T1_orb_plus_orb_both_orbs_glow_from_the_swaps_end_every_cell_has_a_ball_and_the_orbs_leave_last() -> void:
	var r: Dictionary = _orb_orb()
	if not SF.need_plan(self, "all_pictures_at"):
		return
	var frames: Array[Dictionary] = SF.plan_frames(r.steps, r.before)
	var wi: int = R3.idx(r.steps, "wave")[0]
	var w: Dictionary = r.steps[wi]
	var st: Array[float] = R3.starts(r.steps)
	var swap_end: float = SF.step_end(r.steps, "swap")
	var first_ring: float = st[wi]
	for p in w.projectiles:
		first_ring = minf(first_ring, st[wi] + float(p.start))
	for f in frames:
		if float(f.t) < swap_end + SF.EPS or float(f.t) >= first_ring - SF.EPS:
			continue
		var orbs: Array[Dictionary] = SF.seen(f.pics, "orb")
		assert_eq(orbs.size(), 2, "t=%.3f: both Orbs are on screen from the swap's end to the first ring" % float(f.t))
		for p in orbs:
			assert_eq(String(p.get("state", "")), SF.GLOW, "t=%.3f: each Orb is in the glow state" % float(f.t))
		if get_fail_count() > 5:
			return
	# a ball per cleared cell (but the origin) and its pop at the landing, at most 0.05 s after
	var by_cell: Dictionary = {}
	for p in w.projectiles:
		by_cell[p.to] = p
	var last_pop_start: float = 0.0
	for k in range(w.cells.size()):
		var c: Vector2i = w.cells[k]
		if c == w.origin:
			continue
		assert_true(by_cell.has(c), "cell %s has a ball" % c)
		if not by_cell.has(c):
			continue
		var landing: float = float(by_cell[c].start) + float(by_cell[c].duration)
		var pop: float = float(w.pop_delays[k])
		assert_gte(pop, landing - SF.EPS, "the pop of %s is not before its ball lands" % c)
		assert_lte(pop, landing + 0.05 + SF.EPS, "and at most 0.05 s after it (%s)" % c)
		last_pop_start = maxf(last_pop_start, st[wi] + pop)
	var gone: float = SF.gone_at(frames, "orb")
	assert_lt(gone, INF, "the Orbs are removed")
	assert_gte(gone, last_pop_start - SF.EPS, "PROVISIONAL OQ-306 (g): both Orb pictures are removed at or after the last pop's start (gone %.3f, last pop %.3f)" % [gone, last_pop_start])
	assert_between(JM.total(r.steps), 0.8 - EPS, 3.0 + EPS, "the plan is 0.8 to 3.0 s (IR-129)")


# ---------------------------------------------------------------- 2
func test_IR220_T2_orb_plus_orb_with_a_rocket_and_a_crane_on_the_board_they_are_cleared_by_their_cells_pop_without_firing() -> void:
	var r: Dictionary = _orb_orb({"R-": [[1, 1]], "GC": [[7, 7]]})
	for e in r.events:
		assert_false(["rocket_fire", "crane_takeoff", "crane_landing", "blast"].has(e.type), "no %s event: other specials are cleared without firing" % e.type)
	for i in range(r.steps.size()):
		var s: Dictionary = r.steps[i]
		if s.type == "fire":
			assert_false(["rocket_fire", "crane_takeoff", "crane_landing", "blast"].has(String(s.get("name", ""))), "no fire step '%s'" % String(s.get("name", "")))
	if not SF.need_plan(self, "all_pictures_at"):
		return
	var frames: Array[Dictionary] = SF.plan_frames(r.steps, r.before)
	var wi: int = R3.idx(r.steps, "wave")[0]
	var w: Dictionary = r.steps[wi]
	var st: Array[float] = R3.starts(r.steps)
	for pair in [[Vector2i(1, 1), "rocket_row"], [Vector2i(7, 7), "crane"]]:
		var k: int = (w.cells as Array).find(pair[0])
		assert_gte(k, 0, "%s is cleared by the wave" % str(pair[0]))
		if k < 0:
			continue
		var pop: float = st[wi] + float(w.pop_delays[k])
		for f in frames:
			var here: Array = []
			for p in SF.seen(f.pics, String(pair[1])):
				if Vector2i(roundi((p.cell as Vector2).x), roundi((p.cell as Vector2).y)) == pair[0]:
					here.append(p)
			if float(f.t) < pop - SF.EPS:
				assert_false(here.is_empty(), "%s: still standing at t=%.3f, before its cell's pop starts" % [str(pair[1]), float(f.t)])
			assert_ne(String(here[0].layer) if not here.is_empty() else "", "flying", "a pop of a special has no flight picture")
			if get_fail_count() > 6:
				return


# ---------------------------------------------------------------- 3
func _converted_plan(kind: String) -> Dictionary:
	var tokens: Dictionary = {"O": [[4, 4]], kind: [[5, 4]], "R": [[1, 6], [4, 3], [7, 2]]}
	return R3.check_events(self, R3.builder(tokens), R3.swap_move(A, B), "orb + " + kind)


func _check_convert(r: Dictionary, keep_kind: String, label: String) -> void:
	if not SF.need_plan(self, "all_pictures_at"):
		return
	var frames: Array[Dictionary] = SF.plan_frames(r.steps, r.before)
	var balls: Array[Dictionary] = R3.projectiles(r.steps)
	assert_eq(balls.size(), 3, "%s: one ball per converted piece" % label)
	if balls.is_empty():
		return
	var first: float = INF
	var last_launch: float = 0.0
	for b in balls:
		first = minf(first, float(b.at))
		last_launch = maxf(last_launch, float(b.at))
	var swap_end: float = SF.step_end(r.steps, "swap")
	var problem: String = SF.glow_problem(frames, "orb", swap_end, first)
	assert_eq(problem, "", "%s: the Orb glows from the swap's end to its first ball: %s" % [label, problem])
	var gone: float = SF.gone_at(frames, "orb")
	assert_gte(gone, last_launch - SF.EPS, "%s: PROVISIONAL OQ-306 (g): the Orb is removed at or after its last ball's launch (gone %.3f, last launch %.3f)" % [label, gone, last_launch])
	var worst: float = SF.longest_without(frames, keep_kind, swap_end, last_launch)
	assert_lte(worst, 0.05, "%s: the swapped %s stays visible until the Orb's last ball has launched (absent %.3f s)" % [label, keep_kind, worst])


func test_IR220_T3_orb_plus_rocket_the_orb_glows_to_its_first_ball_and_the_swapped_rocket_stays_to_the_last_launch() -> void:
	_check_convert(_converted_plan("R|"), "rocket_col", "Orb + Rocket")


func test_IR220_T3_orb_plus_firecracker_the_orb_glows_to_its_first_ball_and_the_swapped_firecracker_stays() -> void:
	_check_convert(_converted_plan("RF"), "firecracker", "Orb + Firecracker")


# ---------------------------------------------------------------- 4
func test_IR220_T4_crane_plus_orb_same_as_orb_plus_rocket_and_the_swapped_crane_has_no_gap() -> void:
	var r: Dictionary = _converted_plan("RC")
	_check_convert(r, "crane", "Crane + Orb")


# ---------------------------------------------------------------- 5
func test_IR220_T5_events_board_and_coins_equal_the_logic_only_result() -> void:
	for kind in ["R|", "RF", "RC"]:
		var r: Dictionary = _converted_plan(kind)
		assert_lte(JM.total(r.steps), 3.0 + EPS, "%s: the plan ends by 3.0 s" % kind)
	var r2: Dictionary = _orb_orb()
	assert_lte(JM.total(r2.steps), 3.0 + EPS)
