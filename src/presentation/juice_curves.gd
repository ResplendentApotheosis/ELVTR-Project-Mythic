# The small curves behind the "juice" of the board (IR-139 to IR-154): swap ease, pop scale, landing squash, spawn growth, pop-in,
# Crane thud spring, spin angle, and the names of Godot's tween curves. Pure maths, no nodes: AnimationSteps wraps these.
# Check: run the GUT suite on res://tests/presentation (test_swap_ease_ir145, test_pop_scale_ir146, test_land_bounce_ir147 and friends).
class_name JuiceCurves
extends RefCounted

const BACK_STRENGTH: float = 1.70158   # Godot's own "back" curve: about 10% overshoot
const POP_KEYS: Array = [[0.0, 1.0], [0.25, 0.92], [0.60, 1.20], [1.0, 0.0]]
## EXPERIMENT v2-1 (landing and fall), ON by default; turn it off with the "Landing v2" tick in the debug panel / Settings (or LANDING_V2 = false) to get the v1 numbers back.
static var LANDING_V2: bool = true
const SQUASH_TIME: float = 0.04    # v2 (v1: 0.06)
const RETURN_TIME: float = 0.07    # v2 (v1: 0.10)
const SETTLE_TIME: float = 0.12
const DROP_PEAK: float = 0.025     # v2 (v1: 0.04)
const SQUASH_VEC: Vector2 = Vector2(1.07, 0.93)   # v2 (v1: 1.12 x 0.88)
const V1_SQUASH_TIME: float = 0.06
const V1_RETURN_TIME: float = 0.10
const V1_DROP_PEAK: float = 0.04
const V1_SQUASH_VEC: Vector2 = Vector2(1.12, 0.88)
const SPAWN_FROM: float = 0.6
const SPAWN_TIME: float = 0.15 * AnimationSteps.PACE_FACTOR   # IR-285: 0.17 s
const POP_IN_PEAK_AT: float = 0.18
const POP_IN_TIME: float = 0.3
const THUD_TIME: float = 0.18
const THUD_PX: float = 3.0


## Ease-out-back from 0 to 1 with a given strength `c1` (0 = no overshoot). Exactly 1.0 from t = 1 on, 0 before t = 0.
static func back_out(t: float, c1: float = BACK_STRENGTH) -> float:
	if t <= 0.0:
		return 0.0
	if t >= 1.0:
		return 1.0
	var u: float = t - 1.0
	return 1.0 + (c1 + 1.0) * u * u * u + c1 * u * u


## The strength whose highest point is `overshoot` above 1.0 (found by halving; 0.10 gives about 1.70).
static func back_strength(overshoot: float) -> float:
	if overshoot <= 0.0:
		return 0.0
	var low: float = 0.0
	var high: float = 12.0
	for _i in range(40):
		var mid: float = (low + high) / 2.0
		var peak: float = 4.0 * mid * mid * mid / (27.0 * (mid + 1.0) * (mid + 1.0))
		if peak < overshoot:
			low = mid
		else:
			high = mid
	return (low + high) / 2.0


static func swap_ease(t: float, overshoot: float = 0.10) -> float:
	return back_out(t, back_strength(overshoot))


## Straight lines between keys [[share, scale], ...].
static func _keyed(keys: Array, share: float) -> float:
	var s: float = clampf(share, 0.0, 1.0)
	for i in range(keys.size() - 1):
		var a: Array = keys[i]
		var b: Array = keys[i + 1]
		if s <= float(b[0]):
			var span: float = maxf(float(b[0]) - float(a[0]), 0.0001)
			return lerpf(float(a[1]), float(b[1]), (s - float(a[0])) / span)
	return float((keys[keys.size() - 1] as Array)[1])


static func pop_scale(share: float) -> float:
	return _keyed(POP_KEYS, share)


## The pop of a piece that already has scale `start_scale` (its landing bounce was cut short).
static func pop_scale_from(start_scale: float, share: float) -> float:
	return _keyed([[0.0, start_scale], [0.25, start_scale * 0.92], [0.60, 1.20], [1.0, 0.0]], share)


