# Frame-time gate helper for IR-245, IR-246, IR-247 (28 Dec 2026): plays one input of the owner's playtest list (a level, the moves left, what kind of move) on a real board view and queue
# in the headless run, records every drawn frame (its time, and whether any picture moved since the last one), and reports the longest gap between two frames while pieces move.
# Pure parts (worst_gap, judder_run, gate_complete) are plain functions so they can be tested alone. Check: run res://tests/zz_frame_gate/test_frame_time_ir246.gd.
extends RefCounted

const R10 := preload("res://tests/helpers/round10.gd")
const LIMIT: float = 0.130   # IR-246: a gap of 130 ms or more while something moves fails
const JUDDER_BEATS: int = 3   # IR-246 / IR-245: 3 or more beats of "changed, then not changed" in a row is a judder
const SAVE_PATH: String = "user://zf_frame_gate_save.json"
const FINALE_LEVELS: Array[int] = [1, 2, 3, 9, 12, 14, 23, 24, 28, 29, 35, 38]
## [level, moves left, kind]. Kinds: cascade, debris, crane_fill, rocket_sideways.
const PLAY_INPUTS: Array = [[2, 6, "cascade"], [10, 29, "cascade"], [14, 12, "cascade"], [15, 24, "cascade"], [16, 26, "debris"], [20, 8, "cascade"], [22, 24, "crane_fill"], [34, 22, "cascade"], [36, 14, "cascade"], [39, 5, "rocket_sideways"]]
const JUDDER_INPUTS: Array = ["F38", "L14@12", "L15@24", "L16@26"]   # IR-246: these must also not redraw only every second frame


# ---------------------------------------------------------------- pure parts

## frames: Array of {"t": seconds, "moving": bool (some picture changed since the previous frame), "what": String}. Returns {"max": longest gap, "at": index of the later frame, "what": ...}.
## A gap counts when the frame that ends it shows something moved (a freeze while pieces move ends in a frame where they jumped; a still board gap is not counted).
static func worst_gap(frames: Array) -> Dictionary:
	var best: Dictionary = {"max": 0.0, "at": -1, "what": ""}
	for i in range(1, frames.size()):
		var gap: float = float(frames[i].t) - float(frames[i - 1].t)
		if not bool(frames[i].get("moving", false)):
			continue
		if gap > float(best.max):
			best = {"max": gap, "at": i, "what": String(frames[i].get("what", ""))}
	return best


## True when the gap of the list is at 130 ms or more (exactly 130 ms fails).
static func fails(frames: Array) -> bool:
	return float(worst_gap(frames).max) >= LIMIT - 0.0000001


## The longest run of beats (a frame where the board changed followed by a frame where it did not, both while a move plays) in a row.
static func judder_run(frames: Array) -> int:
	var best: int = 0
	var run: int = 0
	var i: int = 1
	while i + 1 < frames.size():
		if bool(frames[i].get("moving", false)) and not bool(frames[i + 1].get("moving", true)) and bool(frames[i].get("playing", true)) and bool(frames[i + 1].get("playing", true)):
			run += 1
			best = maxi(best, run)
			i += 2
		else:
			if not bool(frames[i].get("moving", false)) or bool(frames[i + 1].get("moving", false)):
				run = 0
			i += 1
	return best


## IR-247 (3): the gate's list holds the level 22 @24 Crane fill and the level 39 @5 sideways Rocket.
static func gate_complete(play_inputs: Array) -> bool:
	var has22: bool = false
	var has39: bool = false
	for p in play_inputs:
		if int(p[0]) == 22 and int(p[1]) == 24:
			has22 = true
		if int(p[0]) == 39 and int(p[1]) == 5:
			has39 = true
	return has22 and has39


# ---------------------------------------------------------------- sessions

