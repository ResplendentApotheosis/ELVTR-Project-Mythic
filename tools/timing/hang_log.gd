# Lists every standstill over 0.3 s in a plan (no picture moving, no effect/beam active, 1/60 s steps) and every wait over 0.3 s between the last motion and input opening, plus plan build cost in ms.
# Run (nothing else running): "$GODOT_BIN" --headless --path . -s res://tools/timing/hang_log.gd -- v1 [--levels=1-40] [--seeds=1-8] [--moves=30]   -> reports/timing/hang_log_<label>.txt (label = first plain argument).
# Input opens at AnimationSteps.input_open_time(steps) when that method exists (V2), else at the plan end (total_duration). Uses a throwaway save, never user://greybox_save.json. Check: file starts "# hang log".
extends SceneTree

const PB := preload("res://tests/helpers/picture_bare.gd")
const FP := preload("res://tests/helpers/fuzz_plan.gd")
var LIMIT: float = 0.25   # IR-391: no stretch over 0.25 s; --limit=<s> changes it
const DT: float = 1.0 / 60.0
const IDLE: Array[String] = ["wait", "sync", "pop_span", "outcome", "debris", "cart_roll_off"]
const SAVE_PATH: String = "user://zf_hang_log_save.json"


func _parse_list(text: String) -> Array[int]:
	var out: Array[int] = []
	for part in text.split(","):
		if part.contains("-"):
			var ab: PackedStringArray = part.split("-")
			for n in range(int(ab[0]), int(ab[1]) + 1):
				out.append(n)
		elif part != "":
			out.append(int(part))
	return out


## Motion intervals [start, end] of the plan's steps (strict kinds: pieces, effects, beams, whirl, lantern float).
func _motion(steps: Array[Dictionary], starts: Array[float]) -> Array[Array]:
	var ivs: Array[Array] = []
	for i in range(steps.size()):
		var t: String = String(steps[i].type)
		var d: float = float(steps[i].get("duration", 0.0))
		if d <= 0.0 or IDLE.has(t):
			continue
		var strict: bool = FP.STRICT.has(t) or String(steps[i].get("hold_rule", "")) == "IR-332"
		if strict:
			ivs.append([starts[i], starts[i] + d, i])
	ivs.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	return ivs


func _moving_now(steps: Array[Dictionary], before: Dictionary, t: float) -> bool:
	if not PictureTimeline.moving_at(steps, t, before).is_empty():
		return true
	return not PictureTimeline.lantern_floats_at(steps, t).is_empty()


func _name(steps: Array[Dictionary], i: int) -> String:
	if i < 0:
		return "none"
	var s: Dictionary = steps[i]
	var txt: String = "%s#%d" % [String(s.type), i]
	for k in ["name", "label", "hold_rule"]:
		if s.has(k):
			txt += " %s=%s" % [k, str(s[k])]
	for k in ["cell", "from"]:
		if s.has(k):
			txt += " %s=%s" % [k, str(s[k])]
	if s.has("cells") and (s.cells as Array).size() > 0:
		txt += " cells0=%s" % str(s.cells[0])
	if s.has("with"):
		txt += " with=%d" % int(s.with)
	if not bool(s.get("blocks", true)):
		txt += " noblock"
	return txt


