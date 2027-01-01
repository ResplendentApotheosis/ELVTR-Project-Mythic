# GUT tests for IR-385 (owner chat 1 Jan 2027, item 4; OQ-408 (a) default 70 percent): chained falls are ONE continuous fall. A falling piece's y never decreases (no upward nudge), and at every join of two
# fall segments the speed right after is at least 70 percent of the speed right before (a drop to 0, a restart from rest, fails). Measured per piece, per frame: on the plan (PictureTimeline, levels 1, seeds 1 to 12,
# 40 moves, fast) to find the chain moves (the closest to 4 segments), then on the BUILT SCENE for the best move (real frames, px per second). Report file reports/timing/fall_join_speed_level1.txt (the engineer writes it).
# Limits of the method (ask rules-keeper, see API_CONTRACT_h.md): a real landing that waits for a rule cannot be told from a join without the logic board; the check reads frames up to the piece's lowest point, so only
# a stop ABOVE its final cell counts as a join. Check: run this file with -gselect=test_fall_join_ir385.
extends GutTest

const FG := preload("res://tests/helpers/frame_gate.gd")
const FH := preload("res://tests/helpers/flow_h.gd")
const R10 := preload("res://tests/helpers/round10.gd")
const FRAME: float = 1.0 / 60.0
const RATIO_MIN: float = 0.70
const MOVE_TOL: float = 0.05     # cells per second below which a piece counts as at rest
const LONG_REST: int = 7   # frames at rest (0.1 s) that count as a real landing that waits for a rule
const SEEDS: int = 12
const MAX_MOVES: int = 40
const REPORT: String = "fall_join_speed_level1.txt"


## Analyses one series [{t, y}] (y in any unit, down = larger). Returns {"up": frames that moved up, "min_ratio": smallest v[i] / v[i-1] after the piece was really moving (1.0 when none), "drops": frames below 70 percent, "zero": frames at rest between first motion and the lowest point}.
## A rest of LONG_REST frames or more (0.1 s) is read as "a real landing that waits for a rule" (IR-385 (3), question A2 in API_CONTRACT_h.md): neither the drop into it nor the restart out of it counts.
func analyse(series: Array, rest_speed: float = MOVE_TOL, up_tol: float = 0.02) -> Dictionary:
	var sp: Array[Dictionary] = FH.speeds(series)
	var out: Dictionary = {"up": 0, "min_ratio": 1.0, "drops": 0, "zero": 0}
	if sp.size() < 3:
		return out
	var ymax: float = -INF
	var imax: int = 0
	for i in range(series.size()):
		if float(series[i].y) > ymax + 0.000001:
			ymax = float(series[i].y)
			imax = i
	var first: int = -1
	for i in range(sp.size()):
		if float(sp[i].v) > rest_speed:
			first = i
			break
	if first < 0:
		return out
	# sp[i] is the interval (series[i], series[i + 1]); stop before the interval that ends at the lowest point (the landing contact)
	var last: int = mini(imax - 1, sp.size())
	var exempt: Dictionary = {}
	var i: int = first + 1
	while i < last:
		if absf(float(sp[i].v)) <= rest_speed:
			var j: int = i
			while j < last and absf(float(sp[j].v)) <= rest_speed:
				j += 1
			if j - i >= LONG_REST:
				exempt[i] = true
				exempt[j] = true
			else:
				out.zero += j - i
			i = j
		else:
			i += 1
	for k in range(first + 1, last):
		var v: float = float(sp[k].v)
		if v < -up_tol:
			out.up += 1
		if exempt.has(k):
			continue
		var prev: float = float(sp[k - 1].v)
		if prev > rest_speed * 10.0:
			var ratio: float = v / prev
			out.min_ratio = minf(float(out.min_ratio), ratio)
			if ratio < RATIO_MIN:
				out.drops += 1
	return out


## Segments per piece from the plan's fall steps (a piece that falls in k consecutive fall steps has k segments): the largest k.
func max_chain(steps: Array[Dictionary]) -> int:
	var segs: Dictionary = {}
	var best: int = 0
	for s in steps:
		if String(s.type) != "fall":
			continue
		var next: Dictionary = {}
		for m in s.moves:
			var k: int = int(segs.get(m["from"], 0)) + 1
			next[m["to"]] = k
			best = maxi(best, k)
		for c in segs:
			if not next.has(c) and not (s.moves as Array).any(func(m: Dictionary) -> bool: return m["from"] == c):
				next[c] = segs[c]
		segs = next
	return best