static func new_session(level: int, seed_value: int, debug_moves: int = 0) -> LevelSession:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	var save: SaveService = SaveService.new(SAVE_PATH, func() -> int: return 1000000)
	save.debug_set({"next_level": level, "coins": 1000, "lives": 5, "booster_tutorial_done": ["hoof_tap", "tail_slam", "peach_toss", "feather_fan"]})
	var session: LevelSession = LevelSession.new(LevelLoader.level_path(level), save)
	session.debug_jump_to_level(level)
	if debug_moves > 0:
		session.set_debug_moves(debug_moves)
	if not session.start({"pre_boosters": [], "seed": seed_value * 7919 + level}):
		return null
	return session


## Plays the bot on `level` until it wins; returns {"seed", "moves": Array of move dictionaries, "debug_moves", "left"} (left = leftover moves, the finale's Rockets) or {}.
static func find_win(level: int, max_seeds: int = 6, max_moves: int = 90) -> Dictionary:
	for extra in [0, 60]:
		for seed_value in range(1, max_seeds + 1):
			var session: LevelSession = new_session(level, seed_value, extra)
			if session == null:
				return {}
			var rng: RandomNumberGenerator = RandomNumberGenerator.new()
			rng.seed = seed_value * 1000 + level
			var played: Array[Dictionary] = []
			while session.state == LevelSession.PLAYING and played.size() < max_moves:
				var move: Dictionary = LevelBot.choose_move(session.attempt, rng)
				if move.is_empty():
					break
				var events: Array[BoardEvent] = session.tap(move.cell) if move.action == "tap" else session.swap(move.from, move.to)
				if events.is_empty():
					break
				played.append(move)
			if session.state == LevelSession.WON and session.finale_rockets >= 2:
				return {"seed": seed_value, "moves": played, "debug_moves": extra, "left": session.finale_rockets}
	return {}


## A session that has replayed all but the last move of `win` (logic only); the next move is the winning one.
static func session_before_win(level: int, win: Dictionary) -> LevelSession:
	var session: LevelSession = new_session(level, int(win.seed), int(win.debug_moves))
	var moves: Array = win.moves
	for k in range(moves.size() - 1):
		var m: Dictionary = moves[k]
		if m.action == "tap":
			session.tap(m.cell)
		else:
			session.swap(m.from, m.to)
	return session


## Picks the first move for a play input and returns {"move": Dictionary} ready for `play`, or {} when the board cannot give that move. The session starts with `moves_left` moves.
static func prepare_play(level: int, moves_left: int, kind: String, seed_value: int = 1) -> Dictionary:
	var session: LevelSession = new_session(level, seed_value, moves_left)
	if session == null:
		return {}
	var board: BoardModel = session.board()
	if kind == "crane_fill":
		var cells: Array[Vector2i] = _free_pair(board)
		if cells.is_empty():
			return {}
		board.set_piece(cells[0].x, cells[0].y, "orb", "")
		board.set_piece(cells[1].x, cells[1].y, "crane", "")
		return {"session": session, "move": {"action": "swap", "from": cells[0], "to": cells[1]}}
	if kind == "rocket_sideways":
		var c: Vector2i = _free_cell(board)
		if c == Vector2i(-1, -1):
			return {}
		board.set_piece(c.x, c.y, "rocket_row", "")
		return {"session": session, "move": {"action": "tap", "cell": c}}
	var best: Dictionary = {}
	var best_score: int = -1
	var scratch: BoardModel = board.copy()
	for move in LevelBot._candidates(board, scratch):
		var copy: BoardModel = board.copy()
		var ev: Array[BoardEvent] = MatchResolver.tap(copy, move.cell) if move.action == "tap" else MatchResolver.swap(copy, move.from, move.to)
		var score: int = 0
		for e in ev:
			if kind == "debris":
				score += 10 if e.type == "obstacle_cleared" else (1 if e.type == "hit" else 0)
			else:
				score += 1 if e.type == "clear" else 0
		if score > best_score:
			best_score = score
			best = move
	if best.is_empty():
		return {}
	return {"session": session, "move": best}


