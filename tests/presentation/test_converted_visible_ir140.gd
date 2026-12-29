# GUT tests for IR-140 (playtest round 3 notes B and C, numbers of round 4): in Jade Orb + Rocket / Firecracker / Crane each converted special
# pops in on its own cell when its ball lands (scale 0 -> 1.2 -> 1.0 in 0.3 s), stays visible there, and takes off or explodes from there;
# the fires start one after another 0.08 s apart (smaller when the 3.0 s cap needs it, nothing dropped). Presentation only: events unchanged.
# Owner round 5: Firecrackers and Cranes use the same pop_in as Rockets (0.3 s, 0 -> 1.2 -> 1.0); the conversion (swap to the last pop-in end) is at most 0.60 s.
# Plan fields (tests/API_CONTRACT.md section 42.2). Every fire step of a converted special ("rocket_fire", "blast", "crane_takeoff" inside an Orb combo) holds
#   "from_slot": true, "pop_in": {"duration": 0.3, "keys": [0.0, 1.2, 1.0]}, "fire_gap": float (0.08, or less when the cap shrinks it),
#   "visible_from": float (absolute plan seconds: its ball's landing), "visible_until": float (absolute: the step's own start = the fire starts)
#   a Rocket step holds "travel": 0.15..0.40; a "blast" step holds "swell": 0.10, "swell_scale": 1.25, "blast_at" (absolute seconds the blast starts, >= start + swell)
#   (there is no wind-up any more: "wind_up" is absent or 0)
#   AnimationSteps.special_visible_at(steps, cell, t) -> bool      true from visible_from until the special has left the cell (a Rocket: its start;
#                                                                  a Firecracker: until blast_at, it swells on its cell; a Crane: its start)
#   AnimationSteps.pop_in_scale(t) -> float                        t seconds after the ball landed: 0 at 0, 1.2 at its peak (0.18 s), 1.0 from 0.3 s on
#   AnimationSteps.mark_positions(step, t) -> Array[Vector2]       the two travelling marks of a Rocket step, t seconds after the step starts;
#                                                                  at t = 0 both are the slot cell; at t = travel they are the beam's two ends
#   AnimationSteps.cell_free_at(steps, cell) -> float              absolute time the waiting special leaves the cell (0 when none waits)
#   a "spawn" step holds "cell_delays": {Vector2i: float} (seconds after the spawn starts) for the cells it fills
# Check: run the GUT suite on res://tests/presentation.
# CHANGED 24 Dec 2026 (round 10 item 1, IR-187 (8)): the converted special no longer pops 0 -> 1.2 -> 1.0 in 0.3 s. It GROWS 0.4 -> 1.0 in 0.35 s (peak at most 1.04): the fire step holds "grow" instead of "pop_in",
# the curve is AnimationSteps.grow_scale, the first fire starts 0.35 s (was 0.3 s) after the last landing, and the swap-to-last-growth-end window is 0.65 s (was 0.60 s, +0.05 s: QUESTION to rules-keeper, IR-187 (8) does not restate it).
extends GutTest

const R3 := preload("res://tests/helpers/round3.gd")
const JM := preload("res://tests/helpers/juice_moves.gd")
const NA := preload("res://tests/helpers/new_api.gd")
const EPS: float = 0.0005
const GROW: float = 0.35 * AnimationSteps.PACE_FACTOR   # IR-187 / IR-285: the grow is read 0.4025 s
const CAP: float = 3.0 * AnimationSteps.PACE_FACTOR   # IR-171 / IR-285: 3.45 s

const ROCKET_TOKENS: Dictionary = {"O": [[4, 4]], "R|": [[5, 4]], "R": [[1, 6], [4, 3], [7, 2]]}
const FIRECRACKER_TOKENS: Dictionary = {"O": [[4, 4]], "RF": [[5, 4]], "R": [[0, 0], [2, 0], [4, 0], [6, 0], [8, 0], [0, 2], [2, 2], [6, 2], [8, 2], [0, 6], [2, 6], [8, 8]]}
const CRANE_TOKENS: Dictionary = {"O": [[4, 4]], "RC": [[5, 4]], "R": [[0, 0], [2, 1], [6, 1], [8, 2]]}