## The landing: squash to (1.12, 0.88) in 0.06 s, back to (1, 1) with a back ease by 0.16 s; "drop" = the share of a cell the
## piece dips below its cell (one overshoot, 4%, back by 0.12 s).
static func land_offset(t: float) -> Dictionary:
	var sq: float = SQUASH_TIME if LANDING_V2 else V1_SQUASH_TIME
	var rt: float = RETURN_TIME if LANDING_V2 else V1_RETURN_TIME
	var vec: Vector2 = SQUASH_VEC if LANDING_V2 else V1_SQUASH_VEC
	var peak: float = DROP_PEAK if LANDING_V2 else V1_DROP_PEAK
	var scale: Vector2 = Vector2.ONE
	if t > 0.0 and t < sq:
		var k: float = t / sq
		var e: float = 1.0 - (1.0 - k) * (1.0 - k)
		scale = Vector2.ONE.lerp(vec, e)
	elif t >= sq and t < sq + rt:
		var e: float = back_out((t - sq) / rt)
		scale = vec.lerp(Vector2.ONE, e)
	var drop: float = 0.0
	if t > 0.0 and t < SETTLE_TIME:
		drop = peak * sin(PI * t / SETTLE_TIME)
	return {"scale": scale, "drop": drop}


## A new piece grows from 60% to 100% (ease-out, no overshoot) over 0.15 s while it falls.
static func spawn_scale(t: float) -> float:
	return SPAWN_FROM + (1.0 - SPAWN_FROM) * back_out(t / SPAWN_TIME, 0.0)   # ease-out, never above 100% (IR-166)


## A converted special popping in: 0 -> 1.2 (at 0.18 s) -> 1.0 (at 0.3 s).
static func pop_in_scale(t: float) -> float:
	if t <= 0.0:
		return 0.0
	if t >= POP_IN_TIME:
		return 1.0
	if t <= POP_IN_PEAK_AT:
		return 1.2 * sin(t / POP_IN_PEAK_AT * PI / 2.0)
	var k: float = (t - POP_IN_PEAK_AT) / (POP_IN_TIME - POP_IN_PEAK_AT)
	return lerpf(1.2, 1.0, smoothstep(0.0, 1.0, k))


## Godot's elastic ease-out (0 -> 1, swinging past 1 and settling).
static func elastic_out(k: float) -> float:
	if k <= 0.0:
		return 0.0
	if k >= 1.0:
		return 1.0
	return pow(2.0, -10.0 * k) * sin((k * 10.0 - 0.75) * (TAU / 3.0)) + 1.0


## How far (px) a neighbour of a landing Crane is pushed along `direction` (away from the landing cell) `t` seconds after the thud starts.
static func thud_offset(t: float, direction: Vector2) -> Vector2:
	if t <= 0.0 or t >= THUD_TIME or direction.length() < 0.0001:
		return Vector2.ZERO
	var share: float = t / THUD_TIME
	var push: float
	if share < 0.2:
		push = THUD_PX * sin(share / 0.2 * PI / 2.0)
	else:
		push = THUD_PX * (1.0 - back_out((share - 0.2) / 0.8))   # one small overshoot past rest (TRANS_BACK)
	return direction.normalized() * push


## Reaction timing of a hit Crane: 0.2 s hop and 0.15 s flap, squeezed in the same proportion when less than 0.35 s is available.
static func react_timing(available: float) -> Dictionary:
	var full: float = 0.35 * AnimationSteps.PACE_FACTOR   # IR-285: hop 0.23 s + flap 0.17 s = 0.40 s
	var fit: float = 1.0 if available >= full else maxf(available, 0.0) / full
	return {"hop_time": 0.2 * AnimationSteps.PACE_FACTOR * fit, "flap_time": 0.15 * AnimationSteps.PACE_FACTOR * fit}


## Degrees turned at `share` of the Rocket + Firecracker spin: 0 -> 360, speeding up.
static func spin_angle(share: float) -> float:
	var s: float = clampf(share, 0.0, 1.0)
	return 360.0 * s * s


