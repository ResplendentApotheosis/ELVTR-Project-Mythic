# GUT tests for IR-186 (owner round 9 item 10, 23 Dec 2026; reading OQ-270 default: "clears dew" = "puts dew down"): on a dew board the view shows the dew under every
# converted special, and each newly dewed cell shows its dew appear when the blast, beam, ball or landing reaches it (grow-in at most 0.2 s). PRESENTATION ONLY:
# the events, hits, goal counts and coins equal the logic-only result (R3.check_events in every case).
# NEW API (tests/API_CONTRACT.md section 48.9):
#   the "dew_given" step of source "special" / "match" carries "appear_at" (absolute plan time the dew shows) and "duration" <= 0.2 (the grow-in)
#   PictureTimeline.dew_at(steps: Array, before_dew: Array, t: float) -> Dictionary   {Vector2i: share 0..1} the cells whose dew picture is drawn at t (share = grow-in)
#   PictureTimeline.dew_after_skip(steps: Array, before_dew: Array) -> Array   the dew cells after Skip
#   PictureTimeline.DEW_Z: int   layer order of the dew picture; every piece picture's "z" from pictures_at is larger
# Check: run res://tests/presentation/test_dew_orb_ir186.gd.
extends GutTest

const R3 := preload("res://tests/helpers/round3.gd")
const OR := preload("res://tests/helpers/orb_rocket.gd")
const BB := preload("res://tests/helpers/board_builder.gd")
const PA := preload("res://tests/helpers/picture_api.gd")
const PT: String = "res://src/presentation/picture_timeline.gd"
const NA := preload("res://tests/helpers/new_api.gd")
const FRAME: float = 1.0 / 60.0
const EPS: float = 0.0005


func _need() -> bool:
	if not NA.has_fn(PT, "dew_at") or not NA.has_fn(PT, "dew_after_skip"):
		fail_test("missing API: PictureTimeline.dew_at / dew_after_skip (tests/API_CONTRACT.md section 48.9)")
		return false
	return true


func _dew_at(steps: Array, before: Array, t: float) -> Dictionary:
	return NA.script(PT).call("dew_at", steps, before, t)


## A 9x9 blank board: Orb at (4,4), the partner at (5,4), R only at `rs`, dew under `dew`. Row Rockets are stubbed for every conversion.
func _board(partner: String, rs: Array, dew: Array) -> BoardModel:
	var b: BoardModel = BB.blank()
	b.palette = BB.spread_palette()
	b.moves = 10
	BB.put(b, "O", [[4, 4]])
	BB.put(b, partner, [[5, 4]])
	BB.put(b, "R", rs)
	for c in dew:
		BB.set_dew(b, c.x, c.y)
	OR.stub(b, OR.all_of(OR.ROW))
	return b


func _dew_steps(steps: Array) -> Array:
	var out: Array = []
	for s in steps:
		if s.type == "dew_given":
			out.append(s)
	return out


func _step_of(steps: Array, cell: Vector2i) -> Dictionary:
	for s in _dew_steps(steps):
		if s.cell == cell:
			return s
	return {}


func _logic_dew(board: BoardModel) -> Array:
	var out: Array = BB.dew_cells(board)
	out.sort()
	return out


func _rocket_board_dew() -> Dictionary:
	var dew: Array = [Vector2i(1, 2), Vector2i(6, 2)]
	var rs: Array = [[1, 2], [3, 2], [6, 2]]
	var r: Dictionary = R3.check_events(self, func() -> BoardModel: return _board("R-", rs, dew), R3.swap_move(Vector2i(4, 4), Vector2i(5, 4)), "Orb + Rocket on dew")
	r["dew"] = dew
	return r


# T1: the dew stays drawn under each new special, a bare cell shows none.
func test_IR186_T1_dew_stays_under_the_new_specials_through_the_conversion_and_the_wait() -> void:
	var r: Dictionary = _rocket_board_dew()
	if not _need():
		return
	var steps: Array = r.steps
	var fires: Array[int] = R3.idx(steps, "fire", "rocket_fire")
	assert_gte(fires.size(), 3, "three converted Rockets fire (plus the partner)")
	var st: Array[float] = R3.starts(steps)
	var first_fire: float = INF
	for i in fires:
		first_fire = minf(first_fire, st[i])
	var t: float = 0.0
	while t < first_fire - EPS:
		var shown: Dictionary = _dew_at(steps, r.dew, t)
		assert_true(shown.has(Vector2i(1, 2)), "t=%.3f: dew under (1,2)'s special" % t)
		assert_true(shown.has(Vector2i(6, 2)), "t=%.3f: dew under (6,2)'s special" % t)
		assert_false(shown.has(Vector2i(3, 2)), "t=%.3f: the bare cell (3,2) shows no dew before a blast reaches it" % t)
		t += FRAME
		if get_fail_count() > 4:
			return