func _visible(steps: Array, cell: Vector2i, t: float) -> bool:
	var v: Variant = NA.call_static(self, R3.AS_PATH, "special_visible_at", [steps, cell, t])
	return v == true


func _landing_of(steps: Array, cell: Vector2i) -> float:
	for d in R3.projectiles(steps):
		if d.p.to == cell:
			return d.end
	return -1.0


func _slot_cell(s: Dictionary) -> Vector2i:
	return s.from if s.name == "crane_takeoff" else s.cell


## Checks the shared fields of one converted special's fire step.
func _check_slot_step(r: Dictionary, i: int, label: String) -> void:
	var s: Dictionary = r.steps[i]
	var st: Array[float] = R3.starts(r.steps)
	assert_true(bool(s.get("from_slot", false)), "%s: from_slot" % label)
	assert_almost_eq(float(s.get("wind_up", 0.0)), 0.0, EPS, "%s: no wind-up any more (the 0.08 s is now the gap between take-offs)" % label)
	var grow: Dictionary = s.get("grow", {})
	assert_false(s.has("pop_in"), "%s: no 1.2 pop-in any more (IR-187)" % label)
	assert_almost_eq(float(grow.get("duration", -1.0)), GROW, EPS, "%s: growth lasts 0.35 s" % label)
	assert_almost_eq(float(grow.get("from", -1.0)), 0.4, EPS, "%s: from 0.4" % label)
	assert_lte(float(grow.get("peak", 9.0)), 1.04 + EPS, "%s: peak at most 1.04" % label)
	assert_lte(float(s.get("fire_gap", 9.0)), 0.08 + EPS, "%s: fire_gap is at most 0.08 s" % label)
	var from: float = float(s.get("visible_from", -1.0))
	var until: float = float(s.get("visible_until", -1.0))
	assert_almost_eq(until, st[i], 0.002, "%s: visible until its own fire starts" % label)
	var cell: Vector2i = _slot_cell(s)
	var landed: float = _landing_of(r.steps, cell)
	assert_gte(landed, 0.0, "%s: there is a ball to %s" % [label, cell])
	if landed >= 0.0:
		assert_almost_eq(from, landed, 0.02, "%s: visible from its ball's landing (the pop-in start)" % label)
	assert_lte(from, until + EPS, "%s: visible_from <= visible_until" % label)
	if not R3.need(self, "special_visible_at"):
		return
	var t: float = from
	var missed: int = 0
	while t <= until + EPS:
		if not _visible(r.steps, cell, t):
			missed += 1
		t += 0.01
	assert_eq(missed, 0, "%s: the special is drawn at %s for every sampled time from landing to its fire start" % [label, cell])


## The converted fire steps of one name, in plan order, with their absolute starts.
func _fires(r: Dictionary, name: String) -> Array[int]:
	return R3.idx(r.steps, "fire", name)


func test_IR140_the_growth_curve_goes_0_4_to_1_0_in_0_35_s_with_no_1_2_peak() -> void:   # CHANGED (IR-187): was the 0 -> 1.2 -> 1.0 pop-in curve
	if not R3.need(self, "grow_scale"):
		return
	var f: Callable = func(t: float) -> float:
		var v: Variant = NA.call_static(self, R3.AS_PATH, "grow_scale", [t])
		return float(v) if v != null else -999.0
	assert_almost_eq(f.call(0.0), 0.4, 0.02, "starts at 0.4")
	assert_almost_eq(f.call(GROW), 1.0, 0.005, "ends at 1.0")
	assert_almost_eq(f.call(1.0), 1.0, EPS, "and stays")
	var best: float = -999.0
	for i in range(101):
		best = maxf(best, f.call(GROW * float(i) / 100.0))
	assert_lte(best, 1.04 + EPS, "the largest of 100 samples is at most 1.04 (was 1.2)")
	assert_gt(f.call(0.1), 0.4, "growing early")


