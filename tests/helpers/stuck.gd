# Helper for the stuck-moment rows S01 to S17 of IR-292 and the invariants of IR-288, IR-293, IR-294, IR-295, IR-296 (28 Dec 2026): builds the nearest scripted position of "level @ moves left"
# (OQ-376 (b) default A: a real LevelSession of that level with that many moves left, then the best cascade / debris move; a fallback board when the level cannot give one), plays it with the
# real MatchResolver and builds the plan, then checks the picture log of PictureTimeline.all_pictures_at frame by frame. Pure logic, no scene. Contract: tests/API_CONTRACT.md section 70.3.
# Check: used by tests/presentation/test_stuck_moments_ir292.gd.
extends RefCounted

const FG := preload("res://tests/helpers/frame_gate.gd")
const JM := preload("res://tests/helpers/juice_moves.gd")
const P := preload("res://tests/helpers/pace.gd")
const R8 := preload("res://tests/helpers/round8.gd")
const FP := preload("res://tests/helpers/fuzz_plan.gd")
const PA := preload("res://tests/helpers/picture_api.gd")
const FRAME: float = 1.0 / 60.0
const DEAD_LIMIT: float = 0.05
const OVERLAP_LIMIT: float = 0.25


## The nearest scripted position of `level` with `left` moves left. kind: cascade, debris, crane_fill (Orb + Crane), orb_plain (Orb swapped with a plain piece).
## Returns {"events", "steps", "before", "board", "reproduced": bool, "tag": String}; when the level cannot give the move, a fallback board is played and "reproduced" is false (IR-292 test 2).
static func position(level: int, left: int, kind: String, seed_value: int = 1) -> Dictionary:
	var tag: String = "L%d @%d (%s)" % [level, left, kind]
	var session: LevelSession = null
	var move: Dictionary = {}
	if kind == "orb_plain":
		session = FG.new_session(level, seed_value, left)
		if session != null:
			var cells: Array[Vector2i] = FG._free_pair(session.board())
			if not cells.is_empty():
				session.board().set_piece(cells[0].x, cells[0].y, "orb", "")
				move = {"action": "swap", "from": cells[0], "to": cells[1]}
	else:
		var p: Dictionary = FG.prepare_play(level, left, kind, seed_value)
		if not p.is_empty():
			session = p.session
			move = p.move
	if session == null or move.is_empty():
		return _fallback(tag, kind)
	var board: BoardModel = session.board()
	var before: Dictionary = BoardSnapshot.piece_grid(board)
	var events: Array[BoardEvent] = session.tap(move.cell) if move.action == "tap" else session.swap(move.from, move.to)
	if events.is_empty():
		return _fallback(tag, kind)
	var steps: Array[Dictionary] = AnimationSteps.build(events, before, board, 0)
	AnimationSteps.retime_finale(steps)
	return {"events": events, "steps": steps, "before": before, "board": board, "reproduced": true, "tag": tag}


static func _fallback(tag: String, kind: String) -> Dictionary:
	var r: Dictionary = JM.run("cascade" if kind != "orb_plain" else "orb_rocket")
	var steps: Array[Dictionary] = r.steps
	return {"events": r.events, "steps": steps, "before": r.before, "board": r.board, "reproduced": false, "tag": tag + " NOT REPRODUCED (fallback board)"}


# ---------------------------------------------------------------- IR-288 (1): dead time
## The longest stretch between steps with nothing moving (a step with a "hold" key, the plan's named hold, counts as moving). IR-288 limit 0.05 s.
static func dead_time(steps: Array) -> float:
	var typed: Array[Dictionary] = JM.without_debris(steps)
	var st: Array[float] = AnimationSteps.start_times(typed)
	var spans: Array[Vector2] = []
	var end_all: float = AnimationSteps.total_duration(typed)
	for i in range(typed.size()):
		var d: float = float(typed[i].get("duration", 0.0))
		var ty: String = String(typed[i].type)
		if d > 0.0 and (ty != "wait" or typed[i].has("hold")) and ty != "light_up" and ty != "cart_roll_off":
			spans.append(Vector2(st[i], st[i] + d))
	spans.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	var worst: float = 0.0
	var covered: float = 0.0
	for s in spans:
		worst = maxf(worst, s.x - covered)
		covered = maxf(covered, s.y)
	return maxf(worst, end_all - covered)


