# GUT tests for IR-139 (playtest round 3 note A, numbers of round 4): every Jade Orb effect shows one glowing ball from the Orb's cell
# to each tile it affects; each flight lasts exactly 0.25 s with an ease-in on a slight arc; each piece reacts when ITS ball lands (within 0.02 s,
# never before). Presentation only: the events equal a logic-only run.
# Plan fields (tests/API_CONTRACT.md section 42.1): a step holds "projectiles": Array[Dictionary], one per target:
#   {"from": Vector2i, "to": Vector2i, "start": float (s after THAT step starts), "duration": 0.25, "ease": "in", "path": Array[Vector2] (3+ positions, cells)}
# "orb_fire" holds them (Orb + plain, set-off Orb, Hoof Tap); "convert" holds them for Orb + Rocket/Firecracker/Crane; "wave" holds them for Orb + Orb.
# A "clear" step and a "convert" step gain "delays": Array[float] parallel to "cells" = seconds after the step starts when that piece reacts.
# Check: run the GUT suite on res://tests/presentation.
extends GutTest

const R3 := preload("res://tests/helpers/round3.gd")
const P := preload("res://tests/helpers/pace.gd")   # CHANGED 28 Dec 2026 (IR-285): ball 0.25 s is read 0.29 s
const JM := preload("res://tests/helpers/juice_moves.gd")
const EPS: float = 0.0005
const SEVEN_RED: Dictionary = {"R": [[0, 0], [2, 1], [6, 1], [8, 2], [1, 7], [7, 7]]}


func _red_board() -> Dictionary:
	var t: Dictionary = {"O": [[4, 4]], "R": [[5, 4], [0, 0], [2, 1], [6, 1], [8, 2], [1, 7], [7, 7]]}
	return t


func _orb_cell_of(events: Array, type: String) -> Vector2i:
	for e in events:
		if e.type == type:
			return e.cell
	return Vector2i(-1, -1)


## The delay of `cell` in a step that has parallel "cells" and "delays"; -1 when there is none.
func _delay_of(step: Dictionary, cell: Vector2i) -> float:
	var cells: Array = step.get("cells", [])
	var delays: Array = step.get("delays", [])
	var k: int = cells.find(cell)
	if k < 0 or delays.size() != cells.size():
		return -1.0
	return float(delays[k])


func _check_projectile_shape(list: Array[Dictionary], label: String, flight: float = -1.0) -> void:
	if flight < 0.0:
		flight = P.s(0.25)
	for d in list:
		var p: Dictionary = d.p
		assert_almost_eq(float(p.get("duration", 0.0)), flight, 0.002, "%s: every flight lasts exactly %.2f s" % [label, flight])
		assert_eq(p.get("ease", ""), "in", "%s: ease-in (slow start, fast end)" % label)
		var path: Array = p.get("path", [])
		assert_gte(path.size(), 3, "%s: drawn at 3 or more positions" % label)
		if path.size() >= 3:
			assert_eq(path[0], Vector2(p.from), "%s: the path starts at the Orb" % label)
			assert_eq(path[path.size() - 1], Vector2(p.to), "%s: and ends on the target" % label)
			var mid: Vector2 = path[path.size() / 2]
			var off: float = R3.off_line(mid, Vector2(p.from), Vector2(p.to))
			assert_gt(off, 0.0, "%s: the middle position is off the straight line (a slight arc)" % label)
			assert_lte(off, 0.5 + EPS, "%s: but by at most 0.5 cell" % label)


