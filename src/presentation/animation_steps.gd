# Turns the Array[BoardEvent] a move returned into a list of simple animation steps (plain Dictionaries),
# in the same order, each with its duration in seconds. Pure logic: no nodes, no tweens; AnimationQueue plays the steps.
# It also works out what each new piece looks like: a refill's colours come from the event (data.colors),
# a shuffle's (or an old event's without colours) are followed through to the final board.
# Check: GUT tests for AnimationSteps.build (test-engineer); F5 runs the greybox scene that plays them.
class_name AnimationSteps
extends RefCounted

# Durations in seconds. GDD › Feel, juice & sound › Visual timing gives swap 0.15, invalid swap 0.2,
# match clear 0.12, special created 0.25, Firecracker 0.2, and 0.05 between finale Rockets.
# The rest are greybox guesses (provisional) until the video frames are measured.

## IR-285 (28 Dec 2026, OWNER DECISION): every movement is this much slower, judged per piece. The ONE place for the pace: set it to 1.0 to get the old times back.
const PACE_FACTOR: float = 1.0   # v2-2: was 1.15 in v1 (a const, so not switchable at run time: other consts are built from it; 0.88 lives on branch final/visuals-v2-pace088)
## IR-286 / IR-359: the swap wobble (the ease-out-back overshoot of IR-145), OFF by default. A debug switch the owner can tick at run time (DebugPanel); the PLAN never reads it, only the view does.
static var SWAP_WOBBLE_ENABLED: bool = false
## IR-359: the landing squash, dip and return (IR-147), OFF by default. Same rule: the plan keeps its numbers, the view reads the switch.
static var LANDING_JUICE_ENABLED: bool = true   # v2-1: ON in this branch (v1: false); the landing experiment is only visible with it on
## EXPERIMENT v2-3 (cosmetic keys), ON by default: the plan always carries tilt_deg (special_bounce) and impact_scale / crouch_scale (crane_react); the view reads them only while this is on (debug panel / Settings "Tilt and crouch (test)").
static var COSMETIC_KEYS_ENABLED: bool = true
const TILT_DEG: float = 15.0                 # a bounced special tilts this many degrees away from the blast
const CRANE_IMPACT_SCALE: Array = [1.10, 0.90]   # a hit Crane squashes to this (x, y) at contact ...
const CRANE_CROUCH_SCALE: Array = [1.05, 0.94]   # ... eases to this crouch during its hop, then flaps
## IR-287: the longest a cleared cell may stay empty, counted from its pop start (0.25 s plus the pace).
const EMPTY_LIMIT: float = 0.29
const EMPTY_CELL_MAX: float = 0.50   # owner 29 Dec 2026 (OQ-377): no single cell stays empty for this long or longer (a lantern's own float wait excepted)
const SWAP: float = 0.12 * PACE_FACTOR          # IR-145 / IR-285: the swap slides 0.138 s
const INVALID_SWAP: float = 0.2 * PACE_FACTOR
const CLEAR: float = 0.12
const SPECIAL: float = 0.25
const BLAST: float = 0.2
const FINALE_GAP: float = 0.05
const FALL_BASE: float = 0.25 * PACE_FACTOR     # IR-130: a fall of 1 cell lasts this long (0.25 to 0.35 s for 1 to 3 cells)
const SPAWN_ONLY_FALL_MAX: float = 0.20 * PACE_FACTOR   # IR-233 (27 Dec 2026): a whole column refilled falls up to 9 cells; at 0.25 s its lowest cell was empty 0.25 s or more
const SPAWN_HEAD_START: float = 0.0   # IR-224: no head start needed any more: a piece starts at the pop start of the cells on its path (the dying pictures are on the fade layer)
const FALL_PER_CELL: float = 0.0     # IR-233 (CHANGED 27 Dec 2026, OQ-313 e): every fall lasts FALL_BASE however far; with a longer fall the cell below a tall clear was empty over 0.25 s (it was 0.025 s per extra cell)
const FALL_MAX: float = 0.5 * PACE_FACTOR
const FALL_GAP: float = 1.0 / 60.0   # IR-188: a piece falls into a cleared cell one frame (1/60 s) after the clear has finished, was 0.02 s

const FALL_PATH_PER_CELL: float = FALL_PER_CELL   # IR-336: a piece's fall time is FALL_BASE + this per extra cell of its path (a one-cell diagonal counts 1.41); the owner's OQ-313 (e) keeps FALL_PER_CELL at 0, so every fall lasts FALL_BASE however far
static var _test_fall_extra: Dictionary = {}


## Test seam (IR-337 test 2): {column: seconds} is added to the fall time of every piece that lands in that column, before the starts are worked out. {} clears it. Not read in a shipped game.
static func set_test_fall_extra(extra: Dictionary) -> void:
	_test_fall_extra = extra.duplicate()


static func test_fall_extra() -> Dictionary:
	return _test_fall_extra


## How long the piece that moves into `to` takes in fall step `step` (its own time from the length of its path, else the step's fall time).
static func move_time(step: Dictionary, to: Vector2i) -> float:
	return float((step.get("move_times", {}) as Dictionary).get(to, step.get("fall_time", step.get("duration", 0.0))))


## IR-336 (API_CONTRACT_b.md section Q): ONE record per moving piece per fall stage (a stage = the fall and spawn steps with no clear step between; `stage` counts from 0):
## {"stage", "step", "refill", "from", "to", "legs", "start", "end"} in plan seconds. A refill piece starts at Vector2i(column, -rise).
static func piece_moves(steps: Array[Dictionary]) -> Array[Dictionary]:
	var starts: Array[float] = start_times(steps)
	var out: Array[Dictionary] = []
	var stage: int = -1
	var open: bool = false
	for i in range(steps.size()):
		var s: Dictionary = steps[i]
		var ty: String = String(s.type)
		if ty == "clear" or ty == "wave" or ty == "swap" or ty == "shuffle":
			open = false
			continue
		if ty == "fall" and not (s.moves as Array).is_empty():
			if not open:
				stage += 1
				open = true
			var md: Dictionary = s.get("move_delays", {})
			var cd: Dictionary = s.get("column_delays", {})
			for m in s.moves:
				var from: Vector2i = m["from"]
				var to: Vector2i = m["to"]
				if from == to:
					continue
				var begin: float = starts[i] + float(md.get(to, cd.get(to.x, 0.0)))
				var legs: Array[Vector2i] = [from, to]
				if m.has("legs"):
					legs = []
					for c in m["legs"]:
						legs.append(c)
				out.append({"stage": stage, "step": i, "refill": false, "from": from, "to": to, "legs": legs, "start": begin, "end": begin + move_time(s, to)})
		elif ty == "spawn":
			if not open:
				stage += 1
				open = true
			var rise: Dictionary = s.get("rise", {})
			var sd: Dictionary = s.get("cell_delays", {})
			var sc: Dictionary = s.get("column_delays", {})
			for p in s.pieces:
				if bool(p.get("held", false)):
					continue
				var c2: Vector2i = p.cell
				var from2: Vector2i = p.get("start", Vector2i(c2.x, c2.y - maxi(int(rise.get(c2.x, 1)), 1)))
				var begin2: float = starts[i] + float(sd.get(c2, sc.get(c2.x, 0.0)))
				var legs2: Array[Vector2i] = [from2, c2]
				if p.has("legs"):
					legs2 = []
					for lc in p["legs"]:
						legs2.append(lc)
				out.append({"stage": stage, "step": i, "refill": true, "from": from2, "to": c2, "legs": legs2, "start": begin2, "end": begin2 + float(p.get("time", s.get("fall_time", 0.25)))})
	# a piece that comes to rest in a cell and sets off again in the same stage (the older lantern-held and crane-early steps keep their own passes) is ONE record
	var merged: bool = true
	while merged:
		merged = false
		for a in range(out.size()):
			for b in range(out.size()):
				if a == b or out[a].stage != out[b].stage or out[b].from != out[a].to or out[a].from == out[a].to:
					continue
				if float(out[b].start) < float(out[a].end) - 0.0005:
					continue
				var cut_between: bool = false
				for ci in range(steps.size()):
					if String(steps[ci].type) == "clear" and starts[ci] > float(out[a].start) + 0.001 and starts[ci] <= float(out[b].start) + 0.001:
						cut_between = true
						break
				if cut_between:
					continue
				var legs3: Array[Vector2i] = out[a].legs.duplicate()
				for lc2 in out[b].legs:
					if lc2 != legs3[legs3.size() - 1]:
						legs3.append(lc2)
				out[a]["legs"] = legs3
				out[a]["to"] = out[b].to
				out[a]["end"] = out[b].end
				out[a]["step_first"] = int(out[a].get("step_first", out[a].step))   # the first leg's step; "step" is the step of the LAST leg (the one that enters the cell, IR-353)
				out[a]["step"] = out[b].step
				out.remove_at(b)
				merged = true
				break
			if merged:
				break
	return out
const MOVE_PLAN_CAP: float = 2.5 * PACE_FACTOR   # IR-232 (1) (27 Dec 2026): no non-win move plans over 2.5 s on levels 2 to 25; IR-171's 3.0 s stays the safety net
const POP_FALL_GAP: float = 0.0   # IR-224: a piece falls into a cell in the frame its pop starts (0 to 1 frame later)
const STAGGER: float = 0.02       # IR-147: each falling column starts this much later than the one before ...
const STAGGER_MAX: float = 0.05   # ... but never more than this
const SQUASH_TIME: float = 0.04   # IR-130: the landing squash (v2-1; v1: 0.08)
const SQUASH_SCALE: float = 0.93   # v2-1 (v1: 0.88)
const FIRE: float = 0.15          # provisional: Rocket, Orb, combo and Crane flashes
const HIT: float = 0.1            # provisional
const OBSTACLE_GONE: float = 0.1  # provisional
const COLLECT: float = 0.25       # provisional (the GDD's collect ring is 250-300 ms)
const SHUFFLE: float = 0.3        # provisional
const LIFT_HOLD: float = 0.25     # provisional: a set-off special glows this long at its cell before it fires
const CRANE_TARGET: float = 0.3   # provisional: the Crane's target marker shows
const CRANE_BUMP: float = 0.15    # provisional: pause for each Crane bump
const CRANE_FLIGHT: float = 0.5 * PACE_FACTOR    # IR-151: the Crane flies its arc in 0.5 s when there is time (IR-171 never squeezes it under 0.40 s)
const DEW: float = 0.2            # provisional: a dew splash
const GOURD_OPEN: float = 0.2     # provisional: a water gourd opening
const GOURD_BURST: float = 0.4    # IR-203 (PROVISIONAL, OQ-299): the water burst when a gourd opens (at most 0.5 s)
const COLLAPSE_GAP: float = 0.12  # IR-201 (PROVISIONAL, OQ-283): the next block of a collapsing pillar starts this long after the one above
const COLLAPSE_PIECE: float = 0.35   # ... and each block takes this long to break away
const COLLAPSE_MAX: float = 1.5
const ROCKET_FIRE: float = 0.25 * PACE_FACTOR   # provisional: the mark crosses the Rocket's line (IR-108: 0.15 to 0.40 s)
const CONVERT: float = 0.25       # provisional: a Jade Orb turns its pieces into specials, all at once (IR-108: at most 0.30 s)
const ORB_PACE: float = 0.15      # IR-108: inside a Jade Orb combo the next special starts at most this long after the one before
const LANTERN_FADE: float = 0.12   # IR-273: a lantern fades to its lit picture in this long
const LANTERN_FLOAT: float = 0.25     # IR-273 (29 Dec 2026, owner): then the lit picture floats up and fades out in exactly this long (total with the 0.12 s fade: 0.37 s)
const LANTERN_RISE: float = 0.25    # IR-273 (29 Dec 2026): cells it rises, never more
const CART_FREE_SPAN: float = 0.5   # IR-214: a freed piece flies out for about this long (CartView.FREE_SECONDS)
const CART_ROLL_SPAN: float = 0.95 * PACE_FACTOR   # IR-214 / IR-243 / IR-285: the finished cart leaves in four beats in this long (CartView.ROLL_SECONDS)
const ALLY_BUBBLE: float = 0.8    # IR-122: how long a freed pangolin's bubble stays (0.7 to 0.9)
const ALLY_ROLL: float = 0.9      # IR-122: how long it rolls off the board (at most 1.0)
const COMBO_GAP: float = 0.10 * PACE_FACTOR     # IR-128: the next special / flight of a combo starts at most this long after the one before
const COMBO_CAP: float = 2.95 * PACE_FACTOR     # IR-128: a combo plan ends by 3.0 s; gaps shrink to fit
const COMBO_MIN_GAP: float = 0.005
const COMBO_FLIGHT: float = 0.45 * PACE_FACTOR  # IR-132: a Crane flight inside a combo (IR-171 shortens it to 0.40 s when its landing has a dependent step)
const COMBO_TARGET: float = 0.2   # IR-132: the dotted preview of a combo flight
const TRAIL: float = 0.25         # IR-132: seconds of trail behind a flying Crane
const WAVE_RING: float = 0.2      # IR-129: seconds between one ring of the Orb + Orb wave and the next
const WAVE_POP: float = 0.1       # IR-129: one cell's pop
const BLAST_STAGGER: float = 0.4  # IR-349: the outward blast starts its pieces over this long, nearest the board centre first
const BLAST_THROW: float = 1.1    # IR-349: one piece flies outward this long (fast at first, then drifting), fading in its last part
const BLAST_REACH: float = 5.5    # IR-349: cells a thrown piece travels (it leaves the board)
const BLAST_ORB_THROW: float = 0.2   # IR-349: the two Orbs are gone this soon after the blast starts
const BLAST_ORB_REACH: float = 11.0   # IR-349: the two Orbs fly farther
const BLAST_REFILL_LAG: float = 0.25   # IR-349: the new piece of a cell starts this long after its old piece began to leave (the old one has left the cell by then)
const ORB_FIRE_GAP: float = 0.08  # IR-140: converted specials take off / blast this far apart (smaller when the 3.0 s cap needs it)
const PROJECTILE: float = 0.25 * PACE_FACTOR    # IR-139: a Jade Orb's glowing ball flies this long
const PROJECTILE_GAP: float = 0.03   # IR-139: the balls of a plain Orb launch this far apart ...
const PROJECTILE_SPREAD: float = 0.20   # ... over at most this long
const CONVERT_SPREAD: float = 0.05   # IR-139: the balls of an Orb + special all launch within this long
const ORB_FLIGHT: float = 0.22 * PACE_FACTOR    # IR-219 (3) PROVISIONAL OQ-306 (e): a PLAIN Orb's ball flies this long (IR-139 had 0.25 s; Orb + special and Orb + Orb keep 0.25 s)
const ORB_SPREAD: float = 0.15    # IR-219 (3): a plain Orb launches all its balls within this long (IR-139 had 0.20 s)
const ORB_ARM: float = 0.04       # IR-220 (1): in a swapped Orb combo the Orb shows its glow this long (under IR-170's 0.05 s) before its first ball, ring or wave
const CRANE_LIFT_RISE: float = 0.55   # IR-218 (3): a lifted Crane copy hovers this far (cells) above the cell it left, so a piece that falls in stays seen
const CRANE_LIFT_TIME: float = 0.12   # ... and takes this long to rise
const GROW_FROM: float = 0.4      # IR-187: a new special appears at this size ...
const GROW_TIME: float = 0.35 * PACE_FACTOR      # ... and grows to full size in this long (one ease-out tween)
const GLIDE_FADE: Dictionary = {"start": 0.10, "duration": 0.05, "scale_to": 0.6, "alpha_to": 0.0}   # IR-187 (3), OQ-313 (c) PROVISIONAL
const GROW_PEAK: float = 1.03      # the one small overshoot on the way
const GROW_PEAK_MAX: float = 1.04  # IR-166 (1): never more than 4%
const GLIDE_TIME: float = 0.15 * PACE_FACTOR     # IR-187: the other pieces of the match glide into the special's cell this fast
const MADE_FALL_WAIT: float = 0.0   # a made special that has to fall starts at t0 with the pieces above it (IR-233: a longer wait left the cell below it empty over 0.25 s)
const QUIET_TIME: float = 0.5      # IR-187: no pulse, squash or bounce on a new special for this long
const POP_IN: float = 0.35 * PACE_FACTOR        # IR-140 / IR-187: a converted special grows for this long after its ball lands (GROW_TIME)
const SWELL: float = 0.10         # IR-140: a converted Firecracker swells before its blast
const SWELL_SCALE: float = 1.25
const SPIN: float = 0.4           # IR-141: Rocket + Firecracker spin
const BEAM_TIME: float = 0.35 * PACE_FACTOR     # IR-141: each of its lines reaches the edge in this long
const KNOCK: float = 0.10         # IR-144: one step of the Crane knock wave
const KNOCK_MAX: float = 0.8
const HOP: float = 0.12           # IR-142 / IR-331: a hit special fires (or a Rocket is set off) this long after the contact
const BOUNCE_OUT: float = 0.15    # IR-331: a touched special bounces away from the source in this long ...
const BOUNCE_BACK: float = 0.2    # ... and comes back in this long
const BOUNCE_DISTANCE: float = 0.2     # IR-331: 15 to 25 percent of a cell (middle)
const BOUNCE_OVERSHOOT: float = 0.04   # IR-331: one small overshoot past the resting cell (at most 0.05 cell)
const ORB_WHIRL_TIME: float = 1.35     # IR-332: Orb + Orb circle each other for three rounds (owner asked 1.2 to 1.5 s)
const ORB_WHIRL_ROUNDS: int = 3
const THUD: float = 0.18          # IR-152: the Crane landing thud
const CARRY_SCALE: float = 0.45   # IR-163: a Crane carries its Rocket or Firecracker at this share of the Crane size
const CARRY_GROW: float = 0.10    # IR-163: ... and the item grows to full size in this long when its fire step starts
const FINALE_FALL: float = 0.6    # IR-109: falls and refills inside the finale run at this share of their normal time (fast fires)
const DEBRIS_BURST_CAP: int = 12      # IR-244 (OQ-324 defaults): one debris burst throws at most this many particles ...
const DEBRIS_SECOND_CAP: int = 150    # ... any one second at most this many (the move budget below keeps every move far under it) ...
const DEBRIS_LIFE_MAX: float = 0.5    # ... and each particle lives at most this long (seconds)
const DEBRIS_MOVE_BUDGET: int = 36    # all the bursts of one move share this many particles (3 x the burst cap)
const PUFF_MOVE_CAP: int = 12         # IR-294: the dust of a whole move: at most this many puffs ...
const LANTERN_HOLD_TAIL: float = 0.0  # IR-296: a piece may start this long before the float has finished (it is still over its first quarter-cell, so the two never overlap by more than a quarter)
const PUFF_FRAME_CAP: int = 3         # ... at most this many new in one frame ...
const PUFF_BURST_GAP: float = 0.03    # ... and the bursts of different tiles start at least this far apart
const FINALE_SHAKE: float = 0.30  # IR-166: the only two shakes: the win finale and Jade Orb + Jade Orb
const ORB_ORB_SHAKE: float = 0.25
const SHAKE_PX: float = 3.0
const IDLE_PULSE: Dictionary = {"max_scale": 1.03, "period": 1.6}   # IR-166: a waiting converted special breathes this gently
const SKIP_AFTER: float = 1.5     # IR-154: the Skip button shows for any plan longer than this
## IR-171: the least a step may be squeezed to (seconds), in ONE place. A "fire" step uses its name as the key, any other step its type.
const STEP_FLOORS: Dictionary = {"default": 0.12, "orb_whirl": ORB_WHIRL_TIME, "wait": 0.05, "crane_react": 0.35 * PACE_FACTOR, "crane_takeoff": 0.40 * PACE_FACTOR, "snap": 0.0}
## IR-147: what happens when a fallen piece lands (the view reads these; JuiceCurves.land_offset is the same curve).
const LAND: Dictionary = {"squash": [1.07, 0.93], "squash_time": 0.04, "return_time": 0.07, "return_ease": "back", "overshoot": 0.025, "settle_time": 0.12}   # v2-1
const LAND_V1: Dictionary = {"squash": [1.12, 0.88], "squash_time": 0.06, "return_time": 0.10, "return_ease": "back", "overshoot": 0.04, "settle_time": 0.12}
## The landing numbers in use (LAND with the v2-1 experiment on, LAND_V1 off).
static func land_dict() -> Dictionary:
	return (LAND if JuiceCurves.LANDING_V2 else LAND_V1).duplicate(true)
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
## special_bounce, crane_react, crane_thud (all with an absolute "at").
## `allies_freed_before` = pangolins already freed in this attempt (IR-122: they say "Thank you!" and "Yay!" in turn).
static func build(events: Array[BoardEvent], before: Dictionary, after: BoardModel, allies_freed_before: int = 0, pangolin_bubble: bool = true) -> Array[Dictionary]:
	FinaleStages.limit = FinaleStages.MAX_STAGES
	var steps: Array[Dictionary] = _build_once(events, before, after, allies_freed_before, pangolin_bubble)
	while FinaleStages.limit > 1 and _is_staged_finale(steps):   # a finale whose stages do not fit the 6 s cap (a long move before it) gets fewer stages (the cap is a rule)
		var probe: Array[Dictionary] = []
		for s in steps:
			probe.append(s.duplicate(true))
		retime_finale(probe)
		if total_duration(probe) <= FinalePlan.CAP - 0.02:
			break
		FinaleStages.limit = FinaleStages.limit / 2
		steps = _build_once(events, before, after, allies_freed_before, pangolin_bubble)
	FinaleStages.limit = FinaleStages.MAX_STAGES
	return steps


static func _is_staged_finale(steps: Array[Dictionary]) -> bool:
	var fires: int = 0
	for s in steps:
		if String(s.type) == "fire" and s.has("finale_index"):
			fires += 1
	return fires > 1


