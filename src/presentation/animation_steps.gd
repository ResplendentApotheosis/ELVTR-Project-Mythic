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
const SWAP: float = 0.12          # IR-145 (round 4): the swap slides 0.12 s with a small overshoot
const INVALID_SWAP: float = 0.2
const CLEAR: float = 0.12
const SPECIAL: float = 0.25
const BLAST: float = 0.2
const FINALE_GAP: float = 0.15
const FALL_BASE: float = 0.25     # IR-130: a fall of 1 cell lasts this long (0.25 to 0.35 s for 1 to 3 cells)
const FALL_PER_CELL: float = 0.025   # each extra cell of distance adds this
const FALL_MAX: float = 0.5
const STAGGER: float = 0.02       # IR-147: each falling column starts this much later than the one before ...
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
const CRANE_FLIGHT: float = 0.5    # IR-151: the Crane flies its arc in 0.5 s when there is time (IR-171 never squeezes it under 0.40 s)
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
const COMBO_FLIGHT: float = 0.45  # IR-132: a Crane flight inside a combo (IR-171 shortens it to 0.40 s when its landing has a dependent step)
const COMBO_TARGET: float = 0.2   # IR-132: the dotted preview of a combo flight
const TRAIL: float = 0.25         # IR-132: seconds of trail behind a flying Crane
const WAVE_RING: float = 0.2      # IR-129: seconds between one ring of the Orb + Orb wave and the next
const WAVE_POP: float = 0.1       # IR-129: one cell's pop
const ORB_FIRE_GAP: float = 0.08  # IR-140: converted specials take off / blast this far apart (smaller when the 3.0 s cap needs it)
const PROJECTILE: float = 0.25    # IR-139: a Jade Orb's glowing ball flies this long
const PROJECTILE_GAP: float = 0.03   # IR-139: the balls of a plain Orb launch this far apart ...
const PROJECTILE_SPREAD: float = 0.20   # ... over at most this long
const CONVERT_SPREAD: float = 0.05   # IR-139: the balls of an Orb + special all launch within this long
const POP_IN: float = 0.3         # IR-140: a converted special pops in
const SWELL: float = 0.10         # IR-140: a converted Firecracker swells before its blast
const SWELL_SCALE: float = 1.25
const SPIN: float = 0.4           # IR-141: Rocket + Firecracker spin
const BEAM_TIME: float = 0.35     # IR-141: each of its lines reaches the edge in this long
const KNOCK: float = 0.10         # IR-144: one step of the Crane knock wave
const KNOCK_MAX: float = 0.8
const HOP: float = 0.12           # IR-142: a hit special's hop
const THUD: float = 0.18          # IR-152: the Crane landing thud
const CARRY_SCALE: float = 0.45   # IR-163: a Crane carries its Rocket or Firecracker at this share of the Crane size
const CARRY_GROW: float = 0.10    # IR-163: ... and the item grows to full size in this long when its fire step starts
const FINALE_VANISH: float = 0.1    # IR-168: the plain piece under a finale Rocket goes this long before the Rocket lands
const FINALE_REST: float = 0.045    # IR-168: a piece that has just landed under a finale Rocket stands this long before it goes (so the cell is never empty for longer than the 0.1 s gap)
const FINALE_FLIGHT_DROP: float = 3.0   # IR-168: the nominal flight comes from this many cells away (the view flies from the moves counter)
const FINALE_LEAD: float = 0.55   # IR-162: the first Rocket stands this long on its cell before it fires (the others a little less)
const FINALE_LEAD_NEXT: float = 0.15
const FINALE_FALL: float = 0.6    # IR-109: falls and refills inside the finale run at this share of their normal time (fast fires)
const FINALE_SHAKE: float = 0.30  # IR-166: the only two shakes: the win finale and Jade Orb + Jade Orb
const ORB_ORB_SHAKE: float = 0.25
const SHAKE_PX: float = 3.0
const IDLE_PULSE: Dictionary = {"max_scale": 1.03, "period": 1.6}   # IR-166: a waiting converted special breathes this gently
const SKIP_AFTER: float = 1.5     # IR-154: the Skip button shows for any plan longer than this
## IR-171: the least a step may be squeezed to (seconds), in ONE place. A "fire" step uses its name as the key, any other step its type.
const STEP_FLOORS: Dictionary = {"default": 0.12, "crane_react": 0.35, "crane_takeoff": 0.40, "snap": 0.0}
## IR-147: what happens when a fallen piece lands (the view reads these; JuiceCurves.land_offset is the same curve).
const LAND: Dictionary = {"squash": [1.12, 0.88], "squash_time": 0.06, "return_time": 0.10, "return_ease": "back", "overshoot": 0.04, "settle_time": 0.12}
const NO_CELL: Vector2i = Vector2i(-1, -1)

## A new piece whose colour can't be known from the events (it was refilled, then destroyed by a special
## before the move ended). The view draws it as a grey "?".
const UNKNOWN_LOOK: Dictionary = {"kind": "plain", "color": "?", "item": ""}

const FIRE_EVENTS: Array[String] = ["rocket_fire", "orb_fire", "combo", "crane_target", "crane_takeoff", "crane_landing"]


