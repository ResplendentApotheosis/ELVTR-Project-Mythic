# Helper for the lantern v2 tests (IR-270 to IR-277): boards with a lantern and a match beside it, plus safe calls to the NEW
# ObstacleTheme / PictureTimeline functions (a missing function fails ONE test with a clear message). Pure logic, no scenes.
# Contract: tests/API_CONTRACT.md section 61. Check: used by tests/theme/test_lantern_v2_ir270.gd and tests/presentation/test_lantern_v2_*.gd.
extends RefCounted

const NA := preload("res://tests/helpers/new_api.gd")
const BB := preload("res://tests/helpers/board_builder.gd")
const OT: String = "res://src/theme/obstacle_theme.gd"
const PT: String = "res://src/presentation/picture_timeline.gd"
const CELL: Rect2 = Rect2(0, 0, 64, 64)
const COLOURS: Array[String] = ["r", "b", "g", "y"]
const STAGES: Array[String] = ["closed", "torn", "open", "lit"]
const FRAME: float = 1.0 / 60.0


## True when ObstacleTheme.lantern_key already has the v2 signature (colour: String, stage: String); the old one took (screen_hp: int, color: String).
static func has_v2_key() -> bool:
	var s: Script = NA.script(OT)
	if s == null:
		return false
	for m in s.get_script_method_list():
		if String(m.name) == "lantern_key":
			var args: Array = m.args
			return args.size() == 2 and int(args[0].type) == TYPE_STRING
	return false


## Calls a static ObstacleTheme / PictureTimeline function; fails the test and returns null when it is missing.
static func call_fn(t: GutTest, path: String, fn: String, args: Array = []) -> Variant:
	if not NA.has_fn(path, fn):
		t.fail_test("missing API: %s.%s (tests/API_CONTRACT.md section 61)" % [path.get_file(), fn])
		return null
	return NA.script(path).callv(fn, args)


static func key(t: GutTest, colour: String, stage: String) -> String:
	if not has_v2_key():
		t.fail_test("missing API: ObstacleTheme.lantern_key(colour: String, stage: String) (tests/API_CONTRACT.md section 61)")
		return "<missing>"
	return String(NA.script(OT).call("lantern_key", colour, stage))


## The picture keys the view draws for an OB08 content entry.
static func keys(t: GutTest, content: Dictionary) -> Array:
	var r: Variant = call_fn(t, OT, "content_keys", [content, CELL])
	return [] if r == null else (r as Array)


## [{"key", "alpha"}] drawn for a lantern (two entries in the blend state, one otherwise).
static func layers(t: GutTest, colour: String, start_hp: int, h: int) -> Array:
	var r: Variant = call_fn(t, OT, "lantern_layers", [colour, start_hp, h])
	return [] if r == null else (r as Array)


static func stage(t: GutTest, start_hp: int, h: int) -> String:
	var r: Variant = call_fn(t, OT, "lantern_stage", [start_hp, h])
	return "<missing>" if r == null else String(r)


## A 9x9 board with one lantern; the palette gives no accidental cascades.
static func board_with(lanterns: Array) -> BoardModel:
	var b: BoardModel = BB.blank()
	b.palette = BB.spread_palette()
	for l in lanterns:   # [x, y, hp, "R"]
		BB.add_lantern(b, int(l[0]), int(l[1]), int(l[2]), String(l[3]))
	return b


## Puts a vertical 3-match of `letter` on column 3 (rows 4 to 6) next to a lantern at (4,4) and (4,5), and swaps it in. Returns the events.
static func match_beside(b: BoardModel, letter: String) -> Array[BoardEvent]:
	b.set_piece(3, 4, "plain", "P1")
	BB.put(b, letter, [[3, 5], [3, 6], [2, 4]])
	return MatchResolver.swap(b, Vector2i(2, 4), Vector2i(3, 4))


## Plays one match beside the lanterns and builds the plan. {"events", "steps", "before_obstacles", "before", "board"}.
static func play(b: BoardModel, letter: String) -> Dictionary:
	var before: Dictionary = BoardSnapshot.piece_grid(b)
	var obstacles: Dictionary = BoardSnapshot.obstacle_grid(b)
	var events: Array[BoardEvent] = match_beside(b, letter)
	var steps: Array[Dictionary] = AnimationSteps.build(events, before, b)
	return {"events": events, "steps": steps, "before": before, "obstacles": obstacles, "board": b}


static func count(events: Array, type: String) -> int:
	var n: int = 0
	for e in events:
		if String(e.type) == type:
			n += 1
	return n


## OB08 pictures drawn at plan time t on `cell` (obstacle pictures + floats): Array of {"key","alpha","scale","where": "obstacle"|"float", ...}.
static func drawn(t: GutTest, steps: Array, tm: float, obstacles: Dictionary, cell: Vector2i) -> Array:
	var out: Array = []
	var a: Variant = call_fn(t, PT, "obstacle_pictures_at", [steps, tm, obstacles])
	for p in (a if a != null else []):
		if (p.cell as Vector2i) == cell and String(p.key).begins_with("OB08"):
			var q: Dictionary = (p as Dictionary).duplicate()
			q["where"] = "obstacle"
			out.append(q)
	var f: Variant = null
	if NA.has_fn(PT, "lantern_floats_at"):
		f = NA.script(PT).call("lantern_floats_at", steps, tm)
	elif not t.has_meta("fl_missing"):
		t.set_meta("fl_missing", true)
		t.fail_test("missing API: PictureTimeline.lantern_floats_at (tests/API_CONTRACT.md section 61.2)")
	for p in (f if f != null else []):
		if (p.cell as Vector2i) == cell:
			var q2: Dictionary = (p as Dictionary).duplicate()
			q2["where"] = "float"
			out.append(q2)
	return out


static func hit_start(steps: Array, cell: Vector2i) -> float:
	var st: Array[float] = AnimationSteps.start_times(_typed(steps))
	for i in range(steps.size()):
		if String(steps[i].type) == "hit" and String(steps[i].get("id", "")) == "OB08" and (steps[i].cell as Vector2i) == cell:
			return st[i] + float(steps[i].get("fade_delay", 0.0))
	return -1.0


static func light_up(steps: Array) -> Dictionary:
	for s in steps:
		if String(s.type) == "light_up" and String(s.get("id", "")) == "OB08":
			return s
	return {}


static func light_up_start(steps: Array) -> float:
	var st: Array[float] = AnimationSteps.start_times(_typed(steps))
	for i in range(steps.size()):
		if String(steps[i].type) == "light_up" and String(steps[i].get("id", "")) == "OB08":
			return st[i]
	return -1.0


static func _typed(steps: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for s in steps:
		out.append(s)
	return out


## The latest end of every step that is not a lantern float, debris or cart roll-off (what the plan length must equal).
static func end_without_float(steps: Array) -> float:
	var st: Array[float] = AnimationSteps.start_times(_typed(steps))
	var latest: float = 0.0
	for i in range(steps.size()):
		var ty: String = String(steps[i].type)
		if ty == "debris" or ty == "cart_roll_off":
			continue
		if ty == "light_up" and String(steps[i].get("id", "")) == "OB08":
			continue
		latest = maxf(latest, st[i] + float(steps[i].get("duration", 0.0)))
	return latest
