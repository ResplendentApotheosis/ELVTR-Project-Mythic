# GUT tests for IR-171 (owner round 8 item 5; floors PROVISIONAL, OQ-256): each chain step lasts at most 0.4 s from its start to the start of the step that depends on it, a whole
# move at most 3.0 s with Skip; a plan over 3.0 s is compressed uniformly by 3.0 / T down to floors, the rest become instant snaps at 3.0 s in event order. REPLACES the old
# "3.0 s target, 5.0 s hard maximum" (IR-128, IR-132, IR-151). Events, boards and coins are the logic-only result.
# NEW API (tests/API_CONTRACT.md section 47.5):
#   a plan step may carry "depends_on": int (the plan index of the step whose result it directly follows: a clear -> its fall, a fall -> the cascade's next clear,
#     a beam/blast contact -> the set-off special's hop/react/fire, a take-off -> its landing, an Orb ball -> its target's reaction). The link = start(step) - start(depends_on).
#   AnimationSteps.STEP_FLOORS: Dictionary   one table: "default" 0.12, "crane_react" 0.35, "crane_takeoff" 0.40 (a "fire" step uses its name as key; other steps their type); "snap" 0.0
#   AnimationSteps.compress_plan(steps: Array[Dictionary], cap: float = 3.0, floors: Dictionary = STEP_FLOORS) -> Array[Dictionary]
#     over cap: every duration and every "at" start offset times cap / T except a step at its floor (a Crane reaction keeps hop_time 0.2 and flap_time 0.15); steps that cannot finish by
#     the cap get "snap": true, "duration": 0.0, "at": cap, keep their plan order; nothing dropped or merged. build() already applies it.
#   Jade Orb + Jade Orb wave (IR-129): exempt from the 0.4 s link cap, not from the 3.0 s cap.
# Check: run the GUT suite on res://tests/presentation.
extends GutTest

const R3 := preload("res://tests/helpers/round3.gd")
const R8 := preload("res://tests/helpers/round8.gd")
const JM := preload("res://tests/helpers/juice_moves.gd")
const BB := preload("res://tests/helpers/board_builder.gd")
const NA := preload("res://tests/helpers/new_api.gd")
const P := preload("res://tests/helpers/pace.gd")   # CHANGED 28 Dec 2026 (IR-285, OQ-365 (a) default A): chain-step cap 0.46 s, move cap 3.45 s, floors 0.40 / 0.46 s
const AS_PATH: String = "res://src/presentation/animation_steps.gd"
const EPS: float = 0.0005


func _plain(n: int, duration: float) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i in range(n):
		out.append({"type": "pop", "n": i, "duration": duration})
	return out


func _compress(steps: Array[Dictionary], cap: float = 3.0, floors: Variant = null) -> Array[Dictionary]:
	if not NA.has_fn(AS_PATH, "compress_plan"):
		fail_test("missing API: AnimationSteps.compress_plan (tests/API_CONTRACT.md section 47.5)")
		return []
	var out: Array[Dictionary] = []
	var r: Variant = NA.script(AS_PATH).call("compress_plan", steps, cap) if floors == null else NA.script(AS_PATH).call("compress_plan", steps, cap, floors)
	out.assign(r)
	return out


func _check_plan(r: Dictionary, label: String) -> void:
	assert_lte(JM.total(r.steps), P.s(3.0) + EPS, "%s: the whole move is at most 3.45 s (3.0 s x PACE_FACTOR)" % label)
	for l in R8.links(r.steps):
		assert_lte(float(l.link), P.s(0.4) + EPS, "%s: link %s %s (step %d after %d) is at most 0.46 s" % [label, l.type, l.name, l.i, l.from])
		assert_gte(float(l.link), -EPS, "%s: a step never starts before the step it depends on" % label)


func test_IR171_a_four_special_chain_has_every_link_at_most_0_4_s_and_ends_by_3_s() -> void:
	var tokens: Dictionary = {"RF": [[4, 4]], "R-": [[3, 3]], "RC": [[7, 3]], "YF": [[1, 7]]}
	var build: Callable = func() -> BoardModel:
		var b: BoardModel = R3.board(tokens)
		b.add_content("OB02", 1, 8, 1)   # the Crane's target, next to the last Firecracker
		b.goals = ["OB02"]
		return b
	var r: Dictionary = R3.check_events(self, build, R3.tap_move(Vector2i(4, 4)), "Firecracker -> Rocket -> Crane -> Firecracker")
	_check_plan(r, "chain")
	assert_gte(R8.links(r.steps).size(), 4, "the plan names its direct links (depends_on) for at least four steps of this chain")
	var off: Array[int] = R3.idx(r.steps, "fire", "crane_takeoff")
	assert_false(off.is_empty(), "the Crane flies")
	if not off.is_empty():
		var react: Array[int] = R3.idx(r.steps, "crane_react")
		assert_almost_eq(float(r.steps[react[0]].hop_time) + float(r.steps[react[0]].flap_time), P.s(0.35), 0.004, "the Crane reaction is still 0.40 s (IR-285)")
		assert_almost_eq(float(r.steps[off[0]].duration), P.s(0.40), 0.003, "the arc is shortened to the 0.46 s the link cap allows (IR-132 minimum x PACE_FACTOR)")