## The steps for one list of events. `before` = BoardSnapshot.piece_grid(board) taken BEFORE the move;
## `after` = the board after the move (used to colour new pieces that are still there at the end).
## Step types: swap, invalid_swap, clear, special, fall, spawn, fire, hit, obstacle_cleared, collect,
## shuffle, wait, goal_done, outcome, and a final sync (the view then matches the real board exactly).
## The "bounce layer" (IR-142, 148, 151, 152) adds steps that play beside the others and never add time:
## special_hop, crane_react, crane_thud (all with an absolute "at").
## `allies_freed_before` = pangolins already freed in this attempt (IR-122: they say "Thank you!" and "Yay!" in turn).
static func build(events: Array[BoardEvent], before: Dictionary, after: BoardModel, allies_freed_before: int = 0, pangolin_bubble: bool = true) -> Array[Dictionary]:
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
	var takeoff_open: int = -1                # IR-164: the take-off whose own-cell and pick-up clears still play with it
	var converted: Dictionary = {}           # IR-140: cells a Jade Orb turned into specials; they wait for their turn
	var pop_plan: Dictionary = {}            # IR-139/141: when the pieces of the NEXT clear pop (see _attach_delays)
	var hops: Array[Dictionary] = []         # IR-142: set-off specials hit by a beam or blast: {cell, kind, fire}
	var pending_hops: Dictionary = {}        # IR-142: hit specials; a hop is only kept when the special really fires later (not under moss)
	var pending_cranes: Dictionary = {}      # IR-151: hit Cranes waiting for their take-off: cell -> {cell, fire}
	var reacts: Array[Dictionary] = []       # IR-151: {cell, fire, takeoff}
	var landings: Array[int] = []            # IR-152: indexes of the crane_landing steps
	var knock_first: int = -1                # IR-144: first step of the Crane knock wave being built (-1 = none)
	var wave_index: int = -1                 # IR-139: the Orb + Orb wave step (until the next fall)
	var takeoffs: int = 0                    # Crane take-offs in this plan (two or more fly together)
	var wave_extra: Array[Vector2i] = []     # drop items the Orb + Orb combo collects (they get a ball too)
	var landing_chain: int = -1              # IR-137: the crane_landing step whose hit / obstacle_cleared steps play inside it
	var combo_swap: bool = false             # IR-170: the move starts with two specials swapped (a combo)
	var chain_offset: float = 0.0
	for i in range(events.size()):
		var e: BoardEvent = events[i]
		if not squash_cells.is_empty() and e.type != "refill":
			_add_squash(steps, squash_cells)
			squash_cells = []
		if takeoff_open >= 0 and e.type != "clear":
			takeoff_open = -1
		if landing_chain >= 0 and e.type != "hit" and e.type != "obstacle_cleared" and e.type != "crane_landing":
			landing_chain = -1
		if pending_hops.has(e.cell) and (e.type == "blast" or e.type == "rocket_fire" or e.type == "orb_fire"):
			hops.append(pending_hops[e.cell])
			pending_hops.erase(e.cell)
		if knock_first >= 0 and e.type != "bump":
			_finish_knocks(steps, knock_first)
			knock_first = -1
		match e.type:
			"swap":
				combo_swap = BoardModel.SPECIAL_KINDS.has(String((looks.get(e.cells[0], {}) as Dictionary).get("kind", ""))) and BoardModel.SPECIAL_KINDS.has(String((looks.get(e.cells[1], {}) as Dictionary).get("kind", "")))
				if String((looks.get(e.cells[0], {}) as Dictionary).get("kind", "")) == "crane" and String((looks.get(e.cells[1], {}) as Dictionary).get("kind", "")) == "crane":
					crane_pair = true
				last_swap = e.cells.duplicate()
				_swap_looks(looks, e.cells[0], e.cells[1])
				steps.append({"type": "swap", "from": e.cells[0], "to": e.cells[1], "duration": SWAP, "ease": "back", "overshoot": 0.10})
			"invalid_swap":
				steps.append({"type": "invalid_swap", "from": e.cells[0], "to": e.cells[1], "duration": INVALID_SWAP, "ease": "back", "overshoot": 0.10})
			"match":
				for c in e.cells:
					if looks.has(c) and BoardModel.SPECIAL_KINDS.has(String(looks[c].get("kind", ""))):
						lift_next.append(c)   # a special in a match is lifted, not cleared (IR-50); it fires later
					looks.erase(c)
			"clear":
				var lifted: Array[Vector2i] = lift_next.duplicate()
				lift_next.clear()
				var hitter: int = _hitting_fire(steps, last_fire_step) if orb_first < 0 else -1
				var mossy: Dictionary = _overlay_hits(events, i)   # a piece under moss is not set off by this hit (IR-52)
				for c in e.cells:
					var kind: String = String(looks[c].get("kind", "")) if looks.has(c) else ""
					if BoardModel.SPECIAL_KINDS.has(kind) and _is_lifted(e.source, kind, c, last_fire_cell, last_swap):
						lifted.append(c)
						if hitter >= 0 and not mossy.has(c):
							if kind == "crane":
								pending_cranes[c] = {"cell": c, "fire": hitter}
							else:
								pending_hops[c] = {"cell": c, "kind": kind, "fire": hitter}
					if converted.has(c) and not lifted.has(c):
						lifted.append(c)   # IR-140: a converted special stays on its cell until it fires
					converted.erase(c)
					looks.erase(c)
				for c in lifted:
					ghosts[c] = true
				last_fire_cell = NO_CELL
				last_clear_step = steps.size()
				if wave_origin != NO_CELL:
					steps.append(wave_step(wave_origin, e.cells))   # IR-129: the Orb + Orb clear is a wave
					for extra in wave_extra:
						_add_wave_ball(steps[steps.size() - 1], extra)
					wave_extra.clear()
					wave_index = steps.size() - 1
					steps.append({"type": "shake", "source": "orb_orb", "duration": ORB_ORB_SHAKE, "px": SHAKE_PX, "with": wave_index, "blocks": false, "lead": 0.0})   # IR-166: one of the two shakes
					wave_origin = NO_CELL
				else:
					var clear_step: Dictionary = {"type": "clear", "cells": e.cells.duplicate(), "lifted": lifted, "duration": CLEAR}
					# IR-132: the clear of a Crane's own cell right after its take-off plays at the take-off (the piece is already gone)
					var own_cell: bool = takeoff_open >= 0 and e.cells.size() == 1 and e.cells[0] == (steps[takeoff_open].get("from", NO_CELL) as Vector2i)
					# IR-164: the special a Crane picks up leaves its cell in the take-off frame too (it used to stay until the flight ended)
					var pick_up: bool = takeoff_open >= 0 and e.cells.size() == 1 and not own_cell and String(steps[takeoff_open].get("carried", "none")) != "none" and not steps[takeoff_open].has("pick_up")
					if own_cell or pick_up:
						clear_step["with"] = takeoff_open
						clear_step["skip_pop"] = true
						if pick_up:
							steps[takeoff_open]["pick_up"] = e.cells[0]
					else:
						clear_step["scale_keys"] = JuiceCurves.POP_KEYS.duplicate(true)   # IR-146: dip, grow to 120%, shrink to nothing
						if not pop_plan.is_empty():
							_attach_delays(clear_step, pop_plan, after)   # IR-139 / IR-141: each piece pops when its ball / beam arrives
							pop_plan = {}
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
				wave_index = -1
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
				var hit_step: Dictionary = {"type": "hit", "cell": e.cell, "layer": String(e.data.get("layer", "")),
					"id": String(e.data.get("id", "")), "hp": int(e.data.get("hp", 0)), "duration": HIT}
				_play_inside_landing(hit_step, landing_chain, chain_offset)
				if landing_chain >= 0:
					chain_offset += HIT * 0.5   # the break follows the flash closely, so both end inside the 0.15 s landing
				steps.append(hit_step)
			"obstacle_cleared":
				var cleared_id: String = String(e.data.get("id", ""))
				var gone_step: Dictionary = {"type": "obstacle_cleared", "cell": e.cell, "id": cleared_id, "duration": OBSTACLE_GONE}
				_play_inside_landing(gone_step, landing_chain, chain_offset)
				steps.append(gone_step)
				if cleared_id != "OB07":   # IR-133: chunks of the broken obstacle (a freed pangolin throws none)
					steps.append(_debris_step(chunk_particles(e.cell, cleared_id), steps.size() - 1))
				if cleared_id == "OB07":
					steps.append(_ally_step(e.cell, steps.size() - 1, pangolin_bubble and allies_freed_before + allies == 0, after.width))
					allies += 1
			"shrine_lit":
				steps.append(_light_up_step("OB05", e))
			"lantern_lit":
				steps.append(_light_up_step("OB08", e))
			"bump":
				# IR-144 (one knock): the dragged special lunges toward the first special it bumps (step 0), then every bumped special hops away (step 1).
				# The event lists [L, the bumped cell]; there is never a step 2 (no carry).
				if knock_first < 0:
					knock_first = steps.size()
					steps.append(_knock_step(e.cells[0], e.cells[1], 0))
				steps.append(_knock_step(e.cells[1], e.cells[0], 1))
			"collected":
				looks.erase(e.cell)
				if wave_origin != NO_CELL:   # IR-139: the Orb + Orb wave sends a ball to a drop item it collects as well (it comes first)
					wave_extra.append(e.cell)
				elif wave_index >= 0:
					_add_wave_ball(steps[wave_index], e.cell)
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
							_hold_for_ghost(steps, ghosts, e.cell, "IR-151" if e.type == "crane_takeoff" else "IR-41")
					var cells: Array[Vector2i] = e.cells.duplicate()
					if cells.is_empty() and e.cell != Vector2i(-1, -1):
						cells.append(e.cell)
					var fire: Dictionary = {"type": "fire", "name": e.type, "cell": e.cell, "cells": cells, "duration": FIRE}
					if combo_swap and (e.type == "combo" or e.type == "orb_fire"):
						fire["duration"] = 0.0   # IR-170: no flash before a combo: its first motion starts at once
						fire["no_flash"] = true
					if e.type == "crane_target":
						fire["duration"] = CRANE_TARGET
					elif e.type == "rocket_fire":
						fire["direction"] = "row" if e.kind == "rocket_row" else "column"   # IR-108: which way the mark travels
						fire["duration"] = ROCKET_FIRE
						fire["travel"] = ROCKET_FIRE   # IR-140: how long the two marks take to reach the line's ends
						var anchor: Vector2i = e.cell
						if String(e.data.get("launch", "")) == "edge":   # IR-16 / IR-162: no plain piece was left, the Rocket pops in outside the board
							var line: int = int(e.data.get("line", 0))
							anchor = Vector2i(0, line) if e.kind == "rocket_row" else Vector2i(line, 0)
							fire["launch"] = "edge"
							fire["line"] = line
							steps.append({"type": "wait", "duration": FINALE_GAP})
							steps.append(_edge_special(e.kind, line))
						fire["beam"] = _beam(anchor, e.kind == "rocket_row", after.width, after.height)   # IR-133: edge to edge
					elif e.type == "crane_takeoff":
						fire["target"] = crane_target   # NO_CELL when the Crane has nowhere to fly
						fire["color"] = crane_color
						fire["duration"] = CRANE_FLIGHT
						fire["from"] = e.cell   # IR-108: the view draws the flight from `from` to `to` along `path`
						fire["to"] = crane_target
						fire["carried"] = _carried_name(String(e.data.get("carried", "")))
						fire["carried_kind"] = String(e.data.get("carried", ""))   # IR-163: "rocket_row", "rocket_col" or "firecracker"
						if fire["carried"] != "none":
							fire["carry_view"] = {"scale": CARRY_SCALE, "anchor": "under", "follows_crane": true}   # IR-163: one small picture under the Crane
						fire["path"] = flight_path(e.cell, crane_target)
						fire["curve"] = flight_curve(e.cell, crane_target)   # IR-132: a smooth arc, with a trail
						fire["trail"] = TRAIL
						fire["flap_hz"] = FLAP_HZ   # IR-136: wings flap at least 6 times a second
						fire["wing_textures"] = ["crane_closed", "crane_open"]   # IR-143: two pictures, alternating
						fire["fly_textures"] = ["crane_fly_a", "crane_fly_b", "crane_fly_c", "crane_fly_b"]   # round 5: the real pictures
						if pending_cranes.has(e.cell):   # IR-151: this Crane was hit by a beam or blast: it reacts first
							reacts.append({"cell": e.cell, "fire": int((pending_cranes[e.cell] as Dictionary).fire), "takeoff": steps.size()})
							pending_cranes.erase(e.cell)
						last_takeoff = steps.size()
						takeoff_open = steps.size()
						takeoffs += 1
					elif e.type == "crane_landing":
						fire["target"] = crane_target
						landings.append(steps.size())
						landing_chain = steps.size()
						chain_offset = 0.0
					elif e.type == "combo" and String(e.data.get("name", "")) == "orb_orb":
						wave_origin = e.cell   # IR-129: only the Orb's cell flashes; the wave does the rest
						fire["cells"] = [e.cell] as Array[Vector2i]
						fire["duration"] = 0.0 if combo_swap else ORB_PACE
					last_fire_step = steps.size()
					steps.append(fire)
					if e.type == "orb_fire" and String(e.data.get("converts_to", "")) == "crane":
						orb_first = steps.size() - 1
						orb_kind = "crane"
						pop_plan = _add_convert(steps, e.cells, ["crane"], orb_first, e.cell, converted)
					elif e.type == "orb_fire":
						pop_plan = _add_projectiles(fire, e.cell, e.cells, steps.size() - 1)   # IR-139: a ball to each target
					elif e.type == "combo":
						last_combo = String(e.data.get("name", ""))
						if last_combo == "orb_rocket" or last_combo == "orb_firecracker":
							orb_first = steps.size() - 1
							orb_kind = "rocket" if last_combo == "orb_rocket" else "firecracker"
							var kinds: Array = (e.data.get("directions", []) as Array) if orb_kind == "rocket" else ["firecracker"]
							pop_plan = _add_convert(steps, e.cells, kinds, orb_first, e.cell, converted)
						elif last_combo == "rocket_firecracker":
							steps.append(_spin_step(e.cell, after.width, after.height))   # IR-141: spin, then six lines
							pop_plan = {"kind": "spin", "origin": e.cell, "fire": -1}
				# Anything else ("match", whose "clear" follows; "booster"; new types) has no step.
	if knock_first >= 0:
		_finish_knocks(steps, knock_first)
	if not squash_cells.is_empty():
		_add_squash(steps, squash_cells)
	if orb_first >= 0 and orb_kind == "rocket":
		_schedule_combo(steps, orb_first, "rocket_fire")
	elif orb_first >= 0 and orb_kind == "firecracker":
		_schedule_combo(steps, orb_first, "blast")
	elif (orb_first >= 0 and orb_kind == "crane") or crane_pair or takeoffs >= 2:   # IR-151: Cranes set off together fly together
		_schedule_combo(steps, maxi(orb_first, 0), "crane")
	_add_bounce_layer(steps, hops, reacts, landings, after)
	_mark_landings(steps)
	_add_carry_grow(steps)
	_finish_waiting(steps)
	steps.append({"type": "sync", "duration": 0.0, "grid": BoardSnapshot.piece_grid(after), "before": before})   # IR-164: PictureTimeline replays the plan from `before`
	_hold_sync(steps)
	if combo_swap:
		_mark_first_motion(steps)
	_finish_timing(steps)
	return steps


