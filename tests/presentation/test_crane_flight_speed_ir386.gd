# GUT tests for IR-386 (owner chat 1 Jan 2027, item 5; OQ-408 (b) default 50 percent): a flying Paper Crane moves in ONE smooth movement with no stop in the air. Per frame, from take-off to the frame before the
# landing contact: the speed of the flying Crane picture is never 0 and, after the first 2 frames, never below 50 percent of the flight's mean speed (path length / flight time). Read on the plan's pictures
# (PictureTimeline.all_pictures_at, kind crane, layer flying) for a tapped Crane, Crane + Rocket carry, Crane + Crane (3 flights), Orb + Crane (4 flights) and every Crane flight of a bot sweep (levels 10 to 25, including waits for earlier falls).
# Report: reports/timing/crane_flight_speed.txt (frame, speed, speed / mean, minimum ratio per move kind), written by the engineer. Check: run this file with -gselect=test_crane_flight_speed_ir386.
extends GutTest

const BB := preload("res://tests/helpers/board_builder.gd")
const FH := preload("res://tests/helpers/flow_h.gd")
const PB := preload("res://tests/helpers/picture_bare.gd")
const CG := preload("res://tests/helpers/crane_group.gd")
const R3 := preload("res://tests/helpers/round3.gd")
const FRAME: float = 1.0 / 60.0
const RATIO_MIN: float = 0.50
const SKIP_FRAMES: int = 2
const EPS: float = 0.0001


## {id: [{t, pos: Vector2}]} of every flying Crane picture between its take-off and the frame before the landing contact, read frame by frame on the plan.
func flights(steps: Array[Dictionary], before: Dictionary) -> Array[Array]:
	var st: Array[float] = AnimationSteps.start_times(steps)
	var out: Array[Array] = []
	for i in range(steps.size()):
		var s: Dictionary = steps[i]
		if String(s.type) != "fire" or String(s.get("name", "")) != "crane_takeoff":
			continue
		var t0: float = st[i]
		var d: float = float(s.duration)
		var series: Array[Dictionary] = []
		var k: int = 0
		while t0 + float(k) * FRAME < t0 + d - FRAME * 0.5:
			var t: float = t0 + float(k) * FRAME
			var best: Dictionary = {}
			var best_dist: float = INF
			for pic in PictureTimeline.all_pictures_at(steps, t, before):
				if String(pic.kind) != "crane" or String(pic.layer) != "flying" or bool(pic.get("hidden", false)):
					continue
				var dist: float = (pic.cell as Vector2).distance_to(Vector2(s.from)) if (k == 0 or series.is_empty()) else (pic.cell as Vector2).distance_to(series[series.size() - 1].pos)
				if dist < best_dist:
					best_dist = dist
					best = pic
			if not best.is_empty():
				series.append({"t": t, "pos": best.cell})
			k += 1
		out.append(series)
	return out


## {"min_ratio": smallest speed / mean after frame 2, "zero": frames with speed 0, "frames": n, "mean": cells per second}.
func judge(series: Array) -> Dictionary:
	var speeds: Array[float] = []
	var length: float = 0.0
	for i in range(1, series.size()):
		var d: float = (series[i].pos as Vector2).distance_to(series[i - 1].pos)
		speeds.append(d / (float(series[i].t) - float(series[i - 1].t)))
		length += d
	var time: float = float(series[series.size() - 1].t) - float(series[0].t) if series.size() > 1 else 0.0
	var mean: float = length / time if time > 0.0 else 0.0
	var min_ratio: float = 99.0
	var zero: int = 0
	for i in range(speeds.size()):
		if speeds[i] < 0.0001:
			zero += 1
		if i >= SKIP_FRAMES and mean > 0.0:
			min_ratio = minf(min_ratio, speeds[i] / mean)
	return {"min_ratio": min_ratio, "zero": zero, "frames": series.size(), "mean": mean}


func _check_builder(label: String, build: Callable, move: Callable, want_flights: int) -> void:
	var r: Dictionary = R3.play(build, move)
	var fl: Array[Array] = flights(r.steps, r.before)
	assert_eq(fl.size(), want_flights, "%s: %d flights" % [label, want_flights])
	for k in range(fl.size()):
		assert_gt(fl[k].size(), 8, "%s flight %d: the flying picture is drawn over many frames" % [label, k])
		if fl[k].size() < 3:
			continue
		var j: Dictionary = judge(fl[k])
		print("IR-386 %s flight %d: %d frames, mean %.2f cells/s, min ratio after frame 2 %.2f, frames at speed 0: %d" % [label, k, int(j.frames), float(j.mean), float(j.min_ratio), int(j.zero)])
		assert_eq(int(j.zero), 0, "%s flight %d: the speed is never 0 in the air (%d stopped frames)" % [label, k, int(j.zero)])
		assert_gte(float(j.min_ratio), RATIO_MIN - EPS, "%s flight %d: speed stays at least 50 percent of the mean after frame 2 (min %.2f)" % [label, k, float(j.min_ratio)])