func test_IR140_orb_plus_rocket_three_rockets_stay_visible_and_take_off_0_08_s_apart_in_logic_order() -> void:
	var r: Dictionary = R3.check_events(self, R3.builder(ROCKET_TOKENS), R3.swap_move(Vector2i(4, 4), Vector2i(5, 4)), "orb + rocket")
	var fires: Array[int] = _fires(r, "rocket_fire")
	assert_eq(fires.size(), 3, "three converted Rockets")
	var st: Array[float] = R3.starts(r.steps)
	var order: Array = []
	var last_pop_end: float = 0.0
	for i in fires:
		var s: Dictionary = r.steps[i]
		order.append(s.cell)
		_check_slot_step(r, i, "rocket at %s" % s.cell)
		last_pop_end = maxf(last_pop_end, float(s.get("visible_from", 0.0)) + GROW)   # CHANGED (IR-187 (8)): 0.35 s growth
		assert_between(float(s.get("travel", 0.0)), 0.15 - EPS, 0.40 + EPS, "the picture moves 0.15 to 0.40 s")
		var pos0: Variant = NA.call_static(self, R3.AS_PATH, "mark_positions", [s, 0.0])
		if pos0 is Array:
			assert_eq((pos0 as Array).size(), 2, "two marks, one to each end of the line")
			for p in pos0:
				assert_eq(p, Vector2(s.cell), "the mark starts on its own slot cell")
			var end: Variant = NA.call_static(self, R3.AS_PATH, "mark_positions", [s, float(s.travel)])
			var ends: Array = [Vector2(s.beam.from), Vector2(s.beam.to)]
			if end is Array and (end as Array).size() == 2:
				assert_true((end[0] == ends[0] and end[1] == ends[1]) or (end[0] == ends[1] and end[1] == ends[0]), "the marks end at the two ends of the line")
	assert_eq(order, [Vector2i(1, 6), Vector2i(4, 3), Vector2i(7, 2)], "the logic order: lowest, then left-most")
	if fires.size() == 3:
		assert_almost_eq(st[fires[1]] - st[fires[0]], 0.08, 0.002, "the second fire starts 0.08 s after the first")
		assert_almost_eq(st[fires[2]] - st[fires[1]], 0.08, 0.002, "the third 0.08 s after the second")
		assert_gte(st[fires[0]], last_pop_end - 0.002, "the first fire starts when the last growth has ended (0.35 s after the last landing)")
	assert_lte(JM.total(r.steps), CAP + EPS)


func test_IR140_the_rocket_mark_is_never_drawn_before_its_special_is_there() -> void:
	var r: Dictionary = R3.play(R3.builder(ROCKET_TOKENS), R3.swap_move(Vector2i(4, 4), Vector2i(5, 4)))
	var st: Array[float] = R3.starts(r.steps)
	var fires: Array[int] = _fires(r, "rocket_fire")
	assert_false(fires.is_empty())
	for i in fires:
		var s: Dictionary = r.steps[i]
		assert_true(_visible(r.steps, s.cell, st[i]), "at its fire start the Rocket picture is on %s" % s.cell)


