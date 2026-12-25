# Debug timeline log (animation feedback round 1, section 7). Plays one move on a hand-built board or on level 30 with the real BoardModel,
# MatchResolver and AnimationSteps, then prints EVERY step of the plan: type, start, end, cells, what it waited for and what waits for it.
# Also prints the cause of every Crane take-off and a cell check (how long a cleared cell stays empty, and when a fading sprite shares a cell with a moving piece).
# Usage: "$GODOT_BIN" --headless --path . -s res://tools/timing/timeline_log.gd -- <case|all|list> [seed]   (reads only; no save file, no window, no behaviour change)
# Check: prints one block per case and ends with "TIMELINE LOG DONE".
extends SceneTree

const COLORS: Array[String] = ["R", "Y", "B", "G"]
const CASES: Array[String] = ["rocket_crane_in", "rocket_crane_next", "rocket_firecracker", "orb_hit_rocket", "orb_hit_crane", "firecracker_crane", "merge4", "merge_square", "cascade_merge",
	"multi_hit", "orb_tap", "tail_slam", "plain3", "level30"]
const SAMPLE: float = 0.01
const EMPTY_LIMIT: float = 0.15   # GDD finding: no cell stays empty for more than about 0.15 s

var _out: Array[String] = []
var _view_mode: bool = false   # "view" as an extra argument: also play the move in a real GreyboxBoardView and log what is on screen frame by frame


func _initialize() -> void:   # coroutine
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var want: String = args[0] if not args.is_empty() else "list"
	var seed_value: int = int(args[1]) if args.size() > 1 else 1
	_view_mode = args.has("view")
	await process_frame
	if want == "list":
		print("cases: " + ", ".join(CASES))
		quit(0)
		return
	for id in CASES:
		if want == "all" or want == id:
			await _run_case(id, seed_value)
	print("\n".join(_out))
	print("TIMELINE LOG DONE")
	quit(0)


# ---------------------------------------------------------------- the cases

