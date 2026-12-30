# The timing rules of round 8 for a move's plan (IR-169, IR-171): a special hit by a moving special reacts AT CONTACT, every chain
# step is named ("depends_on") and kept to 0.4 s, and a plan longer than 3.0 s is squeezed down to its floors, then snapped.
# Pure numbers on the plan's Dictionaries: no nodes, no waiting. AnimationSteps.build calls these; nothing here changes the events.
# Check: run the GUT suite on res://tests/presentation (test_instant_chains_ir169.gd, test_speed_caps_ir171.gd).
class_name PlanTiming
extends RefCounted

const LINK_CAP: float = 0.4 * AnimationSteps.PACE_FACTOR       # IR-171 (1): a chain step lasts at most this long, start to start
const FALL_FLOOR: float = 0.12    # the shortest a gravity pass may last once the plan is squeezed (STEP_FLOORS default)
const MOVE_CAP: float = 3.0 * AnimationSteps.PACE_FACTOR       # IR-171 (2): the whole move
const REACT: float = 0.35 * AnimationSteps.PACE_FACTOR         # IR-151: a hit Crane hops 0.20 s and flaps 0.15 s, then takes off
const FIRE_NAMES: Array[String] = ["rocket_fire", "blast", "orb_fire"]
## Step fields that are seconds and scale with the step.
const TIME_KEYS: Array[String] = ["duration", "place_time", "at", "appear_at", "contact", "lead", "offset", "start", "fall_time", "base_duration", "travel", "swell", "blast_at", "hop_time",
	"flap_time", "take_off", "trail", "grow_time", "delay_max", "pop", "glow", "sparkles", "fade", "visible_from", "visible_until", "stage_f"]
## Fields whose values are lists or maps of seconds.
const TIME_LISTS: Array[String] = ["delays", "pop_delays"]
const TIME_MAPS: Array[String] = ["cell_delays", "column_delays", "move_delays", "move_times"]
## Fields that are absolute plan times (they follow the plan's squeeze, never a step's own floor).
const ABSOLUTE_KEYS: Array[String] = ["at", "appear_at", "contact", "start", "take_off", "visible_from", "visible_until", "blast_at"]


# ---------------------------------------------------------------- IR-169: instant chains

## For every special hit by a moving special (`hops` for Rockets, Firecrackers and Orbs, `reacts` for Cranes): works out the contact time and
## starts the special's own fire (or take-off) from it, with no hold. Returns {"hops": [contact...], "reacts": [contact...]} (parallel to the lists).
static func retime_chains(steps: Array[Dictionary], hops: Array[Dictionary], reacts: Array[Dictionary]) -> Dictionary:
	_shorten_flights(steps, hops, reacts)
	var jobs: Array[Dictionary] = []
	for k in range(hops.size()):
		jobs.append({"kind": "hop", "k": k, "fire": int(hops[k].fire)})
	for k in range(reacts.size()):
		jobs.append({"kind": "react", "k": k, "fire": int(reacts[k].fire)})
	jobs.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.fire) < int(b.fire))   # hitters first, so a chain follows itself
	var hop_times: Array[float] = []
	var react_times: Array[float] = []
	hop_times.resize(hops.size())
	react_times.resize(reacts.size())
	for job in jobs:
		var starts: Array[float] = AnimationSteps.start_times(steps)
		var hitter: int = int(job.fire)
		if job.kind == "hop":
			var h: Dictionary = hops[int(job.k)]
			var c: float = _contact(steps, starts, hitter, h.cell)
			h["cause"] = _late_fall(steps, starts, hitter, h.cell, c)
			hop_times[int(job.k)] = c
			var own: int = _own_fire(steps, hitter, h.cell)
			if own >= 0 and not steps[own].has("at"):
				_drop_hold(steps, own)
				steps[own]["at"] = c + AnimationSteps.HOP
				steps[own]["set_off_by"] = hitter   # settle_set_offs waits for the fall between the two once the falls are timed
				steps[own]["set_off"] = true   # the view lifts the waiting piece itself: its fire may come before the pop that lifts it
		else:
			var r: Dictionary = reacts[int(job.k)]
			var c: float = _contact(steps, starts, hitter, r.cell)
			r["cause"] = _late_fall(steps, starts, hitter, r.cell, c)
			react_times[int(job.k)] = c
			var off: int = int(r.takeoff)
			if off >= 0 and off < steps.size() and not steps[off].has("at"):
				_drop_hold(steps, off)
				steps[off]["at"] = c + REACT
				steps[off]["set_off"] = true
				var target: int = _step_before(steps, off, "crane_target")
				if target >= 0 and not steps[target].has("at"):
					steps[target]["at"] = c   # the dotted preview shows while the Crane reacts
				var landing: int = _landing_after(steps, off)
				if landing >= 0 and not steps[landing].has("at"):
					steps[landing]["at"] = c + REACT + float(steps[off].duration)   # it lands when its flight ends
	_close_react_gap(steps, reacts, react_times)
	return {"hops": hop_times, "reacts": react_times}


