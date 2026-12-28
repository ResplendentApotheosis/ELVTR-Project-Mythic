# Test helper for the P1 specials presentation rules (IR-218 to IR-221, 26 Dec 2026; tests/API_CONTRACT.md section 55): samples what is on screen per frame,
# once from the PLAN (PictureTimeline.all_pictures_at) and once from a REAL GreyboxBoardView (picture_states, ball_states), and answers small questions on it.
# A missing function fails ONE test with a clear message. No sound, no save file (the view is built straight on a board).
# Check: used by tests/presentation/test_crane_stays_ir218.gd, test_orb_fire_ir219.gd, test_orb_combo_glow_ir220.gd, test_made_special_stays_ir221.gd.
extends RefCounted

const NA := preload("res://tests/helpers/new_api.gd")
const R3 := preload("res://tests/helpers/round3.gd")
const PA := preload("res://tests/helpers/picture_api.gd")
const PATH: String = "res://src/presentation/picture_timeline.gd"
const FRAME: float = 1.0 / 60.0
const EPS: float = 0.0005
const GLOW: String = "orb_glow"   # the glow STATE name (IR-219 (1)); the picture file orb_glow.png may arrive later


## True when PictureTimeline has `fn`; otherwise fails the test ONCE and returns false.
static func need_plan(t: GutTest, fn: String) -> bool:
	if NA.has_fn(PATH, fn):
		return true
	t.fail_test("missing API: PictureTimeline.%s (tests/API_CONTRACT.md section 55)" % fn)
	return false


## True when the real view has `fn` (picture_states / ball_states); otherwise fails the test ONCE.
static func need_view(t: GutTest, fn: String) -> bool:
	if NA.has_fn("res://scenes/greybox/greybox_board_view.gd", fn):
		return true
	t.fail_test("missing API: GreyboxBoardView.%s (tests/API_CONTRACT.md section 55)" % fn)
	return false


# ---------------------------------------------------------------- plan frames

