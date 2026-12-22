# GUT tests for IR-163 (owner playtest 22 Dec 2026): a Crane that carries a Rocket or Firecracker is drawn holding it SMALL under its body
# (about 45% of the Crane's size); the item moves, rotates and lands with the Crane, is never drawn twice, and the flap does not resize it.
# Presentation only: events, hits and coins equal the logic-only run; the order rule of IR-137 is unchanged (landing first, then the fire).
# NEW API (tests/API_CONTRACT.md section 46):
#   the crane_takeoff step holds "carry_view": {"scale": 0.45, "anchor": "under", "follows_crane": true} when "carried" is rocket/firecracker, no "carry_view" otherwise
#   AnimationSteps.crane_state_at(flight: Dictionary, t: float) -> {"pos": Vector2, "rotation": float, "size": Vector2, "bottom_center": Vector2}   (cell units, t after take-off)
#   AnimationSteps.carried_state_at(steps: Array, flight: Dictionary, t: float) -> {"visible": bool, "kind": String ("none" | the carried look kind, e.g. "firecracker",
#       "rocket_col"), "pos": Vector2, "scale": float (item size / Crane base size), "size": Vector2, "rotation": float, "top_center": Vector2, "crane_in_front": bool}
#   AnimationSteps.without_carry_view(steps: Array[Dictionary]) -> Array[Dictionary]   the same plan with every "carry_view" removed (nothing else differs, same times)
#   the fire step that follows the landing holds "carry_grow": {"from": 0.45, "to": 1.0, "time": <= 0.10}
# Check: run the GUT suite on res://tests/presentation.
extends GutTest

const PA := preload("res://tests/helpers/picture_api.gd")
const R3 := preload("res://tests/helpers/round3.gd")
const JM := preload("res://tests/helpers/juice_moves.gd")
const NA := preload("res://tests/helpers/new_api.gd")
const FRAME: float = 1.0 / 60.0
const EPS: float = 0.0005


func _carried(steps: Array, flight: Dictionary, t: float) -> Dictionary:
	var v: Variant = NA.script(R3.AS_PATH).call("carried_state_at", steps, flight, t)
	return v if v is Dictionary else {}


func _crane(flight: Dictionary, t: float) -> Dictionary:
	var v: Variant = NA.script(R3.AS_PATH).call("crane_state_at", flight, t)
	return v if v is Dictionary else {}


func _need_state_api() -> bool:
	return R3.need(self, "carried_state_at") and R3.need(self, "crane_state_at")


func test_IR163_crane_plus_firecracker_the_item_is_small_under_the_crane_and_turns_with_it() -> void:
	var p: Dictionary = PA.crane_firecracker()
	var flight_i: int = PA.step_index(p.steps, "fire", "crane_takeoff")
	assert_gte(flight_i, 0)
	if flight_i < 0 or not _need_state_api():
		return
	var flight: Dictionary = p.steps[flight_i]
	assert_eq(flight.get("carried", ""), "firecracker")
	var view: Dictionary = flight.get("carry_view", {})
	assert_almost_eq(float(view.get("scale", 0.0)), 0.45, EPS, "the plan names the 45% size")
	assert_eq(view.get("anchor", ""), "under")
	assert_true(bool(view.get("follows_crane", false)))
	var d: float = float(flight.duration)
	var size_first: Vector2 = Vector2.ZERO
	var n: int = 0
	var t: float = 0.0
	while t <= d + 0.0001:
		var item: Dictionary = _carried(p.steps, flight, t)
		var crane: Dictionary = _crane(flight, t)
		assert_true(bool(item.get("visible", false)), "t=%.3f: the carried Firecracker is drawn" % t)
		assert_eq(item.get("kind", ""), "firecracker")
		assert_between(float(item.get("scale", 0.0)), 0.40 - EPS, 0.50 + EPS, "t=%.3f: size about 45%% of the Crane (0.40 to 0.50)" % t)
		assert_almost_eq(float(item.get("rotation", 99.0)), float(crane.get("rotation", -99.0)), 0.0001, "t=%.3f: it turns with the Crane" % t)
		var item_h: float = float((item.get("size", Vector2.ZERO) as Vector2).y)
		assert_gt(item_h, 0.0)
		var gap: float = (item.get("top_center", Vector2(99, 99)) as Vector2).distance_to(crane.get("bottom_center", Vector2.ZERO))
		assert_lte(gap, 0.15 * item_h + EPS, "t=%.3f: its top-centre hangs from the Crane's bottom-centre (within 15%% of its height)" % t)
		assert_true(bool(item.get("crane_in_front", false)), "the Crane is drawn in front, the item hangs from the claws")
		if n == 0:
			size_first = item.get("size", Vector2.ZERO)
		else:
			assert_almost_eq((item.get("size", Vector2.ZERO) as Vector2).x, size_first.x, 0.0001, "t=%.3f: its size stays the same for the whole flight" % t)
			assert_almost_eq((item.get("size", Vector2.ZERO) as Vector2).y, size_first.y, 0.0001)
		n += 1
		if get_fail_count() > 5:
			return
		t = float(n) * FRAME


