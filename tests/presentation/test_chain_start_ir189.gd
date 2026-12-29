# NOTE 27 Dec 2026 (IR-231 (2)): IR-189 now applies per fall STAGE, not per pass: the next chain step starts within one frame of the stage's LAST landing (see test_fall_stage_ir231.gd T4); the assertions below still hold for single-pass moves.
# NOTE 27 Dec 2026 (IR-189 Rule, IR-169 (7)): a set-off Rocket's wait for a falling piece in its beam is a named hold, hold_rule "IR-169"; T3 and T4 allow it. The Rocket then fires within 1/60 s of the last such landing (checked in test_instant_chains_ir169.gd T8 to T12).
# GUT tests for IR-189 (owner round 10 item 3, 24 Dec 2026): a step that depends on an earlier one starts within ONE frame of the moment its cause is complete (a cascade's next pop after the last
# piece has landed, a set-off special's fire after its reaction, a flight after its take-off hold), and no constant wait sits between two dependent steps except the holds a rule names.
# NEW API (tests/API_CONTRACT.md section 49.3): every step with "depends_on" >= 0 (the Orb + Orb wave excepted) also holds "cause_done" (absolute plan seconds the cause completed: a fall's last landing,
#   a beam / blast / landing contact, the end of a named hold) and, when a named hold sits between them, "hold_rule" ("IR-01" | "IR-109" | "IR-140" | "IR-151" | "IR-169" | "IR-183"). Every "wait" step holds "hold": true and a "hold_rule".
# Check: run res://tests/presentation/test_chain_start_ir189.gd.
extends GutTest

const R3 := preload("res://tests/helpers/round3.gd")
const R8 := preload("res://tests/helpers/round8.gd")
const BB := preload("res://tests/helpers/board_builder.gd")
const JM := preload("res://tests/helpers/juice_moves.gd")
const PA := preload("res://tests/helpers/picture_api.gd")
const RW := preload("res://tests/helpers/rocket_wait.gd")
const FRAME: float = 1.0 / 60.0
const EPS: float = 0.0005
const NAMED: Array[String] = ["IR-01", "IR-109", "IR-140", "IR-151", "IR-169", "IR-183"]   # IR-169 ADDED 27 Dec 2026: a set-off Rocket's wait for a piece falling in its beam (IR-169 (7))


## Dependent steps that start more than one frame after their cause (or before it). Each entry: a short text. Named holds are exempt.
func _late(steps: Array) -> Array[String]:
	var st: Array[float] = R3.starts(steps)
	var out: Array[String] = []
	for i in range(steps.size()):
		var s: Dictionary = steps[i]
		var d: int = int(s.get("depends_on", -1))
		if d < 0 or String(s.type) == "wave" or String(steps[d].type) == "wave":
			continue
		if NAMED.has(String(s.get("hold_rule", ""))):
			continue
		if not s.has("cause_done"):
			out.append("step %d (%s) has no cause_done" % [i, s.type])
			continue
		var gap: float = st[i] - float(s.cause_done)
		if gap > FRAME + EPS or gap < -EPS:
			out.append("step %d (%s) starts %.4f s after its cause is complete" % [i, s.type, gap])
	return out


## A seeded 3-colour board and a swap that makes at least `waves` cascade waves. {"build", "move"} or {} when none is found.
func _find_chain(waves: int) -> Dictionary:
	for seed_value in range(1, 80):
		var build: Callable = func() -> BoardModel:
			var rng: RandomNumberGenerator = RandomNumberGenerator.new()
			rng.seed = seed_value * 31
			var b: BoardModel = BB.blank(9, 9, seed_value)
			b.palette = ["R", "Y", "B"]
			var grid: Array = []
			for y in range(9):
				for x in range(9):
					var c: String = ["R", "Y", "B"][rng.randi_range(0, 2)]
					while (x >= 2 and grid[y * 9 + x - 1] == c and grid[y * 9 + x - 2] == c) or (y >= 2 and grid[(y - 1) * 9 + x] == c and grid[(y - 2) * 9 + x] == c):
						c = ["R", "Y", "B"][rng.randi_range(0, 2)]
					grid.append(c)
					b.set_piece(x, y, "plain", c)
			return b
		for y in range(8, -1, -1):
			for x in range(8):
				var probe: BoardModel = build.call()
				var ev: Array[BoardEvent] = MatchResolver.swap(probe, Vector2i(x, y), Vector2i(x + 1, y))
				var n: int = 0
				var fell: bool = false
				for e in ev:
					if e.type == "fall":
						fell = true
					elif e.type == "match" and fell:
						n += 1
						fell = false
				if n >= waves:
					return {"build": build, "move": R3.swap_move(Vector2i(x, y), Vector2i(x + 1, y))}
	return {}