func test_IR171_a_long_cascade_has_every_link_at_most_0_4_s() -> void:
	var make: Callable = func() -> BoardModel:
		return LevelLoader.load_file("res://levels/level_003.json", {"seed": 8}).board   # CHANGED 25 Dec 2026: level 10 now carries a cart that step 3 reworks; found by scanning level 3: swap (3,6)-(4,6) cascades 12 times
	var r: Dictionary = R3.check_events(self, make, R3.swap_move(Vector2i(3, 6), Vector2i(4, 6)), "level 3 seed 8 cascade")
	var falls: int = R3.of_type(r.events, "fall").size()
	assert_gte(falls, 6, "precondition: a cascade of at least 6 steps (%d falls)" % falls)
	_check_plan(r, "cascade")
	assert_gte(R8.links(r.steps).size(), 6, "pop -> fall -> next pop links are named")


func test_IR171_a_plan_of_4_2_s_is_compressed_by_3_over_4_2_and_ends_by_3_s_keeping_the_crane_reaction() -> void:
	var steps: Array[Dictionary] = _plain(7, 0.6)   # 7 x 0.6 = 4.2 s
	steps.append({"type": "crane_react", "cell": Vector2i(4, 4), "start": 0.5, "at": 0.5, "blocks": false, "lead": 0.0, "hop_time": 0.2, "flap_time": 0.15, "duration": 0.35, "take_off": 0.85})
	var packed: Array[Dictionary] = _compress(steps)
	if packed.is_empty():
		return
	var k: float = 3.0 / 4.2
	var st: Array[float] = AnimationSteps.start_times(packed)
	for i in range(7):
		assert_almost_eq(float(packed[i].duration), 0.6 * k, 0.01, "step %d: duration x 3.0 / 4.2" % i)
		assert_almost_eq(st[i], 0.6 * k * float(i), 0.01, "step %d: start offset x 3.0 / 4.2" % i)
		assert_gte(float(packed[i].duration), 0.12 - EPS, "no step shorter than 0.12 s")
	assert_almost_eq(float(packed[7].duration), 0.35, EPS, "the Crane reaction is never compressed")
	assert_almost_eq(float(packed[7].hop_time) + float(packed[7].flap_time), 0.35, EPS)
	assert_almost_eq(st[7], 0.5 * k, 0.01, "but its start offset follows the compression")
	assert_lte(AnimationSteps.total_duration(packed), 3.0 + EPS, "the plan ends by 3.0 s")
	assert_gt(AnimationSteps.total_duration(packed), 3.0 - 0.02, "and uses it (uniform compression, not more)")
	assert_eq(packed.size(), steps.size(), "nothing dropped")


func test_IR171_beyond_the_floors_the_unfinished_steps_snap_at_3_s_in_event_order() -> void:
	var steps: Array[Dictionary] = _plain(40, 0.5)   # 20 s; at the 0.12 s floor 40 steps still need 4.8 s
	var packed: Array[Dictionary] = _compress(steps)
	if packed.is_empty():
		return
	assert_eq(packed.size(), 40, "nothing dropped or merged")
	var st: Array[float] = AnimationSteps.start_times(packed)
	var snaps: int = 0
	var seen_snap: bool = false
	for i in range(packed.size()):
		assert_eq(int(packed[i].n), i, "plan order is event order")
		if bool(packed[i].get("snap", false)):
			snaps += 1
			seen_snap = true
			assert_almost_eq(st[i], 3.0, 0.001, "step %d snaps at 3.0 s" % i)
			assert_eq(float(packed[i].duration), 0.0, "a snap has no duration")
		else:
			assert_false(seen_snap, "no animated step after a snapped one")
			assert_lte(st[i] + float(packed[i].duration), 3.0 + EPS, "step %d finishes by 3.0 s" % i)
			assert_gte(float(packed[i].duration), 0.12 - EPS, "step %d is not under its floor" % i)
	assert_gte(snaps, 14, "the steps that cannot finish become snaps")
	assert_lte(AnimationSteps.total_duration(packed), 3.0 + EPS)
	var cranes: Array[Dictionary] = []
	for i in range(12):
		cranes.append({"type": "fire", "name": "crane_takeoff", "n": i, "duration": 0.5, "from": Vector2i(i % 9, 0), "to": Vector2i(i % 9, 8)})
	var flights: Array[Dictionary] = _compress(cranes)
	if not flights.is_empty():
		assert_eq(flights.size(), 12, "12 Cranes: every flight stays in the plan")
		for i in range(12):
			assert_eq(int(flights[i].n), i, "in event order")
			assert_true(bool(flights[i].get("snap", false)) or float(flights[i].duration) >= P.s(0.40) - EPS, "a flight is a snap or at least 0.46 s, never in between")


