# What the board's pictures show at every moment of a move's plan (IR-162, IR-163, IR-164). Pure and static: it replays the plan's steps
# on a small model (one standing picture per cell, waiting specials, moving copies) and answers "what stands on this cell at time t?".
# The board view follows the same rules, so a test can check the plan frame by frame without a window.
# Check: run the GUT suite on res://tests/presentation (test_finale_pictures_ir162, test_crane_carry_ir163, test_no_stale_pictures_ir164).
class_name PictureTimeline
extends RefCounted

const NO_CELL: Vector2i = Vector2i(-1, -1)
const Held := preload("res://src/presentation/held_pictures.gd")
const EPS: float = 0.000001
const KIND_OF_FIRE: Dictionary = {"rocket_fire": "rocket", "blast": "firecracker", "orb_fire": "orb", "crane_takeoff": "crane"}

# A tiny cache so a test that asks for hundreds of frames builds the model once per plan.
static var _cached_steps: Array = []
static var _cached_before: Dictionary = {}
static var _cached_size: int = -1
static var _cached_model: Dictionary = {}


# ---------------------------------------------------------------- the questions

## The standing pictures on `cell` at plan time `t` (a waiting special wins over a picture held back under it).
static func pictures_at(steps: Array, cell: Vector2i, t: float, before: Dictionary = {}) -> Array[Dictionary]:
	var snap: Dictionary = _snapshot(_model(steps, before), t)
	var out: Array[Dictionary] = []
	var pic: Dictionary = _standing(snap, cell, t)
	if not pic.is_empty():
		out.append(pic)
	return out


## {cell: [picture]} for every cell that shows something standing.
static func board_at(steps: Array, t: float, before: Dictionary = {}) -> Dictionary:
	return _board_of(_snapshot(_model(steps, before), t), t)


## The moving copies at `t`: falling or swapping pieces, flying Cranes, carried specials, travelling Rocket marks. Not effects.
static func moving_at(steps: Array, t: float, before: Dictionary = {}) -> Array[Dictionary]:
	var snap: Dictionary = _snapshot(_model(steps, before), t)
	var out: Array[Dictionary] = []
	for cell in snap.slots:
		var e: Dictionary = snap.slots[cell]
		if e.phase == "moving":
			out.append(_picture(e, t, {"id": "piece:%s" % str(cell)}))
	for key in snap.free:
		var extra: Dictionary = {"id": String(key)}
		var glide: Dictionary = snap.free[key].get("glide", {})
		if not glide.is_empty():   # IR-187: where the gliding copy is, in cell units
			extra["pos"] = AnimationSteps.glide_pos(glide.from, glide.to, t - float(glide.t0))
		out.append(_picture(snap.free[key], t, extra))
	return out


## What the LOGIC says each cell shows at `t`. Built from the events (which cells are cleared, moved, made), with the times of the
## plan's steps. A piece in flight is not standing yet; a waiting special stays until its own fire.
static func expected_board_at(events: Array, t: float, steps: Array = [], before: Dictionary = {}) -> Dictionary:
	return _board_of(_snapshot(_event_model(events, steps, before), t), t)


## The pictures after Skip: the final "sync" step's grid, which is the logic board.
static func board_after_skip(steps: Array, _before: Dictionary = {}) -> Dictionary:
	var out: Dictionary = {}
	for s in steps:
		if String(s.type) == "sync":
			out.clear()
			var grid: Dictionary = s.get("grid", {})
			for c in grid:
				out[c] = [_picture({"look": grid[c], "anim": {}}, 0.0, {})]
	return out


## Seconds from the start of the plan until `cell` last changes (a piece lands there, a picture goes). 0 when it never changes.
## The finale uses this to land its Rocket only after the plain piece it replaces has come to rest.
static func settle_time(steps: Array, cell: Vector2i, before: Dictionary = {}) -> float:
	var model: Dictionary = _run(_step_ops(steps), _grid_before(steps, before), cell)   # watching one cell: no full snapshots (fast)
	return float(model.get("settled", 0.0))



# ---------------------------------------------------------------- every picture, with its layer (IR-218 to IR-221)

const GLOW_STATE: String = "orb_glow"   # IR-219 (1): an Orb that will fire (or start a combo) glows; the art orb_glow.png may arrive later, the state name stays
const PLAIN_STATE: String = "plain"
const FRAME: float = 1.0 / 60.0
const CAUSE_WINDOW: float = 0.05
const FADE_Z: int = -1   # IR-223: z of every picture on the fade layer (live pictures are 0 or more)


## Every picture of the plan at time `t`: standing, lifted copies, moving, flying and fading ones. Each is
## {id, kind, color, cell (cell units, fractional while moving), layer ("standing" | "waiting" | "moving" | "flying" | "fading"), scale, alpha, state, z, hidden, visible, home (Vector2i)}.
## `id` is one per object and stays the same while it moves, lifts, falls or pops. A swapped Crane is "waiting" (lifted) from the end of its slide until its take-off.
static func all_pictures_at(steps: Array, t: float, before: Dictionary = {}) -> Array[Dictionary]:
	var out: Array[Dictionary] = _all_pictures(_snapshot(_model(steps, before), t), t)
	_apply_bounces(steps, out, t)
	_apply_whirls(steps, out, t)
	_hide_over_voids(steps, out)
	return out


## IR-331: a touched special's picture sits off its cell along the bounce direction while its special_bounce plays. The picture on that cell of the same kind (a standing or
## waiting one, never a fading or hidden one) is moved; every other picture stays. A Crane is skipped: its lifted copy is carried by its own flight (IR-151).
static func _apply_bounces(steps: Array, pics: Array[Dictionary], t: float) -> void:
	for s in steps:
		if String(s.type) != "special_bounce" or String(s.get("kind", "")) == "crane":
			continue
		var local: float = t - float(s.get("start", s.get("at", 0.0)))
		if local <= 0.0 or local >= float(s.out) + float(s.back):
			continue
		var off: float = JuiceCurves.bounce_offset(local, float(s.distance), float(s.get("overshoot", 0.0)), float(s.out), float(s.back))
		for p in pics:
			if p.home == s.cell and p.kind == String(s.kind) and not bool(p.hidden) and ["standing", "waiting"].has(String(p.layer)):
				p["cell"] = Vector2(p.cell) + Vector2(s.dir) * off
				if String(p.layer) == "waiting":
					p["layer"] = "moving"   # a bouncing waiting special is on the move for these 0.35 s (a waiting special otherwise holds still, IR-166)
				break


## IR-332: while an orb_whirl plays, the two Orb pictures circle the midpoint of their cells (3 full rounds, steady angle) and everything else stays put.
static func _apply_whirls(steps: Array, pics: Array[Dictionary], t: float) -> void:
	for i in range(steps.size()):
		var s: Dictionary = steps[i]
		if String(s.type) != "orb_whirl":
			continue
		var typed: Array[Dictionary] = []
		typed.assign(steps)
		var start: float = float(AnimationSteps.start_times(typed)[i])
		var local: float = t - start
		if local <= 0.0 or local >= float(s.duration):
			continue
		var cells: Array = s.cells
		for k in range(2):
			for p in pics:
				if p.home == cells[k] and p.kind == "orb" and not bool(p.hidden) and ["standing", "waiting"].has(String(p.layer)):
					p["cell"] = AnimationSteps.whirl_pos(cells[k], cells[1 - k], local, float(s.duration), int(s.rounds))
					if String(p.layer) == "waiting":
						p["layer"] = "moving"
					break


static func _pic_dict(id: Variant, look: Dictionary, cell: Vector2, home: Vector2i, layer: String, scale: float, z: int, hidden: bool, snap: Dictionary, t: float, fade: bool = false) -> Dictionary:
	var kind: String = String(look.get("kind", "plain"))
	var armed: Dictionary = snap.armed
	var glow: bool = kind == "orb" and armed.has(id) and t >= float(armed[id]) - EPS
	return {"id": id, "kind": kind, "color": String(look.get("color", "")), "item": String(look.get("item", "")), "cell": cell, "home": home, "layer": layer, "scale": scale,
		"alpha": 1.0, "state": GLOW_STATE if glow else PLAIN_STATE, "z": FADE_Z if fade else z, "hidden": hidden, "visible": true, "on_fade_layer": fade}   # IR-223: a pop, glide or collection is on the fade layer, below every live picture


