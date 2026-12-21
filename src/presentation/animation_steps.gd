# Turns the Array[BoardEvent] a move returned into a list of simple animation steps (plain Dictionaries),
# in the same order, each with its duration in seconds. Pure logic: no nodes, no tweens; AnimationQueue plays the steps.
# It also works out what each new piece looks like: a refill's colours come from the event (data.colors),
# a shuffle's (or an old event's without colours) are followed through to the final board.
# Check: GUT tests for AnimationSteps.build (test-engineer); F5 runs the greybox scene that plays them.
class_name AnimationSteps
extends RefCounted

# Durations in seconds. GDD › Feel, juice & sound › Visual timing gives swap 0.15, invalid swap 0.2,
# match clear 0.12, special created 0.25, Firecracker 0.2, and 0.15 between finale Rockets.
# The rest are greybox guesses (provisional) until the video frames are measured.
const SWAP: float = 0.15
const INVALID_SWAP: float = 0.2
const CLEAR: float = 0.12
const SPECIAL: float = 0.25
const BLAST: float = 0.2
const FINALE_GAP: float = 0.15
const FALL_BASE: float = 0.25     # IR-130: a fall of 1 cell lasts this long (0.25 to 0.35 s for 1 to 3 cells)
const FALL_PER_CELL: float = 0.025   # each extra cell of distance adds this
const FALL_MAX: float = 0.5
const STAGGER: float = 0.01       # IR-130: each falling column starts this much later than the one before ...
const STAGGER_MAX: float = 0.05   # ... but never more than this
const SQUASH_TIME: float = 0.08   # IR-130: the landing squash
const SQUASH_SCALE: float = 0.88
const FIRE: float = 0.15          # provisional: Rocket, Orb, combo and Crane flashes
const HIT: float = 0.1            # provisional
const OBSTACLE_GONE: float = 0.1  # provisional
const COLLECT: float = 0.25       # provisional (the GDD's collect ring is 250-300 ms)
const SHUFFLE: float = 0.3        # provisional
const LIFT_HOLD: float = 0.25     # provisional: a set-off special glows this long at its cell before it fires
const CRANE_TARGET: float = 0.3   # provisional: the Crane's target marker shows
const CRANE_BUMP: float = 0.15    # provisional: pause for each Crane bump
const CRANE_FLIGHT: float = 0.4   # provisional: the Crane flies from its cell to the target
const DEW: float = 0.2            # provisional: a dew splash
const GOURD_OPEN: float = 0.2     # provisional: a water gourd opening
const ROCKET_FIRE: float = 0.25   # provisional: the mark crosses the Rocket's line (IR-108: 0.15 to 0.40 s)
const CONVERT: float = 0.25       # provisional: a Jade Orb turns its pieces into specials, all at once (IR-108: at most 0.30 s)
const ORB_PACE: float = 0.15      # IR-108: inside a Jade Orb combo the next special starts at most this long after the one before
const LIGHT_UP: float = 0.6       # IR-121: a lit lantern glows, sparkles and fades for about this long (0.55 to 0.65)
const ALLY_BUBBLE: float = 0.8    # IR-122: how long a freed pangolin's bubble stays (0.7 to 0.9)
const ALLY_ROLL: float = 0.9      # IR-122: how long it rolls off the board (at most 1.0)
const COMBO_GAP: float = 0.10     # IR-128: the next special / flight of a combo starts at most this long after the one before
const COMBO_CAP: float = 2.95     # IR-128: a combo plan ends by 3.0 s; gaps shrink to fit
const COMBO_MIN_GAP: float = 0.005
const COMBO_FLIGHT: float = 0.45  # IR-132: a Crane flight inside a combo
const COMBO_TARGET: float = 0.2   # IR-132: the dotted preview of a combo flight
const TRAIL: float = 0.25         # IR-132: seconds of trail behind a flying Crane
const WAVE_RING: float = 0.2      # IR-129: seconds between one ring of the Orb + Orb wave and the next
const WAVE_POP: float = 0.1       # IR-129: one cell's pop
const NO_CELL: Vector2i = Vector2i(-1, -1)

## A new piece whose colour can't be known from the events (it was refilled, then destroyed by a special
## before the move ended). The view draws it as a grey "?".
const UNKNOWN_LOOK: Dictionary = {"kind": "plain", "color": "?", "item": ""}

const FIRE_EVENTS: Array[String] = ["rocket_fire", "orb_fire", "combo", "crane_target", "crane_takeoff", "crane_landing"]