func _initialize() -> void:
	var label: String = "run"
	var levels: Array[int] = []
	var seeds: Array[int] = _parse_list("1-8")
	var moves: int = 30
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--levels="):
			levels = _parse_list(a.substr(9))
		elif a.begins_with("--seeds="):
			seeds = _parse_list(a.substr(8))
		elif a.begins_with("--limit="):
			LIMIT = float(a.substr(8))
		elif a.begins_with("--moves="):
			moves = int(a.substr(8))
		elif not a.begins_with("--"):
			label = a
	if levels.is_empty():
		for n in range(1, 101):
			if FileAccess.file_exists(LevelLoader.level_path(n)):
				levels.append(n)
	var has_open: bool = false
	for m in (load("res://src/presentation/animation_steps.gd") as GDScript).get_script_method_list():
		if String(m.name) == "input_open_time":
			has_open = true
	var hangs: Array[Dictionary] = []
	var costs: Array[Dictionary] = []
	var waits: Array[Dictionary] = []   # IR-382: the rule waits of every plan (RuleWaits.list)
	var n_moves: int = 0
	for level in levels:
		for sd in seeds:
			DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
			var save: SaveService = SaveService.new(SAVE_PATH, func() -> int: return 1000000)
			save.debug_set({"next_level": level, "coins": 1000, "lives": 5, "booster_tutorial_done": ["hoof_tap", "tail_slam", "peach_toss", "feather_fan"]})
			var session: LevelSession = LevelSession.new(LevelLoader.level_path(level), save)
			session.debug_jump_to_level(level)
			if not session.start({"pre_boosters": [], "seed": sd * 7919 + level}):
				continue
			var rng: RandomNumberGenerator = RandomNumberGenerator.new()
			rng.seed = sd * 1000 + level
			var n: int = 0
			while session.state == LevelSession.PLAYING and n < moves:
				n += 1
				var move: Dictionary = LevelBot.choose_move(session.attempt, rng)
				if move.is_empty():
					break
				var before: Dictionary = BoardSnapshot.piece_grid(session.board())
				var events: Array[BoardEvent] = session.tap(move.cell) if move.action == "tap" else session.swap(move.from, move.to)
				if events.is_empty():
					break
				var t0: int = Time.get_ticks_usec()
				var steps: Array[Dictionary] = AnimationSteps.build(events, before, session.board(), 0)
				AnimationSteps.retime_finale(steps)
				var ms: float = float(Time.get_ticks_usec() - t0) / 1000.0
				var dup1: Array[Dictionary] = steps.duplicate(true)
				var tf: int = Time.get_ticks_usec()
				FallFlow.apply(dup1)
				var ff_ms: float = float(Time.get_ticks_usec() - tf) / 1000.0
				var dup2: Array[Dictionary] = steps.duplicate(true)
				var tc: int = Time.get_ticks_usec()
				AnimationSteps.compress_plan(dup2)
				var cp_ms: float = float(Time.get_ticks_usec() - tc) / 1000.0
				n_moves += 1
				costs.append({"level": level, "seed": sd, "move": n, "ms": ms, "steps": steps.size(), "ff": ff_ms, "cp": cp_ms})
				_scan(level, sd, n, steps, before, has_open, hangs)
				if not "--no-waits" in OS.get_cmdline_user_args():
					for r in RuleWaits.list(steps, before):
						r["level"] = level
						r["seed"] = sd
						r["move"] = n
						waits.append(r)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	_write(label, levels, seeds, moves, n_moves, hangs, costs, has_open, waits)
	quit()


func _scan(level: int, sd: int, n: int, steps: Array[Dictionary], before: Dictionary, has_open: bool, hangs: Array[Dictionary]) -> void:
	var starts: Array[float] = AnimationSteps.start_times(steps)
	var total: float = AnimationSteps.total_duration(steps)
	var open_t: float = total
	if has_open:
		open_t = float((load("res://src/presentation/animation_steps.gd") as GDScript).call("input_open_time", steps))
	var ivs: Array[Array] = _motion(steps, starts)
	# candidate gaps from the intervals, then confirmed on the picture timeline in 1/60 s steps
	var reach: float = 0.0
	var gaps: Array[Array] = []   # [from, to, step before, kind]
	var prev: int = -1
	for iv in ivs:
		if float(iv[0]) - reach > LIMIT:
			gaps.append([reach, float(iv[0]), prev, "mid", int(iv[2])])
		if float(iv[1]) > reach:
			reach = float(iv[1])
			prev = int(iv[2])
	if open_t - reach > LIMIT:
		gaps.append([reach, open_t, prev, "tail", -1])
	for g in gaps:
		var run_start: float = -1.0
		var t: float = float(g[0])
		var end: float = float(g[1])
		var found: Array[Array] = []
		while t < end - 0.0001:
			if _moving_now(steps, before, t):
				if run_start >= 0.0 and t - run_start > LIMIT:
					found.append([run_start, t])
				run_start = -1.0
			elif run_start < 0.0:
				run_start = t
			t += DT
		if run_start >= 0.0 and end - run_start > LIMIT:
			found.append([run_start, end])
		for f in found:
			var mid: float = (float(f[0]) + float(f[1])) * 0.5
			var held: Array = PB.held_at(steps, mid, before)
			hangs.append({"level": level, "seed": sd, "move": n, "start": float(f[0]), "len": float(f[1]) - float(f[0]), "kind": String(g[3]), "before": _name(steps, int(g[2])), "after": _name(steps, int(g[4])), "group": "a" if not held.is_empty() else "b", "held": String(held[0].kind) if not held.is_empty() else "none", "open": open_t, "total": total})