static func _all_pictures(snap: Dictionary, t: float) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for slot_key in snap.slots:
		var e: Dictionary = snap.slots[slot_key]
		var cell: Vector2i = e.to if slot_key is String else slot_key   # a parked piece (see fall_drop) is keyed by text
		var token: String = String(e.get("token", ""))
		if bool(e.get("lifted", false)) or token.begins_with("pop:") or token.begins_with("glide:") or String(e.phase) == "hidden":
			continue   # a lifted Crane, a popping or gliding piece are listed from their own tables
		var dissolving: bool = String((e.get("anim", {}) as Dictionary).get("kind", "")) == "pop_out"
		var layer: String = "fading" if dissolving else ("sliding" if e.phase == "moving" and bool(e.get("slide", false)) else ("moving" if e.phase == "moving" else "standing"))
		out.append(_pic_dict(e.get("id", ""), e.look, _slot_cell(e, cell, t), cell, layer, _scale_of(e.get("anim", {}), t), 2 if bool(e.get("made", false)) else 0, e.phase == "held", snap, t))
	for cell in snap.ghosts:
		var g: Dictionary = snap.ghosts[cell]
		out.append(_pic_dict(g.get("id", ""), g.look, Vector2(cell), cell, "fading" if String((g.get("anim", {}) as Dictionary).get("kind", "")) == "pop_out" else "waiting", _scale_of(g.get("anim", {}), t), 1, false, snap, t))
	for cell in snap.lifts:
		var l: Dictionary = snap.lifts[cell]
		var rise: float = AnimationSteps.CRANE_LIFT_RISE * (1.0 - pow(1.0 - clampf((t - float(l.t0)) / AnimationSteps.CRANE_LIFT_TIME, 0.0, 1.0), 2.0))
		out.append(_pic_dict(l.id, l.look, Vector2(cell) - Vector2(0.0, rise), cell, "waiting", 1.0, 1, false, snap, t))
	for token in snap.fades:
		var f: Dictionary = snap.fades[token]
		out.append(_pic_dict(f.id, f.look, Vector2(f.home), f.home, "fading", _pop_scale(f.pop, t), -1, false, snap, t, true))
	for key in snap.free:
		var e: Dictionary = snap.free[key]
		var name: String = String(key)
		if name.begins_with("glide:"):
			var glide: Dictionary = e.glide
			out.append(_pic_dict(e.id, e.look, AnimationSteps.glide_pos(glide.from, glide.to, t - float(glide.t0)), e.home, "fading", 1.0, 0, false, snap, t, true))
		elif name.begins_with("throw:"):   # IR-349: flying outward from the board centre, fading at the end
			var th: Dictionary = e.throw
			var share: float = clampf((t - float(th.t0)) / maxf(float(th.dur), 0.0001), 0.0, 1.0)
			var thrown_pic: Dictionary = _pic_dict(e.id, e.look, Vector2(e.home) + (th.dir as Vector2) * AnimationSteps.blast_offset(share, float(th.reach)), e.home, "fading", 1.0, 0, false, snap, t, true)
			thrown_pic["alpha"] = AnimationSteps.blast_alpha(share)
			out.append(thrown_pic)
		elif name.begins_with("dying:"):
			out.append(_pic_dict(e.id, e.look, Vector2(e.home), e.home, "fading", _pop_scale(e.pop, t), -1, false, snap, t, true))
		elif name.begins_with("crane:") or name.begins_with("carried:"):
			var fly: Dictionary = e.get("fly", {})
			var pos: Vector2 = _flight_pos(fly, t)
			var carried: bool = name.begins_with("carried:")
			var landing: bool = not carried and float(fly.get("land_d", 0.0)) > 0.0 and t >= float(fly.land_t0) - EPS   # the landing pop: grow to 1.35, then shrink away (FireFx.land)
			var pop_scale: float = 1.0
			if landing:
				var share: float = clampf((t - float(fly.land_t0)) / float(fly.land_d), 0.0, 1.0)
				pop_scale = lerpf(1.0, 1.35, share / 0.4) if share < 0.4 else lerpf(1.35, 0.0, (share - 0.4) / 0.6)
			out.append(_pic_dict(e.id, e.look, pos + (Vector2(0.0, 0.45) if carried else Vector2.ZERO), e.home, "fading" if landing else "flying", 0.45 if carried else pop_scale, 3, false, snap, t))
		elif name.begins_with("mark:"):
			if bool((e.get("beam", {}) as Dictionary).get("rr", false)) or not _piece_over(out, Vector2(e.get("home", NO_CELL))):   # IR-371: a Rocket + Rocket mark is a travelling head over the board: it never leaves because a piece arrives at its start cell   # IR-179: the fired special's picture leaves in the frame a piece comes into its cell (never two pictures on one spot)
				var mark_pic: Dictionary = _pic_dict(e.id, e.look, Vector2(e.get("home", NO_CELL)), e.get("home", NO_CELL), "flying", 1.0, 3, false, snap, t)
				mark_pic["beam_pos"] = _beam_head(e.get("beam", {}), Vector2(e.get("home", NO_CELL)), t)   # IR-371: where the travelling head is (cell units)
				out.append(mark_pic)
	var order: Dictionary = {}
	for k in range(out.size()):
		order[out[k].id] = k
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:   # on top first; the same height keeps its order
		return int(order[a.id]) < int(order[b.id]) if int(a.z) == int(b.z) else int(a.z) > int(b.z))
	return out


## True when a live piece picture (not an effect mark, not fading) covers more than a quarter of the cell at `cell` (same measure as IR-233).
static func _piece_over(listed: Array[Dictionary], cell: Vector2) -> bool:
	for p in listed:
		if str(p.id).begins_with("mark:") or bool(p.get("on_fade_layer", false)) or String(p.get("layer", "")) == "fading" or bool(p.get("hidden", false)):
			continue
		var xy: Vector2 = p.cell
		var half: float = float(p.scale) * 0.5
		var w: float = maxf(0.0, minf(xy.x + half, cell.x + 0.5) - maxf(xy.x - half, cell.x - 0.5))
		var h: float = maxf(0.0, minf(xy.y + half, cell.y + 0.5) - maxf(xy.y - half, cell.y - 0.5))
		if w * h > 0.25:
			return true
	return false


static func _pop_scale(pop: Dictionary, t: float) -> float:
	var share: float = clampf((t - float(pop.t0)) / maxf(float(pop.dur), 0.0001), 0.0, 1.0)
	if bool(pop.get("collect", false)):
		return lerpf(1.0, 0.85, share)   # IR-223: a collected piece shrinks a little while it fades, never above 1.0
	return JuiceCurves.pop_scale(share)


## Where a flying Crane is at `t`: along the step's curve (cell units), from its cell when there is none.
static func _flight_pos(fly: Dictionary, t: float) -> Vector2:
	var from: Vector2 = Vector2(fly.get("from", NO_CELL))
	var curve: Array = fly.get("curve", [])
	var d: float = float(fly.get("d", 0.0))
	if curve.size() < 2 or d <= 0.0:
		return from
	var f: float = clampf((t - float(fly.t0)) / d, 0.0, 1.0) * float(curve.size() - 1)
	var i: int = mini(int(f), curve.size() - 2)
	return (curve[i] as Vector2).lerp(curve[i + 1] as Vector2, f - float(i))


## Where a moving piece is at `t` (cell units): a fall speeds up, a slide is smooth, a bounce goes out and back.
static func _slot_cell(e: Dictionary, cell: Vector2i, t: float) -> Vector2:
	if String(e.phase) != "moving":
		return Vector2(cell)
	var from: Vector2 = Vector2(e.get("from", cell))
	var go: float = float(e.get("go", e.land_at))
	var share: float = clampf((t - go) / maxf(float(e.land_at) - go, 0.0001), 0.0, 1.0)
	if e.has("back"):
		return from.lerp(Vector2(e.back), 1.0 - absf(1.0 - 2.0 * share))
	if e.has("carry"):   # IR-385: the second part of one continuous fall: it starts with the arrival speed of the first
		var travelled: float = FallJoin.distance(e.carry, clampf(t - go, 0.0, maxf(float(e.land_at) - go, 0.0)))
		var whole: float = FallFlow.path_length(e.legs) if e.has("legs") else maxf(Vector2(cell).distance_to(from), 0.0001)
		var along: float = clampf(travelled / maxf(whole, 0.0001), 0.0, 1.0) if share < 1.0 else 1.0
		return FallFlow.path_point(e.legs, along) if e.has("legs") else from.lerp(Vector2(cell), along)
	if e.has("legs"):   # IR-336: one move along the whole path, speeding up, no stop at a joint
		return FallFlow.path_point(e.legs, share * share)
	if from.x == float(cell.x) and from.y < float(cell.y):
		share = share * share
	else:
		share = share * share * (3.0 - 2.0 * share)
	return from.lerp(Vector2(cell), share)


## Every frame (1/60 s) in which a picture of the previous frame is gone, as {t, cell, kind, cause, cause_step}. `cause` is "" when the plan holds no step
## that explains it within 0.05 s on that cell: a pop, a glide into a made special, a take-off or flight, a ball landing, a beam or blast, a collection, a
## conversion, a shuffle, a made special, or the plan's end (the final sync). A picture that only changes layer (standing, lifted, flying) keeps its id: not a removal.
static func removals(steps: Array, before: Dictionary = {}) -> Array[Dictionary]:
	var model: Dictionary = _model(steps, before)
	var windows: Array[Dictionary] = _cause_windows(steps)
	var out: Array[Dictionary] = []
	var previous: Dictionary = {}
	for pic in _all_pictures(model.start, -1.0):
		previous[pic.id] = pic
	for snap in model.snaps:
		var frame_t: float = ceilf(float(snap.t) / FRAME - 0.001) * FRAME
		var now: Dictionary = {}
		for pic in _all_pictures(snap, float(snap.t)):
			now[pic.id] = pic
		for id in previous:
			if not now.has(id):
				var p: Dictionary = previous[id]
				var hit: Dictionary = _find_cause(windows, frame_t, p)
				out.append({"t": frame_t, "cell": p.home, "kind": p.kind, "cause": String(hit.get("cause", "")), "cause_step": int(hit.get("step", -1))})
		previous = now
	return out


static func _find_cause(windows: Array[Dictionary], t: float, pic: Dictionary) -> Dictionary:
	var flying: bool = String(pic.layer) == "flying"
	for w in windows:
		if t < float(w.from) - CAUSE_WINDOW - EPS or t > float(w.to) + CAUSE_WINDOW + EPS:
			continue
		if bool(w.plain_only) and String(pic.kind) != "plain":
			continue   # only an ordinary piece may be replaced by an arriving one; a special never leaves like that
		if bool(w.any_cell) or (flying and bool(w.flight)) or (w.cells as Array).has(pic.home):
			return w
	return {}


static func _cause_windows(steps: Array) -> Array[Dictionary]:
	var typed: Array[Dictionary] = []
	for s in steps:
		typed.append(s)
	var st: Array[float] = AnimationSteps.start_times(typed)
	var out: Array[Dictionary] = []
	for i in range(typed.size()):
		var s: Dictionary = typed[i]
		var t0: float = st[i]
		var d: float = float(s.get("duration", 0.0))
		var cells: Array = []
		var cause: String = ""
		var to: float = t0 + d
		var any_cell: bool = false
		var flight: bool = false
		var plain_only: bool = false
		match String(s.type):
			"clear":
				cells = (s.cells as Array).duplicate()
				cause = "pop"
				var longest: float = 0.0
				for x in s.get("delays", []):
					longest = maxf(longest, float(x))
				to = t0 + longest + maxf(float(s.get("pop", d)), d)
				if s.has("glide_to"):
					cells.append(s.glide_to)
					cause = "glide"
				elif bool(s.get("skip_pop", false)):
					cause = "takeoff"
			"wave":
				cells = (s.cells as Array).duplicate()
				cause = "pop"
			"special":
				cells = [s.cell]
				cause = "glide"
			"collect":
				cells = [s.cell]
				cause = "collect"
			"convert":
				cells = (s.cells as Array).duplicate()
				cause = "ball"
			"shuffle":
				for p in s.pieces:
					cells.append(p.cell)
				cause = "shuffle"
			"sync":
				any_cell = true
				cause = "end"
			"fall":   # a plain piece the model still shows where another one arrives (a spawn that starts later than a fall, a diagonal slide) is replaced, not removed
				for m in s.moves:
					cells.append(m["to"])
					cells.append(m["from"])
				cause = "arrival"
				plain_only = true
			"spawn":
				for p in s.pieces:
					cells.append(p.cell)
				cause = "arrival"
				plain_only = true
				to = t0 + float(s.get("duration", 0.0)) + 0.05
			"fire":
				cells = ((s.get("cells", []) as Array).duplicate())
				cells.append(s.get("cell", NO_CELL))
				match String(s.name):
					"rocket_fire":
						cause = "beam"
						flight = true
					"blast":
						cause = "blast"
					"orb_fire", "combo":
						cause = "ball"
						for p in s.get("projectiles", []):
							to = maxf(to, t0 + float(p.start) + float(p.duration))
					"crane_takeoff":
						cause = "takeoff"
						cells.append(s.get("from", NO_CELL))
						cells.append(s.get("from_view", NO_CELL))
						cells.append(s.get("pick_up", NO_CELL))
						flight = true
					"crane_landing":
						cause = "flight"
						flight = true
					_:
						continue
			_:
				continue
		out.append({"step": i, "from": t0, "to": to, "cells": cells, "cause": cause, "any_cell": any_cell, "flight": flight, "plain_only": plain_only})
	return out