## IR-170: a swapped combo's first motion (the spin, a ball, a beam, a blast, a take-off, the wave...) is the first step after the swap that is not
## the old flash. Exactly one step of the plan carries "first_motion": true.
static func _mark_first_motion(steps: Array[Dictionary]) -> void:
	var swap: int = -1
	for i in range(steps.size()):
		if String(steps[i].type) == "swap":
			swap = i
			break
	if swap < 0:
		return
	for i in range(swap + 1, steps.size()):
		var s: Dictionary = steps[i]
		var flash: bool = String(s.type) == "fire" and bool(s.get("no_flash", false))
		if flash or ["wait", "debris", "shake", "pop_in", "sync"].has(String(s.type)):
			continue
		s["first_motion"] = true
		return


## IR-171: names the chain links, keeps each at 0.4 s and squeezes the plan to 3.0 s. The win finale keeps its own caps (IR-109), so a plan with
## finale Rockets keeps the finale part as it is and caps only the winning move's own part.
static func _finish_timing(steps: Array[Dictionary]) -> void:
	var cut: int = steps.size()   # the winning move's own steps come first; the finale (IR-109) after them keeps its own caps
	for i in range(steps.size()):
		if (String(steps[i].type) == "special" and bool(steps[i].get("finale", false))) or steps[i].has("finale_index") or String(steps[i].type) == "finale_intro":
			cut = i - 1 if i > 0 and String(steps[i - 1].type) == "wait" and not bool(steps[i - 1].get("kept", false)) else i
			break
	var move: Array[Dictionary] = steps.slice(0, cut)
	PlanTiming.name_links(move)
	PlanTiming.cap_links(move, STEP_FLOORS)
	PlanTiming.drop_slow_links(move)
	var done: Array[Dictionary] = compress_plan(move)
	PlanTiming.drop_slow_links(done)   # squeezing against the floors can lengthen a link a little: such a step no longer follows directly
	for i in range(done.size()):
		steps[i] = done[i]


## IR-171: a plan over `cap` seconds has every length and start offset multiplied by cap / T, except steps at their floor; what cannot finish
## by `cap` becomes an instant snap at `cap`, in plan order. Nothing is dropped or merged. Returns a new list.
static func compress_plan(steps: Array[Dictionary], cap: float = 3.0, floors: Dictionary = STEP_FLOORS) -> Array[Dictionary]:
	return PlanTiming.compress(steps, cap, floors)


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
## obstacle's clear step (`with`) and never blocks. IR-174: only the first creature of the attempt (show_bubble) has a line, "Thank you!".
static func _ally_step(cell: Vector2i, clear_step: int, show_bubble: bool, board_width: int) -> Dictionary:
	var lines: Array[String] = TutorialPrompts.ally_lines()
	var line: String = (lines[0] if not lines.is_empty() else "Thank you!") if show_bubble else ""
	var left: bool = 2 * cell.x <= board_width - 1   # the middle column of an odd width counts as left
	return {"type": "ally_free", "cell": cell, "line": line, "show_bubble": show_bubble, "bubble": ALLY_BUBBLE if show_bubble else 0.0, "roll_to": "left" if left else "right",
		"roll_seconds": ALLY_ROLL, "duration": maxf(ALLY_BUBBLE if show_bubble else 0.0, ALLY_ROLL), "blocks": false, "lead": 0.0, "with": clear_step}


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
		copy.erase("wing_textures")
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


## IR-108 / IR-139 / IR-140: ONE step for a Jade Orb conversion, played together with the combo's flash (`with_step`). `kinds` is
## one kind per cell, or a single kind for all of them. A glowing ball flies from the Orb (`origin`) to each piece (all launched
## within 0.05 s); each piece turns into its special when its own ball lands ("delays", parallel to "cells") and then pops in.
## Returns the pop plan for the clear that follows (see _attach_delays). The converted cells go into `converted`.
static func _add_convert(steps: Array[Dictionary], cells: Array[Vector2i], kinds: Array, with_step: int, origin: Vector2i, converted: Dictionary) -> Dictionary:
	var each: Array[String] = []
	for k in range(cells.size()):
		each.append(String(kinds[k]) if kinds.size() == cells.size() else String(kinds[0]))
		converted[cells[k]] = each[k]
	var projectiles: Array[Dictionary] = []
	var delays: Array[float] = []
	var landing: Dictionary = {}
	var gap: float = CONVERT_SPREAD / float(maxi(cells.size() - 1, 1))
	var last_launch: float = 0.0
	var last_landing: float = 0.0
	for k in range(cells.size()):
		var launch: float = float(k) * gap
		projectiles.append(_projectile(origin, cells[k], launch))
		delays.append(launch + PROJECTILE)
		landing[cells[k]] = launch + PROJECTILE
		last_launch = launch
		last_landing = launch + PROJECTILE
	steps.append({"type": "convert", "cells": cells.duplicate(), "kinds": each, "duration": last_landing, "with": with_step,
		"projectiles": projectiles, "delays": delays, "pop_in": POP_IN, "blocks": false, "lead": 0.0})
	# IR-140: each special then pops in (0.3 s after its ball lands); this step only spans that time, the view draws it with the convert step
	steps.append({"type": "pop_in", "cells": cells.duplicate(), "delays": delays.duplicate(), "duration": last_landing + POP_IN,
		"with": steps.size() - 1, "blocks": false, "lead": 0.0})
	return {"kind": "balls", "fire": with_step, "delays": landing, "tail": last_launch}


## IR-139: the balls of a plain Jade Orb (Orb + piece, a set-off Orb, Hoof Tap): one per target, on the fire step itself.
## Launches are PROJECTILE_GAP apart (closer when there are many), all within PROJECTILE_SPREAD. Returns the pop plan.
static func _add_projectiles(fire: Dictionary, origin: Vector2i, cells: Array[Vector2i], fire_index: int) -> Dictionary:
	var order: Array[Vector2i] = cells.duplicate()
	order.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		var da: float = Vector2(a - origin).length()
		var db: float = Vector2(b - origin).length()
		return da < db if da != db else (a.y * 100 + a.x) < (b.y * 100 + b.x))
	var gap: float = minf(PROJECTILE_GAP, PROJECTILE_SPREAD / float(maxi(order.size() - 1, 1)))
	var projectiles: Array[Dictionary] = []
	var landing: Dictionary = {}
	var last_launch: float = 0.0
	for k in range(order.size()):
		var launch: float = float(k) * gap
		projectiles.append(_projectile(origin, order[k], launch))
		landing[order[k]] = launch + PROJECTILE
		last_launch = launch
	fire["projectiles"] = projectiles
	if order.is_empty():
		return {}
	return {"kind": "balls", "fire": fire_index, "delays": landing, "tail": last_launch}


