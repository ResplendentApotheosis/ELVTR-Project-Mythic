# Finds the swap the idle hint hand points at (IR-111). Uses the level's teaching swap while it is still legal,
# otherwise tries every swap on a COPY of the board and picks the best one. Never changes the real board or its rng.
# Check: run the GUT suite on res://tests/game (test_hint_finder_ir111.gd).
class_name HintFinder
extends RefCounted

const WaterGourd: GDScript = preload("res://src/obstacles/ob17_water_gourd.gd")


## The two cells to point at, or [] when no swap is legal. A finder pick is ordered left/top first.
static func find(board: BoardModel, level: Dictionary = {}) -> Array[Vector2i]:
	var teach: String = ""
	var tutorial: Variant = level.get("tutorial")
	if tutorial is Dictionary:
		var t: Dictionary = tutorial
		teach = str(t.get("teach", ""))
		var pair: Array[Vector2i] = _hint_cells(t)
		if pair.size() == 2 and not _events_of(board, pair[0], pair[1]).is_empty():
			return pair
	var goal_ids: Array[String] = _unfinished_goal_ids(board)
	var has_gourd: bool = _has_gourd(board)
	var best: Array[Vector2i] = []
	var best_score: Array = []
	for y in range(board.height):
		for x in range(board.width):
			var a: Vector2i = Vector2i(x, y)
			for b in [a + Vector2i.RIGHT, a + Vector2i.DOWN]:
				var events: Array[BoardEvent] = _events_of(board, a, b)
				if events.is_empty():
					continue
				var score: Array = _score(events, teach, goal_ids, has_gourd)
				if best.is_empty() or _better(score, best_score):
					best = [a, b] as Array[Vector2i]
					best_score = score
	return best


# Score = [taught flag, goal hits]; the scan order already gives top-most, then left-most, so a tie keeps the first.
static func _score(events: Array[BoardEvent], teach: String, goal_ids: Array[String], has_gourd: bool) -> Array:
	var first: Array[BoardEvent] = _first_resolve(events)
	var hit_keys: Dictionary = {}
	var taught: bool = false
	for e in first:
		match e.type:
			"hit", "obstacle_cleared":
				var id: String = String(e.data.get("id", ""))
				if goal_ids.has(id):
					hit_keys["%s@%s" % [id, e.cell]] = true
			"dew_given":
				if goal_ids.has("OB04"):
					hit_keys["dew@%s" % e.cell] = true
	if teach != "":
		taught = _teaches(first, teach, has_gourd)
	return [1 if taught else 0, hit_keys.size()]


static func _better(a: Array, b: Array) -> bool:
	if a[0] != b[0]:
		return a[0] > b[0]
	return a[1] > b[1]


## True when the first resolve shows the thing the level teaches.
static func _teaches(events: Array[BoardEvent], teach: String, has_gourd: bool) -> bool:
	match teach:
		"match":
			for e in events:
				if (e.type == "hit" or e.type == "obstacle_cleared") and String(e.data.get("id", "")) == "OB02":
					return true
			return false
		"rocket":
			if has_gourd:
				return _count(events, "gourd_opened") > 0
			return _count(events, "rocket_fire") > 0 or _made(events, ["rocket_row", "rocket_col"])
		"crane":
			return _count(events, "crane_takeoff") > 0 or _made(events, ["crane"])
		"firecracker":
			return _count(events, "blast") > 0 or _made(events, ["firecracker"])
		"orb":
			return _count(events, "orb_fire") > 0 or _made(events, ["orb"])
		"rocket_rocket", "rocket_firecracker":
			for e in events:
				if e.type == "combo" and String(e.data.get("name", "")) == teach:
					return true
	return false


static func _count(events: Array[BoardEvent], type: String) -> int:
	var n: int = 0
	for e in events:
		if e.type == type:
			n += 1
	return n


static func _made(events: Array[BoardEvent], kinds: Array[String]) -> bool:
	for e in events:
		if e.type == "special_created" and kinds.has(e.kind):
			return true
	return false


## The events up to the first fall: the swap's first resolve (cascades after it are left out).
static func _first_resolve(events: Array[BoardEvent]) -> Array[BoardEvent]:
	var out: Array[BoardEvent] = []
	for e in events:
		if e.type == "fall":
			break
		out.append(e)
	return out


## The swap's events on a copy of the board; [] when the resolver refuses it (or the cells can't be swapped).
static func _events_of(board: BoardModel, a: Vector2i, b: Vector2i) -> Array[BoardEvent]:
	if absi(a.x - b.x) + absi(a.y - b.y) != 1:
		return []
	if not board.has_item(a.x, a.y) or not board.has_item(b.x, b.y) or board.is_locked(a.x, a.y) or board.is_locked(b.x, b.y):
		return []
	var copy: BoardModel = board.copy()
	var events: Array[BoardEvent] = MatchResolver.swap(copy, a, b)
	if events.is_empty() or events[0].type == "invalid_swap":
		return []
	return events


static func _hint_cells(tutorial: Dictionary) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var cells: Variant = tutorial.get("hint_cells")
	if not cells is Array or (cells as Array).size() != 2:
		return out
	for c in cells:
		if not c is Array or (c as Array).size() != 2:
			return [] as Array[Vector2i]
		out.append(Vector2i(int(c[0]), int(c[1])))
	return out


static func _unfinished_goal_ids(board: BoardModel) -> Array[String]:
	var out: Array[String] = []
	var tracker: GoalTracker = board.goal_tracker
	if tracker == null:
		return out
	for i in range(tracker.goal_count()):
		if not tracker.is_goal_done(i):
			out.append(tracker.goal_id(i))
	return out


static func _has_gourd(board: BoardModel) -> bool:
	for c in board.all_contents():
		if c.id == WaterGourd.WATER_GOURD_ID:
			return true
	return false
