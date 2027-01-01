# IR-385: chained falls of one piece are ONE continuous fall. A fall segment that starts where (and when) the same piece's earlier segment ended does not restart from rest:
# it starts with the speed the piece had on arrival and keeps speeding up, so it takes less time (gravity), y never goes up and the speed never drops at the join.
# A piece that would land up to STRETCH_MAX before its next segment starts falls a little slower instead, so it arrives the moment the cell below is free (no rest of 2 to 8 frames).
# A longer wait is a real landing that waits for a rule (it stays still). Presentation timing only: events, final cells and step durations are untouched.
# The plan gets per-move `move_carry` {to: {v0, a, v0v, av, d}} (cells per second; v0/a for PictureTimeline's curve, v0v/av for the board view's curve) and a changed `move_times[to]`
# (spawn pieces: `time`). Check: res://tests/presentation/test_fall_join_ir385.gd and tools/timing/join_probe.gd, tools/timing/join_scene_probe.gd.
class_name FallJoin
extends RefCounted

const GAP_MAX: float = 1.0 / 60.0 + 0.0005    # a segment that starts this soon after the earlier one landed is a join
const STRETCH_MAX: float = 0.15               # a wait up to this long before the next segment is filled by falling slower (9 frames); a longer wait is a real landing
const VIEW_EXPONENT: float = 1.75             # JuiceCurves.FALL_EXPONENT: the board view's fall curve (share ** 1.75)
const MIN_GAP: float = 0.73                      # IR-295: pictures of one column never come closer than this (overlap at most 0.25 of a cell, with a margin)

static var stats: Dictionary = {}   # probe: gap in frames -> count of joins not made
static var enabled: bool = OS.get_environment("ZF_FALLJOIN_OFF") == ""     # a probe switches it off (or set ZF_FALLJOIN_OFF=1) to print the "before" numbers
static var debug: bool = false


## Adds the carried starts and the stretched first parts to the final plan. Call after every timing step.
static func apply(steps: Array[Dictionary]) -> void:
	if not enabled:
		return
	for st in steps:
		st.erase("move_carry")   # a second reading (after the finale moved the falls) starts clean
		st.erase("move_leads")
	var starts: Array[float] = AnimationSteps.start_times(steps)
	var segs: Array[Dictionary] = []
	var open: Dictionary = {}   # cell -> index of the segment of the piece standing there now
	for i in range(steps.size()):
		var s: Dictionary = steps[i]
		var ty: String = String(s.type)
		if ty == "spawn":
			var rise: Dictionary = s.get("rise", {})
			var sd: Dictionary = s.get("cell_delays", {})
			var sc: Dictionary = s.get("column_delays", {})
			for pi in range(s.pieces.size()):
				var p: Dictionary = s.pieces[pi]
				if bool(p.get("held", false)):
					continue
				var c: Vector2i = p.cell
				var from: Vector2i = p.get("start", Vector2i(c.x, c.y - maxi(int(rise.get(c.x, 1)), 1)))
				var legs: Array = p.get("legs", [from, c])
				segs.append({"step": i, "spawn": pi, "to": c, "legs": legs, "begin": starts[i] + float(sd.get(c, sc.get(c.x, 0.0))), "t": float(p.get("time", s.get("fall_time", 0.25))), "prev": -1, "next": -1})
				open[c] = segs.size() - 1
		elif ty == "fall" and not (s.moves as Array).is_empty():
			var origin: Dictionary = {}   # final cell -> where the piece started in this step
			var paths: Dictionary = {}
			for m in s.moves:
				var f: Vector2i = m["from"]
				var to: Vector2i = m["to"]
				var start: Vector2i = origin.get(f, f)
				origin.erase(f)
				origin[to] = start
				if m.has("legs"):
					paths[to] = m["legs"]
			var md: Dictionary = s.get("move_delays", {})
			var cd: Dictionary = s.get("column_delays", {})
			var made: Array = []
			for to in origin:
				var f2: Vector2i = origin[to]
				if f2 == to:
					continue
				var prev: int = int(open.get(f2, -1))
				var seg: Dictionary = {"step": i, "spawn": -1, "to": to, "legs": paths.get(to, [f2, to]), "begin": starts[i] + float(md.get(to, cd.get(to.x, 0.0))), "t": AnimationSteps.move_time(s, to), "prev": prev, "next": -1}
				segs.append(seg)
				if prev >= 0:
					segs[prev]["next"] = segs.size() - 1
				made.append([f2, to, segs.size() - 1])
			for r in made:
				open.erase(r[0])
			for r in made:
				open[r[1]] = r[2]
	_timing(steps, segs, starts)


