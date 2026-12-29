# GUT tests for IR-331 (29 Dec 2026, OWNER DECISION, GDD row 184, "just like real physics"; REPLACES IR-142's 0.3-cell hop and its tint flash, so test_special_hop_ir142.gd is deleted): a special
# (Rocket, Firecracker, Jade Orb, Paper Crane) touched by another special's beam, blast or landing BOUNCES away from the source along the line source -> touched cell by 15 to 25 percent of a cell in
# 0.15 s, comes back in 0.2 s with ONE small overshoot (at most 0.05 cell), and shows NO white or tint flash. One plan step per touched special per hit:
#   {"type": "special_bounce", "cell": Vector2i, "kind": String, "source_cell": Vector2i, "dir": Vector2 (unit vector from the source toward the touched cell), "distance": 0.15..0.25 (cells),
#    "out": 0.15, "back": 0.2, "overshoots": 1, "overshoot": <= 0.05 (cells), "start": absolute plan seconds (the contact frame of IR-169 (1))}
# `PictureTimeline.all_pictures_at(...)` shows the touched picture's `cell` offset by the bounce. AnimationSteps.without_bounce also removes "special_bounce". What follows the bounce (when a Firecracker blasts
# or a Rocket fires) is OQ-381 (c) and is NOT asserted except the Crane's 0.35 s floor. The old hop timing tests (rocket_wait, IR-169, IR-181, IR-189) still name "special_hop": the engineer renames the contact marker.
# Check: run res://tests/presentation/test_special_bounce_ir331.gd
extends GutTest

const R3 := preload("res://tests/helpers/round3.gd")
const JM := preload("res://tests/helpers/juice_moves.gd")
const FRAME: float = 1.0 / 60.0
const EPS: float = 0.0005
const FLASH_KEYS: Array[String] = ["flash", "hit_flash", "tint", "modulate", "white"]


func _bounces(steps: Array) -> Array[int]:
	return R3.idx(steps, "special_bounce")


func _bounce_at(steps: Array, cell: Vector2i) -> int:
	for i in _bounces(steps):
		if steps[i].cell == cell:
			return i
	return -1


func _check_fields(r: Dictionary, i: int, label: String) -> void:
	var s: Dictionary = r.steps[i]
	var st: Array[float] = R3.starts(r.steps)
	assert_between(float(s.get("distance", 0.0)), 0.15 - EPS, 0.25 + EPS, "%s: it moves 15 to 25 percent of a cell" % label)
	assert_almost_eq(float(s.get("out", 0.0)), 0.15, EPS, "%s: out 0.15 s" % label)
	assert_almost_eq(float(s.get("back", 0.0)), 0.2, EPS, "%s: back 0.2 s" % label)
	assert_eq(int(s.get("overshoots", -1)), 1, "%s: one overshoot" % label)
	assert_lte(float(s.get("overshoot", 9.0)), 0.05 + EPS, "%s: the overshoot is at most 0.05 cell" % label)
	assert_almost_eq(float(s.get("start", -1.0)), st[i], 1.0 / 60.0, "%s: starts in the contact frame (the step's start)" % label)
	var away: Vector2 = Vector2(s.cell - s.source_cell).normalized()
	assert_gt(Vector2(s.dir).dot(away), 0.99, "%s: the direction %s points away from the source %s (toward the touched cell)" % [label, s.dir, s.source_cell])
	for k in FLASH_KEYS:
		assert_false(s.has(k), "%s: the bounce step has no %s (no white or tint flash)" % [label, k])


## The touched picture's offset along `dir` (cells) in each frame of the bounce; also reports whether the picture was seen.
func _offsets(r: Dictionary, i: int) -> Array[float]:
	var s: Dictionary = r.steps[i]
	var out: Array[float] = []
	var t: float = float(R3.starts(r.steps)[i])
	var end: float = t + float(s.out) + float(s.back) + 0.05
	while t <= end:
		var found: bool = false
		for p in PictureTimeline.all_pictures_at(r.steps, t, r.before):
			if p.home == s.cell and String(p.layer) != "fading" and not bool(p.get("hidden", false)) and String(p.layer) != "waiting":
				out.append((p.cell - Vector2(s.cell)).dot(Vector2(s.dir)))
				found = true
				break
		if not found:
			out.append(NAN)
		t += FRAME
	return out