## IR-151 / IR-189: Cranes set off by a chain fly together (`_schedule_combo` gave every flight an exact start from the end of the opener), but a hit Crane takes off
## 0.35 s after its contact. When the combo's first flight is later than that, the whole flight block (targets, flights, landings, pops and falls pinned with them) moves
## earlier by the smallest such slack, so the take-off follows the reaction at once and no dead stretch is left between them. Never moves a flight before its Crane's reaction ends.
static func _close_react_gap(steps: Array[Dictionary], reacts: Array[Dictionary], react_times: Array[float]) -> void:
	var slack: float = INF
	var block_from: float = INF
	for k in range(reacts.size()):
		var off: int = int(reacts[k].takeoff)
		if off < 0 or off >= steps.size() or not bool(steps[off].get("combo", false)) or not steps[off].has("at"):
			continue
		slack = minf(slack, float(steps[off].at) - (react_times[k] + REACT))
	if slack == INF or slack <= 0.0005:
		return
	for s in steps:   # the block starts at the earliest combo flight or its preview
		if String(s.type) == "fire" and (String(s.get("name", "")) == "crane_target" or String(s.get("name", "")) == "crane_takeoff") and s.has("at"):
			block_from = minf(block_from, float(s.at))
	if block_from == INF:
		return
	for s in steps:
		if s.has("at") and float(s.at) >= block_from - 0.0005 and not bool(s.get("finale", false)):
			for key in ABSOLUTE_KEYS:
				if s.has(key):
					s[key] = float(s[key]) - slack


## IR-171 (1): a Crane flight whose landing has a dependent step (it sets a special off, or a chain Crane hits an obstacle) is a 0.4 s link, so its arc is 0.40 s.
static func _shorten_flights(steps: Array[Dictionary], hops: Array[Dictionary], reacts: Array[Dictionary]) -> void:
	var floor_s: float = float(AnimationSteps.STEP_FLOORS.crane_takeoff)
	for off in range(steps.size()):
		if String(steps[off].type) != "fire" or String(steps[off].name) != "crane_takeoff":
			continue
		var landing: int = _landing_after(steps, off)
		var flight: float = float(steps[off].duration)
		var dependent: bool = landing >= 0 and (_sets_off(hops, reacts, landing) or (_lands_on_obstacle(steps, landing) and _was_set_off(reacts, off)))
		if dependent:
			steps[landing]["link_flight"] = true   # name_links makes this flight a chain link
		if dependent and flight > floor_s + 0.0005:
			steps[off] = scaled(steps[off], floor_s / flight, 1.0)
			if steps[landing].has("at") and steps[off].has("at"):   # a combo's landing is placed by its flight: it follows the shorter flight
				steps[landing]["at"] = float(steps[off].at) + float(steps[off].duration)


## True when the Crane that flies at step `off` was itself set off by another special (it is a link of a chain, not a Crane the player started).
static func _was_set_off(reacts: Array[Dictionary], off: int) -> bool:
	for r in reacts:
		if int(r.takeoff) == off:
			return true
	return false


## True when the landing hits an obstacle (its "hit" step follows at once): the hit depends on the flight, so the flight is a 0.4 s link.
static func _lands_on_obstacle(steps: Array[Dictionary], landing: int) -> bool:
	return landing + 1 < steps.size() and String(steps[landing + 1].type) == "hit"


## True when a set-off special's contact comes from step `fire` (a Crane landing that hits another special).
static func _sets_off(hops: Array[Dictionary], reacts: Array[Dictionary], fire: int) -> bool:
	for h in hops:
		if int(h.fire) == fire:
			return true
	for r in reacts:
		if int(r.fire) == fire:
			return true
	return false


## When the last gravity pass the logic resolved between the hitter and the set-off special's own fire has landed (0.0 when there is none): the special's targets
## are cells of the board AFTER that fall, so its fire cannot start while those pieces are still on their way.
static func _fall_end_between(steps: Array[Dictionary], starts: Array[float], hitter: int, own: int) -> float:
	var eff: Dictionary = {}   # the cells the special's own effect covers (its pops play with its fire step)
	for k in range(own, steps.size()):
		if k == own or int(steps[k].get("with", -1)) == own:
			for c in steps[k].get("cells", []):
				eff[c] = true
	var end: float = 0.0
	for i in range(hitter + 1, own):
		var s: Dictionary = steps[i]
		if String(s.type) == "fall" and not (s.moves as Array).is_empty():
			for m in s.moves:
				if eff.is_empty() or eff.has(m["from"]) or eff.has(m["to"]):
					var to: Vector2i = m["to"]
					var delay: float = float((s.get("move_delays", {}) as Dictionary).get(to, (s.get("column_delays", {}) as Dictionary).get(to.x, 0.0)))
					end = maxf(end, starts[i] + delay + AnimationSteps.move_time(s, to))
		elif String(s.type) == "spawn" and s.has("with"):
			for p in s.get("pieces", []):
				if eff.is_empty() or eff.has(p.cell):
					end = maxf(end, starts[i] + float((s.get("cell_delays", {}) as Dictionary).get(p.cell, 0.0)) + float(s.get("fall_time", s.duration)))
	return end