## Works through the segments in plan order: every segment gets its final time, and a join gets the carried speed. A join (or a stretch) that would make the piece run into the piece
## below it (IR-295: no two pictures overlap by more than a quarter of a cell) is dropped and solved again: that piece falls from rest as before.
static func _timing(steps: Array[Dictionary], segs: Array[Dictionary], starts: Array[float]) -> void:
	var blocked: Dictionary = {}   # segment index -> true: no join and no stretch for this one
	for _round in range(6):
		_solve(segs, blocked)
		var more: bool = false
		for k in _crashes(segs):
			if not blocked.has(k):
				blocked[k] = true
				more = true
		if not more:
			break
	var carries: Dictionary = {}   # step -> {to: carry}
	var times: Dictionary = {}     # step -> {to: time}
	var leads: Dictionary = {}     # step -> {to: true}: the fall goes on into a join
	for k in range(segs.size()):
		var g: Dictionary = segs[k]
		if not bool(g.get("ok", false)):
			continue
		if bool(g.joined):
			var p: Dictionary = segs[int(g.prev)]   # the part before goes on into this one: its last frame is not shortened (the view lands a fall early only when nothing follows at once)
			if int(p.spawn) >= 0:
				(steps[int(p.step)].pieces[int(p.spawn)] as Dictionary)["leads"] = true
			else:
				if not leads.has(int(p.step)):
					leads[int(p.step)] = (steps[int(p.step)].get("move_leads", {}) as Dictionary).duplicate()
				leads[int(p.step)][p.to] = true
			if not carries.has(int(g.step)):
				carries[int(g.step)] = {}
			carries[int(g.step)][g.to] = g.carry
		if bool(g.joined) or float(g.extra) > 0.0:
			if int(g.spawn) >= 0:
				(steps[int(g.step)].pieces[int(g.spawn)] as Dictionary)["time"] = float(g.t2)
			else:
				if not times.has(int(g.step)):
					times[int(g.step)] = (steps[int(g.step)].get("move_times", {}) as Dictionary).duplicate()
				times[int(g.step)][g.to] = float(g.t2)
	for i in carries:
		steps[i]["move_carry"] = carries[i]
	for i in leads:
		steps[i]["move_leads"] = leads[i]
	for i in times:
		steps[i]["move_times"] = times[i]


## One reading of the segments: sets `ok`, `joined`, `extra`, `t2` (final time), `carry`, `v`, `a`, `vv`, `end` on each.
static func _solve(segs: Array[Dictionary], blocked: Dictionary) -> void:
	for k in range(segs.size()):
		var g: Dictionary = segs[k]
		g["joined"] = false
		g["extra"] = 0.0
		g["ok"] = false
		var legs: Array = g.legs
		if not _vertical(legs) or float(g.t) <= 0.0:
			continue
		var d: float = FallFlow.path_length(legs)
		var t: float = float(g.t)
		var begin: float = float(g.begin)
		var joined: bool = false
		var v0: float = 0.0
		var a: float = 0.0
		var v0v: float = 0.0
		var p: Variant = segs[int(g.prev)] if int(g.prev) >= 0 else null
		if p != null and bool(p.get("ok", false)) and not blocked.has(k):
			var gap: float = begin - float(p.end)
			if gap >= -0.0005 and gap <= GAP_MAX:
				joined = true
				v0 = float(p.v)
				a = float(p.a)
				v0v = float(p.vv)
				t = (-v0 + sqrt(v0 * v0 + 2.0 * a * d)) / a
			else:
				var fr: int = int(round(gap * 60.0))
				stats[fr] = int(stats.get(fr, 0)) + 1
		# the wait before the next segment: fall slower instead of resting a few frames
		var extra: float = 0.0
		if int(g.next) >= 0 and not blocked.has(k) and _vertical(segs[int(g.next)].legs):
			var wait: float = float(segs[int(g.next)].begin) - (begin + t)
			if wait > -0.0005 and wait <= STRETCH_MAX:
				extra = maxf(wait, 0.0)
		if joined:
			var t2: float = t + extra
			var a2: float = 2.0 * (d - v0 * t2) / (t2 * t2)
			if extra > 0.0 and a2 < 0.3 * a:   # too little speed left to stretch: keep the natural time
				t2 = t
				a2 = a
				extra = 0.0
			a = a2
			t = t2
			var av: float = 2.0 * (d - v0v * t) / (t * t)
			g["v"] = v0 + a * t
			g["a"] = a
			g["vv"] = v0v + av * t
			g["carry"] = {"v0": v0, "a": a, "v0v": v0v, "av": av, "d": d}
		else:
			t += extra
			g["v"] = 2.0 * d / t
			g["a"] = 2.0 * d / (t * t)
			g["vv"] = VIEW_EXPONENT * d / t
		g["joined"] = joined
		g["extra"] = extra
		g["t2"] = t
		g["ok"] = true
		g["end"] = begin + t


