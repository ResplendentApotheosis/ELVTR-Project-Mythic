# The HELD pictures of IR-367: a playable cell is never drawn bare. A cell nothing live is drawn in keeps its last picture (a cleared piece, a special or Crane that left, the lantern while it
# floats, an obstacle's last picture) until the first frame another picture covers it; a cell the logic never fills shows its floor. Pure and static: it reads the plan (PictureTimeline) only,
# adds no event and no random draw, and is built one frame at a time and cached, so a view that asks every frame and a test that scans the plan both pay for each frame once.
# Check: tests/presentation/test_bare_rules_ir367.gd and test_picture_bare_gate_ir352.gd (they read PictureTimeline.held_pictures_at, which calls this).

extends RefCounted

const FRAME: float = 1.0 / 60.0
const EPS: float = 0.000001
const OVERLAP_LIMIT: float = 0.25   # IR-233 (1)
## IR-367 (2) and OQ-391 (a), (e): a held fading piece is the piece's normal picture, slightly dimmed, never under the 0.50 floor.
const GHOST_ALPHA: float = 0.62
const LANTERN_ALPHA_FROM: float = 0.90
const LANTERN_ALPHA_FLOOR: float = 0.50
const LANTERN_FLOAT: float = 0.25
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
	_state = {"steps": steps, "before": before, "size": steps.size(), "typed": typed, "starts": starts, "cells": cells, "dead": dead, "dead_from": dead_from, "lantern": lantern, "lantern_color": lantern_color, "landings": landings,
		"setoff": setoff, "blast": has_blast(steps), "frames": [], "last": {}, "since": {}, "last_frame": int(ceil(AnimationSteps.total_duration(typed) / FRAME)) + 2}
	return _state


static func _advance(st: Dictionary) -> void:
	var i: int = (st.frames as Array).size()
	var t: float = float(i) * FRAME
	var live: Dictionary = {}   # cell -> best live picture look
	var share: Dictionary = {}
	for pic in PictureTimeline.all_pictures_at(st.steps, t, st.before):
		if bool(pic.get("hidden", false)) or not bool(pic.get("visible", true)) or bool(pic.get("on_fade_layer", false)) or String(pic.get("layer", "")) == "fading":   # IR-372: a picture hidden over a void covers no cell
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
		var kind: String = "fading"
		var cls: String = "other_visible"
		var alpha: float = GHOST_ALPHA
		if (st.dead as Dictionary).has(c) and (not (st.dead_from as Dictionary).has(c) or t >= float(st.dead_from[c]) - EPS):
			kind = "floor"
			alpha = 1.0
		elif (st.lantern as Dictionary).has(c) and not look.has("kind"):
			kind = "lantern"
			look = {"kind": "lantern", "color": String((st.lantern_color as Dictionary).get(c, ""))}
			cls = "lantern"
			alpha = lerpf(LANTERN_ALPHA_FROM, LANTERN_ALPHA_FLOOR, clampf((t - float(st.lantern[c])) / LANTERN_FLOAT, 0.0, 1.0))
		elif not look.has("kind"):
			kind = "obstacle"
			if _crane_hits(st, c):
				cls = "crane_clears_first"
		elif String(look.kind) == "crane":
			kind = "crane_slot"
			cls = "crane_flight"
		elif SPECIALS.has(String(look.kind)):
			kind = "special_slot"
			cls = "special_fire"
		elif bool(st.setoff):
			cls = "setoff_step"
		entries.append({"cell": c, "class": cls, "alpha": alpha, "kind": kind, "pos": Vector2(c), "scale": 1.0, "look": look, "since": float(since[c])})
	(st.frames as Array).append(entries)


## True when a Crane's landing lands on or next to the cell (the cell's obstacle is the one the Crane clears first).
static func _crane_hits(st: Dictionary, c: Vector2i) -> bool:
	return (st.landings as Dictionary).has(c)