func test_IR139_orb_swapped_with_a_plain_piece_one_projectile_per_cleared_piece() -> void:
	var r: Dictionary = R3.check_events(self, R3.builder(_red_board()), R3.swap_move(Vector2i(4, 4), Vector2i(5, 4)), "orb + red")
	var orb: Vector2i = _orb_cell_of(r.events, "orb_fire")
	var want: Dictionary = R3.set_of(R3.cells_of(r.events, "orb_fire"))
	assert_eq(want.size(), 7, "the logic clears 7 red pieces")
	var list: Array[Dictionary] = R3.projectiles(r.steps)
	assert_eq(list.size(), 7, "7 projectiles, one per cleared piece")
	var got: Dictionary = {}
	for d in list:
		got[d.p.to] = true
		assert_eq(d.p.from, orb, "every projectile leaves the Orb's cell")
	assert_eq(got, want, "the targets are exactly the cells the logic clears (and no other)")
	if list.is_empty():
		return
	_check_projectile_shape(list, "orb + red", P.s(0.22))   # CHANGED 26 Dec 2026 (IR-139 NOTE, IR-219, OQ-306 (e)): a plain Orb fire flies 0.22 s
	var firsts: Array[float] = []
	var lasts: Array[float] = []
	var ats: Array[float] = []
	for d in list:
		firsts.append(d.at)
		lasts.append(d.end)
		ats.append(d.at)
	ats.sort()
	assert_lte(ats.back() - ats.front(), 0.15 + EPS, "launches are spread over at most 0.15 s (CHANGED 26 Dec 2026, IR-219)")
	assert_lte(lasts.max() - firsts.min(), P.s(0.40) + EPS, "the last ball lands at most 0.4 s after the first launch (CHANGED 26 Dec 2026, IR-219)")
	for k in range(1, ats.size()):
		assert_lte(ats[k] - ats[k - 1], 0.03 + EPS, "launches are 0.03 s apart or closer")


func test_IR139_each_piece_clears_at_or_after_its_own_projectile_lands() -> void:
	var r: Dictionary = R3.play(R3.builder(_red_board()), R3.swap_move(Vector2i(4, 4), Vector2i(5, 4)))
	var st: Array[float] = R3.starts(r.steps)
	var list: Array[Dictionary] = R3.projectiles(r.steps)
	assert_false(list.is_empty(), "the plan holds projectiles")
	var checked: int = 0
	for d in list:
		var found: bool = false
		for i in R3.idx(r.steps, "clear"):
			var delay: float = _delay_of(r.steps[i], d.p.to)
			if delay >= 0.0:
				found = true
				checked += 1
				assert_gte(st[i] + delay, d.end - EPS, "the pop of %s never starts before its ball lands" % d.p.to)
				assert_lte(st[i] + delay, d.end + 0.05 + EPS, "and starts within 0.05 s of the landing: %s (CHANGED 26 Dec 2026, IR-219)" % d.p.to)
		assert_true(found, "a clear step names %s with a delay (parallel \"delays\" on the clear step)" % d.p.to)
	assert_eq(checked, list.size())


func test_IR139_no_piece_falls_into_a_cell_before_it_is_empty_and_the_projectiles_land_one_by_one() -> void:   # CHANGED 24 Dec 2026: IR-188 wins over "first fall after the last projectile" (each cell refills right after it is emptied)
	var r: Dictionary = R3.play(R3.builder(_red_board()), R3.swap_move(Vector2i(4, 4), Vector2i(5, 4)))
	var ends: Dictionary = {}
	for d in R3.projectiles(r.steps):
		ends[snappedf(float(d.end), 0.001)] = true
	assert_gt(ends.size(), 1, "the projectiles still land one by one (not all in one frame)")
	assert_false(R3.idx(r.steps, "fall").is_empty())
	var PA2 = load("res://tests/helpers/picture_api.gd")
	var end: float = PA2.plan_end(r.steps)
	var t: float = 0.0
	var bad: int = 0
	while t <= end:
		var board: Dictionary = PA2.board_at(r.steps, t, r.before)
		var shown: Dictionary = {}
		for m in PA2.moving_at(r.steps, t, r.before):
			if String(m.get("id", "")).begins_with("dying:"):
				shown[String(m.id).substr(6).split("@")[0]] = true
		for m in PA2.moving_at(r.steps, t, r.before):
			if String(m.get("id", "")).begins_with("piece:"):
				var key: String = String(m.id).substr(6)
				for c in board:
					if str(c) == key:
						bad += 1
				if shown.has(key):
					bad += 1
		t += 1.0 / 120.0
	assert_eq(bad, 0, "no falling piece is drawn into a cell that still shows a picture")