## IR-139: one glowing ball: `start` seconds after its step starts, 0.25 s, ease-in, on a slight arc (5 positions, in cells).
static func _projectile(from: Vector2i, to: Vector2i, start: float) -> Dictionary:
	var a: Vector2 = Vector2(from)
	var b: Vector2 = Vector2(to)
	var d: Vector2 = b - a
	var perp: Vector2 = Vector2(-d.y, d.x).normalized() if d.length() > 0.001 else Vector2(0.0, -1.0)
	if perp.y > 0.0:
		perp = -perp   # bend upwards
	var control: Vector2 = (a + b) * 0.5 + perp * clampf(d.length() * 0.2, 0.2, 0.8)
	var path: Array[Vector2] = []
	for k in range(5):
		var t: float = float(k) / 4.0
		path.append(a * (1.0 - t) * (1.0 - t) + control * 2.0 * (1.0 - t) * t + b * t * t)
	path[0] = a
	path[4] = b
	return {"from": from, "to": to, "start": start, "duration": PROJECTILE, "ease": "in", "path": path}


## Gives a clear step its "delays" (parallel to "cells": seconds after the step starts when that piece pops). A "balls" plan:
## a piece pops when its ball lands; the Orb itself and anything without a ball pops when the last ball has left. A "spin" plan
## (IR-141): a piece pops when the front of its line reaches it. The step then starts with the fire step that launched the
## balls ("with"), never blocks on its own length, and the next step waits for the last pop ("lead").
static func _attach_delays(step: Dictionary, plan: Dictionary, after: BoardModel) -> void:
	var delays: Array[float] = []
	var longest: float = 0.0
	var spin: bool = String(plan.get("kind", "")) == "spin"
	for c in step.cells:
		var d: float = _beam_delay(plan.origin, c, after.width, after.height) if spin else float((plan.delays as Dictionary).get(c, plan.get("tail", 0.0)))
		delays.append(d)
		longest = maxf(longest, d)
	step["delays"] = delays
	if int(plan.get("fire", -1)) >= 0:
		step["with"] = int(plan.fire)
	step["blocks"] = false
	step["lead"] = longest + float(step.duration)


## IR-141: seconds after the lines start when the front of a line reaches `cell` (a line crosses the cell when it is in one of
## the three rows or three columns around `origin`; both fronts move at the same speed and the farthest edge is reached at 0.35 s).
static func _beam_delay(origin: Vector2i, cell: Vector2i, width: int, height: int) -> float:
	var best: float = -1.0
	var across: int = maxi(origin.x, width - 1 - origin.x)
	var down: int = maxi(origin.y, height - 1 - origin.y)
	if absi(cell.y - origin.y) <= 1:   # one of the three rows
		best = BEAM_TIME * float(absi(cell.x - origin.x)) / float(maxi(across, 1))
	if absi(cell.x - origin.x) <= 1:   # one of the three columns
		var t: float = BEAM_TIME * float(absi(cell.y - origin.y)) / float(maxi(down, 1))
		best = t if best < 0.0 else minf(best, t)
	return maxf(best, 0.0)


## IR-141: the spin step and its lines: 3 rows and 3 columns around `cell` (fewer at the board's edge), all starting as the spin ends.
static func _spin_step(cell: Vector2i, width: int, height: int) -> Dictionary:
	var beams: Array[Dictionary] = []
	for y in range(cell.y - 1, cell.y + 2):
		if y >= 0 and y < height:
			beams.append({"direction": "row", "index": y, "start": SPIN, "duration": BEAM_TIME, "origin": Vector2(cell.x, y),
				"ends": [Vector2(-0.5, y), Vector2(float(width) - 0.5, y)]})
	for x in range(cell.x - 1, cell.x + 2):
		if x >= 0 and x < width:
			beams.append({"direction": "column", "index": x, "start": SPIN, "duration": BEAM_TIME, "origin": Vector2(x, cell.y),
				"ends": [Vector2(x, -0.5), Vector2(x, float(height) - 0.5)]})
	return {"type": "spin", "cell": cell, "duration": SPIN, "turns": 1, "beams": beams}


static func beam_count(spin_step: Dictionary) -> int:
	return (spin_step.get("beams", []) as Array).size()


static func spin_angle(share: float) -> float:
	return JuiceCurves.spin_angle(share)


## IR-144: one step of the Crane knock wave. Step 0 = the swapped Crane lunging toward `from_cell`; step k = a bumped Crane
## hopping up and away from the Crane that knocked it. Timing is filled in by _finish_knocks.
static func _knock_step(cell: Vector2i, from_cell: Vector2i, step_no: int) -> Dictionary:
	return {"type": "crane_knock", "cell": cell, "from_cell": from_cell, "step": step_no, "start": 0.0, "duration": KNOCK,
		"rise": 0.3 if step_no >= 1 else 0.0, "shift": 0.15}


## The knock steps from index `first` on get their times: every step lasts `d` (0.10 s, shorter when the wave would pass 0.8 s),
## step k starts k x d after the first. They play together ("with" + "offset") and the next step waits for the last one.
static func _finish_knocks(steps: Array[Dictionary], first: int) -> void:
	var most: int = 0
	for i in range(first, steps.size()):
		most = maxi(most, int(steps[i].step))
	var d: float = clampf(KNOCK_MAX / float(most + 1), 0.05, KNOCK)
	for i in range(first, steps.size()):
		var s: Dictionary = steps[i]
		s["duration"] = d
		s["start"] = float(int(s.step)) * d
		s["blocks"] = false
		s["lead"] = d
		if i > first:
			s["with"] = first
			s["offset"] = float(s.start)


# ---------------------------------------------------------------- the bounce layer (hops, Crane reactions, thuds), waiting specials

## IR-137 / IR-152: the hit and break of what a landing Crane lands on play inside the landing step, so a following blast starts when
## the landing step ends and never waits for them.
static func _play_inside_landing(step: Dictionary, landing_index: int, offset: float) -> void:
	if landing_index < 0:
		return
	step["with"] = landing_index
	step["offset"] = offset
	step["blocks"] = false
	step["lead"] = 0.0


## The cells whose moss (an overlay) the hits right after event `index` damage: what they cover is not set off by that hit.
static func _overlay_hits(events: Array[BoardEvent], index: int) -> Dictionary:
	var out: Dictionary = {}
	for j in range(index + 1, events.size()):
		var e: BoardEvent = events[j]
		if e.type == "hit":
			if String(e.data.get("layer", "")) == "overlay":
				out[e.cell] = true
		elif e.type != "obstacle_cleared" and e.type != "dew_given" and e.type != "gourd_opened" and e.type != "collected":
			break
	return out


## The rocket_fire or blast step that hit things in the clear that follows it (IR-142), or -1.
static func _hitting_fire(steps: Array[Dictionary], fire_index: int) -> int:
	if fire_index < 0 or fire_index >= steps.size():
		return -1
	var s: Dictionary = steps[fire_index]
	if s.type == "fire" and (s.name == "rocket_fire" or s.name == "blast" or s.name == "crane_landing"):
		return fire_index
	return -1


## Absolute plan seconds when the beam front (or the blast) of fire step `fire_index` reaches `cell`.
static func _hit_time(steps: Array[Dictionary], starts: Array[float], fire_index: int, cell: Vector2i) -> float:
	var s: Dictionary = steps[fire_index]
	var t0: float = starts[fire_index]
	if s.name != "rocket_fire" or not s.has("beam"):
		return t0   # a blast reaches its whole square at once
	var beam: Dictionary = s.beam
	var origin: Vector2i = s.cell
	var share: float = 1.0
	if String(s.get("direction", "row")) == "row":
		var end: float = float((beam.to as Vector2).x) if cell.x > origin.x else float((beam.from as Vector2).x)
		share = float(cell.x - origin.x) / (end - float(origin.x))
	else:
		var end: float = float((beam.to as Vector2).y) if cell.y > origin.y else float((beam.from as Vector2).y)
		share = float(cell.y - origin.y) / (end - float(origin.y))
	return t0 + float(s.get("travel", s.duration)) * clampf(share, 0.0, 1.0)


## IR-142 / IR-151 / IR-152: the steps that only add looks. Each starts at an absolute time ("at"), never blocks and is
## placed before the final sync, so no other step moves and the plan gets no longer.
static func _add_bounce_layer(steps: Array[Dictionary], hops: Array[Dictionary], reacts: Array[Dictionary], landings: Array[int], after: BoardModel) -> void:
	var contact: Dictionary = PlanTiming.retime_chains(steps, hops, reacts)   # IR-169: a set-off special starts at contact
	var starts: Array[float] = start_times(steps)
	var extra: Array[Dictionary] = []
	for n in range(hops.size()):
		var h: Dictionary = hops[n]
		var t: float = float(contact.hops[n])
		extra.append({"type": "special_hop", "cell": h.cell, "kind": String(h.kind), "start": t, "duration": HOP, "rise": 0.3,
			"scale": 1.15, "ease": "back", "at": t, "blocks": false, "lead": 0.0, "hitter": int(h.fire), "cause": int(h.get("cause", -1))})
	for n in range(reacts.size()):
		var r: Dictionary = reacts[n]
		var t: float = float(contact.reacts[n])
		var take_off: float = starts[int(r.takeoff)]
		var timing: Dictionary = JuiceCurves.react_timing(take_off - t)
		extra.append({"type": "crane_react", "cell": r.cell, "start": t, "hop_px": 12, "hop_time": float(timing.hop_time), "hop_ease": "back",
			"flap_scale": [1.0, 1.25, 1.0], "hit_texture": "crane_fly_hit", "flap_time": float(timing.flap_time), "take_off": take_off,
			"duration": float(timing.hop_time) + float(timing.flap_time), "at": t, "blocks": false, "lead": 0.0, "hitter": int(r.fire), "cause": int(r.get("cause", -1)), "takeoff": int(r.takeoff)})
	for index in landings:
		var cell: Vector2i = steps[index].cell
		var neighbours: Array[Vector2i] = []
		for dir in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var n: Vector2i = cell + dir
			if after.in_bounds(n.x, n.y) and after.is_playable(n.x, n.y):
				neighbours.append(n)
		var t: float = starts[index]
		extra.append({"type": "crane_thud", "cell": cell, "neighbours": neighbours, "push_px": 3, "duration": THUD, "ease": "back",
			"start": t, "dust": {"cell": cell, "source": "code", "life": 0.6},
			"at": t, "blocks": false, "lead": 0.0})
	steps.append_array(extra)