static func _build_once(events: Array[BoardEvent], before: Dictionary, after: BoardModel, allies_freed_before: int, pangolin_bubble: bool) -> Array[Dictionary]:
	events = FinaleStages.stage(events, before, after.width, after.height)   # IR-241: a win finale gets a fall stage after each Rocket (the plan only; the logic's list is not touched)
	var new_pieces: Dictionary = new_piece_looks(events, before, after)
	_no_unknown_looks(new_pieces, after)   # IR-334: the plan never carries the grey "?"
	var steps: Array[Dictionary] = []
	# Chained specials stay drawn until they fire. `looks` follows what is at each cell (only to spot specials),
	# `ghosts` = cells holding a lifted special that has not fired yet, `lift_next` = lifted by the match just before.
	var looks: Dictionary = before.duplicate()
	var ghosts: Dictionary = {}
	var made_cells: Dictionary = {}          # IR-354: cells that hold a special made in this move (it keeps its growth and its short glow before it is set off)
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
	var last_cart_free: int = -1             # IR-214: index of the latest cart_free step (the roll-off follows it)
	var pillar_rects: Dictionary = {}        # IR-201: top-left cell -> footprint of a pillar that was hit (the collapse needs its size)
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
				var swap_step: Dictionary = {"type": "swap", "from": e.cells[0], "to": e.cells[1], "duration": SWAP, "ease": "back", "overshoot": 0.10}
				_mark_swap(swap_step, events, i, looks, combo_swap)   # IR-218 / IR-219: which swapped pictures lift (Cranes) or glow (Orbs)
				steps.append(swap_step)
			"invalid_swap":
				steps.append({"type": "invalid_swap", "from": e.cells[0], "to": e.cells[1], "duration": INVALID_SWAP, "ease": "back", "overshoot": 0.10})
			"match":
				for c in e.cells:
					if looks.has(c) and BoardModel.SPECIAL_KINDS.has(String(looks[c].get("kind", ""))):
						lift_next.append(c)   # a special in a match is lifted, not cleared (IR-50); it fires later
					looks.erase(c)
			"clear":
				var lifted: Array[Vector2i] = lift_next.duplicate()
				var last_fire_cell_before_clear: Vector2i = last_fire_cell
				lift_next.clear()
				var hitter: int = _hitting_fire(steps, last_fire_step) if orb_first < 0 else -1
				var mossy: Dictionary = _overlay_hits(events, i)   # a piece under moss is not set off by this hit (IR-52)
				var orb_cells: Array[Vector2i] = []   # IR-220: Jade Orbs this clear takes (an Orb + Orb wave keeps them until its last pop)
				for c in e.cells:
					var kind: String = String(looks[c].get("kind", "")) if looks.has(c) else ""
					if kind == "orb":
						orb_cells.append(c)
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
				# IR-188: a tapped Firecracker or Jade Orb stays on its cell and pops WITH the pieces it clears, so its cell is refilled when they are gone
				if orb_first < 0 and last_fire_step >= 0 and last_fire_step < steps.size() and String(steps[last_fire_step].type) == "fire" and ["blast", "orb_fire"].has(String(steps[last_fire_step].get("name", ""))):
					var fired_cell: Vector2i = steps[last_fire_step].cell
					if e.cells.has(fired_cell) and not lifted.has(fired_cell):
						steps[last_fire_step]["popped_by_clear"] = true
				last_fire_cell = NO_CELL
				last_clear_step = steps.size()
				if wave_origin != NO_CELL:
					steps.append(wave_step(wave_origin, e.cells, orb_cells, Vector2((after.width - 1) / 2.0, (after.height - 1) / 2.0)))   # IR-129 / IR-349: the Orb + Orb clear is an outward blast
					for extra in wave_extra:
						_add_wave_ball(steps[steps.size() - 1], extra)
					wave_extra.clear()
					wave_index = steps.size() - 1
					steps.append({"type": "orb_blast", "centre": steps[wave_index].centre, "duration": float(steps[wave_index].stagger) + BLAST_THROW, "stagger": float(steps[wave_index].stagger), "orbs": orb_cells.duplicate(),
						"with": wave_index, "offset": 0.0, "blocks": false, "lead": 0.0})   # IR-349: the shock ring from the board centre; the pieces themselves are thrown by the wave step
					steps.append({"type": "shake", "source": "orb_orb", "duration": ORB_ORB_SHAKE, "px": SHAKE_PX, "with": wave_index, "blocks": false, "lead": 0.0})   # IR-166: one of the two shakes
					wave_origin = NO_CELL
				else:
					var clear_step: Dictionary = {"type": "clear", "cells": e.cells.duplicate(), "lifted": lifted, "duration": CLEAR}
					if hitter >= 0 and bool(steps[hitter].get("rr", false)) and hitter + 1 < steps.size():
						clear_step["fired"] = [steps[hitter].cell, steps[hitter + 1].cell]   # IR-371: the two Rockets leave with their own beams, they do not pop
					var own: Vector2i = last_fire_cell_before_clear
					if own != NO_CELL and ghosts.has(own) and not bool(ghosts[own]) and e.cells.has(own) and not lifted.has(own):
						lifted.append(own)   # IR-181: a set-off special that has fired is already gone from its cell; its own clear is no hit on it (a no-op)
					# IR-132: the clear of a Crane's own cell right after its take-off plays at the take-off (the piece is already gone)
					var own_cell: bool = takeoff_open >= 0 and e.cells.size() == 1 and e.cells[0] == (steps[takeoff_open].get("from", NO_CELL) as Vector2i)
					# IR-164: the special a Crane picks up leaves its cell in the take-off frame too (it used to stay until the flight ended)
					var pick_up: bool = takeoff_open >= 0 and e.cells.size() == 1 and not own_cell and String(steps[takeoff_open].get("carried", "none")) != "none" and not steps[takeoff_open].has("pick_up")
					if own_cell or pick_up:
						clear_step["with"] = takeoff_open
						clear_step["skip_pop"] = true
						if own_cell:
							clear_step["lifted"] = e.cells.duplicate()   # IR-181: the Crane is not "cleared" (no hit effect); its take-off already took the picture
							clear_step["duration"] = FALL_GAP   # nothing pops: the take-off took the picture, so the cell is free at once
						if pick_up:
							steps[takeoff_open]["pick_up"] = e.cells[0]
					else:
						clear_step["scale_keys"] = JuiceCurves.POP_KEYS.duplicate(true)   # IR-146: dip, grow to 120%, shrink to nothing
						if not pop_plan.is_empty():
							_attach_delays(clear_step, pop_plan, after)   # IR-139 / IR-141: each piece pops when its ball / beam arrives
							pop_plan = {}
						elif hitter >= 0 and String(steps[hitter].get("name", "")) == "rocket_fire" and steps[hitter].has("beam") and not clear_step.has("with"):
							_attach_beam_delays(clear_step, steps[hitter], hitter, steps[hitter + 1] if bool(steps[hitter].get("rr", false)) and hitter + 1 < steps.size() else {})   # IR-180: each piece pops as the beam passes it
					steps.append(clear_step)
			"special_created":
				looks[e.cell] = {"kind": e.kind, "color": e.color, "item": ""}
				made_cells[e.cell] = true
				if bool(e.data.get("finale", false)):
					steps.append({"type": "wait", "duration": FINALE_GAP, "hold": true, "hold_rule": "IR-109"})   # WAIT-OK IR-109 the finale appearances are 0.05 s apart
				var look: Dictionary = {"kind": e.kind, "color": e.color, "item": ""}
				var made: Dictionary = {"type": "special", "cell": e.cell, "look": look, "duration": SPECIAL}
				if bool(e.data.get("finale", false)):
					made["finale"] = true   # IR-109: retime_finale spaces these out
					made["finale_index"] = int(e.data.get("finale_index", 0))
				else:
					_grow_with_clear(steps, made)   # IR-187: it grows while the match's pieces glide in
				steps.append(made)
				if made.has("grow"):
					steps.append({"type": "spark", "cell": e.cell, "duration": GROW_TIME, "art": "fx_spark", "blocks": false, "lead": 0.0, "with": int(made.with), "offset": 0.0})
			"fall":
				var fall_moves: Array = e.data.get("moves", []) as Array
				apply_fall(looks, fall_moves)
				apply_fall(made_cells, fall_moves)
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
					_hold_for_ghost(steps, ghosts, e.cell, "IR-140", made_cells.has(e.cell))
				last_fire_step = steps.size()
				var size: int = 5 if last_combo == "firecracker_firecracker" else 3   # IR-108: only the double Firecracker is 5x5
				last_combo = ""
				steps.append({"type": "fire", "name": e.type, "cell": e.cell, "cells": e.cells.duplicate(), "size": size, "duration": BLAST})
				steps.append(_debris_step(blast_particles(e.cell, size), steps.size() - 1))   # IR-133: sparks thrown by the blast
			"hit":
				var hit_step: Dictionary = {"type": "hit", "cell": e.cell, "layer": String(e.data.get("layer", "")),
					"id": String(e.data.get("id", "")), "hp": int(e.data.get("hp", 0)), "duration": HIT}
				if String(hit_step.layer) == "content" and e.data.has("rect"):
					hit_step["rect"] = e.data.rect   # IR-222: the footprint, so the effect starts at its earliest covered cell
					pillar_rects[e.cell] = e.data.rect
				if hit_step.id == "OB06" and String(hit_step.layer) == "content":
					var footprint: Rect2i = e.data.get("rect", Rect2i(e.cell, Vector2i(1, 1)))
					pillar_rects[e.cell] = footprint
					if int(hit_step.hp) > 0:   # IR-201: still standing: its next crack picture and ONE burst of rock chunks over its footprint
						hit_step["stage"] = ObstacleTheme.pillar_stage(int(hit_step.hp), int(e.data.get("hp_start", int(hit_step.hp))))
						hit_step["burst"] = {"art": "fx_break_rock", "cell": footprint.position, "cells": rect_cells(footprint)}
				_play_inside_landing(hit_step, landing_chain, chain_offset)
				if landing_chain >= 0:
					chain_offset += HIT * 0.5   # the break follows the flash closely, so both end inside the 0.15 s landing
				steps.append(hit_step)
			"obstacle_cleared":
				var cleared_id: String = String(e.data.get("id", ""))
				var gone_step: Dictionary = {"type": "obstacle_cleared", "cell": e.cell, "id": cleared_id, "duration": OBSTACLE_GONE}
				if cleared_id != "OB06" and pillar_rects.has(e.cell):
					gone_step["rect"] = pillar_rects[e.cell]   # IR-222: the footprint
				if cleared_id == "OB06":   # IR-201: the column breaks apart top block first; it never holds up the fall after it
					var cleared_rect: Rect2i = pillar_rects.get(e.cell, Rect2i(e.cell, Vector2i(1, 2)))
					gone_step["rect"] = cleared_rect
					gone_step["collapse"] = collapse_pieces(cleared_rect)
					gone_step["duration"] = float(gone_step.collapse[-1].end)
					gone_step["blocks"] = false
					gone_step["lead"] = OBSTACLE_GONE
				_play_inside_landing(gone_step, landing_chain, chain_offset)
				steps.append(gone_step)
				if cleared_id != "OB07":   # IR-133: chunks of the broken obstacle (a freed pangolin throws none)
					steps.append(_debris_step(chunk_particles(e.cell, cleared_id), steps.size() - 1))
				if cleared_id == "OB07":
					steps.append(_ally_step(e.cell, steps.size() - 1, pangolin_bubble and allies_freed_before + allies == 0, after.width))
					allies += 1
			"cart_piece_freed":   # IR-214: a piece flies out of its compartment with a sparkle; it plays with the pop that freed it and never blocks
				var free_step: Dictionary = _cart_free_step(e)
				if last_clear_step >= 0:
					free_step["with"] = last_clear_step
				last_cart_free = steps.size()
				steps.append(free_step)
			"cart_done":   # IR-214: the open cart rolls off after the last piece flew out; it never holds up the fall (lead 0)
				var roll_step: Dictionary = _cart_roll_step(e, after.width)
				if last_cart_free >= 0:
					roll_step["with"] = last_cart_free
					roll_step["offset"] = CART_FREE_SPAN * 0.5
				steps.append(roll_step)
			"lantern_lit":
				var lit_step: Dictionary = _light_up_step("OB08", e)
				var merged: int = _lantern_hit_before(steps, e.cell)
				if merged >= 0 and not steps[merged].has("with") and not steps[merged].has("at"):
					# IR-271: the match that took the last screen hit also lights it: one fade, old picture to `lit`, no `open` frame. It starts with the hit.
					lit_step["merged_hit"] = merged
					steps[merged]["lit_next"] = true   # the view leaves the lantern alone at this hit: the light-up fades it from its old picture
					lit_step["with"] = merged
					lit_step["offset"] = 0.0
				elif last_clear_step >= 0 and not steps[last_clear_step].has("at") and steps[last_clear_step].get("blocks", true):
					lit_step["with"] = last_clear_step   # IR-296 / IR-287: a lantern with no hit step of its own is lit by the clear of its match: it starts with the pop, so the float and the fall behind it are not late
					lit_step["offset"] = 0.0
				steps.append(lit_step)
			"bump":
				# IR-144 (one knock): the dragged special lunges toward the first special it bumps (step 0), then every bumped special hops away (step 1).
				# The event lists [L, the bumped cell]; there is never a step 2 (no carry).
				if knock_first < 0:
					knock_first = steps.size()
					steps.append(_knock_step(e.cells[0], e.cells[1], 0))
				steps.append(_knock_step(e.cells[1], e.cells[0], 1))
			"booster":   # IR-226: the icon announcement, the four effect pictures and the contact frame; the steps after it start from there
				var booster_step: Dictionary = BoosterPlan.make(e, after.width, after.height)
				if not booster_step.is_empty():
					steps.append(booster_step)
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
				if _overlay_survives(events, e.cell):
					continue   # IR-186: goo or moss that survives the hit shows no dew
				var dew: Dictionary = {"type": "dew_given", "cell": e.cell, "source": source, "duration": DEW}
				var dew_with: int = last_clear_step if source == "match" else _special_partner(last_fire_step, last_clear_step)
				if dew_with >= 0:
					dew["with"] = dew_with
				steps.append(dew)
			"gourd_opened":
				var gourd: Dictionary = {"type": "gourd_opened", "cell": e.cell, "duration": GOURD_OPEN,
					"burst": {"cell": e.cell, "duration": GOURD_BURST}}   # IR-203: a water burst, once per gourd, before its dew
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
							_hold_for_ghost(steps, ghosts, e.cell, "IR-151" if e.type == "crane_takeoff" else "IR-140", e.type == "crane_takeoff" or made_cells.has(e.cell))
					var cells: Array[Vector2i] = e.cells.duplicate()
					if cells.is_empty() and e.cell != Vector2i(-1, -1):
						cells.append(e.cell)
					var fire: Dictionary = {"type": "fire", "name": e.type, "cell": e.cell, "cells": cells, "duration": FIRE}
					if combo_swap and (e.type == "combo" or e.type == "orb_fire"):
						fire["duration"] = ORB_ARM if e.type == "orb_fire" or String(e.data.get("name", "")).begins_with("orb") else 0.0   # IR-170: no flash before a combo: its first motion starts within 0.05 s (IR-220 (1): after the Orb's glow)
						fire["no_flash"] = true
					if e.type == "crane_target":
						fire["duration"] = CRANE_TARGET
					elif e.type == "rocket_fire":
						fire["direction"] = "row" if e.kind == "rocket_row" else "column"   # IR-108: which way the mark travels
						fire["duration"] = ROCKET_FIRE
						fire["travel"] = ROCKET_FIRE   # IR-140: how long the two marks take to reach the line's ends
						if e.data.has("finale_index"):
							fire["finale_index"] = int(e.data.finale_index)   # IR-183: a finale Rocket (all of them fire in one frame)
						var anchor: Vector2i = e.cell
						if String(e.data.get("launch", "")) == "edge":   # IR-16 / IR-162: no plain piece was left, the Rocket pops in outside the board
							var line: int = int(e.data.get("line", 0))
							anchor = Vector2i(0, line) if e.kind == "rocket_row" else Vector2i(line, 0)
							fire["launch"] = "edge"
							fire["line"] = line
							steps.append({"type": "wait", "duration": FINALE_GAP, "hold": true, "hold_rule": "IR-109"})   # WAIT-OK IR-109 the finale appearances are 0.05 s apart
							var edge_special: Dictionary = _edge_special(e.kind, line)
							edge_special["finale_index"] = int(e.data.get("finale_index", 0))
							steps.append(edge_special)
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
						if crane_pair and (takeoffs == 1 or takeoffs == 2):
							fire["extra_crane"] = true   # IR-289: the 2nd and 3rd combo flight of Crane + Crane leave from the extra Cranes the plan draws on the swap cell (no fall is undone for them)
						takeoffs += 1
					elif e.type == "crane_landing":
						fire["target"] = crane_target
						landings.append(steps.size())
						landing_chain = steps.size()
						chain_offset = 0.0
					elif e.type == "combo" and String(e.data.get("name", "")) == "orb_orb":
						if last_swap.size() == 2:
							steps.append(orb_whirl_step(last_swap[0], last_swap[1]))   # IR-332: the two Orbs circle each other for three rounds, then the wave
						wave_origin = e.cell   # IR-129: only the Orb's cell flashes; the wave does the rest
						fire["cells"] = [e.cell] as Array[Vector2i]
						fire["duration"] = ORB_ARM if combo_swap else ORB_PACE
					last_fire_step = steps.size()
					steps.append(fire)
					if e.type == "crane_takeoff" and crane_pair and (takeoffs == 1 or takeoffs == 2):   # IR-187 / IR-289: Crane + Crane's two extra Cranes grow on the swap cell, one after the other, while the flights before them are in the air
						steps.append({"type": "special", "cell": e.cell, "look": {"kind": "crane", "color": "", "item": ""}, "duration": GROW_TIME, "with": steps.size() - 1, "offset": 0.05,
							"blocks": false, "lead": 0.0, "extra": true, "grow": {"from": GROW_FROM, "duration": GROW_TIME, "peak": GROW_PEAK}, "quiet_until": QUIET_TIME})
					if e.type == "orb_fire" and String(e.data.get("converts_to", "")) == "crane":
						orb_first = steps.size() - 1
						orb_kind = "crane"
						pop_plan = _add_convert(steps, e.cells, ["crane"], orb_first, e.cell, converted)
						fire["dissolve_at"] = _last_launch(steps[steps.size() - 2])   # IR-220 (3): the Orb dissolves when its last ball has launched
					elif e.type == "orb_fire":
						pop_plan = _add_projectiles(fire, e.cell, e.cells, steps.size() - 1)   # IR-139: a ball to each target
						if not pop_plan.is_empty():
							fire["dissolve_at"] = float(pop_plan.tail)   # IR-219 (6): the Orb dissolves when its last ball has landed
					elif e.type == "combo":
						last_combo = String(e.data.get("name", ""))
						if last_combo == "rocket_rocket" and last_swap.size() == 2:
							_add_rocket_rocket_beams(steps, e.cell, last_swap[0] if last_swap[1] == e.cell else last_swap[1], e.cells, after)
							last_fire_step = steps.size() - 2   # the first beam: the clear that follows pops with it (IR-180, both beams: _attach_beam_delays)
						elif last_combo == "orb_rocket" or last_combo == "orb_firecracker":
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
	_cap_debris(steps)
	if orb_first >= 0 and orb_kind == "rocket":
		_schedule_combo(steps, orb_first, "rocket_fire")
	elif orb_first >= 0 and orb_kind == "firecracker":
		_schedule_combo(steps, orb_first, "blast")
	elif (orb_first >= 0 and orb_kind == "crane") or crane_pair or takeoffs >= 2:   # IR-151: Cranes set off together fly together
		_schedule_combo(steps, maxi(orb_first, 0), "crane")
	_add_bounce_layer(steps, hops, reacts, landings, after)
	_place_dew(steps)
	_mark_landings(steps)
	_add_carry_grow(steps)
	BoosterPlan.link(steps)
	_link_finale_fires(steps)
	_merge_round_clears(steps)
	_stagger_falls(steps)
	_early_refills(steps)
	_refill_with_wave(steps)
	_cover_beam_pops(steps)
	_time_hits(steps)
	FallFlow.crane_slots(steps)   # IR-233: the columns of a Crane's vacated slot move at the take-off
	FallFlow.apply(steps)   # IR-231: the gravity passes of one stage are one overlapping flow
	FallFlow.finish_slots(steps)
	_column_waits_for_takeoff(steps)   # IR-353 (1)
	_hold_for_waiting_slots(steps)   # IR-355 (3)
	_hold_falls_for_stage_clears(steps)
	PlanTiming.settle_set_offs(steps)
	PlanTiming.settle_rocket_waits(steps)   # IR-169 (7): a set-off Rocket waits for a piece still falling in its beam
	PlanTiming.settle_contacts(steps)
	_finish_waiting(steps)
	steps.append({"type": "sync", "duration": 0.0, "grid": BoardSnapshot.piece_grid(after), "before": before, "voids": _void_cells(after)})   # IR-164: PictureTimeline replays the plan from `before`
	_hold_sync(steps)
	if combo_swap:
		_mark_first_motion(steps)
	_finish_timing(steps)
	_nudge_to_pops(steps)
	_hold_lantern_cells(steps)   # IR-296: the lantern lifts before a piece comes into its cell
	PlanTiming.stamp_cause_done(steps)   # the nudge may have lengthened a fall: the cause of the next step is complete when it is
	_parallel_crane_target(steps)   # IR-353
	_blast_with_its_clear(steps)   # IR-354 (4)
	_landing_blast_pops(steps)   # IR-387 / IR-381: the carried Firecracker's 3x3 pops in the frame its blast goes off
	_relink_landings(steps)   # IR-189
	PlanTiming.settle_set_offs(steps)   # the blast fall may now end later: the next set-off special still waits for it
	PlanTiming.stamp_cause_done(steps)   # IR-189: the explosion and its 3x3 moved
	_final_cap(steps)
	_early_top_spawns(steps)
	_stagger_fades(steps)
	_late_cart_roll(steps)
	_early_after_pops(steps)
	_pin_thuds(steps)
	PlanTiming.settle_rocket_waits(steps)   # IR-169 (7): the last passes may have moved a landing: the wait is read once more on the final plan
	PlanTiming.stamp_cause_done(steps)
	FallJoin.apply(steps)   # IR-385: chained falls of one piece are one continuous fall
	if not _has_finale(steps):
		StillGaps.close(steps)   # IR-391: no stretch over 0.25 s with nothing moving (a finale is closed at the end of retime_finale)
	_remake_pop_spans(steps)   # IR-391: the spans follow the final times
	if true:
		_space_debris(steps)
	FallJoin.stamp(steps)   # IR-385: the planned start of every fall, for the view
	return steps


## IR-218 / IR-219 / IR-220: marks on a swap step, read by the board view and PictureTimeline (looks only, no rule).
## "lift" = swapped Cranes (the cell AFTER the swap) that take off later from that cell: when the slide ends the picture becomes a lifted copy
## that hovers CRANE_LIFT_RISE above its cell, so the logic emptying the cell (a piece falls in) never removes it.
## "arm" = swapped Jade Orbs that fire or start a combo: they glow from the first frame of the swap.
static func _mark_swap(swap_step: Dictionary, events: Array[BoardEvent], index: int, looks: Dictionary, combo_swap: bool) -> void:
	var lift: Array[Vector2i] = []
	var arm: Array[Vector2i] = []
	for c in [swap_step.from, swap_step.to]:
		var kind: String = String((looks.get(c, {}) as Dictionary).get("kind", ""))
		if not BoardModel.SPECIAL_KINDS.has(kind):
			continue
		for j in range(index + 1, events.size()):
			var later: BoardEvent = events[j]
			var fires: String = {"crane": "crane_takeoff", "rocket_row": "rocket_fire", "rocket_col": "rocket_fire", "firecracker": "blast"}.get(kind, "")
			if fires != "" and later.type == fires and later.cell == c:   # IR-218 / IR-221: a swapped special that fires from this cell later
				lift.append(c)
				break
			if kind == "orb" and (later.type == "orb_fire" or later.type == "combo") and (later.cell == c or combo_swap):
				arm.append(c)
				break
	if not lift.is_empty():
		swap_step["lift"] = lift
	if not arm.is_empty():
		swap_step["arm"] = arm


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
		if (String(steps[i].type) == "special" and bool(steps[i].get("finale", false))) or steps[i].has("finale_index"):
			cut = i - 1 if i > 0 and String(steps[i - 1].type) == "wait" and not bool(steps[i - 1].get("kept", false)) else i
			break
	var move: Array[Dictionary] = steps.slice(0, cut)
	PlanTiming.name_links(move)
	PlanTiming.cap_links(move, STEP_FLOORS)
	FallFlow.keep_order(move)
	PlanTiming.drop_slow_links(move)
	var cap: float = MOVE_PLAN_CAP - 1.0 * FALL_GAP   # three frames of room: _nudge_to_pops and the sync hold may grow a step after the squeeze, the move stays within 2.5 s
	for ms in move:
		if String(ms.type) == "convert" or String(ms.type) == "wave":
			cap = PlanTiming.MOVE_CAP - FALL_GAP   # an Orb combo plays its own long, fixed sequence (IR-139, IR-140, IR-142): it keeps IR-171's 3.0 s
			break
	cap += whirl_seconds(move)   # IR-332: the Orb + Orb whirl is a named hold outside the cap (its floor keeps it whole)
	var done: Array[Dictionary] = compress_plan(move, cap)
	PlanTiming.drop_slow_links(done)   # squeezing against the floors can lengthen a link a little: such a step no longer follows directly
	FallFlow.keep_order(done)   # IR-231: the squeeze scaled each pass by its own factor: the passes of a stage start in order again
	for i in range(done.size()):
		steps[i] = done[i]
	PlanTiming.stamp_cause_done(steps)


## IR-171: a plan over `cap` seconds has every length and start offset multiplied by cap / T, except steps at their floor; what cannot finish
## by `cap` becomes an instant snap at `cap`, in plan order. Nothing is dropped or merged. Returns a new list.
static func compress_plan(steps: Array[Dictionary], cap: float = PlanTiming.MOVE_CAP, floors: Dictionary = STEP_FLOORS) -> Array[Dictionary]:
	return PlanTiming.compress(steps, cap, floors)