# ---------------------------------------------------------------- pictures

static func _picture(entry: Dictionary, t: float, extra: Dictionary) -> Dictionary:
	var look: Dictionary = entry.look
	var pic: Dictionary = {"kind": String(look.get("kind", "plain")), "color": String(look.get("color", "")), "item": String(look.get("item", "")),
		"scale": _scale_of(entry.get("anim", {}), t), "z": int(entry.get("z", 0))}
	pic.merge(extra)
	return pic


## Scale of a picture at `t`: 1 at rest; a pop-in grows 0 -> 1.2 -> 1 (JuiceCurves); a carried item is 0.45 and grows when its fire starts.
static func _scale_of(anim: Dictionary, t: float) -> float:
	match String(anim.get("kind", "")):
		"pop_out":
			return JuiceCurves.pop_scale(clampf((t - float(anim.t0)) / maxf(float(anim.dur), 0.0001), 0.0, 1.0))
		"pop":
			var dur: float = maxf(float(anim.dur), 0.0001)
			return JuiceCurves.pop_in_scale(clampf((t - float(anim.t0)) / dur, 0.0, 1.0) * JuiceCurves.POP_IN_TIME)
		"grow":
			return AnimationSteps.grow_scale(t - float(anim.t0))
		"carry":
			var grow: Dictionary = anim.get("grow", {})
			if grow.is_empty() or t < float(grow.t0):
				return float(anim.scale)
			var share: float = clampf((t - float(grow.t0)) / maxf(float(grow.time), 0.0001), 0.0, 1.0)
			return lerpf(float(anim.scale), float(grow.to), share)
	return 1.0


static func _standing(snap: Dictionary, cell: Vector2i, t: float) -> Dictionary:
	if snap.ghosts.has(cell):
		return _picture(snap.ghosts[cell], t, {"z": 1})
	if snap.slots.has(cell) and snap.slots[cell].phase == "standing" and not _is_popping(snap.slots[cell]):   # IR-381: a piece whose pop has started is the pop effect (the fade layer), not a standing picture
		return _picture(snap.slots[cell], t, {})
	return {}


static func _board_of(snap: Dictionary, t: float) -> Dictionary:
	var out: Dictionary = {}
	for cell in snap.ghosts:
		out[cell] = [_picture(snap.ghosts[cell], t, {"z": 1})]
	for cell in snap.slots:
		if snap.slots[cell].phase == "standing" and not out.has(cell) and not _is_popping(snap.slots[cell]):
			out[cell] = [_picture(snap.slots[cell], t, {})]
	return out


static func _entry_key(snap: Dictionary, cell: Vector2i) -> String:
	if snap.ghosts.has(cell):
		return "g" + str(snap.ghosts[cell].look)
	if snap.slots.has(cell):
		return String(snap.slots[cell].phase) + str(snap.slots[cell].look)
	return ""


# ---------------------------------------------------------------- the model: operations sorted by time, applied one after another

static func _model(steps: Array, given: Dictionary) -> Dictionary:
	if is_same(steps, _cached_steps) and is_same(given, _cached_before) and steps.size() == _cached_size:
		return _cached_model
	var model: Dictionary = _run(_step_ops(steps), _grid_before(steps, given))
	_cached_steps = steps
	_cached_before = given
	_cached_size = steps.size()
	_cached_model = model
	return model


static func _event_model(events: Array, steps: Array, given: Dictionary) -> Dictionary:
	return _run(_event_ops(events, steps), _grid_before(steps, given))


## The board the plan starts from: the caller's `before`, else the one the plan's sync step carries.
static func _grid_before(steps: Array, given: Dictionary) -> Dictionary:
	if not given.is_empty():
		return given
	for s in steps:
		if String(s.type) == "sync":
			return s.get("before", {})
	return {}


static func _snapshot(model: Dictionary, t: float) -> Dictionary:
	var snaps: Array = model.snaps
	var lo: int = 0
	var hi: int = snaps.size() - 1
	var found: int = -1
	while lo <= hi:
		var mid: int = (lo + hi) / 2
		if float(snaps[mid].t) <= t + EPS:
			found = mid
			lo = mid + 1
		else:
			hi = mid - 1
	return model.start if found < 0 else snaps[found]


static func _op(t: float, phase: int, name: String, args: Dictionary) -> Dictionary:
	var o: Dictionary = {"t": snappedf(t, EPS), "ph": phase, "op": name}
	o.merge(args)
	return o


## Phase 0 = something leaves (cleared, picked up, set off); phase 1 = something arrives. Leaving first, so no frame shows both.
static func _step_ops(steps: Array) -> Array[Dictionary]:
	var typed: Array[Dictionary] = []
	for s in steps:
		typed.append(s)
	var st: Array[float] = AnimationSteps.start_times(typed)
	var ops: Array[Dictionary] = []
	var landings: Array[int] = []
	for i in range(typed.size()):
		if typed[i].type == "fire" and typed[i].name == "crane_landing":
			landings.append(i)
	var flights: int = 0
	for i in range(typed.size()):
		var s: Dictionary = typed[i]
		var t0: float = st[i]
		var d: float = float(s.get("duration", 0.0))
		match String(s.type):
			"swap":
				ops.append(_op(t0, 0, "swap", {"a": s.from, "b": s.to, "end": t0 + d, "arm": s.get("arm", [])}))
				if not (s.get("lift", []) as Array).is_empty():   # IR-218: the slide is over; the Crane becomes its lifted copy (the logic has emptied its cell)
					ops.append(_op(t0 + d, 2, "crane_lift", {"cells": s.lift, "t0": t0 + d}))
			"invalid_swap":
				ops.append(_op(t0, 0, "bounce", {"a": s.from, "b": s.to, "end": t0 + d}))
			"clear":
				_clear_ops(ops, s, t0, float(s.get("pop", d)))
			"wave":
				_wave_ops(ops, s, s.cells, t0)
			"special":
				if s.get("launch", "") == "edge":
					ops.append(_op(t0, 1, "edge_show", {"look": s.look, "anim": {}}))   # IR-168: full size at once, no pop
				else:
					_finale_remove_op(ops, s, s.cell)   # IR-168: the plain piece goes 0.1 s before the Rocket lands
					var anim: Dictionary = {}
					if s.has("grow"):
						anim = {"kind": "grow", "t0": t0}   # IR-187: 0.4 to 1.0 over 0.35 s
					ops.append(_op(t0, 0 if s.has("grow") else 1, "set_slot", {"cell": s.cell, "look": s.look, "anim": anim}))   # a growing special is on its cell before a fall of the same instant picks it up (IR-233: it falls from t0)
			"fall":
				_fall_ops(ops, s, t0)
			"spawn":
				_spawn_ops(ops, s, t0)
			"shuffle":
				for p in s.pieces:
					ops.append(_op(t0, 1, "set_slot", {"cell": p.cell, "look": p.look, "anim": {}}))
			"collect":
				_detach_ops(ops, s.cell, t0, t0 + d, true)   # IR-223: a collected piece flies to its goal as a fade-layer picture, never popped up
			"convert":
				for k in range((s.cells as Array).size()):
					var cell: Vector2i = (s.cells as Array)[k]
					var look: Dictionary = {"kind": String((s.kinds as Array)[k]), "color": "", "item": ""}
					ops.append(_op(t0, 0, "ghost_take", {"cell": cell}))
					ops.append(_op(t0 + float((s.delays as Array)[k]), 1, "ghost_look", {"cell": cell, "look": look, "anim": {"kind": "grow", "t0": t0 + float((s.delays as Array)[k])}}))
			"fire":
				flights = _fire_ops(ops, typed, st, i, landings, flights)
			"sync":
				ops.append(_op(t0, 1, "sync", {"grid": s.get("grid", {})}))
	return ops


## IR-168: a finale Rocket's plain piece leaves its cell at the step's "remove_at" (before the Rocket lands); absent or negative = nothing leaves.
static func _finale_remove_op(ops: Array[Dictionary], s: Dictionary, cell: Vector2i) -> void:
	var at: float = float(s.get("remove_at", -1.0))
	if bool(s.get("finale", false)) and at >= 0.0:
		ops.append(_op(at, 0, "remove", {"cell": cell}))


## IR-187: a piece glides from `cell` to `to`: it stands (so the cell is not empty) while a moving copy "glide:<cell>" travels; both are gone at `end`.
static func _glide_ops(ops: Array[Dictionary], cell: Vector2i, to: Vector2i, start: float, d: float) -> void:
	var token: String = "glide:%s" % str(cell)
	ops.append(_op(start, 0, "glide_start", {"cell": cell, "to": to, "token": token, "t0": start, "dur": d}))
	ops.append(_op(start + d, 0, "glide_end", {"cell": cell, "token": token}))


## A cleared piece leaves its cell when the step starts (the cell is free for what falls in) and finishes its pop as a moving copy until `end`.
static func _detach_ops(ops: Array[Dictionary], cell: Vector2i, start: float, end: float, collect: bool = false) -> void:
	var token: String = "dying:%s@%f" % [cell, start]
	ops.append(_op(start, 0, "detach", {"cell": cell, "token": token, "end": end, "collect": collect}))
	ops.append(_op(end, 0, "dying_end", {"token": token}))