## Every 1/60 s from 0 to the plan's end: [{"t": float, "pics": Array[Dictionary]}] from PictureTimeline.all_pictures_at.
static func plan_frames(steps: Array, before: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var end: float = PA.plan_end(steps)
	var k: int = 0
	while float(k) * FRAME <= end + EPS:
		var t: float = float(k) * FRAME
		var pics: Array = NA.script(PATH).call("all_pictures_at", steps, t, before)
		out.append({"t": t, "pics": pics})
		k += 1
	return out


## The pictures of one kind that are really seen: not hidden, alpha and scale above a hair.
static func seen(pics: Array, kind: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for p in pics:
		if String(p.get("kind", "")) != kind:
			continue
		if bool(p.get("hidden", false)) or float(p.get("alpha", 1.0)) < 0.05 or float(p.get("scale", 1.0)) < 0.05 or not bool(p.get("visible", true)):
			continue
		out.append(p)
	return out


## Longest time with NO picture of `kind` between from_t and to_t (frame to the next frame that has one). 0 when never missing.
static func longest_without(frames: Array, kind: String, from_t: float, to_t: float) -> float:
	var worst: float = 0.0
	var empty_since: float = -1.0
	for f in frames:
		var t: float = float(f.t)
		if t < from_t - EPS or t > to_t + EPS:
			continue
		if seen(f.pics, kind).is_empty():
			if empty_since < 0.0:
				empty_since = t
		elif empty_since >= 0.0:
			worst = maxf(worst, t - empty_since)
			empty_since = -1.0
	if empty_since >= 0.0:
		worst = maxf(worst, to_t - empty_since)
	return worst


## Time of the first frame at or after `from_t` in which some picture of `kind` has this layer; INF when none.
static func first_layer(frames: Array, kind: String, layer: String, from_t: float = 0.0) -> float:
	for f in frames:
		if float(f.t) < from_t - EPS:
			continue
		for p in f.pics:
			if String(p.kind) == kind and String(p.get("layer", "")) == layer:
				return float(f.t)
	return INF


## Time of the first frame (after the kind was first seen) in which NO picture of `kind` is seen any more; INF when it stays to the end.
static func gone_at(frames: Array, kind: String) -> float:
	var was: bool = false
	for f in frames:
		var n: int = seen(f.pics, kind).size()
		if n > 0:
			was = true
		elif was:
			return float(f.t)
	return INF


## True when, in every frame from from_t up to (not including) to_t, there is at least one picture of `kind` and all of them are in state GLOW. Returns "" or a message.
static func glow_problem(frames: Array, kind: String, from_t: float, to_t: float) -> String:
	var checked: int = 0
	for f in frames:
		var t: float = float(f.t)
		if t < from_t - EPS or t >= to_t - EPS:
			continue
		var list: Array[Dictionary] = seen(f.pics, kind)
		checked += 1
		if list.is_empty():
			return "t=%.3f: no %s picture on screen" % [t, kind]
		for p in list:
			if String(p.get("state", "")) != GLOW:
				return "t=%.3f: a %s picture is in state '%s', not '%s'" % [t, kind, String(p.get("state", "")), GLOW]
	if checked == 0:
		return "no frame between %.3f and %.3f to check" % [from_t, to_t]
	return ""


## Start time of the n-th step of this type (and fire name); -1.0 when none.
static func step_start(steps: Array, type: String, name: String = "", nth: int = 0) -> float:
	var i: int = PA.step_index(steps, type, name, nth)
	if i < 0:
		return -1.0
	return R3.starts(steps)[i]


## End time of the n-th step of this type; -1.0 when none.
static func step_end(steps: Array, type: String, name: String = "", nth: int = 0) -> float:
	var i: int = PA.step_index(steps, type, name, nth)
	if i < 0:
		return -1.0
	return R3.starts(steps)[i] + float(steps[i].get("duration", 0.0))


## Expected launch order of balls from `origin` to `targets`: nearest first (straight line between cell centres), ties lowest (larger y) then left-most (smaller x).
static func nearest_first(origin: Vector2i, targets: Array) -> Array:
	var list: Array = targets.duplicate()
	list.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		var da: float = Vector2(a - origin).length()
		var db: float = Vector2(b - origin).length()
		if absf(da - db) > 0.0001:
			return da < db
		if a.y != b.y:
			return a.y > b.y
		return a.x < b.x)
	return list


# ---------------------------------------------------------------- real view frames

## Plays `move` on `board` through a real view and queue and records every rendered frame:
## {"frames": [{"t", "pics": view.picture_states(), "balls": view.ball_states()}], "events", "before", "steps"}. Empty when the view lacks the API (the test is failed once).
static func record_view(test: GutTest, board: BoardModel, move: Callable, limit: float = 6.0) -> Dictionary:
	var view: GreyboxBoardView = GreyboxBoardView.new()
	test.add_child_autofree(view)
	view.setup(board)
	if not (need_view(test, "picture_states") and need_view(test, "ball_states")):
		return {}
	var q: AnimationQueue = AnimationQueue.new()
	q.stage = view
	test.add_child_autofree(q)
	var old_fps: int = Engine.max_fps
	Engine.max_fps = 60
	var before: Dictionary = BoardSnapshot.piece_grid(board)
	var events: Array[BoardEvent] = move.call(board)
	var steps: Array[Dictionary] = AnimationSteps.build(events, before, board)
	var frames: Array[Dictionary] = []
	var t0: int = Time.get_ticks_usec()
	q.play(events, before, board)
	var last_t: float = -1.0
	while true:
		var t: float = float(Time.get_ticks_usec() - t0) / 1000000.0
		if t != last_t:
			frames.append({"t": t, "pics": view.picture_states(), "balls": view.ball_states()})
			last_t = t
		if not q.is_playing() or t > limit:
			break
		await test.get_tree().process_frame
	Engine.max_fps = old_fps
	return {"frames": frames, "events": events, "before": before, "steps": steps, "board": board}


## First time a ball is visible in the recorded view frames; INF when none. And the last time one is visible; -1 when none.
static func ball_span(frames: Array) -> Vector2:
	var first: float = INF
	var last: float = -1.0
	for f in frames:
		for b in f.balls:
			if bool(b.get("visible", true)):
				first = minf(first, float(f.t))
				last = maxf(last, float(f.t))
	return Vector2(first, last)
