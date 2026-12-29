# GUT tests for IR-181 (owner round 9 item 6, 23 Dec 2026; reading PROVISIONAL, OQ-264): a special in a blast's path is knocked away at the moment of contact and then flies; it never sits,
# gets hit, and then flies. Reading in use: the existing reaction (hop of IR-142 / hop-and-flap of IR-151) IS the knock; what must not exist is a still frame on the cell, a clear / pop / flash on it,
# or a start later than contact. PRESENTATION ONLY: R3.check_events in every case (events, board, hits, goals, coins equal the logic-only run).
# NEW API (tests/API_CONTRACT.md section 48.6): the "special_bounce" and "crane_react" steps of a SET-OFF special carry "knock": true and "contact": <absolute contact time c>
#   (= the step's "start", within 1/60 s of IR-169's contact time); no step of type "clear" / "pop" / "hit_flash" / "flash" lists that special's cell unless in its "lifted" list.
# Check: run res://tests/presentation/test_hit_specials_ir181.gd.
extends GutTest

const P := preload("res://tests/helpers/pace.gd")   # CHANGED 28 Dec 2026 (IR-285, IR-290): take-off at contact + 0.40 s
const R3 := preload("res://tests/helpers/round3.gd")
const R8 := preload("res://tests/helpers/round8.gd")
const RW := preload("res://tests/helpers/rocket_wait.gd")
const PA := preload("res://tests/helpers/picture_api.gd")
const BB := preload("res://tests/helpers/board_builder.gd")
const FRAME: float = 1.0 / 60.0
const TOL: float = 0.015
const HIT_TYPES: Array[String] = ["clear", "pop", "hit_flash", "flash"]


## The special's cell is never in a hit-type step (unless lifted), the knock step is marked and starts at contact, and the special is on screen exactly once in every frame from contact to its fire.
func _check_knock(r: Dictionary, cell: Vector2i, knock_i: int, c: float, fire_start: float, label: String) -> void:
	var steps: Array = r.steps
	assert_gte(knock_i, 0, "%s: a knock step exists" % label)
	if knock_i < 0:
		return
	var k: Dictionary = steps[knock_i]
	assert_true(bool(k.get("knock", false)), "%s: the reaction step is marked \"knock\"" % label)
	assert_almost_eq(float(k.get("contact", -1.0)), c, TOL, "%s: it names its contact time" % label)
	assert_lte(absf(float(k.start) - c), FRAME + 0.001, "%s: the knock starts in the contact frame" % label)
	assert_gt(float(k.duration), 0.0, "%s: the knock moves (never a still frame)" % label)
	for s in steps:
		if HIT_TYPES.has(String(s.type)):
			var listed: Array = s.get("cells", [])
			if s.has("cell"):
				listed = listed + [s.cell]
			if listed.has(cell):
				assert_true((s.get("lifted", []) as Array).has(cell), "%s: a %s step on the special's cell %s that does not lift it (a hit effect)" % [label, s.type, cell])
	var t: float = c + 0.001
	while t < fire_start - 0.001:
		var standing: Array = PA.pictures_at(steps, cell, t, r.before)
		for pic in standing:
			assert_gte(float(pic.get("scale", 1.0)), 0.95, "%s t=%.3f: the special is never shrunk like a cleared piece" % [label, t])
		var moving: int = 0
		for m in PA.moving_at(steps, t, r.before):
			if String(m.kind) == String(r.before[cell].kind):
				moving += 1
		assert_eq(standing.size() + moving, 1, "%s t=%.3f: shown exactly once, never gone and never twice" % [label, t])
		t += FRAME
		if get_fail_count() > 5:
			return


func test_IR181_T1_a_row_rocket_beam_over_a_crane_knocks_it_at_contact_and_it_takes_off_0_35_s_later() -> void:
	var r: Dictionary = R3.check_events(self, R3.builder({"R-": [[0, 4]], "RC": [[6, 4]]}), R3.tap_move(Vector2i(0, 4)), "Rocket beam over a Crane")
	var steps: Array = r.steps
	var st: Array[float] = R3.starts(steps)
	var fire: int = R3.idx(steps, "fire", "rocket_fire")[0]
	var c: float = st[fire] + 6.0 * float(steps[fire].get("travel", 0.35)) / 9.0
	var react: Array[int] = R3.idx(steps, "crane_react")
	var off: Array[int] = R3.idx(steps, "fire", "crane_takeoff")
	assert_eq(react.size(), 1)
	assert_eq(off.size(), 1)
	if react.is_empty() or off.is_empty():
		return
	_check_knock(r, Vector2i(6, 4), react[0], c, st[off[0]], "Crane in a Rocket line")
	assert_almost_eq(st[off[0]], c + P.s(0.35), 0.02, "take-off at contact + 0.40 s with no pause (IR-285, IR-290)")
	assert_gt(float(steps[react[0]].hop_px), 0.0, "it hops")
	assert_gt(float(steps[react[0]].flap_time), 0.0, "and flaps before the flight")


