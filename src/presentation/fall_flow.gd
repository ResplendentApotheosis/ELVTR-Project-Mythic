# IR-231 (27 Dec 2026): the gravity passes of one resolve stage (the `fall` steps with no clear between them) play as ONE overlapping flow.
# A piece of a later pass starts when its target cell has been left (no live picture over 25 percent of it, IR-233), a piece that moves twice
# starts its second leg when its first ends, and the stage from first start to last landing lasts at most STAGE_MAX: the fall time is shortened
# down to the floor first, then the starts are squeezed together. Looks only: moves, events and final cells are untouched.
# Check: run res://tests/presentation/test_fall_stage_ir231.gd and tools/timing/step_dump.gd -- staircase.
class_name FallFlow
extends RefCounted

const STAGE_MAX: float = 0.4       # IR-171 (1): the link cap
const FLOOR: float = 0.12          # AnimationSteps.STEP_FLOORS default
const OVERLAP_LIMIT: float = 0.25  # IR-233
const BETWEEN: Array[String] = ["spawn", "squash", "debris", "spark", "hit", "obstacle_cleared", "goal_done", "light_up", "dew_given", "ally_free", "shake"]


## Re-times every fall stage of `steps` (call after the steps have their first timing, before the final sync is added).
static func apply(steps: Array[Dictionary]) -> void:
	var i: int = 0
	while i < steps.size():
		if String(steps[i].type) == "fall" and not (steps[i].moves as Array).is_empty() and not steps[i].has("at"):
			var group: Array[int] = [i]
			var j: int = i + 1
			while j < steps.size():
				var t: String = String(steps[j].type)
				if t == "fall":
					if steps[j].has("at"):
						break
					if not (steps[j].moves as Array).is_empty():
						group.append(j)
				elif not BETWEEN.has(t):
					break
				j += 1
			if group.size() >= 2:
				_flow(steps, group, j)
			i = group[group.size() - 1] + 1
		else:
			i += 1


## Seconds after a piece starts a move of `delta` cells (quad ease-in over `ft`) until it covers its own cell by 25 percent or less.
static func vacate_time(delta: Vector2, ft: float) -> float:
	var k: int = 0
	while k <= 200:
		var u2: float = (float(k) / 200.0) * (float(k) / 200.0)
		if maxf(0.0, 1.0 - absf(delta.x) * u2) * maxf(0.0, 1.0 - absf(delta.y) * u2) <= OVERLAP_LIMIT:
			return ft * float(k) / 200.0
		k += 1
	return ft


