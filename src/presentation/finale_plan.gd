# Plans the win finale's timing (IR-109, IR-183): the leftover moves' Rockets APPEAR on the board one after another (0.05 s apart, closer for many),
# the moves counter drops by one each time, then all of them fire in the same frame after a short hold (at most 0.3 s). Never past 6 s.
# Pure numbers, no waiting or drawing. Check: run the GUT suite on res://tests/presentation (test_finale_plan_ir109.gd, test_finale_appear_ir183.gd).
class_name FinalePlan
extends RefCounted

const GAP: float = 0.05           # seconds between two appearances (IR-183 (2), OQ-278: at most 0.05 s; the Rockets nearly appear together)
const APPEAR_WINDOW: float = 1.5  # all appearances fit in this much time, so the gap shrinks for many Rockets
const HOLD: float = 0.3           # seconds between the last appearance and the take-off (provisional)
const EFFECT_MAX: float = 0.25    # one fire effect lasts at most this long
const SETTLE: float = 1.5         # room for the one fall and refill after the fires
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
		end = minf(go + EFFECT_MAX + SETTLE, CAP)
	for k in range(n):
		fires.append(go)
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