func test_IR139_orb_plus_rocket_seven_converted_pieces_land_within_0_30_s() -> void:
	var tokens: Dictionary = {"O": [[4, 4]], "R|": [[5, 4]], "R": [[1, 6], [4, 3], [7, 2], [0, 0], [8, 0], [2, 8], [6, 7]]}
	var r: Dictionary = R3.check_events(self, R3.builder(tokens), R3.swap_move(Vector2i(4, 4), Vector2i(5, 4)), "orb + rocket")
	var combo: BoardEvent = (R3.of_type(r.events, "combo") as Array)[0]
	var want: Dictionary = R3.set_of(combo.cells)
	assert_eq(want.size(), 7, "7 pieces convert")
	var list: Array[Dictionary] = R3.projectiles(r.steps)
	assert_eq(list.size(), 7, "7 projectiles")
	var got: Dictionary = {}
	var first: float = INF
	var last: float = 0.0
	var ats: Array[float] = []
	for d in list:
		got[d.p.to] = true
		assert_eq(d.p.from, combo.cell, "from the Orb's cell")
		assert_almost_eq(float(d.p.duration), P.s(0.25), 0.004, "a ball flies 0.25 s x PACE_FACTOR = 0.29 s (IR-285)")
		first = minf(first, d.at)
		last = maxf(last, d.end)
		ats.append(d.at)
	ats.sort()
	assert_eq(got, want, "one projectile to each converted piece")
	_check_projectile_shape(list, "orb + rocket")
	if list.is_empty():
		return
	assert_lte(ats.back() - ats.front(), 0.05 + EPS, "launches are practically together: at most 0.05 s apart")
	assert_lte(last - first, P.s(0.30) + EPS, "all pieces turn within 0.30 s x PACE_FACTOR of the swap (0.25 s flight + 0.05 s spread)")
	assert_lte(JM.longest_idle(r.steps), 0.05 + EPS, "the plan has no gap longer than 0.05 s")
	assert_lte(JM.total(r.steps), 3.0 + EPS)
	# owner round 5: the conversion window ends (last ball landed + 0.3 s pop-in) at most 0.60 s after the swap
	var conv: Array[int] = R3.idx(r.steps, "convert")
	assert_eq(conv.size(), 1, "one convert step")
	if conv.size() == 1:
		var swap_end: float = R3.starts(r.steps)[conv[0]]
		assert_lte(last - swap_end, P.s(0.30) + EPS, "the last ball lands at most 0.30 s x PACE_FACTOR after the swap")
		assert_lte(last + P.s(0.35) - swap_end, P.s(0.65) + EPS, "the last converted special is fully grown at most 0.65 s after the swap (CHANGED 24 Dec 2026, IR-187 (8): growth 0.35 s, was 0.3 s and 0.60 s; question to rules-keeper)")


func test_IR139_a_converted_special_appears_when_its_own_projectile_lands() -> void:
	var tokens: Dictionary = {"O": [[4, 4]], "R|": [[5, 4]], "R": [[1, 6], [4, 3], [7, 2]]}
	var r: Dictionary = R3.play(R3.builder(tokens), R3.swap_move(Vector2i(4, 4), Vector2i(5, 4)))
	var st: Array[float] = R3.starts(r.steps)
	var conv: Array[int] = R3.idx(r.steps, "convert")
	assert_eq(conv.size(), 1)
	if conv.is_empty():
		return
	for d in R3.projectiles(r.steps):
		var delay: float = _delay_of(r.steps[conv[0]], d.p.to)
		assert_gte(delay, 0.0, "the convert step names %s with a delay" % d.p.to)
		assert_almost_eq(st[conv[0]] + delay, float(d.end), 0.02, "the piece at %s pops in when its ball lands (within 0.02 s)" % d.p.to)
		assert_gte(st[conv[0]] + delay, float(d.end) - EPS, "never before")


func test_IR139_orb_plus_firecracker_and_orb_plus_crane_also_project_to_each_converted_piece() -> void:
	for kind in ["RF", "RC"]:
		var tokens: Dictionary = {"O": [[4, 4]], kind: [[5, 4]], "R": [[1, 6], [4, 3], [7, 2], [0, 0]]}
		var r: Dictionary = R3.check_events(self, R3.builder(tokens), R3.swap_move(Vector2i(4, 4), Vector2i(5, 4)), "orb + " + kind)
		var combo: Array = R3.of_type(r.events, "combo")
		var orb_fire: Array = R3.of_type(r.events, "orb_fire")
		var src: BoardEvent = (combo[0] if not combo.is_empty() else orb_fire[0]) as BoardEvent
		var list: Array[Dictionary] = R3.projectiles(r.steps)
		assert_eq(list.size(), src.cells.size(), "%s: one projectile per converted piece" % kind)
		var got: Dictionary = {}
		for d in list:
			got[d.p.to] = true
			assert_eq(d.p.from, src.cell)
		assert_eq(got, R3.set_of(src.cells), "%s: the targets are the converted cells" % kind)
		_check_projectile_shape(list, "orb + " + kind)


