# Clip probe (animation playtest B, Phase A): plays the level bot on a level with a fixed seed through the real LevelSession (throwaway save),
# builds every move's plan with AnimationSteps and measures the acceptance numbers: plan total, longest board standstill between steps,
# longest empty-cell time COUNTED FROM THE START OF THE POP (IR-222 to 230), fall and spawn overlap, dying/live picture overlap, special pop-ins.
# Usage: "$GODOT_BIN" --headless --path . -s res://tools/timing/clip_probe.gd -- <level> <seed_first>-<seed_last> <max_moves> <mode> [focus_move]
#   mode "fuzz": one line per move that breaks a limit.  mode "focus": full timeline of move <focus_move> (1-based) for each seed, plus a summary line for it.
# Check: ends with "CLIP PROBE DONE"; each line carries level, seed and move so it can be reproduced.
extends SceneTree

const STILL_LIMIT: float = 0.4
const EMPTY_LIMIT: float = 0.25
const SAMPLE: float = 0.01
const IDLE_TYPES: Array[String] = ["wait", "sync", "pop_span", "outcome"]
const STRICT: Array[String] = ["swap", "clear", "fall", "spawn", "fire", "special", "convert", "wave", "crane_react", "crane_knock", "crane_thud", "special_bounce", "orb_whirl", "shuffle", "collect", "spin", "pop_in", "invalid_swap"]

var _mode: String = "fuzz"
var _stats: Dictionary = {"moves": 0, "still": 0, "empty": 0, "serial": 0, "over3": 0, "still2": 0}


func _initialize() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var level: int = int(a[0])
	if level == 0:
		_scenario(String(a[3]), int(a[1]))
		quit(0)
		return
	var sp: PackedStringArray = String(a[1]).split("-")
	var max_moves: int = int(a[2])
	_mode = String(a[3])
	var focus: int = int(a[4]) if a.size() > 4 else 0
	var path_save: String = "user://zf_clip_probe_save.json"
	for seed_value in range(int(sp[0]), int(sp[sp.size() - 1]) + 1):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path_save))
		var save: SaveService = SaveService.new(path_save, func() -> int: return int(Time.get_unix_time_from_system()))
		save.debug_set({"next_level": level, "coins": 1000, "lives": 5, "booster_tutorial_done": ["hoof_tap", "tail_slam", "peach_toss", "feather_fan"]})
		var session: LevelSession = LevelSession.new(LevelLoader.level_path(level), save)
		session.debug_jump_to_level(level)
		if not session.start({"pre_boosters": [], "seed": seed_value * 7919 + level}):
			print("level %d did not start" % level)
			continue
		var rng: RandomNumberGenerator = RandomNumberGenerator.new()
		rng.seed = seed_value * 1000 + level
		var n: int = 0
		while session.state == LevelSession.PLAYING and n < max_moves:
			n += 1
			var move: Dictionary = LevelBot.choose_move(session.attempt, rng)
			if move.is_empty():
				break
			var left_before: int = session.moves_left()
			var before: Dictionary = BoardSnapshot.piece_grid(session.board())
			var events: Array[BoardEvent] = session.tap(move.cell) if move.action == "tap" else session.swap(move.from, move.to)
			if events.is_empty():
				break
			var steps: Array[Dictionary] = AnimationSteps.build(events, before, session.board(), 0)
			AnimationSteps.retime_finale(steps)
			var m: Dictionary = measure(steps, before, BoardSnapshot.piece_grid(session.board()))
			_stats.moves += 1
			var bad: PackedStringArray = []
			if float(m.still2) > STILL_LIMIT:
				bad.append("STILL_STRICT %.2f s at %.2f (only obstacle steps move)" % [m.still2, m.still2_at]); _stats.still2 += 1
			if float(m.still) > STILL_LIMIT:
				bad.append("STILL %.2f s at %.2f" % [m.still, m.still_at]); _stats.still += 1
			if float(m.empty) > EMPTY_LIMIT:
				bad.append("EMPTY %.2f s at %s (%d cells over)" % [m.empty, str(m.empty_cell), m.empty_n]); _stats.empty += 1
			if float(m.serial) > 0.0:
				bad.append("SERIAL spawn %.2f s after fall end" % m.serial); _stats.serial += 1
			if float(m.total) > 3.0:
				bad.append("TOTAL %.2f s" % m.total); _stats.over3 += 1
			var head: String = "L%d seed %d move %d (moves left before %d) %s %s" % [level, seed_value, n, left_before, JSON.stringify(move), _event_types(events)]
			var line: String = "%s | total %.2f still %.2f strict %.2f hitwait %.2f empty %.2f over %d overlap %d holes %d popin %d steps %d falls %d unanch %d hitblk %d lagmax %.2f snaps %d %s" % [head, m.total, m.still, m.still2, m.hitwait, m.empty, m.empty_n, m.overlap, m.holes, m.popins, steps.size(), m.falls, m.unanch, m.hitblk, m.lagmax, m.snaps, m.snap_kinds]
			if _mode == "focus" and n == focus:
				print("== FOCUS ", line)
				_timeline(steps)
				for dl in m.detail:
					print("   EMPTY ", dl)
			elif _mode == "all":
				print(line)
			elif not bad.is_empty():
				print("BREAK ", line, " || ", "; ".join(bad))
		if session.state == LevelSession.OFFER:
			session.decline_offer()
	print("SUMMARY level %d: moves %d, standstill>%.1f: %d (strict %d), empty>%.2f: %d, serial: %d, total>3s: %d" % [level, _stats.moves, STILL_LIMIT, _stats.still, _stats.still2, EMPTY_LIMIT, _stats.empty, _stats.serial, _stats.over3])
	print("CLIP PROBE DONE")
	quit(0)