func test_IR140_orb_plus_rocket_with_40_converted_pieces_shrinks_the_gaps_and_drops_nothing() -> void:
	var reds: Array = []
	for y in range(9):
		for x in range(9):
			if (x + y) % 2 == 0 and not (x == 4 and y == 4):
				reds.append([x, y])
	assert_eq(reds.size(), 40)
	var tokens: Dictionary = {"O": [[4, 4]], "R|": [[5, 4]], "R": reds}
	var r: Dictionary = R3.check_events(self, R3.builder(tokens), R3.swap_move(Vector2i(4, 4), Vector2i(5, 4)), "orb + rocket x40")
	var combo: Array = R3.of_type(r.events, "combo")
	assert_false(combo.is_empty())
	var fires: Array[int] = _fires(r, "rocket_fire")
	if not combo.is_empty():
		assert_gte(fires.size(), (combo[0] as BoardEvent).cells.size(), "every converted Rocket still fires (nothing dropped)")
	var st: Array[float] = R3.starts(r.steps)
	var latest_end: float = 0.0
	for k in range(fires.size()):
		var s: Dictionary = r.steps[fires[k]]
		assert_lte(float(s.get("fire_gap", 9.0)), 0.08 + EPS, "fire_gap at most 0.08 s")
		if k > 0:
			assert_lte(st[fires[k]] - st[fires[k - 1]], 0.08 + EPS, "each fire starts at most 0.08 s after the one before")
		latest_end = maxf(latest_end, st[fires[k]] + float(s.duration))
	assert_lte(latest_end, CAP + EPS, "the fires are over inside 3.0 s (the gaps shrank)")


func test_IR140_orb_plus_firecracker_twelve_swell_on_their_slot_then_blast() -> void:
	var r: Dictionary = R3.check_events(self, R3.builder(FIRECRACKER_TOKENS), R3.swap_move(Vector2i(4, 4), Vector2i(5, 4)), "orb + firecracker x12")
	var blasts: Array[int] = _fires(r, "blast")
	var combo: Array = R3.of_type(r.events, "combo")
	assert_false(combo.is_empty())
	if combo.is_empty():
		return
	assert_eq(blasts.size(), (combo[0] as BoardEvent).cells.size(), "every converted Firecracker still blasts (nothing dropped)")
	assert_gte(blasts.size(), 12)
	var st: Array[float] = R3.starts(r.steps)
	for k in range(blasts.size()):
		var s: Dictionary = r.steps[blasts[k]]
		_check_slot_step(r, blasts[k], "firecracker at %s" % s.cell)
		assert_almost_eq(float(s.get("swell", 0.0)), 0.10, EPS, "swells over 0.10 s")
		assert_almost_eq(float(s.get("swell_scale", 0.0)), 1.25, EPS, "to 125%")
		var blast_at: float = float(s.get("blast_at", -1.0))
		assert_gte(blast_at, st[blasts[k]] + 0.10 - EPS, "the blast starts after the swell")
		assert_true(_visible(r.steps, s.cell, blast_at - 0.001), "no blast on a cell whose special picture is not there")
		assert_gte(float(s.duration), 0.20 - EPS, "the blast shows at least 0.20 s")
		if k > 0:
			assert_lte(st[blasts[k]] - st[blasts[k - 1]], 0.08 + EPS, "fires start at most 0.08 s apart")
	assert_lte(JM.total(r.steps), CAP + EPS, "the plan is at most 3.0 s with 12 converted pieces")


func test_IR140_a_cell_whose_converted_special_has_not_fired_gets_no_refill_picture() -> void:
	var r: Dictionary = R3.check_events(self, R3.builder(ROCKET_TOKENS), R3.swap_move(Vector2i(4, 4), Vector2i(5, 4)), "orb + rocket refill")
	var st: Array[float] = R3.starts(r.steps)
	var waiting: Dictionary = {}
	for i in _fires(r, "rocket_fire"):
		waiting[r.steps[i].cell] = true
	assert_eq(waiting.size(), 3)
	var seen: int = 0
	for i in R3.idx(r.steps, "spawn"):
		var delays: Dictionary = r.steps[i].get("cell_delays", {})
		for p in r.steps[i].get("pieces", []):
			var c: Vector2i = p.cell if p is Dictionary else Vector2i(-1, -1)
			if not waiting.has(c):
				continue
			seen += 1
			var free: Variant = NA.call_static(self, R3.AS_PATH, "cell_free_at", [r.steps, c])
			assert_true(delays.has(c), "the spawn step holds a delay for the waiting cell %s" % c)
			if free != null and delays.has(c):
				assert_gte(st[i] + float(delays[c]), float(free) - EPS, "the refill picture of %s is held until its special has left" % c)
	assert_gte(seen, 3, "the refill of every converted cell is in a spawn step")