## Every cell of a footprint, reading order.
static func rect_cells(r: Rect2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			out.append(Vector2i(x, y))
	return out


## IR-201: the blocks of a collapsing pillar, top block first (left block of a sideways one): one per cell along its long side,
## at least 2. Each is {"index", "start", "end"} in seconds from the step's start; none ends after COLLAPSE_MAX.
static func collapse_pieces(r: Rect2i) -> Array[Dictionary]:
	var n: int = maxi(maxi(r.size.x, r.size.y), 2)
	var gap: float = minf(COLLAPSE_GAP, (COLLAPSE_MAX - COLLAPSE_PIECE) / float(n))
	var out: Array[Dictionary] = []
	for i in range(n):
		out.append({"index": i, "start": gap * i, "end": gap * i + COLLAPSE_PIECE})
	return out


## IR-214: one freed piece: it leaves its compartment (the cell of the footprint it sat in) with a sparkle. Presentation only.
static func _cart_free_step(e: BoardEvent) -> Dictionary:
	var slot: int = int(e.data.get("compartment", 0))
	return {"type": "cart_free", "id": "OB05", "cell": e.cell, "slot": slot, "color": String(e.data.get("color", "")),
		"from_cell": e.cell + Vector2i(slot % 2, slot / 2), "sparkle": true, "duration": CART_FREE_SPAN, "blocks": false, "lead": 0.0}


## IR-214: the finished cart rolls to the nearer side edge of the board (the left on a tie), as the pangolin does. It never blocks.
static func _cart_roll_step(e: BoardEvent, board_width: int) -> Dictionary:
	var cells: Array[Vector2i] = e.cells.duplicate()
	if cells.is_empty():
		for k in range(4):
			cells.append(e.cell + Vector2i(k % 2, k / 2))
	var left: bool = 2 * e.cell.x + 1 <= board_width - 1   # the footprint is 2 wide: its middle is e.cell.x + 1
	return {"type": "cart_roll_off", "id": "OB05", "cell": e.cell, "cells": cells, "key": "CART_open", "roll_to": "left" if left else "right",
		"duration": CART_ROLL_SPAN, "beats": CartView.beats(), "blocks": false, "lead": 0.0}


## IR-273: a lit lantern fades from its last picture to `lit` in LANTERN_FADE, then that picture floats up about one cell and fades out
## (LANTERN_FLOAT). It never blocks and is left out of the plan length (like debris): the next step starts when the old plain
## "obstacle_cleared" step would have ended (`lead`).
static func _light_up_step(id: String, e: BoardEvent) -> Dictionary:
	var cells: Array[Vector2i] = e.cells.duplicate()
	if cells.is_empty():
		cells.append(e.cell)
	return {"type": "light_up", "id": id, "cell": e.cell, "cells": cells, "color": e.color, "key": ObstacleTheme.lantern_key(e.color, "lit"), "duration": LANTERN_FADE + LANTERN_FLOAT, "fade": LANTERN_FADE,
		"float": {"start": LANTERN_FADE, "duration": LANTERN_FLOAT, "rise_cells": LANTERN_RISE, "alpha_from": 1.0, "alpha_to": 1.0},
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
		"projectiles": projectiles, "delays": delays, "pop_in": POP_IN, "blocks": false, "lead": 0.0,
		"offset": float(steps[with_step].get("duration", 0.0)) if bool(steps[with_step].get("no_flash", false)) else 0.0})   # IR-220 (1): the balls leave after the Orb's short glow
	# IR-140: each special then pops in (0.3 s after its ball lands); this step only spans that time, the view draws it with the convert step
	steps.append({"type": "pop_in", "cells": cells.duplicate(), "delays": delays.duplicate(), "duration": last_landing + POP_IN,
		"with": steps.size() - 1, "blocks": false, "lead": 0.0})
	return {"kind": "balls", "fire": with_step, "delays": landing, "tail": float(steps[steps.size() - 2].get("offset", 0.0)) + last_launch}   # the Orb and its partner go when the last ball has left (IR-220)


## IR-220 (3): seconds after the combo step starts when the last ball of a convert step has launched.
static func _last_launch(convert_step: Dictionary) -> float:
	var last: float = 0.0
	for p in convert_step.get("projectiles", []):
		last = maxf(last, float(p.start))
	return float(convert_step.get("offset", 0.0)) + last


## IR-139: the balls of a plain Jade Orb (Orb + piece, a set-off Orb, Hoof Tap): one per target, on the fire step itself.
## Launches are PROJECTILE_GAP apart (closer when there are many), all within PROJECTILE_SPREAD. Returns the pop plan.
static func _add_projectiles(fire: Dictionary, origin: Vector2i, cells: Array[Vector2i], fire_index: int) -> Dictionary:
	var order: Array[Vector2i] = cells.duplicate()
	order.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:   # IR-219 (4): nearest first; a tie: the lowest (larger y), then the left-most
		var da: float = Vector2(a - origin).length()
		var db: float = Vector2(b - origin).length()
		if absf(da - db) > 0.0001:
			return da < db
		if a.y != b.y:
			return a.y > b.y
		return a.x < b.x)
	var gap: float = minf(PROJECTILE_GAP, ORB_SPREAD / float(maxi(order.size() - 1, 1)))
	var pulse: float = FIRE   # IR-219 (2): the step starts with the 0.15 s pulse; the first ball leaves after it
	var projectiles: Array[Dictionary] = []
	var landing: Dictionary = {}
	var last_landing: float = pulse
	for k in range(order.size()):
		var launch: float = pulse + float(k) * gap
		projectiles.append(_projectile(origin, order[k], launch, ORB_FLIGHT))
		landing[order[k]] = launch + ORB_FLIGHT
		last_landing = launch + ORB_FLIGHT
	fire["projectiles"] = projectiles
	if order.is_empty():
		return {}
	# IR-219 (5): each target pops at its own ball's landing; (6) the Orb's own picture (no ball) pops when the last ball has landed
	return {"kind": "balls", "fire": fire_index, "delays": landing, "tail": last_landing, "own": true}


## IR-139: one glowing ball: `start` seconds after its step starts, 0.25 s, ease-in, on a slight arc (5 positions, in cells).
static func _projectile(from: Vector2i, to: Vector2i, start: float, flight: float = PROJECTILE) -> Dictionary:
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
	return {"from": from, "to": to, "start": start, "duration": flight, "ease": "in", "path": path}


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
	if not spin and not bool(plan.get("own", false)):   # IR-188: cleared cells of one column pop together (at the last ball's landing), so the column refills in one move; IR-219 (5): a plain Orb's targets pop at their own landing
		var column_last: Dictionary = {}
		for k in range(delays.size()):
			var x: int = (step.cells[k] as Vector2i).x
			column_last[x] = maxf(float(column_last.get(x, 0.0)), delays[k])
		longest = 0.0
		for k in range(delays.size()):
			delays[k] = float(column_last[(step.cells[k] as Vector2i).x])
			longest = maxf(longest, delays[k])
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
		extra.append(_bounce_step(steps, h.cell, String(h.kind), int(h.fire), t, int(h.get("cause", -1))))
	for n in range(reacts.size()):
		var r: Dictionary = reacts[n]
		var t: float = float(contact.reacts[n])
		var take_off: float = starts[int(r.takeoff)]
		var timing: Dictionary = JuiceCurves.react_timing(take_off - t)
		extra.append({"type": "crane_react", "cell": r.cell, "start": t, "hop_px": 12, "hop_time": float(timing.hop_time), "hop_ease": "back",
			"impact_scale": CRANE_IMPACT_SCALE.duplicate(), "crouch_scale": CRANE_CROUCH_SCALE.duplicate(), "flap_scale": [1.0, 1.25, 1.0], "hit_texture": "crane_fly_hit", "flap_time": float(timing.flap_time), "take_off": take_off,
			"duration": float(timing.hop_time) + float(timing.flap_time), "at": t, "blocks": false, "lead": 0.0, "hitter": int(r.fire), "cause": int(r.get("cause", -1)), "takeoff": int(r.takeoff), "knock": true, "contact": t})
		extra.append(_bounce_step(steps, r.cell, "crane", int(r.fire), t, int(r.get("cause", -1))))   # IR-331: the Crane bounces away too, then flies at 0.35 s or later
	if true:
		_add_group_lift(steps, reacts, extra)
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


## IR-289 (28 Dec 2026): a move that sends 2 to 4 Cranes flying (a bump, Crane + Crane, a blast over several) lifts them ALL at one start: every flight gets its own
## `crane_react` step (hop and flap), all starting together, so no Crane stands still on its cell while an earlier Crane's flight plays. The take-offs keep the logic's
## order and the 0.115 s launch gap. A Crane that a beam or blast hit (IR-151) already has its own reaction and is left alone. Orb combos (convert, wave) keep their own show.
static func _add_group_lift(steps: Array[Dictionary], reacts: Array[Dictionary], extra: Array[Dictionary]) -> void:
	var starts: Array[float] = start_times(steps)
	var offs: Array[int] = []
	for i in range(steps.size()):
		var ty: String = String(steps[i].type)
		if ty == "convert" or ty == "wave":
			return
		if ty == "fire" and String(steps[i].get("name", "")) == "crane_takeoff":
			offs.append(i)
	if offs.size() < 2 or offs.size() > 4:
		return
	var first: float = INF
	for i in offs:
		first = minf(first, starts[i])
	var begin: float = maxf(first - PlanTiming.REACT, 0.0)
	var done: Array[int] = []
	for r in reacts:
		done.append(int(r.takeoff))
	for i in offs:
		if done.has(i):
			continue
		var timing: Dictionary = JuiceCurves.react_timing(starts[i] - begin)
		var span: float = float(timing.hop_time) + float(timing.flap_time)
		extra.append({"type": "crane_react", "cell": steps[i].get("from", steps[i].cell), "start": begin, "hop_px": 12, "hop_time": float(timing.hop_time), "hop_ease": "back",
			"impact_scale": CRANE_IMPACT_SCALE.duplicate(), "crouch_scale": CRANE_CROUCH_SCALE.duplicate(), "flap_scale": [1.0, 1.25, 1.0], "hit_texture": "crane_fly_hit", "flap_time": float(timing.flap_time), "take_off": starts[i], "duration": span, "at": begin,
			"blocks": false, "lead": 0.0, "takeoff": i, "group": true, "contact": begin})


## When each waiting (converted) special leaves its cell: a Rocket or Crane at its fire start, a Firecracker when its blast starts.
static func _free_map(steps: Array[Dictionary], starts: Array[float]) -> Dictionary:
	var out: Dictionary = {}
	for i in range(steps.size()):
		var s: Dictionary = steps[i]
		if s.type != "fire" or not bool(s.get("from_slot", false)):
			continue
		var slot: Vector2i = s.from if s.name == "crane_takeoff" else s.cell
		var leave: float = starts[i]   # OQ-311 A: the refill starts when the special starts to leave (a Firecracker at its swell, which takes longer than the piece needs to fall in)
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


## IR-187: scale of a new special `t` seconds after it appears: 0.4 up to a small peak (ease-out, at 80% of the time), then back down to exactly 1.0. One overshoot, no wobble.
static func grow_scale(t: float) -> float:
	var x: float = clampf(t / GROW_TIME, 0.0, 1.0)
	if x >= 1.0:
		return 1.0
	if x <= 0.8:
		return GROW_FROM + (GROW_PEAK - GROW_FROM) * sin(x / 0.8 * PI * 0.5)
	return 1.0 + (GROW_PEAK - 1.0) * 0.5 * (1.0 + cos((x - 0.8) / 0.2 * PI))


## IR-187 (6): the same curve, but a hit at `cut_at` ends the growth in that frame (scale 1.0 from then on).
static func grow_scale_cut(t: float, cut_at: float) -> float:
	return 1.0 if t >= cut_at else grow_scale(t)


## IR-187: where a gliding piece is `t` seconds after it starts, in cell units: from its cell to the special's cell with a smooth ease (no overshoot).
static func glide_pos(from: Vector2i, to: Vector2i, t: float) -> Vector2:
	var x: float = clampf(t / GLIDE_TIME, 0.0, 1.0)
	return Vector2(from).lerp(Vector2(to), x * x * (3.0 - 2.0 * x))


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
			if bool(s.get("staggered", false)):
				d = float((s.cell_delays as Dictionary)[key])   # IR-180: each new piece has its own wait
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
	var kinds: Array = []
	var conv: int = -1
	for i in range(first, steps.size()):
		if steps[i].type == "convert":
			cells = steps[i].cells
			kinds = steps[i].get("kinds", []) as Array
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
		for k in range(cells.size()):
			var c: Vector2i = cells[k]
			if not listed.has(c):
				var held_look: Dictionary = {"kind": String(kinds[k]) if k < kinds.size() else "plain", "color": "", "item": ""}   # IR-334: the real special picture the cell turns into, never the grey "?"
				pieces.append({"cell": c, "look": held_look, "held": true})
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
					if not bool(s.get("rr", false)):   # IR-371: a Rocket + Rocket beam keeps its own 0.29 s crossing (it must be seen travelling)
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
				ready = cursor + POP_FALL_GAP   # IR-224: what falls in starts with the pop, not after it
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
	(s["idle_pulse"] as Dictionary)["starts_after"] = QUIET_TIME   # IR-187: ... but not until 0.5 s after its own landing
	s["grow"] = {"from": GROW_FROM, "duration": GROW_TIME, "peak": GROW_PEAK}   # IR-187: 0.4 to 1.0, not the old 1.2 pop-in
	s["fire_gap"] = gap


## IR-132: the Cranes of a combo are in the air together, so a flight may take off before the fall of an earlier landing
## has played. `from_view` = the cell the piece is still on in the picture when it takes off (the board state of the
## falls that have not played yet is undone).
static func _mark_crane_origins(steps: Array[Dictionary]) -> void:
	var starts: Array[float] = start_times(steps)
	var bumped: Array[Vector2i] = []   # IR-289: a bumped Crane is lifted by the knock and waits on its own cell; no fall carries it anywhere
	for k in steps:
		if String(k.type) == "crane_knock":
			bumped.append(k.cell)
	for i in range(steps.size()):
		var s: Dictionary = steps[i]
		if s.type != "fire" or s.name != "crane_takeoff":
			continue
		var cell: Vector2i = s.from
		if bool(s.get("extra_crane", false)) or bumped.has(cell):
			s["from_view"] = cell   # IR-289: the plan's own extra Crane stands on the swap cell itself
			continue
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
## EXPERIMENT v2-4 (hang probe), ON by default: the queue hands the board back to the player at input_open_time() instead of still_time(). Debug panel / Settings "Input right after landing (test)".
static var INPUT_EARLY_ENABLED: bool = true
## Steps that are only a picture on the effect layer (they touch no piece): they never hold the next swap back once the pieces have landed (the IR-176 moving-tile guard still refuses a tile that is moving).
const FX_ONLY_TAIL: Array[String] = ["ally_free", "squash", "spark"]


## When the player may swap again: still_time(), but with INPUT_EARLY_ENABLED the effect-only steps (FX_ONLY_TAIL) do not count. They still play to their end.
static func input_open_time(steps: Array[Dictionary]) -> float:
	if not INPUT_EARLY_ENABLED:
		return still_time(steps)
	for s in steps:   # a move that ends the level (win or loss) keeps its whole plan: the result popup, the finale and the cart roll depend on it
		if String(s.type) == "outcome":
			return still_time(steps)
	var starts: Array[float] = start_times(steps)
	var latest: float = 0.0
	for i in range(steps.size()):
		var t: String = String(steps[i].type)
		if t != "debris" and t != "cart_roll_off" and t != "cart_free" and not FX_ONLY_TAIL.has(t) and not _is_lantern_float(steps[i]):
			latest = maxf(latest, starts[i] + float(steps[i].get("duration", 0.0)))
	return latest


static func still_time(steps: Array[Dictionary]) -> float:
	var starts: Array[float] = start_times(steps)
	var latest: float = 0.0
	for i in range(steps.size()):
		if String(steps[i].type) != "debris" and String(steps[i].type) != "cart_roll_off" and String(steps[i].type) != "cart_free" and not _is_lantern_float(steps[i]):   # IR-243 (iv): a freed piece flying out and the leaving cart never holds the next swap back either; IR-274: nor does a lantern float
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
	return {"type": "fall", "moves": moves.duplicate(true), "ease": "quad_in", "stagger": STAGGER, "land": land_dict(), "fall_time": base, "column_delays": delays,
		"duration": base + _largest(delays)}


static func column_delays(columns: Array[int]) -> Dictionary:
	var sorted: Array[int] = columns.duplicate()
	sorted.sort()
	var out: Dictionary = {}
	for k in range(sorted.size()):
		out[sorted[k]] = 0.0   # IR-337 (4) (30 Dec 2026): no per-column order delays a start; the old STAGGER spread of 0.02 s per column is gone (what a column waits for is its own pops and pieces)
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
	var step: Dictionary = {"type": "spawn", "pieces": pieces, "rise": rise, "ease": "quad_in", "stagger": STAGGER, "land": land_dict(),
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
	steps.append({"type": "squash", "cells": cells.duplicate(), "scale": SQUASH_SCALE if JuiceCurves.LANDING_V2 else 0.88, "duration": SQUASH_TIME if JuiceCurves.LANDING_V2 else 0.08,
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
	if bool(wave.get("blast", false)):
		return   # IR-349: no balls in Orb + Orb
	var delay: float = _wave_delay(wave.origin, cell)
	(wave.projectiles as Array).append(_projectile(wave.origin, cell, delay))
	wave["duration"] = maxf(float(wave.duration), delay + PROJECTILE + WAVE_POP)


## IR-129: Jade Orb + Jade Orb. Every cell the clear lists pops after a delay that grows with its ring (the Chebyshev
## distance from the Orb); inside a ring the farther cells pop a little later, so the corner (8,8) is last.
static func wave_step(origin: Vector2i, cells: Array[Vector2i], orb_cells: Array[Vector2i] = [], centre: Vector2 = Vector2(-1.0, -1.0)) -> Dictionary:
	if centre.x >= 0.0:
		return _blast_step(origin, cells, orb_cells, centre)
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
		"projectiles": projectiles, "pop": WAVE_POP, "duration": last + WAVE_POP,
		"orb_cells": orb_cells.duplicate(), "orb_pop": last}   # IR-220 (2) PROVISIONAL OQ-306 (g): the Orb pictures of the combo wait, glowing, and dissolve when the last pop starts (`orb_pop`)


## IR-349: the Orb + Orb clear as an outward blast. `delays` and `ring_of` keep IR-129's rings; `pop_delays` (when each piece starts to leave) grow with the distance from the board `centre`,
## over BLAST_STAGGER. The two Orbs of the combo start at once. No balls. Each piece flies away from the centre and fades (see blast_offset).
static func _blast_step(origin: Vector2i, cells: Array[Vector2i], orb_cells: Array[Vector2i], centre: Vector2) -> Dictionary:
	var delays: Array[float] = []
	var pops: Array[float] = []
	var rings: Array[int] = []
	var far: float = 0.0
	for c in cells:
		far = maxf(far, (Vector2(c) - centre).length())
	for c in cells:
		var dx: int = c.x - origin.x
		var dy: int = c.y - origin.y
		var ring: int = maxi(absi(dx), absi(dy))
		var frac: float = 0.0
		if ring > 0:
			frac = clampf((Vector2(dx, dy).length() - float(ring)) / (float(ring) * 0.4143), 0.0, 1.0)
		delays.append(float(ring) * WAVE_RING + frac * WAVE_RING * 0.8)
		rings.append(ring)
		pops.append(0.0 if orb_cells.has(c) or far <= 0.0 else BLAST_STAGGER * (Vector2(c) - centre).length() / far)
	var dirs: Dictionary = {}
	for c in cells:
		dirs[c] = blast_dir(c, centre, orb_cells)
	return {"type": "wave", "blast": true, "origin": origin, "centre": centre, "cells": cells.duplicate(), "delays": delays, "pop_delays": pops, "ring_of": rings, "dirs": dirs,
		"projectiles": [] as Array[Dictionary], "pop": WAVE_POP, "throw": BLAST_THROW, "stagger": BLAST_STAGGER, "reach": BLAST_REACH, "orb_reach": BLAST_ORB_REACH,
		"duration": BLAST_STAGGER + BLAST_REFILL_LAG + 0.2, "orb_throw": BLAST_ORB_THROW, "refill_lag": BLAST_REFILL_LAG, "orb_cells": orb_cells.duplicate(), "orb_pop": 0.0}


## IR-349: the unit direction a piece of the blast flies: away from the board centre. The two Orbs fly apart (opposite each other); a piece on the centre goes up.
static func blast_dir(cell: Vector2i, centre: Vector2, orbs: Array[Vector2i]) -> Vector2:
	var radial: Vector2 = Vector2(cell) - centre
	if orbs.has(cell) and orbs.size() == 2:
		var mid: Vector2 = (Vector2(orbs[0]) + Vector2(orbs[1])) / 2.0
		var apart: Vector2 = Vector2(cell) - mid
		if apart.length() > 0.001 and (radial.length() < 0.001 or apart.dot(radial) >= 0.0):
			return apart.normalized()
	if radial.length() < 0.001:
		return Vector2.UP
	return radial.normalized()


## IR-349: cells a thrown piece has travelled at `share` (0..1) of its flight: fast at first, then slower (ease-out); never toward the centre.
static func blast_offset(share: float, reach: float) -> float:
	var s: float = clampf(share, 0.0, 1.0)
	return reach * (1.0 - pow(1.0 - s, 3.0))


## IR-349: opacity of a thrown piece at `share` of its flight: full until 55 percent, gone at the end.
static func blast_alpha(share: float) -> float:
	return 1.0 - smoothstep(0.55, 1.0, clampf(share, 0.0, 1.0))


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


## IR-244: every burst keeps at most DEBRIS_BURST_CAP particles, all the bursts of one move share DEBRIS_MOVE_BUDGET (an even share each, never
## zero while the budget lasts, so a tile that breaks alone still throws a few), and no particle lives past DEBRIS_LIFE_MAX. Particles are picked
## evenly from the original list, so the burst still flies in every direction. Looks only: no event, no timing of any other step changes.
static func _cap_debris(steps: Array[Dictionary]) -> void:
	var bursts: Array[int] = []
	for i in range(steps.size()):
		if String(steps[i].type) == "debris":
			bursts.append(i)
	if bursts.is_empty():
		return
	var share: int = clampi(DEBRIS_MOVE_BUDGET / bursts.size(), 1, DEBRIS_BURST_CAP)
	var extra: int = DEBRIS_MOVE_BUDGET - share * bursts.size() if share < DEBRIS_BURST_CAP else 0
	var left: int = DEBRIS_MOVE_BUDGET
	for k in range(bursts.size()):
		var step: Dictionary = steps[bursts[k]]
		var all: Array = step.particles as Array
		var want: int = mini(mini(share + (1 if k < extra else 0), all.size()), left)
		var kept: Array[Dictionary] = []
		for j in range(want):
			var p: Dictionary = (all[int(float(j) * float(all.size()) / float(want))] as Dictionary).duplicate()
			p["life"] = minf(float(p["life"]), DEBRIS_LIFE_MAX)
			kept.append(p)
		left -= kept.size()
		var longest: float = 0.0
		var wait: float = 0.0
		for p in kept:
			longest = maxf(longest, float(p["delay"]) + float(p["life"]))
			wait = maxf(wait, float(p["delay"]))
		step["particles"] = kept
		step["duration"] = longest
		step["delay_max"] = wait


## IR-294 (the last pass of a plan, 28 Dec 2026): the dust of one move is gentle. At most PUFF_MOVE_CAP puffs in the whole move (an even share per burst, at least
## one each), the bursts of different tiles start at least PUFF_BURST_GAP apart, and at most PUFF_FRAME_CAP new puffs appear in any one frame (a puff that would be a
## fourth waits for the next frame). Debris never blocks and never counts towards the plan length, so only the picture changes, never a time or an event.
static func _space_debris(steps: Array[Dictionary]) -> void:
	var bursts: Array[int] = []
	for i in range(steps.size()):
		if String(steps[i].type) == "debris":
			bursts.append(i)
	if bursts.is_empty():
		return
	var share: int = maxi(PUFF_MOVE_CAP / bursts.size(), 1)
	var extra: int = PUFF_MOVE_CAP - share * bursts.size() if share * bursts.size() < PUFF_MOVE_CAP else 0
	var left: int = PUFF_MOVE_CAP
	for k in range(bursts.size()):
		var step: Dictionary = steps[bursts[k]]
		var all: Array = step.particles as Array
		var want: int = mini(mini(share + (1 if k < extra else 0), all.size()), maxi(left, 0))
		var kept: Array[Dictionary] = []
		for j in range(want):
			kept.append((all[int(float(j) * float(all.size()) / float(want))] as Dictionary).duplicate())
		left -= kept.size()
		step["particles"] = kept
	# bursts start at least PUFF_BURST_GAP apart: a later one is moved on (they never block, so nothing else moves)
	var order: Array[int] = bursts.duplicate()
	var starts: Array[float] = start_times(steps)
	order.sort_custom(func(a: int, b: int) -> bool: return starts[a] < starts[b] if starts[a] != starts[b] else a < b)
	var last_start: float = -INF
	for idx in order:
		var s: Dictionary = steps[idx]
		var at_t: float = starts[idx]
		if at_t < last_start + PUFF_BURST_GAP:
			var shift: float = last_start + PUFF_BURST_GAP - at_t
			if s.has("at"):
				s["at"] = float(s.at) + shift
			else:
				s["offset"] = float(s.get("offset", 0.0)) + shift
			at_t += shift
		last_start = at_t
		starts[idx] = at_t
	# at most PUFF_FRAME_CAP new puffs in one frame
	var frame: float = 1.0 / 60.0
	var per_frame: Dictionary = {}
	for idx in order:
		var s2: Dictionary = steps[idx]
		var parts: Array = s2.particles as Array
		parts.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.delay) < float(b.delay))
		for p in parts:
			var f: int = int(floor((starts[idx] + float(p.delay)) / frame + 1e-6))
			while int(per_frame.get(f, 0)) >= PUFF_FRAME_CAP:
				f += 1
			per_frame[f] = int(per_frame.get(f, 0)) + 1
			p["delay"] = maxf(float(p.delay), (float(f) + 0.25) * frame - starts[idx])
		var longest: float = 0.0
		var wait: float = 0.0
		for p2 in parts:
			longest = maxf(longest, float(p2.delay) + float(p2.life))
			wait = maxf(wait, float(p2.delay))
		s2["duration"] = longest
		s2["delay_max"] = wait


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
			"life": 0.35 + 0.15 * _spread(float(k) * 5.7 + salt), "delay": 0.0, "source": ""})
	return out