func _run_case(id: String, seed_value: int) -> void:   # a coroutine: the view mode waits for frames
	if id == "level30":
		await _level30(seed_value)
		return
	var board: BoardModel = _base_board(seed_value)
	var events: Array[BoardEvent] = []
	var title: String = id
	var before: Dictionary = {}
	var pre: BoardModel = null
	match id:
		"rocket_crane_in":
			title = "Finding 2/19: the player swaps a Crane with an R piece; that R completes four in a row (a Rocket is made) while the Crane takes off"
			for x in [1, 2, 4]:
				board.set_piece(x, 6, "plain", "R")
			board.set_piece(0, 6, "plain", "B")
			board.set_piece(3, 6, "crane", "")
			board.set_piece(3, 5, "plain", "R")
			board.goals = ["OB02"]
			board.add_content("OB02", 7, 1, 2)
			before = BoardSnapshot.piece_grid(board)
			pre = board.copy()
			events = MatchResolver.swap(board, Vector2i(3, 5), Vector2i(3, 6))
		"rocket_crane_next":
			title = "Finding 2/19 variant: 4 R pieces make a Rocket, a Crane sits NEXT to the match (not part of it)"
			for x in [1, 2, 4]:
				board.set_piece(x, 6, "plain", "R")
			board.set_piece(3, 5, "plain", "R")
			board.set_piece(3, 6, "plain", "B")
			board.set_piece(3, 7, "crane", "G")
			board.set_piece(0, 6, "plain", "B")
			before = BoardSnapshot.piece_grid(board)
			pre = board.copy()
			events = MatchResolver.swap(board, Vector2i(3, 5), Vector2i(3, 6))
		"rocket_firecracker":
			title = "Finding 4: Rocket + Firecracker swapped, then refill (an Orb sits on the board too)"
			board.set_piece(4, 4, "rocket_row", "R")
			board.set_piece(5, 4, "firecracker", "Y")
			board.set_piece(1, 2, "orb", "")
			before = BoardSnapshot.piece_grid(board)
			pre = board.copy()
			events = MatchResolver.swap(board, Vector2i(4, 4), Vector2i(5, 4))
		"orb_hit_rocket":
			title = "Finding 6/20: a column Rocket is swapped with an R piece that completes five in a row (Jade Orb made at (2,6)); the Rocket then fires up column 2 through the new Orb"
			for x in [0, 1, 3, 4]:
				board.set_piece(x, 6, "plain", "R")
			board.set_piece(2, 6, "rocket_col", "")
			board.set_piece(2, 7, "plain", "R")
			before = BoardSnapshot.piece_grid(board)
			pre = board.copy()
			events = MatchResolver.swap(board, Vector2i(2, 7), Vector2i(2, 6))
		"orb_hit_crane":
			title = "Finding 6/20: a Crane is swapped with an R piece that completes five in a row (Orb at (2,6)); the Crane lands on a random piece (the seed decides where; try seeds 1..40)"
			for x in [0, 1, 3, 4]:
				board.set_piece(x, 6, "plain", "R")
			board.set_piece(2, 6, "crane", "")
			board.set_piece(2, 7, "plain", "R")
			before = BoardSnapshot.piece_grid(board)
			pre = board.copy()
			events = MatchResolver.swap(board, Vector2i(2, 7), Vector2i(2, 6))
		"firecracker_crane":
			title = "Finding 13: a tapped Firecracker's blast crosses a Crane"
			board.set_piece(4, 4, "firecracker", "Y")
			board.set_piece(5, 5, "crane", "G")
			before = BoardSnapshot.piece_grid(board)
			pre = board.copy()
			events = MatchResolver.tap(board, Vector2i(4, 4))
		"merge4":
			title = "Finding 14/17: a plain 4-match (R) that makes a Rocket"
			for x in [1, 2, 4]:
				board.set_piece(x, 6, "plain", "R")
			board.set_piece(3, 5, "plain", "R")
			board.set_piece(3, 6, "plain", "B")
			board.set_piece(0, 6, "plain", "B")
			before = BoardSnapshot.piece_grid(board)
			pre = board.copy()
			events = MatchResolver.swap(board, Vector2i(3, 5), Vector2i(3, 6))
		"merge_square":
			title = "Finding 14/17: four R in a 2x2 square make a Paper Crane"
			for c in [Vector2i(2, 6), Vector2i(3, 6), Vector2i(2, 7)]:
				board.set_piece(c.x, c.y, "plain", "R")
			board.set_piece(3, 7, "plain", "B")
			board.set_piece(4, 7, "plain", "R")
			before = BoardSnapshot.piece_grid(board)
			pre = board.copy()
			events = MatchResolver.swap(board, Vector2i(4, 7), Vector2i(3, 7))
		"cascade_merge":
			title = "Finding 14/17: a vertical 3-match whose fall brings an R into a row of three R (cascade: four in a line makes a Rocket, IR-42)"
			for c in [Vector2i(1, 6), Vector2i(1, 7), Vector2i(0, 8)]:
				board.set_piece(c.x, c.y, "plain", "B")
			for c in [Vector2i(0, 5), Vector2i(2, 5), Vector2i(3, 5), Vector2i(1, 2)]:
				board.set_piece(c.x, c.y, "plain", "R")
			before = BoardSnapshot.piece_grid(board)
			pre = board.copy()
			events = MatchResolver.swap(board, Vector2i(0, 8), Vector2i(1, 8))
		"multi_hit":
			title = "Finding 5/12: a Rocket line (row 6) crosses a pillar (OB06 1x3, hp 3), a cocoon (OB07 hp 3), a lantern (OB08 hp 2) and moss (OB03 hp 2)"
			board.add_content("OB06", 1, 4, 3, 1, 3)
			board.add_content("OB07", 3, 6, 3)
			board.add_content("OB08", 5, 6, 2)
			board.set_overlay(7, 6, "OB03", 2)
			board.set_piece(4, 2, "rocket_row", "R")
			board.set_piece(4, 6, "plain", "R")
			board.goals = ["OB06", "OB07", "OB08"]
			board.set_piece(4, 6, "rocket_row", "R")
			before = BoardSnapshot.piece_grid(board)
			pre = board.copy()
			events = MatchResolver.tap(board, Vector2i(4, 6))
		"orb_tap":
			title = "Finding 16: a tapped Jade Orb fires (most common colour)"
			for p in [Vector2i(0, 0), Vector2i(3, 1), Vector2i(5, 2), Vector2i(7, 3), Vector2i(2, 4), Vector2i(8, 5), Vector2i(6, 7), Vector2i(1, 8)]:
				board.set_piece(p.x, p.y, "plain", "R")
			board.set_piece(4, 4, "orb", "")
			before = BoardSnapshot.piece_grid(board)
			pre = board.copy()
			events = MatchResolver.tap(board, Vector2i(4, 4))
		"tail_slam":
			title = "Finding 10: Tail Slam (3x3) at (4,4)"
			before = BoardSnapshot.piece_grid(board)
			pre = board.copy()
			events = BoosterService.tail_slam(board, Vector2i(4, 4))
		"plain3":
			title = "Reference: a plain 3-match"
			for x in [1, 2]:
				board.set_piece(x, 6, "plain", "R")
			board.set_piece(3, 5, "plain", "R")
			board.set_piece(3, 6, "plain", "B")
			before = BoardSnapshot.piece_grid(board)
			pre = board.copy()
			events = MatchResolver.swap(board, Vector2i(3, 5), Vector2i(3, 6))
	await _report("%s (seed %d)" % [title, seed_value], events, before, board, pre)


