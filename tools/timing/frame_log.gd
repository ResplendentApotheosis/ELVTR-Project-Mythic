# The pure part of the frame-time log (IR-190, owner round 10 item 4): summarises frame times, counts nodes, compares Level 1 with Level 17
# and writes the text report. It only reads what it is given. The window tool tools/timing/frame_compare.gd plays the moves and calls it.
# Check: run res://tests/presentation/test_frame_log_ir190.gd.
class_name FrameLog
extends RefCounted

## The moves of IR-165 (2), in order.
const MOVES: Array[String] = ["plain_3", "invalid_swap", "cascade_3", "rocket_tap", "firecracker_tap", "crane_firecracker", "orb_rocket_7", "orb_crane", "orb_orb", "finale_10"]
## Level 1 first run, Level 17 first run, Level 1 repeat, Level 17 repeat (a leak shows as growth), Level 17 alone in a fresh session.
const ORDER: Array[String] = ["l1_first", "l17_first", "l1_repeat", "l17_repeat", "l17_fresh"]
const SLOW_MS: float = 25.0
const RATIO_LIMIT: float = 1.5


## {"frames", "median", "p99", "max", "over_25"} of a list of frame times in milliseconds.
static func summarise(frame_ms: Array) -> Dictionary:
	var n: int = frame_ms.size()
	if n == 0:
		return {"frames": 0, "median": 0.0, "p99": 0.0, "max": 0.0, "over_25": 0}
	var sorted: Array = frame_ms.duplicate()
	sorted.sort()
	var over: int = 0
	for v in sorted:
		if float(v) > SLOW_MS:
			over += 1
	return {"frames": n, "median": float(sorted[n / 2]), "p99": float(sorted[int(float(n - 1) * 0.99)]), "max": float(sorted[n - 1]), "over_25": over}


## {"pictures", "effects", "tweens", "nodes"} under `root`: piece pictures (group "piece_pictures"), pooled effect nodes in use, tweens running, whole subtree.
static func node_counts(root: Node) -> Dictionary:
	var pictures: int = 0
	var effects: int = 0
	var nodes: int = 0
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		nodes += 1
		for c in n.get_children():
			stack.append(c)
		if n.is_in_group("piece_pictures"):
			if root.is_ancestor_of(n) and not n.is_queued_for_deletion():
				pictures += 1
		elif n.has_meta("pool_kind") and not bool(n.get_meta("pool_idle", false)):
			effects += 1
	return {"pictures": pictures, "effects": effects, "tweens": MotionRegistry.total_active(), "nodes": nodes}


## a, b = {"label", "summary", "slow": [{"ms", "step"}]}. Difference is b minus a; flags list the problems.
static func compare(a: Dictionary, b: Dictionary) -> Dictionary:
	var sa: Dictionary = a.summary
	var sb: Dictionary = b.summary
	var flags: Array[String] = []
	var ma: float = float(sa.median)
	var mb: float = float(sb.median)
	if ma > 0.0 and mb > 0.0 and (mb > ma * RATIO_LIMIT or ma > mb * RATIO_LIMIT):
		flags.append("median_ratio")
	for block in [a, b]:
		for s in block.get("slow", []):
			if float(s.ms) > SLOW_MS:
				flags.append("slow_frame:%s:%s:%s" % [block.label, _ms(float(s.ms)), s.step])
	return {"median_diff": mb - ma, "p99_diff": float(sb.p99) - float(sa.p99), "flags": flags}


## True when the repeat run started a move with more piece pictures than the first run (a leak, IR-177).
static func leak_flag(first: Dictionary, repeat: Dictionary) -> bool:
	return int(repeat.get("pictures_at_start", 0)) > int(first.get("pictures_at_start", 0))


## The text report. `blocks`: ORDER key -> {"label", "summary", "slow", "moves", "counts"}. Reads only.
static func report(blocks: Dictionary, machine: String, build: String) -> String:
	var lines: Array[String] = []
	lines.append("# Frame times, Level 1 against Level 17")
	lines.append("")
	lines.append("Machine: %s. Build: %s." % [machine, build])
	lines.append("")
	for key in ORDER:
		if not blocks.has(key):
			continue
		var b: Dictionary = blocks[key]
		var s: Dictionary = b.summary
		lines.append("## %s (%s)" % [b.label, key])
		lines.append("Moves played: %s" % ", ".join(PackedStringArray(b.get("moves", []))))
		lines.append("Frames %d, median %s ms, p99 %s ms, max %s ms, frames over 25 ms: %d" % [int(s.frames), _ms(float(s.median)), _ms(float(s.p99)), _ms(float(s.max)), int(s.over_25)])
		var counts: Array = b.get("counts", [])
		if not counts.is_empty():
			var first: Dictionary = counts[0]
			var last: Dictionary = counts[counts.size() - 1]
			lines.append("Counts at the first move start: pictures %d, effects %d, tweens %d, nodes %d. At the last move end: pictures %d, effects %d, tweens %d, nodes %d." % [
				int(first.pictures), int(first.effects), int(first.tweens), int(first.nodes), int(last.pictures), int(last.effects), int(last.tweens), int(last.nodes)])
		lines.append("")
	lines.append("## Difference (Level 17 minus Level 1)")
	for pair in [["l1_first", "l17_first"], ["l1_repeat", "l17_repeat"]]:
		if blocks.has(pair[0]) and blocks.has(pair[1]):
			var d: Dictionary = compare(blocks[pair[0]], blocks[pair[1]])
			lines.append("%s vs %s: median difference %s ms, p99 difference %s ms." % [pair[1], pair[0], _ms(float(d.median_diff)), _ms(float(d.p99_diff))])
			for f in d.flags:
				lines.append("  FLAG %s" % f)
	if blocks.has("l17_first") and blocks.has("l17_repeat"):
		var a: Array = blocks.l17_first.get("counts", [])
		var r: Array = blocks.l17_repeat.get("counts", [])
		if not a.is_empty() and not r.is_empty():
			var leak: bool = leak_flag({"pictures_at_start": int(a[0].pictures)}, {"pictures_at_start": int(r[0].pictures)})
			lines.append("Leak check (Level 17 repeat starts with more pictures than its first run): %s" % ("LEAK" if leak else "no leak"))
	return "\n".join(lines) + "\n"


static func _ms(v: float) -> String:
	return "%.2f" % v