## IR-133: chunks of a broken obstacle, thrown up and out, tagged with the obstacle's id.
static func chunk_particles(cell: Vector2i, id: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var salt: float = float(cell.x * 5 + cell.y * 11)
	for k in range(8):
		var angle: float = -PI * (0.1 + 0.8 * (float(k) + _spread(float(k) + salt)) / 8.0)   # upwards
		var speed: float = 2.5 + 3.0 * _spread(float(k) * 2.3 + salt)
		out.append({"origin": Vector2(cell), "velocity": Vector2.from_angle(angle) * speed, "gravity": 16.0,
			"life": 0.35 + 0.15 * _spread(float(k) * 4.1 + salt), "delay": 0.0, "source": id})   # IR-133: 0.4 to 0.8 s; 0.4 to 0.6 s keeps the plan end close to the clear (IR-222 (1a))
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
static func _hold_for_ghost(steps: Array[Dictionary], ghosts: Dictionary, cell: Vector2i, rule: String = "IR-140", keep_hold: bool = true) -> void:
	if bool(ghosts.get(cell, false)):
		if keep_hold:   # IR-354 (PROVISIONAL OQ-387 c): only a special just made (or a Crane's reaction, IR-151) keeps its short glow; a special already standing at normal size fires in the frame its cause is done
			steps.append({"type": "wait", "duration": LIFT_HOLD, "hold": true, "hold_rule": rule})   # WAIT-OK IR-140 a set-off special glows briefly before it fires (IR-151 for a Crane taking off)
		ghosts[cell] = false   # fired: its own clear later is not a hit on it (IR-181)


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
						last = maxf(last, t0 + (float((s.get("move_delays", {}) as Dictionary).get(m["to"], 0.0)) + move_time(s, m["to"]) if bool(s.get("paths", false)) else float((s.get("column_delays", {}) as Dictionary).get(cell.x, 0.0)) + float(s.get("fall_time", s.get("duration", 0.0)))))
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


## IR-109 / IR-183: lays out the win finale. The finale's Rockets are the "special" steps marked "finale" (a cell Rocket replaces a plain piece in the
## same frame, an edge Rocket stands outside the board). They APPEAR one after another, FinalePlan.gap apart, from where the winning move ends; the moves
## counter drops one per appearance ("counter_after"); after a hold of at most 0.3 s every finale Rocket fires in ONE frame; then ONE settle follows
## (fall and refill, quicker than normal). Returns the FinalePlan, or {} when there is no finale.
static func retime_finale(steps: Array[Dictionary]) -> Dictionary:
	var apps: Array[int] = []
	for i in range(steps.size()):
		if String(steps[i].type) == "special" and bool(steps[i].get("finale", false)):
			apps.append(i)
	if apps.is_empty():
		return {}
	var plain: Array[Dictionary] = _without(steps, func(s: Dictionary) -> bool:   # the finale is laid out by hand: no hops, reactions or thuds
		return ["special_bounce", "crane_react", "crane_thud"].has(String(s.type)))
	if plain.size() != steps.size():
		steps.assign(plain)
		apps.clear()
		for i in range(steps.size()):
			if String(steps[i].type) == "special" and bool(steps[i].get("finale", false)):
				apps.append(i)
	steps.assign(_without(steps, func(s: Dictionary) -> bool: return String(s.type) == "pop_span"))   # re-made below, at the new times
	apps.clear()
	for i in range(steps.size()):
		if String(steps[i].type) == "special" and bool(steps[i].get("finale", false)):
			apps.append(i)
	var order: Array[int] = apps.duplicate()   # appearance order = finale_index (edge Rockets sit later in the list than their draw order)
	order.sort_custom(func(a: int, b: int) -> bool:
		var fa: int = int(steps[a].get("finale_index", 0))
		var fb: int = int(steps[b].get("finale_index", 0))
		return fa < fb if fa != fb else a < b)
	var plan: Dictionary = FinalePlan.build(order.size())
	var starts: Array[float] = start_times(steps)
	var first_item: int = apps[0]
	if first_item > 0 and String(steps[first_item - 1].type) == "wait" and not bool(steps[first_item - 1].get("kept", false)):
		first_item -= 1
	var t0: float = starts[first_item]
	var t_break: float = 0.0   # IR-391: an obstacle's break picture is slow (up to 0.7 s) and moves no piece: the first Rocket may appear over the last 0.2 s of it, so the board is never still longer than that
	for i in range(first_item):   # IR-240: the first Rocket appears only after everything the winning move drew has finished (its debris, the leaving cart and the result marker excepted)
		var ty: String = String(steps[i].type)
		if ty == "obstacle_cleared" or ty == "hit":
			t_break = maxf(t_break, starts[i] + float(steps[i].get("duration", 0.0)))
		elif ty != "debris" and ty != "sync" and ty != "outcome" and ty != "cart_roll_off":
			t0 = maxf(t0, starts[i] + float(steps[i].get("duration", 0.0)))
	t0 = maxf(t0, minf(t_break, t0 + StillGaps.KEEP * 2.0))
	var go: float = t0 + float(plan.go_at)
	for k in range(order.size()):
		var s: Dictionary = steps[order[k]]
		var appear: float = t0 + float((plan.appear_starts as Array)[k])
		s.erase("with")
		for key in ["flight_start", "landing_at", "remove_at", "pop_in", "offset"]:
			s.erase(key)
		s["at"] = appear
		s["appear_at"] = appear
		s["counter_after"] = int((plan.counter_after_each as Array)[k])
		s["counter_by_ticks"] = true   # IR-384: the view ticks the Moves counter by the plan's counter_ticks below, not once per appearance
		if k == 0:
			var abs_ticks: Array[Dictionary] = []
			for tk in plan.counter_ticks:
				abs_ticks.append({"t": float(tk.t), "value": int(tk.value)})   # seconds after this (the first) appearance
			s["counter_ticks"] = abs_ticks
		s["finale_index"] = k + 1
		s["duration"] = go - appear   # it stands until it fires
	var last_appearance: int = apps.max()
	for i in range(first_item, last_appearance):   # the waits between appearances are named holds that take no time of their own
		var s: Dictionary = steps[i]
		if String(s.type) == "wait" and not s.has("at"):
			s["hold"] = true
			s["hold_rule"] = "IR-109"
			s["duration"] = 0.0
			s["at"] = t0
	var appearing: Dictionary = {}
	for i in order:
		appearing[i] = true
	for i in range(first_item, steps.size()):   # steps built for the OLD layout carry absolute times of that layout: they now follow in order (a set-off special's fire already moved to `with` its stage, _link_finale_fires)
		var later: Dictionary = steps[i]
		if not appearing.has(i) and String(later.get("hold_rule", "")) != "IR-109" and not later.has("finale_index") and String(later.type) != "sync":
			later.erase("at")
	var hold_at: float = t0 + float((plan.appear_starts as Array)[order.size() - 1])
	var hold: Dictionary = {"type": "wait", "duration": go - hold_at, "hold": true, "hold_rule": "IR-109", "at": hold_at, "blocks": false, "lead": 0.0}   # WAIT-OK IR-109 the finale hold until the last Rocket fires
	steps.insert(steps.size() - 1 if String(steps[steps.size() - 1].type) == "sync" else steps.size(), hold)
	for i in range(first_item, steps.size()):
		var held: Dictionary = steps[i]
		if String(held.type) == "sync":
			held.erase("at")   # it follows the last step
		elif String(held.type) == "wait" and String(held.get("hold_rule", "")) != "IR-109" and not appearing.has(i):
			held["duration"] = 0.0   # a hold the build laid out for the old one-settle finale (a Rocket waiting for a falling piece): each stage settles before the next fire now
			held["blocks"] = false
			held["lead"] = 0.0
	_order_fires(steps, go)
	for i in range(first_item, steps.size()):
		var s: Dictionary = steps[i]
		var type: String = String(s.type)
		if type == "fall" or type == "spawn":
			if s.has("fall_time"):
				var quick: float = float(s.fall_time) * FINALE_FALL
				s["duration"] = float(s.duration) - (float(s.fall_time) - quick)
				if s.has("base_duration"):
					s["base_duration"] = float(s.base_duration) - (float(s.fall_time) - quick)
				s["fall_time"] = quick
	var shake: Dictionary = {"type": "shake", "source": "finale", "duration": FINALE_SHAKE, "px": SHAKE_PX, "at": go, "blocks": false, "lead": 0.0}
	if String(steps[steps.size() - 1].type) == "sync":
		steps.insert(steps.size() - 1, shake)
		steps[steps.size() - 1]["moves"] = 0   # IR-183: the counter reads 0 once the whole result shows
	else:
		steps.append(shake)
	_close_chain_idle(steps, go)   # IR-384: the set-off chain (a Crane that waited for the old staged layout) loses its idle waits before the plan is squeezed to the cap
	var cap_abs: float = t0 + FinalePlan.CAP - FinalePlan.POP_UP_LAG   # IR-384: the cap counts from the first appearance (the settle), not from the move's start
	var gaps: float = 0.0
	for s in steps:
		if bool(s.get("stage_gap", false)):
			gaps += FinalePlan.STAGE_GAP
	for _pass in range(4):   # too many leftover moves: squeeze everything after the first fire so the finale still ends by 6.0 s (a squeeze can leave some floor-bound step long, so look again)
		if total_duration(steps) + gaps <= cap_abs - 0.1:
			break
		_squeeze_after(steps, go, cap_abs - 0.15 - gaps)
	_place_stage_gaps(steps)
	var target: float = cap_abs - 0.15 - gaps
	for _again in range(8):   # placing the gaps can push the end past the cap again: squeeze to a lower target and place them again (the cap is a rule)
		if total_duration(steps) <= cap_abs - 0.02:
			break
		target -= maxf(total_duration(steps) - (cap_abs - 0.02), 0.05) + 0.05
		_squeeze_after(steps, go, target)
		_place_stage_gaps(steps)
	var lead_starts: Array[float] = start_times(steps)
	for li in range(steps.size()):   # IR-384: a clear, fall or spawn of the finale that holds the next step back for longer than its own length (a lead made for the old staged layout) holds it for its own length only
		var led: Dictionary = steps[li]
		if lead_starts[li] >= go - 0.0001 and ["clear", "fall", "spawn"].has(String(led.type)) and not bool(led.get("blocks", true)) and led.has("lead") and led.has("with"):
			led["lead"] = minf(float(led.lead), float(led.get("duration", 0.0)))
	FallJoin.apply(steps)   # IR-385: the finale moved the falls: the joins are read again
	StillGaps.close(steps)   # IR-391: no stretch over 0.25 s with nothing moving, the finale included
	_cover_beam_pops(steps)
	FallJoin.stamp(steps)
	return plan


## IR-296 (28 Dec 2026, OWNER DECISION, row S11): a lit lantern lifts away BEFORE a piece comes into its cell. The pieces of the lantern's column above it (and any piece
## that slides into its cell) wait until the first frame of the float (light_up start + LANTERN_FADE) when they would start earlier; they all wait the same extra time so
## their order is kept, and their landing squash moves with them. Cells outside that column keep their own times, so no other cell is empty any longer (IR-287). Looks only.
## The hold is given up when it would push the plan past its cap (a winning move with a finale keeps its own times).
static func _hold_lantern_cells(steps: Array[Dictionary]) -> void:
	for s0 in steps:
		if bool(s0.get("finale", false)) or s0.has("finale_index") or String(s0.type) == "convert" or String(s0.type) == "wave":
			return
	var backup: Array[Dictionary] = steps.duplicate(true)
	var before_total: float = total_duration(steps)
	_hold_lantern_cells_raw(steps)
	if total_duration(steps) > maxf(before_total, MOVE_PLAN_CAP - 0.3):
		steps.clear()   # no room in the plan: the lantern keeps its own time (the plan cap matters more than the order here)
		steps.append_array(backup)


static func _hold_lantern_cells_raw(steps: Array[Dictionary]) -> void:
	var starts: Array[float] = start_times(steps)
	for li in range(steps.size()):
		var lit: Dictionary = steps[li]
		if not _is_lantern_float(lit) or not lit.has("float"):
			continue
		var cell: Vector2i = lit.cell
		var first: float = starts[li] + float((lit.float as Dictionary).start) + float((lit.float as Dictionary).duration) - LANTERN_HOLD_TAIL   # OQ-376: no piece moves into the cell until the float has finished; the floating lantern counts as occupying it
		var lo: int = li
		while lo > 0 and not (String(steps[lo].type) == "clear" and not steps[lo].has("with")):
			lo -= 1
		var hi: int = li + 1
		while hi < steps.size() and not (String(steps[hi].type) == "clear" and not steps[hi].has("with")) and String(steps[hi].type) != "sync":
			hi += 1
		var hits: Array[Dictionary] = []   # {step, cell, start}
		var earliest: float = INF
		for j in range(lo, hi):
			var s: Dictionary = steps[j]
			var ty: String = String(s.type)
			if ty == "fall":
				var md: Dictionary = s.get("move_delays", {})
				var cd: Dictionary = s.get("column_delays", {})
				for m in s.moves:
					var to: Vector2i = m["to"]
					var from: Vector2i = m["from"]
					if to == cell or (to.x == cell.x and from.y <= cell.y and to.y >= from.y):
						var at: float = starts[j] + float(md.get(to, cd.get(to.x, 0.0)))
						hits.append({"step": j, "cell": to, "start": at, "from": from})
						earliest = minf(earliest, at)
			elif ty == "spawn":
				var sd: Dictionary = s.get("cell_delays", {})
				var sc: Dictionary = s.get("column_delays", {})
				for p in s.pieces:
					var c: Vector2i = p.cell
					if c.x == cell.x and c.y <= cell.y:
						var at2: float = starts[j] + float(sd.get(c, sc.get(c.x, 0.0)))
						hits.append({"step": j, "cell": c, "start": at2})
						earliest = minf(earliest, at2)
		var grew: bool = not hits.is_empty()   # a move into a cell that a held piece leaves must wait too (and a new piece entering it): otherwise two pictures share that cell
		while grew:
			grew = false
			var left: Array[Vector2i] = []
			for h in hits:
				if h.has("from"):
					left.append(h["from"])
			for j in range(lo, hi):   # and a later move of a held piece (it starts from the cell the held move ends in) waits too
				if String(steps[j].type) != "fall":
					continue
				var md5: Dictionary = steps[j].get("move_delays", {})
				var cd5: Dictionary = steps[j].get("column_delays", {})
				for m in steps[j].moves:
					var to5: Vector2i = m["to"]
					if to5 == m["from"]:
						continue
					var after_held: bool = false
					for h in hits:
						if h["cell"] == m["from"] and int(h.step) <= j and not (int(h.step) == j and h.get("from", NO_CELL) == m["from"]):
							after_held = true
					if not after_held:
						continue
					var known3: bool = false
					for h in hits:
						if int(h.step) == j and h["cell"] == to5:
							known3 = true
					if known3:
						continue
					var at5: float = starts[j] + float(md5.get(to5, cd5.get(to5.x, 0.0)))
					hits.append({"step": j, "cell": to5, "start": at5, "from": m["from"]})
					earliest = minf(earliest, at5)
					grew = true
			for j in range(lo, hi):
				var s2: Dictionary = steps[j]
				var ty2: String = String(s2.type)
				if ty2 == "fall":
					var md2: Dictionary = s2.get("move_delays", {})
					var cd2: Dictionary = s2.get("column_delays", {})
					for m in s2.moves:
						var to2: Vector2i = m["to"]
						if to2 == m["from"] or not left.has(to2):
							continue
						var known: bool = false
						for h in hits:
							if int(h.step) == j and h["cell"] == to2:
								known = true
						if known:
							continue
						var at3: float = starts[j] + float(md2.get(to2, cd2.get(to2.x, 0.0)))
						hits.append({"step": j, "cell": to2, "start": at3, "from": m["from"]})
						earliest = minf(earliest, at3)
						grew = true
				elif ty2 == "spawn":
					var sd2: Dictionary = s2.get("cell_delays", {})
					var sc2: Dictionary = s2.get("column_delays", {})
					for p in s2.pieces:
						var c4: Vector2i = p.cell
						if not left.has(c4):
							continue
						var known2: bool = false
						for h in hits:
							if int(h.step) == j and h["cell"] == c4:
								known2 = true
						if known2:
							continue
						var at4: float = starts[j] + float(sd2.get(c4, sc2.get(c4.x, 0.0)))
						hits.append({"step": j, "cell": c4, "start": at4})
						earliest = minf(earliest, at4)
						grew = true
		# IR-367 (3a): the piece that enters the lantern's cell starts early enough to be drawn over 25 percent of it in the frame after the float's last frame, and covers it by 25 percent or less
		# while the float still runs (a fall speeds up: its centre is 0.75 cell above the lantern at the share u^2 of its way).
		var float_end: float = first
		var passes_through: bool = false   # a piece that falls THROUGH the lantern's cell to a lower one would cover the floating lantern: no early start then
		for h0 in hits:
			if (h0["cell"] as Vector2i).x == cell.x and (h0["cell"] as Vector2i).y > cell.y:
				passes_through = true
		for h in hits:
			if passes_through or h["cell"] != cell or (h.has("from") and (h["from"] as Vector2i).x != cell.x):
				continue
			var hs: Dictionary = steps[int(h.step)]
			var from_y: float = float((h["from"] as Vector2i).y) if h.has("from") else float(cell.y) - float((hs.get("rise", {}) as Dictionary).get(cell.x, 1))
			if from_y >= float(cell.y) - 0.001:
				break
			var share: float = clampf((float(cell.y) - 0.75 - from_y) / (float(cell.y) - from_y), 0.0, 1.0)
			var t_move: float = move_time(hs, cell) if String(hs.type) == "fall" else float(hs.get("fall_time", hs.get("duration", 0.3)))
			var lead_in: float = sqrt(share) * t_move - 0.5 / 60.0
			var want_first: float = float_end - maxf(lead_in, 0.0) - (float(h.start) - earliest)
			if want_first >= earliest - 0.0005 and want_first < first:
				first = want_first
			break
		if hits.is_empty() or earliest >= first - 0.0005:
			continue
		var delta: float = first - earliest
		var late: Dictionary = {}   # cell -> the time its piece lands now
		var by_step: Dictionary = {}   # step index -> the hits that belong to it
		for h in hits:
			if not by_step.has(int(h.step)):
				by_step[int(h.step)] = []
			(by_step[int(h.step)] as Array).append(h)
		var added: Array[Dictionary] = []
		var step_keys: Array = by_step.keys()
		step_keys.sort()   # the held steps keep their original order (a later step may start from a cell an earlier one fills)
		for j in step_keys:
			var step: Dictionary = steps[int(j)]
			var is_fall: bool = String(step.type) == "fall"
			var key: String = "move_delays" if is_fall else "cell_delays"
			var map: Dictionary = step.get(key, {})
			var column: Dictionary = step.get("column_delays", {})
			var ft: float = float(step.get("fall_time", step.get("duration", 0.0)))
			var take: Array[Vector2i] = []
			var rel: Dictionary = {}
			var reach: float = 0.0
			var reach_end: float = 0.0
			for h in by_step[j]:
				var c2: Vector2i = h.cell
				var own: float = float(map.get(c2, column.get(c2.x, 0.0)))
				take.append(c2)
				rel[c2] = starts[int(j)] + own + delta - first   # >= 0: the earliest piece leaves exactly at the float's first frame
				reach = maxf(reach, float(rel[c2]))
				var own_time: float = move_time(step, c2) if is_fall else ft
				late[c2] = first + float(rel[c2]) + own_time
				reach_end = maxf(reach_end, float(rel[c2]) + own_time)
			var own_step: Dictionary = step.duplicate(true)   # the held pieces get a step of their own that starts at the float's first frame
			for drop in ["with", "offset", "depends_on", "cause_done", "first_motion"]:
				own_step.erase(drop)
			own_step["with"] = li   # relative to the light-up, so every later squeeze moves it with the lantern (an absolute time would drift)
			own_step["offset"] = first - starts[li]
			own_step["lantern_hold"] = true   # the event model (PictureTimeline) reads the held pieces from this step
			own_step["blocks"] = true   # the next step (and the final sync) waits for the held pieces too
			own_step["lead"] = 0.0
			own_step[key] = rel
			own_step["column_delays"] = {}
			own_step["staggered"] = true
			own_step["duration"] = maxf(ft + reach, reach_end)
			own_step["base_duration"] = maxf(ft + reach, reach_end)
			if is_fall:
				var mine: Array = []
				var rest: Array = []
				for m in step.moves:
					if take.has(m["to"]):
						mine.append(m)
					else:
						rest.append(m)
				own_step["moves"] = mine
				step["moves"] = rest
			else:
				var mine2: Array = []
				var rest2: Array = []
				for p in step.pieces:
					if take.has(p.cell):
						mine2.append(p)
					else:
						rest2.append(p)
				own_step["pieces"] = mine2
				step["pieces"] = rest2
			added.append(own_step)
		for a in added:
			_insert_step(steps, hi, a)
			hi += 1
		var moved: Array[Vector2i] = []   # the landing squash of these cells follows them
		var latest: float = 0.0
		for c in late:
			moved.append(c)
			latest = maxf(latest, float(late[c]))
		for j in range(lo, hi):
			if String(steps[j].type) != "squash":
				continue
			var keep: Array[Vector2i] = []
			var took: bool = false
			for c in steps[j].cells:
				if moved.has(c):
					took = true
				else:
					keep.append(c)
			if took:
				steps[j]["cells"] = keep
				if not steps[j].has("at"):
					if j > li:
						steps[j]["with"] = li   # the others squash where they always did (the fall step is longer now)
						steps[j]["offset"] = starts[j] - starts[li]
					else:
						steps[j]["at"] = starts[j]
				var extra: Dictionary = steps[j].duplicate(true)
				extra["cells"] = moved.duplicate()
				extra.erase("at")
				extra["with"] = li
				extra["offset"] = latest - starts[li]
				_insert_step(steps, hi, extra)
				break
		starts = start_times(steps)


## IR-295 (S14): a new piece that falls into cell `c` starts in the cell above it. If a piece still stands there and falls away at the same moment (it starts with the
## new one, or has not moved far yet), the two would sit on each other for a few frames. The new piece waits until the old one has left that cell by three quarters
## (FallFlow.vacate_time), and the new pieces of one column keep their order (the lower one first). Looks only: the logic board and the events never change.
static func _separate_spawns(steps: Array[Dictionary]) -> void:
	var starts: Array[float] = start_times(steps)
	for i in range(steps.size()):
		var sp: Dictionary = steps[i]
		if String(sp.type) != "spawn" or bool(sp.get("finale", false)) or sp.has("finale_index"):
			continue
		var delays: Dictionary = (sp.get("cell_delays", {}) as Dictionary).duplicate()
		var f_new: float = float(sp.get("fall_time", FALL_BASE))
		var changed: bool = false
		for p in sp.pieces:
			var c: Vector2i = p.cell
			if c.y < 1 or bool(p.get("held", false)):
				continue
			var above: Vector2i = c + Vector2i(0, -1)
			var mine: float = starts[i] + float(delays.get(c, (sp.get("column_delays", {}) as Dictionary).get(c.x, 0.0)))
			var need: float = mine
			for j in range(steps.size()):
				if String(steps[j].type) != "fall" or absf(starts[j] - starts[i]) > 1.0 or j == i:
					continue
				var md: Dictionary = steps[j].get("move_delays", {})
				var cd: Dictionary = steps[j].get("column_delays", {})
				for m in steps[j].moves:
					if (m["from"] as Vector2i) != above:
						continue
					var to: Vector2i = m["to"]
					var left_at: float = starts[j] + float(md.get(to, cd.get(to.x, 0.0))) + FallFlow.vacate_time(Vector2(to - above), float(steps[j].get("fall_time", FALL_BASE)))
					if left_at > need and left_at - mine < 0.5:
						need = left_at
			if need > mine + 0.0005:
				delays[c] = need - starts[i]
				changed = true
		if not changed:
			continue
		var low: Dictionary = {}   # column -> the latest start so far, lowest piece first
		var order: Array = (sp.pieces as Array).map(func(q: Dictionary) -> Vector2i: return q.cell)
		order.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.y > b.y)
		var last_land: float = 0.0
		for c2 in order:
			var d2: float = maxf(float(delays.get(c2, 0.0)), float(low.get(c2.x, 0.0)))
			delays[c2] = d2
			low[c2.x] = d2
			last_land = maxf(last_land, d2 + f_new)
		sp["cell_delays"] = delays
		sp["staggered"] = true
		sp["duration"] = maxf(float(sp.duration), last_land)
		sp["base_duration"] = sp["duration"]