func test_IR139_orb_plus_orb_one_projectile_per_cleared_cell_on_the_ring_time() -> void:
	var tokens: Dictionary = {"O": [[4, 4], [5, 4]]}
	var r: Dictionary = R3.check_events(self, R3.builder(tokens), R3.swap_move(Vector2i(4, 4), Vector2i(5, 4)), "orb + orb")
	var waves: Array[int] = R3.idx(r.steps, "wave")
	assert_eq(waves.size(), 1)
	if waves.is_empty():
		return
	var w: Dictionary = r.steps[waves[0]]
	var list: Array[Dictionary] = R3.projectiles(r.steps)
	var got: Dictionary = {}
	for d in list:
		got[d.p.to] = d
		assert_eq(d.p.from, w.origin, "from the Orb's cell")
		assert_almost_eq(float(d.p.duration), P.s(0.25), 0.004, "a ball flies 0.25 s x PACE_FACTOR = 0.29 s (IR-285)")
		var k: int = (w.cells as Array).find(d.p.to)
		assert_gte(k, 0, "%s is a cleared cell" % d.p.to)
		if k >= 0:
			assert_almost_eq(float(d.p.start), float(w.delays[k]), 0.002, "the launch equals the ring delay of %s" % d.p.to)
	var missing: Array = []
	for c in w.cells:
		if c != w.origin and not got.has(c):
			missing.append(c)
	assert_eq(missing.size(), 0, "a projectile to every other cleared cell (missing %d)" % missing.size())
	_check_projectile_shape(list, "orb + orb")
	for d in list:
		assert_lte(float(d.end), 2.8 + AnimationSteps.whirl_seconds(r.steps) + EPS, "the last pop (its ball landing) starts at most 2.8 s after the swap, not counting the 1.35 s whirl (IR-332, OQ-381 g)")
	assert_gt(AnimationSteps.whirl_seconds(r.steps), 1.19, "the Orb + Orb plan holds the IR-332 whirl")
	assert_between(JM.total(r.steps), 0.8 - EPS, 3.0 + EPS, "the wave plan stays 0.8 to 3.0 s (IR-129)")   # JM.total leaves the whirl out (OQ-381 g)


func test_IR139_orb_plus_orb_collected_drop_item_gets_a_projectile_and_a_covered_piece_none() -> void:
	var tokens: Dictionary = {"O": [[4, 4], [4, 5]], "Q": [[7, 7]]}
	var build: Callable = func() -> BoardModel:
		var b: BoardModel = R3.board(tokens)
		b.set_overlay(2, 2, "OB03", 1)
		return b
	var r: Dictionary = R3.check_events(self, build, R3.swap_move(Vector2i(4, 4), Vector2i(4, 5)), "orb + orb + item + moss")
	var allowed: Dictionary = R3.set_of(R3.cleared(r.events))
	for c in R3.cells_of(r.events, "collected"):
		allowed[c] = true
	var got: Dictionary = {}
	for d in R3.projectiles(r.steps):
		got[d.p.to] = true
		assert_true(allowed.has(d.p.to), "no projectile to %s: the logic neither clears nor collects it" % d.p.to)
	assert_true(got.has(Vector2i(7, 7)), "the collected drop item at (7,7) gets a projectile")
	if not allowed.has(Vector2i(2, 2)):
		assert_false(got.has(Vector2i(2, 2)), "a covered piece the Orb leaves alone gets none")


func test_IR139_a_set_off_orb_projects_from_its_own_cell_not_from_the_rocket() -> void:
	var tokens: Dictionary = {"R-": [[0, 4]], "O": [[4, 4]], "R": [[1, 1], [3, 1], [6, 6], [8, 2]]}
	var r: Dictionary = R3.check_events(self, R3.builder(tokens), R3.tap_move(Vector2i(0, 4)), "rocket sets off an orb")
	var orb_fires: Array = R3.of_type(r.events, "orb_fire")
	assert_eq(orb_fires.size(), 1, "the Orb is set off (IR-41)")
	if orb_fires.is_empty():
		return
	var e: BoardEvent = orb_fires[0]
	assert_eq(e.cell, Vector2i(4, 4))
	var list: Array[Dictionary] = R3.projectiles(r.steps)
	assert_eq(list.size(), e.cells.size(), "one projectile per piece the Orb clears")
	for d in list:
		assert_eq(d.p.from, Vector2i(4, 4), "from the Orb's lifted cell")
		assert_ne(d.p.from, Vector2i(0, 4), "not from the Rocket")


