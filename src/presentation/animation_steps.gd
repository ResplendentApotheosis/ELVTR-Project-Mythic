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
const FALL: float = 0.15          # provisional
const SPAWN: float = 0.15         # provisional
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
	for i in range(events.size()):
		var e: BoardEvent = events[i]
		match e.type:
			"swap":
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
				steps.append({"type": "clear", "cells": e.cells.duplicate(), "lifted": lifted, "duration": CLEAR})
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
				apply_fall(looks, e.data.get("moves", []) as Array)
				last_clear_step = -1
				last_fire_step = -1
				steps.append({"type": "fall", "moves": (e.data.get("moves", []) as Array).duplicate(true), "duration": FALL})
			"refill":
				for c in e.cells:
					looks[c] = {"kind": "plain"}
				last_clear_step = -1
				last_fire_step = -1
				steps.append({"type": "spawn", "pieces": new_pieces.get(i, []), "duration": SPAWN})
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
			"hit":
				steps.append({"type": "hit", "cell": e.cell, "layer": String(e.data.get("layer", "")),
					"id": String(e.data.get("id", "")), "hp": int(e.data.get("hp", 0)), "duration": HIT})
			"obstacle_cleared":
				var cleared_id: String = String(e.data.get("id", ""))
				steps.append({"type": "obstacle_cleared", "cell": e.cell, "id": cleared_id, "duration": OBSTACLE_GONE})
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
					elif e.type == "crane_takeoff":
						fire["target"] = crane_target   # NO_CELL when the Crane has nowhere to fly
						fire["color"] = crane_color
						fire["duration"] = CRANE_FLIGHT
						fire["from"] = e.cell   # IR-108: the view draws the flight from `from` to `to` along `path`
						fire["to"] = crane_target
						fire["carried"] = _carried_name(String(e.data.get("carried", "")))
						fire["path"] = flight_path(e.cell, crane_target)
					elif e.type == "crane_landing":
						fire["target"] = crane_target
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
	if orb_first >= 0:
		_pace_orb_combo(steps, orb_first, orb_kind)
	steps.append({"type": "sync", "duration": 0.0})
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


## IR-108: inside a Jade Orb combo the specials go off quickly. Rocket and Firecracker: everything after a fire step
## (its clear, fall, spawn, hits) plays together with it and lasts at most ORB_PACE, so the next fire starts at most
## ORB_PACE later. Crane: the next target marker and the clean-up after a landing play together with that landing,
## so the next flight takes off at most ORB_PACE after the last one ended (never before it).
static func _pace_orb_combo(steps: Array[Dictionary], first: int, kind: String) -> void:
	if kind == "crane":
		var landing: int = -1
		for i in range(first + 1, steps.size()):
			var s: Dictionary = steps[i]
			if s.type == "fire" and s.name == "crane_landing":
				landing = i
			elif landing >= 0 and s.type != "goal_done" and s.type != "outcome":
				if s.type == "fire" and s.name == "crane_target":
					s["with"] = landing   # the marker keeps its full time: the next flight takes off when it ends
					landing = -1          # it is the last thing that plays with this landing
				else:
					_play_with(steps, i, landing)
		return
	var fire_name: String = "rocket_fire" if kind == "rocket" else "blast"
	var fire: int = -1
	for i in range(first + 1, steps.size()):
		var s: Dictionary = steps[i]
		if s.type == "fire" and s.name == fire_name:
			fire = i
			s["duration"] = minf(float(s.duration), ORB_PACE)
		elif fire >= 0 and s.type != "goal_done" and s.type != "outcome":
			_play_with(steps, i, fire)


static func _play_with(steps: Array[Dictionary], index: int, partner: int) -> void:
	steps[index]["with"] = partner
	steps[index]["duration"] = minf(float(steps[index].duration), ORB_PACE)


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
