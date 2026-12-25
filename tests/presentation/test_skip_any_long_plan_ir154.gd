# GUT tests for IR-154 (playtest round 4): a Skip button shows from the start of any plan longer than 1.5 s (not only combos and the finale); a combo
# keeps its Skip even under 1.5 s; a plain 3-match never shows it; tapping Skip applies the whole result at once. Presentation only.
# NEW API (tests/API_CONTRACT.md section 42.16):
#   AnimationSteps.needs_skip(steps: Array[Dictionary]) -> bool      true when AnimationSteps.is_combo(steps) or the plan (debris excluded) is longer than 1.5 s
#   AnimationSteps.skip_visible_from(steps: Array[Dictionary]) -> float   0.0 (from the start of the plan) when needs_skip, else -1.0
#   the greybox scene decides to show the button with AnimationSteps.needs_skip (not with is_combo alone)
#   skip_at(steps, t) already exists (IR-128): it applies every step and carries the finished board
# Check: run the GUT suite on res://tests/presentation.
extends GutTest

const R3 := preload("res://tests/helpers/round3.gd")
const JM := preload("res://tests/helpers/juice_moves.gd")
const NA := preload("res://tests/helpers/new_api.gd")
const EPS: float = 0.0005


func _needs(steps: Array) -> bool:
	var v: Variant = NA.call_static(self, R3.AS_PATH, "needs_skip", [steps])
	return v == true


func _from(steps: Array) -> float:
	var v: Variant = NA.call_static(self, R3.AS_PATH, "skip_visible_from", [steps])
	return float(v) if v != null else -999.0


func _wait(seconds: float) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	out.append({"type": "wait", "duration": seconds})
	return out


## A 9x9 board (seed 1, 20 of each of 4 colours, no match at the start) where the swap (1,4) <-> (2,4) makes a match and then 4 cascades
## (found by searching the real MatchResolver; a plan of about 2.5 s).
func _four_cascades() -> Callable:
	return func() -> BoardModel:
		var b: BoardModel = R3.BB.with_counts({"R": 20, "Y": 20, "B": 20, "G": 20}, {}, 9, 9, 1)
		b.palette = ["R", "Y", "B", "G"]
		return b


func test_IR154_a_plain_three_match_shows_no_skip() -> void:
	var r: Dictionary = JM.run("plain")
	JM.assert_events_unchanged(self, "plain")
	assert_lte(JM.total(r.steps), 1.0 + EPS)
	assert_false(_needs(r.steps), "a plain 3-match (at most 1.0 s) never shows Skip")
	assert_lt(_from(r.steps), 0.0, "and there is no start time")


func test_IR154_a_move_with_four_cascades_shows_skip_from_the_first_step_and_skip_applies_the_whole_result() -> void:
	var r: Dictionary = R3.check_events(self, _four_cascades(), R3.swap_move(Vector2i(1, 4), Vector2i(2, 4)), "four cascades")
	var matches: int = R3.of_type(r.events, "match").size()
	assert_gte(matches, 5, "the swap match plus four cascades (got %d matches)" % matches)
	var total: float = JM.total(r.steps)
	assert_gt(total, 1.5, "the plan is longer than 1.5 s (%.2f s)" % total)
	assert_true(_needs(r.steps), "Skip shows")
	assert_almost_eq(_from(r.steps), 0.0, EPS, "from the start of the plan")
	var skipped: Dictionary = AnimationSteps.skip_at(r.steps, 0.5)
	assert_eq(skipped.get("applied", -1), r.steps.size(), "a tap at 0.5 s applies every step")
	assert_eq(skipped.get("grid", {}), BoardSnapshot.piece_grid(r.board), "the board at once equals the board at the end of the full plan")


func test_IR154_a_plan_of_exactly_1_5_s_shows_no_skip_and_1_6_s_does() -> void:
	assert_false(_needs(_wait(1.5)), "1.5 s: no Skip")
	assert_true(_needs(_wait(1.6)), "1.6 s: Skip")
	assert_false(_needs(_wait(1.0)))
	assert_lt(_from(_wait(1.5)), 0.0)
	assert_almost_eq(_from(_wait(1.6)), 0.0, EPS)


func test_IR154_the_plan_length_is_the_whole_plan_not_one_step() -> void:
	var steps: Array[Dictionary] = []
	for i in range(4):
		steps.append({"type": "wait", "duration": 0.5})
	assert_true(_needs(steps), "four 0.5 s steps are a 2.0 s plan: Skip")


func test_IR154_debris_does_not_count_towards_the_1_5_s() -> void:
	var steps: Array[Dictionary] = _wait(1.0)
	steps.append({"type": "debris", "particles": [], "duration": 0.9, "blocks": false, "lead": 0.0, "with": 0})
	assert_false(_needs(steps), "particles never count towards a plan's length (IR-133)")


func test_IR154_every_combo_keeps_its_skip_even_under_1_5_s() -> void:
	for id in ["orb_orb", "orb_rocket", "orb_firecracker", "orb_crane", "crane_crane"]:
		var r: Dictionary = JM.run(id)
		JM.assert_events_unchanged(self, id)
		assert_true(_needs(r.steps), "%s: a combo shows Skip (IR-128)" % id)
		assert_almost_eq(_from(r.steps), 0.0, EPS, "%s: from the start" % id)
	var steps: Array[Dictionary] = _wait(0.3)
	steps.append({"type": "fire", "name": "combo", "duration": 0.9})
	assert_true(_needs(steps), "a combo of 1.2 s shows Skip")


func test_IR154_a_rocket_tap_plan_is_judged_by_its_own_length() -> void:
	var r: Dictionary = JM.run("rocket")
	var total: float = JM.total(r.steps)
	assert_eq(_needs(r.steps), total > 1.5 or AnimationSteps.is_combo(r.steps), "Skip shows exactly when the plan is longer than 1.5 s (%.2f s) or is a combo" % total)


func test_IR154_the_scene_decides_with_needs_skip() -> void:
	var found: int = 0
	var dir: DirAccess = DirAccess.open("res://scenes/greybox")
	assert_not_null(dir)
	if dir == null:
		return
	for f in dir.get_files():
		if f.ends_with(".gd") and FileAccess.get_file_as_string("res://scenes/greybox/" + f).contains("needs_skip"):
			found += 1
	assert_gte(found, 1, "a greybox script shows the Skip button through AnimationSteps.needs_skip")