## The steps for one list of events. `before` = BoardSnapshot.piece_grid(board) taken BEFORE the move;
## `after` = the board after the move (used to colour new pieces that are still there at the end).
## Step types: swap, invalid_swap, clear, special, fall, spawn, fire, hit, obstacle_cleared, collect,
## shuffle, wait, goal_done, outcome, and a final sync (the view then matches the real board exactly).
## `allies_freed_before` = pangolins already freed in this attempt (IR-122: they say "Thank you!" and "Yay!" in turn).
static func build(events: Array[BoardEvent], before: Dictionary, after: BoardModel, allies_freed_before: int = 0) -> Array[Dictionary]:
	var new_pieces: Dictionary = new_piece_looks(events, before, after)
	var steps: Array[Dictionary] = []
	# Chained specials stay drawn until they fire. `looks` follows what is at each cell (only to spot specials),
	# `ghosts` = cells holding a lifted special that has not fired yet, `lift_next` = lifted by the match just before.
	var looks: Dictionary = before.duplicate()
	var ghosts: Dictionary = {}
	var lift_next: Array[Vector2i] = []
	var last_fire_cell: Vector2i = NO_CELL
	var last_swap: Array[Vector2i] = []
	var crane_target: Vector2i = NO_CELL
	var crane_color: String = ""
	# Index of the latest clear / fire step since the last fall or spawn: dew and gourd steps play "with" them.
	var last_clear_step: int = -1
	var last_fire_step: int = -1
	# IR-108: where a Jade Orb combo starts in `steps` (-1 = none) and what it makes; `last_combo` = the latest combo's name.
	var orb_first: int = -1
	var orb_kind: String = ""
	var last_combo: String = ""
	var allies: int = 0   # IR-122: creatures freed so far in this list of events
	var pending_fall: int = -1          # index of the fall step a refill right after it plays together with
	var squash_cells: Array[Vector2i] = []   # IR-130: cells that just landed; a squash step is added after them
	var wave_origin: Vector2i = NO_CELL      # IR-129: an Orb + Orb combo's clear is drawn as a wave from here
	var crane_pair: bool = false             # IR-128: two Cranes were swapped (their flights overlap)
	var last_takeoff: int = -1
	for i in range(events.size()):
		var e: BoardEvent = events[i]
		if not squash_cells.is_empty() and e.type != "refill":
			_add_squash(steps, squash_cells)
			squash_cells = []
		match e.type:
			"swap":
				if String((looks.get(e.cells[0], {}) as Dictionary).get("kind", "")) == "crane" and String((looks.get(e.cells[1], {}) as Dictionary).get("kind", "")) == "crane":
					crane_pair = true
				last_swap = e.cells.duplicate()
				_swap_looks(looks, e.cells[0], e.cells[1])
				steps.append({"type": "swap", "from": e.cells[0], "to": e.cells[1], "duration": SWAP})
			"invalid_swap":
				steps.append({"type": "invalid_swap", "from": e.cells[0], "to": e.cells[1], "duration": INVALID_SWAP})
			"match":
				for c in e.cells:
					if looks.has(c) and BoardModel.SPECIAL_KINDS.has(String(looks[c].get("kind", ""))):
						lift_next.append(c)   # a special in a match is lifted, not cleared (IR-50); it fires later
					looks.erase(c)
			"clear":
				var lifted: Array[Vector2i] = lift_next.duplicate()
				lift_next.clear()
				for c in e.cells:
					var kind: String = String(looks[c].get("kind", "")) if looks.has(c) else ""
					if BoardModel.SPECIAL_KINDS.has(kind) and _is_lifted(e.source, kind, c, last_fire_cell, last_swap):
						lifted.append(c)
					looks.erase(c)
				for c in lifted:
					ghosts[c] = true
				last_fire_cell = NO_CELL
				last_clear_step = steps.size()
				if wave_origin != NO_CELL:
					steps.append(wave_step(wave_origin, e.cells))   # IR-129: the Orb + Orb clear is a wave
					wave_origin = NO_CELL
				else:
					var clear_step: Dictionary = {"type": "clear", "cells": e.cells.duplicate(), "lifted": lifted, "duration": CLEAR}
					# IR-132: the clear of a Crane's own cell right after its take-off plays at the take-off (the piece is already gone)
					if last_takeoff >= 0 and last_takeoff == steps.size() - 1 and e.cells.size() == 1 and e.cells[0] == (steps[last_takeoff].get("from", NO_CELL) as Vector2i):
						clear_step["with"] = last_takeoff
						clear_step["skip_pop"] = true
					steps.append(clear_step)
			"special_created":
				looks[e.cell] = {"kind": e.kind, "color": e.color, "item": ""}
				if bool(e.data.get("finale", false)):
					steps.append({"type": "wait", "duration": FINALE_GAP})
				var look: Dictionary = {"kind": e.kind, "color": e.color, "item": ""}
				var made: Dictionary = {"type": "special", "cell": e.cell, "look": look, "duration": SPECIAL}
				if bool(e.data.get("finale", false)):
					made["finale"] = true   # IR-109: retime_finale spaces these out
				steps.append(made)
			"fall":
				var fall_moves: Array = e.data.get("moves", []) as Array
				apply_fall(looks, fall_moves)
				last_clear_step = -1
				last_fire_step = -1
				pending_fall = steps.size()
				squash_cells = _landed_cells(fall_moves)
				steps.append(fall_step_for(fall_moves))
			"refill":
				for c in e.cells:
					looks[c] = {"kind": "plain"}
				last_clear_step = -1
				last_fire_step = -1
				var together: int = pending_fall if pending_fall >= 0 and pending_fall == steps.size() - 1 else -1
				steps.append(_spawn_step(new_pieces.get(i, []), e.cells, steps[together] if together >= 0 else {}, together))
				pending_fall = -1
				if not squash_cells.is_empty():
					squash_cells.append_array(e.cells)
			"drop_enter":
				# The item replaces the new piece the refill just placed there.
				looks[e.cell] = {"kind": "drop", "color": "", "item": String(e.data.get("item", ""))}
			"blast":
				last_fire_cell = e.cell
				if orb_first < 0:   # IR-108: no LIFT_HOLD wait inside a Jade Orb combo
					_hold_for_ghost(steps, ghosts, e.cell)
				last_fire_step = steps.size()
				var size: int = 5 if last_combo == "firecracker_firecracker" else 3   # IR-108: only the double Firecracker is 5x5
				last_combo = ""
				steps.append({"type": "fire", "name": e.type, "cell": e.cell, "cells": e.cells.duplicate(), "size": size, "duration": BLAST})
				steps.append(_debris_step(blast_particles(e.cell, size), steps.size() - 1))   # IR-133: sparks thrown by the blast
			"hit":
				steps.append({"type": "hit", "cell": e.cell, "layer": String(e.data.get("layer", "")),
					"id": String(e.data.get("id", "")), "hp": int(e.data.get("hp", 0)), "duration": HIT})
			"obstacle_cleared":
				var cleared_id: String = String(e.data.get("id", ""))
				steps.append({"type": "obstacle_cleared", "cell": e.cell, "id": cleared_id, "duration": OBSTACLE_GONE})
				if cleared_id != "OB07":   # IR-133: chunks of the broken obstacle (a freed pangolin throws none)
					steps.append(_debris_step(chunk_particles(e.cell, cleared_id), steps.size() - 1))
				if cleared_id == "OB07":
					steps.append(_ally_step(e.cell, steps.size() - 1, allies_freed_before + allies, after.width))
					allies += 1
			"shrine_lit":
				steps.append(_light_up_step("OB05", e))
			"lantern_lit":
				steps.append(_light_up_step("OB08", e))
			"crane_bump":
				# IR-96: a short pause so the player sees the bump; the bumped Crane stays on screen until it takes off.
				steps.append({"type": "wait", "duration": CRANE_BUMP})
			"collected":
				looks.erase(e.cell)
				steps.append({"type": "collect", "cell": e.cell, "item": String(e.data.get("item", "")), "duration": COLLECT})
			"shuffle":
				for c in e.cells:
					looks[c] = {"kind": "plain"}
				steps.append({"type": "shuffle", "pieces": new_pieces.get(i, []), "duration": SHUFFLE})
			"dew_given":
				var source: String = String(e.data.get("source", ""))
				var dew: Dictionary = {"type": "dew_given", "cell": e.cell, "source": source, "duration": DEW}
				var dew_with: int = last_clear_step if source == "match" else _special_partner(last_fire_step, last_clear_step)
				if dew_with >= 0:
					dew["with"] = dew_with
				steps.append(dew)
			"gourd_opened":
				var gourd: Dictionary = {"type": "gourd_opened", "cell": e.cell, "duration": GOURD_OPEN}
				var gourd_with: int = _special_partner(last_fire_step, last_clear_step)
				if gourd_with >= 0:
					gourd["with"] = gourd_with
				steps.append(gourd)
			"goal_done":
				# No time of its own: the HUD marks the goal done at once while later steps still play (IR-56).
				steps.append({"type": "goal_done", "goal": int(e.data.get("goal", -1)), "id": String(e.data.get("id", "")),
					"fragment": bool(e.data.get("fragment", false)), "duration": 0.0})
			"win", "fail":
				steps.append({"type": "outcome", "name": e.type, "data": e.data.duplicate(), "duration": 0.0})
			_:
				if FIRE_EVENTS.has(e.type):
					if e.type == "crane_target":
						crane_target = e.cell
						crane_color = e.color
					elif e.type != "combo" and e.type != "crane_landing":
						last_fire_cell = e.cell
						if orb_first < 0:   # IR-108: no LIFT_HOLD wait inside a Jade Orb combo
							_hold_for_ghost(steps, ghosts, e.cell)
					var cells: Array[Vector2i] = e.cells.duplicate()
					if cells.is_empty() and e.cell != Vector2i(-1, -1):
						cells.append(e.cell)
					var fire: Dictionary = {"type": "fire", "name": e.type, "cell": e.cell, "cells": cells, "duration": FIRE}
					if e.type == "crane_target":
						fire["duration"] = CRANE_TARGET
					elif e.type == "rocket_fire":
						fire["direction"] = "row" if e.kind == "rocket_row" else "column"   # IR-108: which way the mark travels
						fire["duration"] = ROCKET_FIRE
						fire["beam"] = _beam(e.cell, e.kind == "rocket_row", after.width, after.height)   # IR-133: edge to edge
					elif e.type == "crane_takeoff":
						fire["target"] = crane_target   # NO_CELL when the Crane has nowhere to fly
						fire["color"] = crane_color
						fire["duration"] = CRANE_FLIGHT
						fire["from"] = e.cell   # IR-108: the view draws the flight from `from` to `to` along `path`
						fire["to"] = crane_target
						fire["carried"] = _carried_name(String(e.data.get("carried", "")))
						fire["path"] = flight_path(e.cell, crane_target)
						fire["curve"] = flight_curve(e.cell, crane_target)   # IR-132: a smooth arc, with a trail
						fire["trail"] = TRAIL
						fire["flap_hz"] = FLAP_HZ   # IR-136: wings flap at least 6 times a second
						last_takeoff = steps.size()
					elif e.type == "crane_landing":
						fire["target"] = crane_target
					elif e.type == "combo" and String(e.data.get("name", "")) == "orb_orb":
						wave_origin = e.cell   # IR-129: only the Orb's cell flashes; the wave does the rest
						fire["cells"] = [e.cell] as Array[Vector2i]
						fire["duration"] = ORB_PACE
					last_fire_step = steps.size()
					steps.append(fire)
					if e.type == "orb_fire" and String(e.data.get("converts_to", "")) == "crane":
						orb_first = steps.size() - 1
						orb_kind = "crane"
						_add_convert(steps, e.cells, ["crane"], orb_first)
					elif e.type == "combo":
						last_combo = String(e.data.get("name", ""))
						if last_combo == "orb_rocket" or last_combo == "orb_firecracker":
							orb_first = steps.size() - 1
							orb_kind = "rocket" if last_combo == "orb_rocket" else "firecracker"
							var kinds: Array = (e.data.get("directions", []) as Array) if orb_kind == "rocket" else ["firecracker"]
							_add_convert(steps, e.cells, kinds, orb_first)
				# Anything else ("match", whose "clear" follows; "booster"; new types) has no step.
	if not squash_cells.is_empty():
		_add_squash(steps, squash_cells)
	if orb_first >= 0 and orb_kind == "rocket":
		_schedule_combo(steps, orb_first, "rocket_fire")
	elif orb_first >= 0 and orb_kind == "firecracker":
		_schedule_combo(steps, orb_first, "blast")
	elif (orb_first >= 0 and orb_kind == "crane") or crane_pair:
		_schedule_combo(steps, maxi(orb_first, 0), "crane")
	steps.append({"type": "sync", "duration": 0.0, "grid": BoardSnapshot.piece_grid(after)})
	return steps