## The plan's curve names as Godot tween settings.
static func tween_curve(name: String) -> Dictionary:
	match name:
		"back":
			return {"trans": Tween.TRANS_BACK, "ease": Tween.EASE_OUT}
		"out":   # IR-286: the swap with the wobble switched off: a plain ease-out that never passes its target
			return {"trans": Tween.TRANS_CUBIC, "ease": Tween.EASE_OUT}
		"bounce":
			return {"trans": Tween.TRANS_BOUNCE, "ease": Tween.EASE_OUT}
		"elastic":
			return {"trans": Tween.TRANS_ELASTIC, "ease": Tween.EASE_OUT}
		_:   # "in" and "quad_in": slow start, fast end
			return {"trans": Tween.TRANS_QUAD, "ease": Tween.EASE_IN}


## IR-224: how far (0..1) a falling piece has come after `share` (0..1) of its fall time. A gentle ease-in (the exponent 1.2 sits between a constant speed and a quad ease-in): it still
## covers less in the first half than in the second (GDD "accelerating"), but it is already moving in the first frames, so a piece that starts with the pop is close to the cell while its dying picture is still fading.
const FALL_EXPONENT: float = 1.75   # v2-1 (v1: 1.2), see LANDING_V2
const V1_FALL_EXPONENT: float = 1.2

static func fall_progress(share: float) -> float:
	return pow(clampf(share, 0.0, 1.0), FALL_EXPONENT if LANDING_V2 else V1_FALL_EXPONENT)


## IR-331: how far (in cells, along the push direction) a touched special sits from its resting cell `t` seconds after the contact. Out to `distance` in `out` s (ease-out),
## back in `back` s: down through the resting cell to `-overshoot` (one overshoot), then home. Exactly 0 before 0 and from out + back on.
static func bounce_offset(t: float, distance: float, overshoot: float, out: float, back: float) -> float:
	if t <= 0.0 or t >= out + back:
		return 0.0
	if t < out:
		return distance * sin(t / out * PI * 0.5)
	var u: float = (t - out) / back
	if u < 0.7:
		return lerpf(distance, -overshoot, 0.5 - 0.5 * cos(u / 0.7 * PI))
	return lerpf(-overshoot, 0.0, 0.5 - 0.5 * cos((u - 0.7) / 0.3 * PI))


# ---------------------------------------------------------------- IR-359: what the VIEW draws, by the two debug switches

## The two switches as the current move uses them. latch() copies them at the start of a move; a tick during a move changes the next move only.
static var _latched: Dictionary = {}


## The view calls this once at the start of each move.
static func latch() -> void:
	_latched = {"swap_wobble": AnimationSteps.SWAP_WOBBLE_ENABLED, "landing_juice": AnimationSteps.LANDING_JUICE_ENABLED}


## {"swap_wobble": bool, "landing_juice": bool}: the latched state (the live switches before the first latch).
static func latched() -> Dictionary:
	if _latched.is_empty():
		return {"swap_wobble": AnimationSteps.SWAP_WOBBLE_ENABLED, "landing_juice": AnimationSteps.LANDING_JUICE_ENABLED}
	return _latched


## The swap slide: with the wobble on the plan's overshoot curve, off a plain ease-out that never passes 1.0.
static func view_swap_ease(t: float, overshoot: float) -> float:
	return swap_ease(t, overshoot if bool(latched().swap_wobble) else 0.0)


## The name of the tween curve the view slides a swap with ("back" with the wobble, else "out"). The plan's own ease is ignored.
static func view_swap_ease_name() -> String:
	return "back" if bool(latched().swap_wobble) else "out"


## The landing: with the juice on land_offset(t), off a flat piece (scale 1, no dip).
static func view_land_offset(t: float) -> Dictionary:
	if bool(latched().landing_juice):
		return land_offset(t)
	return {"scale": Vector2.ONE, "drop": 0.0}


# ---------------------------------------------------------------- v2-3: the cosmetic-keys switch (kept apart from latched() so that dictionary stays as it was)
static var _latched_cosmetic: int = -1   # -1 = not latched yet

## Copies the switch at the start of a move (the view calls it next to latch()).
static func latch_cosmetic() -> void:
	_latched_cosmetic = 1 if AnimationSteps.COSMETIC_KEYS_ENABLED else 0


## True when the view should draw the plan's tilt_deg / impact_scale / crouch_scale.
static func cosmetic_keys_on() -> bool:
	if _latched_cosmetic < 0:
		return AnimationSteps.COSMETIC_KEYS_ENABLED
	return _latched_cosmetic == 1