static func _flow(steps: Array[Dictionary], group: Array[int], trail: int) -> void:
	var starts: Array[float] = AnimationSteps.start_times(steps)
	var spawns: Array[int] = []
	for j in range(group[0], trail):   # the refills inside the stage and the ones right after its last pass
		if String(steps[j].type) == "spawn":
			spawns.append(j)
	var f0: float = 0.0
	for g in group:
		f0 = maxf(f0, float(steps[g].get("fall_time", 0.25)))
	var lower: Array = []   # per pass: Array of float (the earliest start of each move: pass 0 keeps its own delay, e.g. the wait for a pop)
	for k in range(group.size()):
		var s: Dictionary = steps[group[k]]
		var md: Dictionary = s.get("move_delays", {})
		var cd: Dictionary = s.get("column_delays", {})
		var row: Array[float] = []
		for m in s.moves:
			var to: Vector2i = m["to"]
			row.append(float(md.get(to, cd.get(to.x, 0.0))) + (starts[group[0]] - starts[group[0]]) if k == 0 else 0.0)
		lower.append(row)
	var f: float = f0
	var plan: Dictionary = _schedule(steps, group, lower, f, spawns)
	while float(plan.length) > STAGE_MAX + 0.0001 and f > FLOOR + 0.0001:
		f = maxf(FLOOR, f - 0.01)
		plan = _schedule(steps, group, lower, f, spawns)
	var squeeze: float = 1.0
	if float(plan.length) > STAGE_MAX + 0.0001:
		var latest: float = float(plan.length) - f
		squeeze = maxf(0.0, (STAGE_MAX - f) / maxf(latest, 0.0001))
	# write the pass steps
	var stage_end: float = 0.0
	var offsets: Array = plan.offsets
	var first: int = group[0]
	for k in range(group.size()):
		var s: Dictionary = steps[group[k]]
		var o: Array = offsets[k]
		var lo: float = INF
		for v in o:
			lo = minf(lo, float(v) * squeeze)
		var per_move: Dictionary = {}
		var longest: float = 0.0
		for n in range(s.moves.size()):
			var rel: float = float(o[n]) * squeeze - (lo if k > 0 else 0.0)
			per_move[(s.moves[n] as Dictionary)["to"]] = rel
			longest = maxf(longest, rel)
			stage_end = maxf(stage_end, float(o[n]) * squeeze + f)
		s["move_delays"] = per_move
		s["column_delays"] = {}
		s["fall_time"] = f
		s["stage_f"] = f
		s["staggered"] = true
		if k > 0:
			s["with"] = first
			s["offset"] = lo
			s["blocks"] = false
			s["lead"] = 0.0
			s["duration"] = f + longest
			s["base_duration"] = s["duration"]
			s.erase("at")
	for sp in spawns:
		var s2: Dictionary = steps[sp]
		var cell_delays: Dictionary = {}
		var sd: Dictionary = plan.spawn_d[sp]
		var base: float = float(sd.get("floor", 0.0)) * squeeze
		for p in s2.pieces:
			var c: Vector2i = p.cell
			cell_delays[c] = maxf(float(sd.get(c, 0.0)) * squeeze - base, 0.0)
			stage_end = maxf(stage_end, base + float(cell_delays[c]) + f)
		s2["cell_delays"] = cell_delays
		s2["column_delays"] = {}
		s2["fall_time"] = f
		s2["stage_f"] = f
		s2["staggered"] = true
		s2["with"] = first
		s2["offset"] = base
	var total: float = maxf(stage_end, f)
	steps[first]["duration"] = total
	steps[first]["base_duration"] = total
	for sp2 in spawns:
		steps[sp2]["duration"] = maxf(total - float(steps[sp2].get("offset", 0.0)), f)
		steps[sp2]["base_duration"] = steps[sp2]["duration"]


## Offsets (seconds after the stage start) of every move for the fall time `f`; `length` = last landing; `left_at` = cell -> when its piece has left it.
static func _schedule(steps: Array[Dictionary], group: Array[int], lower: Array, f: float, spawns: Array[int]) -> Dictionary:
	var left_at: Dictionary = {}
	var spawn_d: Dictionary = {}   # spawn step -> cell -> start delay
	var spawn_done: Array[int] = []
	var landed_at: Dictionary = {}
	var offsets: Array = []
	var length: float = 0.0
	var prev_lo: float = 0.0   # a pass never starts before the pass before it (the view and the plan tracker hand pieces over in step order)
	for k in range(group.size()):
		_place_spawns(steps, spawns, spawn_done, group[k], left_at, landed_at, spawn_d, f, prev_lo)
		var moves: Array = steps[group[k]].moves
		var row: Array[float] = []
		for n in range(moves.size()):
			var from: Vector2i = moves[n]["from"]
			var to: Vector2i = moves[n]["to"]
			var o: float = float((lower[k] as Array)[n])
			if left_at.has(to):
				o = maxf(o, float(left_at[to]))
			if landed_at.has(from):
				o = maxf(o, float(landed_at[from]))
			o = maxf(o, prev_lo)
			row.append(o)
			length = maxf(length, o + f)
		for n in range(moves.size()):
			var from2: Vector2i = moves[n]["from"]
			var to2: Vector2i = moves[n]["to"]
			landed_at.erase(from2)
		for n in range(moves.size()):
			var from3: Vector2i = moves[n]["from"]
			var to3: Vector2i = moves[n]["to"]
			left_at[from3] = row[n] + vacate_time(Vector2(to3 - from3), f)
			landed_at[to3] = row[n] + f
			left_at.erase(to3)
		offsets.append(row)
		prev_lo = INF
		for v in row:
			prev_lo = minf(prev_lo, v)
	_place_spawns(steps, spawns, spawn_done, 1 << 30, left_at, landed_at, spawn_d, f, prev_lo)
	for sd in spawn_d.values():
		for dv in (sd as Dictionary).values():
			length = maxf(length, float(dv) + f)
	return {"offsets": offsets, "length": length, "left_at": left_at, "spawn_d": spawn_d}