## IR-121: one light-up effect over the lit lantern's whole footprint: glow, then sparkles, then a fade (about 0.6 s in all).
## It never blocks: the next step starts when the old plain "obstacle_cleared" step would have ended (`lead`).
static func _light_up_step(id: String, e: BoardEvent) -> Dictionary:
	var cells: Array[Vector2i] = e.cells.duplicate()
	if cells.is_empty():
		cells.append(e.cell)
	return {"type": "light_up", "id": id, "cell": e.cell, "cells": cells, "duration": LIGHT_UP,
		"glow": LIGHT_UP * 0.35, "sparkles": LIGHT_UP * 0.4, "fade": LIGHT_UP * 0.25, "sparkle_count": 5,
		"blocks": false, "lead": OBSTACLE_GONE}


## IR-122: a freed pangolin says its line in a bubble and rolls to the nearer side of the board. It plays with the
## obstacle's clear step (`with`) and never blocks. Line k of the attempt is ally_lines[k mod 2] from the prompts file.
static func _ally_step(cell: Vector2i, clear_step: int, number: int, board_width: int) -> Dictionary:
	var lines: Array[String] = TutorialPrompts.ally_lines()
	var line: String = lines[number % lines.size()] if not lines.is_empty() else ""
	var left: bool = 2 * cell.x <= board_width - 1   # the middle column of an odd width counts as left
	return {"type": "ally_free", "cell": cell, "line": line, "bubble": ALLY_BUBBLE, "roll_to": "left" if left else "right",
		"roll_seconds": ALLY_ROLL, "duration": maxf(ALLY_BUBBLE, ALLY_ROLL), "blocks": false, "lead": 0.0, "with": clear_step}