## IR-180: a cleared piece STANDS on its cell, shrinking, from `start` (the pop begins) until `end`; then the cell is free. It is only removed if it is still the same piece then.
static func _pop_ops(ops: Array[Dictionary], cell: Vector2i, start: float, end: float) -> void:
	var token: String = "pop:%s@%f" % [cell, start]
	ops.append(_op(start, 0, "pop_start", {"cell": cell, "token": token, "t0": start, "dur": end - start}))
	ops.append(_op(end, 0, "pop_end", {"cell": cell, "token": token}))



## IR-220: an Orb + Orb wave. Every cleared cell pops at its pop delay, except the Orbs of the combo: they wait (lifted, glowing) and dissolve when the wave's last pop starts.
static func _wave_ops(ops: Array[Dictionary], s: Dictionary, cells: Array, t0: float) -> void:
	var orbs: Array = s.get("orb_cells", [])
	for k in range(cells.size()):
		var c: Vector2i = cells[k]
		var pop_at: float = t0 + float((s.pop_delays as Array)[k])
		if bool(s.get("blast", false)):   # IR-349: every piece (the two Orbs too) is thrown outward from its own start; its cell is free from that frame
			var reach: float = float(s.get("orb_reach", 10.0)) if orbs.has(c) else float(s.get("reach", 7.0))
			ops.append(_op(pop_at, 0, "throw_start", {"cell": c, "token": "throw:%s@%f" % [str(c), pop_at], "t0": pop_at, "dur": float(s.get("orb_throw", s.throw)) if orbs.has(c) else float(s.throw), "dir": (s.dirs as Dictionary)[c], "reach": reach}))
			ops.append(_op(pop_at + (float(s.get("orb_throw", s.throw)) if orbs.has(c) else float(s.throw)), 0, "throw_end", {"token": "throw:%s@%f" % [str(c), pop_at]}))
		elif orbs.has(c):
			var dissolve: float = t0 + float(s.get("orb_pop", (s.pop_delays as Array)[k]))
			ops.append(_op(t0, 0, "ghost_take", {"cell": c}))
			ops.append(_op(dissolve, 0, "ghost_pop", {"cell": c, "t0": dissolve, "dur": float(s.pop)}))
			ops.append(_op(dissolve + float(s.pop), 0, "consume", {"cell": c, "kind": "orb"}))
		else:
			_pop_ops(ops, c, pop_at, pop_at + float(s.pop))

static func _clear_ops(ops: Array[Dictionary], s: Dictionary, t0: float, d: float) -> void:
	var lifted: Array = s.get("lifted", [])
	var delays: Array = s.get("delays", [])
	var cells: Array = s.cells
	var fired: Array = s.get("fired", [])
	for k in range(cells.size()):
		var c: Vector2i = cells[k]
		if fired.has(c):
			continue   # IR-371: a Rocket of Rocket + Rocket is taken by its own beam (consume), not popped
		if lifted.has(c):
			ops.append(_op(t0, 0, "ghost_take", {"cell": c, "special_only": true}))
		elif s.has("glide_to"):   # IR-187: the special's own cell is taken at once; the other pieces glide to it and are gone at t0 + 0.15 s
			if (s.get("glide_cells", []) as Array).has(c):
				_glide_ops(ops, c, s.glide_to, t0, d)
			else:
				ops.append(_op(t0, 0, "remove", {"cell": c}))
		elif bool(s.get("skip_pop", false)):
			ops.append(_op(t0, 0, "remove", {"cell": c}))
		else:
			var wait: float = float(delays[k]) if k < delays.size() else 0.0
			if not bool(s.get("beam_clear", false)) and wait <= 0.0:
				_detach_ops(ops, c, t0, t0 + wait + d)   # a piece that pops at once leaves its cell at once (IR-188: a piece that waits for its turn stands until it pops)
			else:
				_pop_ops(ops, c, t0 + wait, t0 + wait + d)


## Pieces of one fall: at the step's start every piece leaves its cell and is assigned to its final cell (that is what the view does);
## it lands there after its column's delay plus the fall time, and stays hidden under a waiting special until that one fires.
static func _fall_ops(ops: Array[Dictionary], s: Dictionary, t0: float) -> void:
	var origin: Dictionary = {}   # current cell -> the cell the piece started from
	var paths: Dictionary = {}    # final cell -> the cells the piece passes (IR-336: one continuous move)
	for m in s.moves:
		var from: Vector2i = m["from"]
		var to: Vector2i = m["to"]
		var start: Vector2i = origin.get(from, from)
		origin.erase(from)
		origin[to] = start
		if m.has("legs"):
			paths[to] = m["legs"]
	var delays: Dictionary = s.get("column_delays", {})
	var moves_delays: Dictionary = s.get("move_delays", {})
	for to in origin:
		var from: Vector2i = origin[to]
		if from == to:
			continue
		var own_delay: float = float(moves_delays.get(to, delays.get((to as Vector2i).x, 0.0)))   # IR-188: a piece's own start, else its column's
		var own_time: float = AnimationSteps.move_time(s, to)
		var land: float = t0 + own_delay + own_time
		var go: float = t0 + (own_delay if bool(s.get("staggered", false)) else 0.0)   # IR-180: a staggered piece leaves when its own column starts
		ops.append(_op(go, 0, "fall_pick", {"from": from, "token": "%s>%s@%f" % [from, to, t0]}))
		var drop: Dictionary = {"to": to, "token": "%s>%s@%f" % [from, to, t0], "end": land, "from": from, "begin": land - own_time}
		if paths.has(to):
			drop["legs"] = paths[to]
		if (s.get("move_carry", {}) as Dictionary).has(to):
			drop["carry"] = s.move_carry[to]   # IR-385: a join: the piece keeps the speed it arrived with
		ops.append(_op(go, 1, "fall_drop", drop))


static func _spawn_ops(ops: Array[Dictionary], s: Dictionary, t0: float) -> void:
	var delays: Dictionary = s.get("cell_delays", {})
	var columns: Dictionary = s.get("column_delays", {})
	for p in s.pieces:
		if bool(p.get("held", false)):
			continue
		var c: Vector2i = p.cell
		var delay: float = float(delays.get(c, columns.get(c.x, 0.0)))
		var spawn_args: Dictionary = {"cell": c, "rise": maxi(int((s.get("rise", {}) as Dictionary).get(c.x, 1)), 1), "look": p.look, "show_at": t0 + delay, "end": t0 + delay + float(p.get("time", s.get("fall_time", 0.25)))}
		if p.has("start"):
			spawn_args["start"] = p.start   # IR-336: a new piece that falls on in the same stage starts above its first column and keeps its whole path
		if p.has("legs"):
			spawn_args["legs"] = p.legs
		ops.append(_op(t0 + (delay if bool(s.get("staggered", false)) else 0.0), 1, "spawn", spawn_args))


## A fire step. Returns the number of flights seen so far (the k-th take-off lands on the k-th landing step).
static func _fire_ops(ops: Array[Dictionary], steps: Array[Dictionary], st: Array[float], i: int, landings: Array[int], flights: int) -> int:
	var s: Dictionary = steps[i]
	var t0: float = st[i]
	var d: float = float(s.get("duration", 0.0))
	var name: String = String(s.name)
	match name:
		"rocket_fire":
			var cell: Vector2i = s.cell
			var gone: float = t0
			var kind: String = "rocket_row" if String(s.get("direction", "row")) == "row" else "rocket_col"
			if s.get("launch", "") == "edge":
				ops.append(_op(gone, 0, "edge_hide", {}))
			else:
				var grow: Dictionary = s.get("carry_grow", {})
				if not grow.is_empty():
					gone = t0 + float(grow.time)
					ops.append(_op(t0, 0, "carry_grow", {"cell": cell, "grow": {"t0": t0, "time": float(grow.time), "to": float(grow.to)}}))
				ops.append(_op(gone, 2 if bool(s.get("rr", false)) else 0, "consume", {"cell": cell, "kind": "rocket"}))   # IR-371: after the swap has landed (same instant)
			ops.append(_op(gone, 1, "mark_show", {"id": "mark:%d" % i, "cell": cell, "look": {"kind": kind, "color": "", "item": ""}, "beam": _beam_track(s, cell, gone)}))
			ops.append(_op(t0 + d, 0, "mark_hide", {"id": "mark:%d" % i}))
		"blast", "orb_fire":
			var cell: Vector2i = s.cell
			var gone: float = t0 + float(s.get("swell", d * 0.5))   # no swell key: the tap-swell lasts the first half of the step
			var grow: Dictionary = s.get("carry_grow", {})
			if not grow.is_empty():
				gone = t0 + float(grow.time)
				ops.append(_op(t0, 0, "carry_grow", {"cell": cell, "grow": {"t0": t0, "time": float(grow.time), "to": float(grow.to)}}))
			if name == "orb_fire":   # IR-219 (1): a tapped Orb glows from its step's first frame (a swapped or set-off one was armed earlier)
				ops.append(_op(t0, 0, "arm_cell", {"cell": cell}))
			if name == "orb_fire" and not (s.get("projectiles", []) as Array).is_empty() and not bool(s.get("popped_by_clear", false)):   # IR-219 (6): the Orb dissolves when its last ball has landed
				var tail: float = 0.0
				for p in s.projectiles:
					tail = maxf(tail, float(p.start) + float(p.duration))
				ops.append(_op(t0 + tail, 0, "ghost_pop", {"cell": cell, "t0": t0 + tail, "dur": AnimationSteps.CLEAR}))
				gone = t0 + tail + AnimationSteps.CLEAR
			if name == "orb_fire" and (s.get("projectiles", []) as Array).is_empty():   # IR-220 (3): a converting Orb (Crane + Orb) dissolves when its last ball has launched
				for j in range(steps.size()):
					if steps[j].type == "convert" and int(steps[j].get("with", -1)) == i:
						var last_launch: float = float(steps[j].get("offset", 0.0))
						for p in steps[j].projectiles:
							last_launch = maxf(last_launch, float(steps[j].get("offset", 0.0)) + float(p.start))
						ops.append(_op(t0 + last_launch, 0, "ghost_pop", {"cell": cell, "t0": t0 + last_launch, "dur": AnimationSteps.CLEAR}))
						gone = t0 + last_launch + AnimationSteps.CLEAR
			if not (bool(s.get("popped_by_clear", false)) and name == "orb_fire"):   # IR-188: a tapped Jade Orb stays until the clear that includes it pops it (a Firecracker is gone after its swell, IR-164)
				ops.append(_op(gone, 0, "consume", {"cell": cell, "kind": KIND_OF_FIRE[name]}))
		"crane_takeoff":
			var from_cell: Vector2i = s.get("from_view", s.get("from", s.cell))
			var end: float = t0 + d
			if flights < landings.size():
				end = st[landings[flights]] + float(steps[landings[flights]].get("duration", 0.0))
			var carried: String = String(s.get("carried_kind", ""))
			var land_d: float = float(steps[landings[flights]].get("duration", 0.0)) if flights < landings.size() else 0.0
			ops.append(_op(t0, 0, "takeoff", {"id": flights, "from": from_cell, "pick_up": s.get("pick_up", NO_CELL), "carried": carried,
				"fly": {"t0": t0, "d": d, "curve": s.get("curve", []), "from": from_cell, "land_t0": end - land_d, "land_d": land_d}}))   # the landing pop (view: FireFx.land) is its fade
			if flights < landings.size():
				var land_step: Dictionary = steps[landings[flights]]
				ops.append(_op(end, 1, "landing", {"id": flights, "cell": s.get("to", land_step.get("cell", NO_CELL)), "carried": carried != "",
					"scale": float((s.get("carry_view", {}) as Dictionary).get("scale", 1.0))}))
			flights += 1
	return flights