## Rows of the pieces a join or a stretch made too fast or too slow: segments that change the natural fall and come within MIN_GAP cells of another piece of their column.
static func _crashes(segs: Array[Dictionary]) -> Array[int]:
	var out: Array[int] = []
	for k in range(segs.size()):
		var f: Dictionary = segs[k]
		if not bool(f.get("ok", false)) or not (bool(f.joined) or float(f.extra) > 0.0):
			continue
		var column: int = int((f.legs[0] as Vector2i).x)
		var hit: bool = false
		var mine: Dictionary = _chain_of(segs, k)   # the other parts of the same piece are not another piece
		for j in range(segs.size()):
			if hit or mine.has(j):
				continue
			var o: Dictionary = segs[j]
			if not bool(o.get("ok", false)) or int((o.legs[0] as Vector2i).x) != column:
				continue
			if float(o.end) < float(f.begin) or float(o.begin) > float(f.end):
				continue
			var t: float = maxf(float(f.begin), float(o.begin) - 0.0)
			while t <= float(f.end) + 0.0001:
				var yf: float = _y_at(f, t)
				var yo: float = _y_at(o, t)
				var yfv: float = _y_at(f, t, true)   # the board view draws its own curve (share ** 1.75, carried speed v0v/av): the gap is read on both
				var yov: float = _y_at(o, t, true)
				var gap: float = minf(yo - yf, yov - yfv)
				if is_nan(gap) or t < float(o.begin) or t > float(o.end):   # only a piece that is moving then: one that stands is cleared or met by the next stage
					t += 1.0 / 120.0
					continue
				if gap < MIN_GAP and (float((o.legs[0] as Vector2i).y) > float((f.legs[0] as Vector2i).y)):
					hit = true
					if debug:
						print("CRASH f=%d legs=%s begin=%.3f t2=%.3f joined=%s extra=%.3f | o=%d legs=%s begin=%.3f t2=%.3f joined=%s at T=%.3f gap=%.2f" % [k, f.legs, f.begin, f.t2, f.joined, f.extra, j, o.legs, o.begin, o.t2, o.joined, t, gap])
					break
				t += 1.0 / 120.0
		if hit:
			out.append(k)
	return out


## Row (cells, may be fractional) of the piece of segment `g` at absolute time `t`: it stands at its first cell until it begins and at its last cell after it ends.
static func _y_at(g: Dictionary, t: float, view: bool = false) -> float:
	var y0: float = float((g.legs[0] as Vector2i).y)
	var d: float = FallFlow.path_length(g.legs)
	if (t < float(g.begin) and int(g.prev) >= 0) or (t > float(g.begin) + float(g.t2) and int(g.next) >= 0):
		return NAN   # the earlier or later part of the same piece draws it then
	var tau: float = clampf(t - float(g.begin), 0.0, float(g.t2))
	if view:   # the board view: carried speed v0v / av for a join, else share ** VIEW_EXPONENT
		if bool(g.joined):
			var c: Dictionary = g.carry
			return y0 + minf(float(c.v0v) * tau + 0.5 * float(c.av) * tau * tau, d)
		return y0 + d * pow(tau / maxf(float(g.t2), 0.0001), VIEW_EXPONENT)
	var v0: float = 0.0
	var a: float = float(g.a)
	if bool(g.joined):
		v0 = float((g.carry as Dictionary).v0)
	return y0 + minf(v0 * tau + 0.5 * a * tau * tau, d)


static func _vertical(legs: Array) -> bool:
	for c in legs:
		if (c as Vector2i).x != (legs[0] as Vector2i).x:
			return false
	return (legs[legs.size() - 1] as Vector2i).y > (legs[0] as Vector2i).y


## Distance (cells) a carried segment has covered `tau` seconds after its start.
static func distance(carry: Dictionary, tau: float, plan: bool = true) -> float:
	if plan:
		return float(carry.v0) * tau + 0.5 * float(carry.a) * tau * tau
	return float(carry.v0v) * tau + 0.5 * float(carry.av) * tau * tau


## Writes each fall and spawn step's planned start (`plan_at`, seconds) so the board view can tell how late a frame started it. Call last (after the steps' final times).
static func stamp(steps: Array[Dictionary]) -> void:
	if not enabled:
		return
	var starts: Array[float] = AnimationSteps.start_times(steps)
	for i in range(steps.size()):
		var ty: String = String(steps[i].type)
		if ty == "fall" or ty == "spawn":
			steps[i]["plan_at"] = starts[i]


## Indexes of every segment of the same piece as segment `k` (its earlier and later parts, `k` included).
static func _chain_of(segs: Array[Dictionary], k: int) -> Dictionary:
	var out: Dictionary = {k: true}
	var i: int = int(segs[k].prev)
	while i >= 0 and not out.has(i):
		out[i] = true
		i = int(segs[i].prev)
	i = int(segs[k].next)
	while i >= 0 and not out.has(i):
		out[i] = true
		i = int(segs[i].next)
	return out