## IR-136: how fast a flying Crane flaps (open-closed-open cycles per second).
const FLAP_HZ: float = 8.0


## IR-136: true while the Crane's wings are open, `t` seconds after THIS step's take-off (0 to its duration).
## Open for the first half of each cycle, closed for the second half, so it starts open at take-off.
static func wing_open(step: Dictionary, t: float) -> bool:
	var hz: float = float(step.get("flap_hz", FLAP_HZ))
	var time: float = clampf(t, 0.0, float(step.get("duration", 0.0)))
	return fposmod(time * hz, 1.0) < 0.5


## IR-136: the same plan with every "flap_hz" removed (a test helper: nothing else differs).
static func without_flaps(steps: Array[Dictionary]) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for s in steps:
		var copy: Dictionary = s.duplicate(true)
		copy.erase("flap_hz")
		out.append(copy)
	return out


## IR-137: what a Crane carries and where it is `t` seconds after take-off: {"kind", "visible", "pos"} (cell units).
## It is drawn for the whole flight (visible) when it carries a Rocket or Firecracker, and rides the step's curve.
static func carried_at(step: Dictionary, t: float) -> Dictionary:
	var kind: String = String(step.get("carried", "none"))
	var curve: Array = step.get("curve", [])
	var from: Vector2 = Vector2(step.get("from", NO_CELL))
	var pos: Vector2 = from
	var duration: float = float(step.get("duration", 0.0))
	if curve.size() >= 2 and duration > 0.0:
		var f: float = clampf(t / duration, 0.0, 1.0) * float(curve.size() - 1)
		var i: int = mini(int(f), curve.size() - 2)
		pos = (curve[i] as Vector2).lerp(curve[i + 1] as Vector2, f - float(i))
	return {"kind": kind, "visible": kind != "none", "pos": pos}


## IR-108: the Crane's carried special as the step names it ("none", "rocket" or "firecracker").
static func _carried_name(kind: String) -> String:
	if kind == "rocket_row" or kind == "rocket_col":
		return "rocket"
	return "firecracker" if kind == "firecracker" else "none"


## IR-108: cells the view draws a Crane at while it flies: `from`, a few cells in between, `to` (at least 3 positions).
## With no landing cell (the Crane has nowhere to go) the path is just the take-off cell, three times.
static func flight_path(from: Vector2i, to: Vector2i) -> Array[Vector2i]:
	var path: Array[Vector2i] = []
	if to == NO_CELL:
		return [from, from, from] as Array[Vector2i]
	var count: int = clampi(maxi(absi(to.x - from.x), absi(to.y - from.y)) + 1, 3, 8)
	for k in range(count):
		var t: float = float(k) / float(count - 1)
		path.append(Vector2i(roundi(lerpf(from.x, to.x, t)), roundi(lerpf(from.y, to.y, t))))
	path[0] = from
	path[count - 1] = to
	return path


## IR-108: ONE step for a Jade Orb conversion, played together with the combo's flash (`with_step`). `kinds` is one
## kind per cell, or a single kind for all of them. The converted pieces are not made one by one.
static func _add_convert(steps: Array[Dictionary], cells: Array[Vector2i], kinds: Array, with_step: int) -> void:
	var each: Array[String] = []
	for k in range(cells.size()):
		each.append(String(kinds[k]) if kinds.size() == cells.size() else String(kinds[0]))
	steps.append({"type": "convert", "cells": cells.duplicate(), "kinds": each, "duration": CONVERT, "with": with_step})


