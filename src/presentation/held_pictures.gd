# The RULE-WAIT cells of IR-382 (was the held pictures of IR-367; IR-380 removed every ghost, dimmed copy and alpha floor). A playable cell a RULE keeps from refilling yet (a Crane must clear
# it first, a set-off special waits its turn, a lantern floats away, a special or Crane left its slot, a cell the logic never fills) shows the PLAIN FLOOR TILE: no picture, no tint. This file only
# says WHICH cells those are (entries of kind "floor", alpha 1.0); it draws nothing. A plain cleared piece that no rule holds back is simply bare until its filler arrives.
# Pure and static: reads the plan (PictureTimeline) only, adds no event and no random draw, built one frame at a time and cached.
# Check: tests/presentation/test_flow_ir380_382.gd (RuleWaits.list, floor_cells_at) and test_picture_bare_gate_ir352.gd.

extends RefCounted

const FRAME: float = 1.0 / 60.0
const EPS: float = 0.000001
const OVERLAP_LIMIT: float = 0.25   # IR-233 (1)
const LANTERN_FLOAT: float = 0.25
const REFILL_TAIL: float = 0.30   # a fall needs about this long after the effect that held it (IR-380 (5))
const SPECIALS: Array[String] = ["rocket", "firecracker", "orb"]

static var _state: Dictionary = {}


## The held pictures at plan time `t`: [{cell, class, alpha, kind, pos, scale, look}] (see tests/API_CONTRACT_d.md D1). Frame-exact: t is read on the 1/60 s grid.
static func at(steps: Array, t: float, before: Dictionary = {}) -> Array[Dictionary]:
	var st: Dictionary = _ensure(steps, before)
	if bool(st.blast):
		return []
	var idx: int = clampi(int(floor(t / FRAME + 0.001)), 0, int(st.last_frame))
	while (st.frames as Array).size() <= idx:
		_advance(st)
	var out: Array[Dictionary] = []
	var have: Dictionary = {}
	for e in st.frames[idx]:
		out.append(e)
		have[e.cell] = true
	# Between two frames (t off the 1/60 s grid) a cell the NEXT frame holds is already held: the live reading uses the exact t, so a one-frame gap between the old picture and a small growing one would read bare (IR-355 (3)).
	if t / FRAME - floorf(t / FRAME + 0.001) > 0.002 and idx < int(st.last_frame):
		while (st.frames as Array).size() <= idx + 1:
			_advance(st)
		for e in st.frames[idx + 1]:
			if not have.has(e.cell):
				out.append(e)
	return out


## True when the plan holds the Orb + Orb blast (no ghost of a blasted piece is held, IR-367 (6)).
static func has_blast(steps: Array) -> bool:
	for s in steps:
		if String(s.type) == "orb_blast":
			return true
	return false


## The first frame (s) in which a filling piece starts to move after the Orb + Orb blast; -1.0 when the plan has no blast (IR-367 (6)).
static func blast_refill_start(steps: Array) -> float:
	var typed: Array[Dictionary] = []
	typed.assign(steps)
	var starts: Array[float] = AnimationSteps.start_times(typed)
	var bi: int = -1
	for i in range(typed.size()):
		if String(typed[i].type) == "orb_blast":
			bi = i
			break
	if bi < 0:
		return -1.0
	var best: float = INF
	for i in range(bi, typed.size()):
		var s: Dictionary = typed[i]
		var ty: String = String(s.type)
		if ty == "fall":
			var md: Dictionary = s.get("move_delays", {})
			var cd: Dictionary = s.get("column_delays", {})
			for m in s.get("moves", []):
				if m["from"] == m["to"]:
					continue
				best = minf(best, starts[i] + float(md.get(m["to"], cd.get((m["to"] as Vector2i).x, 0.0))))
		elif ty == "spawn":
			var sd: Dictionary = s.get("cell_delays", {})
			var sc: Dictionary = s.get("column_delays", {})
			for p in s.get("pieces", []):
				if bool(p.get("held", false)):
					continue
				best = minf(best, starts[i] + float(sd.get(p.cell, sc.get((p.cell as Vector2i).x, 0.0))))
	if best == INF:
		return starts[bi] + float(typed[bi].get("duration", 0.0))
	return maxf(best, starts[bi])


