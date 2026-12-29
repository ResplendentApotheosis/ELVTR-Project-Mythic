# GUT tests for IR-187 (3a) and tests 9 and 10 (ADDED 27 Dec 2026, playtest B cause C4; OQ-313 c PROVISIONAL) and the IR-140 note: EVERY made special grows in (0.4 to 1.0 over 0.35 s from its match's pop start), also one made by a cascade match
# or by an effect clear (beam delays, a `with` step, skip_pop); the gliding pieces fade over the last 0.05 s (alpha 1 to 0, scale 1.0 to 0.6) and nothing is freed at alpha above 0.05 or scale above 0.7. A pop-in
# (scale 0.3) is allowed only on a step the compression of IR-171 snapped or squeezed below its floor.
# Plan keys (tests/API_CONTRACT.md section 57): a `special` step has `grow` {"from", "duration", "peak"} (as IR-187 (2)); the made special's clear step has `glide_fade` {"start": 0.10, "duration": 0.05, "scale_to": 0.6, "alpha_to": 0.0}.
# Check: run res://tests/presentation/test_made_special_ir187_c4.gd
extends GutTest

const FP := preload("res://tests/helpers/fuzz_plan.gd")
const R3 := preload("res://tests/helpers/round3.gd")
const P := preload("res://tests/helpers/pace.gd")   # CHANGED 28 Dec 2026 (IR-285): growth 0.40 s
const EPS: float = 0.0005
const FLOOR: float = 0.12
const LEVELS: Array[int] = [2, 3, 6, 10, 15, 18, 20, 21, 25]


func _made_specials(steps: Array) -> Array[int]:
	var out: Array[int] = []
	for i in range(steps.size()):
		var s: Dictionary = steps[i]
		if String(s.type) == "special" and not bool(s.get("finale", false)) and s.get("cell", Vector2i(-1, -1)) != Vector2i(-1, -1):
			out.append(i)
	return out


## A step the compression of IR-171 snapped or squeezed below its floor may pop in.
func _compressed(s: Dictionary) -> bool:
	return bool(s.get("snap", false)) or float(s.get("duration", 1.0)) < FLOOR - EPS


# ---------------------------------------------------------------- 9
func test_IR187_T9_OQ313_a_cascade_or_effect_clear_made_special_grows_from_its_matches_pop_start_with_no_pop_in() -> void:
	# L6 seed 1 move 5 (found by the fuzz: a made special in a cascade / effect clear that popped in from 0.3 before the fix, 79 such non-win moves in the diagnosis)
	var moves: Array[Dictionary] = FP.run(6, 1, 5)
	assert_gte(moves.size(), 5, "level 6 seed 1 has a move 5")
	if moves.size() < 5:
		return
	var steps: Array = moves[4].steps
	var made: Array[int] = _made_specials(steps)
	assert_gt(made.size(), 0, "precondition: the move makes a special")
	for i in made:
		var s: Dictionary = steps[i]
		assert_true(s.has("grow") or _compressed(s), "step %d: the special made at %s grows in (no pop-in with scale 0.3)" % [i, s.get("cell")])
		if s.has("grow"):
			assert_almost_eq(float((s.grow as Dictionary).get("from", 0.0)), 0.4, EPS, "from 0.4")
			assert_almost_eq(float((s.grow as Dictionary).get("duration", 0.0)), P.s(0.35), 0.004, "over 0.40 s (IR-285)")
	for i in range(steps.size()):
		var c: Dictionary = steps[i]
		if String(c.type) == "clear" and c.has("glide_to"):
			var fade: Dictionary = c.get("glide_fade", {})
			assert_false(fade.is_empty(), "step %d: gliding pieces fade over the last 0.05 s" % i)
			assert_almost_eq(float(fade.get("scale_to", -1.0)), 0.6, EPS)
			assert_almost_eq(float(fade.get("alpha_to", -1.0)), 0.0, EPS)


# ---------------------------------------------------------------- 10
func test_IR187_T10_OQ313_200_bot_moves_have_no_special_without_growth_and_no_glide_without_fade() -> void:
	var moves: Array[Dictionary] = []
	for level in LEVELS:
		for sd in [1, 2]:
			moves.append_array(FP.run(level, sd, 12))
			if moves.size() >= 200:
				break
		if moves.size() >= 200:
			break
	assert_gte(moves.size(), 150, "a few hundred moves are played (got %d)" % moves.size())
	var no_grow: Array[String] = []
	var no_fade: Array[String] = []
	var specials: int = 0
	for m in moves:
		for i in _made_specials(m.steps):
			specials += 1
			var s: Dictionary = m.steps[i]
			if not s.has("grow") and not _compressed(s):
				no_grow.append("L%d seed %d move %d step %d" % [m.level, m.seed, m.move, i])
		for i in range(m.steps.size()):
			var c: Dictionary = m.steps[i]
			if String(c.type) == "clear" and c.has("glide_to") and not c.has("glide_fade") and not _compressed(c):
				no_fade.append("L%d seed %d move %d step %d" % [m.level, m.seed, m.move, i])
	assert_gt(specials, 5, "the moves make some specials (got %d)" % specials)
	assert_eq(no_grow.size(), 0, "no made special without the growth step outside snapped or floor-compressed steps: %d: %s" % [no_grow.size(), "; ".join(no_grow.slice(0, 12))])
	assert_eq(no_fade.size(), 0, "no glide without the 0.05 s fade (a full-size removal at a special's cell): %d: %s" % [no_fade.size(), "; ".join(no_fade.slice(0, 12))])