## IR-128 and IR-132: a combo that sets off many specials (Jade Orb + Rocket, Firecracker or Crane, Crane + Crane) plays its
## "units" (one Rocket, blast or Crane flight each) overlapped: each starts at most COMBO_GAP after the one before, and the
## gap shrinks until the whole plan ends by COMBO_CAP. Every step of a unit gets an exact start ("at"). Steps are never
## dropped or merged. `mode` = "rocket_fire", "blast" or "crane".
static func _schedule_combo(steps: Array[Dictionary], first: int, mode: String) -> void:
	var begin: int = -1
	for i in range(first, steps.size()):
		var s: Dictionary = steps[i]
		if s.type == "fire" and ((mode == "crane" and (s.name == "crane_target" or s.name == "crane_takeoff")) or s.name == mode):
			begin = i
			break
	if begin < 0:
		return
	var ts: float = _blocking_end(steps.slice(0, begin))   # the opener (swap, conversion, first clean-up) plays in order
	var gap: float = COMBO_GAP
	var units: int = _assign_units(steps, begin, mode, ts, gap)
	for _round in range(6):
		if units < 2:
			break
		var total: float = still_time(steps)
		if total <= COMBO_CAP:
			break
		var fixed: float = total - float(units - 1) * gap
		gap = clampf(gap * (COMBO_CAP - fixed) / maxf(total - fixed, 0.001), COMBO_MIN_GAP, COMBO_GAP)
		_assign_units(steps, begin, mode, ts, gap)
	if mode == "crane":
		_mark_crane_origins(steps)


## Gives every step from `begin` on its start time. Returns how many units there are.
## A step that already says "with" keeps playing together with its partner.
static func _assign_units(steps: Array[Dictionary], begin: int, mode: String, ts: float, gap: float) -> int:
	var cd: float = clampf(gap, 0.01, CLEAR)        # a pop is as short as the gap needs, so a fall never waits long
	var lead: float = minf(0.04, gap * 0.5)         # the pop starts just after the beam
	var unit: int = -1
	var targeted: bool = false
	var f: float = ts            # start of this unit
	var flight_at: float = ts
	var land_at: float = ts
	var in_air: bool = false
	var cursor: float = ts       # the steps that change the board never start before this (they stay in order)
	var ready: float = ts        # a fall starts after the pop before it has ended
	var fall_end: float = ts
	for i in range(begin, steps.size()):
		var s: Dictionary = steps[i]
		var t: String = String(s.type)
		if t == "sync" or t == "outcome":
			break
		if t == "fire":
			var n: String = String(s.name)
			if mode != "crane" and n == mode:
				unit += 1
				f = ts + float(unit) * gap
				s["at"] = f
				s["duration"] = minf(float(s.duration), ORB_PACE)
				continue
			if mode == "crane" and n == "crane_target":
				unit += 1
				targeted = true
				s["at"] = ts + float(unit) * minf(gap, 0.03)
				s["duration"] = COMBO_TARGET
				continue
			if mode == "crane" and n == "crane_takeoff":
				if not targeted:
					unit += 1
				targeted = false
				flight_at = ts + COMBO_TARGET + float(unit) * gap
				land_at = flight_at + COMBO_FLIGHT
				in_air = true
				s["at"] = flight_at
				s["duration"] = COMBO_FLIGHT
				s["combo"] = true
				continue
			if mode == "crane" and n == "crane_landing":
				in_air = false
				cursor = maxf(cursor, land_at)
				s["at"] = land_at
				continue
		if s.has("with") or t == "goal_done":
			continue
		match t:
			"clear":
				cursor = maxf(cursor, (land_at if mode == "crane" else f + lead))
				s["duration"] = minf(float(s.duration), cd)
				s["at"] = cursor
				ready = cursor + float(s.duration)
			"fall", "spawn":
				cursor = maxf(cursor, ready)
				s["at"] = cursor
				fall_end = cursor + float(s.duration)
			"squash":
				s["at"] = fall_end
			_:
				s["at"] = flight_at if in_air else cursor
	return unit + 1


## IR-132: the Cranes of a combo are in the air together, so a flight may take off before the fall of an earlier landing
## has played. `from_view` = the cell the piece is still on in the picture when it takes off (the board state of the
## falls that have not played yet is undone).
static func _mark_crane_origins(steps: Array[Dictionary]) -> void:
	var starts: Array[float] = start_times(steps)
	for i in range(steps.size()):
		var s: Dictionary = steps[i]
		if s.type != "fire" or s.name != "crane_takeoff":
			continue
		var cell: Vector2i = s.from
		for j in range(i - 1, -1, -1):
			if steps[j].type == "fall" and starts[j] > starts[i] + 0.0001:
				var moves: Array = steps[j].moves
				for k in range(moves.size() - 1, -1, -1):
					if moves[k]["to"] == cell:
						cell = moves[k]["from"]
		s["from_view"] = cell


## True when the plan holds a combo (a "combo" fire, a Jade Orb conversion or wave, or Cranes flying together):
## the Skip button shows (IR-128).
static func is_combo(steps: Array[Dictionary]) -> bool:
	for s in steps:
		var t: String = String(s.type)
		if t == "convert" or t == "wave":
			return true
		if t == "fire" and (s.name == "combo" or bool(s.get("combo", false))):
			return true
	return false


## IR-128: jumps to the finished board. `applied` = how many steps are applied (all of them); `grid` = the board the
## last "sync" step carries (BoardSnapshot.piece_grid of the finished board).
static func skip_at(steps: Array[Dictionary], t: float) -> Dictionary:
	var grid: Dictionary = {}
	for s in steps:
		if String(s.type) == "sync":
			grid = s.get("grid", {})
	return {"result_at": t, "applied": steps.size(), "grid": grid}


## The end of the last step that is not debris: the board is ready for the next swap then (IR-133).
static func still_time(steps: Array[Dictionary]) -> float:
	var starts: Array[float] = start_times(steps)
	var latest: float = 0.0
	for i in range(steps.size()):
		if String(steps[i].type) != "debris":
			latest = maxf(latest, starts[i] + float(steps[i].get("duration", 0.0)))
	return latest


# ---------------------------------------------------------------- falls, squash, Crane curves, wave, beams, debris