# ---------------------------------------------------------------- the same model built from events (what the logic says)

## The events' own account of the board, timed with the steps that play them: swaps blank both cells while the slide runs, a clear
## empties its cells when their pop ends, a fall takes its pieces off their cells at its start and puts them down when they land.
static func _event_ops(events: Array, steps: Array) -> Array[Dictionary]:
	var typed: Array[Dictionary] = []
	for s in steps:
		typed.append(s)
	var st: Array[float] = AnimationSteps.start_times(typed)
	var ops: Array[Dictionary] = []
	var index: int = 0   # the plan's steps come in the order of the events; extra steps (waits, debris, squash...) are skipped
	var flights: int = 0
	var landings: Array[int] = []
	for i in range(typed.size()):
		if typed[i].type == "fire" and typed[i].name == "crane_landing":
			landings.append(i)
	var wants: Dictionary = {"swap": ["swap"], "invalid_swap": ["invalid_swap"], "clear": ["clear", "wave"], "special_created": ["special"], "fall": ["fall"],
		"refill": ["spawn"], "shuffle": ["shuffle"], "collected": ["collect"], "rocket_fire": ["fire"], "blast": ["fire"], "orb_fire": ["fire"],
		"crane_takeoff": ["fire"], "crane_landing": ["fire"], "combo": ["fire"], "crane_target": ["fire"]}
	for e in events:
		if not wants.has(e.type):
			continue
		var found: int = -1
		for j in range(index, typed.size()):
			var s: Dictionary = typed[j]
			if bool(s.get("lantern_hold", false)):
				continue   # held pieces are read with their fall / refill event below
			if (wants[e.type] as Array).has(String(s.type)) and (String(s.type) != "fire" or String(s.name) == String(e.type)) \
					and not (String(s.type) == "special" and s.get("launch", "") == "edge"):
				found = j
				break
		if found < 0:
			continue
		index = found + 1
		var s: Dictionary = typed[found]
		var t0: float = st[found]
		var d: float = float(s.get("duration", 0.0))
		match String(e.type):
			"swap":
				ops.append(_op(t0, 0, "swap", {"a": e.cells[0], "b": e.cells[1], "end": t0 + d}))
			"invalid_swap":
				ops.append(_op(t0, 0, "bounce", {"a": e.cells[0], "b": e.cells[1], "end": t0 + d}))
			"clear":
				if String(s.type) == "wave":
					_wave_ops(ops, s, e.cells, t0)
				else:
					var logic_clear: Dictionary = {"cells": e.cells, "lifted": s.get("lifted", []), "delays": s.get("delays", []), "skip_pop": s.get("skip_pop", false), "beam_clear": s.get("beam_clear", false)}
					if s.has("glide_to"):   # IR-187
						logic_clear["glide_to"] = s.glide_to
						logic_clear["glide_cells"] = s.get("glide_cells", [])
					_clear_ops(ops, logic_clear, t0, float(s.get("pop", d)))
			"special_created":
				_finale_remove_op(ops, s, e.cell)   # IR-168
				ops.append(_op(t0, 0 if s.has("grow") else 1, "set_slot", {"cell": e.cell, "look": {"kind": e.kind, "color": e.color, "item": ""}, "anim": {}}))
			"fall":
				if bool(s.get("paths", false)):   # IR-336: the first pass of a stage carries every piece's whole move; the later passes are empty
					_fall_ops(ops, s, t0)
					continue
				if s.has("move_times") and (s.moves as Array).is_empty():
					continue
				var all_moves: Array = e.data.get("moves", [])
				var rest_moves: Array = all_moves.duplicate()
				for k in range(found + 1, typed.size()):   # OQ-376: pieces held back by a floating lantern fall in a step of their own
					var hs: Dictionary = typed[k]
					if String(hs.type) == "clear" and not hs.has("with"):
						break
					if not (bool(hs.get("lantern_hold", false)) and String(hs.type) == "fall"):
						continue
					var mine_moves: Array = []
					for m in all_moves:
						for hm in hs.moves:
							if hm["to"] == m["to"] and hm["from"] == m["from"]:
								mine_moves.append(m)
								rest_moves.erase(m)
					if not mine_moves.is_empty():
						_fall_ops(ops, {"moves": mine_moves, "column_delays": hs.get("column_delays", {}), "move_delays": hs.get("move_delays", {}), "move_times": hs.get("move_times", {}), "move_carry": hs.get("move_carry", {}), "fall_time": hs.get("fall_time", hs.get("duration", 0.0)), "staggered": hs.get("staggered", false)}, st[k])
				_fall_ops(ops, {"moves": rest_moves, "column_delays": s.get("column_delays", {}), "move_delays": s.get("move_delays", {}), "move_times": s.get("move_times", {}), "move_carry": s.get("move_carry", {}), "fall_time": s.get("fall_time", d), "staggered": s.get("staggered", false)}, t0)
			"refill":
				var pieces: Array = []
				for p in s.pieces:
					if not bool(p.get("held", false)) and e.cells.has(p.get("cell0", p.cell)):
						pieces.append(p)
				_spawn_ops(ops, {"pieces": pieces, "cell_delays": s.get("cell_delays", {}), "column_delays": s.get("column_delays", {}), "fall_time": s.get("fall_time", 0.25), "staggered": s.get("staggered", false)}, t0)
				for k in range(found + 1, typed.size()):   # OQ-376: held new pieces
					var hs2: Dictionary = typed[k]
					if String(hs2.type) == "clear" and not hs2.has("with"):
						break
					if not (bool(hs2.get("lantern_hold", false)) and String(hs2.type) == "spawn"):
						continue
					var held_pieces: Array = []
					for p in hs2.pieces:
						if not bool(p.get("held", false)) and e.cells.has(p.get("cell0", p.cell)):
							held_pieces.append(p)
					if not held_pieces.is_empty():
						_spawn_ops(ops, {"pieces": held_pieces, "cell_delays": hs2.get("cell_delays", {}), "column_delays": hs2.get("column_delays", {}), "fall_time": hs2.get("fall_time", 0.25), "staggered": hs2.get("staggered", false)}, st[k])
			"shuffle":
				for p in s.pieces:
					ops.append(_op(t0, 1, "set_slot", {"cell": p.cell, "look": p.look, "anim": {}}))
			"collected":
				_detach_ops(ops, e.cell, t0, t0 + d)
			"rocket_fire", "blast", "orb_fire", "crane_takeoff":
				flights = _fire_ops(ops, typed, st, found, landings, flights)
	# the conversion of a Jade Orb combo and the final sync are plan-only steps
	for i in range(typed.size()):
		var s: Dictionary = typed[i]
		if String(s.type) == "convert":
			for k in range((s.cells as Array).size()):
				var cell: Vector2i = (s.cells as Array)[k]
				var look: Dictionary = {"kind": String((s.kinds as Array)[k]), "color": "", "item": ""}
				ops.append(_op(st[i], 0, "ghost_take", {"cell": cell}))
				ops.append(_op(st[i] + float((s.delays as Array)[k]), 1, "ghost_look", {"cell": cell, "look": look, "anim": {"kind": "grow", "t0": st[i] + float((s.delays as Array)[k])}}))
		elif String(s.type) == "special" and s.get("launch", "") == "edge":
			ops.append(_op(st[i], 1, "edge_show", {"look": s.look, "anim": {}}))
		elif String(s.type) == "special" and bool(s.get("extra", false)):   # IR-187: Crane + Crane's extra Crane is drawn by the plan only
			ops.append(_op(st[i], 1, "set_slot", {"cell": s.cell, "look": s.look, "anim": {"kind": "grow", "t0": st[i]}}))
		elif String(s.type) == "sync":
			ops.append(_op(st[i], 1, "sync", {"grid": s.get("grid", {})}))
	return ops


# ---------------------------------------------------------------- the executor

static func _state(grid: Dictionary) -> Dictionary:
	var slots: Dictionary = {}
	for c in grid:
		slots[c] = {"look": grid[c], "phase": "standing", "anim": {}, "id": "g%d,%d" % [(c as Vector2i).x, (c as Vector2i).y]}
	return {"t": -1.0, "slots": slots, "ghosts": {}, "free": {}, "lifts": {}, "fades": {}, "armed": {}}


static func _copy(state: Dictionary, t: float) -> Dictionary:
	return {"t": t, "slots": (state.slots as Dictionary).duplicate(), "ghosts": (state.ghosts as Dictionary).duplicate(), "free": (state.free as Dictionary).duplicate(),
		"lifts": (state.lifts as Dictionary).duplicate(), "fades": (state.fades as Dictionary).duplicate(), "armed": (state.armed as Dictionary).duplicate()}