## IR-241: a finale stage's fall starts no earlier than the last clear of its stage (a Rocket that fires a few hundredths later, a set-off line a little after that), so what falls
## never starts before a pop it has to wait for: the offset grows to the stage's latest clear and every piece's own wait shrinks by the same amount (none goes below 0).
static func _hold_falls_for_stage_clears(steps: Array[Dictionary]) -> void:
	var starts: Array[float] = start_times(steps)
	for i in range(steps.size()):
		var s: Dictionary = steps[i]
		var t: String = String(s.type)
		if (t != "fall" and t != "spawn") or not s.has("with") or not s.has("offset") or not s.has("staggered"):
			continue
		var anchor: int = int(s.with)
		if anchor < 0 or anchor >= steps.size() or String(steps[anchor].type) != "clear" or not bool(steps[anchor].get("round_with", false)):
			continue
		var lag: float = 0.0
		for j in range(anchor + 1, i):
			if String(steps[j].type) == "clear" and bool(steps[j].get("round_with", false)):
				lag = maxf(lag, starts[j] - starts[anchor])
		var delta: float = lag - float(s.offset)
		if delta <= 0.0:
			continue
		s["offset"] = lag
		for key in ["column_delays", "move_delays", "cell_delays"]:
			if s.has(key):
				var map: Dictionary = s[key]
				for c in map:
					map[c] = maxf(float(map[c]) - delta, 0.0)
		for key in ["duration", "base_duration"]:
			if s.has(key):
				s[key] = maxf(float(s[key]) - delta, float(s.get("fall_time", 0.0)))


## IR-241: finale Rockets with no fall stage between them (more than FinaleStages.MAX_STAGES leftover moves, or a plan that could not be split) fire a few hundredths of a
## second apart and their clears count as one round, so the one fall after them waits for every pop of the round (the same rule as two matches of one round, IR-231).
static func _link_finale_fires(steps: Array[Dictionary]) -> void:
	var previous: int = -1
	var in_finale: bool = false
	var group: Array[int] = []   # the clears of the fires that share a stage
	for i in range(steps.size()):
		var s: Dictionary = steps[i]
		var t: String = String(s.type)
		if t == "fall" or t == "spawn":
			_round_group(steps, group)
			group = []
			previous = -1
		elif t == "fire" and String(s.get("name", "")) == "rocket_fire" and s.has("finale_index"):
			in_finale = true
			s["finale_stage"] = true
			if previous >= 0:
				s["with"] = previous
				s["offset"] = FinalePlan.SAME_STAGE_PITCH
			previous = i
		elif (t == "fire" or t == "wait") and in_finale:
			s["finale_stage"] = true   # a set-off special's fire inside a stage: the fall after the stage looks past it to the stage's clears
		elif t == "clear" and in_finale and s.has("with"):
			group.append(i)
	_round_group(steps, group)
	if not in_finale:
		return
	# a set-off special fires soon after its stage starts (a line one after another, a Crane's flight as built): `with` the stage's first fire, so the stage's one
	# fall can wait for all of its clears and a squeeze scales the offsets
	var starts: Array[float] = start_times(steps)
	var head: int = -1
	var rank: int = 0
	var seen_fall: bool = true
	for i in range(steps.size()):
		var s: Dictionary = steps[i]
		var t: String = String(s.type)
		if t == "fall" or t == "spawn":
			seen_fall = true
		elif t == "fire" and String(s.get("name", "")) == "rocket_fire" and s.has("finale_index"):
			if seen_fall:
				head = i
				rank = 0
				seen_fall = false
		elif head >= 0 and s.has("at") and not s.has("with") and (t == "fire" or t == "wait" or t == "clear" or t == "hit" or t == "obstacle_cleared" or t == "debris"):
			if t == "fire" and ["rocket_fire", "blast"].has(String(s.get("name", ""))):
				s["offset"] = FinalePlan.CHAIN_OFFSET + FinalePlan.CHAIN_PITCH * float(rank)
				rank += 1
			else:
				s["offset"] = maxf(float(s.at) - starts[head], 0.0)
			s["with"] = head
			s.erase("at")


static func _round_group(steps: Array[Dictionary], group: Array[int]) -> void:
	for i in group:
		steps[i]["round_with"] = true


## IR-241: the finale Rockets fire one after another, in the order the plan lists them. The first fires at `go`; one that has a fall stage listed between it and the
## fire before it starts by itself, when that stage has landed (steps start when the blocking steps before them have ended), after a short hold; one without a stage
## between (more than FinaleStages.MAX_STAGES leftover moves share a stage, or the plan could not be split) fires FinalePlan.SAME_STAGE_PITCH after the fire before it.
## What a stage holds besides its Rockets (a set-off special's fire, its clears) is `with` the stage's first fire (_link_finale_fires), so it moves with it.
static func _order_fires(steps: Array[Dictionary], go: float) -> void:
	var previous: int = -1
	for i in range(steps.size()):
		var s: Dictionary = steps[i]
		if String(s.type) != "fire" or String(s.get("name", "")) != "rocket_fire" or not s.has("finale_index"):
			continue
		s.erase("with")
		s.erase("offset")
		s.erase("at")
		s.erase("stage_gap")
		if previous < 0:
			s["at"] = go
		else:
			var staged: bool = false
			for j in range(previous + 1, i):
				if String(steps[j].type) == "fall" or String(steps[j].type) == "spawn":
					staged = true
					break
			if staged:
				s["stage_gap"] = true   # _place_stage_gaps gives it a short hold after the last landing, once the plan is squeezed to its final length
			else:
				s["with"] = previous
				s["offset"] = FinalePlan.SAME_STAGE_PITCH
		previous = i


## The short hold (FinalePlan.STAGE_GAP) between one stage's last landing and the next Rocket's fire: every marked fire starts that long after the steps before it have ended.
static func _place_stage_gaps(steps: Array[Dictionary]) -> void:
	for i in range(steps.size()):
		var s: Dictionary = steps[i]
		if bool(s.get("stage_gap", false)):
			s.erase("at")
			s["at"] = start_times(steps)[i] + FinalePlan.STAGE_GAP


## Everything that starts after `from_t` is squeezed so the plan ends by `cap` (the appearances and the fire frame keep their times).
static func _squeeze_after(steps: Array[Dictionary], from_t: float, cap: float) -> void:
	var total: float = total_duration(steps)
	var k: float = clampf((cap - from_t - FinalePlan.EFFECT_MAX) / maxf(total - from_t - FinalePlan.EFFECT_MAX, 0.001), 0.02, 1.0)
	var starts: Array[float] = start_times(steps)
	for i in range(steps.size()):
		var s: Dictionary = steps[i]
		var settle_step: bool = (String(s.type) == "fall" or String(s.type) == "spawn") and s.has("with") and starts[i] >= from_t - 0.0001   # IR-384: the one settle starts with the first clear, inside the fire effect: its delays are squeezed too
		if (starts[i] < from_t + FinalePlan.EFFECT_MAX - 0.0001 and not settle_step) or String(s.type) == "sync":
			continue
		var step_old: Dictionary = s.duplicate()
		var fresh: Dictionary = PlanTiming.scaled(s, k, 1.0)
		for key in fresh:
			s[key] = fresh[key]
		for akey in ["at", "appear_at", "contact", "take_off", "blast_at"]:   # IR-384: a step pinned to an absolute time (a closed stretch left it there) is pulled towards the fire frame by the same factor
			if s.has(akey) and (s[akey] is float or s[akey] is int) and not s.has("finale_index") and float(step_old.get(akey, 0.0)) > from_t:
				s[akey] = from_t + (float(step_old[akey]) - from_t) * k
		if String(s.type) == "fire" and s.has("finale_index"):   # a squeezed Rocket mark still crosses its line in at least IR-108's 0.15 s
			s["duration"] = maxf(float(s.duration), 0.15)
			s["travel"] = maxf(float(s.get("travel", 0.15)), 0.15)


## When each step starts. A step with "at" starts at that time; a step with "with" starts when that earlier step starts (plus its "offset"); any other step starts
## when everything before it in the list has ended (0 for the first).
static func start_times(steps: Array[Dictionary]) -> Array[float]:
	var starts: Array[float] = []
	var latest_end: float = 0.0
	for i in range(steps.size()):
		var start: float = latest_end
		if steps[i].has("at"):
			start = float(steps[i].at)   # IR-109: an exact start (the win finale)
		elif steps[i].has("with") and int(steps[i].with) < starts.size():   # a "with" that points forward or outside the list (a plan with a step cut out) simply follows the running end
			start = starts[int(steps[i].with)] + float(steps[i].get("offset", 0.0))   # IR-144: "offset" = later than its partner
		starts.append(start)
		if steps[i].get("blocks", true):
			latest_end = maxf(latest_end, start + float(steps[i].get("duration", 0.0)))
		elif String(steps[i].type) != "debris" and String(steps[i].type) != "cart_roll_off":   # IR-243 (iv): a late roll never holds the next step; IR-294: a burst moved on by the dust spacing never holds the next step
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


## The index of the OB08 "hit" step (last screen hit, hp 0) on `cell` that belongs to the same match as a lantern being lit, or -1.
## The search stops at the first fall, swap, spawn or sync step, so a hit of an earlier cascade step never counts.
static func _lantern_hit_before(steps: Array[Dictionary], cell: Vector2i) -> int:
	for i in range(steps.size() - 1, -1, -1):
		var ty: String = String(steps[i].type)
		if ty == "fall" or ty == "swap" or ty == "spawn" or ty == "sync":
			return -1
		if ty == "hit" and String(steps[i].get("id", "")) == "OB08" and (steps[i].cell as Vector2i) == cell and int(steps[i].get("hp", 1)) <= 0:
			return i
	return -1


## True for the light-up step of a lantern (OB08): its fade-and-float is left out of the plan length and the standstill (IR-274).
static func _is_lantern_float(step: Dictionary) -> bool:
	return String(step.get("type", "")) == "light_up" and String(step.get("id", "")) == "OB08"


## IR-297: the time the last finished cart has rolled out of the picture (its roll-off start + duration), or 0.0. It does not hold up the plan's still time (IR-243), but the
## move is not over until the cart node is gone: the queue waits for it, and the plan caps count it (the roll is at most CartView.ROLL_SECONDS).
static func roll_end(steps: Array[Dictionary]) -> float:
	var starts: Array[float] = start_times(steps)
	var latest: float = 0.0
	for i in range(steps.size()):
		if String(steps[i].type) == "cart_roll_off":
			latest = maxf(latest, starts[i] + float(steps[i].get("duration", 0.0)))
	return latest


## Total seconds of a step list: the latest end time (the plain sum when no step has "with").
static func total_duration(steps: Array[Dictionary]) -> float:
	var starts: Array[float] = start_times(steps)
	var latest: float = 0.0
	for i in range(steps.size()):
		if String(steps[i].type) == "debris":
			continue   # IR-133: flying chunks fade by themselves and never extend the move (the plan is over when its last logic step is)
		if String(steps[i].type) == "cart_roll_off":
			continue   # IR-243: the leaving cart rolls on past the plan's end and never extends the move
		if _is_lantern_float(steps[i]):
			continue   # IR-274: a lit lantern's float rises past the plan's end and never extends the move
		latest = maxf(latest, starts[i] + float(steps[i].get("duration", 0.0)))
	return maxf(latest - whirl_seconds(steps), 0.0)   # IR-332: the Orb + Orb whirl is a named hold outside the move cap; still_time (the real end, what the queue waits for) keeps it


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
		return t == "special_bounce" or t == "crane_react" or t == "crane_thud")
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
	for s in steps:
		if bool(s.get("finale", false)):
			return true   # IR-109: a finale always has Skip (its plan got shorter with the 0.05 s step, OQ-278)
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


## IR-186: each new dew shows the moment the beam, blast ring or ball reaches its cell (not at the end of the move): "appear_at" is that time,
## the step starts there ("at") and grows in for at most 0.2 s. A dew step without a partner keeps its place in the sequence.
static func _place_dew(steps: Array[Dictionary]) -> void:
	var starts: Array[float] = start_times(steps)
	for i in range(steps.size()):
		var s: Dictionary = steps[i]
		if String(s.type) != "dew_given":
			continue
		s["duration"] = minf(float(s.get("duration", DEW)), 0.2)
		if not s.has("with"):
			s["appear_at"] = starts[i]
			continue
		var partner: int = int(s["with"])
		var t: float = _dew_contact(steps, starts, partner, s.cell)
		s["appear_at"] = t
		s["offset"] = maxf(t - starts[partner], 0.0)   # starts with its partner, later by the time the beam, blast ring or ball takes to arrive
		s["blocks"] = false
		s["lead"] = 0.0


static func _dew_contact(steps: Array[Dictionary], starts: Array[float], partner: int, cell: Vector2i) -> float:
	var p: Dictionary = steps[partner]
	for ball in p.get("projectiles", []):
		if (ball as Dictionary).get("to", NO_CELL) == cell:
			return starts[partner] + float(ball.get("start", 0.0)) + float(ball.get("duration", 0.0))   # an Orb ball: when it lands
	if String(p.type) == "fire" and String(p.get("name", "")) == "rocket_fire":
		return _hit_time(steps, starts, partner, cell)
	if String(p.type) == "clear":
		var cells: Array = p.get("cells", [])
		var delays: Array = p.get("delays", [])
		var k: int = cells.find(cell)
		if k >= 0 and k < delays.size():
			return starts[partner] + float(delays[k])
	return starts[partner]


## True when an overlay (goo, moss) on `cell` was hit in this move and is still there at the end.
static func _overlay_survives(events: Array[BoardEvent], cell: Vector2i) -> bool:
	var hit: bool = false
	for e in events:
		if e.cell != cell:
			continue
		if e.type == "hit" and String(e.data.get("layer", "")) == "overlay":
			hit = true
		elif e.type == "obstacle_cleared" and String(e.data.get("layer", "")) == "overlay":
			return false
	return hit


## IR-180: after a beam, blast or ball clears cells one by one, each column falls and refills as soon as ITS cells are gone, not after the whole line.
## The fall and the refill start with the clear step; each column (each new piece) waits for the removal of the cells above it (their delay + the pop).
static func _stagger_falls(steps: Array[Dictionary]) -> void:
	var has_converted_slots: bool = false   # one look: only a plan with a converted special waiting on its slot needs the slot times
	for s0 in steps:
		if String(s0.type) == "fire" and bool(s0.get("from_slot", false)):
			has_converted_slots = true
			break
	for f in range(steps.size()):
		var s: Dictionary = steps[f]
		var kind: String = String(s.type)
		if kind != "fall" and not (kind == "spawn" and not s.has("with")):
			continue
		if kind == "fall" and (s.moves as Array).is_empty():
			continue   # nothing falls: nothing to line up
		var c: int = _timed_clear_before(steps, f)
		if c < 0:
			var glide_clear: int = _glide_clear_before(steps, f)
			if glide_clear >= 0:   # IR-187 (3) (CHANGED 27 Dec 2026): the gliders are dying pictures on the fade layer (IR-223): what falls below starts at the glide start (t0), all columns together
				s["with"] = glide_clear
				s["offset"] = 0.0
				for col in (s.get("column_delays", {}) as Dictionary):
					s["column_delays"][col] = 0.0
				s["duration"] = float(s.get("fall_time", s.duration))
				if kind == "fall":   # a special made by this match that itself has to fall waits until it has grown (IR-187, IR-221: it is seen growing on its cell, then drops)
					var made_cells: Array[Vector2i] = []
					for j in range(steps.size()):
						if String(steps[j].type) == "special" and int(steps[j].get("with", -1)) == glide_clear:
							made_cells.append(steps[j].cell)
					var origins: Dictionary = _fall_origins(s.moves)
					var falling_made: Array[Vector2i] = []   # only a made special that itself has to fall holds its column back
					for to0 in origins:
						if made_cells.has(origins[to0]):
							falling_made.append(origins[to0])
					var wait_md: Dictionary = {}
					for to in origins:
						for mc in falling_made:   # the made special and every piece above it in its column start when the glide is over (as before IR-187 (3))
							if (origins[to] as Vector2i).x == mc.x and (origins[to] as Vector2i).y <= mc.y:
								wait_md[to] = MADE_FALL_WAIT
					if not wait_md.is_empty():
						s["move_delays"] = wait_md
						s["staggered"] = true
						s["duration"] = float(s.fall_time) + MADE_FALL_WAIT
				s["base_duration"] = s["duration"]
				if kind == "spawn":
					s["cell_delays"] = {}
			continue
		var clear: Dictionary = steps[c]
		var cells: Array = clear.cells
		if kind == "spawn":   # IR-188: a refill with no fall (a whole column cleared) drops in within IR-130's 0.35 s, however tall the column is
			s["fall_time"] = minf(float(s.fall_time), SPAWN_ONLY_FALL_MAX)
		if not clear.has("delays") or (clear.delays as Array).is_empty():   # IR-188: a plain clear pops column by column too
			clear["delays"] = _column_pop_delays(clear)
			for j in range(c - 1, -1, -1):   # a special that has just been set off leaves its cell with the clear, not in its column's turn
				if String(steps[j].type) != "fire":
					break
				var k_fire: int = (clear.cells as Array).find(steps[j].get("cell", NO_CELL))
				if k_fire >= 0:
					clear.delays[k_fire] = 0.0
		var delays: Array = clear.delays
		var removed: Dictionary = {}   # cleared cell -> seconds after the clear starts that its picture is gone
		for k in range(cells.size()):
			removed[cells[k]] = (float(delays[k]) if k < delays.size() else 0.0) + POP_FALL_GAP   # IR-224: the cell counts as gone at the START of its pop; the dying picture is on the fade layer
		if has_converted_slots:   # IR-355 (3): a converted special that waits on its slot keeps the cell filled until its own fire leaves it: nothing falls in before (the fire time is absolute)
			var st_free: Array[float] = start_times(steps)
			var free_at: Dictionary = _free_map(steps, st_free)
			for cell_w in free_at:
				if removed.has(cell_w) and float(free_at[cell_w]) - st_free[c] > float(removed[cell_w]):
					removed[cell_w] = float(free_at[cell_w]) - st_free[c] + POP_FALL_GAP
		if clear.has("with"):   # IR-226: a drop item a booster collects leaves its cell at its own contact; what falls into that cell waits for it (like a pop)
			for j in range(steps.size()):
				if String(steps[j].type) == "collect" and steps[j].has("with") and int(steps[j].with) == int(clear.with) and steps[j].has("cell"):
					removed[steps[j].cell] = maxf(float(steps[j].get("offset", 0.0)) - float(clear.get("offset", 0.0)), 0.0) + POP_FALL_GAP
		# IR-188 / IR-224 (CHANGED 27 Dec 2026, playtest B): every clear of the same round counts: a cell cleared by an EARLIER clear is free from its own pop start, so the step starts with the first clear of the round
		var anchor: int = c
		var round_clears: Array[int] = []
		var probe: int = c - 1
		while probe >= 0:
			var pt: String = String(steps[probe].type)
			if pt == "clear":
				if steps[probe].has("with") and not bool(steps[probe].get("round_with", false)):
					break
				round_clears.append(probe)
				anchor = probe
			elif (pt == "fire" or pt == "wait") and bool(steps[probe].get("finale_stage", false)):
				pass   # IR-241: the Rockets that share one fall stage (more than 6 leftover moves) clear together
			elif not ["dew_given", "hit", "obstacle_cleared", "debris", "shake", "collect", "gourd_opened", "cart_free", "cart_roll_off", "special", "spark", "goal_done", "light_up", "squash", "ally_free"].has(pt):
				break
			probe -= 1
		if anchor != c:
			var st_now: Array[float] = start_times(steps)
			var shift: float = st_now[c] - st_now[anchor]
			for cell in removed.keys():
				removed[cell] = float(removed[cell]) + shift
			for e in round_clears:
				var ec: Dictionary = steps[e]
				if not ec.has("delays") or (ec.delays as Array).is_empty():
					ec["delays"] = _column_pop_delays(ec)
				var own: Array = ec.delays
				for k in range((ec.cells as Array).size()):
					if not removed.has(ec.cells[k]):
						removed[ec.cells[k]] = (st_now[e] - st_now[anchor]) + (float(own[k]) if k < own.size() else 0.0) + POP_FALL_GAP
		var ready: Dictionary = {}   # column -> when its last cleared cell is gone
		for cell in removed:
			ready[cell.x] = maxf(float(ready.get(cell.x, 0.0)), float(removed[cell]))
		var column_wait: Dictionary = {}
		var move_when: Dictionary = {}   # IR-188: final cell -> when the cells on that piece's own path are clear (not the whole column)
		var leave_when: Dictionary = {}  # cell -> when the piece standing there starts to fall (a new piece can enter after)
		if kind == "fall":
			move_when = _move_ready(s.moves, removed)
			var origin_of: Dictionary = _fall_origins(s.moves)
			for to in move_when:
				column_wait[(to as Vector2i).x] = maxf(float(column_wait.get((to as Vector2i).x, 0.0)), float(move_when[to]))
				leave_when[origin_of[to]] = float(move_when[to])
		else:
			for x in s.column_delays:
				column_wait[x] = float(ready.get(x, 0.0))
		var longest: float = 0.0
		for x in column_wait:
			longest = maxf(longest, float(column_wait[x]))
		var own_waits: Dictionary = {}
		if kind == "spawn":   # a refill with no fall: each new piece has its own wait
			own_waits = _spawn_waits(s, removed, column_wait, 0.0, {}, SPAWN_HEAD_START * float(s.fall_time))
			for cell in own_waits:
				column_wait[cell.x] = minf(float(column_wait.get(cell.x, 99.0)), float(own_waits[cell]))
			longest = 0.0
			for cell in own_waits:
				longest = maxf(longest, float(own_waits[cell]))
		var first: float = INF   # the step starts when its first piece is ready; the others wait the difference
		if kind == "fall":
			for to in move_when:
				if float(move_when[to]) >= 0.0:   # a piece that crosses none of this clear's cells does not set the step's start
					first = minf(first, float(move_when[to]))
			for j in range(f + 1, steps.size()):   # IR-224: the new pieces that fall with it may be ready earlier than the pieces that fall
				if String(steps[j].type) == "spawn" and int(steps[j].get("with", -1)) == f:
					first = minf(first, _first_spawn_wait(steps[j], removed, leave_when))
					break
		else:
			for x in column_wait:
				first = minf(first, float(column_wait[x]))
			if kind == "spawn":   # IR-224: a piece that grows in its own cell is ready at its own pop
				first = minf(first, _first_spawn_wait(s, removed, {}))
		if first == INF:
			first = 0.0
		for x in column_wait:
			column_wait[x] = maxf(float(column_wait[x]) - first, 0.0)
		longest = maxf(longest - first, 0.0)
		s["with"] = anchor
		s["offset"] = first
		s["staggered"] = true   # the timeline moves each piece at its own column's time
		s["column_delays"] = column_wait
		s["duration"] = float(s.fall_time) + longest
		s["base_duration"] = s["duration"]
		if kind == "fall":
			var per_move: Dictionary = {}
			for to in move_when:
				per_move[to] = maxf(float(move_when[to]) - first, 0.0)
			s["move_delays"] = per_move
		if kind == "spawn":
			s["cell_delays"] = _spawn_waits(s, removed, column_wait, first, {}, SPAWN_HEAD_START * float(s.fall_time))
			_place_in_cells(s, removed, first)
		# a spawn that fell together with this fall follows it
		for j in range(f + 1, steps.size()):
			var sp: Dictionary = steps[j]
			if String(sp.type) == "spawn" and int(sp.get("with", -1)) == f:
				sp["column_delays"] = column_wait
				sp["staggered"] = true
				sp["duration"] = s["duration"]
				sp["base_duration"] = s["duration"]
				sp["cell_delays"] = _spawn_waits(sp, removed, column_wait, first, leave_when)
				_place_in_cells(sp, removed, first)
				break