## A 9 x 9 board of unique filler pieces (no match anywhere), no auto shuffle. Refills use the four game colours.
func _base_board(seed_value: int) -> BoardModel:
	var board: BoardModel = BoardModel.new(9, 9, seed_value)
	board.auto_shuffle = false
	board.palette = COLORS.duplicate()
	for y in range(9):
		for x in range(9):
			board.set_piece(x, y, "plain", "f%d_%d" % [x, y])   # every filler piece is unique: nothing matches unless a case sets it up
	return board


func _set_row(board: BoardModel, y: int, list: Array) -> void:
	for item in list:
		board.set_piece(int(item[0]), y, String(item[1]), String(item[2]))


# ---------------------------------------------------------------- level 30 (finding 15)

func _level30(seed_value: int) -> void:   # a coroutine
	var level: int = 30
	var path_save: String = "user://zf_timeline_log_save.json"   # a throwaway save, never the real greybox save
	var shown: int = 0
	for run_seed in range(seed_value, seed_value + 40):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path_save))
		var save: SaveService = SaveService.new(path_save, func() -> int: return int(Time.get_unix_time_from_system()))
		save.debug_set({"next_level": level, "coins": 1000, "lives": 5, "booster_tutorial_done": ["hoof_tap", "tail_slam", "peach_toss", "feather_fan"]})
		var session: LevelSession = LevelSession.new(LevelLoader.level_path(level), save)
		session.debug_jump_to_level(level)
		if not session.start({"pre_boosters": []}):
			_out.append("level 30 did not start: %s" % session.last_error)
			return
		var rng: RandomNumberGenerator = RandomNumberGenerator.new()
		rng.seed = run_seed * 1000 + level
		var guard: int = 0
		while session.state == LevelSession.PLAYING and guard < 60:
			guard += 1
			var move: Dictionary = LevelBot.choose_move(session.attempt, rng)
			if move.is_empty():
				break
			var before: Dictionary = BoardSnapshot.piece_grid(session.board())
			var pre: BoardModel = session.board().copy()
			var events: Array[BoardEvent] = session.tap(move.cell) if move.action == "tap" else session.swap(move.from, move.to)
			if events.is_empty():
				break
			var takeoffs: int = 0
			var rockets: int = 0
			for e in events:
				if e.type == "crane_takeoff":
					takeoffs += 1
				elif e.type == "rocket_fire" and String(e.data.get("launch", "")) != "edge":   # the win finale launches from the edge: not a normal move
					rockets += 1
			if takeoffs >= 2 and rockets >= 1 and shown < 2:
				shown += 1
				await _report("Finding 15: level 30, run seed %d, move %d (%s): %d Rockets, %d Crane take-offs" % [run_seed, guard, JSON.stringify(move), rockets, takeoffs], events, before, session.board(), pre)
	if shown == 0:
		_out.append("level 30: no move with two or more Crane take-offs and a Rocket in 40 runs")


# ---------------------------------------------------------------- the report of one move

func _report(title: String, events: Array[BoardEvent], before: Dictionary, board: BoardModel, pre: BoardModel = null) -> void:   # a coroutine
	_out.append("")
	_out.append("=" .repeat(110))
	_out.append("## " + title)
	var counts: Dictionary = {}
	for e in events:
		counts[e.type] = int(counts.get(e.type, 0)) + 1
	_out.append("events (%d): %s" % [events.size(), JSON.stringify(counts)])
	_out.append(_event_line(events))
	var steps: Array[Dictionary] = AnimationSteps.build(events, before, board)
	var starts: Array[float] = AnimationSteps.start_times(steps)
	_out.append("plan: %d steps, total %.3f s, blocking end %.3f s, still_time %.3f s" % [steps.size(), AnimationSteps.total_duration(steps), AnimationSteps._blocking_end(steps), AnimationSteps.still_time(steps)])
	_timeline(steps, starts)
	_first_fall(steps, starts)
	_crane_causes(events)
	_cell_check(steps, starts, before)
	if _view_mode and pre != null:
		await _view_playback(events, before, pre, board)


