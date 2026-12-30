# GUT tests for IR-353 (30 Dec 2026, producer's slow-move scan, cause 1): a flying Crane's slot is filled by the column above in the frame of its take-off, and the Crane may start (crane_target step) while the
# cascade fall that its own creation caused is still playing. Presentation only: the target (`to`), the carried item and the order are the logic events'; the landing never comes before an earlier-in-order fall into
# its target cell; IR-132/218/179/290 and the move caps are unchanged. Case L3 seed 5 move 2: crane_target starts at 0.425 s (after the 0.425 s fall) and the first hit lands at 1.301 s today.
# CHOSEN LIMITS (the rule says "earlier by at least the part of the cascade fall that no longer waits"; the engineer reports both times): crane_target starts at least 0.10 s before the cascade fall ends; the landing is at most 1.10 s.
# Tests 1, 2 and 5 FAIL today. Check: run this file with -gselect=test_crane_parallel_ir353 (about 3 minutes).
extends GutTest

const PB := preload("res://tests/helpers/picture_bare.gd")
const FR := preload("res://tests/helpers/fall_records.gd")
const R3 := preload("res://tests/helpers/round3.gd")
const CG := preload("res://tests/helpers/crane_group.gd")
const RW := preload("res://tests/helpers/rocket_wait.gd")
const FRAME: float = 1.0 / 60.0
const EPS: float = 0.0005


func _case() -> Dictionary:
	return PB.move_of(3, 5, 2)


func test_IR353_1_L3_seed5_move2_the_crane_starts_before_the_cascade_fall_ends_and_lands_earlier() -> void:
	var m: Dictionary = _case()
	assert_false(m.is_empty(), "L3 seed 5 move 2 exists")
	if m.is_empty():
		return
	var steps: Array = m.steps
	var st: Array[float] = R3.starts(steps)
	var tg: Array[int] = R3.idx(steps, "fire", "crane_target")
	var ld: Array[int] = R3.idx(steps, "fire", "crane_landing")
	assert_eq(tg.size(), 1, "one crane_target step")
	assert_eq(ld.size(), 1, "one crane_landing step")
	if tg.is_empty() or ld.is_empty():
		return
	var fall_end: float = 0.0
	for i in range(tg[0]):
		if String(steps[i].type) == "fall":
			fall_end = maxf(fall_end, st[i] + float(steps[i].duration))
	print("IR353 L3 s5 m2: cascade fall ends %.3f, crane_target starts %.3f, landing %.3f (30 Dec build: 0.425, 0.425, 1.301)" % [fall_end, st[tg[0]], st[ld[0]]])
	assert_lte(st[tg[0]], fall_end - 0.10, "crane_target starts at least 0.10 s before the cascade fall ends (%.3f vs %.3f)" % [st[tg[0]], fall_end])
	assert_lte(st[ld[0]], 1.10, "the first hit (landing) is at %.3f s, at most 1.10 s (1.301 s before)" % st[ld[0]])


func test_IR353_2_the_column_above_falls_into_the_slot_at_take_off_and_the_slot_is_never_bare() -> void:
	var m: Dictionary = _case()
	if m.is_empty():
		fail_test("L3 seed 5 move 2 missing")
		return
	var steps: Array = m.steps
	var st: Array[float] = R3.starts(steps)
	var to: Array[int] = R3.idx(steps, "fire", "crane_takeoff")
	assert_eq(to.size(), 1, "one take-off")
	if to.is_empty():
		return
	var slot: Vector2i = steps[to[0]].get("from", steps[to[0]].cell)
	var t0: float = st[to[0]]
	var started: bool = false
	for r in FR.records(steps):
		if r.to == slot and float(r.start) >= t0 - EPS and float(r.start) <= t0 + FRAME + EPS:
			started = true
	assert_true(started, "a piece starts to fall into the Crane's slot %s within 1/60 s of the take-off at %.3f" % [str(slot), t0])
	var pb: Dictionary = PB.of_move(m)
	var longest: float = 0.0
	for run in pb.runs:
		if run.cell == slot and float(run.end) >= t0 - 0.02:
			longest = maxf(longest, float(run.end) - float(run.from))
	print("IR353 L3 s5 m2 slot %s: longest stretch without a picture from the take-off: %.2f s" % [str(slot), longest])
	assert_lte(longest, 0.03, "the slot has no stretch without a picture over 1/60 s (sampled at 0.01 s): %.2f s" % longest)
	assert_lt(PB.bare_of(pb, slot), PB.LIMIT, "the slot is not bare 0.50 s (IR-352)")