static func _ensure(steps: Array, before: Dictionary) -> Dictionary:
	if not _state.is_empty() and is_same(steps, _state.steps) and is_same(before, _state.before) and steps.size() == int(_state.size):
		return _state
	var typed: Array[Dictionary] = []
	typed.assign(steps)
	var starts: Array[float] = AnimationSteps.start_times(typed)
	var grid_before: Dictionary = before
	var grid_after: Dictionary = {}
	var has_after: bool = false
	for s in typed:
		if String(s.type) == "sync":
			if grid_before.is_empty():
				grid_before = s.get("before", {})
			grid_after = s.get("grid", {})
			has_after = true
	var cells: Dictionary = {}   # cell -> time the cell is watched from
	var dead: Dictionary = {}
	var lantern: Dictionary = {}   # cell -> float start
	var lantern_color: Dictionary = {}
	var landings: Dictionary = {}
	var converts: Dictionary = {}   # cell -> start of the Orb conversion that turns its piece into a waiting special (it grows on its slot, IR-355 (3))
	var windows: Array[Array] = []   # [from, to, class]: while a Crane flies or a special fires (and for REFILL_TAIL after it) the cells it keeps the logic from refilling are rule waits
	var dead_from: Dictionary = {}   # cell -> time its floor shows (cells that held an obstacle, never a piece)
	for c in grid_before:
		cells[c] = 0.0
		if has_after and not grid_after.has(c):
			dead[c] = true
	var setoff: bool = false
	for i in range(typed.size()):
		var s2: Dictionary = typed[i]
		var ty: String = String(s2.type)
		if ty == "fire" and s2.has("set_off_by"):
			setoff = true
		if ty == "fire" and ["crane_takeoff", "crane_landing", "rocket_fire", "blast", "orb_fire"].has(String(s2.get("name", ""))):
			windows.append([starts[i], starts[i] + float(s2.get("duration", 0.0)) + REFILL_TAIL, "crane_flight" if String(s2.get("name", "")).begins_with("crane") else "special_fire"])
		if ty == "clear" and s2.has("delays"):   # a beam or an Orb wave pops its cells one after the other; a piece above a cell waits for the cell below it to pop (IR-355 (3))
			var longest: float = 0.0
			for dl in s2.delays:
				longest = maxf(longest, float(dl))
			if longest > 0.2:
				windows.append([starts[i], starts[i] + longest + float(s2.get("duration", 0.0)) + REFILL_TAIL, "special_fire"])
		if ty == "convert":
			for cv in s2.get("cells", []):
				converts[cv] = minf(float(converts.get(cv, INF)), starts[i])
		if ty == "fire" and String(s2.get("name", "")) == "crane_landing":
			landings[s2.get("cell", Vector2i(-9, -9))] = true
		if ty != "hit" and ty != "obstacle_cleared" and ty != "light_up":
			continue
		var touched: Array = []
		if s2.has("cell") and s2.cell is Vector2i:
			touched.append(s2.cell)
		if ty == "obstacle_cleared" and s2.get("rect") is Rect2i:
			touched.append_array(AnimationSteps.rect_cells(s2.rect))
		for c2 in s2.get("cells", []):
			touched.append(c2)
		for c3 in touched:
			if has_after and not grid_after.has(c3) and not grid_before.has(c3) and (ty == "obstacle_cleared" or ty == "light_up"):   # IR-367 (7): an obstacle or lantern the move cleared on a cell the logic never fills: the dead-cell floor from the end of its break picture on
				var from_t: float = starts[i] + (float(s2.get("duration", 0.0)) if ty == "obstacle_cleared" else LANTERN_FLOAT)
				dead_from[c3] = minf(float(dead_from.get(c3, INF)), from_t)
				dead[c3] = true
				cells[c3] = minf(float(cells.get(c3, INF)), from_t)
				continue
			if grid_before.has(c3) or (has_after and not grid_after.has(c3)):
				continue   # a cell with a piece is tracked from the start; a cell nothing ever fills keeps its obstacle (drawn by the obstacle layer)
			cells[c3] = minf(float(cells.get(c3, INF)), starts[i])
			if ty == "light_up":
				lantern[c3] = minf(float(lantern.get(c3, INF)), starts[i])
				lantern_color[c3] = String(s2.get("color", ""))
	_state = {"steps": steps, "before": before, "size": steps.size(), "typed": typed, "starts": starts, "cells": cells, "dead": dead, "dead_from": dead_from, "lantern": lantern, "lantern_color": lantern_color, "landings": landings, "converts": converts, "windows": windows,
		"setoff": setoff, "blast": has_blast(steps), "frames": [], "last": {}, "since": {}, "last_frame": int(ceil(AnimationSteps.total_duration(typed) / FRAME)) + 2}
	return _state


