# Plans the win finale's timing (IR-384, OWNER DECISION 1 Jan 2027): the leftover moves' Rockets APPEAR together on their own cells (all within 0.12 s), the Moves counter ticks down
# N ... 0 while they stand (each value on screen 2 frames or more; 0 is reached by take-off), all Rockets then FIRE in one frame, the board settles once, and the Level won pop-up opens.
# The whole time from the first appearance to the pop-up is at most 2.5 s for any N, never scaled by a pace factor.
# Pure numbers, no waiting or drawing. Check: run the GUT suite on res://tests/presentation (test_finale_cap_ir384.gd, test_finale_plan_ir109.gd).
class_name FinalePlan
extends RefCounted

const APPEAR_SPAN: float = 0.12   # the first and the last Rocket appear within this long (IR-384: at most 0.15 s)
const TICK_MIN: float = 0.04      # a counter value stays on screen at least this long (2 frames at 60 fps is 0.0333 s)
const TICK_MAX: float = 0.08      # and at most this long, so a small N does not drag
const TICK_BUDGET: float = 0.6    # N values share about this much time
const TICK_CAP: int = 20          # a finale with more leftover moves than this shows every (N / 20)-th value only (the last value is always 0)
const HOLD: float = 0.10          # between the counter reaching 0 (and the last Rocket standing) and the take-off
const EFFECT_MAX: float = 0.25    # one fire effect lasts at most this long
const SAME_STAGE_PITCH: float = 0.0   # Rockets fire in the same frame (IR-384)
const CHAIN_OFFSET: float = 0.08   # a special a beam set off fires this long after the first fire ...
const CHAIN_PITCH: float = 0.03    # ... and the next one this much later
const STAGE_GAP: float = 0.05     # kept for the old staged layout (no longer used: there is one stage)
const SETTLE: float = 1.2         # room for the clears, the fall and the refill after the fire
const CAP: float = 2.5            # the whole finale (first appearance to the pop-up's first frame) ends by here
const POP_UP_LAG: float = 0.05    # the pop-up opens this long after the last motion


## The plan for `rockets` leftover moves (0 = won on the last move: no finale, no Skip). Times start at 0 = the first appearance.
static func build(rockets: int) -> Dictionary:
	var n: int = maxi(rockets, 0)
	var appears: Array[float] = []
	var fires: Array[float] = []
	var counter: Array[int] = []   # the number the moves counter shows after each Rocket has appeared (kept for the plan's step data; the view ticks by counter_ticks)
	var ticks: Array[Dictionary] = []
	var gap: float = 0.0
	for k in range(n):
		if n > 1:
			gap = APPEAR_SPAN / float(n - 1)
		appears.append(float(k) * gap)
		counter.append(n - 1 - k)
	var go: float = 0.0
	var end: float = 0.0
	var pop_up: float = 0.0
	if n > 0:
		var count: int = mini(n, TICK_CAP)   # number of steps from N down to 0
		var pitch: float = clampf(TICK_BUDGET / float(count), TICK_MIN, TICK_MAX)
		for j in range(count + 1):
			ticks.append({"t": float(j) * pitch, "value": n - (n * j) / count if j < count else 0})
		go = maxf(float(ticks[count].t), appears[n - 1]) + HOLD
		for k in range(n):
			fires.append(go)
		end = minf(go + EFFECT_MAX + SETTLE, CAP - POP_UP_LAG)
		pop_up = end + POP_UP_LAG
	return {
		"has_finale": n > 0,
		"has_skip": n > 0,
		"counter_after_each": counter,
		"counter_ticks": ticks,
		"skip_visible_from": 0.0,
		"appear_starts": appears,
		"gap": gap,
		"go_at": go,
		"fire_starts": fires,
		"fire_duration": EFFECT_MAX,
		"end": end,
		"pop_up_at": pop_up,
		"coins": GoalTracker.win_coins(n),
	}


## Skip pressed at time `t`: the result shows at once, with every fire applied and the same coins.
static func skip_at(plan: Dictionary, t: float) -> Dictionary:
	return {"result_at": t, "coins": int(plan.coins), "fires_applied": (plan.fire_starts as Array).size()}