func test_IR139_hoof_tap_on_an_orb_projects_too() -> void:
	var tokens: Dictionary = {"O": [[4, 4]], "R": [[1, 1], [3, 1], [6, 6], [8, 2], [2, 7]]}
	var r: Dictionary = R3.check_events(self, R3.builder(tokens), R3.hoof_move(Vector2i(4, 4)), "hoof tap on an orb")
	var orb_fires: Array = R3.of_type(r.events, "orb_fire")
	assert_eq(orb_fires.size(), 1)
	if orb_fires.is_empty():
		return
	var e: BoardEvent = orb_fires[0]
	var list: Array[Dictionary] = R3.projectiles(r.steps)
	assert_eq(list.size(), e.cells.size())
	for d in list:
		assert_eq(d.p.from, e.cell)
	var ats: Array[float] = []
	for d in list:
		ats.append(d.at)
	assert_false(ats.is_empty(), "the Orb projects (at least one projectile)")
	if not ats.is_empty():
		ats.sort()
		assert_lte(ats.back() - ats.front(), 0.15 + EPS, "launches spread at most 0.15 s (CHANGED 26 Dec 2026, IR-219)")


func test_IR139_an_orb_with_nothing_to_hit_has_no_projectile_and_no_error() -> void:
	var build: Callable = func() -> BoardModel:
		var b: BoardModel = R3.board({"O": [[0, 0]], "R": [[1, 0], [2, 0]]}, 3, 1)
		b.set_overlay(1, 0, "OB03", 1)
		b.set_overlay(2, 0, "OB03", 1)
		return b
	var r: Dictionary = R3.play(build, R3.tap_move(Vector2i(0, 0)))
	var want: int = 0
	for e in R3.of_type(r.events, "orb_fire"):
		want += (e as BoardEvent).cells.size()
	assert_eq(R3.projectiles(r.steps).size(), want, "projectiles equal the logic's targets (none to a covered piece)")


func test_IR139_every_way_to_set_off_an_orb_gives_one_0_22_s_ball_per_target_from_the_orb() -> void:
	var reds: Array = [[1, 1], [3, 1], [6, 6], [8, 2], [2, 7]]
	var cases: Array = []
	cases.append(["tap", R3.builder({"O": [[4, 4]], "R": reds}), R3.tap_move(Vector2i(4, 4))])
	cases.append(["firecracker blast", R3.builder({"RF": [[3, 4]], "O": [[4, 4]], "R": reds}), R3.tap_move(Vector2i(3, 4))])
	cases.append(["rocket line", R3.builder({"R-": [[0, 4]], "O": [[4, 4]], "R": reds}), R3.tap_move(Vector2i(0, 4))])
	cases.append(["hoof tap", R3.builder({"O": [[4, 4]], "R": reds}), R3.hoof_move(Vector2i(4, 4))])
	for c in cases:
		var r: Dictionary = R3.check_events(self, c[1], c[2], String(c[0]))
		var fires: Array = R3.of_type(r.events, "orb_fire")
		assert_eq(fires.size(), 1, "%s: the Orb fires once" % c[0])
		if fires.is_empty():
			continue
		var e: BoardEvent = fires[0]
		var list: Array[Dictionary] = R3.projectiles(r.steps)
		assert_eq(list.size(), e.cells.size(), "%s: one ball per target" % c[0])
		for d in list:
			assert_eq(d.p.from, e.cell, "%s: from the Orb's cell" % c[0])
		_check_projectile_shape(list, String(c[0]), P.s(0.22))   # CHANGED 26 Dec 2026 (IR-139 NOTE test 2): each plain Orb fire projectile lasts 0.22 s
		var ats: Array[float] = []
		for d in list:
			ats.append(d.at)
		ats.sort()
		if not ats.is_empty():
			assert_lte(ats.back() - ats.front(), 0.15 + EPS, "%s: launches spread at most 0.15 s (CHANGED 26 Dec 2026, IR-219)" % c[0])