func _write(label: String, levels: Array[int], seeds: Array[int], moves: int, n_moves: int, hangs: Array[Dictionary], costs: Array[Dictionary], has_open: bool, waits: Array[Dictionary] = []) -> void:
	hangs.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.len) > float(b.len))
	costs.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.ms) > float(b.ms))
	var lines: PackedStringArray = []
	lines.append("# hang log %s" % label)
	for s in BuildSettings.report_lines():   # IR-390: the build settings come first
		lines.append("# " + s)
	lines.append("# sweep: levels=%s seeds=%s moves<=%d; input opens at %s; hang = no moving picture/effect for more than %.1f s (1/60 s steps), kind mid = inside the plan, tail = after the last motion until input opens" % [str(levels), str(seeds), moves, "AnimationSteps.input_open_time" if has_open else "the plan end (total_duration)", LIMIT])
	lines.append("# table 1: hangs, longest first. columns: level seed move start_s length_s kind | step before the gap | step the next motion waits for | group (a = a picture is held there, b = nothing held) held")
	for h in hangs:
		lines.append("L%d seed %d move %d start %.2f len %.2f %s | before: %s | next: %s | group %s held %s | open %.2f plan %.2f" % [h.level, h.seed, h.move, h.start, h.len, h.kind, h.before, h.after, h.group, h.held, h.open, h.total])
	if hangs.is_empty():
		lines.append("none")
	waits.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.bare) > float(b.bare))
	lines.append("# table 1b (IR-382): rule waits (information), longest first, at most 60 rows listed; each cell shows the plain floor tile, no ghost")
	for i in range(mini(60, waits.size())):
		var w: Dictionary = waits[i]
		lines.append("L%d seed %d move %d %s" % [w.level, w.seed, w.move, RuleWaits.report_lines([w]).slice(0, 1)[0]])
	var counts: PackedStringArray = RuleWaits.report_lines(waits, hangs.size(), 0)
	for k in range(counts.size() - 3, counts.size()):
		lines.append("# " + counts[k] + (" (stillness stretches over %.2f s, IR-391)" % LIMIT if k == counts.size() - 2 else ""))
	lines.append("# table 2: plan build cost in ms (AnimationSteps.build + retime_finale), worst 20 and all over 100 ms")
	var shown: int = 0
	var over: int = 0
	for c in costs:
		if float(c.ms) > 100.0:
			over += 1
		if shown < 20 or float(c.ms) > 100.0:
			lines.append("L%d seed %d move %d build %.1f ms (already includes FallFlow + compress; re-run alone on the finished plan: FallFlow.apply %.1f ms, compress_plan %.1f ms) steps %d" % [c.level, c.seed, c.move, c.ms, c.ff, c.cp, c.steps])
			shown += 1
	var longest: float = float(hangs[0].len) if not hangs.is_empty() else 0.0
	var worst: float = float(costs[0].ms) if not costs.is_empty() else 0.0
	lines.append("# summary: moves swept %d, hangs %d, longest hang %.2f s, worst build cost %.1f ms, builds over 100 ms %d" % [n_moves, hangs.size(), longest, worst, over])
	lines.append("# machine note: measured with nothing else running (build cost is only meaningful then)")
	lines.append("# refused taps: %d (user://refused_taps.txt, the last play session); holding steps, most frequent first:" % RefusedTaps.count())   # IR-389
	for s in RefusedTaps.report_lines().slice(1):
		lines.append("# " + s)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://reports/timing"))
	var f: FileAccess = FileAccess.open("res://reports/timing/hang_log_%s.txt" % label, FileAccess.WRITE)
	f.store_string("\n".join(lines) + "\n")
	f.close()
	print("HANG LOG %s: moves %d hangs %d longest %.2f worst build %.1f ms" % [label, n_moves, hangs.size(), longest, worst])