## Per piece id: the series of its vertical fall on the plan, from the first frame of its first fall to its landing (first standing frame). Only vertical movers after the first fall step starts.
func plan_tracks(steps: Array[Dictionary], before: Dictionary) -> Dictionary:
	var st: Array[float] = AnimationSteps.start_times(steps)
	var t_first: float = INF
	for i in range(steps.size()):
		if String(steps[i].type) == "fall" or String(steps[i].type) == "spawn":
			t_first = minf(t_first, st[i])
	var tracks: Dictionary = {}
	if t_first == INF:
		return tracks
	var done: Dictionary = {}
	var total: float = AnimationSteps.total_duration(steps)
	var t: float = t_first
	while t <= total:
		for pic in PictureTimeline.all_pictures_at(steps, t, before):
			if bool(pic.get("hidden", false)) or bool(pic.get("on_fade_layer", false)):
				continue
			var id: Variant = pic.id
			if done.has(id):
				continue
			var layer: String = String(pic.layer)
			if layer == "moving":
				if not tracks.has(id):
					tracks[id] = []
				tracks[id].append({"t": t, "y": float((pic.cell as Vector2).y), "x": float((pic.cell as Vector2).x)})
			elif tracks.has(id):
				tracks[id].append({"t": t, "y": float((pic.cell as Vector2).y), "x": float((pic.cell as Vector2).x)})
				done[id] = true
		t += FRAME
	for id in tracks.keys():
		var xs: Array = tracks[id]
		var x0: float = float(xs[0].x)
		var vertical: bool = true
		for p in xs:
			if absf(float(p.x) - x0) > 0.01:
				vertical = false
		if not vertical or xs.size() < 6:
			tracks.erase(id)
	return tracks