func _event_types(events: Array[BoardEvent]) -> String:
	var counts: Dictionary = {}
	for e in events:
		counts[e.type] = int(counts.get(e.type, 0)) + 1
	var parts: PackedStringArray = []
	for k in counts:
		parts.append("%s%d" % [k, counts[k]])
	return " ".join(parts)


func _timeline(steps: Array[Dictionary]) -> void:
	var starts: Array[float] = AnimationSteps.start_times(steps)
	for i in range(steps.size()):
		var s: Dictionary = steps[i]
		var extra: String = ""
		if s.has("cells"): extra += " cells=%d%s" % [(s.cells as Array).size(), (" " + str(s.cells)) if (s.cells as Array).size() <= 9 and String(s.type) == "clear" else ""]
		elif s.has("cell"): extra += " cell=%s" % str(s.cell)
		if s.has("name"): extra += " name=" + String(s.name)
		if s.has("fall_time"): extra += " fall_time=%.2f" % float(s.fall_time)
		if s.type == "fall": extra += " moves=" + ",".join((s.moves as Array).map(func(m: Dictionary) -> String: return "%d,%d>%d,%d" % [m["from"].x, m["from"].y, m["to"].x, m["to"].y]))
		if s.type == "spawn": extra += " new=" + ",".join((s.pieces as Array).map(func(p: Dictionary) -> String: return "%d,%d" % [p.cell.x, p.cell.y]))
		if s.has("layer"): extra += " %s/%s" % [s.get("id", ""), s.layer]
		if s.has("with"): extra += " WITH#%d+%.2f" % [int(s.with), float(s.get("offset", 0.0))]
		if s.has("cause_time"): extra += " cause=%.2f" % float(s.cause_time)
		if s.has("fade_delay"): extra += " fade_delay=%.2f" % float(s.fade_delay)
		if s.has("pop"): extra += " pop=%.2f" % float(s.pop)
		if s.get("type", "") == "special": extra += (" grow" if s.has("grow") else " POP-IN(no grow)")
		print("  #%-2d %-12s %6.3f - %6.3f %s%s" % [i, s.type, starts[i], starts[i] + float(s.get("duration", 0.0)), "" if s.get("blocks", true) else "(nb)", extra])


## Motion = a step that is not an idle type, from its start to start+duration. Standstill = the longest hole inside [first start, plan end].
func measure(steps: Array[Dictionary], before: Dictionary, after: Dictionary) -> Dictionary:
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
		if STRICT.has(t):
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
	var cell: Dictionary = _cells(steps, starts, before, total, after)
	return {"snaps": snaps, "snap_kinds": JSON.stringify(snap_kinds), "falls": falls, "unanch": unanch, "hitblk": hitblk, "lagmax": lagmax, "holes": cell.holes, "detail": cell.detail, "still2": still2, "still2_at": still2_at, "hitwait": hitwait, "total": total, "still": still, "still_at": still_at, "serial": serial, "popins": popins, "empty": cell.empty, "empty_cell": cell.empty_cell, "empty_n": cell.empty_n, "overlap": cell.overlap}


