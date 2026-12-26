# IR-225: when a hit changes an obstacle's picture (a bramble 3 -> 2, a lantern closed -> torn, a pillar's next crack), the old picture fades out while the new one fades in
# over 0.12 s and the cell pops 1.0 -> 1.08 -> 1.0. Cells that change in the same frame start 0.03 s apart (reading order); a pillar's blocks start 0.03 s apart, top block first.
# Pure numbers and picture lists (no nodes). Check: run res://tests/presentation/test_obstacle_fade_ir225.gd
class_name ObstacleFade
extends RefCounted

const DURATION: float = 0.12
const STAGGER: float = 0.03
const PEAK: float = 1.08
const SPREAD_CAP: float = 0.2     # owner, OQ-308 (b): more than 7 cells in one frame share 0.2 s
const FRAME: float = 1.0 / 60.0


## 1 -> 0 over DURATION from `start`.
static func alpha_old(t: float, start: float) -> float:
	return 1.0 - clampf((t - start) / DURATION, 0.0, 1.0)


## 0 -> 1 over DURATION from `start`.
static func alpha_new(t: float, start: float) -> float:
	return clampf((t - start) / DURATION, 0.0, 1.0)


## 1.0 -> PEAK (half way) -> 1.0.
static func scale_at(t: float, start: float) -> float:
	var k: float = clampf((t - start) / DURATION, 0.0, 1.0)
	return 1.0 + (PEAK - 1.0) * sin(PI * k)


## `cause_times`: cell -> the time its change is caused. Cells with the same time (the same rendered frame) start in reading order (row, then column), 0.03 s apart for
## up to 7 cells, 0.2 / (n - 1) s apart above that. Cells with different times keep their own times. Returns cell -> start.
static func starts(cause_times: Dictionary) -> Dictionary:
	var groups: Dictionary = {}
	for cell in cause_times:
		var frame: int = floori(float(cause_times[cell]) / FRAME + 0.001)
		if not groups.has(frame):
			groups[frame] = []
		(groups[frame] as Array).append(cell)
	var out: Dictionary = {}
	for frame in groups:
		var cells: Array = groups[frame]
		cells.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.y < b.y or (a.y == b.y and a.x < b.x))
		var first: float = INF
		for c in cells:
			first = minf(first, float(cause_times[c]))
		var gap: float = STAGGER if cells.size() <= 7 else SPREAD_CAP / float(cells.size() - 1)
		for k in range(cells.size()):
			out[cells[k]] = first + gap * float(k)
	return out


# ---------------------------------------------------------------- what a hit changes