## When the hitter (a beam, a blast or a landing) reaches `cell`; a special that arrived by falling is not touched before its fall lands.
static func _contact(steps: Array[Dictionary], starts: Array[float], hitter: int, cell: Vector2i) -> float:
	var c: float = AnimationSteps._hit_time(steps, starts, hitter, cell)
	for i in range(hitter - 1, -1, -1):
		var s: Dictionary = steps[i]
		if String(s.type) != "fall":
			continue
		for m in s.moves:
			if m["to"] == cell and m["from"] != cell:
				var land: float = starts[i] + float((s.get("move_delays", {}) as Dictionary).get(cell, 0.0) if bool(s.get("paths", false)) else (s.get("column_delays", {}) as Dictionary).get(cell.x, 0.0)) + AnimationSteps.move_time(s, cell)
				return maxf(c, land)
		# a fall that did not move this cell does not decide: keep looking back for the one that did
	return c


## The fall that decided the contact time (the special only arrived when it landed), or -1 when the hitter did.
static func _late_fall(steps: Array[Dictionary], starts: Array[float], hitter: int, cell: Vector2i, contact: float) -> int:
	if contact <= AnimationSteps._hit_time(steps, starts, hitter, cell) + 0.0005:
		return -1
	for i in range(hitter - 1, -1, -1):
		if String(steps[i].type) == "fall":
			for m in steps[i].moves:
				if m["to"] == cell and m["from"] != cell:
					return i
	return -1


## The fire step the set-off special at `cell` plays itself: the first rocket_fire / blast / orb_fire there after the hitter.
static func _own_fire(steps: Array[Dictionary], hitter: int, cell: Vector2i) -> int:
	for j in range(hitter + 1, steps.size()):
		var s: Dictionary = steps[j]
		if String(s.type) == "fire" and FIRE_NAMES.has(String(s.name)) and s.get("cell", AnimationSteps.NO_CELL) == cell:
			return j
	return -1


static func _step_before(steps: Array[Dictionary], index: int, fire_name: String) -> int:
	for j in range(index - 1, maxi(index - 3, -1), -1):
		if String(steps[j].type) == "fire" and String(steps[j].name) == fire_name:
			return j
	return -1


static func _landing_after(steps: Array[Dictionary], index: int) -> int:
	for j in range(index + 1, steps.size()):
		if String(steps[j].type) == "fire" and String(steps[j].name) == "crane_landing":
			return j
		if String(steps[j].type) == "fire" and String(steps[j].name) == "crane_takeoff":
			return -1   # the next flight comes first: this one has no landing step of its own
	return -1


## IR-169: the hold before a set-off special's fire (IR-41, IR-151) is not needed any more: its fire follows its reaction.
static func _drop_hold(steps: Array[Dictionary], index: int) -> void:
	if index > 0 and String(steps[index - 1].type) == "wait" and bool(steps[index - 1].get("hold", false)):
		steps[index - 1]["blocks"] = false   # the hold stays in the plan (IR-41) but nothing waits for it: the fire has its own start
		steps[index - 1]["lead"] = 0.0


# ---------------------------------------------------------------- IR-171: named links and the 0.4 s cap

