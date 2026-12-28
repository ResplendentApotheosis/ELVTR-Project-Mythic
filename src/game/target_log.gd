# Writes one "TARGET ..." log line for every special that fires (IR-192, owner round 10 item 6). A LOG ONLY: it reads the
# events and the board after the move and never changes either,.
# Check: run res://tests/game/test_target_log_ir192.gd. Level 11 report: tools/timing/target_report.gd.
class_name TargetLog
extends RefCounted

const TOP_ROWS: int = 3   # "top" = rows 0 to 2
const CHUNK_CHARS: int = 3500   # under Android's log line limit (about 4000)


## The log lines for the fires in `events`. `board` is the board AFTER the move (read only).
static func lines_for(board: BoardModel, events: Array[BoardEvent], level_id: int, move_no: int) -> Array[String]:
	var records: Array[Dictionary] = []
	var converting: bool = false   # inside an Orb + special conversion (IR-25)
	for e in events:
		match e.type:
			"combo":
				converting = String(e.data.get("name", "")).begins_with("orb_") and String(e.data.get("name", "")) != "orb_orb"
			"rocket_fire":
				var kind: String = e.kind
				var rule: String = "player"
				if e.data.has("launch"):
					kind = "finale_rocket"
					rule = "IR-16 draw"
				elif converting:
					kind = "orb_converted"
					rule = "IR-24 draw"
				records.append(_record(kind, e.cell, e.cells, rule))
			"blast":
				if converting:
					records.append(_record("orb_converted", e.cell, e.cells, "IR-25 conversion"))
				else:
					records.append(_record("firecracker", e.cell, e.cells, "player"))
			"orb_fire":
				records.append(_record("orb_tap", e.cell, e.cells, "player"))
			"crane_target":
				var rec: Dictionary = _record("orb_converted" if converting else "crane", Vector2i(-1, -1), [e.cell] as Array[Vector2i], "IR-49")
				rec["target"] = e.cell
				rec["aim"] = e.data
				records.append(rec)
			"crane_takeoff":
				if not records.is_empty() and records.back().has("target"):
					records.back()["from"] = e.cell
			"hit":
				if not records.is_empty():
					var last: Dictionary = records.back()
					if (last.area as Array).has(e.cell) and board.goals.has(String(e.data.get("id", ""))) and not (last.hit_cells as Dictionary).has(e.cell):
						last.hit_cells[e.cell] = true
	var out: Array[String] = []
	var left_top: int = _goals_left_top(board)
	for rec in records:
		out.append(_format(board, rec, level_id, move_no, left_top))
	return out


## Prints the lines and returns them. Speed: every print call is slow (about 15 ms each on a console), so the lines go out in a few
## joined blocks of at most CHUNK_CHARS characters (whole lines only); the text is the same, one line per line.
static func write(board: BoardModel, events: Array[BoardEvent], level_id: int, move_no: int) -> Array[String]:
	var lines: Array[String] = lines_for(board, events, level_id, move_no)
	var block: PackedStringArray = PackedStringArray()
	var size: int = 0
	for l in lines:
		if size > 0 and size + l.length() > CHUNK_CHARS:
			print("\n".join(block))
			block = PackedStringArray()
			size = 0
		block.append(l)
		size += l.length() + 1
	if not block.is_empty():
		print("\n".join(block))
	return lines


## How many lines have goal_hits_top3 above 0.
static func top_reach(lines: Array) -> int:
	var n: int = 0
	for l in lines:
		if _field(String(l), "goal_hits_top3") > 0:
			n += 1
	return n


## "<k> of <n> specials reached a top-row goal obstacle" for a list of lines.
static func report(lines: Array) -> String:
	return "%d of %d specials reached a goal obstacle in rows 0 to 2" % [top_reach(lines), lines.size()]


# ---------------------------------------------------------------- helpers

static func _record(kind: String, from: Vector2i, area: Array[Vector2i], rule: String) -> Dictionary:
	return {"kind": kind, "from": from, "area": area, "rule": rule, "hit_cells": {}}


static func _format(board: BoardModel, rec: Dictionary, level_id: int, move_no: int, left_top: int) -> String:
	var hits: int = (rec.hit_cells as Dictionary).size()
	var top: int = 0
	for c in rec.hit_cells:
		if (c as Vector2i).y < TOP_ROWS:
			top += 1
	var rule: String = String(rec.rule)
	if rec.has("target"):
		var aim: Dictionary = rec.aim
		if String(aim.get("carried", "")) == "":   # a plain Crane: IR-49, no new fields
			var plain_goal: String = _id_at(board, rec.target)
			var left: int = int(aim.get("hits_left", 0)) if plain_goal == "OB05" else _hits_left(board, plain_goal)   # IR-212: a cart = tied pieces at the aim
			var line: String = "IR-49 goal=%s hits_left=%d" % [plain_goal, left]
			var f: Vector2i = rec.from
			return "TARGET level=%d move=%d kind=%s from=%d,%d area=%s goal_hits=%d goal_hits_top3=%d rule=%s goals_left_top3=%d" % [
				level_id, move_no, rec.kind, f.x, f.y, _area_text(rec.area), hits, top, line, left_top]
		var scores: PackedStringArray = PackedStringArray()
		for g in (aim.get("goal_scores", {}) as Dictionary):
			scores.append("%s:%d" % [g, int(aim.goal_scores[g])])
		var old: Vector2i = aim.get("old_rule_pick", Vector2i(-1, -1))
		rule = "IR-196 goal=%s hits_left=%d value=%d goal_scores=%s tie=%s old_rule_pick=%d,%d" % [
			String(aim.get("goal", "")), int(aim.get("hits_left", 0)), int(aim.get("value", 0)),
			",".join(scores), String(aim.get("tie", "none")), old.x, old.y]
	var from: Vector2i = rec.from
	return "TARGET level=%d move=%d kind=%s from=%d,%d area=%s goal_hits=%d goal_hits_top3=%d rule=%s goals_left_top3=%d" % [
		level_id, move_no, rec.kind, from.x, from.y, _area_text(rec.area), hits, top, rule, left_top]


static func _area_text(area: Array) -> String:
	if area.is_empty():
		return "none"
	var parts: PackedStringArray = PackedStringArray()
	for c in area:
		parts.append("%d,%d" % [(c as Vector2i).x, (c as Vector2i).y])
	return "[" + ";".join(parts) + "]"


## The goal obstacle id standing on a cell (content, overlay or underlay), "" if none.
static func _id_at(board: BoardModel, c: Vector2i) -> String:
	for id in [board.content_id(c.x, c.y), board.overlay_id(c.x, c.y), board.underlay_id(c.x, c.y)]:
		if String(id) != "" and board.goals.has(String(id)):
			return String(id)
	return ""


static func _goals_left_top(board: BoardModel) -> int:
	var seen: Dictionary = {}
	for g in board.goals:
		for c in CraneTargeting._goal_cells(board, String(g), [] as Array[Vector2i]):
			if c.y < TOP_ROWS:
				seen[c] = true
	return seen.size()


static func _field(line: String, key: String) -> int:
	var re: RegEx = RegEx.new()
	re.compile("(?:^| )%s=(\\d+)" % key)
	var m: RegExMatch = re.search(line)
	return int(m.get_string(1)) if m != null else -1


## Hits left for the log: the same number the Crane compares (a cart = its tied pieces left, IR-212).
static func _hits_left(board: BoardModel, goal: String) -> int:
	if goal == "":
		return 0
	return CraneTargeting._hits_left(board, goal)