func test_IR181_T2_a_firecracker_blast_over_a_rocket_hops_it_at_contact_and_its_beam_starts_0_12_s_later() -> void:
	var r: Dictionary = R3.check_events(self, R3.builder({"RF": [[3, 3]], "Y-": [[2, 2]]}), R3.tap_move(Vector2i(3, 3)), "blast over a Rocket")
	var steps: Array = r.steps
	var st: Array[float] = R3.starts(steps)
	var blast: int = R3.idx(steps, "fire", "blast")[0]
	var hop: int = R8.step_at(steps, "special_bounce", "", Vector2i(2, 2))
	var fire: int = R8.step_at(steps, "fire", "rocket_fire", Vector2i(2, 2))
	assert_true(hop >= 0 and fire >= 0, "hop and beam exist")
	if hop < 0 or fire < 0:
		return
	_check_knock(r, Vector2i(2, 2), hop, st[blast], st[fire], "Rocket in a blast")
	# IR-169 (7): a set-off Rocket waits for every beam piece falling into its line earlier in the plan list, so the beam starts at RW's expected time (never before c + 0.12 s).
	var a: Dictionary = RW.analyze(steps, fire)
	assert_false((a.waiting as Array).is_empty(), "this board is a wait case: a piece falling into the beam line is unlanded at c + 0.12 s")
	assert_gte(st[fire], st[blast] + 0.12 - 0.0005, "its beam never starts before c + 0.12 s")
	assert_almost_eq(st[fire], float(a.expected), FRAME + 0.0005, "its beam starts at the IR-169 (7) expected time (%s waiting piece(s))" % (a.waiting as Array).size())


func test_IR181_T3_a_crane_landing_on_a_firecracker_knocks_it_at_the_landing_then_it_fires() -> void:
	var build: Callable = func() -> BoardModel:
		var b: BoardModel = BB.blank(4, 4, 8)
		b.palette = BB.spread_palette()
		BB.put(b, "YF", [[3, 3]])
		BB.put(b, "RC", [[0, 0]])
		return b
	var r: Dictionary = R3.check_events(self, build, R3.tap_move(Vector2i(0, 0)), "Crane lands on a Firecracker")
	var steps: Array = r.steps
	var st: Array[float] = R3.starts(steps)
	var landing: Array[int] = R3.idx(steps, "fire", "crane_landing")
	var hop: int = R8.step_at(steps, "special_bounce", "", Vector2i(3, 3))
	var blast: int = R8.step_at(steps, "fire", "blast", Vector2i(3, 3))
	assert_true(not landing.is_empty() and hop >= 0 and blast >= 0, "landing, hop and blast exist")
	if landing.is_empty() or hop < 0 or blast < 0:
		return
	_check_knock(r, Vector2i(3, 3), hop, st[landing[0]], st[blast], "Firecracker under a Crane landing")


func test_IR181_T4_a_fragment_or_drop_item_in_the_path_is_not_knocked_it_stays() -> void:
	var r: Dictionary = R3.check_events(self, R3.builder({"R-": [[0, 4]], "Q": [[5, 4]]}), R3.tap_move(Vector2i(0, 4)), "Rocket beam over a fragment")
	assert_eq(R3.idx(r.steps, "special_bounce").size(), 0, "a fragment is never set off, so it does not hop")
	assert_eq(R3.idx(r.steps, "crane_react").size(), 0)
	var t: float = 0.0
	var end: float = PA.plan_end(r.steps)
	while t <= end:
		assert_eq(PA.pictures_at(r.steps, Vector2i(5, 4), t, r.before).size(), 1, "t=%.3f: the fragment stays on its cell" % t)
		t += FRAME * 4.0
		if get_fail_count() > 3:
			return