## Gives the steps of a chain their "depends_on": the plan index of the step each one directly follows (a pop to its fall, a fall to the next
## pop, a pop to the effect before it, a contact to the reaction, a reaction to the fire, a take-off to its landing).
static func name_links(steps: Array[Dictionary]) -> void:
	var starts: Array[float] = AnimationSteps.start_times(steps)
	var last_clear: int = -1
	var last_cause: int = -1      # the latest pop or landing: a fall follows it
	var last_move: int = -1       # the latest fall or spawn
	var last_fire: int = -1
	for i in range(steps.size()):
		var s: Dictionary = steps[i]
		match String(s.type):
			"clear", "wave":
				var i_start: float = starts[i]
				if not s.has("with"):   # the pop follows the latest of: the fall before it (a cascade) and the effect that made it
					var cause: int = -1
					if last_move > last_clear:
						cause = last_move
					if last_fire > last_clear and last_fire > cause and (not steps[last_fire].has("at") or i_start - starts[last_fire] <= LINK_CAP + 0.0005):   # a pipelined effect whose pops wait for other steps is not their direct cause
						cause = last_fire
					if cause != last_move and last_move > last_clear and last_move >= 0:   # IR-189: the pop follows whichever ended last: the effect or the landing before it
						var fire_end: float = starts[cause] + float(steps[cause].get("duration", 0.0))
						var move_end: float = starts[last_move] + float(steps[last_move].get("duration", 0.0))
						if move_end > fire_end + 0.0005 and i_start >= move_end - 0.0005:
							cause = last_move
					if cause >= 0:
						s["depends_on"] = cause
				if not s.has("with"):   # a clear that plays with a take-off is not a cause of anything
					last_clear = i
					last_cause = i
			"hit", "obstacle_cleared":
				last_cause = i   # the fall after a Rocket's pops follows the obstacle hits they caused
			"fall", "spawn":
				if last_cause >= 0 and last_cause > last_move and not s.has("with"):
					s["depends_on"] = last_cause      # a fall follows the pop (or the landing)
				last_move = i
			"fire":
				last_fire = i
				if String(s.name) == "crane_landing":
					last_cause = i   # what the landing broke falls after it
	for i in range(steps.size()):
		var d: int = int(steps[i].get("depends_on", -1))
		if d >= 0 and ["fall", "spawn", "clear"].has(String(steps[i].type)) and starts[i] - starts[d] > LINK_CAP + 0.0005:
			var blocker: int = _nearest_blocker(steps, starts, i)
			if blocker >= 0:
				steps[i]["depends_on"] = blocker
	for i in range(steps.size()):
		var s: Dictionary = steps[i]
		match String(s.type):
			"special_bounce":
				_link_landing(steps, int(s.get("hitter", -1)))
				var own: int = _own_fire_of_hop(steps, s) if String(s.get("kind", "")) != "crane" else -1   # a Crane's take-off follows its crane_react (IR-151), not its bounce
				if own >= 0:
					steps[own]["depends_on"] = i
				if s.has("hitter"):
					s["depends_on"] = int(s.cause) if int(s.get("cause", -1)) >= 0 else int(s.hitter)
			"crane_react":
				_link_landing(steps, int(s.get("hitter", -1)))
				if s.has("hitter"):
					s["depends_on"] = int(s.cause) if int(s.get("cause", -1)) >= 0 else int(s.hitter)
				var off: int = int(s.get("takeoff", -1))
				if off >= 0 and off < steps.size() and not bool(s.get("group", false)) and float(steps[off].get("at", 0.0)) >= float(s.get("at", 0.0)) - 0.0005:   # a group lift is a look, not the cause of the take-off
					steps[off]["depends_on"] = i


## A fall or pop whose named cause is far behind (other steps came between and it waited for them) really follows the step that ended last
## before it started: that step is its direct link.
static func _nearest_blocker(steps: Array[Dictionary], starts: Array[float], i: int) -> int:
	var best: int = -1
	var best_end: float = -1.0
	for j in range(i - 1, -1, -1):
		var t: String = String(steps[j].type)
		if t == "debris":
			continue
		var held: float = float(steps[j].get("duration", 0.0)) if bool(steps[j].get("blocks", true)) else float(steps[j].get("lead", 0.0))
		var end: float = starts[j] + held
		if end <= starts[i] + 0.0005 and end > best_end + 0.0005:
			best = j
			best_end = end
	return best


## A Crane's flight is a chain link (flight start to landing start) only when its landing sets something off (IR-171 (1)); otherwise it keeps its 0.5 s arc.
static func _link_landing(steps: Array[Dictionary], landing: int) -> void:
	if landing < 0 or landing >= steps.size() or String(steps[landing].type) != "fire" or String(steps[landing].name) != "crane_landing" or not bool(steps[landing].get("link_flight", false)):
		return
	var off: int = _takeoff_before(steps, landing)
	if off >= 0:
		steps[landing]["depends_on"] = off


static func _takeoff_before(steps: Array[Dictionary], index: int) -> int:
	for j in range(index - 1, -1, -1):
		if String(steps[j].type) == "fire" and String(steps[j].name) == "crane_takeoff":
			return j
	return -1


## The fire step a hop belongs to: the first fire at the hop's cell that starts at its start + the hop's time.
static func _own_fire_of_hop(steps: Array[Dictionary], hop: Dictionary) -> int:
	if not hop.has("hitter"):
		return -1
	return _own_fire(steps, int(hop.hitter), hop.cell)


## IR-171 (1): a link is at most 0.4 s from start to start. A step whose own length makes its follower later is shortened to fit.
## The Orb + Orb wave is exempt (one step by design); a step never goes under its floor.
static func cap_links(steps: Array[Dictionary], floors: Dictionary) -> void:
	for _round in range(4):
		var changed: bool = false
		var starts: Array[float] = AnimationSteps.start_times(steps)
		for i in range(steps.size()):
			var j: int = int(steps[i].get("depends_on", -1))
			if j < 0 or j >= steps.size() or String(steps[i].type) == "wave" or String(steps[j].type) == "wave":
				continue
			var link: float = starts[i] - starts[j]
			if link <= LINK_CAP + 0.0005:
				continue
			var f: float = LINK_CAP / link
			for p in _group(steps, j):   # a fall and its spawn shorten together
				if steps[p].has("stage_f"):
					continue   # a fall stage is squeezed as one (IR-231), never step by step
				var d: float = float(steps[p].get("duration", 0.0))
				if d <= 0.0:
					continue
				var want: float = maxf(d * f, minf(floor_of(steps[p], floors), d))
				if want < d - 0.0005:
					if bool(steps[p].get("staggered", false)) and steps[p].has("with") and steps[p].has("fall_time"):   # IR-355: a fall that times itself to its pops keeps its start and delays (the pops do not move); only its own flight time shrinks
						var ft: float = float(steps[p].fall_time)
						var wait_part: float = maxf(d - ft, 0.0)
						var new_ft: float = maxf(want - wait_part, minf(floor_of(steps[p], floors), ft))
						if new_ft < ft - 0.0005:
							steps[p]["fall_time"] = new_ft
							steps[p]["duration"] = wait_part + new_ft
							if steps[p].has("base_duration"):
								steps[p]["base_duration"] = wait_part + new_ft
							changed = true
						continue
					steps[p] = scaled(steps[p], want / d, 1.0)
					changed = true
		if not changed:
			return


