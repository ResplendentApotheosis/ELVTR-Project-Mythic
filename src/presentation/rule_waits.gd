# IR-382: the list of RULE WAITS of a plan: cells that the logic cannot refill yet (a Crane must clear them first, a set-off special waits its turn, a lantern floats away, a special or Crane left
# its slot, a cell nothing fills). Each shows the plain floor tile and is REPORTED here; the hang log (tools/timing/hang_log.gd) prints these rows. Pure and static, reads the plan only.
# Check: tests/presentation/test_flow_ir380_382.gd (test_IR382_*).
class_name RuleWaits
extends RefCounted

const FRAME: float = 1.0 / 60.0
const MIN_FRAMES: int = 4   # a run shorter than this is the hand-over between two pictures (a frame or two), not a wait
const HOLD_TYPES: Array[String] = ["fall", "spawn", "fire", "obstacle_cleared", "light_up", "hit"]


## One row per rule wait: {class, group "a", cell, from (s), bare (s), step ("type#index" of the step that ends the wait), rule}.
static func list(steps: Array, before: Dictionary = {}) -> Array[Dictionary]:
	var typed: Array[Dictionary] = []
	typed.assign(steps)
	var starts: Array[float] = AnimationSteps.start_times(typed)
	var total: float = AnimationSteps.total_duration(typed)
	var open: Dictionary = {}   # cell -> {from, class}
	var rows: Array[Dictionary] = []
	var n: int = int(ceil(total / FRAME)) + 2
	for i in range(n + 1):
		var t: float = float(i) * FRAME
		var now: Dictionary = {}
		for e in PictureTimeline.held_pictures_at(typed, t, before):
			now[e.cell] = String(e.class)
		for c in open.keys():
			if not now.has(c):
				if t - float(open[c]["from"]) >= float(MIN_FRAMES) * FRAME - 0.0001:
					rows.append(_row(typed, starts, c, open[c], t))
				open.erase(c)
		for c in now:
			if not open.has(c):
				open[c] = {"from": t, "class": now[c]}
	for c in open.keys():
		if float(n) * FRAME - float(open[c]["from"]) >= float(MIN_FRAMES) * FRAME - 0.0001:
			rows.append(_row(typed, starts, c, open[c], float(n) * FRAME))
	return rows


static func _row(steps: Array[Dictionary], starts: Array[float], cell: Vector2i, o: Dictionary, end_t: float) -> Dictionary:
	var cls: String = String(o["class"])
	var frames: int = int(round((end_t - float(o["from"])) / FRAME))
	if frames % 2 == 1:
		frames -= 1   # an even number of frames: its middle is a frame of the plan (the last frame is the hand-over to the next picture)
	end_t = float(o["from"]) + float(frames) * FRAME
	return {"class": cls, "group": "a", "cell": cell, "from": float(o["from"]), "bare": end_t - float(o["from"]), "step": _holder(steps, starts, cell, float(o["from"]), end_t, cls), "rule": _rule_of(cls)}


## The step that ends the wait: the fall or spawn that brings the filler into the cell, else the fire step running when the wait starts, else the step running at its end.
static func _holder(steps: Array[Dictionary], starts: Array[float], cell: Vector2i, from_t: float, end_t: float, cls: String) -> String:
	var best: int = -1
	for i in range(steps.size()):
		var s: Dictionary = steps[i]
		var ty: String = String(s.type)
		if ty != "fall" and ty != "spawn":
			continue
		var into: bool = false
		for m in s.get("moves", []):
			if m["to"] == cell:
				into = true
		for p in s.get("pieces", []):
			if p.cell == cell:
				into = true
		if into and starts[i] + float(s.get("duration", 0.0)) >= end_t - 0.05 and (best < 0 or starts[i] < starts[best]):
			best = i
	if cls == "crane_flight" or cls == "crane_clears_first":
		for i in range(steps.size()):
			if String(steps[i].type) == "fire" and String(steps[i].get("name", "")).begins_with("crane_") and starts[i] <= end_t + 0.001 and starts[i] + float(steps[i].get("duration", 0.0)) >= from_t - 0.001:
				return "crane_flight#%d" % i
	if best >= 0:
		return "%s#%d" % [String(steps[best].type), best]
	for i in range(steps.size()):
		if HOLD_TYPES.has(String(steps[i].type)) and starts[i] <= from_t + 0.001 and starts[i] + float(steps[i].get("duration", 0.0)) >= from_t - 0.001:
			return "%s#%d" % [String(steps[i].type), i]
	return "plan#%d" % maxi(steps.size() - 1, 0)


static func _rule_of(cls: String) -> String:
	match cls:
		"crane_clears_first", "crane_flight":
			return "IR-353"
		"lantern":
			return "IR-296"
		"setoff_step":
			return "IR-354"
		"special_fire":
			return "IR-140"
	return "IR-367 (7)"


## The report text: one line per rule wait, then the three end counts (group b hangs and non-rule bare cells come from the gate and are passed in).
static func report_lines(rows: Array, group_b: int = 0, non_rule: int = 0) -> PackedStringArray:
	var out: PackedStringArray = []
	for r in rows:
		var c: Vector2i = r["cell"]
		out.append("rule wait %s cell (%d,%d) %.2f s from %.2f s | held by %s | %s | group %s" % [r["class"], c.x, c.y, float(r["bare"]), float(r["from"]), r["step"], r.get("rule", ""), r.get("group", "a")])
	out.append("rule waits (information): %d" % rows.size())
	out.append("group b hangs (failures): %d" % group_b)
	out.append("non-rule bare cells (failures): %d" % non_rule)
	return out
