# IR-226 to IR-230: the plan step of a hero booster. One `booster` step holds the icon announcement (0.3 s), the four effect pictures with their own start times, the shockwave ring (Hoof, Tail),
# the Peach's flight or the Fan's sweep, and `contact` = the offset at which the board first changes. The steps the logic made for the booster (collect, clear, hit) start from that contact.
# Pure data on Dictionaries: no nodes, no waiting. Check: run res://tests/presentation/test_booster_ir226.gd and the ir227 to ir230 tests.
class_name BoosterPlan
extends RefCounted

const ICON_DIR: String = "res://assets/ui/"
const ANNOUNCE: float = 0.30         # IR-226: the icon pops for about 0.3 s
const FRAME_TIME: float = 0.05       # frames 1 to 3: about 0.05 s each
const HOLD: float = 0.12             # frame 4 is held 0.10 to 0.15 s (PROVISIONAL, OQ-309 b)
const FADE: float = 0.08             # then fades in at most 0.1 s (PROVISIONAL, OQ-309 b)
const RING_TIME: float = 0.15        # IR-227: the shockwave ring lasts 0.15 s
const PEACH_STEP: float = 0.039      # one cell per 0.039 s, the Rocket beam's pace (IR-133)
const PEACH_SMEAR: float = 2.0 / 60.0   # peach_3 is stretched on purpose: two frames at most
const SWEEP: float = 0.3             # IR-230: the Fan's sweep
const SIZES: Dictionary = {"hoof": 2.4, "tail": 3.4, "peach": 1.6}   # picture canvas sides in cells
const HOOF_CUT: float = 0.12         # the leg's flat cut sits this share of the canvas height below its top
const HOOF_TOE: float = 0.73         # the toes touch at this share of the canvas height
const KEYS: Dictionary = {"hoof_tap": "hoof", "tail_slam": "tail", "peach_toss": "peach", "feather_fan": "fan"}
const ROTATION: Dictionary = {"row": 0.0, "col": 90.0, "diag_down_right": 45.0, "diag_down_left": 135.0}


static func is_booster_step(s: Dictionary) -> bool:
	return String(s.get("type", "")) == "booster"


## The plan step for one `booster` event on a board of `width` x `height` cells.
static func make(e: BoardEvent, width: int, height: int) -> Dictionary:
	var name: String = String(e.data.get("name", ""))
	if not KEYS.has(name):
		return {}   # a booster event with no known name draws nothing
	var base: String = String(KEYS.get(name, "hoof"))
	var step: Dictionary = {"type": "booster", "name": name, "cell": e.cell, "blocks": false, "cells": (e.cells as Array).duplicate()}
	var announce: Dictionary = {"picture": "%sbooster_%s.png" % [ICON_DIR, name], "cell": e.cell, "at_board_centre": name == "feather_fan", "start": 0.0,
		"duration": ANNOUNCE, "from_scale": 0.5, "to_scale": 1.0}
	step["announce"] = announce
	var t: float = ANNOUNCE
	var frames: Array[Dictionary] = []
	for k in range(4):
		frames.append({"key": "%s_%d" % [base, k + 1], "start": t, "duration": FRAME_TIME, "cell": e.cell, "scale": 1.0, "rotation": 0.0})
		t += FRAME_TIME
	frames[3]["duration"] = HOLD
	frames[3]["fade"] = FADE
	step["frames"] = frames
	var contacts: Dictionary = {}
	match name:
		"hoof_tap":
			var cut_up: float = HOOF_TOE * SIZES.hoof - HOOF_CUT * SIZES.hoof   # canvas rows from the cell centre up to the flat cut
			for k in range(4):
				var natural: float = float(e.cell.y) + 0.5 - cut_up
				var top: float = natural
				if k == 0:
					top = minf(-0.5, natural - 1.0)   # frame 1: the flat cut is above the board edge
				elif k == 1:
					top = minf(natural, (minf(-0.5, natural - 1.0) + natural) * 0.5)
				frames[k]["size_cells"] = SIZES.hoof
				frames[k]["flat_top_row"] = top
				frames[k]["top_fade"] = {"alpha_top": 0.0, "rise_share": 0.2}   # the top of the picture fades in over its top fifth
			var contact: float = float(frames[2].start)
			step["contact"] = contact
			step["shockwave"] = _ring(frames[2].start, e.cell, 1.0, 3.0)
			contacts[e.cell] = contact
		"tail_slam":
			for k in range(4):
				frames[k]["size_cells"] = SIZES.tail
			var contact_t: float = float(frames[2].start)
			step["contact"] = contact_t
			step["shockwave"] = _ring(frames[2].start, e.cell, 1.0, 3.4)
			for c in e.cells:
				contacts[c] = contact_t + 0.02 * float(absi(c.x - e.cell.x) + absi(c.y - e.cell.y))
		"peach_toss":
			var line: String = String(e.data.get("line", "row"))
			var cells: Array = (e.cells as Array).duplicate()
			cells.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.y < b.y or (a.y == b.y and a.x < b.x))
			var first_at: float = float(frames[1].start)   # the peach leaves the first cell when its windup ends
			var times: Array[float] = []
			for k in range(cells.size()):
				times.append(first_at + PEACH_STEP * float(k))
			var rot: float = float(ROTATION.get(line, 0.0))
			frames[2]["duration"] = PEACH_SMEAR
			frames[3]["start"] = float(frames[2].start) + PEACH_SMEAR
			for k in range(4):
				frames[k]["rotation"] = rot
				frames[k]["size_cells"] = SIZES.peach
			if not cells.is_empty():
				frames[0]["cell"] = cells[0]
				frames[1]["cell"] = cells[0]
				frames[2]["cell"] = cells[0]
				frames[3]["cell"] = cells[cells.size() - 1]
			step["flight"] = {"cells": cells, "times": times, "rotation": rot}
			step["contact"] = first_at
			for k in range(cells.size()):
				contacts[cells[k]] = float(times[k])
		"feather_fan":
			for k in range(4):
				frames[k]["width_cells"] = float(width)
				frames[k]["size_cells"] = float(width)
			var sweep_at: float = float(frames[3].start)
			frames[3]["duration"] = SWEEP
			frames[3]["fade"] = FADE
			step["sweep"] = {"start": sweep_at, "duration": SWEEP}
			step["contact"] = sweep_at
	step["contacts"] = contacts
	var end: float = float(frames[3].start) + float(frames[3].duration) + FADE
	if name == "peach_toss":
		var flight: Dictionary = step.flight
		var times2: Array = flight.times
		if not times2.is_empty():
			end = maxf(end, float(times2[times2.size() - 1]) + HOLD + FADE)
	step["duration"] = end
	step["lead"] = float(step.contact)
	step["height_cells"] = height
	return step