static func _advance(st: Dictionary) -> void:
	var i: int = (st.frames as Array).size()
	var t: float = float(i) * FRAME
	var live: Dictionary = {}   # cell -> best live picture look
	var share: Dictionary = {}
	for pic in PictureTimeline.all_pictures_at(st.steps, t, st.before):
		if bool(pic.get("hidden", false)) or bool(pic.get("on_fade_layer", false)) or String(pic.get("layer", "")) == "fading":   # a picture hidden over a void (IR-372) still counts here: the cell shows its plain floor either way, so nothing is drawn differently
			continue
		var xy: Vector2 = pic.cell
		var sc: float = float(pic.get("scale", 1.0))
		for cx in range(int(floor(xy.x - 0.5 - sc * 0.5)), int(ceil(xy.x + 0.5 + sc * 0.5)) + 1):
			for cy in range(int(floor(xy.y - 0.5 - sc * 0.5)), int(ceil(xy.y + 0.5 + sc * 0.5)) + 1):
				var w: float = maxf(0.0, minf(xy.x + sc * 0.5, float(cx) + 0.5) - maxf(xy.x - sc * 0.5, float(cx) - 0.5))
				var h: float = maxf(0.0, minf(xy.y + sc * 0.5, float(cy) + 0.5) - maxf(xy.y - sc * 0.5, float(cy) - 0.5))
				var ov: float = w * h
				if ov > OVERLAP_LIMIT:
					var cc: Vector2i = Vector2i(cx, cy)
					if ov > float(share.get(cc, 0.0)):
						share[cc] = ov
						live[cc] = {"kind": String(pic.get("kind", "plain")), "color": String(pic.get("color", "")), "item": String(pic.get("item", ""))}
	var entries: Array[Dictionary] = []
	var last: Dictionary = st.last
	var since: Dictionary = st.since
	for c in st.cells:
		if t < float(st.cells[c]) - EPS:
			continue
		if live.has(c):
			last[c] = live[c]
			since.erase(c)
			continue
		if not since.has(c):
			since[c] = t
		var look: Dictionary = last.get(c, {})
		var cls: String = "other_visible"
		var rule_wait: bool = true
		if (st.dead as Dictionary).has(c) and (not (st.dead_from as Dictionary).has(c) or t >= float(st.dead_from[c]) - EPS):
			cls = "floor"
		elif (st.lantern as Dictionary).has(c) and not look.has("kind"):
			cls = "lantern"
		elif not look.has("kind"):
			if _crane_hits(st, c):   # the obstacle layer draws the obstacle's own picture until the Crane's landing (IR-380 (3)); the cell is not bare
				cls = "crane_clears_first"
		elif String(look.kind) == "crane":
			cls = "crane_flight"
		elif (st.converts as Dictionary).has(c) and t >= float(st.converts[c]) - EPS:
			cls = "special_fire"   # a converted special waits on its slot (it grows there, drawn by the view), IR-380 (4)
		elif SPECIALS.has(String(look.kind)):
			cls = "special_fire"
		elif bool(st.setoff):
			cls = "setoff_step"
		else:
			rule_wait = false   # IR-380: a cleared plain piece has no ghost; the cell is bare until its filler arrives (it is not a rule wait) ...
			for w in (st.windows as Array):   # ... unless a Crane is flying or a special firing, which the logic makes the refill wait for (IR-353, IR-354)
				if t >= float(w[0]) - EPS and t < float(w[1]):
					rule_wait = true
					cls = String(w[2])
					break
		if not rule_wait:
			continue
		# IR-380 / IR-382: a listed cell shows the plain floor tile (or its obstacle's own picture): no copy, no dimming, no tint
		entries.append({"cell": c, "class": cls, "alpha": 1.0, "kind": "floor", "pos": Vector2(c), "scale": 1.0, "look": {}, "since": float(since[c])})
	(st.frames as Array).append(entries)


## True when a Crane's landing lands on or next to the cell (the cell's obstacle is the one the Crane clears first).
static func _crane_hits(st: Dictionary, c: Vector2i) -> bool:
	return (st.landings as Dictionary).has(c)
