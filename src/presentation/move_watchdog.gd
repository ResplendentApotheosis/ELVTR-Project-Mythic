# The outer safety net for the board (IR-176, extends IR-172). Three jobs, all on real time and none of them touching the game logic:
#  1. DEADLINE: every lock that stops the player (a move's playback, a booster use, a restart) arms begin_lock(); when its time is up the
#     view is snapped to the real board, every tween ends and input is freed (signal `repaired("deadline")`).
#  2. STALL: input is locked but no tween or timer runs for 0.5 s: the picture is snapped and input is freed ("stall").
#  3. OFFCELL audit: a still board is checked every 0.5 s; a picture off its cell with no tween on it is snapped ("offcell").
# Check: run res://tests/presentation/test_stuck_board_ir176.gd (the lines "STALL repaired", "OFFCELL repaired" and "WATCHDOG fired" are printed).
class_name MoveWatchdog
extends Node

signal repaired(kind: String)

const STALL_AFTER: float = 0.5     # locked with nothing moving for this long = a stall
const AUDIT_EVERY: float = 0.5     # a still board is compared with the logic this often
const OFF_PIXELS: float = 0.5      # a picture further than this from its cell is "off"
const DEADLINE_NO_PLAN: float = 3.0
const DEADLINE_EXTRA: float = 1.5  # plan length + this

static var fired_count: int = 0
static var stall_count: int = 0
static var offcell_count: int = 0

var view: GreyboxBoardView = null
var is_locked: Callable = Callable()   # () -> bool, true while input is locked and no playback of the queue is running
var note: Callable = Callable()   # () -> String, what the screen played last (only used in the log line to find the cause of a repair)
var level_id: int = 0
var move_no: int = 0

var _deadline_left: float = -1.0       # seconds until the deadline fires (-1 = no lock armed)
var _locked_s: float = 0.0             # how long the lock has held with nothing running
var _audit_clock: float = 0.0


static func reset_counters() -> void:
	fired_count = 0
	stall_count = 0
	offcell_count = 0


## Arms the deadline: plan + 1.5 s, or 3.0 s when there is no plan (plan_seconds < 0).
func begin_lock(plan_seconds: float = -1.0) -> void:
	_deadline_left = DEADLINE_NO_PLAN if plan_seconds < 0.0 else plan_seconds + DEADLINE_EXTRA
	_locked_s = 0.0


func end_lock() -> void:
	_deadline_left = -1.0
	_locked_s = 0.0


func _process(delta: float) -> void:
	tick(delta)


## Real seconds. Called by _process; a test calls it with 1/60.
func tick(delta: float) -> void:
	if view == null or not is_instance_valid(view) or view.board == null:
		return
	var locked: bool = is_locked.is_valid() and bool(is_locked.call())
	if _deadline_left >= 0.0:
		_deadline_left -= delta
		if _deadline_left < 0.0:
			_fire_deadline()
			return
	if locked:
		_audit_clock = 0.0
		if MotionRegistry.total_active() == 0 and not _view_has_pending_timer():
			_locked_s += delta
			if _locked_s >= STALL_AFTER:
				_repair_stall()
		else:
			_locked_s = 0.0
		return
	_locked_s = 0.0
	_audit_clock += delta
	if _audit_clock >= AUDIT_EVERY:
		_audit_clock = 0.0
		_audit_still_board()


func _view_has_pending_timer() -> bool:
	for tw in view._timers:
		if tw != null and (tw as Tween).is_valid():
			return true
	return false


## The pieces more than OFF_PIXELS from their cell centre that no tween is moving.
func _pieces_off() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for cell in view._tiles:
		var t: Node2D = view._tiles[cell]
		if not is_instance_valid(t):
			continue
		if t.position.distance_to(BoardInput.cell_center(cell, view.cell_size)) > OFF_PIXELS and MotionRegistry.active_count(t, &"position") == 0:
			out.append(cell)
	return out


func _repair_stall() -> void:
	var off: int = _pieces_off().size()
	view.cancel_effects()
	view.sync_to_board()
	stall_count += 1
	print("STALL repaired: level=%d move=%d locked_s=%.1f pieces_off=%d" % [level_id, move_no, _locked_s, off])
	_locked_s = 0.0
	end_lock()
	view.audit_pictures()
	repaired.emit("stall")


func _fire_deadline() -> void:
	view.cancel_effects()
	view.sync_to_board()
	fired_count += 1
	print("WATCHDOG fired: level=%d move=%d, the lock ran past its deadline; the board was snapped to the real state" % [level_id, move_no])
	_locked_s = 0.0
	_deadline_left = -1.0
	view.audit_pictures()
	repaired.emit("deadline")


func _audit_still_board() -> void:
	if view.swap_demo_running() or view.is_pulling():
		return   # a hint demo or a finger pull moves pictures on purpose
	var off: Array[Vector2i] = _pieces_off()
	if off.is_empty():
		return
	for cell in off:
		var t: Node2D = view._tiles[cell]
		t.position = BoardInput.cell_center(cell, view.cell_size)
	offcell_count += 1
	var listed: Array[String] = []
	for cell in off:
		listed.append(str(cell))
	print("OFFCELL repaired: level=%d cells=%s last_move=%s" % [level_id, ", ".join(listed), str(note.call()) if note.is_valid() else ""])
	repaired.emit("offcell")
