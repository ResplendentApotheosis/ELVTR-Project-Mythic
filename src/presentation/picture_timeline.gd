# What the board's pictures show at every moment of a move's plan (IR-162, IR-163, IR-164). Pure and static: it replays the plan's steps
# on a small model (one standing picture per cell, waiting specials, moving copies) and answers "what stands on this cell at time t?".
# The board view follows the same rules, so a test can check the plan frame by frame without a window.
# Check: run the GUT suite on res://tests/presentation (test_finale_pictures_ir162, test_crane_carry_ir163, test_no_stale_pictures_ir164).
class_name PictureTimeline
extends RefCounted

const NO_CELL: Vector2i = Vector2i(-1, -1)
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
	if snap.slots.has(cell) and snap.slots[cell].phase == "standing":
		return _picture(snap.slots[cell], t, {})
	return {}


static func _board_of(snap: Dictionary, t: float) -> Dictionary:
	var out: Dictionary = {}
	for cell in snap.ghosts:
		out[cell] = [_picture(snap.ghosts[cell], t, {"z": 1})]
	for cell in snap.slots:
		if snap.slots[cell].phase == "standing" and not out.has(cell):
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
				ops.append(_op(t0, 0, "swap", {"a": s.from, "b": s.to, "end": t0 + d}))
			"invalid_swap":
				ops.append(_op(t0, 0, "bounce", {"a": s.from, "b": s.to, "end": t0 + d}))
			"clear":
				_clear_ops(ops, s, t0, float(s.get("pop", d)))
			"wave":
				for k in range((s.cells as Array).size()):
					_pop_ops(ops, (s.cells as Array)[k], t0 + float((s.pop_delays as Array)[k]), t0 + float((s.pop_delays as Array)[k]) + float(s.pop))
			"special":
				if s.get("launch", "") == "edge":
					ops.append(_op(t0, 1, "edge_show", {"look": s.look, "anim": {}}))   # IR-168: full size at once, no pop
				else:
					_finale_remove_op(ops, s, s.cell)   # IR-168: the plain piece goes 0.1 s before the Rocket lands
					var anim: Dictionary = {}
					if s.has("grow"):
						anim = {"kind": "grow", "t0": t0}   # IR-187: 0.4 to 1.0 over 0.35 s
					ops.append(_op(t0, 1, "set_slot", {"cell": s.cell, "look": s.look, "anim": anim}))
			"fall":
				_fall_ops(ops, s, t0)
			"spawn":
				_spawn_ops(ops, s, t0)
			"shuffle":
				for p in s.pieces:
					ops.append(_op(t0, 1, "set_slot", {"cell": p.cell, "look": p.look, "anim": {}}))
			"collect":
				_detach_ops(ops, s.cell, t0, t0 + d)
			"convert":
				for k in range((s.cells as Array).size()):
					var cell: Vector2i = (s.cells as Array)[k]
					var look: Dictionary = {"kind": String((s.kinds as Array)[k]), "color": "", "item": ""}
					ops.append(_op(t0, 0, "ghost_take", {"cell": cell}))
					ops.append(_op(t0 + float((s.delays as Array)[k]), 1, "ghost_look", {"cell": cell, "look": look, "anim": {"kind": "pop", "t0": t0 + float((s.delays as Array)[k]), "dur": AnimationSteps.POP_IN}}))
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
static func _detach_ops(ops: Array[Dictionary], cell: Vector2i, start: float, end: float) -> void:
	var token: String = "dying:%s@%f" % [cell, start]
	ops.append(_op(start, 0, "detach", {"cell": cell, "token": token}))
	ops.append(_op(end, 0, "dying_end", {"token": token}))


## IR-180: a cleared piece STANDS on its cell, shrinking, from `start` (the pop begins) until `end`; then the cell is free. It is only removed if it is still the same piece then.
static func _pop_ops(ops: Array[Dictionary], cell: Vector2i, start: float, end: float) -> void:
	var token: String = "pop:%s@%f" % [cell, start]
	ops.append(_op(start, 0, "pop_start", {"cell": cell, "token": token, "t0": start, "dur": end - start}))
	ops.append(_op(end, 0, "pop_end", {"cell": cell, "token": token}))