func _event_line(events: Array[BoardEvent]) -> String:
	var parts: PackedStringArray = []
	for i in range(events.size()):
		var e: BoardEvent = events[i]
		var tag: String = e.type
		if e.type == "clear" or e.type == "match":
			tag += "[%s:%d]" % [e.source if e.type == "clear" else e.color, e.cells.size()]
		elif e.cell != Vector2i(-1, -1):
			tag += "@%d,%d" % [e.cell.x, e.cell.y]
		parts.append(tag)
	return "event order: " + " > ".join(parts)


## Every step: index, type, start, end, blocks?, cells, what it waited for, what waits for it.
func _timeline(steps: Array[Dictionary], starts: Array[float]) -> void:
	var waited: Array[int] = []   # for each step: the step whose end set its start (-1 = time 0, -2 = "at", -3 = "with")
	var latest_end: float = 0.0
	var latest_idx: int = -1
	for i in range(steps.size()):
		var s: Dictionary = steps[i]
		if s.has("at"):
			waited.append(-2)
		elif s.has("with"):
			waited.append(-3)
		else:
			waited.append(latest_idx)
		if s.get("blocks", true):
			var end_b: float = starts[i] + float(s.get("duration", 0.0))
			if end_b >= latest_end:
				latest_end = end_b
				latest_idx = i
		else:
			var end_l: float = starts[i] + float(s.get("lead", 0.0))
			if end_l >= latest_end:
				latest_end = end_l
				latest_idx = i
	var blocked_by: Dictionary = {}   # step -> [steps that waited for it]
	for i in range(steps.size()):
		if waited[i] >= 0:
			var list: Array = blocked_by.get(waited[i], [])
			list.append(i)
			blocked_by[waited[i]] = list
	_out.append("  #   type          start    end    blk  cells / detail                                   waited-for            holds-back")
	for i in range(steps.size()):
		var s: Dictionary = steps[i]
		var d: float = float(s.get("duration", 0.0))
		var wait_text: String = "t=0"
		if waited[i] >= 0:
			wait_text = "end of #%d %s" % [waited[i], _label(steps[waited[i]])]
		elif waited[i] == -2:
			wait_text = "at %.3f" % float(s.at)
		elif waited[i] == -3:
			wait_text = "with #%d +%.3f" % [int(s.with), float(s.get("offset", 0.0))]
		var blk: String = "yes" if s.get("blocks", true) else "no(%.2f)" % float(s.get("lead", 0.0))
		var holds: String = ""
		if blocked_by.has(i):
			holds = "#" + ",#".join((blocked_by[i] as Array).map(func(v: int) -> String: return str(v)))
		_out.append("  %-3d %-13s %6.3f %6.3f  %-7s %-44s %-21s %s" % [i, _label(s), starts[i], starts[i] + d, blk, _cells_text(s), wait_text, holds])


func _label(s: Dictionary) -> String:
	var t: String = String(s.type)
	if s.has("name") and (t == "fire"):
		return String(s.name)
	return t


func _cells_text(s: Dictionary) -> String:
	var t: String = String(s.type)
	var bits: PackedStringArray = []
	if s.has("from") and s.has("to"):
		bits.append("%s>%s" % [_v(s.from), _v(s.to)])
	elif s.has("cell") and s.cell != Vector2i(-1, -1):
		bits.append(_v(s.cell))
	if s.has("cells"):
		var arr: Array = s.cells
		if arr.size() <= 3:
			bits.append(",".join(arr.map(func(c: Vector2i) -> String: return _v(c))))
		else:
			bits.append("%d cells" % arr.size())
	match t:
		"clear":
			var extra: String = ""
			if s.has("glide_to"):
				extra += " glide>%s" % _v(s.glide_to)
			if bool(s.get("skip_pop", false)):
				extra += " skip_pop"
			if (s.get("lifted", []) as Array).size() > 0:
				extra += " lifted%d" % (s.lifted as Array).size()
			if s.has("delays") and not (s.delays as Array).is_empty():
				var mx: float = 0.0
				for v in s.delays:
					mx = maxf(mx, float(v))
				extra += " delay<=%.2f" % mx
			bits.append(extra.strip_edges())
		"fall":
			bits.append("%d moves fall_time %.2f" % [(s.moves as Array).size(), float(s.get("fall_time", 0.0))])
		"spawn":
			var mx2: float = 0.0
			for k in (s.get("cell_delays", {}) as Dictionary):
				mx2 = maxf(mx2, float(s.cell_delays[k]))
			bits.append("%d new fall_time %.2f wait<=%.2f" % [(s.pieces as Array).size(), float(s.get("fall_time", 0.0)), mx2])
		"hit":
			bits.append("%s/%s hp%d" % [String(s.id), String(s.layer), int(s.hp)])
		"special":
			bits.append("%s%s" % [String((s.look as Dictionary).get("kind", "")), " grow" if s.has("grow") else " pop-in"])
		"convert":
			bits.append("%d cells" % (s.cells as Array).size())
		"fire":
			if s.has("blast_at"):
				bits.append("blast_at %.2f" % float(s.blast_at))
			if s.has("target") and s.target is Vector2i and s.target != Vector2i(-1, -1):
				bits.append("target " + _v(s.target))
	return " ".join(bits)