## Each new piece starts when every cleared cell above it (and its own) is gone.
static func _spawn_waits(spawn: Dictionary, removed: Dictionary, column_wait: Dictionary, first: float, leave_when: Dictionary = {}, head_start: float = 0.0) -> Dictionary:
	var out: Dictionary = {}
	for p in spawn.pieces:
		var cell: Vector2i = p.cell
		var wait: float = 0.0
		var found: bool = false
		for r in removed:
			if r.x == cell.x and r.y <= cell.y:
				# a piece that falls in from above the board reaches the cells above its own late in its fall, so it may start before they are clear
				wait = maxf(wait, float(removed[r]) - (head_start if r != cell else 0.0))
				found = true
		if leave_when.has(cell):   # the piece that stands there must have left first
			wait = maxf(wait, float(leave_when[cell]))
			found = true
		out[cell] = maxf(wait - first, 0.0) if found else float(column_wait.get(cell.x, 0.0))
	return out


## The clear step with per-cell delays that the fall/spawn at `index` belongs to, or -1 (only steps that add looks may lie between them).
static func _timed_clear_before(steps: Array[Dictionary], index: int) -> int:
	for j in range(index - 1, -1, -1):
		var t: String = String(steps[j].type)
		if t == "clear":
			return -1 if (bool(steps[j].get("skip_pop", false)) or steps[j].has("glide_to")) else j   # IR-188: every pop that frees cells counts, not only a Rocket beam's
		if (t == "fire" or t == "wait") and bool(steps[j].get("finale_stage", false)):
			continue   # IR-241: the fires of a finale stage (a Rocket's chain too) are looked past: the fall belongs to the stage's clears
		if not ["dew_given", "hit", "obstacle_cleared", "debris", "shake", "collect", "gourd_opened", "cart_free", "cart_roll_off", "special_bounce", "crane_react", "crane_thud", "light_up", "goal_done", "spark", "special", "ally_free"].has(t):
			return -1
	return -1


## IR-180: the clear after a Rocket beam starts WITH the beam; each cell pops when the beam front reaches it ("delays", seconds after the beam starts).
static func _attach_beam_delays(clear_step: Dictionary, fire: Dictionary, fire_index: int, other: Dictionary = {}) -> void:
	var delays: Array[float] = []
	var longest: float = 0.0
	for c in clear_step.cells:
		var d: float = _beam_seconds(fire, c)
		if not other.is_empty() and (other.cells as Array).has(c) and (not (fire.cells as Array).has(c) or c == other.cell):   # IR-371: the second beam of Rocket + Rocket pops its own line (both start together)
			d = _beam_seconds(other, c)
		delays.append(d)
		longest = maxf(longest, d)
	clear_step["delays"] = delays
	clear_step["with"] = fire_index
	clear_step["beam_clear"] = true   # IR-180: only Rocket beams pop cell by cell and refill column by column
	clear_step["blocks"] = false
	clear_step["lead"] = longest + float(clear_step.duration)


## Seconds after the beam of `fire` starts until its front reaches `cell`.
static func _beam_seconds(fire: Dictionary, cell: Vector2i) -> float:
	var beam: Dictionary = fire.beam
	var origin: Vector2i = fire.cell
	var travel: float = float(fire.get("travel", fire.duration))
	var share: float = 1.0
	if String(fire.get("direction", "row")) == "row":
		var end: float = float((beam.to as Vector2).x) if cell.x > origin.x else float((beam.from as Vector2).x)
		share = float(cell.x - origin.x) / (end - float(origin.x))
	else:
		var end: float = float((beam.to as Vector2).y) if cell.y > origin.y else float((beam.from as Vector2).y)
		share = float(cell.y - origin.y) / (end - float(origin.y))
	return travel * clampf(share, 0.0, 1.0)


## IR-222: the picture effect of a hit or a cleared obstacle starts at the cause time of its cell (the pop start of the cell, or the beam's contact time for a cell
## that holds no piece) and holds nothing back: no fall and no next step waits for it. A pillar or other multi-cell obstacle starts at its earliest covered cell.
## A hit that already plays inside a Crane landing keeps that place. Looks only: the events are not touched.
static func _time_hits(steps: Array[Dictionary]) -> void:
	var starts: Array[float] = start_times(steps)
	for i in range(steps.size()):
		var s: Dictionary = steps[i]
		var kind: String = String(s.type)
		if (kind != "hit" and kind != "obstacle_cleared") or s.has("with"):
			continue
		var footprint: Array[Vector2i] = []
		var rect: Variant = s.get("rect")
		if rect is Rect2i:
			footprint = rect_cells(rect)
		if footprint.is_empty():
			footprint.append(s.cell)
		var when: float = _cause_time(steps, starts, i, footprint)
		if when < 0.0:
			continue
		var anchor: int = int(_cause_anchor.get("step", -1))
		if anchor < 0:
			continue
		s["with"] = anchor
		s["offset"] = maxf(when - starts[anchor], 0.0)
		s["blocks"] = false
		s["lead"] = 0.0
		s["cause_time"] = when


## Filled by _cause_time: the step an effect plays "with" (its start is that step's start plus an offset).
static var _cause_anchor: Dictionary = {}


## The absolute second the earliest cell of `footprint` is struck for the hit step `i`: the pop start in the latest clear before it that lists one of the cells,
## else the contact time of the beam, blast or landing before it. -1 when nothing explains it. Sets `_cause_anchor`.
static func _cause_time(steps: Array[Dictionary], starts: Array[float], i: int, footprint: Array[Vector2i]) -> float:
	_cause_anchor = {}
	var beside: Dictionary = {}   # IR-222 (1a): the nearest earlier clear that does not list the cell: the match beside an obstacle is its cause
	var skip: Array[String] = ["hit", "obstacle_cleared", "debris", "dew_given", "gourd_opened", "collect", "cart_free", "cart_roll_off", "shake", "spark", "squash", "special", "light_up", "ally_free", "pop_span", "wait", "goal_done"]
	for j in range(i - 1, -1, -1):
		var p: Dictionary = steps[j]
		var t: String = String(p.type)
		if t == "clear" or t == "wave":
			var best: float = INF
			var cells: Array = p.cells
			var delays: Array = p.get("delays", [])
			if t == "wave":
				delays = p.get("pop_delays", [])
			for c in footprint:
				var k: int = cells.find(c)
				if k >= 0:
					var d: float = float(delays[k]) if delays.size() == cells.size() else 0.0
					if t == "wave":
						d += float(p.get("pop", 0.0))
					best = minf(best, starts[j] + d)
			if best < INF:
				_cause_anchor = {"step": j}
				return best
			if beside.is_empty() and t == "clear" and not bool(p.get("skip_pop", false)):
				var earliest: float = INF
				for k in range(cells.size()):
					earliest = minf(earliest, starts[j] + (float(delays[k]) if delays.size() == cells.size() else 0.0))
				beside = {"step": j, "when": earliest}
			continue
		if t == "fire":
			var n: String = String(p.get("name", ""))
			if n == "rocket_fire" or n == "blast" or n == "crane_landing":
				var first: float = INF
				for c in footprint:
					first = minf(first, _hit_time(steps, starts, j, c))
				_cause_anchor = {"step": j}
				return first
			return _beside_cause(beside)
		if skip.has(t):
			continue
		return _beside_cause(beside)
	return _beside_cause(beside)


## IR-222 (1a): an obstacle beside a match: its effect starts at the pop start of the nearest clear before it.
static func _beside_cause(beside: Dictionary) -> float:
	if beside.is_empty():
		return -1.0
	_cause_anchor = {"step": int(beside.step)}
	return float(beside.when)


## IR-165 / IR-180: while the later cells of a beam's line are still popping, the plan has a step that draws nothing (so no dead stretch shows between the beam and the next step).
## The hold is a wait that never blocks; it starts when the first pop ends and runs until the last one does.
static func _cover_beam_pops(steps: Array[Dictionary]) -> void:
	var starts: Array[float] = start_times(steps)
	var extra: Array[Dictionary] = []
	for i in range(steps.size()):
		var s: Dictionary = steps[i]
		if not bool(s.get("beam_clear", false)) and not (String(s.type) == "clear" and s.has("delays") and not bool(s.get("skip_pop", false)) and _longest_of(s.delays) > float(s.duration) + 0.001):   # IR-224: a ball or blast clear whose pops outlast the step is covered the same way
			continue
		var longest: float = 0.0
		for d in s.delays:
			longest = maxf(longest, float(d))
		if longest > 0.0:
			extra.append({"type": "pop_span", "at": starts[i] + float(s.duration), "duration": longest, "blocks": false, "lead": 0.0})   # draws nothing: it only says the line is still popping
	if extra.is_empty():
		return
	var at_end: int = steps.size() - 1 if String(steps[steps.size() - 1].type) == "sync" else steps.size()
	for e in extra:
		steps.insert(at_end, e)
		at_end += 1


## IR-180: a Crane's own cell is empty from its take-off, but the logic refills it only after the Crane has landed. The picture does not wait: the pieces above
## drop one cell into the hole at take-off and a new piece enters at the top (an extra fall + spawn at that moment); the real fall afterwards starts from there
## and every piece ends on the cell the logic says.
static func _early_refills(steps: Array[Dictionary]) -> void:
	var pairs: Array[Vector3i] = []   # (fall, its spawn, first step of its group)
	var group_start: int = 0
	for i in range(steps.size()):
		if String(steps[i].type) == "fall":
			var sp: int = -1
			for k in range(i + 1, steps.size()):
				if String(steps[k].type) == "spawn" and int(steps[k].get("with", -1)) == i:
					sp = k
			pairs.append(Vector3i(i, sp, group_start))
			group_start = i + 1
	for p in pairs:
		_early_refill_one(steps, p.x, p.y, p.z)


static func _early_refill_one(steps: Array[Dictionary], f: int, s_index: int, first: int) -> void:
	var starts: Array[float] = start_times(steps)
	var holes: Array[Dictionary] = []   # {"cell", "t"}
	for j in range(first, f):
		var s: Dictionary = steps[j]
		if String(s.type) == "clear" and not bool(s.get("skip_pop", false)) and not s.has("glide_to") and not s.has("with") and starts[f] - starts[j] > 0.3:
			# IR-224: a cell a pop empties early in a long chain (Crane flights follow) is refilled in the frame its pop starts, not after the whole chain has landed
			var crane_between: bool = false   # only a Crane's flight makes the wait long enough to matter (IR-180 test 4); serial obstacle hits keep the old order
			for k2 in range(j + 1, f):
				if String(steps[k2].type) == "fire" and String(steps[k2].get("name", "")).begins_with("crane"):
					crane_between = true
			if not crane_between:
				continue
			var per_column: Dictionary = {}   # one hole at a time: a column that loses several cells waits for the real fall (the one-hole refill would stack its pieces)
			for c0 in s.cells:
				per_column[(c0 as Vector2i).x] = int(per_column.get((c0 as Vector2i).x, 0)) + 1
			for k in range(s.cells.size()):
				var popped: Vector2i = s.cells[k]
				if int(per_column.get(popped.x, 0)) > 1:
					continue
				if (s.get("lifted", []) as Array).has(popped):
					continue
				var pop_at: float = starts[j] + (float((s.delays as Array)[k]) if s.has("delays") and (s.delays as Array).size() == s.cells.size() else 0.0)
				var known_pop: int = -1
				for n in range(holes.size()):
					if holes[n].cell == popped:
						known_pop = n
				var pop_hole: Dictionary = {"cell": popped, "t": pop_at}
				if known_pop >= 0:
					holes[known_pop] = pop_hole
				else:
					holes.append(pop_hole)
			continue
		if String(s.type) == "fire" and String(s.get("name", "")) == "crane_takeoff" and starts[f] - starts[j] > 0.3 and _slot_refills_early(steps):   # OQ-312 (27 Dec): a single Crane, and (OQ-313 B) each Crane of Crane + Crane, lets its slot refill at take-off; Orb + Crane, Crane + Firecracker, Crane + Rocket keep the wait for the landing
			var known: int = -1   # one hole per cell: the latest take-off from it counts
			for k in range(holes.size()):
				if holes[k].cell == s.get("from", s.cell):
					known = k
			var hole: Dictionary = {"cell": s.get("from", s.cell), "t": starts[j] + FALL_GAP, "takeoff": true}
			if known >= 0:
				holes[known] = hole
			else:
				holes.append(hole)
			if s.has("pick_up") and (s.pick_up as Vector2i).x != (s.get("from", s.cell) as Vector2i).x:   # IR-353: (a pick-up in the slot's own column keeps the one-hole rule) the cell of the special the Crane carries away is vacated in the same frame: its column refills at the take-off too
				var pick_cell: Vector2i = s.pick_up
				var known_pick: int = -1
				for k3 in range(holes.size()):
					if holes[k3].cell == pick_cell:
						known_pick = k3
				var pick_hole: Dictionary = {"cell": pick_cell, "t": starts[j] + FALL_GAP, "takeoff": true}
				if known_pick >= 0:
					holes[known_pick] = pick_hole
				else:
					holes.append(pick_hole)
	if holes.is_empty():
		return
	var fall: Dictionary = steps[f]
	var spawn: Dictionary = steps[s_index] if s_index >= 0 else {}
	var entries: Array = (fall.moves as Array)   # {"from", "to"} per piece, edited in place
	var pieces: Array = (spawn.get("pieces", []) as Array).duplicate() if not spawn.is_empty() else []
	var extra: Array[Dictionary] = []
	for h in holes:
		var hole: Vector2i = h.cell
		# OQ-313 (C): a later clear above the hole (a Crane aimed at its own column) keeps its piece on screen until it is cleared: only the pieces BELOW that cell drop at take-off
		var block_row: int = _later_clear_row(steps, starts, hole, float(h.t), f)
		if block_row < 0 and not bool(h.get("takeoff", false)) and _clear_shows_later(steps, starts, hole, float(h.t)):
			continue   # a later clear in this column (after this fall) still has pieces on screen: wait for the real fall
		if _orb_pops_column_later(steps, f, hole):
			continue   # IR-355: the Orb's clear (a later step) pops a cell of this column: no piece is dropped into a cell the Orb pops afterwards
		var shifted: Array[Dictionary] = []
		var top: int = hole.y
		for m in entries:
			var from: Vector2i = m["from"]
			if from.x == hole.x and from.y < hole.y and from.y > block_row and from.y + 1 <= (m["to"] as Vector2i).y:
				shifted.append({"from": from, "to": from + Vector2i(0, 1)})
				m["from"] = from + Vector2i(0, 1)
				top = mini(top, from.y)
		var arrive: Vector2i = Vector2i(hole.x, top)   # the cell the new piece enters (the top one that is now free)
		var pick: int = -1   # the refill piece of this column that ends lowest goes first
		for k in range(pieces.size()):
			var c: Vector2i = pieces[k].cell
			if block_row < 0 and c.x == hole.x and (pick < 0 or c.y > (pieces[pick].cell as Vector2i).y):
				pick = k
		if shifted.is_empty() and pick < 0:
			continue
		var fresh: Dictionary = {}
		if pick >= 0:
			fresh = pieces[pick]
			pieces.remove_at(pick)
			entries.append({"from": arrive, "to": fresh.cell})
		var step_f: Dictionary = fall_step_for(shifted)
		step_f["at"] = float(h.t)
		step_f["blocks"] = false
		step_f["lead"] = 0.0
		extra.append(step_f)
		if pick >= 0:
			var step_s: Dictionary = _spawn_step([{"cell": arrive, "look": fresh.look}], [arrive] as Array[Vector2i], step_f, -1)
			step_s["at"] = float(h.t)
			step_s["blocks"] = false
			step_s["lead"] = 0.0
			extra.append(step_s)
	# moves that no longer move (the early drop was the whole fall) leave the real fall
	var kept: Array = []
	for m in entries:
		if m["from"] != m["to"]:
			kept.append(m)
	fall["moves"] = kept
	if not spawn.is_empty():
		spawn["pieces"] = pieces
	var at_end: int = steps.size() - 1 if String(steps[steps.size() - 1].type) == "sync" else steps.size()
	for e in extra:
		steps.insert(at_end, e)
		at_end += 1


## IR-180: after Jade Orb + Jade Orb every cell is refilled where it stands, as soon as the wave has taken its piece (a short grow-in, no long fall from above
## through pieces that are still there). Each new piece starts at its own cell's pop end.
static func _refill_with_wave(steps: Array[Dictionary]) -> void:
	for w in range(steps.size()):
		if String(steps[w].type) != "wave":
			continue
		for i in range(w + 1, steps.size()):
			var s: Dictionary = steps[i]
			if String(s.type) != "spawn" or s.has("with"):
				continue
			var removed: Dictionary = {}
			var cells: Array = steps[w].cells
			for k in range(cells.size()):
				removed[cells[k]] = float((steps[w].pop_delays as Array)[k]) + POP_FALL_GAP + float(steps[w].get("refill_lag", 0.0))   # IR-349: after the old piece began to leave; IR-224: a cell counts as gone at the START of its pop
			var waits: Dictionary = {}
			var rise: Dictionary = {}
			var longest: float = 0.0
			for p in s.pieces:
				var c: Vector2i = p.cell
				if not removed.has(c):
					waits[c] = 0.0
					continue
				waits[c] = float(removed[c])
				for _again in range(removed.size()):   # IR-224: no cell above in the column starts to pop in the frame right after this piece starts (a piece starts at or after the pops it knows)
					var moved_on: bool = false
					for r in removed:
						if (r as Vector2i).x == c.x and (r as Vector2i).y < c.y and float(removed[r]) > float(waits[c]) + 0.0001 and float(removed[r]) <= float(waits[c]) + FALL_GAP + 0.0003:
							waits[c] = float(removed[r])
							moved_on = true
					if not moved_on:
						break
				rise[c.x] = 0
				longest = maxf(longest, float(waits[c]))
			s["rise"] = rise
			s["cell_delays"] = waits
			s["column_delays"] = {}
			s["fall_time"] = 0.2
			s["grow_time"] = 0.2
			s["staggered"] = true
			s["with"] = w
			s["offset"] = 0.0
			s["duration"] = longest + 0.2
			s["base_duration"] = s["duration"]
			break


## IR-355: true when a clear step after step `f` that belongs to an Orb fire pops a cell at or above `hole` in its column.
static func _orb_pops_column_later(steps: Array[Dictionary], f: int, hole: Vector2i) -> bool:
	for k in range(f + 1, steps.size()):
		var s: Dictionary = steps[k]
		if String(s.type) != "clear" or not s.has("with"):
			continue
		var w: int = int(s.get("with", -1))
		if w < 0 or w >= steps.size() or String(steps[w].type) != "fire" or not ["orb_fire", "rocket_fire"].has(String(steps[w].get("name", ""))):   # IR-380: a Rocket beam pops the pieces above the hole too (a piece keeps its picture until its own pop)
			continue
		for c in s.cells:
			if (c as Vector2i).x == hole.x and (c as Vector2i).y <= hole.y:
				return true
	return false


## The lowest row (largest y) of a clear in `hole`'s column, at or above it, that is still on screen after `t` (-1 when there is none): the pieces above it cannot drop yet.
static func _later_clear_row(steps: Array[Dictionary], starts: Array[float], hole: Vector2i, t: float, before_fall: int) -> int:
	var row: int = -1
	for k in range(before_fall):   # a clear after the fall (a cascade) does not hold the drop back: the pieces are where the logic puts them by then
		var s: Dictionary = steps[k]
		if String(s.type) != "clear" or starts[k] <= t + 0.0005:
			continue
		for c in s.cells:
			if (c as Vector2i).x == hole.x and (c as Vector2i).y <= hole.y:
				row = maxi(row, (c as Vector2i).y)
	return row


## True when a clear in `hole`'s column, at or above it, is still on screen after `t`.
static func _clear_shows_later(steps: Array[Dictionary], starts: Array[float], hole: Vector2i, t: float) -> bool:
	for k in range(steps.size()):
		var s: Dictionary = steps[k]
		if String(s.type) != "clear":
			continue
		if starts[k] <= t + 0.0005:   # IR-224: a pop that has already started is a dying picture on the fade layer: it holds nothing back; only a later pop does
			continue
		for c in s.cells:
			if (c as Vector2i).x == hole.x and (c as Vector2i).y <= hole.y:
				return true
	return false


## IR-188: seconds after a plain clear starts that each of its cells starts to pop: the same 0.02 s a column stagger as the falls (IR-147), so a column's fall
## starts the moment its own cells are gone. A clear that glides into a special (IR-187) pops all at once.
static func _column_pop_delays(clear: Dictionary) -> Array[float]:
	var columns: Array[int] = []
	for c in clear.cells:
		if not columns.has((c as Vector2i).x):
			columns.append((c as Vector2i).x)
	var by_column: Dictionary = column_delays(columns)
	var out: Array[float] = []
	for c in clear.cells:
		out.append(0.0 if clear.has("glide_to") else float(by_column[(c as Vector2i).x]))
	return out


## Final cell -> the cell its piece started from, following the chain of moves (the same way PictureTimeline reads a fall).
static func _fall_origins(moves: Array) -> Dictionary:
	var origin: Dictionary = {}
	for m in moves:
		var from: Vector2i = m["from"]
		var to: Vector2i = m["to"]
		var start: Vector2i = origin.get(from, from)
		origin.erase(from)
		origin[to] = start
	var out: Dictionary = {}
	for to in origin:
		if origin[to] != to:
			out[to] = origin[to]
	return out


## IR-188 (3): when each falling piece may start, in seconds after its clear starts: when every cleared cell on its own path is gone, and every piece that stands
## on its path has started to fall (lowest piece first). `removed`: cleared cell -> second its picture is gone.
static func _move_ready(moves: Array, removed: Dictionary) -> Dictionary:
	var origin_of: Dictionary = _fall_origins(moves)
	var order: Array = origin_of.keys()
	order.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.y > b.y)   # lowest piece first
	var out: Dictionary = {}
	for to in order:
		var from: Vector2i = origin_of[to]
		var when: float = -1.0   # -1: it crosses none of the cleared cells and waits for no piece
		for r in removed:
			if (r as Vector2i).x == (to as Vector2i).x and (r as Vector2i).y > from.y and (r as Vector2i).y <= (to as Vector2i).y:
				when = maxf(when, float(removed[r]))
		for other in order:
			if other != to and (other as Vector2i).x == (to as Vector2i).x and out.has(other):
				var o_from: Vector2i = origin_of[other]
				if o_from.y > from.y and o_from.y <= (to as Vector2i).y:
					when = maxf(when, float(out[other]))
		out[to] = when
	return out


## IR-187: a special made by a match appears in the frame the match starts to clear (t0): its step starts WITH the clear, grows 0.4 to 1.0 in 0.35 s, and the
## clear no longer pops its pieces: they glide to the special's cell and are gone at t0 + 0.15 s. Nothing here holds the next step back.
static func _grow_with_clear(steps: Array[Dictionary], made: Dictionary) -> void:
	var c: int = steps.size() - 1
	while c >= 0 and ["dew_given", "hit", "obstacle_cleared", "debris", "shake", "collect", "gourd_opened", "cart_free", "cart_roll_off", "goal_done", "light_up", "spark", "squash", "ally_free"].has(String(steps[c].type)):   # IR-187 (3a): any effect step between the clear and the special
		c -= 1
	if c < 0 or String(steps[c].type) != "clear":
		return
	var clear: Dictionary = steps[c]
	if clear.has("with") or clear.has("delays") or bool(clear.get("skip_pop", false)) or not clear.has("scale_keys"):
		return   # a clear of another kind (an effect's pops): the special just appears
	var cell: Vector2i = made.cell
	var glide: Array[Vector2i] = []
	for k in clear.cells:
		if k != cell and not (clear.lifted as Array).has(k):
			glide.append(k)
	clear.erase("scale_keys")
	clear["duration"] = GLIDE_TIME
	clear["glide_to"] = cell
	clear["glide_cells"] = glide
	clear["glide_fade"] = GLIDE_FADE.duplicate()   # IR-187 (3): over the last 0.05 s a glider fades to alpha 0 and shrinks to 0.6
	made["with"] = c
	made["offset"] = 0.0
	made["blocks"] = false
	made["lead"] = 0.0
	made["duration"] = GROW_TIME
	made["grow"] = {"from": GROW_FROM, "duration": GROW_TIME, "peak": GROW_PEAK}
	made["quiet_until"] = QUIET_TIME