func test_IR171_the_orb_orb_wave_is_exempt_from_the_step_cap_but_not_from_3_s() -> void:
	var r: Dictionary = JM.run("orb_orb")
	assert_eq(JM.of_type(r.steps, "wave").size(), 1, "one wave step")
	assert_between(JM.total(r.steps), 0.8 - EPS, P.s(3.0) + EPS, "the wave lasts 0.8 to 3.45 s")
	for s in JM.of_type(r.steps, "wave"):
		assert_gte(float(s.duration), 0.8 - EPS, "not cut below 0.8 s by the 0.4 s step cap")


func test_IR171_step_floors_is_one_table_and_changing_it_changes_the_result() -> void:
	var consts: Dictionary = (load(AS_PATH) as GDScript).get_script_constant_map()
	assert_true(consts.has("STEP_FLOORS"), "AnimationSteps.STEP_FLOORS exists")
	if not consts.has("STEP_FLOORS"):
		return
	var floors: Dictionary = consts["STEP_FLOORS"]
	assert_almost_eq(float(floors.get("default", -1.0)), 0.12, EPS, "default floor 0.12 s")
	assert_almost_eq(float(floors.get("crane_react", -1.0)), P.s(0.35), 0.006, "the Crane reaction is never compressed")
	assert_almost_eq(float(floors.get("crane_takeoff", -1.0)), P.s(0.40), 0.006, "a Crane flight is never under 0.46 s")
	assert_almost_eq(float(floors.get("snap", -1.0)), 0.0, EPS, "snaps have no floor")
	var base: Array[Dictionary] = _plain(20, 0.3)   # 6.0 s, x 0.5 = 0.15 each
	var a: Array[Dictionary] = _compress(base, 3.0, floors)
	var raised: Dictionary = floors.duplicate()
	raised["default"] = 0.2
	var b: Array[Dictionary] = _compress(base, 3.0, raised)
	if a.is_empty() or b.is_empty():
		return
	assert_almost_eq(float(a[0].duration), 0.15, 0.01, "with the default floor the uniform factor 0.5 holds")
	assert_almost_eq(float(b[0].duration), 0.2, 0.01, "with a floor of 0.2 the first step is held at 0.2")
	var snaps: int = 0
	for s in b:
		if bool(s.get("snap", false)):
			snaps += 1
	assert_gt(snaps, 0, "20 steps of 0.2 s no longer fit 3.0 s: the table is the only place that decides")
	var source: String = FileAccess.get_file_as_string(AS_PATH)
	assert_eq(source.count("const STEP_FLOORS"), 1, "defined once")
	assert_false(source.contains("5.0 s hard"), "the old 5.0 s hard maximum no longer appears in the plan code")


func test_IR171_two_hundred_seeded_moves_of_every_kind_never_pass_3_s_or_0_4_s_per_link() -> void:
	var worst_total: float = 0.0
	var worst_link: float = 0.0
	for sd in range(1, 201):
		var c: Dictionary = R8.fuzz_case(sd)
		var r: Dictionary = R3.play(c.build, c.move)
		var logic: BoardModel = (c.build as Callable).call()
		var events: Array[BoardEvent] = (c.move as Callable).call(logic)
		assert_eq(r.sig, JM.sig(events), "seed %d: the events equal the logic-only run" % sd)
		assert_eq(BoardSnapshot.piece_grid(r.board), BoardSnapshot.piece_grid(logic), "seed %d: same board" % sd)
		var total: float = JM.total(r.steps)
		worst_total = maxf(worst_total, total)
		worst_link = maxf(worst_link, R8.worst_link(r.steps))
		assert_lte(total, P.s(3.0) + EPS, "seed %d: the move ends by 3.45 s (%.2f)" % [sd, total])
		assert_lte(R8.worst_link(r.steps), P.s(0.4) + EPS, "seed %d: no link over 0.46 s" % sd)
		var skipped: Dictionary = AnimationSteps.skip_at(r.steps, 0.1)
		assert_eq(skipped.get("grid"), BoardSnapshot.piece_grid(logic), "seed %d: Skip shows the same board" % sd)
		if get_fail_count() > 8:
			break
	gut.p("worst total %.3f s, worst link %.3f s" % [worst_total, worst_link])