func _v(c: Vector2i) -> String:
	return "(%d,%d)" % [c.x, c.y]


## Q1: what is the last thing before the first fall / spawn starts?
func _first_fall(steps: Array[Dictionary], starts: Array[float]) -> void:
	var first_clear_end: float = -1.0
	var first_clear: int = -1
	for i in range(steps.size()):
		if String(steps[i].type) == "clear" and not bool(steps[i].get("skip_pop", false)):
			first_clear = i
			first_clear_end = starts[i] + float(steps[i].duration)
			break
	for i in range(steps.size()):
		var t: String = String(steps[i].type)
		if t == "fall" or t == "spawn":
			var firsts: float = starts[i]
			var piece_start: float = firsts
			if t == "spawn":
				var mn: float = INF
				for k in (steps[i].get("cell_delays", {}) as Dictionary):
					mn = minf(mn, float(steps[i].cell_delays[k]))
				piece_start = firsts + (mn if mn != INF else 0.0)
			_out.append("FIRST FALL/SPAWN: step #%d %s starts %.3f (first piece moves at %.3f); first clear #%d (the pop) starts %.3f and its steps end %.3f; wait between pop end and first piece moving: %.3f s" % [
				i, t, firsts, piece_start, first_clear, starts[first_clear] if first_clear >= 0 else -1.0, first_clear_end, piece_start - first_clear_end])
			return


# ---------------------------------------------------------------- Crane causes (finding 15, 2, 13)

## For each crane_takeoff: the nearest earlier event that touched its cell and the effect that was running then.
func _crane_causes(events: Array[BoardEvent]) -> void:
	for k in range(events.size()):
		var e: BoardEvent = events[k]
		if e.type != "crane_takeoff":
			continue
		var cell: Vector2i = e.cell
		var cause: String = "tapped or swapped by the player (no earlier event touched this cell)"
		for j in range(k - 1, -1, -1):
			var p: BoardEvent = events[j]
			if p.type == "bump" and p.cell == cell:
				cause = "CRANE BUMP (row 225 / IR-157): the dragged special at %s bumped it" % _v(p.cells[0])
				break
			if p.type == "clear" and p.cells.has(cell):
				var by: String = _context(events, j, cell)
				cause = "clear[%s] listed its cell: %s" % [p.source, by]
				break
			if p.type == "match" and p.cells.has(cell):
				cause = "it is part of a %s match (IR-50: a special in a match is lifted and fires)" % p.color
				break
			if p.type == "orb_fire" and String(p.data.get("converts_to", "")) == "crane" and p.cells.has(cell):
				cause = "Jade Orb at %s converted this piece into a Crane" % _v(p.cell)
				break
			if p.type == "combo" and (p.cells.has(cell) or p.cell == cell):
				cause = "combo %s" % String(p.data.get("name", ""))
				break
		_out.append("CRANE TAKE-OFF at %s (event %d): %s" % [_v(cell), k, cause])