## After the caps: a step that still starts later than 0.4 s after the step it was named for did not follow it directly (something else held it
## back: an earlier Crane's turn, a fall that had to land first). Its name is taken off so a link always means "this came straight after that".
static func drop_slow_links(steps: Array[Dictionary]) -> void:
	var starts: Array[float] = AnimationSteps.start_times(steps)
	for i in range(steps.size()):
		var j: int = int(steps[i].get("depends_on", -1))
		if j < 0 or j >= steps.size() or String(steps[i].type) == "wave" or String(steps[j].type) == "wave":
			continue
		if starts[i] - starts[j] > LINK_CAP + 0.0005:
			steps[i].erase("depends_on")


# ---------------------------------------------------------------- IR-171: the 3.0 s cap

## Step `j` and the steps that play together with it (a fall and its spawn).
static func _group(steps: Array[Dictionary], j: int) -> Array[int]:
	var out: Array[int] = [j]
	var anchor: int = int(steps[j].get("with", -1))
	if anchor >= 0 and anchor < steps.size():
		out.append(anchor)
	for p in range(steps.size()):
		if p != j and not out.has(p) and (int(steps[p].get("with", -2)) == j or (anchor >= 0 and int(steps[p].get("with", -2)) == anchor)):
			out.append(p)
	return out


## The floor of a step: its name for a "fire" step, its type for any other.
static func floor_of(step: Dictionary, floors: Dictionary) -> float:
	var key: String = String(step.get("name", "")) if String(step.type) == "fire" else String(step.type)
	return float(floors.get(key, floors.get("default", 0.12)))


## A copy of `step` with its own times times `k` (its length and what happens inside it) and its absolute times times `k_at`.
static func scaled(step: Dictionary, k: float, k_at: float) -> Dictionary:
	var s: Dictionary = step.duplicate(true)
	for key in TIME_KEYS:
		if s.has(key) and (s[key] is float or s[key] is int):
			s[key] = float(s[key]) * (k_at if ABSOLUTE_KEYS.has(key) else k)
	for key in TIME_LISTS:
		if s.has(key) and s[key] is Array:
			var list: Array = s[key]
			for n in range(list.size()):
				list[n] = float(list[n]) * k
	for key in TIME_MAPS:
		if s.has(key) and s[key] is Dictionary:
			var map: Dictionary = s[key]
			for c in map:
				map[c] = float(map[c]) * k
	for key in ["projectiles", "beams"]:
		if s.has(key) and s[key] is Array:
			for p in s[key]:
				var d: Dictionary = p
				for t in ["start", "duration"]:
					if d.has(t):
						d[t] = float(d[t]) * k
	return s


## IR-171 (2) to (4): a plan over `cap` seconds has every length and start offset squeezed by cap / T, except steps already at their floor;
## when the floors keep it longer, the steps above their floors are squeezed harder (the largest factor that fits).
static func compress(steps: Array[Dictionary], cap: float, floors: Dictionary) -> Array[Dictionary]:
	var base: Array[Dictionary] = []
	for s in steps:
		base.append(s.duplicate(true))
	var total: float = AnimationSteps.still_time(base)
	if total <= cap + 0.0001:
		return base
	var k: float = cap / total
	var out: Array[Dictionary] = _squeezed(base, k, floors)
	if AnimationSteps.still_time(out) > cap + 0.0001:
		# the floors keep the plan longer than cap / T promised: squeeze the steps above their floors harder (the largest factor that fits), so a snap is the last resort
		var low: float = 0.0
		var high: float = k
		var tight: Array[Dictionary] = _squeezed(base, 0.0, floors)
		if AnimationSteps.still_time(tight) <= cap + 0.0001:
			for _n in range(14):
				var mid: float = (low + high) * 0.5
				if AnimationSteps.still_time(_squeezed(base, mid, floors)) <= cap + 0.0001:
					low = mid
				else:
					high = mid
			out = _squeezed(base, low, floors)
	# floors may keep the plan too long: whatever ends after the cap is applied at the cap, in plan order
	for _round in range(out.size() + 1):
		var starts: Array[float] = AnimationSteps.start_times(out)
		var snapped_any: bool = false
		for i in range(out.size()):
			if bool(out[i].get("snap", false)) or String(out[i].type) == "debris":
				continue
			var d: float = float(out[i].get("duration", 0.0))
			if starts[i] + d > cap + 0.0001:
				if not bool(out[i].get("blocks", true)) and starts[i] < cap - 0.0001 and d > 0.0:
					out[i] = scaled(out[i], (cap - starts[i]) / d, 1.0)   # an effect that holds nothing back is cut short, not snapped
				else:
					out[i] = snap(out[i], minf(cap, maxf(starts[i], 0.0)))   # IR-171: at its own start when that is before the cap (no dead stretch before the snap)
				snapped_any = true
				break   # later steps may now start earlier or later: look again from the top
		if not snapped_any:
			break
	return out