## `watch`: when given, no snapshots are kept; the result's "settled" is the last time that cell's picture changed.
static func _run(ops: Array[Dictionary], before: Dictionary, watch: Vector2i = Vector2i(-99, -99)) -> Dictionary:
	var watching: bool = watch != Vector2i(-99, -99)
	var settled: float = 0.0
	var key_before: String = _entry_key(_state(before), watch) if watching else ""
	var start: Dictionary = _state(before)
	var state: Dictionary = _copy(start, -1.0)
	var land_ops: Array[Dictionary] = []
	var pending: Array[Dictionary] = ops.duplicate()
	var hands: Dictionary = {}
	var snaps: Array = []
	# Operations may add later operations (a landing); keep the list sorted by time, phase, then arrival order.
	var seq: int = 0
	for o in pending:
		o["seq"] = seq
		seq += 1
	pending.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if a.t != b.t:
			return a.t < b.t
		if a.ph != b.ph:
			return a.ph < b.ph
		return a.seq < b.seq)
	var queue: Array[Dictionary] = pending
	var i: int = 0
	while i < queue.size():
		var o: Dictionary = queue[i]
		var now: float = float(o.t)
		var extra: Array[Dictionary] = []
		_apply(state, o, hands, extra)
		for x in extra:
			x["seq"] = seq
			seq += 1
			# insert in sorted position (after i)
			var pos: int = i + 1
			while pos < queue.size() and _before(queue[pos], x):
				pos += 1
			queue.insert(pos, x)
		i += 1
		if i >= queue.size() or float(queue[i].t) != now:
			if watching:
				var key_now: String = _entry_key(state, watch)
				if key_now != key_before:
					settled = now
					key_before = key_now
			else:
				snaps.append(_copy(state, now))
	land_ops.clear()
	return {"start": start, "snaps": snaps, "settled": settled}


static func _before(a: Dictionary, b: Dictionary) -> bool:
	if a.t != b.t:
		return a.t < b.t
	if a.ph != b.ph:
		return a.ph < b.ph
	return a.seq < b.seq


static func _apply(state: Dictionary, o: Dictionary, hands: Dictionary, extra: Array[Dictionary]) -> void:
	var slots: Dictionary = state.slots
	var ghosts: Dictionary = state.ghosts
	var free: Dictionary = state.free
	var lifts: Dictionary = state.lifts
	var fades: Dictionary = state.fades
	var armed: Dictionary = state.armed
	match String(o.op):
		"swap":
			var ea: Variant = slots.get(o.a)
			var eb: Variant = slots.get(o.b)
			slots.erase(o.a)
			slots.erase(o.b)
			if eb != null:
				slots[o.a] = {"look": eb.look, "phase": "moving", "anim": {}, "land_at": float(o.end), "id": eb.get("id", ""), "from": o.b, "go": float(o.t), "slide": true}
				extra.append(_op(float(o.end), 1, "land", {"cell": o.a}))
			if ea != null:
				slots[o.b] = {"look": ea.look, "phase": "moving", "anim": {}, "land_at": float(o.end), "id": ea.get("id", ""), "from": o.a, "go": float(o.t), "slide": true}
				extra.append(_op(float(o.end), 1, "land", {"cell": o.b}))
			for c in o.get("arm", []):   # IR-219 (1) / IR-220 (1): a swapped Orb that fires or starts a combo glows from the swap's first frame
				if slots.has(c) and not armed.has(slots[c].get("id", "")):
					armed[slots[c].get("id", "")] = float(o.t)
		"bounce":
			for c in [o.a, o.b]:
				if slots.has(c) and slots[c].phase == "standing":
					slots[c] = {"look": slots[c].look, "phase": "moving", "anim": {}, "land_at": float(o.end), "id": slots[c].get("id", ""), "from": c, "go": float(o.t), "slide": true, "back": o.a if c == o.b else o.b}
					extra.append(_op(float(o.end), 1, "land", {"cell": c}))
		"land":
			var e: Variant = slots.get(o.cell)
			if e != null and e.phase == "moving" and absf(float(e.land_at) - float(o.t)) < 0.00001:
				if o.cell is String:
					slots.erase(o.cell)
					o["cell"] = o.to
				slots[o.cell] = {"look": e.look, "phase": "held" if ghosts.has(o.cell) else "standing", "anim": e.get("anim", {}), "id": e.get("id", ""), "made": e.get("made", false)}
		"crane_lift":   # IR-218: the swapped Crane stands as its lifted copy from now until its take-off, whatever falls into its cell
			for c in o.cells:
				var crane: Variant = slots.get(c)
				if crane != null and crane.phase == "standing" and BoardModel.SPECIAL_KINDS.has(String(crane.look.get("kind", ""))):
					var flagged: Dictionary = (crane as Dictionary).duplicate()
					flagged["lifted"] = true
					slots[c] = flagged
					lifts[c] = {"look": crane.look, "id": crane.get("id", ""), "t0": float(o.t0)}
		"arm_cell":
			var who: Variant = ghosts.get(o.cell)
			if who == null:
				who = slots.get(o.cell)
			if who != null and not armed.has(who.get("id", "")):
				armed[who.get("id", "")] = float(o.t)
		"remove":
			slots.erase(o.cell)
		"detach":
			if slots.has(o.cell):
				free[o.token] = {"look": slots[o.cell].look, "anim": {}, "id": slots[o.cell].get("id", ""), "home": o.cell,
					"pop": {"t0": float(o.t), "dur": maxf(float(o.get("end", o.t)) - float(o.t), 0.0001), "collect": bool(o.get("collect", false))}}
				slots.erase(o.cell)
		"dying_end":
			free.erase(o.token)
		"glide_start":
			if slots.has(o.cell):
				var standing: Dictionary = (slots[o.cell] as Dictionary).duplicate()
				standing["token"] = o.token
				slots[o.cell] = standing
				free[o.token] = {"look": standing.look, "anim": {}, "glide": {"from": o.cell, "to": o.to, "t0": o.t0}, "id": standing.get("id", ""), "home": o.cell}
		"glide_end":
			free.erase(o.token)
			if slots.has(o.cell) and String(slots[o.cell].get("token", "")) == String(o.token):
				slots.erase(o.cell)
		"pop_start":
			if slots.has(o.cell):
				var held_piece: Dictionary = (slots[o.cell] as Dictionary).duplicate()
				held_piece["anim"] = {"kind": "pop_out", "t0": o.t0, "dur": o.dur}
				held_piece["token"] = o.token
				slots[o.cell] = held_piece
				fades[o.token] = {"look": held_piece.look, "id": held_piece.get("id", ""), "home": o.cell, "pop": {"t0": float(o.t0), "dur": float(o.dur)}}
		"pop_end":
			fades.erase(o.token)
			if slots.has(o.cell) and String(slots[o.cell].get("token", "")) == String(o.token):
				slots.erase(o.cell)
		"throw_start":   # IR-349: the piece (a waiting Orb first) leaves its cell as a flying picture on the fade layer
			var thrown: Variant = ghosts.get(o.cell)
			if thrown != null:
				ghosts.erase(o.cell)
				lifts.erase(o.cell)
				var rest: Variant = slots.get(o.cell)
				if rest != null and rest.phase == "held":
					slots[o.cell] = {"look": rest.look, "phase": "standing", "anim": rest.get("anim", {}), "id": rest.get("id", "")}
			elif slots.has(o.cell) and not slots[o.cell].has("token"):
				thrown = slots[o.cell]
				slots.erase(o.cell)
			if thrown != null:
				free[o.token] = {"look": thrown.look, "anim": {}, "id": thrown.get("id", ""), "home": o.cell, "throw": {"t0": float(o.t0), "dur": float(o.dur), "dir": o.dir, "reach": float(o.reach)}}
		"throw_end":
			free.erase(o.token)
		"ghost_take":
			if slots.has(o.cell) and not ghosts.has(o.cell) and (not bool(o.get("special_only", false)) or BoardModel.SPECIAL_KINDS.has(String(slots[o.cell].look.get("kind", ""))) or String(slots[o.cell].phase) != "standing"):   # a plain piece that fell into the cell after the special left is not the special (it would stay as a second picture for good)
				var taken: Dictionary = slots[o.cell]
				ghosts[o.cell] = {"look": taken.look, "anim": {}, "id": taken.get("id", "")}
				if String(taken.look.get("kind", "")) == "orb" and not armed.has(taken.get("id", "")):
					armed[taken.get("id", "")] = float(o.t)   # IR-219 (1): a set-off Orb glows from the contact frame
				slots.erase(o.cell)
		"ghost_pop":   # a waiting special (or a standing one) dissolves: the pop curve from `t0` for `dur`
			var dissolving: Variant = ghosts.get(o.cell)
			if dissolving != null:
				var g2: Dictionary = (dissolving as Dictionary).duplicate()
				g2["anim"] = {"kind": "pop_out", "t0": o.t0, "dur": o.dur}
				ghosts[o.cell] = g2
			elif slots.has(o.cell) and slots[o.cell].phase == "standing" and not slots[o.cell].has("token"):
				var s2: Dictionary = (slots[o.cell] as Dictionary).duplicate()
				s2["anim"] = {"kind": "pop_out", "t0": o.t0, "dur": o.dur}
				s2["token"] = "dissolve"
				slots[o.cell] = s2
		"ghost_look":
			ghosts[o.cell] = {"look": o.look, "anim": o.anim, "id": "c%d,%d@%f" % [(o.cell as Vector2i).x, (o.cell as Vector2i).y, float(o.t)]}
		"consume":
			ghosts.erase(o.cell)
			var was_lifted: bool = lifts.has(o.cell)
			lifts.erase(o.cell)
			var held: Variant = slots.get(o.cell)
			if held != null and (bool(held.get("lifted", false)) or not was_lifted) and held.phase == "standing" and String(held.look.get("kind", "")).begins_with(String(o.kind)):   # the lifted copy itself fires: its slot goes too
				slots.erase(o.cell)
			elif held != null and held.phase == "held":
				slots[o.cell] = {"look": held.look, "phase": "standing", "anim": held.get("anim", {}), "id": held.get("id", "")}
		"carry_grow":
			if ghosts.has(o.cell):
				var g: Dictionary = ghosts[o.cell].duplicate()
				var anim: Dictionary = (g.anim as Dictionary).duplicate()
				anim["grow"] = o.grow
				g["anim"] = anim
				ghosts[o.cell] = g
		"set_slot":
			slots[o.cell] = {"look": o.look, "phase": "standing", "anim": o.anim, "id": "m%d,%d@%f" % [(o.cell as Vector2i).x, (o.cell as Vector2i).y, float(o.t)], "made": String((o.anim as Dictionary).get("kind", "")) == "grow"}
		"fall_pick":
			if slots.has(o.from) and not slots[o.from].has("token"):   # a piece that is popping or gliding is already out of the falling pieces (the view moved it to its dying list)
				hands[o.token] = slots[o.from]
				slots.erase(o.from)
		"fall_drop":
			if hands.has(o.token):
				var piece: Dictionary = hands[o.token]
				hands.erase(o.token)
				# a piece dropping onto a cell whose piece has not left yet (its column starts a little later: a diagonal slide) is parked under its own key until it lands
				var key: Variant = o.to
				if slots.has(o.to) and not slots[o.to].has("token"):
					key = "park:%s" % str(o.token)
				slots[key] = {"look": piece.look, "phase": "moving", "anim": {}, "land_at": float(o.end), "id": piece.get("id", ""), "made": piece.get("made", false),
					"from": o.get("from", o.to), "go": float(o.get("begin", o.t)), "to": o.to}
				if o.has("legs"):
					slots[key]["legs"] = o.legs
				if o.has("carry"):
					slots[key]["carry"] = o.carry
				extra.append(_op(float(o.end), 1, "land", {"cell": key, "to": o.to}))
		"spawn":
			slots[o.cell] = {"look": o.look, "phase": "moving" if float(o.show_at) <= float(o.t) + 0.0 else "hidden", "anim": {}, "land_at": float(o.end),
				"id": "n%d,%d@%f" % [(o.cell as Vector2i).x, (o.cell as Vector2i).y, float(o.t)], "from": o.get("start", (o.cell as Vector2i) + Vector2i(0, -int(o.get("rise", 1)))), "go": float(o.show_at)}   # the same start as the board view: above the board, in a line (step.rise new pieces in the column)
			if o.has("legs"):
				slots[o.cell]["legs"] = o.legs
			extra.append(_op(float(o.show_at), 1, "show", {"cell": o.cell, "end": float(o.end)}))
			extra.append(_op(float(o.end), 1, "land", {"cell": o.cell}))
		"show":
			var h: Variant = slots.get(o.cell)
			if h != null and h.phase == "hidden" and absf(float(h.land_at) - float(o.end)) < 0.00001:
				var shown: Dictionary = (h as Dictionary).duplicate()
				shown["phase"] = "moving"
				slots[o.cell] = shown
		"takeoff":
			var had_lift: bool = lifts.has(o.from)
			var lifted_look: Dictionary = (lifts[o.from].look as Dictionary) if had_lift else {}
			ghosts.erase(o.from)
			lifts.erase(o.from)   # IR-218: the lifted copy is replaced by the flying picture in this very frame
			var crane: Variant = slots.get(o.from)
			var crane_look: Dictionary = {"kind": "crane", "color": "", "item": ""}
			if had_lift and not (crane != null and bool(crane.get("lifted", false))):
				crane_look = lifted_look   # IR-353: the lifted copy is what flies; a piece (or a new Crane) that has fallen into the slot stays
			elif crane != null and String(crane.look.get("kind", "")) == "crane":
				crane_look = crane.look
				slots.erase(o.from)
			elif crane != null and crane.phase == "held":
				slots[o.from] = {"look": crane.look, "phase": "standing", "anim": {}, "id": crane.get("id", "")}
			free["crane:%d" % int(o.id)] = {"look": crane_look, "anim": {}, "id": "crane:%d" % int(o.id), "fly": o.get("fly", {}), "home": o.from}
			if String(o.carried) != "":
				var item: Dictionary = {"kind": String(o.carried), "color": "", "item": ""}
				var pick: Vector2i = o.pick_up
				if slots.has(pick):
					item = slots[pick].look
					slots.erase(pick)
				free["carried:%d" % int(o.id)] = {"look": item, "anim": {"kind": "carry", "scale": 0.45}, "id": "carried:%d" % int(o.id), "fly": o.get("fly", {}), "home": o.from}
		"landing":
			free.erase("crane:%d" % int(o.id))
			var carried: Variant = free.get("carried:%d" % int(o.id))
			free.erase("carried:%d" % int(o.id))
			if carried != null and (o.cell as Vector2i) != NO_CELL:
				ghosts[o.cell] = {"look": carried.look, "anim": {"kind": "carry", "scale": float(o.scale)}, "id": "k%d,%d@%f" % [(o.cell as Vector2i).x, (o.cell as Vector2i).y, float(o.t)]}
		"mark_show":
			free[o.id] = {"look": o.look, "anim": {}, "id": o.id, "home": o.get("cell", NO_CELL), "beam": o.get("beam", {})}
		"mark_hide":
			free.erase(o.id)
		"edge_show":
			free["edge"] = {"look": o.look, "anim": o.anim, "id": "edge"}
		"edge_hide":
			free.erase("edge")
		"sync":
			slots.clear()
			ghosts.clear()
			free.clear()
			lifts.clear()
			fades.clear()
			for c in o.grid:
				slots[c] = {"look": o.grid[c], "phase": "standing", "anim": {}, "id": "y%d,%d@%f" % [(c as Vector2i).x, (c as Vector2i).y, float(o.t)]}