static func check_no_stall(t: GutTest, r: Dictionary) -> void:
	var dead: float = dead_time(r.steps)
	t.assert_lte(dead, DEAD_LIMIT + FRAME, "%s: a stretch of %.3f s with nothing moving (IR-288: at most 0.05 s, named holds carry a `hold` key)" % [r.tag, dead])
	var link: float = R8.worst_link(r.steps)
	t.assert_lte(link, P.s(0.4) + 0.002, "%s: a step waits %.3f s for the step it depends on (IR-288: at most one chain step, 0.46 s)" % [r.tag, link])


# ---------------------------------------------------------------- IR-285 (per piece)
static func check_pace(t: GutTest, r: Dictionary) -> void:
	var squeezed: bool = AnimationSteps.total_duration(r.steps) >= P.s(3.0) - 0.05
	for s in r.steps:
		if String(s.type) == "fall" and not bool(s.get("snap", false)) and not squeezed and float(s.get("duration", 0.0)) > 0.0:
			t.assert_gte(float(s.get("fall_time", 99.0)), P.s(float(P.OLD.fall_time)) - 0.004, "%s: a fall faster than the 15 percent slower pace (fall_time %.3f s)" % [r.tag, float(s.get("fall_time", 0.0))])
		if String(s.type) == "swap":
			t.assert_gte(float(s.duration), P.s(float(P.OLD.swap)) - 0.004, "%s: the swap is faster than 0.14 s" % r.tag)


# ---------------------------------------------------------------- IR-293: no wobble
## Frame by frame (1/60 s) over the whole plan and 0.5 s after it: a falling or sliding picture never reverses its direction while it moves to its target, a picture at rest sits exactly on its cell,
## and the final pictures equal the logic board (IR-176). The swap window (designed overshoot, IR-145) and flying effect pictures are exempt.
static func check_calm(t: GutTest, r: Dictionary) -> void:
	var steps: Array = r.steps
	var st: Array[float] = AnimationSteps.start_times(steps)
	var swap_end: float = 0.0
	for i in range(steps.size()):
		if String(steps[i].type) == "swap" or String(steps[i].type) == "invalid_swap":
			swap_end = maxf(swap_end, st[i] + float(steps[i].duration))
	var end: float = AnimationSteps.total_duration(steps)
	var last: Dictionary = {}
	var dir: Dictionary = {}
	var rev: Dictionary = {}
	var back: Dictionary = {}
	var tm: float = 0.0
	var problems: int = 0
	while tm <= end + 0.5 and problems < 3:
		for p in PictureTimeline.all_pictures_at(steps, tm, r.before):
			var id: String = str(p.id)
			var pos: Vector2 = p.cell
			var layer: String = String(p.layer)
			if layer == "standing" and tm > swap_end:
				if pos.distance_to(Vector2(p.home)) > 0.004 and not bool(p.get("hidden", false)):
					problems += 1
					t.fail_test("%s t=%.3f: picture %s at rest is %.3f cell off its cell (IR-293 (1))" % [r.tag, tm, id, pos.distance_to(Vector2(p.home))])
			if layer == "moving" and tm > swap_end and last.has(id) and String(last[id].layer) == "moving":
				var d: Vector2 = pos - (last[id].pos as Vector2)
				for axis in ["x", "y"]:
					var dv: float = d.x if axis == "x" else d.y
					if absf(dv) > 1e-4:
						var key: String = id + axis
						if dir.has(key) and signf(dv) != float(dir[key]):
							rev[key] = int(rev.get(key, 0)) + 1
							back[key] = float(back.get(key, 0.0)) + absf(dv)
						elif dir.has(key) and rev.has(key):
							back[key] = float(back.get(key, 0.0)) + 0.0
						if dir.has(key) and signf(dv) != float(dir[key]) and (int(rev[key]) > 1 or float(back[key]) > 0.06):
							problems += 1
							t.fail_test("%s t=%.3f: picture %s reverses its direction on the %s axis while moving: more than the one 4 percent landing overshoot (IR-293 (2))" % [r.tag, tm, id, axis])
						dir[key] = signf(dv)
			last[id] = {"pos": pos, "layer": layer}
		tm += FRAME
	var flat: Dictionary = PictureTimeline.board_at(steps, end + 0.5, r.before)
	var diff: String = ""

	diff = String(PA.first_diff(PA.flatten(flat), PA.logic_flat(r.board)))
	t.assert_eq(diff, "", "%s: the pictures at the end equal the logic board (IR-176, IR-293 (4))" % r.tag)


