# GUT tests for IR-170 (owner round 8 item 4): no combo plays a flash (a white or coloured screen/tile flash, a glow burst) before it starts; the combo's first motion
# (the Rocket + Firecracker spin, the first Orb ball, a Crane's take-off, a beam, a blast, the Orb + Orb wave) begins within 0.05 s of the swap step's end.
# NEW plan field (tests/API_CONTRACT.md section 47.4): exactly one step of a combo plan carries "first_motion": true (the combo's first moving step; for Rocket + Firecracker it is the "spin").
# The plan holds no step whose type is "flash", "tint" or "overlay" before that step. Reaction hops (IR-142, IR-151), conversion pop-ins (IR-140) and hit flashes are unchanged.
# Check: run the GUT suite on res://tests/presentation.
extends GutTest

const R3 := preload("res://tests/helpers/round3.gd")
const JM := preload("res://tests/helpers/juice_moves.gd")
const NA := preload("res://tests/helpers/new_api.gd")
const EPS: float = 0.0005
const FLASH_TYPES: Array[String] = ["flash", "tint", "overlay"]

## [label, token A, token B]; the swap is A -> B on neighbouring cells (3,4) and (4,4).
const COMBOS: Array = [
	["Rocket + Firecracker", "R-", "RF"], ["Rocket + Rocket", "R-", "Y|"], ["Firecracker + Firecracker", "RF", "YF"],
	["Jade Orb + Rocket", "O", "Y-"], ["Jade Orb + Firecracker", "O", "YF"], ["Jade Orb + Crane", "O", "YC"], ["Jade Orb + Jade Orb", "O", "O"],
	["Crane + Rocket", "RC", "Y|"], ["Crane + Firecracker", "RC", "YF"], ["Crane + Crane", "RC", "YC"],
]


func _tokens(a: String, b: String) -> Dictionary:
	var out: Dictionary = {}
	out[a] = [[3, 4]]
	if out.has(b):
		(out[b] as Array).append([4, 4])
	else:
		out[b] = [[4, 4]]
	return out


func _play(label: String, a: String, b: String) -> Dictionary:
	return R3.check_events(self, R3.builder(_tokens(a, b)), R3.swap_move(Vector2i(3, 4), Vector2i(4, 4)), label)


func test_IR170_rocket_plus_firecracker_is_swap_then_spin_with_no_flash() -> void:
	var r: Dictionary = _play("Rocket + Firecracker", "R-", "RF")
	var steps: Array = r.steps
	var st: Array[float] = R3.starts(steps)
	var swap: Array[int] = R3.idx(steps, "swap")
	var spin: Array[int] = R3.idx(steps, "spin")
	assert_eq(spin.size(), 1, "one spin")
	assert_eq(swap.size(), 1, "one swap")
	if spin.is_empty() or swap.is_empty():
		return
	for s in steps:
		assert_false(FLASH_TYPES.has(String(s.type)), "no %s step in the plan" % s.type)
	assert_true(bool(steps[spin[0]].get("first_motion", false)), "the spin is the first motion")
	var swap_end: float = st[swap[0]] + float(steps[swap[0]].duration)
	assert_gte(st[spin[0]], swap_end - EPS, "the spin does not start before the swap ends")
	assert_lte(st[spin[0]] - swap_end, 0.05 + EPS, "the spin starts within 0.05 s of the swap's end")
	assert_almost_eq(float(steps[spin[0]].duration), 0.4, EPS, "the spin still lasts 0.4 s")
	assert_eq(AnimationSteps.beam_count(steps[spin[0]]), 6, "and the six beams are unchanged")


func test_IR170_every_combo_has_no_flash_and_its_first_motion_within_0_05_s_of_the_swap() -> void:
	for c in COMBOS:
		var r: Dictionary = _play(c[0], c[1], c[2])
		var steps: Array = r.steps
		var st: Array[float] = R3.starts(steps)
		var first: Array[int] = []
		for i in range(steps.size()):
			assert_false(FLASH_TYPES.has(String(steps[i].type)), "%s: no %s step" % [c[0], steps[i].type])
			if bool(steps[i].get("first_motion", false)):
				first.append(i)
		assert_eq(first.size(), 1, "%s: exactly one first_motion step" % c[0])
		var swap: Array[int] = R3.idx(steps, "swap")
		assert_eq(swap.size(), 1, "%s: one swap step" % c[0])
		if first.size() != 1 or swap.is_empty():
			continue
		var swap_end: float = st[swap[0]] + float(steps[swap[0]].duration)
		assert_lte(st[first[0]] - swap_end, 0.05 + EPS, "%s: the first motion (%s) starts within 0.05 s of the swap's end" % [c[0], steps[first[0]].get("name", steps[first[0]].type)])
		assert_gte(st[first[0]], swap_end - EPS, "%s: and not before it" % c[0])
		if get_fail_count() > 12:
			return