# T2: the earlier blast's dew shows under the later special before its own turn.
func test_IR186_T2_the_dew_a_beam_gives_appears_at_the_beams_contact_before_the_next_specials_turn() -> void:
	var r: Dictionary = _rocket_board_dew()
	if not _need():
		return
	var steps: Array = r.steps
	var st: Array[float] = R3.starts(steps)
	var dew: Dictionary = _step_of(steps, Vector2i(3, 2))
	assert_false(dew.is_empty(), "the plan has a dew-appear step on (3,2)")
	if dew.is_empty():
		return
	assert_true(dew.has("appear_at"), "the step names when the dew shows")
	var f1: int = -1
	var f3: int = -1
	for i in R3.idx(steps, "fire", "rocket_fire"):
		if steps[i].get("cell", Vector2i(-9, -9)) == Vector2i(1, 2):
			f1 = i
		if steps[i].get("cell", Vector2i(-9, -9)) == Vector2i(3, 2):
			f3 = i
	assert_true(f1 >= 0 and f3 >= 0, "both Rockets fire")
	if f1 < 0 or f3 < 0:
		return
	var contact: float = st[f1] + 2.0 * float(steps[f1].get("travel", 0.35)) / 9.0
	assert_almost_eq(float(dew.get("appear_at", -1.0)), contact, 0.02, "the dew appears at the beam's contact time s + d / v")
	assert_lt(float(dew.get("appear_at", 9.0)), st[f3], "and before the (3,2) Rocket's own fire step")
	assert_lte(float(dew.get("duration", 9.0)), 0.2 + EPS, "the grow-in is at most 0.2 s")
	assert_eq(_step_of(steps, Vector2i(6, 2)), {}, "(6,2) already had dew: no new dew effect")
	var shown_before: Dictionary = _dew_at(steps, r.dew, float(dew.appear_at) - 0.001)
	assert_false(shown_before.has(Vector2i(3, 2)), "not shown early")
	var shown_after: Dictionary = _dew_at(steps, r.dew, float(dew.appear_at) + 0.21)
	assert_almost_eq(float(shown_after.get(Vector2i(3, 2), 0.0)), 1.0, 0.01, "fully grown 0.2 s later")
	assert_true(_dew_at(steps, r.dew, st[f3] - 0.001).has(Vector2i(3, 2)), "on screen under the later special before its turn")


# T3: a Firecracker blast gives its dew per ring, not at its end.
func test_IR186_T3_firecracker_blast_dew_appears_per_cell_during_the_blast() -> void:
	var dew: Array = [Vector2i(2, 5)]
	var r: Dictionary = R3.check_events(self, func() -> BoardModel: return _board("RF", [[2, 5]], dew), R3.swap_move(Vector2i(4, 4), Vector2i(5, 4)), "Orb + Firecracker on dew")
	if not _need():
		return
	var steps: Array = r.steps
	var given: Array = []
	for e in r.events:
		if e.type == "dew_given":
			given.append(e.cell)
	assert_gt(given.size(), 0, "precondition: the converted Firecracker's start cell has dew, so its blast gives dew")
	assert_eq(_dew_steps(steps).size(), given.size(), "one dew-appear step per dew_given event")
	var st: Array[float] = R3.starts(steps)
	var blast: int = -1
	for i in R3.idx(steps, "fire", "blast"):
		if steps[i].get("cell", Vector2i(-9, -9)) == Vector2i(2, 5):
			blast = i
	assert_gte(blast, 0, "the converted Firecracker blasts")
	if blast < 0:
		return
	var end: float = st[blast] + float(steps[blast].duration)
	var early: int = 0
	for s in _dew_steps(steps):
		var at: float = float(s.get("appear_at", -1.0))
		assert_between(at, st[blast] - EPS, end + EPS, "%s: dew shows during the blast" % s.cell)
		if at < end - 0.03:
			early += 1
	assert_gt(early, 0, "not every dew waits for the blast's end")