## One step applied at once at `cap`: every length inside it is 0, its start is the cap, it no longer waits for a partner.
static func snap(step: Dictionary, cap: float) -> Dictionary:
	var s: Dictionary = scaled(step, 0.0, 0.0)
	s["snap"] = true
	s["duration"] = 0.0
	s["at"] = cap
	s.erase("with")
	s.erase("offset")
	s.erase("depends_on")
	s["lead"] = 0.0
	return s


# ---------------------------------------------------------------- IR-189: when each step's cause was complete

## Gives every step that names a cause ("depends_on") the plan second its cause was complete ("cause_done"): the end of that step and of the steps that play
## with it (a fall and its spawn). A step that follows a named hold (IR-01, IR-109, IR-140, IR-151, IR-183) also carries the hold's "hold_rule".
## A test reads `start - cause_done`: at most one frame, or a named hold in between.
static func stamp_cause_done(steps: Array[Dictionary]) -> void:
	var starts: Array[float] = AnimationSteps.start_times(steps)
	for i in range(steps.size()):
		var d: int = int(steps[i].get("depends_on", -1))
		if d < 0 or d >= steps.size():
			continue
		var done: float = 0.0
		for p in _group(steps, d):
			var held: float = float(steps[p].get("duration", 0.0)) if bool(steps[p].get("blocks", true)) else float(steps[p].get("lead", 0.0))
			done = maxf(done, starts[p] + held)
		if int(steps[i].get("with", -1)) == d:   # a fall that starts with its pops: each piece then waits for its own cell (IR-188), so the cause is the pops' start
			done = starts[d]
		if String(steps[d].type) == "fire" and String(steps[d].get("name", "")) == "crane_landing" and starts[i] >= starts[d] and starts[i] < starts[d] + float(steps[d].get("duration", 0.0)):   # what a landing breaks starts at the contact, inside the landing
			done = starts[i]
		if ["special_bounce", "crane_react"].has(String(steps[i].type)):   # a reaction starts at the contact
			done = starts[i]
		if String(steps[i].type) == "fire" and String(steps[d].type) == "special_bounce" and not String(steps[i].get("name", "")).begins_with("crane"):   # IR-354 (4): a set-off special fires when its hop has ended
			done = maxf(done, starts[d] + AnimationSteps.HOP)
		steps[i]["cause_done"] = done
		if i > 0 and String(steps[i - 1].type) == "wait" and bool(steps[i - 1].get("hold", false)) and starts[i] - done > 1.0 / 60.0:
			steps[i]["hold_rule"] = String(steps[i - 1].get("hold_rule", ""))
			steps[i]["hold"] = true   # IR-165: a step that names a hold says it holds


## IR-231 / IR-171: one step of a fall stage squeezed by `k`: its start offset and every delay shrink by `k`, its fall time too but never under FALL_FLOOR,
## and its duration gives back the part of the fall time the floor kept. All the steps of a stage get the same `k`, so their order and overlap stay.
static func _squeeze_stage(step: Dictionary, k: float) -> Dictionary:
	var f0: float = float(step.stage_f)
	var s: Dictionary = scaled(step, k, k)
	if step.has("move_times"):   # IR-336: a stage of whole-path moves shrinks as one (each piece's start and time by k); the shortest time keeps FALL_FLOOR
		var floor_t: float = minf(f0, FALL_FLOOR)
		var longest: float = 0.0
		for key in (s.get("move_times", {}) as Dictionary):
			s.move_times[key] = maxf(float(s.move_times[key]), minf(float((step.move_times as Dictionary)[key]), floor_t))
			longest = maxf(longest, float(s.move_times[key]) + float((s.get("move_delays", {}) as Dictionary).get(key, 0.0)))
		for dkey in ["duration", "base_duration"]:
			if s.has(dkey):
				s[dkey] = maxf(float(s[dkey]), longest)
		s["stage_f"] = f0 * k
		return s
	var new_ft: float = maxf(minf(f0, FALL_FLOOR), f0 * k)
	var back: float = new_ft - f0 * k
	for key in ["duration", "base_duration"]:
		if s.has(key):
			s[key] = float(s[key]) + back
	if s.has("fall_time"):
		s["fall_time"] = new_ft
	s["stage_f"] = new_ft
	return s