## The refill steps before step index `before`: every new piece starts when the cell it enters has been left (it grows into view from above), and lands `f` later.
static func _place_spawns(steps: Array[Dictionary], spawns: Array[int], done: Array[int], before: int, left_at: Dictionary, landed_at: Dictionary, spawn_d: Dictionary, f: float, floor_t: float) -> void:
	for sp in spawns:
		if sp >= before or done.has(sp):
			continue
		done.append(sp)
		var s: Dictionary = steps[sp]
		var rise: Dictionary = s.get("rise", {})
		var old: Dictionary = s.get("cell_delays", {})
		var per_cell: Dictionary = {}
		for p in s.pieces:
			var c: Vector2i = p.cell
			var r: float = float(maxi(int(rise.get(c.x, 1)), 1))
			var d: float = float(old.get(c, 0.0))
			if left_at.has(c):
				d = maxf(d, float(left_at[c]) - f * sqrt(maxf(0.0, 1.0 - 1.0 / r)))
			per_cell[c] = maxf(d, floor_t)   # a refill never starts before the pass before it (pieces are handed over in step order)
			landed_at[c] = float(per_cell[c]) + f
		per_cell["floor"] = floor_t
		spawn_d[sp] = per_cell


## After the 3.0 s squeeze (IR-171) has scaled each step by its own factor: the passes and refills of one stage start in index order again (a pass whose
## start came out earlier than the pass before it is moved up to it). The view and the plan tracker hand pieces from pass to pass in start order.
static func keep_order(steps: Array[Dictionary]) -> void:
	var last: Dictionary = {}   # anchor step -> latest start of its passes so far
	for i in range(steps.size()):
		var s: Dictionary = steps[i]
		var t: String = String(s.type)
		if (t != "fall" and t != "spawn") or not s.has("with") or bool(s.get("snap", false)):
			continue
		var a: int = int(s.with)
		var starts: Array[float] = AnimationSteps.start_times(steps)
		var prev: float = float(last.get(a, -1.0))
		if starts[i] < prev:   # even by one float step: the tracker sorts by exact start, then index
			s["offset"] = float(s.get("offset", 0.0)) + (prev - starts[i]) + 0.000000001
			starts = AnimationSteps.start_times(steps)
		last[a] = maxf(prev, starts[i])


