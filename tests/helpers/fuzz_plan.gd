# Plan-level fuzz helper for IR-231, IR-232, IR-233: plays the level bot's moves (fixed seeds, real LevelSession, throwaway save) and measures each move's built plan
# (total, snapped steps, strict standstill, empty time from the pop start with the IR-233 overlap test). A port of tools/timing/clip_probe.gd (read-only copy, so the tool can change).
# Check: run res://tests/presentation/test_acceptance_fuzz_ir232.gd.
extends RefCounted

const STILL_LIMIT: float = 0.4
const EMPTY_LIMIT: float = 0.29   # IR-287 (28 Dec 2026): was 0.25; must equal AnimationSteps.EMPTY_LIMIT (test_pace_ir285_288.gd checks)
const SAMPLE: float = 0.01
const OVERLAP_LIMIT: float = 0.25   # IR-233 (1): a cell is empty while no live picture overlaps it by more than this share of its area (PROVISIONAL, OQ-313 e)
const IDLE_TYPES: Array[String] = ["wait", "sync", "pop_span", "outcome"]
const STRICT: Array[String] = ["swap", "clear", "fall", "spawn", "fire", "special", "convert", "wave", "crane_react", "crane_knock", "crane_thud", "special_bounce", "shuffle", "collect", "spin", "pop_in", "invalid_swap", "light_up", "orb_blast"]   # CHANGED 30 Dec 2026 (IR-349): the Orb + Orb blast counts as movement; CHANGED 29 Dec 2026 (IR-274 (4), IR-288): a lantern float (the OB08 light_up step, about 0.47 s) counts as movement for the standstill
const SAVE_PATH: String = "user://zf_fuzz_plan_save.json"


## Overlap share (0 to 1) of a picture whose cell-unit centre is `xy` with the cell square centred on `cell`.
static func overlap(xy: Vector2, cell: Vector2i) -> float:
	return maxf(0.0, 1.0 - absf(xy.x - float(cell.x))) * maxf(0.0, 1.0 - absf(xy.y - float(cell.y)))