func _cells(steps: Array[Dictionary], starts: Array[float], before: Dictionary, total: float, after: Dictionary) -> Dictionary:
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
				var origin_of: Dictionary = AnimationSteps._fall_origins(s.moves)
				var ft: float = float(s.get("fall_time", s.duration))
				var moved: Array = []
				for to in origin_of:
					var from: Vector2i = origin_of[to]
					if not at_cell.has(from):
						continue
					var delay: float = float((s.get("move_delays", {}) as Dictionary).get(to, (s.get("column_delays", {}) as Dictionary).get(to.x, 0.0)))
					moved.append([at_cell[from], from, to, t0 + delay, t0 + delay + ft])
				for m in moved:
					at_cell.erase(m[1])
				for m in moved:
					(tracks[m[0]]["segs"] as Array).append({"t0": m[3], "t1": m[4], "y0": float((m[1] as Vector2i).y), "y1": float((m[2] as Vector2i).y), "x0": float((m[1] as Vector2i).x), "x1": float((m[2] as Vector2i).x)})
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
					tracks.append({"x": c2.x, "segs": [{"t0": t0 + delay2, "t1": t0 + delay2 + ft2, "y0": float(c2.y - r), "y1": float(c2.y), "x0": float(c2.x), "x1": float(c2.x)}], "y": float(c2.y - r), "dies": -1.0, "born": t0 + delay2})
					at_cell[c2] = tracks.size() - 1
	var worst: float = 0.0
	var worst_cell: Vector2i = Vector2i(-1, -1)
	var n_over: int = 0
	var overlaps: int = 0
	var holes: int = 0
	var detail: PackedStringArray = []
	for v in vacated:
		var c3: Vector2i = v.cell
		if not after.has(c3):
			holes += 1
			continue   # the model holds no piece there at the end (a hole by design): not an animation gap
		var t: float = float(v.start)
		var arrived: float = -1.0
		while t <= total + 0.5:
			var occ: bool = false
			for tr in tracks:
				if float(tr.born) > t or (float(tr.dies) >= 0.0 and float(tr.dies) <= t):
					continue
				if absf(_xy_at(tr, t).y - float(c3.y)) < 1.0 and absf(_xy_at(tr, t).x - float(c3.x)) < 1.0:
					occ = true
					break
			if occ:
				arrived = t
				break
			t += SAMPLE
		var empty_for: float = (arrived - float(v.start)) if arrived >= 0.0 else (total - float(v.start))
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
	return {"holes": holes, "detail": detail, "empty": worst, "empty_cell": worst_cell, "empty_n": n_over, "overlap": overlaps}


func _y_at(track: Dictionary, t: float) -> float:
	var y: float = float(track.y)
	for seg in (track.segs as Array):
		if t < float(seg.t0):
			return y
		var u: float = clampf((t - float(seg.t0)) / maxf(float(seg.t1) - float(seg.t0), 0.0001), 0.0, 1.0)
		y = float(seg.y0) + (float(seg.y1) - float(seg.y0)) * u * u
		if t < float(seg.t1):
			return y
	return y


func _moving(track: Dictionary, t: float) -> bool:
	for seg in (track.segs as Array):
		if t >= float(seg.t0) and t < float(seg.t1):
			return true
	return false


func _xy_at(track: Dictionary, t: float) -> Vector2:
	var p: Vector2 = Vector2(float(track.x), float(track.y))
	for seg in (track.segs as Array):
		if t < float(seg.t0):
			return p
		var u: float = clampf((t - float(seg.t0)) / maxf(float(seg.t1) - float(seg.t0), 0.0001), 0.0, 1.0)
		var e: float = u * u
		p = Vector2(float(seg.x0) + (float(seg.x1) - float(seg.x0)) * e, float(seg.y0) + (float(seg.y1) - float(seg.y0)) * e)
		if t < float(seg.t1):
			return p
	return p


## Level 0 = a hand-built board (as in timeline_log.gd): mode "orb_orb" (two Jade Orbs swapped), seed from the second argument.
func _scenario(name: String, seed_value: int) -> void:
	var board: BoardModel = BoardModel.new(9, 9, seed_value)
	board.auto_shuffle = false
	board.palette = ["R", "Y", "B", "G"]
	for y in range(9):
		for x in range(9):
			board.set_piece(x, y, "plain", "f%d_%d" % [x, y])
	var events: Array[BoardEvent] = []
	var before: Dictionary = {}
	match name:
		"orb_orb":
			board.set_piece(3, 4, "orb", "")
			board.set_piece(4, 4, "orb", "")
			board.goals = ["OB02"]
			board.add_content("OB02", 7, 1, 2)
			before = BoardSnapshot.piece_grid(board)
			events = MatchResolver.swap(board, Vector2i(3, 4), Vector2i(4, 4))
	var steps: Array[Dictionary] = AnimationSteps.build(events, before, board, 0)
	var m: Dictionary = measure(steps, before, BoardSnapshot.piece_grid(board))
	print("SCENARIO %s seed %d | events %s | total %.2f still %.2f strict %.2f empty %.2f over %d overlap %d snaps %d %s" % [name, seed_value, _event_types(events), m.total, m.still, m.still2, m.empty, m.empty_n, m.overlap, m.snaps, m.snap_kinds])
	_timeline(steps)
	for dl in m.detail:
		print("   EMPTY ", dl)