## IR-233 / IR-188 (NEW 27 Dec 2026, OQ-313): the slot a Crane leaves at take-off is empty for the whole flight (0.4 to 0.8 s) when the logic's gravity falls come only
## after the landing. The columns joined to the Crane's slot (by sideways slides) that nothing else touches before that fall start to move at the take-off, in their own steps;
## the later falls keep the other columns. Same events, same final cells: it only moves WHEN the pieces of those columns fall. (Orb + Crane, with several take-offs, keeps OQ-312 default A.)
## Call BEFORE `apply`; `finish_slots` after it.
static func crane_slots(steps: Array[Dictionary]) -> void:
	var count: int = steps.size()
	var takeoffs: Array[int] = []
	for i in range(count):
		if String(steps[i].type) == "fire" and String(steps[i].get("name", "")) == "crane_takeoff" and not bool(steps[i].get("finale", false)):
			takeoffs.append(i)
	if takeoffs.size() != 1:
		return
	var o: int = takeoffs[0]
	var slot: Vector2i = steps[o].get("from", Vector2i(-1, -1))
	if slot.x < 0:
		return
	# the stage: the fall passes (and what sits between them) after the landing, up to the next clear
	var passes: Array[int] = []
	var spawns: Array[int] = []
	var squashes: Array[int] = []
	var touched: Array[int] = []
	var slot_top: int = 9999   # the highest row (smallest y) any step between take-off and fall touches in the slot column
	var j: int = o + 1
	while j < count:
		var s: Dictionary = steps[j]
		var t: String = String(s.type)
		if t == "fall":
			if s.has("at") or (s.moves as Array).is_empty():
				return
			passes.append(j)
		elif t == "spawn":
			if passes.is_empty():
				return
			spawns.append(j)
		elif t == "squash":
			if not passes.is_empty():
				squashes.append(j)
		elif t == "clear" and (s.cells as Array) == [slot]:
			pass   # the logic's clear of the Crane's own cell
		elif t == "clear" or t == "convert" or t == "shuffle" or t == "wave" or t == "special" or t == "sync":
			if passes.is_empty():
				return   # something else is cleared or made before the fall: leave it
			break
		else:
			for x in _columns_of(s):
				if not touched.has(x):
					touched.append(x)
			slot_top = mini(slot_top, _top_row_in(s, slot.x))
		j += 1
	if passes.is_empty():
		return
	# columns joined by slides
	var comp: Array[int] = [slot.x]
	var grew: bool = true
	while grew:
		grew = false
		for p in passes:
			for m in steps[p].moves:
				var a: int = (m["from"] as Vector2i).x
				var b: int = (m["to"] as Vector2i).x
				if a != b and (comp.has(a) != comp.has(b)):
					comp.append(a if not comp.has(a) else b)
					grew = true
	var straight_only: bool = false   # a joined column is touched by the landing: only the slot column falls early, and only the straight moves that are ready (see _straight_plan)
	for x in comp:
		if touched.has(x):
			if touched.has(slot.x) and slot_top <= slot.y:   # a landing below the slot (a larger row) does not stop the pieces above it
				return
			straight_only = true
	if straight_only:
		comp = [slot.x]
	var plan: Dictionary = _straight_plan(steps, passes, spawns, slot) if straight_only else {}
	var fills_slot: bool = false
	for p in passes:
		for m in steps[p].moves:
			if (m["to"] as Vector2i) == slot:
				fills_slot = true
	if not fills_slot:
		return
	var made: Array[Dictionary] = []
	var first_new: int = steps.size()
	var early_landed: Array[Vector2i] = []
	for p in passes:
		var fall: Dictionary = steps[p]
		var early_moves: Array = []
		var late_moves: Array = []
		for n in range((fall.moves as Array).size()):
			var m: Dictionary = fall.moves[n]
			if (comp.has((m["from"] as Vector2i).x) if not straight_only else (plan.moves.get(p, []) as Array).has(n)):
				early_moves.append(m.duplicate())
			else:
				late_moves.append(m)
		if early_moves.is_empty():
			continue
		var fe: Dictionary = fall.duplicate(true)
		fe["moves"] = early_moves
		_make_early(fe, o if made.is_empty() else first_new)
		fe["move_delays"] = {}
		fe["column_delays"] = {}
		fe["staggered"] = false
		var ft: float = float(fall.get("fall_time", 0.25))
		fe["duration"] = ft
		fe["base_duration"] = ft
		made.append(fe)
		for m in early_moves:
			if not early_landed.has(m["to"] as Vector2i):
				early_landed.append(m["to"])
		for m in early_moves:
			early_landed.erase(m["from"] as Vector2i)
		fall["moves"] = late_moves
		fall["move_delays"] = {}
		fall["column_delays"] = {}
		if late_moves.is_empty():
			fall["duration"] = 0.0
			fall["base_duration"] = 0.0
			fall["blocks"] = false
			fall["lead"] = 0.0
	for sp in spawns:
		var s2: Dictionary = steps[sp]
		var keep: Array = []
		var take: Array = []
		for p2 in s2.pieces:
			if (comp.has((p2.cell as Vector2i).x) if not straight_only else (plan.spawns.get(sp, []) as Array).has(p2.cell)):
				take.append(p2.duplicate(true))
			else:
				keep.append(p2)
		if take.is_empty():
			continue
		var se: Dictionary = s2.duplicate(true)
		se["pieces"] = take
		_make_early(se, first_new)
		var cd: Dictionary = {}
		for p3 in take:
			cd[p3.cell] = 0.0
			early_landed.append(p3.cell)
		se["cell_delays"] = cd
		se["column_delays"] = {}
		se["staggered"] = false
		made.append(se)
		var old_cd: Dictionary = s2.get("cell_delays", {})
		for p3 in take:
			old_cd.erase(p3.cell)
		s2["pieces"] = keep
		s2["cell_delays"] = old_cd
		s2["column_delays"] = {}
	for q in squashes:
		var s3: Dictionary = steps[q]
		var q_keep: Array = []
		var q_take: Array = []
		for c in s3.cells:
			if (comp.has((c as Vector2i).x) if not straight_only else (plan.squash as Array).has(c)):
				q_take.append(c)
			else:
				q_keep.append(c)
		if q_take.is_empty():
			continue
		var qe: Dictionary = s3.duplicate(true)
		qe["cells"] = q_take
		_make_early(qe, first_new)
		qe["squash_early"] = true
		s3["cells"] = q_keep
		made.append(qe)
	if made.is_empty():
		return
	if not (made[0].type == "fall"):
		return
	for e in made:
		steps.append(e)