func test_IR163_the_firecracker_has_exactly_one_picture_in_every_frame_and_is_gone_from_its_cell_at_take_off() -> void:
	var p: Dictionary = PA.crane_firecracker()
	var st: Array[float] = R3.starts(p.steps)
	var take: int = PA.step_index(p.steps, "fire", "crane_takeoff")
	var blast: int = PA.step_index(p.steps, "fire", "blast")
	assert_true(take >= 0 and blast >= 0)
	if take < 0 or blast < 0 or not PA.need(self, "board_at") or not PA.need(self, "moving_at"):
		return
	var old_cell: Vector2i = Vector2i(2, 6)   # the swap puts the Firecracker here
	var t: float = 0.0
	var k: int = 0
	while t < st[blast] - 0.0001:
		assert_eq(PA.count_kind(p.steps, "firecracker", t, p.before), 1, "t=%.3f: exactly one Firecracker picture" % t)
		var on_old: Array = PA.keys(PA.pictures_at(p.steps, old_cell, t, p.before))
		if t >= st[take]:
			for key in on_old:
				assert_false(String(key).begins_with("firecracker"), "t=%.3f: no Firecracker on its old cell after take-off" % t)
			for key2 in PA.keys(PA.pictures_at(p.steps, Vector2i(2, 7), t, p.before)):
				assert_false(String(key2).begins_with("crane"), "t=%.3f: the Crane's own cell holds nothing while it is in the air" % t)
		elif t >= st[take] - 0.2 and t >= 0.121:
			assert_true(on_old.has("firecracker:"), "t=%.3f: before take-off the Firecracker is on its cell" % t)
		if get_fail_count() > 5:
			return
		k += 1
		t = float(k) * FRAME


func test_IR163_a_flap_on_every_frame_does_not_resize_the_item_and_the_carry_adds_no_time() -> void:
	var p: Dictionary = PA.crane_firecracker()
	var flight_i: int = PA.step_index(p.steps, "fire", "crane_takeoff")
	if flight_i < 0 or not _need_state_api() or not R3.need(self, "without_carry_view"):
		return
	var steps: Array = p.steps
	var plain: Array = NA.script(R3.AS_PATH).call("without_carry_view", steps)
	assert_eq(plain.size(), steps.size(), "only the carry view is removed")
	assert_almost_eq(JM.total(steps), JM.total(plain), EPS, "the carry adds no time")
	var a: Array[float] = R3.starts(steps)
	var b: Array[float] = R3.starts(plain)
	for i in range(a.size()):
		assert_almost_eq(a[i], b[i], EPS, "step %d starts at the same time" % i)
	var f0: Dictionary = steps[flight_i]
	var f1: Dictionary = plain[flight_i]
	assert_eq(f0.from, f1.from)
	assert_eq(f0.to, f1.to)
	assert_almost_eq(float(f0.duration), float(f1.duration), EPS)
	var flap: Dictionary = f0.duplicate(true)
	flap["flap_hz"] = 6.0
	var opens: int = 0
	var last: bool = AnimationSteps.wing_open(flap, 0.0)
	var base_size: Vector2 = _carried(steps, f0, 0.0).get("size", Vector2.ZERO)
	var n: int = 0
	var t: float = 0.0
	while t <= float(f0.duration):
		var open: bool = AnimationSteps.wing_open(flap, t)
		if open != last:
			opens += 1
		last = open
		var item: Dictionary = _carried(steps, flap, t)
		assert_almost_eq((item.get("size", Vector2.ZERO) as Vector2).x, base_size.x, 0.0001, "t=%.3f: the flap does not change the item's size" % t)
		assert_almost_eq(float(item.get("scale", 0.0)), 0.45, 0.05, "t=%.3f: scale stays 0.45" % t)
		n += 1
		t = float(n) * FRAME
	assert_gt(opens, 4, "the Crane really flaps during the flight (6 flaps a second)")