## The clear step with a glide (IR-187) that the fall or spawn at `index` follows, or -1.
static func _glide_clear_before(steps: Array[Dictionary], index: int) -> int:
	for j in range(index - 1, -1, -1):
		var t: String = String(steps[j].type)
		if t == "clear":
			return j if steps[j].has("glide_to") else -1
		if not ["dew_given", "hit", "obstacle_cleared", "debris", "shake", "collect", "gourd_opened", "special_bounce", "crane_react", "crane_thud", "cart_free", "cart_roll_off", "special", "spark", "squash", "goal_done", "light_up", "ally_free"].has(t):
			return -1
	return -1


static func _longest_of(list: Array) -> float:
	var most: float = 0.0
	for d in list:
		most = maxf(most, float(d))
	return most


const IN_PLACE_LIMIT: float = 0.06   # IR-224: a new piece that would wait longer than this after its own cell's pop for the cells above it to pop grows in place instead
const IN_PLACE_TIME: float = 0.2     # ... in this long (as after Orb + Orb, IR-180)


## IR-224: a fully cleared column whose far cells pop LATER than the near ones (a beam that travels away from the middle) would leave the middle cells empty until the far end
## has popped. Such a new piece does not fall from above: it grows in its own cell from the frame that cell's pop starts. Marks the spawn step ("in_place": cells) and gives
## the piece its own cell's time. `removed` = cleared cell -> seconds after the clear starts that it pops; `first` = the step's offset after the clear.
static func _place_in_cells(spawn: Dictionary, removed: Dictionary, first: float) -> void:
	var delays: Dictionary = spawn.get("cell_delays", {})
	var in_place: Array[Vector2i] = []
	for p in spawn.pieces:
		var c: Vector2i = p.cell
		if bool(p.get("held", false)) or not removed.has(c):
			continue
		var own: float = maxf(float(removed[c]) - first, 0.0)
		if float(delays.get(c, 0.0)) - own <= IN_PLACE_LIMIT + 0.0001:
			continue
		for _again in range(removed.size()):   # no cell above starts to pop in the frame after this piece starts
			var moved_on: bool = false
			for r in removed:
				if (r as Vector2i).x == c.x and (r as Vector2i).y < c.y and float(removed[r]) - first > own + 0.0001 and float(removed[r]) - first <= own + FALL_GAP + 0.0003:
					own = float(removed[r]) - first
					moved_on = true
			if not moved_on:
				break
		delays[c] = own
		in_place.append(c)
	if in_place.is_empty():
		return
	spawn["cell_delays"] = delays
	spawn["in_place"] = in_place
	spawn["place_time"] = IN_PLACE_TIME


## IR-224: the earliest second any new piece of `spawn` may start (its own pop, the cells above it, the piece standing there leaving); INF when none waits for anything.
static func _first_spawn_wait(spawn: Dictionary, removed: Dictionary, leave_when: Dictionary) -> float:
	var first: float = INF
	for p in spawn.pieces:
		var cell: Vector2i = p.cell
		var wait: float = -1.0
		for r in removed:
			if r.x == cell.x and r.y <= cell.y:
				wait = maxf(wait, float(removed[r]))
		if leave_when.has(cell):
			wait = maxf(wait, float(leave_when[cell]))
		if removed.has(cell) and wait - float(removed[cell]) > IN_PLACE_LIMIT + 0.0001:
			wait = float(removed[cell])   # grows in place at its own cell's pop (_place_in_cells)
		if wait >= 0.0:
			first = minf(first, wait)
	return first


## IR-225: every hit step gets "fade_delay" = seconds after its start that its picture change begins, so that cells hit in the same rendered frame start 0.03 s apart
## (ObstacleFade.starts). Looks only: the events, the step order and every duration are untouched (the fade runs on the real clock and ends on its own).
static func _stagger_fades(steps: Array[Dictionary]) -> void:
	var starts: Array[float] = start_times(steps)
	var cause: Dictionary = {}
	var owner_of: Dictionary = {}
	for i in range(steps.size()):
		if String(steps[i].type) != "hit" or not ["content", "overlay", "underlay"].has(String(steps[i].get("layer", ""))):
			continue
		var key: Vector2i = steps[i].cell
		if cause.has(key):
			continue   # a second hit on one cell in the plan keeps its own start; the first one decides the stagger
		cause[key] = starts[i]
		owner_of[key] = i
	var fades: Dictionary = ObstacleFade.starts(cause)
	for key in fades:
		var i: int = int(owner_of[key])
		var delay: float = float(fades[key]) - float(cause[key])
		steps[i]["fade_delay"] = delay
		for j in range(steps.size()):   # IR-271: a lantern lit by this hit fades with it
			if String(steps[j].type) == "light_up" and int(steps[j].get("merged_hit", -1)) == i:
				steps[j]["offset"] = delay


## IR-227: true when the Hoof's flat-cut top would show opaque over a board cell in frame `k` (0 to 3) of a `booster` step.
static func hoof_top_visible(step: Dictionary, k: int) -> bool:
	return BoosterPlan.hoof_top_visible(step, k)


## IR-224: a piece never starts before a cell on its path starts to pop. When a pop on its path starts within the next frame (1/60 s), the piece waits for it.
## Looks only: a per-piece delay grows by at most one frame; the step grows with it; nothing the logic returns changes.
static func _nudge_to_pops(steps: Array[Dictionary]) -> void:
	var starts: Array[float] = start_times(steps)
	var pops: Dictionary = {}   # cell -> Array[float] absolute pop starts
	for i in range(steps.size()):
		var s: Dictionary = steps[i]
		var kind: String = String(s.type)
		if kind != "clear" and kind != "wave":
			continue
		var cells: Array = s.get("cells", [])
		var delays: Array = s.get("pop_delays", []) if kind == "wave" else s.get("delays", [])
		var lifted: Array = s.get("lifted", [])
		for k in range(cells.size()):
			if kind == "clear" and lifted.has(cells[k]):
				continue
			if not pops.has(cells[k]):
				pops[cells[k]] = []
			(pops[cells[k]] as Array).append(starts[i] + (float(delays[k]) if delays.size() == cells.size() else 0.0))
	for i in range(steps.size()):
		var s: Dictionary = steps[i]
		var kind: String = String(s.type)
		if kind == "fall" and not (s.get("move_delays", {}) as Dictionary).is_empty():
			var md: Dictionary = s.move_delays
			for m in s.moves:
				var to: Vector2i = m["to"]
				var from: Vector2i = m["from"]
				if not md.has(to):
					continue
				var path: Array[Vector2i] = []
				for y in range(from.y + 1, to.y + 1):
					path.append(Vector2i(from.x, y))
				var shift: float = _pop_shift(pops, path, starts[i] + float(md[to]))
				if shift > 0.0:
					md[to] = float(md[to]) + shift
					s["duration"] = maxf(float(s.duration), float(s.get("fall_time", 0.0)) + float(md[to]))
		elif kind == "spawn" and not (s.get("cell_delays", {}) as Dictionary).is_empty():
			var cd: Dictionary = s.cell_delays
			for p in s.pieces:
				var c: Vector2i = p.cell
				if not cd.has(c):
					continue
				var path2: Array[Vector2i] = []
				for y in range(0, c.y + 1):
					path2.append(Vector2i(c.x, y))
				var shift2: float = _pop_shift(pops, path2, starts[i] + float(cd[c]))
				if shift2 > 0.0:
					cd[c] = float(cd[c]) + shift2
					s["duration"] = maxf(float(s.duration), float(s.get("fall_time", 0.0)) + float(cd[c]))


## Seconds to add to `start` so it is not before the latest pop on `path` that starts within the next frame (0 when there is none).
static func _pop_shift(pops: Dictionary, path: Array[Vector2i], start: float) -> float:
	var latest: float = start
	for c in path:
		for p in (pops.get(c, []) as Array):
			if float(p) > latest and float(p) <= start + FALL_GAP + 0.0001:
				latest = float(p)
	return latest - start


## IR-353 (30 Dec 2026, PROVISIONAL OQ-387 b): a Crane that a match has just made (or that falls into its slot with the cascade) shows its dotted target while that cascade fall is still playing, so the
## take-off follows the fall at once and not 0.3 s later. Only WHEN the preview plays changes: the target, the item and the order are the logic events', and the take-off still waits for the fall
## (it ends before the flight starts, so nothing lands before an earlier-in-order fall into its cell). A target that is pinned (`at`, a combo, a set-off) is left alone. Looks only.
static func _parallel_crane_target(steps: Array[Dictionary]) -> void:
	for i in range(1, steps.size() - 1):
		var s: Dictionary = steps[i]
		if String(s.type) != "fire" or String(s.get("name", "")) != "crane_target" or s.has("at") or s.has("with") or bool(s.get("combo", false)):
			continue
		var nxt: Dictionary = steps[i + 1]
		if String(nxt.type) != "fire" or String(nxt.get("name", "")) != "crane_takeoff" or nxt.has("at") or nxt.has("with") or bool(nxt.get("set_off", false)) or bool(nxt.get("combo", false)):
			continue
		var f: int = -1
		for k in range(i - 1, -1, -1):
			if not steps[k].get("blocks", true):
				continue
			if (String(steps[k].type) == "fall" and not (steps[k].moves as Array).is_empty() or String(steps[k].type) == "spawn") and not steps[k].has("at"):
				f = k
			break
		if f < 0:
			continue
		s["with"] = f
		s["offset"] = 0.0


## OQ-312: a slot a converted Crane vacates is held from its take-off to its landing; the new piece for a TOP cell (nothing above it to wait for) starts within a frame of that landing,
## even when the logic delivers it with a later fall. The piece leaves its spawn step and gets a step of its own. Looks only.
static func _early_top_spawns(steps: Array[Dictionary]) -> void:
	var starts: Array[float] = start_times(steps)
	var landing_of: Dictionary = {}   # slot cell -> absolute landing time of the Crane that took off from it
	var takeoff_of: Dictionary = {}   # slot cell -> absolute take-off time
	var stage_spawns: Dictionary = {}   # spawn step index -> the slot it belongs to (the first spawn after the take-off, before any other clear)
	for i in range(steps.size()):
		var t: Dictionary = steps[i]
		if String(t.type) != "fire" or String(t.get("name", "")) != "crane_takeoff":
			continue
		var slot: Vector2i = t.get("from", t.get("cell", NO_CELL))
		takeoff_of[slot] = starts[i]
		for j in range(i + 1, steps.size()):
			if String(steps[j].type) == "fire" and String(steps[j].get("name", "")) == "crane_landing":
				landing_of[slot] = starts[j]
				break
		for j in range(i + 1, steps.size()):
			var tj: String = String(steps[j].type)
			if tj == "clear" and (steps[j].cells as Array) != [slot]:
				break
			if tj == "spawn":
				stage_spawns[j] = slot
				break
	if landing_of.is_empty():
		return
	var leaves: Dictionary = {}   # cell -> earliest start of a pinned (early) fall that moves the piece standing there away
	for k in range(steps.size()):
		if String(steps[k].type) == "fall" and steps[k].has("at"):
			for m in steps[k].moves:
				if m["from"] != m["to"]:
					leaves[m["from"]] = minf(float(leaves.get(m["from"], INF)), float(steps[k].at))
	var extra: Array[Dictionary] = []
	for i in range(steps.size()):
		var s: Dictionary = steps[i]
		if String(s.type) != "spawn" or (s.get("cell_delays", {}) as Dictionary).is_empty() and not stage_spawns.has(i):
			continue
		var keep: Array = []
		for p in s.pieces:
			var c: Vector2i = p.cell
			var cd: float = float((s.get("cell_delays", {}) as Dictionary).get(c, 0.0))
			var early_at: float = -1.0
			if landing_of.has(c) and not (s.get("cell_delays", {}) as Dictionary).is_empty() and _cells_above_are_new(s, c) and starts[i] + cd - float(landing_of[c]) > FALL_GAP + 0.0005 and float(landing_of[c]) >= starts[i] - 0.5:
				early_at = float(landing_of[c])
			elif stage_spawns.has(i) and leaves.has(c) and _cells_above_are_new(s, c) and starts[i] + cd - float(leaves[c]) > FALL_GAP + 0.0005:
				var slot2: Vector2i = stage_spawns[i]   # IR-353: the refill above a Crane's slot does not wait for the landing: the piece enters in the frame the column's old top piece starts to leave
				if slot2.x == c.x and float(leaves[c]) >= float(takeoff_of[slot2]) - 0.0005 and float(leaves[c]) <= float(takeoff_of[slot2]) + 0.1:
					early_at = float(leaves[c])
			if early_at >= 0.0:
				var one: Dictionary = _spawn_step([p], [c] as Array[Vector2i], {}, -1)
				one["at"] = early_at
				one["blocks"] = false
				one["lead"] = 0.0
				extra.append(one)
				(s.rise as Dictionary)[c.x] = maxi(int((s.rise as Dictionary).get(c.x, 1)) - 1, 0)
				(s.get("cell_delays", {}) as Dictionary).erase(c)
			else:
				keep.append(p)
		s["pieces"] = keep
	var at_end: int = steps.size() - 1 if String(steps[steps.size() - 1].type) == "sync" else steps.size()
	for e in extra:
		steps.insert(at_end, e)
		at_end += 1


## True when every cell above `c` in its column belongs to a new piece of this same spawn (so nothing stands there yet when the piece for `c` starts early).
static func _cells_above_are_new(spawn: Dictionary, c: Vector2i) -> bool:
	for y in range(0, c.y):
		var found: bool = false
		for p in spawn.pieces:
			if p.cell == Vector2i(c.x, y):
				found = true
		if not found:
			return false
	return true


## IR-231 (NEW 27 Dec 2026): two or more matches the logic found in the same round (no fall or spawn between them) pop TOGETHER, not one after another:
## the cells of the second no longer wait for the first to finish before the pieces above start to fall. Looks only; events and final cells are unchanged.
static func _merge_round_clears(steps: Array[Dictionary]) -> void:
	for s in steps:
		if bool(s.get("finale", false)):
			return
	var first: int = -1
	var round_list: Array[int] = []
	for i in range(steps.size()):
		var s: Dictionary = steps[i]
		var t: String = String(s.type)
		if t == "clear" and not s.has("with") and not s.has("at") and not bool(s.get("skip_pop", false)) and not bool(s.get("beam_clear", false)):
			if first < 0:
				first = i
			else:
				s["with"] = first
				s["offset"] = 0.0
				s["blocks"] = false
				s["lead"] = float(s.duration)
				s["round_with"] = true
			round_list.append(i)
		elif not ["dew_given", "hit", "obstacle_cleared", "debris", "shake", "collect", "gourd_opened", "cart_free", "cart_roll_off", "special", "spark", "goal_done", "light_up", "squash", "crane_react", "crane_thud", "special_bounce", "ally_free"].has(t):
			_round_stagger(steps, round_list)
			round_list = []
			first = -1
	_round_stagger(steps, round_list)


## IR-147 / IR-188: the column stagger (0.02 s a column) counts across ALL the clears of one round, not per clear, so a column cleared by two matches pops at its
## one turn and the piece above it does not wait for the other match's later column (IR-233: that wait left the lowest cell empty over 0.25 s).
static func _round_stagger(steps: Array[Dictionary], round_list: Array[int]) -> void:
	if round_list.size() < 2:
		return
	var columns: Array[int] = []
	for i in round_list:
		var s: Dictionary = steps[i]
		if s.has("glide_to") or s.has("delays"):
			return
		for c in s.cells:
			if not columns.has((c as Vector2i).x):
				columns.append((c as Vector2i).x)
	var by_column: Dictionary = column_delays(columns)
	for i in round_list:
		var d: Array[float] = []
		for c in steps[i].cells:
			d.append(float(by_column[(c as Vector2i).x]))
		steps[i]["delays"] = d


## IR-232 (1): after the nudges and the sync hold a non-win plan may run a few hundredths over MOVE_PLAN_CAP: one more, very small squeeze brings it back (the same
## floors and snaps as IR-171). An Orb combo (convert, wave) and a winning move (finale) keep their own caps.
static func _final_cap(steps: Array[Dictionary]) -> void:
	for s in steps:
		var t: String = String(s.type)
		if t == "convert" or t == "wave" or bool(s.get("finale", false)) or s.has("finale_index"):
			return
	if total_duration(steps) <= MOVE_PLAN_CAP - 0.0005:
		return
	var done: Array[Dictionary] = compress_plan(steps, MOVE_PLAN_CAP - 0.002)
	for i in range(done.size()):
		steps[i] = done[i]
	PlanTiming.stamp_cause_done(steps)


## OQ-312 / OQ-313 (B): true for a single plain Crane, and for Crane + Crane (the swap that makes an extra Crane) when every Crane flies empty-handed.
static func _slot_refills_early(steps: Array[Dictionary]) -> bool:
	var n: int = _takeoff_count(steps)
	if n <= 1:
		return true
	var pair: bool = false
	for s in steps:
		var t: String = String(s.type)
		if t == "convert" or t == "wave" or t == "crane_knock":
			return false
		if t == "special" and bool(s.get("extra", false)):
			pair = true
		if t == "fire" and String(s.get("name", "")) == "crane_takeoff" and String(s.get("carried", "none")) != "none":
			return false
	return pair


## How many Crane take-offs the plan holds (a single plain Crane has one; combos with Cranes have more).
static func _takeoff_count(steps: Array[Dictionary]) -> int:
	var n: int = 0
	for s in steps:
		if String(s.type) == "fire" and String(s.get("name", "")) == "crane_takeoff":
			n += 1
	return n


## IR-243 (iv, 29 Dec 2026): the seconds the finished cart holds the move gate after its roll starts. Always 0.0: the cart cells are cleared in the logic, the roll is only a picture
## that plays on by itself, so input is accepted from the roll's first frame (never above 0.5 s).
static func cart_block(_steps: Array[Dictionary]) -> float:
	return 0.0


## IR-243 (iv): the cart rolls away at the end of the move, so the gate (still_time) opens at most 0.1 s after the roll's first frame: the roll starts no earlier than 0.06 s before the board is still.
## The roll is only a picture (the logic cleared the cart's cells); it plays on by itself after the move. Its length and the other steps' times do not change.
static func _late_cart_roll(steps: Array[Dictionary]) -> void:
	var starts: Array[float] = start_times(steps)
	var still: float = still_time(steps)
	for i in range(steps.size()):
		if String(steps[i].type) != "cart_roll_off" or not steps[i].has("with") or steps[i].has("at"):
			continue
		var want: float = still - 0.06
		if starts[i] < want:
			steps[i]["offset"] = float(steps[i].get("offset", 0.0)) + (want - starts[i])


## An early fall (a hole refilled while the chain goes on) never starts a few frames before the pop of a cell it falls into: the picture that still stands there
## pops first (the plan is read in start order, so the piece must not be on its way before the cell is cleared). Looks only.
static func _early_after_pops(steps: Array[Dictionary]) -> void:
	var starts: Array[float] = start_times(steps)
	for i in range(steps.size()):
		var s: Dictionary = steps[i]
		if not s.has("at") or s.has("with") or String(s.type) != "fall":
			continue
		var latest: float = float(s.at)
		for m in s.moves:
			var to: Vector2i = m["to"]
			for j in range(steps.size()):
				if String(steps[j].type) != "clear" or starts[j] <= float(s.at) or starts[j] > float(s.at) + 0.06:
					continue
				if (steps[j].cells as Array).has(to):
					latest = maxf(latest, starts[j])
		if latest > float(s.at):
			var shift: float = latest - float(s.at)
			steps[i]["at"] = latest
			for k in range(i + 1, steps.size()):
				if int(steps[k].get("with", -1)) == i or (steps[k].has("at") and String(steps[k].type) == "spawn" and absf(float(steps[k].at) - (latest - shift)) < 0.0005):
					if steps[k].has("at"):
						steps[k]["at"] = float(steps[k].at) + shift


const REF_KEYS: Array[String] = ["with", "depends_on", "cause", "hitter", "set_off_by", "takeoff"]   # step fields that hold the index of another step

## Inserts `step` at `index` in the middle of a plan and moves every reference (with, depends_on, ...) to a step at or after `index` one place on, so no step ends
## up pointing at its neighbour. The new step's own references are left as they are.
static func _insert_step(steps: Array[Dictionary], index: int, step: Dictionary) -> void:
	for s in steps:
		for key in REF_KEYS:
			if s.has(key) and int(s[key]) >= index:
				s[key] = int(s[key]) + 1
	steps.insert(index, step)


## A Crane's landing thud plays on the frame the Crane lands. The thud is pinned with an absolute `at` when the plan is first built; the later passes (squeeze, falls
## re-timed) move the landing and leave the thud behind, so it could play well after everything else was still (a standstill). Reads the landing again. Looks only.
static func _pin_thuds(steps: Array[Dictionary]) -> void:
	var starts: Array[float] = start_times(steps)
	for i in range(steps.size()):
		if String(steps[i].type) != "crane_thud":
			continue
		var best: int = -1
		for j in range(steps.size()):
			if String(steps[j].type) == "fire" and String(steps[j].get("name", "")) == "crane_landing" and (steps[j].get("cell", Vector2i(-9, -9)) as Vector2i) == (steps[i].cell as Vector2i):
				if best < 0 or absf(starts[j] - float(steps[i].at)) < absf(starts[best] - float(steps[i].at)):
					best = j
		if best >= 0 and absf(starts[best] - float(steps[i].at)) > 0.0005:
			steps[i]["at"] = starts[best]
			steps[i]["start"] = starts[best]


## IR-334: the look of a new piece the events never name (it is cleared again before the move ends): a plain piece of the board's first colour, never UNKNOWN_LOOK.
static func _fallback_look(after: BoardModel) -> Dictionary:
	var colors: Array = after.palette if after != null and not after.palette.is_empty() else ["R"]
	return {"kind": "plain", "color": String(colors[0]), "item": ""}


## IR-331: the plan step of one touched special. It moves 15 to 25 percent of a cell away from the source (the fire step `fire`'s cell), out BOUNCE_OUT, back BOUNCE_BACK,
## one overshoot. Looks only: no flash, no tint, no time added. `dir` is the unit vector from the source cell toward the touched cell.
static func _bounce_step(steps: Array[Dictionary], cell: Vector2i, kind: String, fire: int, t: float, cause: int) -> Dictionary:
	var source: Vector2i = steps[fire].get("cell", cell) as Vector2i if fire >= 0 and fire < steps.size() else cell
	var dir: Vector2 = Vector2(cell - source).normalized()
	if dir == Vector2.ZERO:
		dir = Vector2.RIGHT
	return {"type": "special_bounce", "cell": cell, "kind": kind, "source_cell": source, "dir": dir, "distance": BOUNCE_DISTANCE, "out": BOUNCE_OUT, "back": BOUNCE_BACK,
		"overshoots": 1, "overshoot": BOUNCE_OVERSHOOT, "start": t, "duration": BOUNCE_OUT + BOUNCE_BACK, "at": t, "blocks": false, "lead": 0.0,
		"tilt_deg": TILT_DEG * (-1.0 if dir.x < 0.0 or (dir.x == 0.0 and dir.y < 0.0) else 1.0), "hitter": fire, "cause": cause, "knock": true, "contact": t}


## IR-334: the plan never carries UNKNOWN_LOOK: a new piece whose look the events never name (cleared again before the move ends) gets a plain piece of the board's first colour.
static func _no_unknown_looks(new_pieces: Dictionary, after: BoardModel) -> void:
	for i in new_pieces:
		for p in new_pieces[i]:
			if (p as Dictionary).look == UNKNOWN_LOOK:
				p["look"] = _fallback_look(after)


## IR-332: Orb + Orb. After the swap's slide the two Orbs circle round the midpoint of their two cells for ORB_WHIRL_ROUNDS full rounds in ORB_WHIRL_TIME, glowing, and only then does
## the whole-board wave begin. A named hold (it is outside the empty-cell limit, the standstill and the move cap); Skip works during it. Looks only: no event changes.
static func orb_whirl_step(a: Vector2i, b: Vector2i) -> Dictionary:
	return {"type": "orb_whirl", "cells": [a, b], "duration": ORB_WHIRL_TIME, "rounds": ORB_WHIRL_ROUNDS, "hold": true, "hold_rule": "IR-332", "blocks": true}