## When each waiting (converted) special leaves its cell: a Rocket or Crane at its fire start, a Firecracker when its blast starts.
static func _free_map(steps: Array[Dictionary], starts: Array[float]) -> Dictionary:
	var out: Dictionary = {}
	for i in range(steps.size()):
		var s: Dictionary = steps[i]
		if s.type != "fire" or not bool(s.get("from_slot", false)):
			continue
		var slot: Vector2i = s.from if s.name == "crane_takeoff" else s.cell
		var leave: float = starts[i] + (float(s.get("swell", 0.0)) if s.name == "blast" else 0.0)
		out[slot] = maxf(float(out.get(slot, 0.0)), leave)
	return out


## IR-140: absolute time the special waiting on `cell` leaves it (0 when none waits there).
static func cell_free_at(steps: Array[Dictionary], cell: Vector2i) -> float:
	return float(_free_map(steps, start_times(steps)).get(cell, 0.0))


## IR-140: true while a converted special's picture is on `cell` at absolute plan time `t`: from its ball's landing until it leaves
## (a Rocket or Crane at its start, a Firecracker when its blast starts).
static func special_visible_at(steps: Array[Dictionary], cell: Vector2i, t: float) -> bool:
	var starts: Array[float] = start_times(steps)
	for i in range(steps.size()):
		var s: Dictionary = steps[i]
		if s.type != "fire" or not bool(s.get("from_slot", false)):
			continue
		var slot: Vector2i = s.from if s.name == "crane_takeoff" else s.cell
		if slot != cell:
			continue
		var leave: float = starts[i] + (float(s.get("swell", 0.0)) if s.name == "blast" else 0.0)
		if t >= float(s.get("visible_from", 0.0)) - 0.000001 and t <= leave + 0.000001:
			return true
	return false


static func pop_in_scale(t: float) -> float:
	return JuiceCurves.pop_in_scale(t)


## IR-140: where the two marks of a Rocket step are `t` seconds after it starts (cell units): both on the slot cell at 0, at the
## two ends of the beam when `travel` has passed.
static func mark_positions(step: Dictionary, t: float) -> Array[Vector2]:
	var origin: Vector2 = Vector2(step.get("cell", NO_CELL))
	var beam: Dictionary = step.get("beam", {})
	var a: Vector2 = beam.get("from", origin)
	var b: Vector2 = beam.get("to", origin)
	var share: float = clampf(t / maxf(float(step.get("travel", step.get("duration", 0.0))), 0.0001), 0.0, 1.0)
	return [origin.lerp(a, share), origin.lerp(b, share)] as Array[Vector2]


## IR-140: the pieces that are still waiting on their cell (a converted special that has not fired) keep that cell's refill picture
## back until the special has left. Spawn steps get the delay in "cell_delays"; a spawn that now ends later stops blocking and
## carries its full length in "duration" ("base_duration" is the plain one). Safe to call again after the times change.
static func _hold_waiting(steps: Array[Dictionary]) -> void:
	var starts: Array[float] = start_times(steps)
	var free: Dictionary = _free_map(steps, starts)
	for i in range(steps.size()):
		var s: Dictionary = steps[i]
		if s.type != "spawn":
			continue
		var columns: Dictionary = s.get("column_delays", {})
		var delays: Dictionary = {}
		var stretch: float = 0.0
		for key in (s.get("cell_delays", {}) as Dictionary).keys():
			var c: Vector2i = key
			var d: float = float(columns.get(c.x, 0.0))
			if free.has(c):
				d = maxf(d, float(free[c]) - starts[i])
			delays[c] = d
			stretch = maxf(stretch, d + float(s.get("fall_time", 0.0)))
		s["cell_delays"] = delays
		var base: float = float(s.get("base_duration", s.duration))
		if stretch > base + 0.000001:
			s["duration"] = stretch
			s["blocks"] = false
			s["lead"] = base
			s["extended"] = true
		else:
			s["duration"] = base
			s.erase("blocks")
			s.erase("lead")
			s.erase("extended")


static func _finish_waiting(steps: Array[Dictionary]) -> void:
	_hold_waiting(steps)


## A delayed refill picture must have landed before the final sync snaps everything to the board: the sync waits for it.
static func _hold_sync(steps: Array[Dictionary]) -> void:
	var starts: Array[float] = start_times(steps)
	var tail: float = 0.0
	for i in range(steps.size()):
		if bool(steps[i].get("extended", false)):
			tail = maxf(tail, starts[i] + float(steps[i].duration))
	var last: int = steps.size() - 1
	if tail > starts[last] + 0.000001:
		steps[last]["at"] = tail


## IR-140: after the times are final, each converted special's fire step says where and when it is drawn waiting.
static func _finish_converted(steps: Array[Dictionary]) -> void:
	var starts: Array[float] = start_times(steps)
	var landing: Dictionary = {}   # cell -> absolute landing of its ball
	for i in range(steps.size()):
		var s: Dictionary = steps[i]
		if s.type == "convert":
			for k in range((s.cells as Array).size()):
				landing[(s.cells as Array)[k]] = starts[i] + float((s.delays as Array)[k])
	for i in range(steps.size()):
		var s: Dictionary = steps[i]
		if s.type != "fire" or not bool(s.get("from_slot", false)):
			continue
		var slot: Vector2i = s.from if s.name == "crane_takeoff" else s.cell
		s["visible_from"] = float(landing.get(slot, starts[i]))
		s["visible_until"] = starts[i]
		if s.name == "blast":
			s["blast_at"] = starts[i] + float(s.get("swell", SWELL))
			if i + 1 < steps.size() and steps[i + 1].type == "debris" and int(steps[i + 1].get("with", -1)) == i:
				steps[i + 1]["offset"] = float(s.get("swell", SWELL))   # the sparks fly when the blast starts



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
	var orb: bool = first >= 0 and first < steps.size() and steps[first].type == "fire" and (steps[first].name == "orb_fire" or steps[first].name == "combo") \
		and begin > first and _has_convert(steps, first, begin)
	var ts: float = _blocking_end(steps.slice(0, begin))   # the opener (swap, conversion, first clean-up) plays in order
	if orb:   # IR-140: the first take-off waits until the last converted special has popped in
		var starts: Array[float] = start_times(steps)
		for i in range(first, begin):
			if steps[i].type == "convert" or steps[i].type == "pop_in":
				ts = maxf(ts, starts[i] + float(steps[i].duration))
	if orb:
		_add_held_cells(steps, first)
	var gap: float = ORB_FIRE_GAP if orb else COMBO_GAP
	var gap_top: float = gap
	var units: int = _assign_units(steps, begin, mode, ts, gap, orb)
	_hold_waiting(steps)
	for _round in range(6):
		if units < 2:
			break
		var total: float = still_time(steps)
		if total <= COMBO_CAP:
			break
		var fixed: float = total - float(units - 1) * gap
		gap = clampf(gap * (COMBO_CAP - fixed) / maxf(total - fixed, 0.001), COMBO_MIN_GAP, gap_top)
		_assign_units(steps, begin, mode, ts, gap, orb)
		_hold_waiting(steps)
	if mode == "crane":
		_mark_crane_origins(steps)
	if orb:
		_finish_converted(steps)


## IR-140: a waiting special's cell is not always refilled by a NEW piece (often another piece falls into it). The first spawn after the
## conversion lists every converted cell it does not fill itself as a "held" entry, so its delay says how long that cell's picture
## stays hidden under the waiting special. The view draws nothing new for a held entry, it only keeps the cell's picture back.
static func _add_held_cells(steps: Array[Dictionary], first: int) -> void:
	var cells: Array = []
	var conv: int = -1
	for i in range(first, steps.size()):
		if steps[i].type == "convert":
			cells = steps[i].cells
			conv = i
			break
	if conv < 0:
		return
	for i in range(conv + 1, steps.size()):
		if steps[i].type != "spawn":
			continue
		var pieces: Array = (steps[i].pieces as Array).duplicate()
		var listed: Dictionary = {}
		for p in pieces:
			listed[(p as Dictionary).cell] = true
		var delays: Dictionary = steps[i].cell_delays
		for c in cells:
			if not listed.has(c):
				pieces.append({"cell": c, "look": UNKNOWN_LOOK, "held": true})
				delays[c] = float((steps[i].column_delays as Dictionary).get((c as Vector2i).x, 0.0))
		steps[i]["pieces"] = pieces
		return