func test_IR189_T1_each_cascade_pop_starts_within_one_frame_of_the_last_landing() -> void:
	var c: Dictionary = _find_chain(3)
	assert_false(c.is_empty(), "the search finds a seeded board with 3 cascade waves")
	if c.is_empty():
		return
	var r: Dictionary = R3.check_events(self, c.build, c.move, "cascade of 3")
	assert_gte(R3.idx(r.steps, "clear").size(), 4, "the player's match and at least 3 cascade pops")
	assert_eq(_late(r.steps), [] as Array[String], "cascade links")
	# the pops after the first start when the fall before them has landed: start(clear) - end(fall) in [0, one frame]
	var st: Array[float] = R3.starts(r.steps)
	var fall_end: float = -1.0
	var checked: int = 0
	for i in range(r.steps.size()):
		var s: Dictionary = r.steps[i]
		if s.type == "fall" or s.type == "spawn":
			fall_end = maxf(fall_end, st[i] + float(s.duration))
		elif s.type == "clear" and fall_end >= 0.0 and not s.has("with"):
			assert_between(st[i] - fall_end, -EPS, FRAME + EPS, "step %d: a cascade pop starts within one frame of the landing" % i)
			checked += 1
			fall_end = -1.0
	assert_gte(checked, 3, "three cascade pops checked")
	for i in range(r.steps.size() - 1):
		assert_ne(String(r.steps[i].type), "wait", "no wait step inside a cascade")


func test_IR189_T2_a_set_off_rocket_hops_at_contact_and_fires_right_after_its_reaction() -> void:
	var r: Dictionary = R3.check_events(self, R3.builder({"RF": [[4, 4]], "Y|": [[3, 3]]}), R3.tap_move(Vector2i(4, 4)), "blast over a Rocket")
	var steps: Array = r.steps
	var st: Array[float] = R3.starts(steps)
	var blast: int = R3.idx(steps, "fire", "blast")[0]
	var hop: int = R8.step_at(steps, "special_bounce", "", Vector2i(3, 3))
	assert_gte(hop, 0, "the Rocket hops")
	if hop < 0:
		return
	assert_between(st[hop] - st[blast], -EPS, FRAME + EPS, "the hop starts at contact (the blast's start)")
	var fires: Array[int] = R3.idx(steps, "fire", "rocket_fire")
	assert_false(fires.is_empty(), "and it fires")
	if not fires.is_empty():
		# CHANGED 27 Dec 2026 (IR-189 test 2): c + 0.12 s with no extra wait, EXCEPT the named hold of IR-169 (7) when a beam piece earlier in logic order is still to land: then the expected time is RW.analyze(...).expected.
		var a2: Dictionary = RW.analyze(steps, fires[0])
		assert_between(st[fires[0]] - float(a2.expected), -EPS, FRAME + EPS, "its fire starts within one frame of the end of its reaction or of the named hold (expected %.4f, fires %.4f, hold pieces %d)" % [a2.expected, st[fires[0]], (a2.waiting as Array).size()])
		if (a2.waiting as Array).is_empty():
			assert_between(st[fires[0]] - (st[hop] + 0.12), -EPS, FRAME + EPS, "no hold: no extra wait after the 0.12 s reaction")
	assert_eq(_late(steps), [] as Array[String], "every link of the move")