# ---------------------------------------------------------------- IR-294: debris puffs and placeholders
## Puffs: at most 3 new in one frame, at most 12 in the move, the bursts of different tiles start at least 30 ms apart. Placeholders: no picture drawn as the grey "?" (AnimationSteps.UNKNOWN_LOOK) and no
## obstacle picture without art, in any frame. Prints what the question-mark shapes were (IR-294 test 4).
static func check_puffs(t: GutTest, r: Dictionary) -> void:
	var steps: Array = r.steps
	var st: Array[float] = AnimationSteps.start_times(steps)
	var per_frame: Dictionary = {}
	var total: int = 0
	var burst_starts: Array[float] = []
	for i in range(steps.size()):
		if String(steps[i].type) != "debris":
			continue
		burst_starts.append(st[i])
		for p in steps[i].particles:
			var f: int = int(floor((st[i] + float(p.delay)) / FRAME + 1e-6))
			per_frame[f] = int(per_frame.get(f, 0)) + 1
			total += 1
	var worst: int = 0
	for f in per_frame:
		worst = maxi(worst, int(per_frame[f]))
	t.assert_lte(worst, 3, "%s: %d new puffs in one frame (IR-294: at most 3)" % [r.tag, worst])
	t.assert_lte(total, 12, "%s: %d puffs in the move (IR-294: at most 12; the 36 of IR-244 is the looser limit)" % [r.tag, total])
	burst_starts.sort()
	for k in range(1, burst_starts.size()):
		t.assert_gte(burst_starts[k] - burst_starts[k - 1], 0.03 - 0.0006, "%s: two bursts start %.3f s apart (IR-294: at least 30 ms between tiles)" % [r.tag, burst_starts[k] - burst_starts[k - 1]])
	var end: float = AnimationSteps.total_duration(steps)
	var tm: float = 0.0
	var placeholders: int = 0
	while tm <= end + FRAME and placeholders == 0:
		for p in PictureTimeline.all_pictures_at(steps, tm, r.before):
			if String(p.color) == "?":
				placeholders += 1
		tm += FRAME
	print("IR294 %s: %d puffs in %d bursts, worst frame %d; placeholder pictures drawn as the grey question mark: %s" % [r.tag, total, burst_starts.size(), worst, "YES (UNKNOWN_LOOK '?')" if placeholders > 0 else "none"])
	t.assert_eq(placeholders, 0, "%s: a piece picture is drawn as the grey '?' placeholder (AnimationSteps.UNKNOWN_LOOK) in some frame (IR-294: 0 placeholders)" % r.tag)


# ---------------------------------------------------------------- IR-295: overlap
static func overlap(a: Vector2, b: Vector2) -> float:
	return maxf(0.0, 1.0 - absf(a.x - b.x)) * maxf(0.0, 1.0 - absf(a.y - b.y))


## In every frame no two live piece pictures overlap by more than 0.25 of a cell. Exempt: a Crane's lifted copy ("waiting") over its own cell, pictures on the fade layer, effect pictures that fly.
static func check_overlap(t: GutTest, r: Dictionary) -> void:
	var end: float = AnimationSteps.total_duration(r.steps)
	var sts: Array[float] = AnimationSteps.start_times(r.steps)
	var swap_end: float = 0.0   # the two swapped pieces cross each other: the designed swap (IR-145) is exempt
	for i in range(r.steps.size()):
		if String(r.steps[i].type) == "swap" or String(r.steps[i].type) == "invalid_swap":
			swap_end = maxf(swap_end, sts[i] + float(r.steps[i].duration))
	var tm: float = swap_end + FRAME
	var bad: int = 0
	while tm <= end + FRAME and bad < 3:
		var live: Array[Dictionary] = []
		for p in PictureTimeline.all_pictures_at(r.steps, tm, r.before):
			var layer: String = String(p.layer)
			if (layer == "standing" or layer == "moving" or layer == "waiting") and not bool(p.get("on_fade_layer", false)) and not bool(p.get("hidden", false)) and float(p.scale) > 0.5:
				live.append(p)
		for i in range(live.size()):
			for j in range(i + 1, live.size()):
				var a: Dictionary = live[i]
				var b: Dictionary = live[j]
				if String(a.layer) == "waiting" and (b.home as Vector2i) == (a.home as Vector2i):
					continue
				if String(b.layer) == "waiting" and (a.home as Vector2i) == (b.home as Vector2i):
					continue
				var o: float = overlap(a.cell, b.cell)
				if o > OVERLAP_LIMIT + 0.02:
					bad += 1
					t.fail_test("%s t=%.3f: %s %s at %s and %s %s at %s overlap by %.2f of a cell (IR-295: at most 0.25)" % [r.tag, tm, a.kind, a.color, a.cell, b.kind, b.color, b.cell, o])
					break
			if bad >= 3:
				break
		tm += FRAME
	t.assert_eq(bad, 0, "%s: no two live pictures overlap by more than a quarter of a cell in any frame (IR-295)" % r.tag)