func _no_flash_in_plan(steps: Array, cell: Vector2i, label: String) -> void:
	for s in steps:
		if ["hit_flash", "flash", "tint", "special_hop"].has(String(s.type)):
			assert_ne(s.get("cell", Vector2i(-9, -9)), cell, "%s: a %s step on the touched special's cell (no flash, no hop)" % [label, s.type])


# ---------------------------------------------------------------- test 1: a Rocket firing right over a Crane

func test_IR331_1_a_row_rocket_over_a_crane_bounces_it_right_and_the_crane_still_flies_after_0_35_s() -> void:
	var r: Dictionary = R3.check_events(self, R3.builder({"R-": [[2, 4]], "RC": [[6, 4]]}), R3.tap_move(Vector2i(2, 4)), "rocket over a crane")
	assert_eq(_bounces(r.steps).size(), 1, "one special_bounce")
	var i: int = _bounce_at(r.steps, Vector2i(6, 4))
	assert_gte(i, 0, "a bounce on the Crane at (6,4)")
	if i < 0:
		return
	_check_fields(r, i, "crane at (6,4)")
	assert_eq(Vector2(r.steps[i].dir), Vector2(1, 0), "a row beam from the left pushes it right")
	assert_eq(r.steps[i].source_cell, Vector2i(2, 4))
	_no_flash_in_plan(r.steps, Vector2i(6, 4), "crane")
	var st: Array[float] = R3.starts(r.steps)
	var reacts: Array[int] = R3.idx(r.steps, "crane_react")
	assert_eq(reacts.size(), 1, "the Crane still reacts and flies (IR-151)")
	if not reacts.is_empty() and r.steps[reacts[0]].has("take_off"):
		assert_gte(float(r.steps[reacts[0]].take_off), st[i] + 0.35 - EPS, "the Crane takes off after the 0.35 s bounce")


func test_IR331_1b_a_rocket_from_the_right_pushes_the_crane_left_and_a_column_beam_pushes_up_or_down() -> void:
	var r: Dictionary = R3.check_events(self, R3.builder({"R-": [[7, 4]], "RC": [[3, 4]]}), R3.tap_move(Vector2i(7, 4)), "rocket from the right")
	var i: int = _bounce_at(r.steps, Vector2i(3, 4))
	assert_gte(i, 0)
	if i >= 0:
		_check_fields(r, i, "crane left of the rocket")
		assert_eq(Vector2(r.steps[i].dir), Vector2(-1, 0), "from the right it is pushed left")
	var c: Dictionary = R3.check_events(self, R3.builder({"R|": [[4, 2]], "RC": [[4, 6]]}), R3.tap_move(Vector2i(4, 2)), "column rocket")
	var j: int = _bounce_at(c.steps, Vector2i(4, 6))
	assert_gte(j, 0)
	if j >= 0:
		_check_fields(c, j, "crane below a column rocket")
		assert_eq(Vector2(c.steps[j].dir), Vector2(0, 1), "a column beam from above pushes it down")


# ---------------------------------------------------------------- test 2: a Firecracker hit, no flash before its own blast

func test_IR331_2_a_firecracker_blast_over_a_second_firecracker_bounces_it_away_from_the_blast_and_back() -> void:
	var r: Dictionary = R3.check_events(self, R3.builder({"RF": [[4, 4]], "YF": [[5, 4]]}), R3.tap_move(Vector2i(4, 4)), "firecracker over firecracker")
	var i: int = _bounce_at(r.steps, Vector2i(5, 4))
	assert_gte(i, 0, "a bounce on the second Firecracker")
	if i < 0:
		return
	_check_fields(r, i, "second firecracker")
	_no_flash_in_plan(r.steps, Vector2i(5, 4), "firecracker")
	var offs: Array[float] = _offsets(r, i)
	var peak: float = 0.0
	var seen_nan: int = 0
	for o in offs:
		if is_nan(o):
			seen_nan += 1
		else:
			peak = maxf(peak, o)
	assert_eq(seen_nan, 0, "the Firecracker's picture is on screen in every frame of its bounce")
	assert_between(peak, 0.15 - 0.02, 0.25 + 0.05 + 0.02, "the picture moves away from the blast centre by 0.15 to 0.25 cell (peak %.3f)" % peak)


# ---------------------------------------------------------------- test 3: every touched special moves away from ITS OWN source, never toward it

