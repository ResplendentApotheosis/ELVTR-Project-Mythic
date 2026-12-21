# Plans the win finale's timing (IR-109): ~2 s intro, one Rocket per leftover move 0.08 s apart, never past 6 s.
# Pure numbers, no waiting or drawing. Check: run the GUT suite on res://tests/presentation (test_finale_plan_ir109.gd).
class_name FinalePlan
extends RefCounted

const INTRO: float = 2.0          # seconds before the first Rocket fires
const GAP: float = 0.08           # seconds between two fires
const EFFECT_MAX: float = 0.25    # one fire effect lasts at most this long
const CAP: float = 6.0            # the whole finale ends by here
const FLIGHT_SPREAD: float = 0.5  # every Rocket has taken off by this time
const FIRE_WINDOW: float = 4.0    # intro end + this = the latest the last fire may end


## The plan for `rockets` leftover moves (0 = won on the last move: no finale, no Skip).
static func build(rockets: int) -> Dictionary:
	var n: int = maxi(rockets, 0)
	var gap: float = GAP
	if n > 47:
		gap = (FIRE_WINDOW - EFFECT_MAX) / float(n - 1)
	var flights: Array[float] = []
	var fires: Array[float] = []
	for k in range(n):
		flights.append(FLIGHT_SPREAD * float(k) / float(maxi(n - 1, 1)))
		fires.append(INTRO + float(k) * gap)
	var counter: Array[int] = []   # the number the moves counter shows after each Rocket has left
	for k in range(n):
		counter.append(n - 1 - k)
	var end: float = 0.0
	if n > 0:
		end = fires[n - 1] + EFFECT_MAX
	return {
		"has_finale": n > 0,
		"has_skip": n > 0,
		"from": "moves_counter" if n > 0 else "",   # IR-109: every flight leaves the moves counter, never the top bar
		"counter_after_each": counter,
		"skip_visible_from": 0.0,
		"flight_starts": flights,
		"intro_end": INTRO,
		"fire_starts": fires,
		"gap": gap,
		"fire_duration": EFFECT_MAX,
		"end": end,
		"coins": GoalTracker.win_coins(n),
	}


## Skip pressed at time `t`: the result shows at once, with every fire applied and the same coins.
static func skip_at(plan: Dictionary, t: float) -> Dictionary:
	return {"result_at": t, "coins": int(plan.coins), "fires_applied": (plan.fire_starts as Array).size()}