func test_IR163_crane_plus_rocket_lands_with_the_crane_and_grows_in_the_fire_step() -> void:
	var p: Dictionary = PA.crane_rocket()
	var steps: Array = p.steps
	var take: int = PA.step_index(steps, "fire", "crane_takeoff")
	var land: int = PA.step_index(steps, "fire", "crane_landing")
	var fire: int = PA.step_index(steps, "fire", "rocket_fire")
	assert_true(take >= 0 and land >= 0 and fire >= 0)
	if take < 0 or land < 0 or fire < 0 or not _need_state_api() or not PA.need(self, "board_at"):
		return
	assert_eq(steps[take].get("carried", ""), "rocket")
	var item: Dictionary = _carried(steps, steps[take], 0.2)
	assert_eq(item.get("kind", ""), "rocket_col", "the small picture keeps the column icon")
	var st: Array[float] = R3.starts(steps)
	var landing_end: float = st[land] + float(steps[land].duration)
	assert_gte(st[fire], landing_end - EPS, "the fire starts at or after the landing step's end (IR-137)")
	assert_lte(st[fire] - landing_end, 0.10 + EPS, "and at most 0.10 s later")
	var cell: Vector2i = steps[land].cell
	var at_end: Array = PA.pictures_at(steps, cell, landing_end + 0.001, p.before)
	assert_eq(PA.keys(at_end), ["rocket_col:"], "at the landing step's end only the Rocket is on the landing cell (the Crane is gone)")
	if not at_end.is_empty():
		assert_almost_eq(float(at_end[0].get("scale", 0.0)), 0.45, 0.05, "still small at that moment")
	var grow: Dictionary = steps[fire].get("carry_grow", {})
	assert_almost_eq(float(grow.get("from", 0.0)), 0.45, 0.05)
	assert_almost_eq(float(grow.get("to", 0.0)), 1.0, EPS)
	assert_lte(float(grow.get("time", 9.0)), 0.10 + EPS, "full size within 0.10 s of its fire step")
	var grown: Array = PA.pictures_at(steps, cell, st[fire] + 0.10, p.before)
	if not grown.is_empty():
		assert_almost_eq(float(grown[0].get("scale", 0.0)), 1.0, 0.03, "the Rocket is at full size 0.10 s after its fire step starts")


func test_IR163_crane_plus_orb_and_crane_plus_crane_carry_nothing() -> void:
	if not _need_state_api():
		return
	for id in ["orb_crane", "crane_crane"]:
		var r: Dictionary = JM.run(id)
		var takes: Array[int] = R3.idx(r.steps, "fire", "crane_takeoff")
		assert_false(takes.is_empty(), "%s: Cranes fly" % id)
		for i in takes:
			assert_eq(String(r.steps[i].get("carried", "none")), "none", "%s: carried none" % id)
			assert_false(r.steps[i].has("carry_view"), "%s: no carry view" % id)
			assert_false(bool(_carried(r.steps, r.steps[i], 0.1).get("visible", true)), "%s: no item picture on any Crane" % id)


func test_IR163_a_crane_tapped_alone_or_set_off_by_a_blast_carries_nothing() -> void:
	if not _need_state_api():
		return
	var tapped: Dictionary = JM.run("crane")
	var blasted: Dictionary = R3.play(R3.builder({"RF": [[4, 4]], "RC": [[4, 5]]}), R3.tap_move(Vector2i(4, 4)))
	for r in [tapped, blasted]:
		var takes: Array[int] = R3.idx(r.steps, "fire", "crane_takeoff")
		assert_false(takes.is_empty(), "a Crane flies")
		for i in takes:
			assert_eq(String(r.steps[i].get("carried", "none")), "none")
			assert_false(r.steps[i].has("carry_view"))
			assert_false(bool(_carried(r.steps, r.steps[i], 0.1).get("visible", true)), "no item picture")


func test_IR163_events_hits_and_coins_equal_the_logic_only_run_and_the_combo_fits_3_s() -> void:
	for tok in ["YF", "Y|"]:
		var build: Callable = func() -> BoardModel:
			var b: BoardModel = R3.board({"RC": [[2, 6]], tok: [[2, 7]]})
			b.add_content("OB02", 6, 2, 1)
			b.goals = ["OB02"]
			return b
		var r: Dictionary = R3.check_events(self, build, R3.swap_move(Vector2i(2, 7), Vector2i(2, 6)), "Crane + %s" % tok)
		assert_lte(JM.total(r.steps), 3.0 + EPS, "Crane + %s: at most 3.0 s (IR-128)" % tok)