static func _has_convert(steps: Array[Dictionary], first: int, begin: int) -> bool:
	for i in range(first, begin):
		if steps[i].type == "convert":
			return true
	return false


## Gives every step from `begin` on its start time. Returns how many units there are.
## A step that already says "with" keeps playing together with its partner. `orb` = the units are specials a Jade Orb
## converted (IR-140): they wait on their cells, swell or pop first, and are marked "from_slot".
static func _assign_units(steps: Array[Dictionary], begin: int, mode: String, ts: float, gap: float, orb: bool = false) -> int:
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
	var blast_swell: float = SWELL if (orb and mode == "blast") else 0.0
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
				if mode == "blast":
					s["duration"] = (SWELL + BLAST) if orb else minf(float(s.duration), ORB_PACE)
				else:
					s["duration"] = minf(float(s.duration), ORB_PACE)
					s["travel"] = s.duration
				if orb:
					_mark_slot(s, gap)
					if mode == "blast":
						s["swell"] = SWELL
						s["swell_scale"] = SWELL_SCALE
						s["blast_at"] = f + SWELL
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
				if orb:
					_mark_slot(s, gap)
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
				cursor = maxf(cursor, (land_at if mode == "crane" else f + blast_swell + lead))
				s["duration"] = minf(float(s.duration), cd)
				s["at"] = cursor
				ready = cursor + float(s.duration)
			"fall", "spawn":
				cursor = maxf(cursor, ready)
				s["at"] = cursor
				fall_end = cursor + float(s.get("base_duration", s.duration))
			"squash":
				s["at"] = fall_end
			_:
				s["at"] = flight_at if in_air else cursor
	return unit + 1