func test_IR140_cell_free_at_is_zero_for_a_cell_with_no_waiting_special() -> void:
	var r: Dictionary = R3.play(R3.builder(ROCKET_TOKENS), R3.swap_move(Vector2i(4, 4), Vector2i(5, 4)))
	var free: Variant = NA.call_static(self, R3.AS_PATH, "cell_free_at", [r.steps, Vector2i(0, 8)])
	assert_eq(float(free) if free != null else -1.0, 0.0, "nothing waits at (0,8)")
	assert_false(_visible(r.steps, Vector2i(0, 8), 0.3), "no special picture at (0,8)")


func test_IR140_orb_plus_crane_four_converted_cranes_sit_on_their_slots_until_take_off() -> void:
	var r: Dictionary = R3.check_events(self, R3.builder(CRANE_TOKENS), R3.swap_move(Vector2i(4, 4), Vector2i(5, 4)), "orb + crane")
	var offs: Array[int] = _fires(r, "crane_takeoff")
	assert_eq(offs.size(), 4, "four converted Cranes")
	var st: Array[float] = R3.starts(r.steps)
	for i in offs:
		var s: Dictionary = r.steps[i]
		_check_slot_step(r, i, "crane at %s" % s.from)
		assert_between(float(s.duration), 0.40 - EPS, 0.80 + EPS, "IR-132 flight numbers unchanged")
		assert_true(_visible(r.steps, s.from, st[i]), "the Crane picture is on its slot when its take-off starts")


## Owner round 5 (OQ-237 (c) ANSWERED): converted Firecrackers use the same pop-in as Rockets, and the conversion
## (swap to the last pop-in's end) is at most 0.60 s.
func test_IR140_orb_plus_firecracker_three_converted_firecrackers_use_the_rocket_pop_in() -> void:
	var tokens: Dictionary = {"O": [[4, 4]], "RF": [[5, 4]], "R": [[1, 6], [4, 1], [7, 2]]}
	var r: Dictionary = R3.check_events(self, R3.builder(tokens), R3.swap_move(Vector2i(4, 4), Vector2i(5, 4)), "orb + firecracker x3")
	var blasts: Array[int] = _fires(r, "blast")
	assert_eq(blasts.size(), 3, "three converted Firecrackers")
	var st: Array[float] = R3.starts(r.steps)
	var conv: Array[int] = R3.idx(r.steps, "convert")
	assert_eq(conv.size(), 1)
	var last_pop_end: float = 0.0
	for i in blasts:
		var s: Dictionary = r.steps[i]
		var grow: Dictionary = s.get("grow", {})   # CHANGED (IR-187): grow 0.4 -> 1.0 in 0.35 s, no 1.2 pop-in
		assert_almost_eq(float(grow.get("duration", -1.0)), GROW, EPS, "firecracker at %s: grow duration 0.35" % s.cell)
		assert_almost_eq(float(grow.get("from", -1.0)), 0.4, EPS, "firecracker at %s: grow from 0.4" % s.cell)
		last_pop_end = maxf(last_pop_end, float(s.get("visible_from", 0.0)) + GROW)
	if conv.size() == 1:
		assert_lte(last_pop_end - st[conv[0]], 0.65 * AnimationSteps.PACE_FACTOR + EPS, "swap to the last growth end is at most 0.65 s (CHANGED: 0.60 s + 0.05 s of the longer growth, question to rules-keeper)")
	assert_lte(JM.total(r.steps), CAP + EPS)