func _tapped() -> BoardModel:
	var b: BoardModel = BB.blank()
	b.palette = BB.spread_palette()
	b.moves = 10
	BB.put(b, "RC", [[2, 6]])
	b.add_content("OB02", 6, 2, 1)
	b.goals = ["OB02"]
	return b


func _carry() -> BoardModel:
	var b: BoardModel = BB.blank()
	b.palette = BB.spread_palette()
	b.moves = 10
	BB.put(b, "RC", [[2, 6]])
	BB.put(b, "Y|", [[2, 7]])
	b.add_content("OB02", 6, 2, 1)
	b.goals = ["OB02"]
	return b


func _orb_crane() -> BoardModel:
	var b: BoardModel = BB.blank()
	b.palette = BB.spread_palette()
	BB.put(b, "O", [[4, 4]])
	BB.put(b, "BC", [[5, 4]])
	BB.put(b, "R", [[0, 0], [2, 1], [6, 1], [8, 2]])
	return b


func test_IR386_1_a_tapped_crane_flying_6_cells_never_stops_and_keeps_50_percent_of_the_mean() -> void:
	_check_builder("tapped Crane", Callable(self, "_tapped"), R3.tap_move(Vector2i(2, 6)), 1)


func test_IR386_1_crane_plus_rocket_carry() -> void:
	_check_builder("Crane + Rocket carry", Callable(self, "_carry"), R3.swap_move(Vector2i(2, 7), Vector2i(2, 6)), 1)


func test_IR386_3_crane_plus_crane_three_flights() -> void:
	_check_builder("Crane + Crane", CG.three_builder(10), R3.swap_move(Vector2i(4, 5), Vector2i(4, 4)), 3)


func test_IR386_3_orb_plus_crane_four_flights() -> void:
	_check_builder("Orb + Crane", Callable(self, "_orb_crane"), R3.swap_move(Vector2i(4, 4), Vector2i(5, 4)), 4)


func test_IR386_4_every_crane_flight_of_the_bot_sweep_including_waits_for_earlier_falls() -> void:
	var n_flights: int = 0
	var bad: Array[String] = []
	for level in [10, 15, 18, 20, 21, 22, 25]:
		for sd in [1, 2]:
			for m in PB.replay(level, sd, 30):
				var fl: Array[Array] = flights(m.steps, m.before)
				for k in range(fl.size()):
					if fl[k].size() < 5:
						continue
					n_flights += 1
					var j: Dictionary = judge(fl[k])
					if int(j.zero) > 0 or float(j.min_ratio) < RATIO_MIN - EPS:
						bad.append("%s flight %d: %d stopped frames, min ratio %.2f" % [PB.tag(m), k, int(j.zero), float(j.min_ratio)])
	print("IR-386 sweep: %d Crane flights, %d failing" % [n_flights, bad.size()])
	assert_gt(n_flights, 3, "the sweep contains Crane flights")
	assert_eq(bad.size(), 0, "a Crane never hovers, pauses at the top of the arc or waits in the air: " + str(bad.slice(0, 8)))


func test_IR386_2_the_checker_fails_a_0_35_s_stand_still_before_the_arc() -> void:
	var series: Array = []
	var pos: Vector2 = Vector2(2, 6)
	var t: float = 0.0
	for k in range(21):   # 0.35 s of reaction standing still
		series.append({"t": t, "pos": pos})
		t += FRAME
	for k in range(30):
		pos += Vector2(0.13, -0.12)
		series.append({"t": t, "pos": pos})
		t += FRAME
	var j: Dictionary = judge(series)
	assert_gt(int(j.zero), 0, "a stand-still is frames at speed 0")
	assert_lt(float(j.min_ratio), RATIO_MIN, "and the ratio after frame 2 is under 50 percent")


func test_IR386_5_the_speed_profile_report_exists_with_every_crane_kind_and_the_minimum_ratio() -> void:
	var text: String = FH.report_text("crane_flight_speed.txt")
	assert_ne(text, "", "reports/timing/crane_flight_speed.txt exists (the engineer writes it: API_CONTRACT_h.md H5)")
	if text == "":
		return
	var low: String = text.to_lower()
	for word in ["tapped", "carry", "crane + crane", "orb + crane", "wait"]:
		assert_true(low.contains(word), "the report has a section for '%s' (IR-386 (6))" % word)
	assert_true(low.contains("min") and low.contains("ratio"), "it prints the minimum ratio after frame 2")
	assert_gte(FH.numeric_rows(text), 40, "it holds the (frame, speed, speed / mean) rows")