## IR-140: a converted special's fire step says it starts from its waiting cell and pops in first.
static func _mark_slot(s: Dictionary, gap: float) -> void:
	s["from_slot"] = true
	s["idle_pulse"] = IDLE_PULSE.duplicate()   # IR-166: it only breathes a little while it waits
	s["pop_in"] = {"duration": POP_IN, "keys": [0.0, 1.2, 1.0]}
	s["fire_gap"] = gap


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
	return {"type": "fall", "moves": moves.duplicate(true), "ease": "quad_in", "stagger": STAGGER, "land": LAND.duplicate(true), "fall_time": base, "column_delays": delays,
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
	var step: Dictionary = {"type": "spawn", "pieces": pieces, "rise": rise, "ease": "quad_in", "stagger": STAGGER, "land": LAND.duplicate(true),
		"scale_from": JuiceCurves.SPAWN_FROM, "scale_to": 1.0, "scale_ease": "back", "grow_time": JuiceCurves.SPAWN_TIME}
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
	step["base_duration"] = step["duration"]
	var cell_delays: Dictionary = {}   # IR-153 / IR-140: when each new piece starts (its column's stagger; later if a special still waits there)
	var column_wait: Dictionary = step["column_delays"]
	for c in cells:
		cell_delays[c] = float(column_wait.get(c.x, 0.0))
	step["cell_delays"] = cell_delays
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


## IR-129: seconds after the wave starts when its ring reaches `c` (rings by Chebyshev distance; farther cells of a ring a little later).
static func _wave_delay(origin: Vector2i, c: Vector2i) -> float:
	var dx: int = c.x - origin.x
	var dy: int = c.y - origin.y
	var ring: int = maxi(absi(dx), absi(dy))
	var frac: float = 0.0
	if ring > 0:
		frac = clampf((Vector2(dx, dy).length() - float(ring)) / (float(ring) * 0.4143), 0.0, 1.0)
	return float(ring) * WAVE_RING + frac * WAVE_RING * 0.8


## IR-139: one more ball in an Orb + Orb wave, to a cell the logic collects instead of clearing (a drop item).
static func _add_wave_ball(wave: Dictionary, cell: Vector2i) -> void:
	var delay: float = _wave_delay(wave.origin, cell)
	(wave.projectiles as Array).append(_projectile(wave.origin, cell, delay))
	wave["duration"] = maxf(float(wave.duration), delay + PROJECTILE + WAVE_POP)


## IR-129: Jade Orb + Jade Orb. Every cell the clear lists pops after a delay that grows with its ring (the Chebyshev
## distance from the Orb); inside a ring the farther cells pop a little later, so the corner (8,8) is last.
static func wave_step(origin: Vector2i, cells: Array[Vector2i]) -> Dictionary:
	var delays: Array[float] = []
	var pops: Array[float] = []
	var rings: Array[int] = []
	var projectiles: Array[Dictionary] = []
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
		if c == origin:
			pops.append(0.0)
		else:
			projectiles.append(_projectile(origin, c, delay))   # IR-139: a ball leaves at the ring's time ...
			pops.append(delay + PROJECTILE)                      # ... and the piece pops when it lands
			last = maxf(last, delay + PROJECTILE)
	return {"type": "wave", "origin": origin, "cells": cells.duplicate(), "delays": delays, "pop_delays": pops, "ring_of": rings,
		"projectiles": projectiles, "pop": WAVE_POP, "duration": last + WAVE_POP}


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
static func _hold_for_ghost(steps: Array[Dictionary], ghosts: Dictionary, cell: Vector2i, rule: String = "IR-41") -> void:
	if ghosts.has(cell):
		steps.append({"type": "wait", "duration": LIFT_HOLD, "hold": true, "hold_rule": rule})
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


## The last second at which a step before index `upto` still puts something on, or takes something off, `cell` (a fall or refill lands there,
## a special pops in, a step set on that very cell ends). A piece is at rest on its cell after this time. It is an upper bound of
## PictureTimeline.settle_time, and cheap (one pass over the steps), so a long finale stays fast to plan.
static func _last_touch(steps: Array[Dictionary], upto: int, cell: Vector2i) -> float:
	var starts: Array[float] = start_times(steps)
	var last: float = 0.0
	for i in range(upto):
		var s: Dictionary = steps[i]
		var t0: float = starts[i]
		var end: float = t0 + float(s.get("duration", 0.0))
		match String(s.type):
			"fall":
				for m in s.moves:
					if m["to"] == cell or m["from"] == cell:
						last = maxf(last, t0 + float((s.get("column_delays", {}) as Dictionary).get(cell.x, 0.0)) + float(s.get("fall_time", s.get("duration", 0.0))))
			"spawn":
				for p in s.pieces:
					if p.cell == cell:
						var delays: Dictionary = s.get("cell_delays", {})
						last = maxf(last, t0 + float(delays.get(cell, (s.get("column_delays", {}) as Dictionary).get(cell.x, 0.0))) + float(s.get("fall_time", s.get("duration", 0.0))))
			"convert", "shuffle", "special":
				if (s.get("cells", []) as Array).has(cell) or s.get("cell", NO_CELL) == cell:
					last = maxf(last, end)
			"clear", "wave", "collect", "debris", "squash", "hit":
				pass   # a cleared cell is refilled by a fall or spawn step, which is counted above
			_:
				if s.get("cell", NO_CELL) == cell:
					last = maxf(last, end)
	return last


## IR-168: when the plain piece under a finale Rocket goes: 0.1 s before the Rocket lands, but never before the flight has started.
static func finale_remove_at(flight_start: float, landing_at: float) -> float:
	return maxf(landing_at - FINALE_VANISH, flight_start)


## IR-168: where a finale Rocket's flight is at absolute time `t`: {"visible", "pos" (cell units, centre), "scale"}. It is drawn at its
## standing size (scale 1.0), flies in without bounce or overshoot and is exactly on its target (the cell, or "pop_pos" for an edge launch) at landing_at.
static func finale_flight_at(step: Dictionary, t: float) -> Dictionary:
	var target: Vector2 = step.get("pop_pos", Vector2(step.get("cell", NO_CELL))) if String(step.get("launch", "")) == "edge" else Vector2(step.get("cell", NO_CELL))
	var start: float = float(step.get("flight_start", 0.0))
	var land: float = float(step.get("landing_at", start))
	var share: float = clampf((t - start) / maxf(land - start, 0.0001), 0.0, 1.0)
	var eased: float = sin(share * PI / 2.0)   # ease out: fast, then slow, never past the target
	return {"visible": t >= start and t < land, "pos": (target + Vector2(0.0, FINALE_FLIGHT_DROP)).lerp(target, eased), "scale": 1.0}


## IR-109 / IR-162: spaces out the win finale in place. The finale's Rockets are the "special" steps marked "finale" (a cell launch
## replaces a plain piece, an edge launch pops in outside the board). An intro step (the leftover moves flying to the board,
## FinalePlan.INTRO long) is added where the finale starts. Rocket k lands at T (its special step: the plain piece it replaces
## vanishes in that frame and the Rocket pops in over 0.15 s), fires 0.08 s after Rocket k-1 fires at the earliest, and everything
## that belongs to it (clear, fall, spawn...) starts with its fire. T never comes before the piece it replaces has come to rest, so
## no Rocket ever covers a picture that is still moving. Returns the FinalePlan, or {} when there is no finale.
static func retime_finale(steps: Array[Dictionary]) -> Dictionary:
	var trial: Array[Dictionary] = steps.duplicate(true)
	var plan: Dictionary = _retime_pass(trial, true)
	if plan.is_empty():
		return {}
	if total_duration(trial) <= FinalePlan.CAP + 0.0005:
		steps.assign(trial)
		return plan
	# One more try with no rest before the vanish (IR-168): the piece goes the moment it has landed, 0.1 s before the Rocket.
	var tight: Array[Dictionary] = steps.duplicate(true)
	var tight_plan: Dictionary = _retime_pass(tight, true, 0.0)
	if total_duration(tight) <= FinalePlan.CAP + 0.0005:
		steps.assign(tight)
		return tight_plan
	# Too many leftover moves to wait for every landing piece inside IR-109's 6.0 s: the timing of FinalePlan wins and a late Rocket
	# may replace a piece that is still landing (it vanishes in the same frame, IR-162 (1)).
	return _retime_pass(steps, false)


static func _retime_pass(steps: Array[Dictionary], wait_for_pieces: bool, rest: float = FINALE_REST) -> Dictionary:
	var finale: bool = false
	for s in steps:
		if String(s.type) == "special" and bool(s.get("finale", false)):
			finale = true
	if not finale:
		return {}
	var plain: Array[Dictionary] = _without(steps, func(s: Dictionary) -> bool:   # the finale is re-timed by hand: no hops, reactions or thuds
		return ["special_hop", "crane_react", "crane_thud"].has(String(s.type)))
	if plain.size() != steps.size():
		steps.assign(plain)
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
	var targets: Array[Vector2] = []
	var kinds: Array[String] = []
	var lands: Array[float] = []
	var removes: Array[float] = []
	var cells: Array[Vector2i] = []
	var earliest_fire: float = 0.0
	var first_fire: float = 0.0
	var flights: Array[Dictionary] = []
	for k in range(begins.size()):
		var end: int = begins[k + 1] if k + 1 < begins.size() else last
		var special: int = begins[k]
		for j in range(begins[k], end):
			if String(steps[j].type) == "special" and bool(steps[j].get("finale", false)):
				special = j
				break
		var sp: Dictionary = steps[special]
		var want_fire: float = maxf(base + float((plan.fire_starts as Array)[k]), earliest_fire)
		var lead: float = FINALE_LEAD if k == 0 else FINALE_LEAD_NEXT
		var landing: float = want_fire - lead
		if wait_for_pieces and (sp.cell as Vector2i) != NO_CELL:   # wait until the plain piece it replaces has come to rest
			landing = maxf(landing, _last_touch(steps, begins[k], sp.cell) + 0.002 + rest + FINALE_VANISH)   # IR-168: the piece rests a moment, THEN goes 0.1 s before the Rocket lands
		var fire_at: float = maxf(want_fire, landing + lead)
		earliest_fire = fire_at + float(plan.gap)
		if k == 0:
			first_fire = fire_at
		var spread: float = float(plan.gap) * 0.9 / float(maxi(end - special, 1))
		var n: int = 0
		for j in range(begins[k], end):
			var s: Dictionary = steps[j]
			s.erase("with")
			if j < special or j == special:
				s["at"] = landing
				if String(s.type) == "wait":
					s["duration"] = 0.0
				else:
					s["finale_index"] = k
					s["landing_at"] = landing
					s["flight_start"] = base + float((plan.flight_starts as Array)[k])
					s["remove_at"] = -1.0 if String(s.get("launch", "")) == "edge" else finale_remove_at(float(s.flight_start), landing)
					s.erase("pop_in")   # IR-168: no pop-in, the Rocket lands at full size
					s["duration"] = fire_at - landing   # the Rocket stands until its beam fires
					removes.append(float(s.remove_at))
					var flies_from: float = float(s.flight_start)
					if landing > flies_from + 0.001:   # the Rocket is in the air until it lands (the plan shows it, so no gap reads as dead time)
						flights.append({"type": "finale_flight", "finale_index": k, "at": flies_from, "duration": landing - flies_from, "blocks": false, "lead": 0.0})
					kinds.append(String(s.look.get("kind", "rocket_row")))
					lands.append(landing)
					cells.append(s.cell)
					targets.append(s.get("pop_pos", Vector2(s.cell)))
			else:
				s["at"] = fire_at + float(n) * spread
				n += 1
				if (String(s.type) == "fall" or String(s.type) == "spawn") and s.has("fall_time"):
					var quick: float = float(s.fall_time) * FINALE_FALL
					s["duration"] = float(s.duration) - (float(s.fall_time) - quick)
					if s.has("base_duration"):
						s["base_duration"] = float(s.base_duration) - (float(s.fall_time) - quick)
					s["fall_time"] = quick
	steps.insert(begins[0], {"type": "finale_intro", "cells": cells, "kinds": kinds, "targets": targets, "lands": lands, "removes": removes,
		"flights": plan.flight_starts, "duration": FinalePlan.INTRO, "at": base})
	for fl in flights:
		steps.insert(steps.size() - 1 if String(steps[steps.size() - 1].type) == "sync" else steps.size(), fl)
	var shake: Dictionary = {"type": "shake", "source": "finale", "duration": FINALE_SHAKE, "px": SHAKE_PX, "at": first_fire, "blocks": false, "lead": 0.0}
	if String(steps[steps.size() - 1].type) == "sync":
		steps.insert(steps.size() - 1, shake)
	else:
		steps.append(shake)
	return plan


## When each step starts. A step with "at" starts at that time; a step with "with" starts when that earlier step starts (plus its "offset"); any other step starts
## when everything before it in the list has ended (0 for the first).
static func start_times(steps: Array[Dictionary]) -> Array[float]:
	var starts: Array[float] = []
	var latest_end: float = 0.0
	for i in range(steps.size()):
		var start: float = latest_end
		if steps[i].has("at"):
			start = float(steps[i].at)   # IR-109: an exact start (the win finale)
		elif steps[i].has("with"):
			start = starts[int(steps[i].with)] + float(steps[i].get("offset", 0.0))   # IR-144: "offset" = later than its partner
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


# ---------------------------------------------------------------- curves, stripping, Skip (IR-143, 145 to 148, 153, 154)

static func swap_ease(t: float, overshoot: float = 0.10) -> float:
	return JuiceCurves.swap_ease(t, overshoot)


static func pop_scale(share: float) -> float:
	return JuiceCurves.pop_scale(share)


static func pop_scale_from(start_scale: float, share: float) -> float:
	return JuiceCurves.pop_scale_from(start_scale, share)


static func land_offset(t: float) -> Dictionary:
	return JuiceCurves.land_offset(t)


static func spawn_scale(t: float) -> float:
	return JuiceCurves.spawn_scale(t)


static func thud_offset(t: float, direction: Vector2) -> Vector2:
	return JuiceCurves.thud_offset(t, direction)


static func react_timing(available: float) -> Dictionary:
	return JuiceCurves.react_timing(available)


## The plan's curve name as Godot tween settings {"trans", "ease"}: "back", "in", "quad_in", "bounce", "elastic".
static func tween_curve(name: String) -> Dictionary:
	return JuiceCurves.tween_curve(name)


## IR-143: the Crane picture name ("crane_open" or "crane_closed") `t` seconds after take-off. Open at take-off, then alternating
## each half cycle; closed from the landing on.
static func wing_texture(step: Dictionary, t: float) -> String:
	var names: Array = step.get("wing_textures", ["crane_closed", "crane_open"])
	if t >= float(step.get("duration", 0.0)):
		return String(names[0])
	return String(names[1]) if wing_open(step, t) else String(names[0])


## A copy of `steps` without the steps that `drop` says to remove. "with" indexes follow the steps that stay.
static func _without(steps: Array[Dictionary], drop: Callable) -> Array[Dictionary]:
	var new_index: Dictionary = {}
	var kept: Array[Dictionary] = []
	for i in range(steps.size()):
		if not bool(drop.call(steps[i])):
			new_index[i] = kept.size()
			kept.append(steps[i].duplicate(true))
	for s in kept:
		if s.has("with"):
			s["with"] = int(new_index.get(int(s.with), 0))
	return kept


## IR-141: the plan without the Rocket + Firecracker spin (the clear's delays stay).
static func without_spin(steps: Array[Dictionary]) -> Array[Dictionary]:
	return _without(steps, func(s: Dictionary) -> bool: return String(s.type) == "spin")


## IR-148: the plan without the bounce layer. A swap loses its ease and overshoot, pops lose their scale keys, falls and spawns
## lose the landing motion and go back to the plain ease-in, spawns lose their growth, hops / Crane reactions / thuds are gone and
## a Crane knock becomes the plain pause it replaced. Every other step keeps its place and start time.
static func without_bounce(steps: Array[Dictionary]) -> Array[Dictionary]:
	var out: Array[Dictionary] = _without(steps, func(s: Dictionary) -> bool:
		var t: String = String(s.type)
		return t == "special_hop" or t == "crane_react" or t == "crane_thud")
	for s in out:
		for key in ["overshoot", "scale_keys", "land", "scale_from", "scale_to", "scale_ease", "grow_time"]:
			s.erase(key)
		match String(s.type):
			"swap", "invalid_swap":
				s.erase("ease")
			"fall", "spawn":
				s["ease"] = "in"
			"crane_knock":
				s["type"] = "wait"
				for key in ["cell", "from_cell", "step", "start", "rise", "shift"]:
					s.erase(key)
	return out


## IR-154: the Skip button shows from the start of a combo, a win finale's plan is judged by the queue, and any plan longer than 1.5 s.
## Debris (flying sparks) never counts towards the length.
static func needs_skip(steps: Array[Dictionary]) -> bool:
	return is_combo(steps) or still_time(steps) > SKIP_AFTER + 0.000001


## IR-154: 0.0 (from the start of the plan) when Skip shows, else -1.0.
static func skip_visible_from(steps: Array[Dictionary]) -> float:
	return 0.0 if needs_skip(steps) else -1.0


## Round 5: which flight picture (0..3 = a, b, c, b) shows `t` seconds after take-off. One a,b,c,b cycle takes 1 / flap_hz seconds.
static func fly_frame(step: Dictionary, t: float) -> int:
	var hz: float = float(step.get("flap_hz", FLAP_HZ))
	return posmod(int(floor(maxf(t, 0.0) * hz * 4.0)), 4)


# ---------------------------------------------------------------- finale edge launch, resting pieces, Crane carry (IR-162, IR-163, IR-166)

## IR-16 / IR-162: the finale Rocket of an edge launch (no plain piece was left). It pops in outside the board, on the left of its row
## or above its column, and replaces nothing. retime_finale gives it its landing time like every other finale Rocket.
static func _edge_special(kind: String, line: int) -> Dictionary:
	var row: bool = kind == "rocket_row"
	return {"type": "special", "cell": NO_CELL, "look": {"kind": kind, "color": "", "item": ""}, "duration": SPECIAL, "finale": true,
		"launch": "edge", "line": line, "direction": "row" if row else "column",
		"pop_pos": Vector2(-0.8, float(line)) if row else Vector2(float(line), -0.8)}


## IR-166: true when the piece the fall or spawn step `step_index` puts on `cell` comes to rest there: no later step of the plan
## clears, sets off, collects or moves it (and it does not move on inside the same fall). Pass-through pieces get no squash.
static func has_landing(plan: Array, step_index: int, cell: Vector2i) -> bool:
	if step_index >= 0 and step_index < plan.size() and String(plan[step_index].type) == "fall":
		var arrived: bool = false
		for m in plan[step_index].moves:
			if m["to"] == cell:
				arrived = true
			elif m["from"] == cell and arrived:
				return false
	for j in range(step_index + 1, plan.size()):
		var s: Dictionary = plan[j]
		match String(s.type):
			"clear", "wave":
				if (s.cells as Array).has(cell):
					return false
			"fall":
				for m in s.moves:
					if m["from"] == cell:
						return false
			"collect":
				if s.cell == cell:
					return false
			"special":
				if s.get("cell", NO_CELL) == cell:
					return false
			"shuffle":
				for p in s.pieces:
					if p.cell == cell:
						return false
	return true


## One pass over the plan: for every cell the index of the last step that clears, sets off, collects, shuffles or moves its piece (same rules as has_landing).
static func _last_touch_index(steps: Array[Dictionary]) -> Dictionary:
	var last: Dictionary = {}
	for j in range(steps.size()):
		var s: Dictionary = steps[j]
		match String(s.type):
			"clear", "wave":
				for c in (s.cells as Array):
					last[c] = j
			"fall":
				for m in s.moves:
					last[m["from"]] = j
			"collect", "special":
				if s.get("cell", NO_CELL) != NO_CELL:
					last[s.cell] = j
			"shuffle":
				for p in s.pieces:
					last[p.cell] = j
	return last


## False when the piece a fall step puts on `cell` moves on inside the same step (it only passes through).
static func _stays_in_step(s: Dictionary, cell: Vector2i) -> bool:
	if String(s.type) != "fall":
		return true
	var arrived: bool = false
	for m in s.moves:
		if m["to"] == cell:
			arrived = true
		elif m["from"] == cell and arrived:
			return false
	return true


## IR-166: every fall and spawn step lists the cells whose piece passes through ("no_land": no squash, no overshoot), and a squash
## step keeps only the cells that really come to rest.
static func _mark_landings(steps: Array[Dictionary]) -> void:
	var last_touch: Dictionary = _last_touch_index(steps)   # cell -> the last step that clears, sets off, collects or moves its piece
	for i in range(steps.size()):
		var s: Dictionary = steps[i]
		var cells: Array[Vector2i] = []
		if s.type == "fall":
			for m in s.moves:
				if not cells.has(m["to"] as Vector2i):
					cells.append(m["to"])
		elif s.type == "spawn":
			for c in (s.get("cell_delays", {}) as Dictionary).keys():
				cells.append(c)
		else:
			continue
		var passing: Array[Vector2i] = []
		for c in cells:
			if int(last_touch.get(c, -1)) > i or not _stays_in_step(s, c):
				passing.append(c)
		s["no_land"] = passing
	for k in range(steps.size()):
		if steps[k].type != "squash":
			continue
		var kept: Array[Vector2i] = []
		for c in (steps[k].cells as Array):
			var source: int = -1
			for i in range(k - 1, -1, -1):
				var s2: Dictionary = steps[i]
				if (s2.type == "fall" and (s2.moves as Array).any(func(m: Dictionary) -> bool: return m["to"] == c)) \
						or (s2.type == "spawn" and (s2.get("cell_delays", {}) as Dictionary).has(c)):
					source = i
					break
			if source >= 0 and has_landing(steps, source, c):
				kept.append(c)
		steps[k]["cells"] = kept


## IR-163: the fire step after a carrying Crane's landing carries "carry_grow" (the small item grows to full size in 0.10 s).
static func _add_carry_grow(steps: Array[Dictionary]) -> void:
	var takeoffs: Array[int] = []
	var landings: Array[int] = []
	for i in range(steps.size()):
		if steps[i].type == "fire" and steps[i].name == "crane_takeoff":
			takeoffs.append(i)
		elif steps[i].type == "fire" and steps[i].name == "crane_landing":
			landings.append(i)
	for k in range(mini(takeoffs.size(), landings.size())):
		var flight: Dictionary = steps[takeoffs[k]]
		if not flight.has("carry_view"):
			continue
		for j in range(landings[k] + 1, steps.size()):
			var s: Dictionary = steps[j]
			if s.type == "fire" and (s.name == "blast" or s.name == "rocket_fire") and s.cell == flight.to:
				s["carry_grow"] = {"from": CARRY_SCALE, "to": 1.0, "time": CARRY_GROW}
				break


## IR-163: where a flying Crane is `t` seconds after take-off (cell units): position on the curve, a lean into its flight direction,
## and a size that grows towards mid-flight (the view draws it 45% bigger in the middle). `bottom_center` is where its claws hang.
static func crane_state_at(flight: Dictionary, t: float) -> Dictionary:
	var d: float = maxf(float(flight.get("duration", 0.0)), 0.0001)
	var pos: Vector2 = carried_at(flight, t).pos
	var ahead: Vector2 = carried_at(flight, t + 0.02).pos
	var lean: float = clampf((ahead.x - pos.x) * 0.5, -0.35, 0.35)
	var grow: float = 1.0 + 0.45 * sin(clampf(t / d, 0.0, 1.0) * PI)
	var size: Vector2 = Vector2.ONE * grow
	return {"pos": pos, "rotation": lean, "size": size, "bottom_center": pos + Vector2(0.0, size.y * 0.5).rotated(lean)}


## IR-163: the small special a Crane carries, drawn as part of the Crane: 45% of the Crane's base size, its top-centre hung from the
## Crane's bottom-centre, turning with the Crane, with the Crane in front. The flap never changes it. Nothing is carried when the
## flight has no "carry_view" (Crane + Orb, Crane + Crane, a tapped or blast-set-off Crane).
static func carried_state_at(_steps: Array, flight: Dictionary, t: float) -> Dictionary:
	if not flight.has("carry_view"):
		return {"visible": false, "kind": "none", "pos": Vector2.ZERO, "scale": 0.0, "size": Vector2.ZERO, "rotation": 0.0, "top_center": Vector2.ZERO, "crane_in_front": true}
	var crane: Dictionary = crane_state_at(flight, t)
	var scale: float = float((flight.carry_view as Dictionary).get("scale", CARRY_SCALE))
	var size: Vector2 = Vector2.ONE * scale
	var lean: float = float(crane.rotation)
	var top: Vector2 = (crane.bottom_center as Vector2) - Vector2(0.0, size.y * 0.1).rotated(lean)   # a 10% overlap: it hangs from the claws
	return {"visible": true, "kind": String(flight.get("carried_kind", "firecracker")), "pos": top + Vector2(0.0, size.y * 0.5).rotated(lean),
		"scale": scale, "size": size, "rotation": lean, "top_center": top, "crane_in_front": true}


## IR-163: the same plan without any "carry_view" (a test helper: nothing else differs).
static func without_carry_view(steps: Array[Dictionary]) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for s in steps:
		var copy: Dictionary = s.duplicate(true)
		copy.erase("carry_view")
		out.append(copy)
	return out