static func _free_cell(board: BoardModel) -> Vector2i:
	for y in [4, 3, 5, 2, 6, 1, 7]:
		for x in [4, 3, 5, 2, 6]:
			if board.is_playable(x, y) and board.content_id(x, y) == "" and board.has_item(x, y) and not board.is_locked(x, y):
				return Vector2i(x, y)
	return Vector2i(-1, -1)


static func _free_pair(board: BoardModel) -> Array[Vector2i]:
	for y in [4, 3, 5, 2, 6, 1, 7]:
		for x in [3, 2, 4, 1, 5]:
			var a: Vector2i = Vector2i(x, y)
			var b: Vector2i = Vector2i(x + 1, y)
			var ok: bool = true
			for c in [a, b]:
				if not (board.is_playable(c.x, c.y) and board.content_id(c.x, c.y) == "" and board.has_item(c.x, c.y) and not board.is_locked(c.x, c.y)):
					ok = false
			if ok:
				return [a, b]
	return []


# ---------------------------------------------------------------- playing and recording

## Plays `move` of `session` through a real board view and queue and records every frame. Returns {"frames", "events", "max", "what", "judder", "steps_total"}.
## The step named in "what" is the plan step running in the frame that ended the longest gap.
static func play(test: GutTest, session: LevelSession, move: Dictionary, limit: float = 9.0) -> Dictionary:
	var board: BoardModel = session.board()
	var s: Dictionary = R10.scene_on(test, board)
	var view: GreyboxBoardView = s.view
	var q: AnimationQueue = s.q
	var old_fps: int = Engine.max_fps
	Engine.max_fps = 60
	var before: Dictionary = BoardSnapshot.piece_grid(board)
	var events: Array[BoardEvent] = session.tap(move.cell) if move.action == "tap" else session.swap(move.from, move.to)
	var frames: Array[Dictionary] = []
	var t0: int = Time.get_ticks_usec()
	q.play(events, before, board)
	var prev: Dictionary = R10._snapshot(view)
	var starts: Array[float] = []
	var starts_for: int = -1
	while true:
		await test.get_tree().process_frame
		var t: float = float(Time.get_ticks_usec() - t0) / 1000000.0
		var now: Dictionary = R10._snapshot(view)
		var dying: Dictionary = R10._snapshot(view, R10.DYING_GROUP)
		var moving: bool = not dying.is_empty() or _changed(prev, now)
		prev = now
		if starts_for != q.current_plan.size() and not q.current_plan.is_empty():
			starts = AnimationSteps.start_times(q.current_plan)
			starts_for = q.current_plan.size()
		frames.append({"t": t, "moving": moving, "playing": q.is_playing(), "what": _step_at(q.current_plan, starts, t)})
		if not q.is_playing() or t > limit:
			break
	Engine.max_fps = old_fps
	var w: Dictionary = worst_gap(frames)
	return {"frames": frames, "events": events, "max": float(w.max), "what": String(w.what), "judder": judder_run(frames), "steps_total": AnimationSteps.total_duration(q.current_plan)}


static func _changed(a: Dictionary, b: Dictionary) -> bool:
	if a.size() != b.size():
		return true
	for id in b:
		if not a.has(id):
			return true
		var p: Dictionary = a[id]
		var n: Dictionary = b[id]
		if (p.pos as Vector2) != (n.pos as Vector2) or absf(float(p.scale) - float(n.scale)) > 0.0001 or absf(float(p.alpha) - float(n.alpha)) > 0.0001:
			return true
	return false


static func _step_at(plan: Array[Dictionary], starts: Array[float], t: float) -> String:
	var found: String = ""
	for i in range(mini(plan.size(), starts.size())):
		if starts[i] <= t and t < starts[i] + float(plan[i].get("duration", 0.0)):
			found = String(plan[i].type)
	return found