# ---------------------------------------------------------------- dew (IR-186)

## Layer order of a dew picture: below every piece picture (whose "z" is 0 or more).
const DEW_Z: int = -10


## The cells whose dew picture is drawn at time `t`: the dew the board had before the move, plus every "dew_given" step whose "appear_at" has come.
## The value is the grow-in share, 0..1 (a dew that was there before is 1).
static func dew_at(steps: Array, before_dew: Array, t: float) -> Dictionary:
	var out: Dictionary = {}
	for c in before_dew:
		out[c] = 1.0
	for s in steps:
		if String(s.type) != "dew_given":
			continue
		var at: float = float(s.get("appear_at", 0.0))
		if t + EPS < at:
			continue
		var d: float = maxf(float(s.get("duration", 0.0)), EPS)
		out[s.cell] = clampf((t - at) / d, 0.0, 1.0)
	return out


## The dew cells once Skip has shown the final board: everything the move gave.
static func dew_after_skip(steps: Array, before_dew: Array) -> Array:
	var out: Array = before_dew.duplicate()
	for s in steps:
		if String(s.type) == "dew_given" and not out.has(s.cell):
			out.append(s.cell)
	return out


# ---------------------------------------------------------------- IR-225: obstacle pictures

## The obstacle pictures standing (or fading) at plan time `t`: [{cell, key, alpha, scale, role}] with role "old" and "new" while a hit's cross-fade runs and "only" otherwise.
## `obstacles_before` is BoardSnapshot.obstacle_grid of the board before the move. A hit that changes a picture key starts its fade at its step's start plus its "fade_delay";
## a hit with no earlier or later picture (the last hit of a pillar leaves the crumbling picture; a removal) is not cross-faded.
static func obstacle_pictures_at(steps: Array, t: float, obstacles_before: Dictionary) -> Array[Dictionary]:
	var typed: Array[Dictionary] = []
	for s in steps:
		typed.append(s)
	var starts: Array[float] = AnimationSteps.start_times(typed)
	var jobs: Array[Dictionary] = []
	for i in range(typed.size()):
		var kind: String = String(typed[i].type)
		if ["hit", "obstacle_cleared", "light_up", "cart_roll_off", "cart_free", "dew_given"].has(kind):
			jobs.append({"i": i, "at": starts[i] + float(typed[i].get("fade_delay", 0.0))})
	jobs.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.at) < float(b.at) or (float(a.at) == float(b.at) and int(a.i) < int(b.i)))
	var state: Dictionary = {"underlay": (obstacles_before.underlay as Dictionary).duplicate(true), "overlay": (obstacles_before.overlay as Dictionary).duplicate(true), "content": (obstacles_before.content as Dictionary).duplicate(true)}
	var records: Dictionary = {}   # "<layer>@<cell>" -> {rec, start}
	var lantern_fades: Dictionary = {}   # cell -> {from, to, start, pop}: the lantern pictures cross-fading (IR-271, IR-272)
	for job in jobs:
		if float(job.at) > t + EPS:
			break
		var step: Dictionary = typed[int(job.i)]
		if _is_lantern_step(step):
			_lantern_job(typed, step, int(job.i), float(job.at), state, lantern_fades)
			continue
		if String(step.type) == "hit":
			var rec: Dictionary = ObstacleFade.record(state, step) if float(step.get("duration", 0.0)) > 0.0 else {}
			var e: Dictionary = ObstacleFade.entry_at(state, String(step.get("layer", "")), step.cell)
			if not rec.is_empty():
				records["%s@%s" % [rec.layer, rec.cell]] = {"rec": rec, "start": float(job.at)}
			elif not e.is_empty():
				records.erase("%s@%s" % [step.layer, e.cell])
		else:
			for layer in ["content", "overlay", "underlay"]:
				var e2: Dictionary = ObstacleFade.entry_at(state, layer, step.cell)
				if not e2.is_empty() and String(e2.entry.get("id", "")) == String(step.get("id", "")):
					records.erase("%s@%s" % [layer, e2.cell])
		BoardSnapshot.apply_step(state, step)
	var out: Array[Dictionary] = []
	for layer in ["underlay", "content", "overlay"]:
		var group: Dictionary = state[layer]
		for key in group:
			var cell: Vector2i = key
			var tag: String = "%s@%s" % [layer, cell]
			if layer == "content" and lantern_fades.has(cell) and t < float(lantern_fades[cell].start) + ObstacleFade.DURATION:
				continue   # the cross-fade below draws this lantern
			if records.has(tag):
				for p in ObstacleFade.shown(records[tag].rec, t, float(records[tag].start)):
					out.append({"cell": cell, "key": p.key, "alpha": p.alpha, "scale": p.scale, "role": p.role})
				continue
			if layer == "content" and String(group[key].get("id", "")) == "OB08":   # a lantern at rest: its layers (the blend is two half pictures)
				for p in _lantern_layers_of(group[key]):
					out.append({"cell": cell, "key": p.key, "alpha": p.alpha, "scale": 1.0, "role": "only"})
				continue
			for p in ObstacleFade.pictures(layer, cell, group[key]):
				out.append({"cell": cell, "key": p.key, "alpha": 1.0, "scale": 1.0, "role": "only"})
	for cell in lantern_fades:   # IR-272: lantern pictures cross-fading over ObstacleFade.DURATION
		if t >= float(lantern_fades[cell].start) + ObstacleFade.DURATION:
			continue
		for p in lantern_fade_shown(lantern_fades[cell], t):
			out.append({"cell": cell, "key": p.key, "alpha": p.alpha, "scale": p.scale, "role": p.role})
	return out


# ---------------------------------------------------------------- IR-270 to IR-274: lantern pictures and the float

## True for the steps that change a lantern's picture: an OB08 hit and an OB08 light-up.
static func _is_lantern_step(step: Dictionary) -> bool:
	return String(step.get("id", "")) == "OB08" and (String(step.get("type", "")) == "hit" or String(step.get("type", "")) == "light_up")


