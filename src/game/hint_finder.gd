# Finds what the idle hint hand points at (IR-111): a TAP on a special (level 4's tutorial), the level's teaching swap while it
# is still legal, otherwise the best swap found on a COPY of the board. Never changes the real board or its rng.
# Check: run the GUT suite on res://tests/game (test_hint_finder_ir111.gd).
class_name HintFinder
extends RefCounted

const WaterGourd: GDScript = preload("res://src/obstacles/ob17_water_gourd.gd")


## {"kind": "swap"|"tap"|"none", "cells": [...]}. "tap" has one cell: only for a tutorial {"teach": "tap_special"} while that
## cell still holds a special. "swap" has two cells (a finder pick is ordered left/top first). "none" = no legal swap.
static func find(board: BoardModel, level: Dictionary = {}) -> Dictionary:
	var teach: String = ""
	var tutorial: Variant = level.get("tutorial")
	if tutorial is Dictionary:
		var t: Dictionary = tutorial
		teach = str(t.get("teach", ""))
		if teach == "tap_special":
			var tap: Array[Vector2i] = _tap_cell(board, t)
			if not tap.is_empty():
				return {"kind": "tap", "cells": tap}
		var pair: Array[Vector2i] = _hint_cells(t)
		if pair.size() == 2 and not _events_of(board, pair[0], pair[1]).is_empty():
			return {"kind": "swap", "cells": pair}
	var picked: Array[Vector2i] = _best_swap(board, teach)
	if picked.is_empty():
		return {"kind": "none", "cells": [] as Array[Vector2i]}
	return {"kind": "swap", "cells": picked}


## The one hint cell when it still holds a special the player can tap (playable, not under moss); else [].
static func _tap_cell(board: BoardModel, tutorial: Dictionary) -> Array[Vector2i]:
	var cells: Variant = tutorial.get("hint_cells")
	if not cells is Array or (cells as Array).size() != 1 or not (cells as Array)[0] is Array:
		return [] as Array[Vector2i]
	var c: Array = (cells as Array)[0]
	if c.size() != 2:
		return [] as Array[Vector2i]
	var cell: Vector2i = Vector2i(int(c[0]), int(c[1]))
	if not board.in_bounds(cell.x, cell.y) or not board.is_playable(cell.x, cell.y):
		return [] as Array[Vector2i]
	if board.is_locked(cell.x, cell.y) or not board.is_special(cell.x, cell.y):
		return [] as Array[Vector2i]
	return [cell] as Array[Vector2i]


## The best swap by the score below; [] when no swap is legal.
static func _best_swap(board: BoardModel, teach: String) -> Array[Vector2i]:
	var goal_ids: Array[String] = _unfinished_goal_ids(board)
	var has_gourd: bool = _has_gourd(board)
	var drops_matter: bool = goal_ids.has("OB11") and _drop_rows(board).size() > 0   # IR-299: a hatchling goal counts a swap that brings it down
	var best: Array[Vector2i] = []
	var best_score: Array = []
	for y in range(board.height):
		for x in range(board.width):
			var a: Vector2i = Vector2i(x, y)
			for b in [a + Vector2i.RIGHT, a + Vector2i.DOWN]:
				if drops_matter and (board.get_kind(a.x, a.y) == "drop" or (board.in_bounds(b.x, b.y) and board.get_kind(b.x, b.y) == "drop")):
					continue   # never point at the hatchling itself
				var events: Array[BoardEvent] = _events_of(board, a, b)
				if events.is_empty():
					continue
				var score: Array = _score(events, teach, goal_ids, has_gourd)
				if drops_matter:
					score.append(1 if _drop_progress(board, a, b) else 0)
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
	for i in range(mini(a.size(), b.size())):
		if a[i] != b[i]:
			return a[i] > b[i]
	return false


## IR-299: the rows of every drop item (hatchling), sorted.
static func _drop_rows(board: BoardModel) -> Array[int]:
	var rows: Array[int] = []
	for y in range(board.height):
		for x in range(board.width):
			if board.get_drop_item(x, y) != "":
				rows.append(y)
	rows.sort()
	return rows


## True when, after the whole swap resolves on a copy, a drop item is lower than before or was collected.
static func _drop_progress(board: BoardModel, a: Vector2i, b: Vector2i) -> bool:
	var before: Array[int] = _drop_rows(board)
	var copy: BoardModel = board.copy()
	MatchResolver.swap(copy, a, b)
	var after: Array[int] = _drop_rows(copy)
	if after.size() < before.size():
		return true
	for i in range(mini(before.size(), after.size())):
		if after[i] > before[i]:
			return true
	return false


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


## IR-149: which of the two swapped cells the hint hand drags (the MOVER): the piece that forms the taught match at its new
## place, whatever the order of `a` and `b`. When both pieces form a match, or the swap makes no plain match (a special), the right-hand
## piece of a pair or the lower piece of a column moves. Worked out on a COPY of the board; the real board is never touched.
static func mover(board: BoardModel, a: Vector2i, b: Vector2i, level: Dictionary = {}) -> Vector2i:
	var preferred: Vector2i = b if (b.x > a.x or b.y > a.y) else a   # right-hand, or lower
	var matched: Dictionary = {}
	for e in _first_resolve(_events_of(board, a, b)):
		if e.type == "match":
			for c in e.cells:
				matched[c] = true
	var a_forms: bool = matched.has(b)   # the piece from `a` now sits on `b`
	var b_forms: bool = matched.has(a)
	if a_forms and not b_forms:
		return a
	if b_forms and not a_forms:
		return b
	return preferred