func test_IR353_3_a_landing_never_comes_before_an_earlier_in_order_fall_into_its_target_cell() -> void:
	var bad: Array[String] = []
	var checked: int = 0
	for m in _moves_with_cranes():
		var steps: Array = m.steps
		var st: Array[float] = R3.starts(steps)
		var recs: Array[Dictionary] = FR.records(steps)
		for li in R3.idx(steps, "fire", "crane_landing"):
			var cell: Vector2i = steps[li].cell
			checked += 1
			for r in recs:
				if r.to == cell and int(r.step) < li and float(r.end) > st[li] + EPS:
					bad.append("%s: landing at %s starts %.3f, an earlier fall into it lands %.3f" % [PB.tag(m), str(cell), st[li], float(r.end)])
	print("IR353 landings checked: %d" % checked)
	assert_gt(checked, 3, "the replayed moves hold several Crane landings")
	assert_eq(bad.size(), 0, "%d landings before an earlier fall into their cell: %s" % [bad.size(), "; ".join(bad.slice(0, 8))])


func test_IR353_5_target_and_order_come_from_the_logic_events_never_from_the_pictures() -> void:
	var bad: Array[String] = []
	var n: int = 0
	for m in _moves_with_cranes():
		var want: Array[Vector2i] = []
		for e in m.events:
			if String(e.type) == "crane_target":
				want.append(e.cell)
		var got: Array[Vector2i] = []
		for i in R3.idx(m.steps, "fire", "crane_target"):
			got.append(m.steps[i].cell)
		n += 1
		if want != got:
			bad.append("%s: events %s, plan %s" % [PB.tag(m), str(want), str(got)])
		var landings: Array[Vector2i] = []
		for i in R3.idx(m.steps, "fire", "crane_landing"):
			landings.append(m.steps[i].cell)
		var ev_land: Array[Vector2i] = []
		for e in m.events:
			if String(e.type) == "crane_landing":
				ev_land.append(e.cell)
		if landings != ev_land:
			bad.append("%s: landing order events %s, plan %s" % [PB.tag(m), str(ev_land), str(landings)])
	print("IR353 moves with Cranes compared with their events: %d" % n)
	assert_gt(n, 3, "several moves with Cranes")
	assert_eq(bad.size(), 0, "plan targets or landings differ from the logic events: %s" % "; ".join(bad.slice(0, 6)))


func test_IR353_4_two_cranes_keep_the_launch_gap_and_the_crane_order() -> void:
	var r: Dictionary = R3.check_events(self, CG.two_builder(), CG.pull(Vector2i(4, 4), Vector2i(3, 4)), "IR353 two Cranes")
	CG.check_group(self, r, 2, "IR353 two Cranes")
	# Crane + Rocket bump: the set-off Rocket still fires on time (IR-169 (7))
	var k: Dictionary = R3.check_events(self, CG.knock_builder(), CG.pull(Vector2i(4, 4), Vector2i(3, 4)), "IR353 bump with Rocket")
	for fi in RW.set_off(k.steps):
		var a: Dictionary = RW.analyze(k.steps, fi)
		assert_true(RW.fires_on_time(a), "the set-off Rocket fires on time (start %.3f, expected %.3f)" % [a.start, a.expected])


## Replayed moves (frozen list + the bot's first moves on Crane levels) whose events hold a Crane flight.
func _moves_with_cranes() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var seen: Dictionary = {}
	for e in PB.frozen():
		var m: Dictionary = PB.move_of(int(e.level), int(e.seed), int(e.move))
		if m.is_empty() or seen.has(PB.tag(m)):
			continue
		seen[PB.tag(m)] = true
		for ev in m.events:
			if String(ev.type) == "crane_takeoff":
				out.append(m)
				break
	return out
