# IR-391: in ALL plans no stretch longer than 0.25 s with nothing moving (input or Skip closed). The build's later passes squeeze and re-place steps; a step placed from an older layout
# (a Crane set off by a Rocket beam that keeps its old start offset, a set-off special waiting for a hold that is gone) can be left 0.3 to 1.5 s after the last motion. This pass finds such a
# stretch on the FINAL plan and starts everything after it earlier, by the part of the stretch over KEEP. Only start times move: order, events, durations, the final board and the
# seeded draws stay (IR-365). Nothing moves earlier than the end of any step that was still running, so no effect is ever cut off or overlapped with what it waits for.
# Check: tests/presentation/test_stillness_ir391.gd; tools/timing/hang_log.gd (stillness stretches over 0.25 s).
class_name StillGaps
extends RefCounted

const LIMIT: float = 0.25          # IR-391 / OQ-407 (c)
const KEEP: float = 0.10           # what is left of a closed stretch: a short, natural beat between two effects
const TRIGGER: float = 0.22        # a stretch over this is closed (under LIMIT so 1/60 s rounding cannot leave 0.26)
const FRAME: float = 1.0 / 60.0
## Kinds that count as moving (the gate list, IR-391 (1), plus "booster": a hero booster draws its four effect pictures before the contact, so its pops wait for frame 3, never closed up).
const STRICT: Array[String] = ["swap", "clear", "fall", "spawn", "fire", "special", "convert", "wave", "crane_react", "crane_knock", "crane_thud", "special_bounce", "shuffle", "collect", "spin", "pop_in", "invalid_swap", "light_up", "orb_blast", "booster"]
## Steps that draw nothing on their own: they never hold another step back here.
const IDLE: Array[String] = ["wait", "sync", "pop_span", "outcome", "debris", "cart_roll_off", "shake"]
const ABSOLUTE_KEYS: Array[String] = ["appear_at", "contact", "take_off", "visible_from", "visible_until", "blast_at"]


## Closes every stretch over TRIGGER between two motions of `steps` (in place). Returns the number of stretches closed. A stretch that a slow effect still covers (an obstacle's break
## picture the next step waits for) is left as it is and the next one is looked at.
static func close(steps: Array[Dictionary]) -> int:
	var closed: int = 0
	var after: float = 0.0   # stretches that end before this were looked at
	for _pass in range(24):
		var starts: Array[float] = AnimationSteps.start_times(steps)
		var gap: Array = _first_gap(steps, starts, after)
		if gap.is_empty():
			break
		var g0: float = float(gap[0])
		var g1: float = float(gap[1])
		after = g1
		var run0: float = _still_from(steps, g0, g1)   # the stretch may be shorter than the interval gap: pieces of earlier steps can still be moving
		if g1 - run0 <= TRIGGER:
			continue
		var floor_to: float = run0 + KEEP
		for i in range(steps.size()):   # a slow effect that started before the stretch and is still running keeps what waits for it waiting (a hit, a broken obstacle)
			var ty: String = String(steps[i].type)
			if (ty == "obstacle_cleared" or ty == "hit") and starts[i] < g1 - 0.0001:
				floor_to = maxf(floor_to, starts[i] + float(steps[i].get("duration", 0.0)))
		var shift: float = g1 - floor_to
		if shift < 0.02:
			continue
		_shift_after(steps, starts, g1, shift)
		after = g1 - shift
		closed += 1
	if closed > 0:
		PlanTiming.stamp_cause_done(steps)
	return closed


## [from, to] of the first gap over TRIGGER between motion intervals (strict kinds with a duration) that ends after `after`, or [].
static func _first_gap(steps: Array[Dictionary], starts: Array[float], after: float) -> Array:
	var ivs: Array[Array] = []
	for i in range(steps.size()):
		var d: float = float(steps[i].get("duration", 0.0))
		var ty: String = String(steps[i].type)
		if d <= 0.0 or IDLE.has(ty):
			continue
		if STRICT.has(ty) or String(steps[i].get("hold_rule", "")) == "IR-332":
			ivs.append([starts[i], starts[i] + d])
	ivs.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var reach: float = 0.0
	for iv in ivs:
		if float(iv[0]) - reach > TRIGGER and float(iv[0]) > after + 0.0001:
			return [reach, float(iv[0])]
		reach = maxf(reach, float(iv[1]))
	return []


## The start (s) of the motion-free stretch that ends at `g1`: walks back from g1 while no piece moves and no lantern floats (the picture timeline, the same reading the gate uses).
static func _still_from(steps: Array[Dictionary], g0: float, g1: float) -> float:
	var probe: Array = steps.duplicate()   # a new array identity: PictureTimeline caches its model per array, and the plan was just changed
	var none: Dictionary = {}
	var t: float = g1 - FRAME
	var from_t: float = g1
	while t >= g0 - 0.0001:
		if not PictureTimeline.moving_at(probe, t, none).is_empty() or not PictureTimeline.lantern_floats_at(probe, t).is_empty():
			break
		from_t = t
		t -= FRAME
	return maxf(from_t, g0)


## Every step that starts at or after `g1` starts `shift` earlier.
static func _shift_after(steps: Array[Dictionary], starts: Array[float], g1: float, shift: float) -> void:
	var moved: Dictionary = {}
	for i in range(steps.size()):
		if starts[i] >= g1 - 0.0001:
			moved[i] = true
	for i in range(steps.size()):
		if not moved.has(i):
			continue
		var s: Dictionary = steps[i]
		if s.has("at"):
			s["at"] = float(s.at) - shift
		elif s.has("with") and int(s.with) < i:
			if not moved.has(int(s.with)):
				s["offset"] = float(s.get("offset", 0.0)) - shift   # its partner stays; it follows the stretch
		else:
			s["at"] = starts[i] - shift   # it was placed by the running end of the steps before: it keeps its place in the order, earlier
		for key in ABSOLUTE_KEYS:
			if s.has(key):
				s[key] = float(s[key]) - shift