func _context(events: Array[BoardEvent], from_index: int, cell: Vector2i) -> String:
	for j in range(from_index - 1, -1, -1):
		var p: BoardEvent = events[j]
		match p.type:
			"rocket_fire":
				return "Rocket at %s, %s line, its cells include %s (line reach, chain row 04)" % [_v(p.cell), "row" if p.kind == "rocket_row" else "column", _v(cell)] if p.cells.has(cell) else "Rocket at %s (cell not in its line?)" % _v(p.cell)
			"blast":
				return "Firecracker blast at %s (3x3 or 5x5; chain row 04)" % _v(p.cell)
			"orb_fire":
				return "Jade Orb at %s (colour %s)" % [_v(p.cell), p.color]
			"crane_landing":
				return "a Crane landed at %s (landing hit; chain row 04)" % _v(p.cell)
			"crane_takeoff":
				return "the take-off of the Crane at %s covers its own cell" % _v(p.cell)
			"booster":
				return "hero booster %s" % String(p.data.get("name", ""))
			"combo":
				return "combo %s" % String(p.data.get("name", ""))
	return "unknown"


# ---------------------------------------------------------------- empty cells and overlaps (findings 3, 4, 7, 9, 18)

## A small model of what stands where, from the plan only: every piece is a track of moves; a cleared piece stays visible until its pop ends.
## Reports, for every cell that is cleared: how long it is empty before another piece reaches it, and how long a fading sprite shares it
## with a moving piece (centre of the other piece within 0.75 cell). Approximate by design: it follows the plan's times, not the real frames.
func _cell_check(steps: Array[Dictionary], starts: Array[float], before: Dictionary) -> void:
	var tracks: Array[Dictionary] = []   # {x, segs: [{t0, t1, y0, y1}], dies (-1 = stays), cell0, kind}
	var at_cell: Dictionary = {}          # cell -> track index standing there right now (plan order)
	for cell in before:
		tracks.append({"x": (cell as Vector2i).x, "segs": [], "y": float((cell as Vector2i).y), "dies": -1.0, "born": 0.0, "kind": String((before[cell] as Dictionary).get("kind", ""))})
		at_cell[cell] = tracks.size() - 1
	var vacated: Array[Dictionary] = []   # {cell, t_gone (sprite gone), t_start (clear start)}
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
					var gone: float = t0 + dl + (float(s.duration) if s.has("glide_to") else pop)
					tracks[at_cell[c]]["dies"] = gone
					at_cell.erase(c)
					vacated.append({"cell": c, "gone": gone, "start": t0, "glide": s.has("glide_to")})
			"fire":
				var nm: String = String(s.get("name", ""))
				var cell2: Vector2i = s.get("cell", Vector2i(-1, -1))
				if (nm == "crane_takeoff") and at_cell.has(s.get("from", cell2)):
					var f: Vector2i = s.get("from", cell2)
					tracks[at_cell[f]]["dies"] = t0
					at_cell.erase(f)
					vacated.append({"cell": f, "gone": t0, "start": t0})
			"special":
				var cell3: Vector2i = s.cell
				if at_cell.has(cell3):
					tracks[at_cell[cell3]]["dies"] = t0
				tracks.append({"x": cell3.x, "segs": [], "y": float(cell3.y), "dies": -1.0, "born": t0, "kind": "special"})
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
					(tracks[m[0]]["segs"] as Array).append({"t0": m[3], "t1": m[4], "y0": float((m[1] as Vector2i).y), "y1": float((m[2] as Vector2i).y)})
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
					tracks.append({"x": c2.x, "segs": [{"t0": t0 + delay2, "t1": t0 + delay2 + ft2, "y0": float(c2.y - r), "y1": float(c2.y)}], "y": float(c2.y - r), "dies": -1.0, "born": t0 + delay2, "kind": "new"})
					at_cell[c2] = tracks.size() - 1
	var total: float = AnimationSteps.total_duration(steps)
	var worst_empty: float = 0.0
	var worst_cell: Vector2i = Vector2i(-1, -1)
	var empties: int = 0
	var worst_overlap: float = 0.0
	var overlap_cell: Vector2i = Vector2i(-1, -1)
	var overlaps: int = 0
	var long_empties: PackedStringArray = []
	for v in vacated:
		var c3: Vector2i = v.cell
		var empty_since: float = -1.0
		var empty_for: float = 0.0
		var share_for: float = 0.0
		var t: float = float(v.gone)
		var arrived: float = -1.0
		while t <= total + 0.5:
			var occ: bool = false
			for tr in tracks:
				if int(tr.x) != c3.x or float(tr.born) > t or (float(tr.dies) >= 0.0 and float(tr.dies) <= t):
					continue
				if absf(_y_at(tr, t) - float(c3.y)) <= 0.5:
					occ = true
					break
			if occ:
				arrived = t
				break
			t += SAMPLE
		empty_for = (arrived - float(v.gone)) if arrived >= 0.0 else (total - float(v.gone))
		if empty_for > 0.02:
			empties += 1
			if empty_for > worst_empty:
				worst_empty = empty_for
				worst_cell = c3
			if empty_for > EMPTY_LIMIT:
				long_empties.append("%s %.2f s%s" % [_v(c3), empty_for, "" if arrived >= 0.0 else " (never refilled in the plan)"])
		# a fading sprite shares the cell with a moving piece (not the fading piece itself)
		var tt: float = float(v.start)
		while tt < float(v.gone):
			for tr in tracks:
				if int(tr.x) != c3.x or float(tr.born) > tt or (float(tr.dies) >= 0.0 and float(tr.dies) <= tt) or (tr.segs as Array).is_empty():
					continue
				if absf(float(tr.dies) - float(v.gone)) < 0.0005 and absf(_y_at(tr, float(v.start)) - float(c3.y)) < 0.05:
					continue   # that is the fading piece itself
				if absf(_y_at(tr, tt) - float(c3.y)) <= 0.75 and _moving(tr, tt):
					share_for += SAMPLE
					break
			tt += SAMPLE
		if share_for > 0.03:
			overlaps += 1
			if share_for > worst_overlap:
				worst_overlap = share_for
				overlap_cell = c3
	_out.append("CELL CHECK (from the plan): %d cleared cells; %d empty for more than 0.02 s, worst %.3f s at %s; %d over %.2f s: %s" % [
		vacated.size(), empties, worst_empty, _v(worst_cell), long_empties.size(), EMPTY_LIMIT, ", ".join(long_empties.slice(0, 8))])
	_out.append("OVERLAP CHECK (from the plan): %d cells where a fading sprite shares the cell with a moving piece for more than 0.03 s, worst %.3f s at %s" % [overlaps, worst_overlap, _v(overlap_cell)])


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


