# The landing-then-fall guard of IR-360 as plain numbers: a piece dips a little below its cell while it settles (IR-147), and a new fall starts before the dip ends.
# Unguarded, the new fall starts from the cell itself (a stale start: the piece jumps back up); guarded, it starts from where the piece is now.
# Check: run tests/presentation/test_shiver_tool_ir360.gd in GUT (test 4).
class_name LandingGuard
extends RefCounted

const DIP_PX: float = 2.56   # 4 percent of a 64 px cell, the IR-147 dip


## Where the settling piece is `t` seconds after it landed: its cell, pushed down by a half sine of DIP_PX over `settle_dur`.
static func settle_pos(settle_from: Vector2, t: float, settle_dur: float) -> Vector2:
	if t <= 0.0 or t >= settle_dur:
		return settle_from
	return settle_from + Vector2(0.0, DIP_PX * sin(PI * t / settle_dur))


## The sampled track every `dt` seconds: the settle until `new_start`, then a fall to `new_to` lasting `fall_dur`.
## guard true: the fall starts from the piece's position at `new_start`. guard false: from `settle_from` (the stale start).
static func settle_then_fall(settle_from: Vector2, settle_dur: float, new_start: float, new_to: Vector2, fall_dur: float, guard: bool, dt: float) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var begin: Vector2 = settle_pos(settle_from, new_start, settle_dur) if guard else settle_from
	var end_time: float = new_start + fall_dur
	var t: float = 0.0
	while t < end_time:
		if t < new_start:
			out.append(settle_pos(settle_from, t, settle_dur))
		else:
			var k: float = clampf((t - new_start) / fall_dur, 0.0, 1.0)
			out.append(begin.lerp(new_to, k * k))   # an ease-in fall
		t += dt
	out.append(new_to)
	return out
