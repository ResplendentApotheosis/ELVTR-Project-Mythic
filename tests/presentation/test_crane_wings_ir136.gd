# GUT tests for IR-136: a flying Paper Crane flaps its wings at least 6 times a second, from take-off through landing.
# Presentation only. NEW API (tests/API_CONTRACT.md section 41.2):
#   every "crane_takeoff" fire step gains "flap_hz": float >= 6.0 (full open-closed-open cycles per second)
#   AnimationSteps.wing_open(step: Dictionary, t: float) -> bool   wings open at t seconds after the step's own take-off
#       (t clamped to 0..duration). Open for t in [0, 0.5/hz), closed in [0.5/hz, 1/hz), open again, and so on.
#   AnimationSteps.without_flaps(steps: Array[Dictionary]) -> Array[Dictionary]   the same plan with "flap_hz" removed
# Flapping never changes events, from, to, carried, start times or the plan length (IR-128, IR-132).
# Check: run the GUT suite on res://tests/presentation.
extends GutTest

const JM := preload("res://tests/helpers/juice_moves.gd")
const BB := preload("res://tests/helpers/board_builder.gd")
const NA := preload("res://tests/helpers/new_api.gd")
const AS_PATH: String = "res://src/presentation/animation_steps.gd"
const EPS: float = 0.0001


var _api_failed: bool = false


func _open(step: Dictionary, t: float) -> bool:
	if not NA.has_fn(AS_PATH, "wing_open"):
		if not _api_failed:
			_api_failed = true
			fail_test("missing API: AnimationSteps.wing_open (API_CONTRACT.md section 41.2)")
		return false
	return bool(NA.script(AS_PATH).call("wing_open", step, t))


## Flaps = closed to open changes found by sampling every 5 ms over the step's flight (the first open at take-off is not a change).
func _flaps(step: Dictionary) -> int:
	var dur: float = float(step.duration)
	var n: int = 0
	var was_open: bool = _open(step, 0.0)
	var steps: int = int(dur / 0.005)
	for i in range(1, steps + 1):
		var now_open: bool = _open(step, float(i) * 0.005)
		if now_open and not was_open:
			n += 1
		was_open = now_open
	return n


func test_IR136_a_0_6_s_flight_flaps_at_least_3_full_cycles_from_take_off_to_landing() -> void:
	var r: Dictionary = JM.run("crane")
	var offs: Array[int] = JM.fire_indexes(r.steps, "crane_takeoff")
	assert_eq(offs.size(), 1)
	if offs.is_empty():
		return
	var step: Dictionary = (r.steps[offs[0]] as Dictionary).duplicate()
	assert_gte(float(step.get("flap_hz", 0.0)), 6.0 - EPS, "the step names its flap rate, at least 6 per second")
	step["duration"] = 0.60
	assert_gte(_flaps(step), 3, "at least 3 full open-closed-open cycles in 0.60 s")
	assert_true(_open(step, 0.0), "the wings are open at take-off: the first flap starts there")
	assert_false(_open(step, 0.5 / float(step.get("flap_hz", 6.0)) + 0.002), "and close within the first half cycle")
	var hz: float = float(step.get("flap_hz", 6.0))
	var seen_open: bool = false
	var seen_closed: bool = false
	var t: float = 0.60 - 1.0 / hz
	while t <= 0.60:
		if _open(step, t):
			seen_open = true
		else:
			seen_closed = true
		t += 0.005
	assert_true(seen_open and seen_closed, "the wings are still moving as it lands (a wing change in the last cycle)")


func test_IR136_the_shortest_flight_0_40_s_shows_at_least_2_flaps() -> void:
	var r: Dictionary = JM.run("crane")
	var offs: Array[int] = JM.fire_indexes(r.steps, "crane_takeoff")
	if offs.is_empty():
		fail_test("no crane_takeoff step")
		return
	var step: Dictionary = (r.steps[offs[0]] as Dictionary).duplicate()
	step["duration"] = 0.40
	assert_gte(_flaps(step), 2)


func test_IR136_every_flying_crane_in_every_case_has_its_own_flap_rate() -> void:
	for id in ["crane", "crane_crane", "orb_crane"]:
		var r: Dictionary = JM.run(id)
		var offs: Array[int] = JM.fire_indexes(r.steps, "crane_takeoff")
		assert_false(offs.is_empty(), id)
		for i in offs:
			var step: Dictionary = r.steps[i]
			assert_gte(float(step.get("flap_hz", 0.0)), 6.0 - EPS, "%s: every Crane flap rate >= 6" % id)
			assert_gte(_flaps(step), int(floor(float(step.duration) * 6.0)) - 1, "%s: the wings alternate over the whole flight" % id)


func test_IR136_orb_plus_crane_four_flights_each_flap_on_their_own_timer() -> void:
	var board: BoardModel = BB.blank()
	board.palette = BB.spread_palette()
	BB.put(board, "O", [[4, 4]])
	BB.put(board, "BC", [[5, 4]])
	BB.put(board, "R", [[0, 0], [2, 1], [6, 1], [8, 2]])
	var before: Dictionary = BoardSnapshot.piece_grid(board)
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(4, 4), Vector2i(5, 4))
	var steps: Array[Dictionary] = AnimationSteps.build(events, before, board)
	var offs: Array[int] = JM.fire_indexes(steps, "crane_takeoff")
	assert_eq(offs.size(), 4)
	for i in offs:
		var step: Dictionary = steps[i]
		assert_gte(float(step.get("flap_hz", 0.0)), 6.0 - EPS)
		assert_true(_open(step, 0.0), "each Crane starts with open wings at ITS take-off, whatever the others do")
		assert_gte(_flaps(step), 2)


func test_IR136_flapping_changes_no_timing_no_events_no_cells() -> void:
	for id in ["crane", "crane_crane", "orb_crane"]:
		JM.assert_events_unchanged(self, id)
		var r: Dictionary = JM.run(id)
		var stripped: Variant = NA.call_static(self, AS_PATH, "without_flaps", [r.steps])
		if stripped == null:
			return
		assert_eq((stripped as Array).size(), r.steps.size(), "%s: same number of steps" % id)
		for i in range(r.steps.size()):
			var with_flap: Dictionary = (r.steps[i] as Dictionary).duplicate(true)
			with_flap.erase("flap_hz")
			with_flap.erase("wing_textures")   # IR-143: without_flaps strips the wing pictures too
			assert_eq(with_flap, (stripped as Array)[i], "%s step %d: only flap_hz and wing_textures differ" % [id, i])
			assert_false((stripped as Array)[i].has("flap_hz"))
			assert_false((stripped as Array)[i].has("wing_textures"), "IR-143")
		var typed: Array[Dictionary] = []
		typed.assign(stripped)
		assert_eq(AnimationSteps.start_times(typed), AnimationSteps.start_times(r.steps), "%s: start times equal" % id)
		assert_eq(AnimationSteps.total_duration(typed), AnimationSteps.total_duration(r.steps), "%s: plan length equal" % id)
		assert_lte(AnimationSteps.total_duration(r.steps), 3.0 * AnimationSteps.PACE_FACTOR + EPS, "%s: still within the 3.0 s target (IR-128)" % id)


func test_IR136_non_crane_steps_carry_no_flap_rate() -> void:
	var r: Dictionary = JM.run("rocket")
	for s in r.steps:
		assert_false((s as Dictionary).has("flap_hz"), "only Crane flights flap")