static func _clear_ops(ops: Array[Dictionary], s: Dictionary, t0: float, d: float) -> void:
	var lifted: Array = s.get("lifted", [])
	var delays: Array = s.get("delays", [])
	var cells: Array = s.cells
	for k in range(cells.size()):
		var c: Vector2i = cells[k]
		if lifted.has(c):
			ops.append(_op(t0, 0, "ghost_take", {"cell": c}))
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
	for m in s.moves:
		var from: Vector2i = m["from"]
		var to: Vector2i = m["to"]
		var start: Vector2i = origin.get(from, from)
		origin.erase(from)
		origin[to] = start
	var delays: Dictionary = s.get("column_delays", {})
	var moves_delays: Dictionary = s.get("move_delays", {})
	for to in origin:
		var from: Vector2i = origin[to]
		if from == to:
			continue
		var own_delay: float = float(moves_delays.get(to, delays.get((to as Vector2i).x, 0.0)))   # IR-188: a piece's own start, else its column's
		var land: float = t0 + own_delay + float(s.get("fall_time", s.get("duration", 0.0)))
		var go: float = t0 + (own_delay if bool(s.get("staggered", false)) else 0.0)   # IR-180: a staggered piece leaves when its own column starts
		ops.append(_op(go, 0, "fall_pick", {"from": from, "token": "%s>%s@%f" % [from, to, t0]}))
		ops.append(_op(go, 1, "fall_drop", {"to": to, "token": "%s>%s@%f" % [from, to, t0], "end": land}))


static func _spawn_ops(ops: Array[Dictionary], s: Dictionary, t0: float) -> void:
	var delays: Dictionary = s.get("cell_delays", {})
	var columns: Dictionary = s.get("column_delays", {})
	for p in s.pieces:
		if bool(p.get("held", false)):
			continue
		var c: Vector2i = p.cell
		var delay: float = float(delays.get(c, columns.get(c.x, 0.0)))
		ops.append(_op(t0 + (delay if bool(s.get("staggered", false)) else 0.0), 1, "spawn", {"cell": c, "look": p.look, "show_at": t0 + delay, "end": t0 + delay + float(s.get("fall_time", 0.25))}))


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
				ops.append(_op(gone, 0, "consume", {"cell": cell, "kind": "rocket"}))
			ops.append(_op(gone, 1, "mark_show", {"id": "mark:%d" % i, "look": {"kind": kind, "color": "", "item": ""}}))
			ops.append(_op(t0 + d, 0, "mark_hide", {"id": "mark:%d" % i}))
		"blast", "orb_fire":
			var cell: Vector2i = s.cell
			var gone: float = t0 + float(s.get("swell", d * 0.5))   # no swell key: the tap-swell lasts the first half of the step
			var grow: Dictionary = s.get("carry_grow", {})
			if not grow.is_empty():
				gone = t0 + float(grow.time)
				ops.append(_op(t0, 0, "carry_grow", {"cell": cell, "grow": {"t0": t0, "time": float(grow.time), "to": float(grow.to)}}))
			if not (bool(s.get("popped_by_clear", false)) and name == "orb_fire"):   # IR-188: a tapped Jade Orb stays until the clear that includes it pops it (a Firecracker is gone after its swell, IR-164)
				ops.append(_op(gone, 0, "consume", {"cell": cell, "kind": KIND_OF_FIRE[name]}))
		"crane_takeoff":
			var from_cell: Vector2i = s.get("from_view", s.get("from", s.cell))
			var end: float = t0 + d
			if flights < landings.size():
				end = st[landings[flights]] + float(steps[landings[flights]].get("duration", 0.0))
			var carried: String = String(s.get("carried_kind", ""))
			ops.append(_op(t0, 0, "takeoff", {"id": flights, "from": from_cell, "pick_up": s.get("pick_up", NO_CELL), "carried": carried}))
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
					for k in range(e.cells.size()):
						_pop_ops(ops, e.cells[k], t0 + float((s.pop_delays as Array)[k]), t0 + float((s.pop_delays as Array)[k]) + float(s.pop))
				else:
					var logic_clear: Dictionary = {"cells": e.cells, "lifted": s.get("lifted", []), "delays": s.get("delays", []), "skip_pop": s.get("skip_pop", false), "beam_clear": s.get("beam_clear", false)}
					if s.has("glide_to"):   # IR-187
						logic_clear["glide_to"] = s.glide_to
						logic_clear["glide_cells"] = s.get("glide_cells", [])
					_clear_ops(ops, logic_clear, t0, float(s.get("pop", d)))
			"special_created":
				_finale_remove_op(ops, s, e.cell)   # IR-168
				ops.append(_op(t0, 1, "set_slot", {"cell": e.cell, "look": {"kind": e.kind, "color": e.color, "item": ""}, "anim": {}}))
			"fall":
				_fall_ops(ops, {"moves": e.data.get("moves", []), "column_delays": s.get("column_delays", {}), "move_delays": s.get("move_delays", {}), "fall_time": s.get("fall_time", d), "staggered": s.get("staggered", false)}, t0)
			"refill":
				var pieces: Array = []
				for p in s.pieces:
					if not bool(p.get("held", false)) and e.cells.has(p.cell):
						pieces.append(p)
				_spawn_ops(ops, {"pieces": pieces, "cell_delays": s.get("cell_delays", {}), "column_delays": s.get("column_delays", {}), "fall_time": s.get("fall_time", 0.25), "staggered": s.get("staggered", false)}, t0)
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
				ops.append(_op(st[i] + float((s.delays as Array)[k]), 1, "ghost_look", {"cell": cell, "look": look, "anim": {"kind": "pop", "t0": st[i] + float((s.delays as Array)[k]), "dur": AnimationSteps.POP_IN}}))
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
		slots[c] = {"look": grid[c], "phase": "standing", "anim": {}}
	return {"t": -1.0, "slots": slots, "ghosts": {}, "free": {}}