# ---------------------------------------------------------------- the real view, frame by frame ("view" mode)

## Plays the move through the real AnimationQueue and GreyboxBoardView (no window needed; real time) and samples every frame: each picture's cell, scale and
## alpha. Prints (a) every picture that DISAPPEARED while still full size and opaque (a hard vanish: queue_free with no fade),
## (b) Crane screen time (when no Crane picture, ghost or flyer is on screen between its first and last sighting),
## (c) double occupancy (two visible pictures on one cell, one of them fading), (d) cells empty for more than 0.15 s that are filled again, (e) the slowest frame.
func _view_playback(events: Array[BoardEvent], before: Dictionary, pre: BoardModel, board: BoardModel) -> void:
	var view: GreyboxBoardView = GreyboxBoardView.new()
	view.cell_size = 60.0
	root.add_child(view)
	await process_frame   # _ready (the layers) runs once the node is in the tree
	view.setup(pre)
	var queue: AnimationQueue = AnimationQueue.new()
	queue.stage = view
	root.add_child(queue)
	await process_frame
	var seen: Dictionary = {}       # instance id -> {kind, first, last, last_scale, last_alpha, last_cell, hard}
	var crane_log: Array[Vector2] = []   # (t, 1 or 0): is any Crane picture on screen
	var empty_since: Dictionary = {}     # cell -> t it became empty (it held a picture before)
	var had: Dictionary = {}             # cell -> true once a picture stood there
	var empties: Array[String] = []
	var double_cells: Dictionary = {}    # cell -> seconds of double occupancy
	var t0: int = Time.get_ticks_msec()
	var last_ms: int = t0
	var worst_frame: float = 0.0
	var frames: int = 0
	queue.play(events, before, board)
	var crane_seen_ever: bool = false
	var crane_on_prev: bool = false
	var crane_gaps: Array[String] = []
	var gap_start: float = -1.0
	var crane_trace: Array[String] = []
	var last_crane_state: String = ""
	var prev_t: float = 0.0
	while queue.is_playing() or frames < 3:
		await process_frame
		frames += 1
		var now: int = Time.get_ticks_msec()
		var t: float = float(now - t0) / 1000.0
		var dt: float = float(now - last_ms) / 1000.0
		worst_frame = maxf(worst_frame, dt)
		last_ms = now
		var alive: Dictionary = {}
		var occupancy: Dictionary = {}   # cell -> [ids that are visible, opaque enough and centred in it]
		var crane_now: bool = false
		for n in view.picture_nodes():
			var tile: GreyboxPieceTile = n as GreyboxPieceTile
			if tile == null:
				continue
			var id: int = tile.get_instance_id()
			alive[id] = true
			var kind: String = String(tile.look.get("kind", ""))
			var alpha: float = tile.modulate.a * (1.0 if tile.visible else 0.0)
			var cell: Vector2i = Vector2i(roundi(tile.position.x / view.cell_size - 0.5), roundi(tile.position.y / view.cell_size - 0.5))
			var rec: Dictionary = seen.get(id, {"kind": kind, "first": t, "hard": false, "cell0": cell})
			rec["last"] = t
			rec["scale"] = tile.scale.x
			rec["alpha"] = alpha
			rec["cell"] = cell
			rec["visible"] = tile.visible
			seen[id] = rec
			if kind == "crane":
				var state: String = "%s %s a%.1f s%.2f%s" % [_v(cell), "on" if tile.visible else "HIDDEN", tile.modulate.a, tile.scale.x, " (ghost layer)" if tile.get_parent() != null and String(tile.get_parent().name) == "WaitingSpecials" else ""]
				if state != last_crane_state:
					crane_trace.append("%.2f s: %s" % [t, state])
					last_crane_state = state
			if kind == "crane" and alpha > 0.3:
				crane_now = true
			if alpha > 0.3 and tile.scale.x > 0.25:
				var list: Array = occupancy.get(cell, [])
				list.append(id)
				occupancy[cell] = list
		if not view.get("_flyers").is_empty():
			crane_now = true
		# pictures that were seen last frame and are gone now: faded (scale or alpha small) or a hard vanish?
		for id in seen:
			var rec2: Dictionary = seen[id]
			if not alive.has(id) and not bool(rec2.get("done", false)):
				rec2["done"] = true
				if float(rec2.scale) > 0.5 and float(rec2.alpha) > 0.6 and bool(rec2.visible):
					rec2["hard"] = true
					rec2["gone_at"] = t
		for cell in occupancy:
			had[cell] = true
			if empty_since.has(cell):
				var gap: float = t - float(empty_since[cell])
				if gap > EMPTY_LIMIT:
					empties.append("%s empty %.2f s (%.2f to %.2f)" % [_v(cell), gap, float(empty_since[cell]), t])
				empty_since.erase(cell)
			if (occupancy[cell] as Array).size() >= 2:
				double_cells[cell] = float(double_cells.get(cell, 0.0)) + dt
		for cell in had:
			if not occupancy.has(cell) and not empty_since.has(cell):
				empty_since[cell] = t
		if crane_now:
			crane_seen_ever = true
		if crane_seen_ever and not crane_now and gap_start < 0.0:
			gap_start = t
		if crane_now and gap_start >= 0.0:
			crane_gaps.append("no Crane on screen from %.2f to %.2f s (%.2f s)" % [gap_start, t, t - gap_start])
			gap_start = -1.0
		prev_t = t
		if t > 12.0:
			break
	_out.append("VIEW PLAYBACK (real GreyboxBoardView, %d frames, move took %.2f s, slowest frame %.0f ms):" % [frames, prev_t, worst_frame * 1000.0])
	var hard: Array[String] = []
	for id in seen:
		var rec3: Dictionary = seen[id]
		if bool(rec3.get("hard", false)):
			hard.append("%s at %.2f s on %s (full size, opaque the frame before)" % [String(rec3.kind), float(rec3.gone_at), _v(rec3.cell)])
	_out.append("  hard vanishes (picture freed while still full size and opaque): %d%s" % [hard.size(), (": " + "; ".join(hard.slice(0, 12))) if not hard.is_empty() else ""])
	_out.append("  Crane gaps (a Crane was on screen, then not, then again): %s" % ("; ".join(crane_gaps) if not crane_gaps.is_empty() else "none"))
	if not crane_trace.is_empty():
		_out.append("  Crane picture trace (changes only): " + " | ".join(crane_trace.slice(0, 14)))
	var doubles: Array[String] = []
	for c in double_cells:
		if float(double_cells[c]) > 0.03:
			doubles.append("%s %.2f s" % [_v(c), float(double_cells[c])])
	_out.append("  two visible pictures on one cell for more than 0.03 s: %d %s" % [doubles.size(), ", ".join(doubles.slice(0, 10))])
	_out.append("  cells that stood empty for more than %.2f s and were filled again: %d %s" % [EMPTY_LIMIT, empties.size(), "; ".join(empties.slice(0, 10))])
	view.queue_free()
	queue.queue_free()
	await process_frame