## IR-386 on the BUILT scene (the owner's measurement): the picture of the flying Crane node, frame by frame. The Crane with the largest displacement is the flier; the flight runs from its first move of 1 px or more
## to its last move before it is freed or stops; every real frame after the first 2 must move at least 50 percent of the mean speed (speed = distance / real frame time), none may stand still.
func _scene_flight(label: String, b: BoardModel, move: Callable) -> void:
	var R10 := load("res://tests/helpers/round10.gd")
	var s: Dictionary = R10.scene_on(self, b)
	var rec: Dictionary = await FH.record(self, s, move, 6.0)
	var cell_px: float = float((s.view as GreyboxBoardView).cell_size)
	var series: Dictionary = {}
	for f in rec.frames:
		for id in f.pics:
			var p: Dictionary = f.pics[id]
			if String(p.kind) == "crane" and bool(p.visible):
				if not series.has(id):
					series[id] = []
				series[id].append({"t": float(f.t), "pos": (p.pos as Vector2) / cell_px})
	var fliers: int = 0
	for id in series:
		var xs: Array = series[id]
		var far: float = 0.0
		for p in xs:
			far = maxf(far, (p.pos as Vector2).distance_to(xs[0].pos))
		if far < 1.5:
			continue
		fliers += 1
		var a: int = 0
		while a < xs.size() - 1 and (xs[a + 1].pos as Vector2).distance_to(xs[a].pos) < 1.0 / cell_px:
			a += 1
		var z: int = xs.size() - 1
		while z > a + 1 and (xs[z].pos as Vector2).distance_to(xs[z - 1].pos) < 1.0 / cell_px:
			z -= 1
		var j: Dictionary = judge(xs.slice(a, z))
		print("IR-386 scene %s: Crane node %s, %d frames, mean %.2f cells/s, min ratio after frame 2 %.2f, frames at speed 0: %d" % [label, str(id), int(j.frames), float(j.mean), float(j.min_ratio), int(j.zero)])
		assert_eq(int(j.zero), 0, "%s: the flying Crane never stands still in the air (%d frames at speed 0)" % [label, int(j.zero)])
		assert_gte(float(j.min_ratio), RATIO_MIN - EPS, "%s: after frame 2 the speed stays at least 50 percent of the mean (min %.2f)" % [label, float(j.min_ratio)])
	assert_gt(fliers, 0, "%s: a flying Crane node was recorded" % label)


## Built scene, read through GreyboxBoardView.flying_crane_positions() (one entry per Crane in the air, take-off order, cell units). Sampled once per frame; a frame where the list length changes
## (a Crane took off or landed, indices shift) is skipped. Per flight index: speed = distance / frame time between consecutive samples.
func test_IR386_scene_crane_plus_crane_on_the_built_board() -> void:
	var R10 := load("res://tests/helpers/round10.gd")
	var s: Dictionary = R10.scene_on(self, CG.three_builder(10).call())
	var board: BoardModel = s.board
	var view: GreyboxBoardView = s.view
	var q: AnimationQueue = s.q
	if not view.has_method("flying_crane_positions"):
		fail_test("GreyboxBoardView.flying_crane_positions() does not exist")
		return
	var old_fps: int = Engine.max_fps
	Engine.max_fps = 60
	var before: Dictionary = BoardSnapshot.piece_grid(board)
	var events: Array[BoardEvent] = R3.swap_move(Vector2i(4, 5), Vector2i(4, 4)).call(board)
	var t0: int = Time.get_ticks_usec()
	q.play(events, before, board)
	var prev: Array = []
	var prev_t: float = 0.0
	var runs: Array[Array] = []   # per flight slot: samples [{t, pos}] in frames with an unchanged list length
	var cur: Array[Array] = []
	var started: bool = false
	while true:
		var t: float = float(Time.get_ticks_usec() - t0) / 1000000.0
		var pos: Array = view.flying_crane_positions()
		if pos.size() != prev.size():
			if cur.size() > 0:
				for k in range(cur.size()):
					if (cur[k] as Array).size() >= 4:
						runs.append(cur[k])
			cur = []
			for k in range(pos.size()):
				cur.append([])
		else:
			for k in range(pos.size()):
				(cur[k] as Array).append({"t": t, "pos": pos[k]})
		prev = pos
		prev_t = t
		if not q.is_playing() or t > 8.0:
			break
		await get_tree().process_frame
	for k in range(cur.size()):
		if (cur[k] as Array).size() >= 4:
			runs.append(cur[k])
	Engine.max_fps = old_fps
	assert_gt(runs.size(), 0, "Crane + Crane: flying Cranes were sampled over several frames")
	for r in runs:
		var j: Dictionary = judge(r)
		print("IR-386 scene Crane + Crane run: %d frames, mean %.2f cells/s, min ratio after frame 2 %.2f, frames at speed 0: %d" % [int(j.frames), float(j.mean), float(j.min_ratio), int(j.zero)])
		assert_eq(int(j.zero), 0, "Crane + Crane: the flying Crane is never at speed 0 mid-flight (%d frames)" % int(j.zero))
		assert_gte(float(j.min_ratio), RATIO_MIN - EPS, "Crane + Crane: after frame 2 the speed stays at least 50 percent of the mean (min %.2f)" % float(j.min_ratio))