## A fall step: acceleration ("ease": "in"), 0.25 s for 1 cell plus 0.025 s per extra cell, and each column starting a
## little after the one before (`column_delays`, at most STAGGER_MAX). "fall_time" = how long one piece moves.
static func fall_step_for(moves: Array) -> Dictionary:
	var longest: int = 1
	var columns: Array[int] = []
	for m in moves:
		longest = maxi(longest, absi(int(m["to"].y) - int(m["from"].y)))
		var x: int = int(m["to"].x)
		if not columns.has(x):
			columns.append(x)
	var delays: Dictionary = column_delays(columns)
	var base: float = clampf(FALL_BASE + FALL_PER_CELL * float(longest - 1), FALL_BASE, FALL_MAX)
	return {"type": "fall", "moves": moves.duplicate(true), "ease": "in", "fall_time": base, "column_delays": delays,
		"duration": base + _largest(delays)}


static func column_delays(columns: Array[int]) -> Dictionary:
	var sorted: Array[int] = columns.duplicate()
	sorted.sort()
	var out: Dictionary = {}
	for k in range(sorted.size()):
		out[sorted[k]] = minf(float(k) * STAGGER, STAGGER_MAX)
	return out


static func _largest(delays: Dictionary) -> float:
	var most: float = 0.0
	for x in delays:
		most = maxf(most, float(delays[x]))
	return most


## 0 at 0, 1 at 1, never going back, slow at the start and fast at the end: a piece speeds up as it falls (IR-130).
static func fall_ease(t: float) -> float:
	var c: float = clampf(t, 0.0, 1.0)
	return c * c


## The new pieces of a refill. They drop in from above the board; with a fall right before them they fall together with it.
static func _spawn_step(pieces: Array, cells: Array[Vector2i], fall: Dictionary, fall_index: int) -> Dictionary:
	var rise: Dictionary = {}
	for c in cells:
		rise[c.x] = int(rise.get(c.x, 0)) + 1
	var step: Dictionary = {"type": "spawn", "pieces": pieces, "rise": rise, "ease": "in"}
	if fall_index >= 0:
		step["with"] = fall_index
		step["fall_time"] = fall.fall_time
		step["column_delays"] = fall.column_delays
		step["duration"] = fall.duration
	else:
		var most: int = 1
		var columns: Array[int] = []
		for x in rise:
			most = maxi(most, int(rise[x]))
			columns.append(int(x))
		var base: float = clampf(FALL_BASE + FALL_PER_CELL * float(most - 1), FALL_BASE, FALL_MAX)
		var delays: Dictionary = column_delays(columns)
		step["fall_time"] = base
		step["column_delays"] = delays
		step["duration"] = base + _largest(delays)
	return step


## The cells where pieces of a fall end up (a cell a piece leaves again does not count).
static func _landed_cells(moves: Array) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for m in moves:
		var to: Vector2i = m["to"]
		if not cells.has(to):
			cells.append(to)
	for m in moves:
		cells.erase(m["from"] as Vector2i)
	return cells


## IR-130: a tiny squash on the cells that just landed. It never blocks: the next clear can start at once.
static func _add_squash(steps: Array[Dictionary], cells: Array[Vector2i]) -> void:
	steps.append({"type": "squash", "cells": cells.duplicate(), "scale": SQUASH_SCALE, "duration": SQUASH_TIME,
		"blocks": false, "lead": 0.0})


## IR-132: the flight of a Crane as positions in cell units (centres at integers): a smooth bend (a quadratic curve) from
## `from` to `to`, at least 5 positions, bending at least 0.25 cell off the straight line. With no landing cell it is the
## take-off cell three times.
static func flight_curve(from: Vector2i, to: Vector2i) -> Array[Vector2]:
	var a: Vector2 = Vector2(from)
	var b: Vector2 = Vector2(to)
	if to == NO_CELL:
		return [a, a, a] as Array[Vector2]
	var d: Vector2 = b - a
	var length: float = d.length()
	var perp: Vector2 = Vector2(-d.y, d.x) / maxf(length, 0.001)
	if absf(perp.y) > 0.001:
		if perp.y > 0.0:
			perp = -perp   # bend upwards
	elif (from.x + from.y) % 2 != 0:
		perp = -perp       # straight up or down: bend left or right, alternating so that neighbours do not overlap
	var bend: float = clampf(maxf(0.8, length * 0.3), 0.8, 2.5)
	var control: Vector2 = (a + b) * 0.5 + perp * bend
	var count: int = clampi(int(ceil(length)) * 2 + 1, 5, 13)
	var out: Array[Vector2] = []
	for k in range(count):
		var t: float = float(k) / float(count - 1)
		out.append(a * (1.0 - t) * (1.0 - t) + control * 2.0 * (1.0 - t) * t + b * t * t)
	out[0] = a
	out[count - 1] = b
	return out


## IR-129: Jade Orb + Jade Orb. Every cell the clear lists pops after a delay that grows with its ring (the Chebyshev
## distance from the Orb); inside a ring the farther cells pop a little later, so the corner (8,8) is last.
static func wave_step(origin: Vector2i, cells: Array[Vector2i]) -> Dictionary:
	var delays: Array[float] = []
	var rings: Array[int] = []
	var last: float = 0.0
	for c in cells:
		var dx: int = c.x - origin.x
		var dy: int = c.y - origin.y
		var ring: int = maxi(absi(dx), absi(dy))
		var frac: float = 0.0
		if ring > 0:
			frac = clampf((Vector2(dx, dy).length() - float(ring)) / (float(ring) * 0.4143), 0.0, 1.0)
		var delay: float = float(ring) * WAVE_RING + frac * WAVE_RING * 0.8
		delays.append(delay)
		rings.append(ring)
		last = maxf(last, delay)
	return {"type": "wave", "origin": origin, "cells": cells.duplicate(), "delays": delays, "ring_of": rings,
		"pop": WAVE_POP, "duration": last + WAVE_POP}


## IR-133: a Rocket's beam runs from outside the first cell to outside the last one (cell centres at integers).
static func _beam(cell: Vector2i, is_row: bool, width: int, height: int) -> Dictionary:
	if is_row:
		return {"from": Vector2(-0.5, cell.y), "to": Vector2(float(width) - 0.5, cell.y)}
	return {"from": Vector2(cell.x, -0.5), "to": Vector2(cell.x, float(height) - 0.5)}