func test_IR170_the_reaction_hop_and_the_pop_in_are_not_flashes_and_still_exist() -> void:
	var blast: Dictionary = R3.check_events(self, R3.builder({"RF": [[4, 4]], "RC": [[5, 5]], "Y|": [[3, 3]]}), R3.tap_move(Vector2i(4, 4)), "blast over a Crane and a Rocket")
	assert_false(R3.idx(blast.steps, "crane_react").is_empty(), "the Crane's hop and flap (IR-151) are still planned")
	assert_false(R3.idx(blast.steps, "special_bounce").is_empty(), "the Rocket's hop (IR-142) is still planned")
	var orb: Dictionary = _play("Orb + Rocket", "O", "Y-")
	var popped: int = 0
	for s in orb.steps:
		if s.has("grow") or s.has("pop_in") or s.type == "pop_in":   # CHANGED (IR-187): the converted special grows (field "grow")
			popped += 1
	assert_gt(popped, 0, "a converted Rocket still appears with its growth (IR-140, IR-187)")


func test_IR170_events_boards_and_coins_equal_the_logic_only_result_for_every_combo() -> void:
	for c in COMBOS:
		var r: Dictionary = _play(c[0], c[1], c[2])
		var logic: BoardModel = R3.board(_tokens(c[1], c[2]))
		var events: Array[BoardEvent] = MatchResolver.swap(logic, Vector2i(3, 4), Vector2i(4, 4))
		assert_eq(JM.sig(r.events), JM.sig(events), "%s: the events equal the logic-only run" % c[0])
		assert_eq(BoardSnapshot.piece_grid(r.board), BoardSnapshot.piece_grid(logic), "%s: the same final board" % c[0])


## WIDENED 30 Dec 2026 (IR-170 rule, IR-331): no plan step of type flash, hit_flash, tint, overlay or white, and none carrying such a key, targets the cell of ANY special
## (swapped or not) in any combo; the view side is in test_no_flash_view_ir331.gd.
func test_IR170_widened_no_combo_plan_step_flashes_a_special_cell() -> void:
	var types: Array[String] = ["flash", "hit_flash", "tint", "overlay", "white"]
	for c in COMBOS:
		var r: Dictionary = _play(c[0], c[1], c[2])
		var specials: Array[Vector2i] = [Vector2i(3, 4), Vector2i(4, 4)]
		for s in r.steps:
			var hit: bool = types.has(String(s.type))
			for k in ["flash", "hit_flash", "tint", "white"]:
				if s.has(k) and s[k] is bool and bool(s[k]):
					hit = true
			if not hit:
				continue
			var targets: Array = []
			if s.has("cell"):
				targets.append(s.cell)
			if s.has("cells"):
				targets.append_array(s.cells)
			for sp in specials:
				assert_false(targets.has(sp) or targets.is_empty(), "%s: a %s step targets the special at %s" % [c[0], s.type, sp])


## ADDED 31 Dec 2026 (IR-371 (4)): Rocket + Rocket plays two beams and still has exactly ONE first_motion step, which is a rocket_fire step within 0.05 s of the swap's end, and no flash step.
func test_IR170_rocket_plus_rocket_two_beams_one_first_motion_a_beam_and_no_flash() -> void:
	var r: Dictionary = _play("Rocket + Rocket", "R-", "Y|")
	var steps: Array = r.steps
	var beams: Array[int] = R3.idx(steps, "fire", "rocket_fire")
	assert_eq(beams.size(), 2, "two rocket_fire steps (IR-371)")
	var first: Array[int] = []
	for i in range(steps.size()):
		assert_false(FLASH_TYPES.has(String(steps[i].type)), "no %s step" % steps[i].type)
		if bool(steps[i].get("first_motion", false)):
			first.append(i)
	assert_eq(first.size(), 1, "exactly one first_motion step")
	if first.size() == 1:
		assert_eq(String(steps[first[0]].get("name", "")), "rocket_fire", "the first motion is a beam")