## IR-332: the seconds of orb_whirl holds in a plan (they are left out of the move's length and cap, like the lantern float of IR-274, but they do hold the next step).
static func whirl_seconds(steps: Array[Dictionary]) -> float:
	var total: float = 0.0
	for s in steps:
		if String(s.type) == "orb_whirl":
			total += float(s.get("duration", 0.0))
	return total


## IR-332: where one Orb is `local` seconds into a whirl (cell units, y grows down). `from` is the cell it stands on, `other` the partner's cell: the two stay opposite each other on a circle
## round their midpoint and the angle grows steadily by 2 pi per round.
static func whirl_pos(from: Vector2i, other: Vector2i, local: float, duration: float, rounds: int) -> Vector2:
	var mid: Vector2 = (Vector2(from) + Vector2(other)) * 0.5
	var arm: Vector2 = Vector2(from) - mid
	var share: float = clampf(local / maxf(duration, 0.001), 0.0, 1.0)
	return mid + arm.rotated(TAU * float(rounds) * share)




## IR-355 (3): a converted special that waits to fire keeps its slot filled, and nothing falls into it (or out from under it) before its own fire has left the cell. A piece whose
## path crosses a waiting slot, and every piece behind it in the same column of that fall step, starts when the special leaves. Looks only: the pieces go where the logic puts them.
static func _hold_for_waiting_slots(steps: Array[Dictionary]) -> void:
	var starts: Array[float] = start_times(steps)
	var free: Dictionary = _free_map(steps, starts)
	if free.is_empty():
		return
	for i in range(steps.size()):
		var s: Dictionary = steps[i]
		if String(s.type) != "fall" or (s.moves as Array).is_empty():
			continue
		var md: Dictionary = s.get("move_delays", {})
		var cd: Dictionary = s.get("column_delays", {})
		var by_col: Dictionary = {}   # column -> its moving pieces
		for m in s.moves:
			if m["from"] != m["to"]:
				var col_list: Array = by_col.get(int(m["from"].x), [])
				col_list.append(m)
				by_col[int(m["from"].x)] = col_list
		var changed: bool = false
		var new_md: Dictionary = md.duplicate()
		for col in by_col:
			var col_moves: Array = by_col[col]
			col_moves.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["from"].y) > int(b["from"].y))   # the lowest piece first
			var wait_t: float = 0.0   # a piece waits for the slots on its own path and for every piece below it in the column (those stay put until they may move)
			for m in col_moves:
				var from2: Vector2i = m["from"]
				var to2: Vector2i = m["to"]
				var begin: float = starts[i] + float(md.get(to2, cd.get(to2.x, 0.0)))
				for y in range(from2.y + 1, to2.y + 1):
					var slot: Vector2i = Vector2i(from2.x, y)
					if free.has(slot) and float(free[slot]) > begin + 0.0005:
						wait_t = maxf(wait_t, float(free[slot]))
				if wait_t > 0.0 and wait_t - starts[i] > float(new_md.get(to2, cd.get(to2.x, 0.0))) + 0.0005:
					new_md[to2] = wait_t - starts[i]
					changed = true
		if not changed:
			continue
		s["move_delays"] = new_md
		s["staggered"] = true
		var longest: float = 0.0
		for to_k in new_md:
			longest = maxf(longest, float(new_md[to_k]) + move_time(s, to_k))
		for dk in ["duration", "base_duration"]:
			s[dk] = maxf(float(s.get(dk, 0.0)), longest)
		for j in range(i + 1, steps.size()):   # the spawn that falls with it keeps pace
			var sp: Dictionary = steps[j]
			if String(sp.type) == "spawn" and int(sp.get("with", -1)) == i:
				for dk2 in ["duration", "base_duration"]:
					sp[dk2] = maxf(float(sp.get(dk2, 0.0)), float(s.duration))
				break





## IR-189: a pinned Crane landing is the end of its flight. _blast_with_its_clear moves every pinned step after the old pop time, which can leave a landing (and its thud) BEFORE its take-off's flight has ended
## when the take-off itself was re-timed by the set-off pass. The landing goes back to take-off start + flight; the thud and any other step pinned on the same old time move with it. Looks only.
static func _relink_landings(steps: Array[Dictionary]) -> void:
	for i in range(steps.size()):
		var lf: Dictionary = steps[i]
		if String(lf.type) != "fire" or String(lf.get("name", "")) != "crane_landing" or not lf.has("at"):
			continue
		var takeoff: int = -1
		for j in range(i - 1, -1, -1):
			if String(steps[j].type) == "fire" and String(steps[j].get("name", "")) == "crane_takeoff" and steps[j].get("target", NO_CELL) == lf.get("target", lf.cell):
				takeoff = j
				break
		if takeoff < 0 or not steps[takeoff].has("at"):
			continue
		var want: float = float(steps[takeoff].at) + float(steps[takeoff].duration)
		var delta: float = want - float(lf.at)
		if absf(delta) <= 0.0005:
			continue
		var old_at: float = float(lf.at)
		for k in range(steps.size()):
			if steps[k].has("at") and absf(float(steps[k].at) - old_at) <= 0.0005 and (k == i or String(steps[k].type) == "crane_thud"):
				steps[k]["at"] = float(steps[k].at) + delta


## IR-387 / IR-381: the Firecracker a Crane carried goes off in the landing frame; its 3x3 starts to pop in the frame of the blast (the clear plays `with` the blast step, its falls follow it),
## so no old picture stays drawn over the blast. A tapped or set-off Firecracker keeps its own timing. Looks only.
static func _landing_blast_pops(steps: Array[Dictionary]) -> void:
	for i in range(1, steps.size()):
		var s: Dictionary = steps[i]
		if String(s.type) != "fire" or String(s.get("name", "")) != "blast" or s.has("at") or s.has("with") or s.has("set_off_by"):
			continue
		var last_fire: int = -1
		for k in range(i - 1, -1, -1):
			if String(steps[k].type) == "fire":
				last_fire = k
				break
		if last_fire < 0 or String(steps[last_fire].get("name", "")) != "crane_landing":
			continue
		var area: Array = s.cells
		for j in range(i + 1, steps.size()):
			var c0: Dictionary = steps[j]
			if String(c0.type) != "clear" or bool(c0.get("skip_pop", false)) or c0.has("at") or c0.has("with"):
				continue
			var cells0: Array = c0.cells
			if not cells0.is_empty() and cells0.all(func(a: Vector2i) -> bool: return area.has(a)):
				c0["with"] = i
				c0["offset"] = float(s.get("swell", 0.0))
			break


## IR-354 (4): a set-off Firecracker explodes in the frame its hop has ended (contact + 0.12 s) or, when a piece that is earlier in logic order is still falling into its 3x3, in the frame
## the last such piece lands, and its 3x3 starts to pop in that same frame (the clear plays with the blast step). Whatever was pinned after the old clear time moves by the same amount, so
## the chain keeps its order and no dead stretch is left. Looks only; the pop's own delays (centre first) are kept.
static func _blast_with_its_clear(steps: Array[Dictionary]) -> void:
	for i in range(steps.size()):
		var s: Dictionary = steps[i]
		if String(s.type) != "fire" or String(s.get("name", "")) != "blast" or not s.has("set_off_by") or not s.has("at") or bool(s.get("snap", false)):
			continue
		var starts: Array[float] = start_times(steps)
		var area: Array = s.cells
		var j_clear: int = -1
		for j in range(i + 1, steps.size()):
			var c0: Dictionary = steps[j]
			if String(c0.type) != "clear" or bool(c0.get("skip_pop", false)) or (c0.has("at") and not (int(c0.get("with", -1)) == i)):
				continue
			var cells0: Array = c0.cells
			if cells0.size() == area.size() and area.all(func(a: Vector2i) -> bool: return cells0.has(a)):
				j_clear = j
				break
		if j_clear < 0:
			continue
		var clear: Dictionary = steps[j_clear]
		var delays: Array = clear.get("delays", [])
		var centre: int = (clear.cells as Array).find(s.cell)
		var centre_delay: float = float(delays[centre]) if centre >= 0 and centre < delays.size() else 0.0
		var old_pop: float = starts[j_clear] + centre_delay
		var hop: float = -INF
		for k in range(steps.size()):
			if String(steps[k].type) == "special_bounce" and steps[k].get("cell", NO_CELL) == s.cell and starts[k] <= starts[i] + 0.0005:
				hop = maxf(hop, starts[k])
		var want: float = hop + HOP if hop > -INF else float(s.at)
		var line: Dictionary = {}
		for a in area:
			line[a] = true
		var own: Array[int] = PlanTiming._moves_with(steps, i)
		var want_full: float = want   # the same, counting the pieces above the area too (the ones that fall into it after the clear)
		for j in range(i):
			if bool(steps[j].get("snap", false)) or own.has(j):
				continue
			for pc in PlanTiming._pieces_of(steps[j], starts[j]):
				if pc.to == s.cell:
					continue
				if line.has(pc.to):
					want = maxf(want, float(pc.land))
					want_full = maxf(want_full, float(pc.land))
				elif area.any(func(a: Vector2i) -> bool: return a.x == pc.to.x and pc.to.y < a.y):
					want_full = maxf(want_full, float(pc.land))
		if want_full - want > 0.25:   # the columns above would still be waiting for pieces long after the 3x3 was cleared: the cells would stand empty, so the explosion waits for them too
			want = want_full
		var old_at: float = float(s.at)
		var target: float = want
		if clear.has("with") and int(clear.with) == i:
			target = want
		if absf(target - old_pop) <= 0.0005 and int(clear.get("with", -1)) == i:
			continue
		var shift: float = target - old_pop   # moves what was pinned after the old clear time
		var anchor: float = old_pop - 0.0005
		for k in range(i + 1, steps.size()):
			if steps[k].has("at") and float(steps[k].at) >= anchor and k != j_clear and int(steps[k].get("with", -1)) != i:
				for key in PlanTiming.ABSOLUTE_KEYS:
					if steps[k].has(key):
						steps[k][key] = float(steps[k][key]) + shift
		s["at"] = target
		var natural: float = (hop + HOP) if hop > -INF else old_at   # the frame the hop has ended
		if target > natural + 0.0005 or target > old_at + 0.0005:
			s["hold_rule"] = "IR-169"   # the explosion waits for the earlier falls into its area (named hold)
			s["hold"] = true
		clear["with"] = i   # the 3x3 pops in the frame the explosion is drawn
		clear["depends_on"] = i   # IR-189: its cause is the explosion
		clear["offset"] = centre_delay * 0.0
		starts = start_times(steps)
		_hold_columns_for_landings(steps, i, j_clear, target)
		starts = start_times(steps)


## IR-354 (4): the falls that follow a blast's 3x3 may start at the explosion, but a piece of a column starts only when the piece above its own cell (from an earlier fall) has landed there: each
## column of the follow-up fall and refill waits for the latest such landing. Looks only.
static func _hold_columns_for_landings(steps: Array[Dictionary], fire_i: int, clear_i: int, explosion: float) -> void:
	var starts: Array[float] = start_times(steps)
	var own: Array[int] = PlanTiming._moves_with(steps, fire_i)
	var chain: Array[int] = []
	for k in range(clear_i + 1, steps.size()):
		var w: int = int(steps[k].get("with", -1))
		if w == clear_i or chain.has(w):
			if String(steps[k].type) == "fall" or String(steps[k].type) == "spawn":
				chain.append(k)
	if chain.is_empty():
		return
	var land_in: Dictionary = {}   # cell -> latest landing from steps before the blast
	for j in range(fire_i):
		if bool(steps[j].get("snap", false)) or own.has(j):
			continue
		for pc in PlanTiming._pieces_of(steps[j], starts[j]):
			land_in[pc.to] = maxf(float(land_in.get(pc.to, 0.0)), float(pc.land))
	var col_wait: Dictionary = {}   # column -> time its follow-up pieces may start
	for k in chain:
		if String(steps[k].type) != "fall":
			continue
		for m in steps[k].moves:
			var from: Vector2i = m["from"]
			if land_in.has(from) and float(land_in[from]) > explosion + 0.0005:
				col_wait[from.x] = maxf(float(col_wait.get(from.x, 0.0)), float(land_in[from]))
	if col_wait.is_empty():
		return
	for k in chain:
		var s: Dictionary = steps[k]
		var longest: float = 0.0
		if String(s.type) == "fall":
			var md: Dictionary = (s.get("move_delays", {}) as Dictionary).duplicate()
			var cd: Dictionary = s.get("column_delays", {})
			for m in s.moves:
				var to: Vector2i = m["to"]
				var from2: Vector2i = m["from"]
				var cur: float = float(md.get(to, cd.get(to.x, 0.0)))
				if col_wait.has(from2.x):
					cur = maxf(cur, float(col_wait[from2.x]) - starts[k])
				md[to] = cur
				longest = maxf(longest, cur + move_time(s, to))
			s["move_delays"] = md
			s["staggered"] = true
		else:
			var sd: Dictionary = (s.get("cell_delays", {}) as Dictionary).duplicate()
			var sc: Dictionary = s.get("column_delays", {})
			for p in s.pieces:
				var cell: Vector2i = p.cell
				var cur2: float = float(sd.get(cell, sc.get(cell.x, 0.0)))
				if col_wait.has(cell.x):
					cur2 = maxf(cur2, float(col_wait[cell.x]) - starts[k])
				sd[cell] = cur2
				longest = maxf(longest, cur2 + float(p.get("time", s.get("fall_time", 0.25))))
			s["cell_delays"] = sd
			s["staggered"] = true
		for dk in ["duration", "base_duration"]:
			s[dk] = maxf(float(s.get(dk, 0.0)), longest)


## IR-353 (1): when the logic's fall into a flying Crane's slot comes BEFORE the take-off in the step list (the Crane the swap set off is replaced by a special that was just made above it), the column
## above the slot must not fall into the cell while the Crane's picture still stands there: the column's pieces (and new pieces) start in the take-off frame, in steps of their own that play
## with the take-off. Looks only: same pieces, same cells, same order.
static func _column_waits_for_takeoff(steps: Array[Dictionary]) -> void:
	var takeoffs: Array[int] = []
	for i in range(steps.size()):
		var s: Dictionary = steps[i]
		if String(s.type) == "fire" and String(s.get("name", "")) == "crane_takeoff" and not s.has("at") and not s.has("with") and not bool(s.get("finale", false)) and not bool(s.get("combo", false)) and not bool(s.get("set_off", false)):
			takeoffs.append(i)
	if takeoffs.size() != 1:
		return
	var o: int = takeoffs[0]
	var slot: Vector2i = steps[o].get("from", Vector2i(-1, -1))
	if slot.x < 0:
		return
	var falls: Array[int] = []
	var spawns: Array[int] = []
	var squashes: Array[int] = []
	for j in range(o - 1, -1, -1):
		var t: String = String(steps[j].type)
		if t == "clear" or t == "swap" or t == "wave" or t == "convert" or t == "shuffle":
			break
		if t == "fall" and not steps[j].has("at") and not (steps[j].moves as Array).is_empty():
			falls.append(j)
		elif t == "spawn" and not steps[j].has("at"):
			spawns.append(j)
		elif t == "squash":
			squashes.append(j)
	var fills: bool = false
	for p in falls:
		for m in steps[p].moves:
			if m["to"] == slot:
				fills = true
	if not fills:
		return
	var made: Array[Dictionary] = []
	var taken: Array[Vector2i] = []
	for p in falls:
		var early: Array = []
		var rest: Array = []
		for m in steps[p].moves:
			if (m["from"] as Vector2i).x == slot.x and (m["from"] as Vector2i).y <= slot.y and m["from"] != m["to"]:
				early.append((m as Dictionary).duplicate())
				taken.append(m["to"])
			else:
				rest.append(m)
		if early.is_empty():
			continue
		var fe: Dictionary = steps[p].duplicate(true)
		fe["moves"] = early
		for key in ["with", "offset", "at", "depends_on", "cause_done", "hold", "hold_rule", "lead"]:
			fe.erase(key)
		fe["with"] = o
		fe["offset"] = 0.0
		fe["blocks"] = false
		fe["lead"] = 0.0
		fe["slot_early"] = true
		fe["move_delays"] = {}
		fe["column_delays"] = {}
		fe["staggered"] = false
		var ft: float = float(steps[p].get("fall_time", FALL_BASE))
		fe["duration"] = ft
		fe["base_duration"] = ft
		made.append(fe)
		var md: Dictionary = (steps[p].get("move_delays", {}) as Dictionary).duplicate()
		for m2 in early:
			md.erase(m2["to"])
		steps[p]["moves"] = rest
		steps[p]["move_delays"] = md
	for sp in spawns:
		var keep: Array = []
		var take: Array = []
		for pc in steps[sp].pieces:
			if (pc.cell as Vector2i).x == slot.x:
				take.append((pc as Dictionary).duplicate(true))
			else:
				keep.append(pc)
		if take.is_empty():
			continue
		var se: Dictionary = steps[sp].duplicate(true)
		se["pieces"] = take
		for key in ["with", "offset", "at", "depends_on", "cause_done", "hold", "hold_rule", "lead"]:
			se.erase(key)
		se["with"] = o
		se["offset"] = 0.0
		se["blocks"] = false
		se["lead"] = 0.0
		se["slot_early"] = true
		var cdl: Dictionary = {}
		for pc2 in take:
			cdl[pc2.cell] = 0.0
		se["cell_delays"] = cdl
		se["column_delays"] = {}
		se["staggered"] = false
		var ft2: float = float(steps[sp].get("fall_time", FALL_BASE))
		se["duration"] = ft2
		se["base_duration"] = ft2
		made.append(se)
		var old_cd: Dictionary = (steps[sp].get("cell_delays", {}) as Dictionary).duplicate()
		for pc3 in take:
			old_cd.erase(pc3.cell)
		steps[sp]["pieces"] = keep
		steps[sp]["cell_delays"] = old_cd
	if made.is_empty():
		return
	var fall_time: float = float(made[0].get("duration", FALL_BASE))
	for q in squashes:
		var q_take: Array = []
		var q_keep: Array = []
		for c in steps[q].cells:
			if taken.has(c):
				q_take.append(c)
			else:
				q_keep.append(c)
		if q_take.is_empty():
			continue
		var qe: Dictionary = steps[q].duplicate(true)
		qe["cells"] = q_take
		for key in ["with", "offset", "at", "depends_on", "cause_done", "lead"]:
			qe.erase(key)
		qe["with"] = o
		qe["offset"] = fall_time
		qe["blocks"] = false
		qe["lead"] = 0.0
		made.append(qe)
		steps[q]["cells"] = q_keep
	for e in made:
		steps.append(e)


## IR-371 (31 Dec 2026): a Rocket + Rocket swap plays TWO beams, one along the row and one along the column through the swap's target `t`. Each beam is its own Rocket's:
## the Rocket that sits on the row of `t` fires the row, the other one the column (OQ-397 a: each starts at its own cell). Both Rocket pictures stay until their own
## beam starts. `cells` is the logic's combo list (the union of the two lines); each beam lists only its own line. Looks only: no event changes.
static func _add_rocket_rocket_beams(steps: Array[Dictionary], t: Vector2i, a: Vector2i, cells: Array, after: BoardModel) -> void:
	var own: Array[Vector2i] = [a, t]
	for cell in own:
		var row: bool = (cell == a and a.y == t.y) or (cell == t and a.y != t.y) or (a == t)
		var line: Array[Vector2i] = []
		for c in cells:
			if (row and (c as Vector2i).y == t.y) or (not row and (c as Vector2i).x == t.x):
				line.append(c)
		var beam: Dictionary = {"type": "fire", "name": "rocket_fire", "cell": cell, "cells": line, "duration": ROCKET_FIRE, "travel": ROCKET_FIRE,
			"direction": "row" if row else "column", "rr": true}
		beam["beam"] = _beam(cell, row, after.width, after.height)
		if cell == t:
			beam["with"] = steps.size() - 1   # both beams leave together (IR-128: at most 0.10 s apart)
			beam["offset"] = 0.0
		steps.append(beam)


## IR-372: the board's non-playable cells (a level's `.` cells). PictureTimeline hides a piece picture while its centre is over one of them.
static func _void_cells(board: BoardModel) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for y in range(board.height):
		for x in range(board.width):
			if not board.is_playable(x, y):
				out.append(Vector2i(x, y))
	return out


## IR-391: the "pop_span" steps (they draw nothing, they only say a line is still popping) were made early in the build at the plan's then times; the later passes squeeze and move the plan, and a
## stale span left the move's end (and the time input opens) far behind the last real motion (a 1 s tail with nothing moving). They are made again here, from the FINAL times of the clears.
static func _remake_pop_spans(steps: Array[Dictionary]) -> void:
	var i: int = steps.size() - 1
	while i >= 0:
		if String(steps[i].type) == "pop_span":
			steps.remove_at(i)   # they sit after every step another step can point at (only the closing sync follows), so no index shifts under a "with"
		i -= 1
	_cover_beam_pops(steps)


static func _has_finale(steps: Array[Dictionary]) -> bool:
	for s in steps:
		if bool(s.get("finale", false)):
			return true
	return false


## IR-384: the build laid a win finale out with the Rockets one after another, so a special a beam sets off (a Crane, a set-off Rocket) and the one fall after it wait for a
## moment of that old layout. With every Rocket firing in one frame those waits are idle time. Every stretch after the fire frame in which nothing moves (no fire, clear, flight
## or piece on its way) longer than 0.15 s is cut down to 0.08 s: what starts after it (the chain's offsets, pinned times, the delays of the one fall and its refill) is mapped
## through the same cut. Only start times move: order, events, durations of effects, the final board and the seeded draws stay (IR-365). Looks only.
static func _close_chain_idle(steps: Array[Dictionary], go: float) -> void:
	var head: int = -1
	for i in range(steps.size()):
		if String(steps[i].type) == "fire" and String(steps[i].get("name", "")) == "rocket_fire" and steps[i].has("finale_index"):
			head = i
			break
	if head < 0:
		return
	var starts: Array[float] = start_times(steps)
	var g0: float = starts[head]
	var ivs: Array[Array] = []
	for i in range(head, steps.size()):
		var s: Dictionary = steps[i]
		var ty: String = String(s.type)
		if starts[i] < g0 - 0.0001:
			continue
		if ty == "fall" or ty == "spawn":
			for pc in PlanTiming._pieces_of(s, starts[i]):
				ivs.append([float(pc.start) - g0, float(pc.land) - g0])
		elif StillGaps.STRICT.has(ty) and float(s.get("duration", 0.0)) > 0.0:
			ivs.append([starts[i] - g0, starts[i] + float(s.duration) - g0])
	ivs.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var cuts: Array[Array] = []   # [from tau, seconds cut]
	var reach: float = 0.0
	for iv in ivs:
		if float(iv[0]) - reach > 0.15:
			cuts.append([float(iv[0]), float(iv[0]) - reach - 0.08])
		reach = maxf(reach, float(iv[1]))
	if cuts.is_empty():
		return
	var squeeze_tau: Callable = func(tau: float) -> float:
		var out: float = tau
		for c in cuts:
			if tau >= float(c[0]) - 0.0001:
				out -= float(c[1])
		return out
	for i in range(head, steps.size()):
		var s: Dictionary = steps[i]
		var ty: String = String(s.type)
		if ty == "sync" or starts[i] < g0 - 0.0001:
			continue
		var tau_s: float = starts[i] - g0
		var new_s: float = squeeze_tau.call(tau_s)
		if ty == "fall" or ty == "spawn":
			for key in ["column_delays", "move_delays", "cell_delays"]:
				if s.has(key):
					var map: Dictionary = s[key]
					for c in map:
						map[c] = squeeze_tau.call(tau_s + float(map[c])) - new_s
			for key in ["duration", "base_duration"]:
				if s.has(key):
					var ft: float = float(s.get("fall_time", 0.0))
					s[key] = maxf(squeeze_tau.call(tau_s + float(s[key])) - new_s, ft)
		if s.has("at"):
			s["at"] = g0 + new_s
		elif s.has("with") and int(s.with) < i:
			var p: int = int(s.with)
			if starts[p] >= g0 - 0.0001:
				s["offset"] = new_s - float(squeeze_tau.call(starts[p] - g0))
			else:
				s["offset"] = float(s.get("offset", 0.0)) - (tau_s - new_s)
	PlanTiming.stamp_cause_done(steps)