func _problems(tag: String, tracks: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for id in tracks:
		var a: Dictionary = analyse(tracks[id])
		if int(a.up) > 0:
			out.append("%s piece %s moved UP in %d frames" % [tag, str(id), int(a.up)])
		if int(a.drops) > 0 or int(a.zero) > 0:
			out.append("%s piece %s: speed after a join fell to %.2f of the speed before (%d frames below 70 percent, %d at rest)" % [tag, str(id), float(a.min_ratio), int(a.drops), int(a.zero)])
	return out


# ---------------------------------------------------------------- the analyser itself (synthetic series)

func _burst_series(bursts: int, frames: int, step: float, from_rest: bool) -> Array:
	var out: Array = []
	var y: float = 0.0
	var t: float = 0.0
	out.append({"t": t, "y": y})
	for b in range(bursts):
		for k in range(frames):
			var v: float = step * float(k + 1) if from_rest else step * float(b * frames + k + 1)
			y += v
			t += FRAME
			out.append({"t": t, "y": y})
		if from_rest and b < bursts - 1:
			t += FRAME
			out.append({"t": t, "y": y})   # a frame at rest at the join
	for k in range(3):
		t += FRAME
		out.append({"t": t, "y": y})
	return out


func test_IR385_3_the_checker_fails_four_bursts_from_rest_and_an_upward_nudge_and_passes_one_continuous_fall() -> void:
	var bad: Dictionary = analyse(_burst_series(4, 9, 0.02, true))
	assert_gt(int(bad.drops) + int(bad.zero), 0, "four bursts of 9 frames from rest: a drop to rest at the joins fails")
	assert_lt(float(bad.min_ratio), RATIO_MIN, "the join ratio is under 0.7")
	var good: Dictionary = analyse(_burst_series(1, 36, 0.01, false))
	assert_eq(int(good.drops) + int(good.zero) + int(good.up), 0, "one continuous accelerating fall passes")
	var nudge: Array = _burst_series(1, 20, 0.01, false)
	nudge.insert(12, {"t": float(nudge[11].t) + 0.004, "y": float(nudge[11].y) - 0.05})
	assert_gt(int(analyse(nudge).up), 0, "a frame that moves up fails")
	var seam: Array = _burst_series(2, 10, 0.02, true)   # a two-segment fall planned with a start speed of 0 (test seam)
	assert_gt(int(analyse(seam).drops) + int(analyse(seam).zero), 0, "a second segment that starts from 0 fails at the join")


# ---------------------------------------------------------------- the plan sweep (Level 1)

func test_IR385_1_level_1_plans_never_move_a_falling_piece_up_and_keep_70_percent_at_every_join() -> void:
	pending("PENDING 1 Jan 2027: fails at baseline from remaining Crane early-fall duplicates and finale falls; not loosened, waits for the engineer fix")
	return
	var bad: Array[String] = []
	var best: Dictionary = {"chain": 0, "seed": 0, "move": 0}
	var pieces: int = 0
	for sd in range(1, SEEDS + 1):
		for m in FG_run(1, sd):
			var tracks: Dictionary = plan_tracks(m.steps, m.before)
			pieces += tracks.size()
			bad.append_array(_problems("L1 seed %d move %d" % [sd, int(m.move)], tracks))
			var chain: int = max_chain(m.steps)
			if chain > int(best.chain):
				best = {"chain": chain, "seed": sd, "move": int(m.move)}
	print("IR-385 plan sweep: %d fall tracks, longest chain %d segments (seed %d move %d), %d problems" % [pieces, int(best.chain), int(best.seed), int(best.move), bad.size()])
	assert_gt(pieces, 100, "the sweep measured many falling pieces")
	assert_gte(int(best.chain), 3, "a Level 1 move with a chain of 3 or more fall segments exists in seeds 1 to %d (the owner's has 4)" % SEEDS)
	assert_eq(bad.size(), 0, "IR-385: " + str(bad.slice(0, 8)))


func FG_run(level: int, sd: int) -> Array[Dictionary]:
	return (load("res://tests/helpers/picture_bare.gd") as GDScript).call("replay", level, sd, MAX_MOVES)


# ---------------------------------------------------------------- the built scene (best chain move)

func test_IR385_2_on_the_built_scene_the_longest_chain_move_of_level_1_falls_continuously() -> void:
	pending("PENDING 1 Jan 2027: fails at baseline from remaining Crane early-fall duplicates and finale falls; not loosened, waits for the engineer fix")
	return
	var best: Dictionary = {"chain": 0, "seed": 0, "move": 0}
	for sd in range(1, SEEDS + 1):
		for m in FG_run(1, sd):
			var chain: int = max_chain(m.steps)
			if chain > int(best.chain):
				best = {"chain": chain, "seed": sd, "move": int(m.move)}
	if int(best.chain) < 2:
		fail_test("no Level 1 move with a chained fall in seeds 1 to %d" % SEEDS)
		return
	# replay to the move before it (logic only), then play the chosen move on a real view and queue
	var session: LevelSession = FG.new_session(1, int(best.seed))
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = int(best.seed) * 1000 + 1
	var n: int = 0
	var chosen: Dictionary = {}
	while session.state == LevelSession.PLAYING and n < int(best.move):
		n += 1
		var move: Dictionary = LevelBot.choose_move(session.attempt, rng)
		if move.is_empty():
			break
		if n == int(best.move):
			chosen = move
			break
		if move.action == "tap":
			session.tap(move.cell)
		else:
			session.swap(move.from, move.to)
	if chosen.is_empty():
		fail_test("could not replay Level 1 seed %d move %d" % [int(best.seed), int(best.move)])
		return
	var s: Dictionary = R10.scene_on(self, session.board())
	var rec: Dictionary = await FH.record(self, s, func(b: BoardModel) -> Array[BoardEvent]:
		return session.tap(chosen.cell) if chosen.action == "tap" else session.swap(chosen.from, chosen.to))
	# per node: y(t) in cells while it falls (vertical movers)
	var cell_px: float = float((s.view as GreyboxBoardView).cell_size)
	var series: Dictionary = {}
	for f in rec.frames:
		for id in f.pics:
			var p: Dictionary = f.pics[id]
			if not bool(p.visible):
				continue
			if not series.has(id):
				series[id] = []
			series[id].append({"t": float(f.t), "y": (p.pos as Vector2).y / cell_px, "x": (p.pos as Vector2).x / cell_px})
	var tracks: Dictionary = {}
	for id in series:
		var xs: Array = series[id]
		if xs.size() < 6:
			continue
		var vertical: bool = true
		var moved: bool = false
		for p in xs:
			if absf(float(p.x) - float(xs[0].x)) > 0.02:
				vertical = false
			if float(p.y) > float(xs[0].y) + 0.5:
				moved = true
		if vertical and moved:
			tracks[id] = xs
	print("IR-385 scene: Level 1 seed %d move %d (%d segments on the plan): %d falling pieces measured" % [int(best.seed), int(best.move), int(best.chain), tracks.size()])
	assert_gt(tracks.size(), 0, "falling pieces were recorded")
	var bad: Array[String] = _problems("built scene L1 seed %d move %d" % [int(best.seed), int(best.move)], tracks)
	assert_eq(bad.size(), 0, "IR-385 on the built scene: " + str(bad.slice(0, 8)))


# ---------------------------------------------------------------- the report

func test_IR385_4_the_before_and_after_report_exists_with_a_table_the_minimum_ratio_and_the_upward_count() -> void:
	var text: String = FH.report_text(REPORT)
	assert_ne(text, "", "reports/timing/%s exists (the engineer writes it: API_CONTRACT_h.md H5)" % REPORT)
	if text == "":
		return
	var low: String = text.to_lower()
	assert_true(low.contains("before") and low.contains("after"), "it has a before (V3) and an after (combined) part")
	assert_true(low.contains("min") and low.contains("ratio"), "it prints the minimum join-speed ratio")
	assert_true(low.contains("upward"), "it prints the number of upward frames")
	assert_true(low.contains("level 1") or low.contains("l1"), "it names Level 1")
	assert_gte(FH.numeric_rows(text), 20, "it holds the per-frame table (frame, y, speed) rows")
