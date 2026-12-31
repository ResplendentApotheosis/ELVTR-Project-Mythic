# Live shiver logger (IR-360): once a frame it looks at every piece picture and notes a REVERSAL (the piece moved one way and then back, outside a planned bounce) with the frame,
# the piece's cell and the NAME OF THE CODE that wrote its position. Counts per writer are kept in `counts`; with DebugSwitches.LOG_SHIVERS on, each reversal is also appended
# to user://shiver_log.txt (a throwaway file, never the save file). Drawing-only: it reads positions and never changes them.
# Check: tools/timing/shiver_count.gd (prints the counts per writer for seeded moves).
class_name ShiverLog
extends RefCounted

const PATH: String = "user://shiver_log.txt"
const MIN_STEP_PX: float = 0.5
const EXCURSION_FRAMES: int = 4
## Writers that are a planned back-and-forth (a rejected swap, a special's bounce, a Crane reaction, a whirl): their reversals are listed as planned.
const PLANNED: Array[String] = ["_play_bounce", "_bounce_tile", "_react_crane", "_knock_crane", "_thud", "_play_orb_whirl", "_whirl_to", "_throw_tile", "_play_shake"]

static var counts: Dictionary = {}          # writer name -> reversals outside plan
static var planned_counts: Dictionary = {}  # writer name -> reversals inside a planned bounce
static var double_writes: Dictionary = {}   # "a + b" -> frames in which two different writers moved the same piece
static var blocked: Dictionary = {}         # writer name -> stale writes the guard stopped
static var frames_seen: int = 0
static var _state: Dictionary = {}          # tile instance id -> {pos, dx, dy, ex, exn, ey, eyn}
static var _frame_writes: Dictionary = {}   # tile instance id -> Array of writer names this frame
static var _file: FileAccess = null
static var silent: bool = false   # a probe counts without writing the file


static func reset() -> void:
	counts.clear()
	planned_counts.clear()
	double_writes.clear()
	blocked.clear()
	_state.clear()
	_frame_writes.clear()
	frames_seen = 0
	close()


static func close() -> void:
	_file = null


static func total() -> int:
	var n: int = 0
	for k in counts:
		n += int(counts[k])
	return n


## A writer says it set `tile`'s position this frame (called by the board view's _write).
static func note_write(tile: Node, writer: String) -> void:
	var id: int = tile.get_instance_id()
	var arr: Array = _frame_writes.get_or_add(id, [])
	if not arr.has(writer):
		arr.append(writer)


static func note_blocked(writer: String) -> void:
	blocked[writer] = int(blocked.get(writer, 0)) + 1


## Called once per frame with the piece pictures. `cell_size` names each piece's cell.
static func sample(tiles: Array, cell_size: float, frame: int) -> void:
	frames_seen += 1
	var alive: Dictionary = {}
	for t in tiles:
		if not is_instance_valid(t):
			continue
		var tile: Node2D = t as Node2D
		var id: int = tile.get_instance_id()
		alive[id] = true
		var writers: Array = (_frame_writes.get(id, []) as Array).duplicate()
		var tn: String = String(tile.get_meta(&"tween_writer", "tween"))
		if writers.is_empty() and MotionRegistry.active_count(tile, &"position") > 0:
			writers.append(tn)
		if writers.size() > 1:
			var key: String = " + ".join(writers)
			double_writes[key] = int(double_writes.get(key, 0)) + 1
		var st: Dictionary = _state.get_or_add(id, {"pos": tile.position, "dx": 0, "dy": 0, "ex": false, "exn": 0, "ey": false, "eyn": 0})
		var d: Vector2 = tile.position - (st.pos as Vector2)
		st.pos = tile.position
		for axis in ["x", "y"]:
			var v: float = d.x if axis == "x" else d.y
			if absf(v) < MIN_STEP_PX:
				var pk: String = "p" + axis   # a jump back of 1.5 px or more that ends at rest (a snap) is a shiver too
				if bool(st["e" + axis]) and st.has(pk) and absf(float((st[pk] as Dictionary).step)) >= 1.5 and int(st["e" + axis + "n"]) < EXCURSION_FRAMES:
					_confirm(st[pk] as Dictionary, tile, cell_size)
					st.erase(pk)
					st["e" + axis] = false
				continue
			var s: int = 1 if v > 0.0 else -1
			var dir_key: String = "d" + axis
			var ex_key: String = "e" + axis
			var n_key: String = "e" + axis + "n"
			if int(st[dir_key]) == 0:
				st[dir_key] = s
				continue
			var pend_key: String = "p" + axis
			if s == int(st[dir_key]):
				if bool(st[ex_key]) and st.has(pend_key):   # it went back and then on again within a few frames: that was a shiver
					_confirm(st[pend_key] as Dictionary, tile, cell_size)
					st.erase(pend_key)
				st[ex_key] = false
				continue
			if not bool(st[ex_key]):
				st[ex_key] = true
				st[n_key] = 1
				st[pend_key] = {"frame": frame, "axis": axis, "step": v, "writers": writers.duplicate()}
			else:
				st[n_key] = int(st[n_key]) + 1
				if int(st[n_key]) >= EXCURSION_FRAMES:   # a real turn, not a shiver
					st[dir_key] = s
					st[ex_key] = false
					st.erase(pend_key)
	_frame_writes.clear()
	for id in _state.keys():
		if not alive.has(id):
			_state.erase(id)


static func _log(frame: int, tile: Node2D, cell_size: float, axis: String, step: float, writer: String, planned: bool) -> void:
	if not DebugSwitches.LOG_SHIVERS or silent:
		return
	if _file == null:
		_file = FileAccess.open(PATH, FileAccess.READ_WRITE) if FileAccess.file_exists(PATH) else FileAccess.open(PATH, FileAccess.WRITE)
		if _file == null:
			return
		_file.seek_end()
	var cell: Vector2i = Vector2i(floori(tile.position.x / maxf(cell_size, 1.0)), floori(tile.position.y / maxf(cell_size, 1.0)))
	_file.store_line("frame %d cell %s axis %s step %.2f px pos %s writer %s%s" % [frame, str(cell), axis, step, str(tile.position), writer, " (planned)" if planned else ""])
	_file.flush()


static func _confirm(p: Dictionary, tile: Node2D, cell_size: float) -> void:
	var writers: Array = p.writers
	var writer: String = " + ".join(writers) if not writers.is_empty() else "unknown"
	var planned: bool = false
	for w in writers:
		if PLANNED.has(String(w)):
			planned = true
	var map: Dictionary = planned_counts if planned else counts
	for w in (writers if not writers.is_empty() else ["unknown"]):
		map[String(w)] = int(map.get(String(w), 0)) + 1
	_log(int(p.frame), tile, cell_size, String(p.axis), float(p.step), writer, planned)