## Every step of `base` squeezed by `k` (a copy): a fall stage as one, the others down to their floors.
static func _squeezed(base: Array[Dictionary], k: float, floors: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i in range(base.size()):
		var d: float = float(base[i].get("duration", 0.0))
		var floor_s: float = floor_of(base[i], floors)
		if base[i].has("stage_f"):   # IR-231: a fall stage is squeezed as one: its starts and delays shrink with the plan, each pass keeps its fall time down to the floor
			out.append(_squeeze_stage(base[i], k))
			continue
		var k_step: float = 1.0 if d <= floor_s else maxf(k, floor_s / d)
		if d <= 0.0 and String(base[i].type) == "fall" and base[i].has("with"):   # a placeholder pass of a path stage (length 0): its start offset follows the plan squeeze like the stage's own steps
			k_step = k
		var sq: Dictionary = scaled(base[i], k_step, k)
		if k_step > k and (String(base[i].type) == "clear" or String(base[i].type) == "wave"):   # IR-224: the pops of a wave start later by their delays; a floor on the pop's own length must not keep the delays while the falls into those cells shrink
			for dkey in ["delays", "pop_delays"]:
				if base[i].has(dkey) and base[i][dkey] is Array:
					var dl: Array = (base[i][dkey] as Array).duplicate()
					for n in range(dl.size()):
						dl[n] = float(dl[n]) * k
					sq[dkey] = dl
		out.append(sq)
	settle_rocket_waits(out)   # IR-169 (7): the squeeze moved the landings and the fire by different amounts: the wait is worked out again on the squeezed plan, so the squeeze fits around it
	return out


## IR-169 + GDD row 44 ("pieces fall and refill before each waiting special fires"): a special set off by a hitter fires at its contact time, but when the logic
## resolved a gravity pass between the hitter and the special's own fire, the fire waits until that pass has landed (its targets are cells of the board after it).
## Call once the falls have their final times; running it again changes nothing. Looks only.
static func settle_set_offs(steps: Array[Dictionary]) -> void:
	var starts: Array[float] = AnimationSteps.start_times(steps)
	for i in range(steps.size()):
		var s: Dictionary = steps[i]
		if String(s.type) != "fire" or not ["orb_fire", "blast"].has(String(s.get("name", ""))) or not s.has("set_off_by") or not s.has("at"):   # a set-off Rocket keeps IR-169: its beam starts at contact + 0.12 s and meets pieces as they land
			continue
		var hitter: int = int(s.set_off_by)
		if hitter < 0 or hitter >= steps.size() or not ["blast", "orb_fire"].has(String(steps[hitter].get("name", ""))):
			continue   # a beam or a Crane landing keeps IR-169 exactly: the set-off special fires at contact + 0.12 s
		var end: float = _fall_end_between(steps, starts, hitter, i)
		if end > float(s.at) + 0.0005:
			s["at"] = end
			starts = AnimationSteps.start_times(steps)


## IR-169: a special that arrived by falling is touched only when its fall has landed. `retime_chains` works that out early; the falls are then re-timed (IR-231 shortens and overlaps
## them), so the contact it stored can be late (or early) against the falls as they finally play. Re-reads the landing of each such fall and moves the reaction and everything pinned
## at or after it (take-off, landing, hops, early falls) by the difference, so a Crane or Rocket reacts the frame its fall lands and nothing waits in between. Looks only.
static func settle_contacts(steps: Array[Dictionary]) -> void:
	var jobs: Array[int] = []
	for i in range(steps.size()):
		var t: String = String(steps[i].type)
		if t == "crane_react" and int(steps[i].get("cause", -1)) >= 0 and steps[i].has("contact") and steps[i].has("hitter"):
			jobs.append(i)
	jobs.sort_custom(func(a: int, b: int) -> bool: return float(steps[a].contact) < float(steps[b].contact))
	for i in jobs:
		var s: Dictionary = steps[i]
		var starts: Array[float] = AnimationSteps.start_times(steps)
		var cause: int = int(s.cause)
		var cell: Vector2i = s.cell
		if cause >= steps.size() or String(steps[cause].type) != "fall":
			continue
		var land: float = -1.0
		var f: Dictionary = steps[cause]
		for m in f.moves:
			if m["to"] == cell and m["from"] != cell:
				var delay: float = float((f.get("move_delays", {}) as Dictionary).get(cell, (f.get("column_delays", {}) as Dictionary).get(cell.x, 0.0)))
				land = starts[cause] + delay + AnimationSteps.move_time(f, cell)
		if land < 0.0:
			continue
		var hit: float = AnimationSteps._hit_time(steps, starts, int(s.hitter), cell)
		var new_c: float = maxf(hit, land)
		var delta: float = new_c - float(s.contact)
		if absf(delta) <= 0.0005 or new_c < 0.0:
			continue
		var old_c: float = float(s.contact)
		for k in range(steps.size()):
			if not steps[k].has("at") or float(steps[k].at) < old_c - 0.0005:
				continue
			for key in ABSOLUTE_KEYS:
				if steps[k].has(key):
					steps[k][key] = float(steps[k][key]) + delta


# ---------------------------------------------------------------- IR-169 (7): a set-off Rocket waits for a piece still falling in its beam

## A set-off Rocket (a rocket_fire step set off by a hitter, with a special_bounce on its cell) fires at contact + 0.12 s, UNLESS a piece whose destination is a cell of its line is
## falling at that moment (its fall started at or before contact + 0.12 s and lands after it): then it fires at the latest such landing. A piece that starts later, or that is
## destined outside the line, does not count; nor do the pieces of the Rocket's own refill. Everything pinned to the plan after the fire moves by the same amount, so the chain keeps
## its order. Never moves a fire earlier. Safe to call again (a second call changes nothing); `_squeezed` calls it so the plan's squeeze fits around the wait. Looks only.
static func settle_rocket_waits(steps: Array[Dictionary]) -> void:
	var order: Array[int] = []
	for i in range(steps.size()):
		var s: Dictionary = steps[i]
		if String(s.type) == "fire" and String(s.get("name", "")) == "rocket_fire" and s.has("set_off_by") and s.has("at") and not bool(s.get("snap", false)):
			order.append(i)
	order.sort_custom(func(a: int, b: int) -> bool: return float(steps[a].at) < float(steps[b].at))
	for i in order:
		var starts: Array[float] = AnimationSteps.start_times(steps)
		var s: Dictionary = steps[i]
		var c: float = -INF   # the latest hop on the Rocket's cell that starts at or before its fire
		for j in range(steps.size()):
			if String(steps[j].type) == "special_bounce" and steps[j].get("cell", AnimationSteps.NO_CELL) == s.cell and starts[j] <= starts[i] + 0.0005:
				c = maxf(c, starts[j])
		if c == -INF:
			continue
		var base: float = c + AnimationSteps.HOP
		var end: float = base
		var line: Dictionary = {}
		for cell in s.get("cells", []):
			line[cell] = true
		var own: Array[int] = _moves_with(steps, i)   # the Rocket's own pop and refill: they start with the fire, so they are read as if the fire stood at `base`
		for j in range(steps.size()):
			if j >= i or bool(steps[j].get("snap", false)) or own.has(j):   # only pieces earlier in plan list order than the fire count (started or not)
				continue
			var t0: float = starts[j]
			for pc in _pieces_of(steps[j], t0):
				if not line.has(pc.to) or pc.to == s.cell:
					continue
				end = maxf(end, float(pc.land))
		var old_at: float = float(s.at)
		var delta: float = end - old_at
		if delta < 0.0:   # a later pass shortened a fall it was waiting for: give back the wait it added, never more
			delta = maxf(delta, -float(s.get("wait_shift", 0.0)))
		if absf(delta) <= 0.0005:
			continue
		for k in range(steps.size()):
			if k >= i and steps[k].has("at") and float(steps[k].at) >= old_at - 0.0005:   # only what the fire caused (it comes after the fire in list order): a step before it, like a Crane's take-off, keeps its time
				for key in ABSOLUTE_KEYS:
					if steps[k].has(key):
						steps[k][key] = float(steps[k][key]) + delta
		s["wait_shift"] = float(s.get("wait_shift", 0.0)) + delta
		if float(s.wait_shift) > 0.0005:
			s["hold_rule"] = "IR-169"   # IR-189: the fire's lateness is a named hold (the Rocket stays primed in its cell)
			s["hold"] = true
		else:
			s.erase("hold_rule")
			s.erase("hold")


## The falling pieces of one fall or spawn step that starts at `t0`: [{"to", "start", "land"}] (what the Rocket's wait reads).
static func _pieces_of(s: Dictionary, t0: float) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var ft: float = float(s.get("fall_time", 0.3))
	if String(s.type) == "fall":
		var cd: Dictionary = s.get("column_delays", {})
		var md: Dictionary = s.get("move_delays", {})
		for m in s.get("moves", []):
			var to: Vector2i = m["to"]
			var from: Vector2i = m["from"]
			var d: float = float(md.get(to, cd.get(from.x, 0.0)))
			out.append({"to": to, "start": t0 + d, "land": t0 + d + AnimationSteps.move_time(s, to)})
	elif String(s.type) == "spawn":
		var cds: Dictionary = s.get("cell_delays", {})
		var cc: Dictionary = s.get("column_delays", {})
		for p in s.get("pieces", []):
			if bool(p.get("held", false)):
				continue
			var cell: Vector2i = p.cell
			var d2: float = float(cds.get(cell, cc.get(cell.x, 0.0)))
			out.append({"to": cell, "start": t0 + d2, "land": t0 + d2 + float(p.get("time", ft))})
	return out


## The steps that start with step `i` (directly or through other `with` steps): they move when it moves.
static func _moves_with(steps: Array[Dictionary], i: int) -> Array[int]:
	var out: Array[int] = []
	var grew: bool = true
	while grew:
		grew = false
		for j in range(steps.size()):
			var w: int = int(steps[j].get("with", -1))
			if w >= 0 and not out.has(j) and (w == i or out.has(w)) and not steps[j].has("at"):
				out.append(j)
				grew = true
	return out