## The pictures [{key, alpha}] a content copy entry of a lantern draws now.
static func _lantern_layers_of(entry: Dictionary) -> Array[Dictionary]:
	var hp: int = int(entry.get("hp", 1))
	return ObstacleTheme.lantern_picture(String(entry.get("color", "")), hp + 1)


## One job of the obstacle timeline for a lantern step: starts its cross-fade record (or lets a merged hit pass: its light-up fades the picture to `lit`)
## and applies the step to `state`.
static func _lantern_job(typed: Array[Dictionary], step: Dictionary, index: int, at: float, state: Dictionary, fades: Dictionary) -> void:
	var cell: Vector2i = step.cell
	var found: Dictionary = ObstacleFade.entry_at(state, "content", cell)
	if String(step.type) == "hit":
		for other in typed:   # a hit that a light-up of the same move takes over: the light-up does the whole fade
			if String(other.type) == "light_up" and int(other.get("merged_hit", -1)) == index:
				return
		if found.is_empty():
			return
		var from: Array[Dictionary] = _lantern_layers_of(found.entry)
		BoardSnapshot.apply_step(state, step)
		var after: Dictionary = ObstacleFade.entry_at(state, "content", cell)
		var to: Array[Dictionary] = _lantern_layers_of(after.entry) if not after.is_empty() else from
		if float(step.get("duration", 0.0)) > 0.0 and from != to:
			fades[found.cell] = {"from": from, "to": to, "start": at, "pop": true}
		else:
			fades.erase(found.cell)
		return
	# the light-up: old picture to `lit`, then the lantern leaves the copy (its float is lantern_floats_at)
	if not found.is_empty():
		var colour: String = String(found.entry.get("color", ""))
		var lit: Array[Dictionary] = []
		if ObstacleTheme.lantern_key(colour, "lit") != "":
			lit.append({"key": ObstacleTheme.lantern_key(colour, "lit"), "alpha": 1.0})
		fades[found.cell] = {"from": _lantern_layers_of(found.entry), "to": lit, "start": at, "pop": false}
	BoardSnapshot.apply_step(state, step)


## The pictures [{key, alpha, scale, role}] of one lantern cross-fade at plan time t: old to 0, new in, shared ones move between their alphas.
static func lantern_fade_shown(fade: Dictionary, t: float) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var k: float = clampf((t - float(fade.start)) / ObstacleFade.DURATION, 0.0, 1.0)
	var scale: float = ObstacleFade.scale_at(t, float(fade.start)) if bool(fade.pop) else 1.0
	var keys: Array[String] = []
	var from: Dictionary = {}
	var to: Dictionary = {}
	for p in fade.from:
		from[String(p.key)] = float(p.alpha)
		keys.append(String(p.key))
	for p in fade.to:
		to[String(p.key)] = float(p.alpha)
		if not keys.has(String(p.key)):
			keys.append(String(p.key))
	for key in keys:
		var a0: float = float(from.get(key, 0.0))
		var a1: float = float(to.get(key, 0.0))
		var alpha: float = lerpf(a0, a1, k)
		if alpha <= 0.0001:
			continue
		var role: String = "only"
		if a1 > a0:
			role = "new"
		elif a1 < a0:
			role = "old"
		out.append({"key": key, "alpha": alpha, "scale": scale, "role": role})
	return out


## The lit lanterns' floating pictures at plan time t: [{cell, key, alpha, scale 1.0, rise_cells}], from the end of the lantern's fade to the end of its
## light-up step (IR-273). The float is not part of the plan length (IR-274): after the plan ends it still shows, and it is gone `duration` after its start.
static func lantern_floats_at(steps: Array, t: float) -> Array[Dictionary]:
	var typed: Array[Dictionary] = []
	for s in steps:
		typed.append(s)
	var starts: Array[float] = AnimationSteps.start_times(typed)
	var out: Array[Dictionary] = []
	for i in range(typed.size()):
		var s: Dictionary = typed[i]
		if String(s.get("type", "")) != "light_up" or String(s.get("id", "")) != "OB08" or not s.has("float"):
			continue
		var fl: Dictionary = s.float
		var begin: float = starts[i] + float(fl.start)
		var length: float = float(fl.duration)
		if t < begin - EPS or t >= begin + length:
			continue
		var p: float = clampf((t - begin) / length, 0.0, 1.0)
		out.append({"cell": s.cell, "key": String(s.get("key", "")), "alpha": lerpf(float(fl.alpha_from), float(fl.alpha_to), p), "scale": 1.0, "rise_cells": p * float(fl.rise_cells)})
	return out


## Skip and the 3.0 s snap show the finished board: no lantern floats are left (IR-274).
static func lantern_floats_after_skip(_steps: Array) -> Array:
	return []


# ---------------------------------------------------------------- IR-367: held pictures (a SEPARATE read; never part of all_pictures_at or pictures_at)

## IR-380: the rule-wait cells at plan time `t`, as entries of kind "floor" and alpha 1.0 only (no held copy exists any more): [{cell, class, alpha, kind, pos, scale}].
## A cell a rule keeps from refilling shows the plain floor tile (IR-382). Reads the plan only: no event, no draw, no change to the plan.
static func held_pictures_at(steps: Array, t: float, before: Dictionary = {}) -> Array[Dictionary]:
	return Held.at(steps, t, before)


## The first frame (s) in which a filling piece starts to move after the Orb + Orb blast; -1.0 when the plan has no blast (IR-367 (6)).
static func blast_refill_start(steps: Array) -> float:
	return Held.blast_refill_start(steps)


## IR-371: the data a mark needs to say where its beam's head is: the head leaves the Rocket's own cell at `t0` and crosses to the line's far end in `travel` seconds.
static func _beam_track(s: Dictionary, cell: Vector2i, t0: float) -> Dictionary:
	var beam: Dictionary = s.get("beam", {})
	if beam.is_empty():
		return {}
	var far: Vector2 = beam.to
	if Vector2(cell).distance_to(beam.from as Vector2) > Vector2(cell).distance_to(far):
		far = beam.from
	return {"t0": t0, "travel": maxf(float(s.get("travel", s.get("duration", 0.0))), 0.0001), "far": far, "rr": bool(s.get("rr", false))}


## The head of a mark's beam at `t` (cell units): at `home` in its first frame, then along its own line toward the far end; `home` when the mark has no beam data.
static func _beam_head(track: Dictionary, home: Vector2, t: float) -> Vector2:
	if track.is_empty():
		return home
	var share: float = clampf((t - float(track.t0)) / float(track.travel), 0.0, 1.0)
	return home.lerp(track.far as Vector2, share)


# ---------------------------------------------------------------- IR-372: no piece picture is drawn with its centre over a non-playable cell

## Effects are not pieces (OQ-398 b): beams, Crane flights, carried copies, thrown blast pictures, balls, dust, debris.
const EFFECT_PREFIXES: Array[String] = ["mark:", "crane:", "carried:", "throw:", "ball:", "dust:", "debris:", "beam:"]
static var _void_steps: Array = []
static var _void_size: int = -1
static var _void_set: Dictionary = {}


## The plan's void cells {cell: true}: the last sync step carries them (empty on a board with no `.` cell).
static func _voids_of(steps: Array) -> Dictionary:
	if is_same(steps, _void_steps) and steps.size() == _void_size:
		return _void_set
	var out: Dictionary = {}
	for k in range(steps.size() - 1, -1, -1):
		if String(steps[k].get("type", "")) == "sync":
			for c in steps[k].get("voids", []):
				out[c] = true
			break
	_void_steps = steps
	_void_size = steps.size()
	_void_set = out
	return out


## A piece picture whose centre is inside a void cell keeps its id and its motion (IR-336, IR-337) but is not drawn: "visible" is false for those frames.
static func _hide_over_voids(steps: Array, pics: Array[Dictionary]) -> void:
	var voids: Dictionary = _voids_of(steps)
	if voids.is_empty():
		return
	for p in pics:
		if String(p.get("layer", "")) == "flying":
			continue
		var id: String = String(p.get("id", ""))
		var effect: bool = false
		for prefix in EFFECT_PREFIXES:
			if id.begins_with(prefix):
				effect = true
				break
		if effect:
			continue
		var xy: Vector2 = p.cell
		if voids.has(Vector2i(int(floor(xy.x + 0.5)), int(floor(xy.y + 0.5)))):
			p["visible"] = false


## IR-387 / H6: the blast pictures drawn at plan time `t`: one row {cell: its centre, cells: the square it covers} per Firecracker blast that is on screen. A blast is drawn from the
## moment it goes off (its step's start plus the swell of a converted Firecracker) for the rest of its step, at least 0.2 s (the view's FireFx.blast lives as long as the step).
static func blast_pictures_at(steps: Array, t: float, before: Dictionary = {}) -> Array[Dictionary]:
	var typed: Array[Dictionary] = []
	for s in steps:
		typed.append(s)
	var starts: Array[float] = AnimationSteps.start_times(typed)
	var out: Array[Dictionary] = []
	for i in range(typed.size()):
		var s: Dictionary = typed[i]
		if String(s.get("type", "")) != "fire" or String(s.get("name", "")) != "blast":
			continue
		var swell: float = float(s.get("swell", 0.0))
		var from_t: float = starts[i] + swell
		var to_t: float = from_t + maxf(float(s.get("duration", 0.2)) - swell, 0.2)
		if t < from_t - EPS or t >= to_t - EPS:
			continue
		var centre: Vector2i = s.cell
		var half: int = int(s.get("size", 3)) / 2
		var square: Array[Vector2i] = []
		for dy in range(-half, half + 1):
			for dx in range(-half, half + 1):
				var c: Vector2i = centre + Vector2i(dx, dy)
				if before.is_empty() or before.has(c):
					square.append(c)
		out.append({"cell": centre, "cells": square})
	return out


## IR-382 / H3: the cells that show the plain floor tile at plan time `t`: a rule-wait cell after its own clear effect, and a cell the logic never fills. The floor has the unchanged floor colour.
static func floor_cells_at(steps: Array, t: float, before: Dictionary = {}) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for e in Held.at(steps, t, before):
		out.append(e.cell)
	return out


## IR-381: true for a slot whose piece has started its pop (it is drawn as the pop effect on the fade layer; the slot only keeps the cell busy).
static func _is_popping(e: Dictionary) -> bool:
	return String(e.get("token", "")).begins_with("pop:") and String((e.get("anim", {}) as Dictionary).get("kind", "")) == "pop_out"