## IR-133: where a particle is `t` seconds after it was thrown (cell units, y grows down).
static func debris_position(p: Dictionary, t: float) -> Vector2:
	return (p["origin"] as Vector2) + (p["velocity"] as Vector2) * t + 0.5 * Vector2(0.0, float(p["gravity"])) * t * t


## A debris layer step: it plays together with step `with_step`, never blocks, and never counts towards the move's length.
static func _debris_step(particles: Array[Dictionary], with_step: int) -> Dictionary:
	var longest: float = 0.0
	var wait: float = 0.0
	for p in particles:
		longest = maxf(longest, float(p["delay"]) + float(p["life"]))
		wait = maxf(wait, float(p["delay"]))
	return {"type": "debris", "particles": particles, "duration": longest, "delay_max": wait, "blocks": false, "lead": 0.0,
		"with": with_step}


## A repeatable number between 0 and 1 for effects (no random generator: the same blast always throws the same sparks).
static func _spread(seed_value: float) -> float:
	return fposmod(sin(seed_value * 12.9898 + 78.233) * 43758.5453, 1.0)


## IR-133: sparks thrown out of a Firecracker blast, in every direction (some leave the board).
static func blast_particles(cell: Vector2i, size: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var count: int = 12 if size < 5 else 18
	var salt: float = float(cell.x * 7 + cell.y * 13)
	for k in range(count):
		var angle: float = TAU * (float(k) + 0.6 * _spread(float(k) + salt)) / float(count)
		var speed: float = 4.5 + 3.5 * _spread(float(k) * 3.1 + salt)
		out.append({"origin": Vector2(cell), "velocity": Vector2.from_angle(angle) * speed, "gravity": 14.0,
			"life": 0.45 + 0.3 * _spread(float(k) * 5.7 + salt), "delay": 0.0, "source": ""})
	return out


## IR-133: chunks of a broken obstacle, thrown up and out, tagged with the obstacle's id.
static func chunk_particles(cell: Vector2i, id: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var salt: float = float(cell.x * 5 + cell.y * 11)
	for k in range(8):
		var angle: float = -PI * (0.1 + 0.8 * (float(k) + _spread(float(k) + salt)) / 8.0)   # upwards
		var speed: float = 2.5 + 3.0 * _spread(float(k) * 2.3 + salt)
		out.append({"origin": Vector2(cell), "velocity": Vector2.from_angle(angle) * speed, "gravity": 16.0,
			"life": 0.5 + 0.2 * _spread(float(k) * 4.1 + salt), "delay": 0.0, "source": id})
	return out




## The step a special's dew plays with: its fire step, else its clear step, else -1 (plays in sequence).
static func _special_partner(fire_step: int, clear_step: int) -> int:
	return fire_step if fire_step >= 0 else clear_step


## A set-off special lifted by a clear: not the special that fired (its cell is the last fire event's),
## not a swapped combo pair. A set-off Orb is lifted too: it fires later (IR-41) and has an orb_fire step.
static func _is_lifted(source: String, kind: String, cell: Vector2i, fire_cell: Vector2i, swap_cells: Array[Vector2i]) -> bool:
	if cell == fire_cell:
		return false
	if source == "combo" and swap_cells.has(cell):
		return false
	return true


## A lifted special glows at its cell for a moment before it fires; it is then no longer waiting.
static func _hold_for_ghost(steps: Array[Dictionary], ghosts: Dictionary, cell: Vector2i) -> void:
	if ghosts.has(cell):
		steps.append({"type": "wait", "duration": LIFT_HOLD})
		ghosts.erase(cell)


static func _swap_looks(looks: Dictionary, a: Vector2i, b: Vector2i) -> void:
	var la: Variant = looks.get(a)
	var lb: Variant = looks.get(b)
	looks.erase(a)
	looks.erase(b)
	if lb != null:
		looks[a] = lb
	if la != null:
		looks[b] = la


## IR-109: spaces out the win finale in place. The finale's Rockets are the "special" steps marked "finale". An intro
## step (the leftover moves flying to the board, FinalePlan.INTRO long) is added where the finale starts; Rocket k then
## goes off at INTRO + k * gap after that, and everything that belongs to it (clear, fall, spawn...) starts with it, in
## order, so the next Rocket never starts before this one's steps have all started. Returns the FinalePlan, or {} when
## there is no finale (the steps are then left alone).
static func retime_finale(steps: Array[Dictionary]) -> Dictionary:
	var begins: Array[int] = []   # index of the first step of each Rocket's group (its FINALE_GAP wait, else the special)
	for i in range(steps.size()):
		if String(steps[i].type) == "special" and bool(steps[i].get("finale", false)):
			var begin: int = i
			if i > 0 and String(steps[i - 1].type) == "wait" and not bool(steps[i - 1].get("kept", false)):
				begin = i - 1
			begins.append(begin)
	if begins.is_empty():
		return {}
	var plan: Dictionary = FinalePlan.build(begins.size())
	var starts: Array[float] = start_times(steps)
	var base: float = starts[begins[0]]
	var last: int = steps.size() - 1
	if String(steps[last].type) != "sync":
		last = steps.size()
	var cells: Array[Vector2i] = []
	var kinds: Array[String] = []
	for k in range(begins.size()):
		var end: int = begins[k + 1] if k + 1 < begins.size() else last
		var fire_at: float = base + float((plan.fire_starts as Array)[k])
		var spread: float = float(plan.gap) * 0.9 / float(maxi(end - begins[k], 1))
		for j in range(begins[k], end):
			var s: Dictionary = steps[j]
			s.erase("with")
			s["at"] = fire_at + float(j - begins[k]) * spread
			if String(s.type) == "wait":
				s["duration"] = 0.0
			elif String(s.type) == "special" and bool(s.get("finale", false)):
				s["finale_index"] = k
				s["duration"] = minf(float(s.duration), 0.12)
				cells.append(s.cell)
				kinds.append(String(s.look.get("kind", "rocket_row")))
	steps.insert(begins[0], {"type": "finale_intro", "cells": cells, "kinds": kinds,
		"flights": plan.flight_starts, "duration": FinalePlan.INTRO, "at": base})
	return plan


## When each step starts. A step with "at" starts at that time; a step with "with" starts when that earlier step starts; any other step starts
## when everything before it in the list has ended (0 for the first).
static func start_times(steps: Array[Dictionary]) -> Array[float]:
	var starts: Array[float] = []
	var latest_end: float = 0.0
	for i in range(steps.size()):
		var start: float = latest_end
		if steps[i].has("at"):
			start = float(steps[i].at)   # IR-109: an exact start (the win finale)
		elif steps[i].has("with"):
			start = starts[int(steps[i].with)]
		starts.append(start)
		if steps[i].get("blocks", true):
			latest_end = maxf(latest_end, start + float(steps[i].get("duration", 0.0)))
		else:
			latest_end = maxf(latest_end, start + float(steps[i].get("lead", 0.0)))   # IR-121/122: a step that does not block
	return starts


## Step indexes in the order they start: sorted by start time, then by index.
static func play_order(steps: Array[Dictionary]) -> Array[int]:
	var starts: Array[float] = start_times(steps)
	var order: Array[int] = []
	for i in range(steps.size()):
		order.append(i)
	order.sort_custom(func(a: int, b: int) -> bool:
		if starts[a] != starts[b]:
			return starts[a] < starts[b]
		return a < b)
	return order


## Total seconds of a step list: the latest end time (the plain sum when no step has "with").
static func total_duration(steps: Array[Dictionary]) -> float:
	var starts: Array[float] = start_times(steps)
	var latest: float = 0.0
	for i in range(steps.size()):
		latest = maxf(latest, starts[i] + float(steps[i].get("duration", 0.0)))
	return latest


## For each "refill" and "shuffle" event (by index): [{"cell": Vector2i, "look": Dictionary}, ...].
## Follows every piece through the events. A new piece still on the board at the end gets the look of
## its final cell on `after`; one matched away gets the match's colour; otherwise UNKNOWN_LOOK.
## A refill event that lists its colours (data.colors, parallel to cells) gives each new piece that colour.
static func new_piece_looks(events: Array[BoardEvent], before: Dictionary, after: BoardModel) -> Dictionary:
	var grid: Dictionary = {}     # cell -> piece number
	var looks: Dictionary = {}    # piece number -> look, once known
	var next_id: int = 0
	for cell in before:
		next_id += 1
		grid[cell] = next_id
		looks[next_id] = before[cell]
	var placed: Dictionary = {}   # event index -> [[cell, piece number], ...]
	for i in range(events.size()):
		var e: BoardEvent = events[i]
		match e.type:
			"swap":
				_swap_cells(grid, e.cells[0], e.cells[1])
			"match", "orb_fire":
				for c in e.cells:
					if grid.has(c) and not looks.has(grid[c]):
						looks[grid[c]] = {"kind": "plain", "color": e.color, "item": ""}
			"clear":
				for c in e.cells:
					grid.erase(c)
			"collected":
				grid.erase(e.cell)
			"special_created":
				next_id += 1
				grid[e.cell] = next_id
				looks[next_id] = {"kind": e.kind, "color": e.color, "item": ""}
			"fall":
				apply_fall(grid, e.data.get("moves", []) as Array)
			"drop_enter":
				if grid.has(e.cell):
					looks[grid[e.cell]] = {"kind": "drop", "color": "", "item": String(e.data.get("item", ""))}
			"refill", "shuffle":
				var colors: Array = e.data.get("colors", []) as Array if e.type == "refill" else []
				var has_colors: bool = colors.size() == e.cells.size()
				var list: Array = []
				for k in range(e.cells.size()):
					var c: Vector2i = e.cells[k]
					next_id += 1
					grid[c] = next_id
					if has_colors:
						looks[next_id] = {"kind": "plain", "color": String(colors[k]), "item": ""}
					list.append([c, next_id])
				placed[i] = list
	for cell in grid:
		if not looks.has(grid[cell]):
			looks[grid[cell]] = BoardSnapshot.look_at(after, cell)
	var out: Dictionary = {}
	for i in placed:
		var pieces: Array = []
		for pair in placed[i]:
			pieces.append({"cell": pair[0], "look": looks.get(pair[1], UNKNOWN_LOOK)})
		out[i] = pieces
	return out


## Applies a fall's {"from", "to"} moves one after another, in the order listed (the order the board
## moved them; a piece may fall and then slide in the same event). Something still sitting in a "to"
## cell is replaced (e.g. a special lifted off the board by a match).
static func apply_fall(grid: Dictionary, moves: Array) -> void:
	for m in moves:
		var from: Vector2i = m["from"]
		if grid.has(from):
			grid[m["to"]] = grid[from]
			grid.erase(from)


static func _swap_cells(grid: Dictionary, a: Vector2i, b: Vector2i) -> void:
	var va: Variant = grid.get(a)
	var vb: Variant = grid.get(b)
	grid.erase(a)
	grid.erase(b)
	if vb != null:
		grid[a] = vb
	if va != null:
		grid[b] = va


## When the steps that block (everything but the ones marked "blocks": false) have all ended.
static func _blocking_end(steps: Array[Dictionary]) -> float:
	var starts: Array[float] = start_times(steps)
	var latest: float = 0.0
	for i in range(steps.size()):
		var d: float = float(steps[i].get("duration", 0.0)) if steps[i].get("blocks", true) else float(steps[i].get("lead", 0.0))
		latest = maxf(latest, starts[i] + d)
	return latest
