# Plans the win finale's timing (IR-109, IR-183, IR-241): the leftover moves' Rockets APPEAR on the board one after another (0.15 s apart, closer for many),
# the moves counter drops by one each time, then they FIRE one after another: each fire's clears fall and land before the next fire starts. Never past 6 s.
# Pure numbers, no waiting or drawing. Check: run the GUT suite on res://tests/presentation (test_finale_plan_ir109.gd, test_finale_appear_ir183.gd, test_finale_order_ir240.gd).
class_name FinalePlan
extends RefCounted

const GAP: float = 0.15           # seconds between two appearances (IR-241, OQ-322 b: PROVISIONAL; was 0.05 in IR-183)
const APPEAR_WINDOW: float = 1.5  # all appearances fit in this much time, so the gap shrinks for many Rockets (gap = min(0.15, 1.5 / N))
const HOLD: float = 0.15          # seconds between the last appearance and the first fire (GDD: a launch 0.15 s after the board settles)
const EFFECT_MAX: float = 0.25    # one fire effect lasts at most this long
const STAGE_PITCH: float = 0.6    # one fire, its clears, the fall and the landing take about this long (PROVISIONAL; the plan squeezes it when 6 s needs it)
const SAME_STAGE_PITCH: float = 0.03   # Rockets that share one fall stage (more than 6 leftover moves) fire this far apart
const CHAIN_OFFSET: float = 0.08   # a special a beam set off fires this long after its stage starts ...
const CHAIN_PITCH: float = 0.03    # ... and the next one this much later
const STAGE_GAP: float = 0.05     # a short hold after one fire's pieces have landed and before the next Rocket fires (IR-241: nothing moves when it starts)
const SETTLE: float = 1.5         # room for the cascades after the last fire
const CAP: float = 6.0            # the whole finale ends by here
const APPEAR_CAP: float = 2.25    # the last Rocket has appeared by here (counted from the plan's start)


## The plan for `rockets` leftover moves (0 = won on the last move: no finale, no Skip). Times start at 0 = the first appearance.
static func build(rockets: int) -> Dictionary:
	var n: int = maxi(rockets, 0)
	var gap: float = GAP
	if n > 0:
		gap = minf(GAP, APPEAR_WINDOW / float(n))
	var appears: Array[float] = []
	var fires: Array[float] = []
	var counter: Array[int] = []   # the number the moves counter shows after each Rocket has appeared
	for k in range(n):
		appears.append(float(k) * gap)
		counter.append(n - 1 - k)
	var go: float = 0.0
	var end: float = 0.0
	if n > 0:
		go = appears[n - 1] + HOLD
		var stages: int = mini(n, FinaleStages.limit)
		var pitch: float = STAGE_PITCH
		if stages > 1:
			pitch = minf(STAGE_PITCH, (CAP - go - EFFECT_MAX - 0.5) / float(stages - 1))
		for k in range(n):
			var stage: int = k * stages / n
			var first_in_stage: int = (stage * n + stages - 1) / stages   # the first Rocket k with k * stages / n == stage
			fires.append(go + float(stage) * pitch + float(k - first_in_stage) * SAME_STAGE_PITCH)
		end = minf(fires[n - 1] + EFFECT_MAX + SETTLE, CAP)
	return {
		"has_finale": n > 0,
		"has_skip": n > 0,
		"counter_after_each": counter,
		"skip_visible_from": 0.0,
		"appear_starts": appears,
		"gap": gap,
		"go_at": go,
		"fire_starts": fires,
		"fire_duration": EFFECT_MAX,
		"end": end,
		"coins": GoalTracker.win_coins(n),
	}


## Skip pressed at time `t`: the result shows at once, with every fire applied and the same coins.
static func skip_at(plan: Dictionary, t: float) -> Dictionary:
	return {"result_at": t, "coins": int(plan.coins), "fires_applied": (plan.fire_starts as Array).size()}