## Plays up to `max_moves` bot moves of `level` with `seed_value`; returns one Dictionary per move: {"level", "seed", "move", "win", "events", "steps", "m"} (m = measure()).
static func run(level: int, seed_value: int, max_moves: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	var save: SaveService = SaveService.new(SAVE_PATH, func() -> int: return 1000000)
	save.debug_set({"next_level": level, "coins": 1000, "lives": 5, "booster_tutorial_done": ["hoof_tap", "tail_slam", "peach_toss", "feather_fan"]})
	var session: LevelSession = LevelSession.new(LevelLoader.level_path(level), save)
	session.debug_jump_to_level(level)
	if not session.start({"pre_boosters": [], "seed": seed_value * 7919 + level}):
		return out
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value * 1000 + level
	var n: int = 0
	while session.state == LevelSession.PLAYING and n < max_moves:
		n += 1
		var move: Dictionary = LevelBot.choose_move(session.attempt, rng)
		if move.is_empty():
			break
		var before: Dictionary = BoardSnapshot.piece_grid(session.board())
		var events: Array[BoardEvent] = session.tap(move.cell) if move.action == "tap" else session.swap(move.from, move.to)
		if events.is_empty():
			break
		var steps: Array[Dictionary] = AnimationSteps.build(events, before, session.board(), 0)
		AnimationSteps.retime_finale(steps)
		var won: bool = session.state == LevelSession.WON
		out.append({"level": level, "seed": seed_value, "move": n, "win": won, "events": events, "steps": steps, "before": before, "after_board": session.board().copy(), "m": measure(steps, before, BoardSnapshot.piece_grid(session.board()))})
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	return out


## (min_start >= 0: only cells whose pop starts at or after it count, IR-242 4.) One move's plan numbers: total, still (every step), still2 (strict: only moving pieces and effects), snaps (+ snap_kinds), empty (longest empty time from a pop start, IR-233 overlap), empty_n, falls.
static func measure(steps: Array[Dictionary], before: Dictionary, after: Dictionary, min_start: float = -1.0) -> Dictionary:
	var starts: Array[float] = AnimationSteps.start_times(steps)
	var total: float = AnimationSteps.total_duration(steps)
	var ivs: Array = []
	var ivs2: Array = []
	var hitwait: float = 0.0
	var popins: int = 0
	var fall_start: Array = []
	var fall_end: Array = []
	var spawn_start: Array = []
	for i in range(steps.size()):
		var s: Dictionary = steps[i]
		var t: String = String(s.type)
		var d: float = float(s.get("duration", 0.0))
		if t == "special" and not s.has("grow") and not bool(s.get("finale", false)):
			popins += 1
		if t == "fall":
			fall_start.append(starts[i]); fall_end.append(starts[i] + d)
		if t == "spawn":
			spawn_start.append(starts[i])
		if IDLE_TYPES.has(t) or t == "debris" or d <= 0.0:
			continue
		ivs.append([starts[i], starts[i] + d])
		if STRICT.has(t) or String(s.get("hold_rule", "")) == "IR-332":   # IR-332: the Orb + Orb whirl is a named hold, so its time is never a standstill
			ivs2.append([starts[i], starts[i] + d])
		if (t == "hit" or t == "obstacle_cleared") and s.get("blocks", true) and not s.has("with") and not s.has("at"):
			hitwait += d
	var falls: int = 0
	var snaps: int = 0
	var snap_kinds: Dictionary = {}
	for sn in steps:
		if bool(sn.get("snap", false)):
			snaps += 1
			snap_kinds[String(sn.type)] = int(snap_kinds.get(String(sn.type), 0)) + 1
	var unanch: int = 0
	var hitblk: int = 0
	var lagmax: float = 0.0
	var last_clear_start: float = 0.0
	for i in range(steps.size()):
		var s2: Dictionary = steps[i]
		var t2: String = String(s2.type)
		if t2 == "clear":
			last_clear_start = starts[i]
		if t2 == "fall":
			falls += 1
			if not s2.has("with"):
				unanch += 1
				if falls == 1:
					lagmax = starts[i] - last_clear_start
				for j in range(i):
					if (String(steps[j].type) == "hit" or String(steps[j].type) == "obstacle_cleared") and steps[j].get("blocks", true) and starts[j] + float(steps[j].duration) <= starts[i] + 0.003 and starts[i] - (starts[j] + float(steps[j].duration)) <= 0.12:
						hitblk += 1
						break
	ivs.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var still: float = 0.0
	var still_at: float = 0.0
	var reach: float = -1.0
	for iv in ivs:
		if reach >= 0.0 and iv[0] - reach > still:
			still = iv[0] - reach
			still_at = reach
		reach = maxf(reach, iv[1])
	ivs2.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var still2: float = 0.0
	var still2_at: float = 0.0
	var reach2: float = -1.0
	for iv in ivs2:
		if reach2 >= 0.0 and iv[0] - reach2 > still2:
			still2 = iv[0] - reach2
			still2_at = reach2
		reach2 = maxf(reach2, iv[1])
	# serial: a spawn that starts after the fall before it has ended (they should overlap)
	var serial: float = 0.0
	for k in range(spawn_start.size()):
		var prev: int = -1
		for j in range(fall_start.size()):
			if fall_start[j] <= spawn_start[k] + 0.0001:
				prev = j
		if prev >= 0 and spawn_start[k] > fall_end[prev] + 0.0001:
			serial = maxf(serial, spawn_start[k] - fall_end[prev])
	var cell: Dictionary = _cells(steps, starts, before, total, after, min_start)
	return {"snaps": snaps, "snap_kinds": snap_kinds, "falls": falls, "unanch": unanch, "hitblk": hitblk, "lagmax": lagmax, "holes": cell.holes, "detail": cell.detail, "still2": still2, "still2_at": still2_at, "hitwait": hitwait, "total": total, "still": still, "still_at": still_at, "serial": serial, "popins": popins, "empty": cell.empty, "empty_cell": cell.empty_cell, "empty_n": cell.empty_n, "overlap": cell.overlap, "by_cell": cell.by_cell}


static func _cells(steps: Array[Dictionary], starts: Array[float], before: Dictionary, total: float, after: Dictionary, min_start: float = -1.0) -> Dictionary:
	var tracks: Array[Dictionary] = []
	var at_cell: Dictionary = {}
	for cell in before:
		tracks.append({"x": (cell as Vector2i).x, "segs": [], "y": float((cell as Vector2i).y), "dies": -1.0, "born": 0.0})
		at_cell[cell] = tracks.size() - 1
	var vacated: Array[Dictionary] = []   # {cell, start (pop start), gone (pop end)}
	for i in AnimationSteps.play_order(steps):
		var s: Dictionary = steps[i]
		var t0: float = starts[i]
		match String(s.type):
			"clear":
				if bool(s.get("skip_pop", false)):
					for c in (s.cells as Array):
						if at_cell.has(c):
							tracks[at_cell[c]]["dies"] = t0
							at_cell.erase(c)
							vacated.append({"cell": c, "gone": t0, "start": t0})
					continue
				var delays: Array = s.get("delays", [])
				var pop: float = float(s.get("pop", s.duration))
				var lifted: Array = s.get("lifted", [])
				for k in range(s.cells.size()):
					var c: Vector2i = s.cells[k]
					if lifted.has(c) or not at_cell.has(c):
						continue
					var dl: float = float(delays[k]) if k < delays.size() else 0.0
					# IR-224: the cell counts as empty from the START of its pop (the dying picture is on the fade layer): the tracker dies at the pop start
					tracks[at_cell[c]]["dies"] = t0 + dl
					at_cell.erase(c)
					vacated.append({"cell": c, "gone": t0 + dl + (float(s.duration) if s.has("glide_to") else pop), "start": t0 + dl})
			"fire":
				var cell2: Vector2i = s.get("cell", Vector2i(-1, -1))
				if String(s.get("name", "")) == "crane_takeoff" and at_cell.has(s.get("from", cell2)):
					var f: Vector2i = s.get("from", cell2)
					tracks[at_cell[f]]["dies"] = t0
					at_cell.erase(f)
					vacated.append({"cell": f, "gone": t0, "start": t0})
			"special":
				var cell3: Vector2i = s.cell
				if cell3 == Vector2i(-1, -1):
					continue
				if at_cell.has(cell3):
					tracks[at_cell[cell3]]["dies"] = t0
				tracks.append({"x": cell3.x, "segs": [], "y": float(cell3.y), "dies": -1.0, "born": t0})
				at_cell[cell3] = tracks.size() - 1
			"fall":
				# IR-336 (30 Dec 2026): each piece has its own start (move_delays / column_delays) and time (move_times) and may follow a path of legs; read them per piece.
				var origin_of: Dictionary = AnimationSteps._fall_origins(s.moves)
				var legs_of: Dictionary = {}
				for mv in s.moves:
					if (mv as Dictionary).has("legs"):
						legs_of[mv["to"]] = mv["legs"]
				var moved: Array = []
				for to in origin_of:
					var from: Vector2i = origin_of[to]
					if not at_cell.has(from):
						continue
					var delay: float = float((s.get("move_delays", {}) as Dictionary).get(to, (s.get("column_delays", {}) as Dictionary).get(to.x, 0.0)))
					moved.append([at_cell[from], from, to, t0 + delay, t0 + delay + AnimationSteps.move_time(s, to), legs_of.get(to, [])])
				for m in moved:
					at_cell.erase(m[1])
				for m in moved:
					(tracks[m[0]]["segs"] as Array).append({"t0": m[3], "t1": m[4], "y0": float((m[1] as Vector2i).y), "y1": float((m[2] as Vector2i).y), "x0": float((m[1] as Vector2i).x), "x1": float((m[2] as Vector2i).x), "legs": m[5]})
					at_cell[m[2]] = m[0]
			"spawn":
				var rise: Dictionary = s.get("rise", {})
				var cd: Dictionary = s.get("cell_delays", {})
				var ft2: float = float(s.get("fall_time", s.duration))
				for p in s.pieces:
					var c2: Vector2i = p.cell
					if bool(p.get("held", false)):
						continue
					var delay2: float = float(cd.get(c2, (s.get("column_delays", {}) as Dictionary).get(c2.x, 0.0)))
					var r: int = int(rise.get(c2.x, 1))
					var from2: Vector2i = p.get("start", Vector2i(c2.x, c2.y - r))
					var ft3: float = float(p.get("time", ft2))
					tracks.append({"x": from2.x, "segs": [{"t0": t0 + delay2, "t1": t0 + delay2 + ft3, "y0": float(from2.y), "y1": float(c2.y), "x0": float(from2.x), "x1": float(c2.x), "legs": p.get("legs", [])}], "y": float(from2.y), "dies": -1.0, "born": t0 + delay2})
					at_cell[c2] = tracks.size() - 1
	var worst: float = 0.0
	var worst_cell: Vector2i = Vector2i(-1, -1)
	var n_over: int = 0
	var by_cell: Dictionary = {}   # IR-338/IR-339 (NEW 30 Dec 2026): cleared cell -> its longest empty time
	var overlaps: int = 0
	var holes: int = 0
	var detail: PackedStringArray = []
	# OQ-376 default (28 Dec 2026): a lit lantern's picture occupies its cell until its float ends; the empty clock of that cell starts then.
	var float_end: Dictionary = {}
	var ft_scan: float = 0.0
	while ft_scan <= total + 1.5:
		for fl in PictureTimeline.lantern_floats_at(steps, ft_scan):
			float_end[fl.cell] = ft_scan
		ft_scan += SAMPLE
	for v in vacated:
		var c3: Vector2i = v.cell
		if float(v.start) < min_start - 0.0001:
			continue   # IR-242: cells cleared by finale Rockets 1 to N-1 are exempt (min_start = the last Rocket's fire start)
		if not after.has(c3):
			holes += 1
			continue   # the model holds no piece there at the end (a hole by design): not an animation gap
		var clock0: float = maxf(float(v.start), float(float_end.get(c3, -1.0)))
		# CHANGED 29 Dec 2026 (OWNER DECISION, IR-273 (1a), IR-296): only the cell DIRECTLY above a held lantern (its piece must enter the lantern's cell) is not empty while it waits for the float;
		# other cells higher in the column are no longer exempt.
		for fc in float_end:
			if (fc as Vector2i).x == c3.x and (fc as Vector2i).y - 1 == c3.y:
				clock0 = maxf(clock0, float(float_end[fc]))
		# IR-338 (4), NEW 30 Dec 2026: the Orb + Orb whirl (IR-332) is not counted; a cell cleared during the whirl starts its empty clock when the whirl ends.
		for wi in range(steps.size()):
			if String(steps[wi].get("hold_rule", "")) == "IR-332" and float(v.start) < starts[wi] + float(steps[wi].get("duration", 0.0)):
				clock0 = maxf(clock0, starts[wi] + float(steps[wi].get("duration", 0.0)))
		var t: float = clock0
		var arrived: float = -1.0
		while t <= total + 0.5:
			var occ: bool = false
			for tr in tracks:
				if float(tr.born) > t or (float(tr.dies) >= 0.0 and float(tr.dies) <= t):
					continue
				if overlap(_xy_at(tr, t), c3) > OVERLAP_LIMIT:
					occ = true
					break
			if occ:
				arrived = t
				break
			t += SAMPLE
		var empty_for: float = (arrived - clock0) if arrived >= 0.0 else (total - clock0)
		if empty_for > EMPTY_LIMIT * 0.8:
			# 30 Dec 2026: the track model above knows only falling and spawned pieces. A long wait is re-measured on the real picture timeline (IR-233 (1): any live picture on a
			# non-fade layer covering more than OVERLAP_LIMIT of the cell, e.g. a waiting special) so a cell that a held picture still covers is not counted as empty.
			var tp: float = clock0
			var found: float = -1.0
			while tp <= total + 0.5:
				for pic in PictureTimeline.all_pictures_at(steps, tp, before):
					if bool(pic.get("hidden", false)) or bool(pic.get("on_fade_layer", false)):
						continue
					if overlap_scaled(pic.cell, float(pic.scale), c3) > OVERLAP_LIMIT:
						found = tp
						break
				if found >= 0.0:
					break
				tp += SAMPLE
			var by_pictures: float = (found - clock0) if found >= 0.0 else (total - clock0)
			if by_pictures < empty_for:
				empty_for = by_pictures
				arrived = found
		by_cell[c3] = maxf(float(by_cell.get(c3, 0.0)), empty_for)
		if empty_for > worst:
			worst = empty_for
			worst_cell = c3
		if empty_for > EMPTY_LIMIT:
			detail.append("%s popstart %.2f filled %s (%.2f s)" % [str(c3), float(v.start), ("%.2f" % arrived) if arrived >= 0.0 else "NEVER", empty_for])
			n_over += 1
		# dying picture shares the cell with a moving piece
		var tt: float = float(v.start)
		var share: float = 0.0
		while tt < float(v.gone):
			for tr in tracks:
				if float(tr.born) > tt or (float(tr.dies) >= 0.0 and float(tr.dies) <= tt) or (tr.segs as Array).is_empty():
					continue
				if absf(_xy_at(tr, tt).y - float(c3.y)) <= 0.75 and absf(_xy_at(tr, tt).x - float(c3.x)) <= 0.75 and _moving(tr, tt):
					share += SAMPLE
					break
			tt += SAMPLE
		if share > 0.03:
			overlaps += 1
	return {"holes": holes, "detail": detail, "empty": worst, "empty_cell": worst_cell, "empty_n": n_over, "overlap": overlaps, "by_cell": by_cell}


static func _y_at(track: Dictionary, t: float) -> float:
	return _xy_at(track, t).y


static func _moving(track: Dictionary, t: float) -> bool:
	for seg in (track.segs as Array):
		if t >= float(seg.t0) and t < float(seg.t1):
			return true
	return false


static func _xy_at(track: Dictionary, t: float) -> Vector2:
	var p: Vector2 = Vector2(float(track.x), float(track.y))
	for seg in (track.segs as Array):
		if t < float(seg.t0):
			return p
		var u: float = clampf((t - float(seg.t0)) / maxf(float(seg.t1) - float(seg.t0), 0.0001), 0.0, 1.0)
		var e: float = u * u
		var legs: Array = seg.get("legs", [])
		if legs.size() > 2:
			p = _along(legs, e)   # IR-336: one move along the whole path (a polyline of cell centres), speeding up
		else:
			p = Vector2(float(seg.x0) + (float(seg.x1) - float(seg.x0)) * e, float(seg.y0) + (float(seg.y1) - float(seg.y0)) * e)
		if t < float(seg.t1):
			return p
	return p


## The point at `share` (0 to 1) of the polyline's length.
static func _along(legs: Array, share: float) -> Vector2:
	var total: float = 0.0
	for k in range(1, legs.size()):
		total += (Vector2(legs[k]) - Vector2(legs[k - 1])).length()
	var want: float = clampf(share, 0.0, 1.0) * total
	for k in range(1, legs.size()):
		var a: Vector2 = Vector2(legs[k - 1])
		var b: Vector2 = Vector2(legs[k])
		var seg: float = (b - a).length()
		if want <= seg + 0.000001 or k == legs.size() - 1:
			return a.lerp(b, clampf(want / maxf(seg, 0.000001), 0.0, 1.0))
		want -= seg
	return Vector2(legs[legs.size() - 1])


## IR-233 (1) with a drawn scale: the share of the cell's square covered by a picture of size `scale` (1.0 = one cell) centred on `xy` (cell units).
static func overlap_scaled(xy: Vector2, scale: float, cell: Vector2i) -> float:
	var w: float = maxf(0.0, minf(xy.x + scale * 0.5, float(cell.x) + 0.5) - maxf(xy.x - scale * 0.5, float(cell.x) - 0.5))
	var h: float = maxf(0.0, minf(xy.y + scale * 0.5, float(cell.y) + 0.5) - maxf(xy.y - scale * 0.5, float(cell.y) - 0.5))
	return w * h