static func _copy(state: Dictionary, t: float) -> Dictionary:
	return {"t": t, "slots": (state.slots as Dictionary).duplicate(), "ghosts": (state.ghosts as Dictionary).duplicate(), "free": (state.free as Dictionary).duplicate()}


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
	match String(o.op):
		"swap":
			var ea: Variant = slots.get(o.a)
			var eb: Variant = slots.get(o.b)
			slots.erase(o.a)
			slots.erase(o.b)
			if eb != null:
				slots[o.a] = {"look": eb.look, "phase": "moving", "anim": {}, "land_at": float(o.end)}
				extra.append(_op(float(o.end), 1, "land", {"cell": o.a}))
			if ea != null:
				slots[o.b] = {"look": ea.look, "phase": "moving", "anim": {}, "land_at": float(o.end)}
				extra.append(_op(float(o.end), 1, "land", {"cell": o.b}))
		"bounce":
			for c in [o.a, o.b]:
				if slots.has(c) and slots[c].phase == "standing":
					slots[c] = {"look": slots[c].look, "phase": "moving", "anim": {}, "land_at": float(o.end)}
					extra.append(_op(float(o.end), 1, "land", {"cell": c}))
		"land":
			var e: Variant = slots.get(o.cell)
			if e != null and e.phase == "moving" and absf(float(e.land_at) - float(o.t)) < 0.00001:
				slots[o.cell] = {"look": e.look, "phase": "held" if ghosts.has(o.cell) else "standing", "anim": e.get("anim", {})}
		"remove":
			slots.erase(o.cell)
		"detach":
			if slots.has(o.cell):
				free[o.token] = {"look": slots[o.cell].look, "anim": {}}
				slots.erase(o.cell)
		"dying_end":
			free.erase(o.token)
		"glide_start":
			if slots.has(o.cell):
				var standing: Dictionary = (slots[o.cell] as Dictionary).duplicate()
				standing["token"] = o.token
				slots[o.cell] = standing
				free[o.token] = {"look": standing.look, "anim": {}, "glide": {"from": o.cell, "to": o.to, "t0": o.t0}}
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
		"pop_end":
			if slots.has(o.cell) and String(slots[o.cell].get("token", "")) == String(o.token):
				slots.erase(o.cell)
		"ghost_take":
			if slots.has(o.cell) and not ghosts.has(o.cell):
				ghosts[o.cell] = {"look": slots[o.cell].look, "anim": {}}
				slots.erase(o.cell)
		"ghost_look":
			ghosts[o.cell] = {"look": o.look, "anim": o.anim}
		"consume":
			ghosts.erase(o.cell)
			var held: Variant = slots.get(o.cell)
			if held != null and held.phase == "standing" and String(held.look.get("kind", "")).begins_with(String(o.kind)):
				slots.erase(o.cell)
			elif held != null and held.phase == "held":
				slots[o.cell] = {"look": held.look, "phase": "standing", "anim": held.get("anim", {})}
		"carry_grow":
			if ghosts.has(o.cell):
				var g: Dictionary = ghosts[o.cell].duplicate()
				var anim: Dictionary = (g.anim as Dictionary).duplicate()
				anim["grow"] = o.grow
				g["anim"] = anim
				ghosts[o.cell] = g
		"set_slot":
			slots[o.cell] = {"look": o.look, "phase": "standing", "anim": o.anim}
		"fall_pick":
			if slots.has(o.from):
				hands[o.token] = slots[o.from]
				slots.erase(o.from)
		"fall_drop":
			if hands.has(o.token):
				var piece: Dictionary = hands[o.token]
				hands.erase(o.token)
				slots[o.to] = {"look": piece.look, "phase": "moving", "anim": {}, "land_at": float(o.end)}
				extra.append(_op(float(o.end), 1, "land", {"cell": o.to}))
		"spawn":
			slots[o.cell] = {"look": o.look, "phase": "moving" if float(o.show_at) <= float(o.t) + 0.0 else "hidden", "anim": {}, "land_at": float(o.end)}
			extra.append(_op(float(o.show_at), 1, "show", {"cell": o.cell, "end": float(o.end)}))
			extra.append(_op(float(o.end), 1, "land", {"cell": o.cell}))
		"show":
			var h: Variant = slots.get(o.cell)
			if h != null and h.phase == "hidden" and absf(float(h.land_at) - float(o.end)) < 0.00001:
				slots[o.cell] = {"look": h.look, "phase": "moving", "anim": {}, "land_at": h.land_at}
		"takeoff":
			ghosts.erase(o.from)
			var crane: Variant = slots.get(o.from)
			var crane_look: Dictionary = {"kind": "crane", "color": "", "item": ""}
			if crane != null and String(crane.look.get("kind", "")) == "crane":
				crane_look = crane.look
				slots.erase(o.from)
			elif crane != null and crane.phase == "held":
				slots[o.from] = {"look": crane.look, "phase": "standing", "anim": {}}
			free["crane:%d" % int(o.id)] = {"look": crane_look, "anim": {}}
			if String(o.carried) != "":
				var item: Dictionary = {"kind": String(o.carried), "color": "", "item": ""}
				var pick: Vector2i = o.pick_up
				if slots.has(pick):
					item = slots[pick].look
					slots.erase(pick)
				free["carried:%d" % int(o.id)] = {"look": item, "anim": {"kind": "carry", "scale": 0.45}}
		"landing":
			free.erase("crane:%d" % int(o.id))
			var carried: Variant = free.get("carried:%d" % int(o.id))
			free.erase("carried:%d" % int(o.id))
			if carried != null and (o.cell as Vector2i) != NO_CELL:
				ghosts[o.cell] = {"look": carried.look, "anim": {"kind": "carry", "scale": float(o.scale)}}
		"mark_show":
			free[o.id] = {"look": o.look, "anim": {}}
		"mark_hide":
			free.erase(o.id)
		"edge_show":
			free["edge"] = {"look": o.look, "anim": o.anim}
		"edge_hide":
			free.erase("edge")
		"sync":
			slots.clear()
			ghosts.clear()
			free.clear()
			for c in o.grid:
				slots[c] = {"look": o.grid[c], "phase": "standing", "anim": {}}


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