## The pictures of one obstacle entry (a BoardSnapshot copy entry): [{key, rect (cell units), turned, slot, slot_name}], in block order.
static func pictures(layer: String, cell: Vector2i, entry: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if layer == "content":
		var r: Rect2i = entry.get("rect", Rect2i(cell, Vector2i(1, 1)))
		var rect: Rect2 = Rect2(Vector2(r.position), Vector2(r.size))
		if String(entry.get("id", "")) == "OB06":
			var plan: Array[Dictionary] = ObstacleTheme.pillar_plan(rect, int(entry.get("hp", 1)), int(entry.get("hp_start", int(entry.get("hp", 1)))))
			for i in range(plan.size()):
				var key: String = String(plan[i].key)
				out.append({"key": key, "rect": plan[i].rect, "turned": bool(plan[i].rotate), "slot": i, "slot_name": _slot_name(key)})
		else:
			for key in ObstacleTheme.content_keys(entry, rect):
				out.append({"key": key, "rect": rect, "turned": false, "slot": 0, "slot_name": "one"})
		return out
	var key2: String = ObstacleTheme.art_key(String(entry.get("id", "")), int(entry.get("hp", 1)))
	if key2 != "":
		out.append({"key": key2, "rect": Rect2(Vector2(cell), Vector2.ONE), "turned": false, "slot": 0, "slot_name": "one"})
	return out


static func _slot_name(key: String) -> String:
	if key.contains("_cap"):
		return "cap"
	if key.contains("_mid"):
		return "mid"
	return "base"


## The entry of `layer` at `cell` in an obstacle copy, plus the copy's own key for it ({} when none). content: the top-left cell of its rect.
static func entry_at(obstacles: Dictionary, layer: String, cell: Vector2i) -> Dictionary:
	if layer == "content":
		var key: Variant = BoardSnapshot.content_key_at(obstacles, cell)
		if key == null:
			return {}
		return {"cell": key, "entry": obstacles.content[key]}
	if obstacles.has(layer) and (obstacles[layer] as Dictionary).has(cell):
		return {"cell": cell, "entry": obstacles[layer][cell]}
	return {}


## What the hit `step` changes on `obstacles` (NOT modified). Returns {} when no picture changes, else
## {layer, cell (the entry's own cell), centre (cell units), olds, news, keeps}: each old / new is {key, rect, turned, offset} (offset = seconds after the step's fade start
## that its fade starts), "keeps" are the pictures that stay as they are.
static func record(obstacles: Dictionary, step: Dictionary) -> Dictionary:
	var layer: String = String(step.get("layer", ""))
	if not ["content", "overlay", "underlay"].has(layer):
		return {}
	var before: Dictionary = entry_at(obstacles, layer, step.cell)
	if before.is_empty():
		return {}
	var old_pics: Array[Dictionary] = pictures(layer, before.cell, before.entry)
	var copy: Dictionary = {"underlay": (obstacles.underlay as Dictionary).duplicate(true), "overlay": (obstacles.overlay as Dictionary).duplicate(true), "content": (obstacles.content as Dictionary).duplicate(true)}
	BoardSnapshot.apply_step(copy, step)
	var after: Dictionary = entry_at(copy, layer, step.cell)
	var new_pics: Array[Dictionary] = []
	if not after.is_empty():
		new_pics = pictures(layer, after.cell, after.entry)
	if old_pics.is_empty() or new_pics.is_empty():
		return {}   # nothing before or nothing after (a removal): not a cross-fade
	var olds: Array[Dictionary] = []
	var news: Array[Dictionary] = []
	var keeps: Array[Dictionary] = []
	var used: Array[bool] = []
	used.resize(old_pics.size())
	used.fill(false)
	for n in new_pics:
		var partner: int = -1
		for i in range(old_pics.size()):
			if not used[i] and String(old_pics[i].slot_name) == String(n.slot_name):
				partner = i
				break
		if partner < 0:
			var fresh: Dictionary = n.duplicate()
			fresh["offset"] = STAGGER * float(int(n.slot))
			news.append(fresh)
			continue
		used[partner] = true
		var o: Dictionary = old_pics[partner]
		if String(o.key) == String(n.key) and (o.rect as Rect2).is_equal_approx(n.rect as Rect2):
			keeps.append(n.duplicate())
			continue
		var off: float = STAGGER * float(int(o.slot))
		var o2: Dictionary = o.duplicate()
		o2["offset"] = off
		olds.append(o2)
		var n2: Dictionary = n.duplicate()
		n2["offset"] = off
		news.append(n2)
	for i in range(old_pics.size()):
		if not used[i]:
			var gone: Dictionary = old_pics[i].duplicate()
			gone["offset"] = STAGGER * float(int(gone.slot))
			olds.append(gone)
	if olds.is_empty() and news.is_empty():
		return {}
	var rect_all: Rect2 = (old_pics[0].rect as Rect2)
	for p in old_pics:
		rect_all = rect_all.merge(p.rect as Rect2)
	for p in new_pics:
		rect_all = rect_all.merge(p.rect as Rect2)
	return {"layer": layer, "cell": before.cell, "old_hp": int(before.entry.get("hp", 0)), "centre": rect_all.get_center(), "olds": olds, "news": news, "keeps": keeps}


## The pictures a record shows `t` seconds after `start` (its fade start): [{key, rect, turned, alpha, scale, role}].
## role: "old" and "new" while a pair fades, "only" otherwise.
static func shown(rec: Dictionary, t: float, start: float) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for k in rec.keeps:
		out.append({"key": k.key, "rect": k.rect, "turned": k.turned, "alpha": 1.0, "scale": 1.0, "role": "only"})
	for o in rec.olds:
		var s: float = start + float(o.offset)
		if t >= s + DURATION:
			continue
		var fading: bool = t >= s
		out.append({"key": o.key, "rect": o.rect, "turned": o.turned, "alpha": alpha_old(t, s), "scale": scale_at(t, s), "role": "old" if fading else "only"})
	for n in rec.news:
		var s2: float = start + float(n.offset)
		if t < s2:
			continue
		if t >= s2 + DURATION:
			out.append({"key": n.key, "rect": n.rect, "turned": n.turned, "alpha": 1.0, "scale": 1.0, "role": "only"})
		else:
			out.append({"key": n.key, "rect": n.rect, "turned": n.turned, "alpha": alpha_new(t, s2), "scale": scale_at(t, s2), "role": "new"})
	return out


## The time (after the fade start) when the record has finished.
static func length(rec: Dictionary) -> float:
	var most: float = 0.0
	for list in [rec.olds, rec.news]:
		for p in list:
			most = maxf(most, float(p.offset) + DURATION)
	return most