static func _ring(start: float, cell: Vector2i, from_cells: float, to_cells: float) -> Dictionary:
	return {"key": "shockwave", "start": start, "duration": RING_TIME, "cell": cell, "from_cells": from_cells, "to_cells": to_cells}


## True when the flat cut of the Hoof's leg would show opaque over a board cell in frame `k`: its top edge is on the board AND the top is not faded out.
static func hoof_top_visible(step: Dictionary, k: int) -> bool:
	var frames: Array = step.get("frames", [])
	if k < 0 or k >= frames.size():
		return false
	var f: Dictionary = frames[k]
	if not f.has("flat_top_row"):
		return false
	var fade: Dictionary = f.get("top_fade", {})
	return float(f.flat_top_row) >= 0.0 and float(fade.get("alpha_top", 1.0)) > 0.0


## Links the steps the logic made for each booster to its contact: collect, hit, obstacle_cleared, debris and the first clear of the booster's cells start at the booster's start + their
## contact offset (a Tail Slam's sides 0.02 s later, a Peach Toss's cell k at times[k]); a Fan's shuffle starts at the sweep. The clear's per-cell delays follow the same offsets.
static func link(steps: Array[Dictionary]) -> void:
	for b in range(steps.size()):
		if not is_booster_step(steps[b]):
			continue
		var booster: Dictionary = steps[b]
		var contacts: Dictionary = booster.contacts
		var contact: float = float(booster.contact)
		var cleared: bool = false
		for j in range(b + 1, steps.size()):
			var s: Dictionary = steps[j]
			var ty: String = String(s.type)
			if is_booster_step(s) or ty == "fall" or ty == "spawn" or ty == "sync":
				break
			if ty == "shuffle":
				s["with"] = b
				s["offset"] = contact
				var rows: Dictionary = {}
				var ys: Array[int] = []
				for p in s.pieces:
					if not ys.has(int(p.cell.y)):
						ys.append(int(p.cell.y))
				var top: int = 0
				var bottom: int = int(booster.get("height_cells", 9)) - 1
				for y in range(top, bottom + 1):
					rows[y] = SWEEP * float(y - top) / float(maxi(bottom - top, 1))
				s["row_delays"] = rows
				s["duration"] = SWEEP
				continue
			if ty == "clear" and not cleared and not s.has("with") and not bool(s.get("skip_pop", false)):
				cleared = true
				var cells: Array = s.cells
				var delays: Array[float] = []
				for c in cells:
					delays.append(maxf(float(contacts.get(c, contact)) - contact, 0.0))
				s["with"] = b
				s["offset"] = contact
				s["delays"] = delays
				continue
			if ["collect", "hit", "obstacle_cleared", "debris"].has(ty) and not s.has("with"):
				var at: float = contact
				var cell: Vector2i = s.get("cell", Vector2i(-1, -1))
				if contacts.has(cell):
					at = float(contacts[cell])
				s["with"] = b
				s["offset"] = at
				s["blocks"] = false
				s["lead"] = 0.0