## After `apply`: an early squash starts when the early stage has landed.
static func finish_slots(steps: Array[Dictionary]) -> void:
	for s in steps:
		if bool(s.get("squash_early", false)):
			var anchor: int = int(s.with)
			s["offset"] = float(steps[anchor].get("duration", 0.0))


## Columns a step touches (its cell, from, to, cells and rect).
static func _columns_of(s: Dictionary) -> Array[int]:
	var out: Array[int] = []
	if String(s.type) == "wait" or String(s.type) == "pop_span":
		return out
	for key in ["cell", "from", "to"]:
		if s.has(key) and s[key] is Vector2i and (s[key] as Vector2i).x >= 0 and not out.has((s[key] as Vector2i).x):
			out.append((s[key] as Vector2i).x)
	if s.has("cells"):
		for c in s.cells:
			if c is Vector2i and not out.has((c as Vector2i).x):
				out.append((c as Vector2i).x)
	if s.has("rect") and s.rect is Rect2i:
		var r: Rect2i = s.rect
		for x in range(r.position.x, r.end.x):
			if not out.has(x):
				out.append(x)
	return out


static func _make_early(s: Dictionary, anchor: int) -> void:
	for key in ["with", "offset", "at", "depends_on", "cause_done", "hold", "hold_rule", "lead"]:
		s.erase(key)
	s["with"] = anchor
	s["offset"] = 0.0
	s["blocks"] = false
	s["lead"] = 0.0
	s["slot_early"] = true


## True when a step changes anything in column `x` (a clear, an effect cell, a hit, a landing, a flight).
static func _touches_column(s: Dictionary, x: int) -> bool:
	for key in ["cell", "from", "to"]:
		if s.has(key) and s[key] is Vector2i and (s[key] as Vector2i).x == x and (s[key] as Vector2i).x >= 0:
			return String(s.type) != "wait" and String(s.type) != "pop_span"
	if s.has("cells"):
		for c in s.cells:
			if c is Vector2i and (c as Vector2i).x == x:
				return true
	if s.has("rect") and s.rect is Rect2i:
		var r: Rect2i = s.rect
		return x >= r.position.x and x < r.end.x
	return false