func test_IR189_T3_every_wait_step_in_a_plan_is_a_named_hold() -> void:
	var plans: Array = []
	for id in ["plain", "cascade", "rocket", "firecracker", "crane", "orb_rocket", "orb_firecracker", "orb_crane", "orb_orb", "crane_crane"]:
		plans.append([id, JM.run(id).steps])
	var dirs: Array = ["rocket_row", "rocket_col", "rocket_row"]
	var cells: Array = [Vector2i(0, 0), Vector2i(1, 1), Vector2i(2, 2)]
	plans.append(["finale", PA.finale_plan(func() -> BoardModel:
		var b: BoardModel = BB.blank(9, 9, 1)
		b.palette = BB.spread_palette()
		b.moves = 3
		return b, dirs, cells).steps])
	plans.append(["Crane hits Rocket", R3.play(R3.builder({"RF": [[4, 4]], "RC": [[4, 5]], "Y|": [[3, 3]]}), R3.tap_move(Vector2i(4, 4))).steps])
	var waiting: Dictionary = RW.find("wait")
	if not waiting.is_empty():
		plans.append(["Rocket waits for a falling piece (" + String(waiting.label) + ")", waiting.r.steps])
	var bad: Array[String] = []
	for p in plans:
		for s in p[1]:
			if s.type == "wait" and not (bool(s.get("hold", false)) and NAMED.has(String(s.get("hold_rule", "")))):
				bad.append("%s: a wait step of %.3f s with no named hold" % [p[0], float(s.get("duration", 0.0))])
	assert_eq(bad, [] as Array[String], "a wait is allowed only as a named hold (IR-01, IR-109, IR-140, IR-151, IR-169, IR-183)")


func test_IR189_T4_two_hundred_seeded_moves_have_no_late_dependent_step_and_unchanged_events() -> void:
	var late: Array[String] = []
	var checked: int = 0
	for sd in range(1, 201):
		var c: Dictionary = R8.fuzz_case(sd)
		var r: Dictionary = R3.play(c.build, c.move)
		checked += 1
		for l in _late(r.steps):
			late.append("seed %d: %s" % [sd, l])
		if sd % 40 == 0:
			var logic: BoardModel = (c.build as Callable).call()
			var events: Array[BoardEvent] = (c.move as Callable).call(logic)
			assert_eq(r.sig, JM.sig(events), "seed %d: the event list is unchanged" % sd)
		if late.size() > 12:
			break
	assert_eq(checked, 200 if late.size() <= 12 else checked, "all seeds ran")
	assert_eq(late.slice(0, 8), [] as Array[String], "%d late links in 200 moves" % late.size())


func test_IR189_T5_a_decoration_never_counts_as_a_cause() -> void:
	# the 0.35 s growth of a new special and its fx_spark hold nothing back: no step depends on a "spark" step, and no step starts later because of one.
	var made: Dictionary = {"build": R3.builder({"R": [[0, 6], [1, 6], [3, 6], [2, 5]]}), "move": R3.swap_move(Vector2i(2, 5), Vector2i(2, 6))}
	var r: Dictionary = R3.play(made.build, made.move)
	assert_gt(R3.idx(r.steps, "special").size(), 0, "the move makes a new special (so its growth decoration is in the plan)")
	for i in range(r.steps.size()):
		var d: int = int(r.steps[i].get("depends_on", -1))
		if d >= 0:
			assert_ne(String(r.steps[d].type), "spark", "step %d does not depend on a spark" % i)
			assert_ne(String(r.steps[d].type), "special", "step %d does not depend on a special's growth" % i)


func test_IR189_T6_a_rocket_wait_is_a_named_hold_and_the_fire_follows_the_last_landing() -> void:
	var c: Dictionary = RW.find("wait")
	assert_false(c.is_empty(), "a seeded move with a set-off Rocket waiting for a falling piece exists")
	if c.is_empty():
		return
	var steps: Array = c.r.steps
	for s in steps:
		if String(s.type) == "wait":
			assert_true(bool(s.get("hold", false)) and NAMED.has(String(s.get("hold_rule", ""))), "%s: any wait step is a named hold (got %s)" % [c.label, str(s.get("hold_rule", ""))])
	var fire: Dictionary = steps[c.fire]
	assert_true(not fire.has("hold_rule") or NAMED.has(String(fire.hold_rule)), "%s: the waiting Rocket's fire step names its hold only with a known rule" % c.label)
	assert_eq(_late(steps), [] as Array[String], "%s: no dependent step is late outside the named holds" % c.label)
	assert_gte(float(c.a.start), float(c.a.expected) - EPS, "%s: the fire is not before the last landing" % c.label)