func test_IR331_3_each_touched_special_bounces_away_from_its_own_source() -> void:
	var r: Dictionary = R3.check_events(self, R3.builder({"R-": [[1, 4]], "RC": [[4, 4]], "YC": [[7, 4]], "RF": [[5, 4]]}), R3.tap_move(Vector2i(1, 4)), "rocket over three specials")
	assert_gte(_bounces(r.steps).size(), 2, "at least two touched specials bounce")
	for i in _bounces(r.steps):
		_check_fields(r, i, "touched special at %s" % r.steps[i].cell)
	var seen: Dictionary = {}
	for i in _bounces(r.steps):
		seen[r.steps[i].cell] = int(seen.get(r.steps[i].cell, 0)) + 1
	for c in seen:
		assert_eq(seen[c], 1, "one bounce per touched special per hit (IR-45): %s" % c)


# ---------------------------------------------------------------- test 4: sampling every frame

func test_IR331_4_the_touched_picture_never_leaves_0_25_cell_plus_the_overshoot_and_rests_at_its_cell() -> void:
	var r: Dictionary = R3.play(R3.builder({"R-": [[2, 4]], "RC": [[6, 4]], "RF": [[4, 4]]}), R3.tap_move(Vector2i(2, 4)))
	var bounces: Array[int] = _bounces(r.steps)
	assert_gt(bounces.size(), 0, "bounces are planned")
	for i in bounces:
		if String(r.steps[i].kind) == "crane":
			continue   # a Crane's lifted copy is carried by its own flight (IR-151); the plan fields above cover it
		var offs: Array[float] = _offsets(r, i)
		var worst: float = 0.0
		for o in offs:
			if not is_nan(o):
				worst = maxf(worst, absf(o))
		assert_lte(worst, 0.25 + 0.05 + 0.01, "offset at most 0.25 cell plus the overshoot (worst %.3f)" % worst)
		var last: float = offs[offs.size() - 1] if not offs.is_empty() else NAN
		if not is_nan(last):
			assert_almost_eq(last, 0.0, 0.01, "at the end the picture is back on its resting cell")


# ---------------------------------------------------------------- test 5: nothing else changes

func test_IR331_5_the_bounces_add_no_time_and_change_no_event() -> void:
	var r: Dictionary = R3.check_events(self, R3.builder({"R-": [[2, 4]], "RC": [[6, 4]], "RF": [[4, 4]]}), R3.tap_move(Vector2i(2, 4)), "rocket over specials")
	assert_false(_bounces(r.steps).is_empty(), "the plan holds bounces")
	if _bounces(r.steps).is_empty():
		return
	var stripped: Array[Dictionary] = AnimationSteps.without_bounce(r.steps)
	assert_true(R3.idx(stripped, "special_bounce").is_empty(), "without_bounce removes the bounces")
	assert_almost_eq(JM.total(r.steps), JM.total(stripped), 0.0005, "the plan ends at the same time without the bounces")
	var a: Array[float] = R3.starts(r.steps)
	var b: Array[float] = R3.starts(stripped)
	var k: int = 0
	for i in range(r.steps.size()):
		if ["special_bounce", "crane_react", "crane_thud"].has(String(r.steps[i].type)):   # IR-148: without_bounce strips these three step types
			continue
		assert_almost_eq(a[i], b[k], 0.0005, "step %d starts at the same time" % i)
		k += 1


func test_IR331_6_a_plain_piece_or_a_covered_special_never_bounces_and_no_old_hop_exists() -> void:
	var r: Dictionary = R3.play(R3.builder({"R-": [[1, 4]]}), R3.tap_move(Vector2i(1, 4)))
	assert_true(_bounces(r.steps).is_empty(), "no special in the line, no bounce")
	assert_true(R3.idx(r.steps, "special_hop").is_empty(), "the 0.3-cell hop no longer exists")
	var build: Callable = func() -> BoardModel:
		var b: BoardModel = R3.board({"R-": [[1, 4]], "RF": [[5, 4]]})
		b.set_overlay(5, 4, "OB03", 1)
		return b
	var c: Dictionary = R3.check_events(self, build, R3.tap_move(Vector2i(1, 4)), "covered firecracker")
	assert_eq(_bounce_at(c.steps, Vector2i(5, 4)), -1, "a Firecracker under moss is not set off (IR-52), so it does not bounce")