# T4: Orb tap, each cell at its own ball landing.
func test_IR186_T4_orb_tap_dew_appears_at_each_balls_landing() -> void:
	var cells: Array = [[0, 0], [2, 1], [7, 1], [1, 3], [7, 5], [0, 7], [5, 8]]
	var dew: Array = [Vector2i(4, 4)]
	var r: Dictionary = R3.check_events(self, func() -> BoardModel:
		var b: BoardModel = BB.blank()
		b.palette = BB.spread_palette()
		b.moves = 10
		BB.put(b, "O", [[4, 4]])
		BB.put(b, "R", cells)
		BB.set_dew(b, 4, 4)
		return b, R3.tap_move(Vector2i(4, 4)), "Orb tap on dew")
	if not _need():
		return
	var given: Array = []
	for e in r.events:
		if e.type == "dew_given":
			given.append(e.cell)
	assert_gt(given.size(), 0, "precondition: the Orb's cleared cells get dew (its cell has dew)")
	var balls: Array = R3.projectiles(r.steps)
	for c in given:
		var s: Dictionary = _step_of(r.steps, c)
		assert_false(s.is_empty(), "dew step for %s" % c)
		var landing: float = -1.0
		for p in balls:
			if p.p.get("to", Vector2i(-9, -9)) == c:
				landing = float(p.end)
		if s.is_empty() or landing < 0.0:
			continue
		assert_almost_eq(float(s.get("appear_at", -1.0)), landing, 0.03, "%s: the dew shows at its ball's landing" % c)
	assert_true(_dew_at(r.steps, dew, 0.0).has(Vector2i(4, 4)), "the Orb's own cell keeps its dew from the start")


# T5: goo that survives takes the hit and no dew.
func test_IR186_T5_a_goo_cell_that_survives_shows_no_dew() -> void:
	var dew: Array = [Vector2i(0, 2)]
	var r: Dictionary = R3.check_events(self, func() -> BoardModel:
		var b: BoardModel = BB.blank()
		b.palette = BB.spread_palette()
		b.moves = 10
		BB.put(b, "R-", [[0, 2]])
		BB.set_dew(b, 0, 2)
		b.set_overlay(5, 2, "OB03", 2)
		return b, R3.tap_move(Vector2i(0, 2)), "Rocket on dew over goo")
	if not _need():
		return
	assert_eq(_step_of(r.steps, Vector2i(5, 2)), {}, "no dew-appear step on the goo cell")
	var end: float = PA.plan_end(r.steps)
	var t: float = 0.0
	while t <= end:
		assert_false(_dew_at(r.steps, dew, t).has(Vector2i(5, 2)), "t=%.3f: no dew picture on the goo cell" % t)
		t += FRAME * 4.0
	var hit: bool = false
	for s in r.steps:
		if s.type == "hit" and s.cell == Vector2i(5, 2):
			hit = true
	assert_true(hit, "the goo shows its hit")


# T6: end state, Skip, layer order.
func test_IR186_T6_dew_pictures_equal_the_logic_board_at_the_end_and_at_skip_and_never_cover_a_special() -> void:
	var r: Dictionary = _rocket_board_dew()
	if not _need():
		return
	var want: Array = _logic_dew(r.board)
	var end: float = PA.plan_end(r.steps)
	var got: Array = (_dew_at(r.steps, r.dew, end + 0.3) as Dictionary).keys()
	got.sort()
	assert_eq(got, want, "dew pictures at the plan's end equal the logic board's dew")
	var skipped: Array = NA.script(PT).call("dew_after_skip", r.steps, r.dew)
	skipped.sort()
	assert_eq(skipped, want, "and at Skip")
	for s in _dew_steps(r.steps):
		assert_true(r.board != null and want.has(s.cell), "every dew step is a cell that has dew at the end (%s)" % s.cell)
	var z: Variant = NA.script(PT).get_script_constant_map().get("DEW_Z")
	assert_true(z != null, "PictureTimeline.DEW_Z exists")
	if z != null:
		var t: float = 0.0
		while t <= end:
			for c in PA.board_at(r.steps, t, r.before):
				for pic in PA.board_at(r.steps, t, r.before)[c]:
					assert_gt(int(pic.get("z", 0)), int(z), "t=%.3f: a piece picture is drawn above the dew" % t)
			t += FRAME * 6.0
			if get_fail_count() > 3:
				return