## The fallback of `crane_slots` when the Crane's landing touches a joined column: only the slot's own column falls early, and only the moves that can already happen at take-off:
## a straight move whose piece is there (it started there, or an earlier early move put it there) into a cell that is empty (the slot, or a cell an early move left). A slide, a
## move into a cell a later step fills, or a move out of a cell a later step fills keeps its place after the landing. Returns {"moves": pass -> [move index], "spawns": spawn -> [cell],
## "squash": [cells whose last arrival is early]}.
static func _straight_plan(steps: Array[Dictionary], passes: Array[int], spawns: Array[int], slot: Vector2i) -> Dictionary:
	var order: Array[int] = []
	order.append_array(passes)
	order.append_array(spawns)
	order.sort()
	var state: Dictionary = {}   # cell -> "empty" | "here" (a piece stands there early) | "late" (a later step fills it); a cell not listed holds its own piece ("here")
	state[slot] = "empty"
	var out_moves: Dictionary = {}
	var out_spawns: Dictionary = {}
	var final_early: Dictionary = {}
	for j in order:
		var s: Dictionary = steps[j]
		if String(s.type) == "fall":
			var ms: Array = s.moves
			var picked: Array = []
			var changed: bool = true
			while changed:
				changed = false
				for n in range(ms.size()):
					if picked.has(n):
						continue
					var fr: Vector2i = ms[n]["from"]
					var to: Vector2i = ms[n]["to"]
					if fr.x == slot.x and to.x == slot.x and String(state.get(fr, "here")) == "here" and String(state.get(to, "here")) == "empty" and _path_clear(state, fr, to):
						picked.append(n)
						state[to] = "here"
						state[fr] = "empty"
						final_early[to] = true
						changed = true
			for n in range(ms.size()):
				if not picked.has(n):
					var to2: Vector2i = ms[n]["to"]
					if to2.x == slot.x:
						state[to2] = "late"
						final_early[to2] = false
			out_moves[j] = picked
		else:
			var cells: Array = []
			for p in s.pieces:
				var c: Vector2i = p.cell
				if c.x != slot.x:
					continue
				if String(state.get(c, "here")) == "empty":
					cells.append(c)
					state[c] = "here"
					final_early[c] = true
				else:
					state[c] = "late"
					final_early[c] = false
			out_spawns[j] = cells
	var sq: Array = []
	for c in final_early:
		if bool(final_early[c]):
			sq.append(c)
	return {"moves": out_moves, "spawns": out_spawns, "squash": sq}


## The smallest row of a cell `s` touches in column `x` (9999 when none).
static func _top_row_in(s: Dictionary, x: int) -> int:
	var top: int = 9999
	if String(s.type) == "wait" or String(s.type) == "pop_span":
		return top
	for key in ["cell", "from", "to"]:
		if s.has(key) and s[key] is Vector2i and (s[key] as Vector2i).x == x:
			top = mini(top, (s[key] as Vector2i).y)
	if s.has("cells"):
		for c in s.cells:
			if c is Vector2i and (c as Vector2i).x == x:
				top = mini(top, (c as Vector2i).y)
	if s.has("rect") and s.rect is Rect2i:
		var r: Rect2i = s.rect
		if x >= r.position.x and x < r.end.x:
			top = mini(top, r.position.y)
	return top


## True when every cell between a straight move's ends (same column) is empty in `state`, so the early piece falls through nothing.
static func _path_clear(state: Dictionary, fr: Vector2i, to: Vector2i) -> bool:
	for y in range(mini(fr.y, to.y) + 1, maxi(fr.y, to.y)):
		if String(state.get(Vector2i(fr.x, y), "here")) != "empty":
			return false
	return true
