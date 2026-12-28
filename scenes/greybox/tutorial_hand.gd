# The tutorial hand (UI_HAND, about 120 px): show_swap() drags the fingertip along a swap loop (IR-149; the board view slides the real pieces, IR-167), point() slides its fingertip from one cell to another, tap() taps one spot, again and again,
# until stop() is called (the player's first move). Looks only; provisional look.
# Check: F5 the greybox scene, press L, type 2, Enter: the hand slides between the two hint cells; type 4: it taps the Rocket.
class_name TutorialHand
extends Sprite2D

const SIZE: float = 120.0
const TIP: Vector2 = Vector2(0.12, 0.05)   # where the fingertip is in the picture, as a share of its size
const SLIDE_SECONDS: float = 0.8
const PAUSE_SECONDS: float = 0.35

var _tween: Tween = null
var _swapping: bool = false   # a swap loop is running (the board view's demo goes with it)

signal swap_stopped   # the swap loop ended (stop() was called while it ran): the screen stops the board view's demo


func _ready() -> void:
	texture = UiKit.icon("UI_HAND", SIZE)
	centered = false
	if texture != null:
		offset = -TIP * texture.get_size()
	visible = false
	z_index = 10


## Starts the loop: from `a` to `b` (board pixels, usually cell centres).
func point(a: Vector2, b: Vector2) -> void:
	stop()
	if texture == null:
		return
	position = a
	modulate.a = 1.0
	visible = true
	_tween = create_tween().set_loops()
	_tween.tween_interval(PAUSE_SECONDS)
	_tween.tween_property(self, "position", b, SLIDE_SECONDS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_property(self, "modulate:a", 0.0, 0.2)
	_tween.tween_callback(func() -> void: position = a)
	_tween.tween_property(self, "modulate:a", 1.0, 0.2)


func stop() -> void:
	if _tween != null:
		_tween.kill()
		_tween = null
	visible = false
	set_process(false)
	if _swapping:
		_swapping = false
		swap_stopped.emit()


## A tap hint (IR-111, IR-124): the hand rests on the one point `at` and taps it again and again (it dips and comes back).
func tap(at: Vector2) -> void:
	stop()
	if texture == null:
		return
	position = at + Vector2(0, 18)
	modulate.a = 1.0
	visible = true
	_tween = create_tween().set_loops()
	_tween.tween_interval(PAUSE_SECONDS)
	_tween.tween_property(self, "position", at, 0.18).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_tween.tween_interval(0.12)
	_tween.tween_property(self, "position", at + Vector2(0, 18), 0.25).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


# ---------------------------------------------------------------- the swap hint loop (IR-149)
# The hand drags the MOVER onto the other piece while the board view slides the two real pieces, holds the result for a moment and starts again.
# The positions are written as pure statics (board pixels: cell (x, y) is the square at (x * cell_size, y * cell_size)).

const LOOP_SLIDE: float = 0.35   # its own demo speed, not the 0.12 s of a real swap
const LOOP_PAUSE: float = 0.8

var _loop_time: float = 0.0
var _mover: Vector2i = Vector2i.ZERO
var _other: Vector2i = Vector2i.ZERO
var _cell_px: float = 100.0
var _origin: Vector2 = Vector2.ZERO


static func loop_length() -> float:
	return LOOP_SLIDE + LOOP_PAUSE


static func slide_time() -> float:
	return LOOP_SLIDE


static func pause_time() -> float:
	return LOOP_PAUSE


static func _centre(cell: Vector2i, cell_size: float) -> Vector2:
	return Vector2((float(cell.x) + 0.5) * cell_size, (float(cell.y) + 0.5) * cell_size)


## Where the fingertip and the two pictures are `t` seconds into the loop. The pictures swap with the same ease-out-back as a real
## swap during the slide, hold the result for the pause, and are back at the start when the loop begins again.
static func swap_preview(mover: Vector2i, other: Vector2i, cell_size: float, t: float) -> Dictionary:
	var time: float = fposmod(t, loop_length())
	var share: float = AnimationSteps.swap_ease(time / LOOP_SLIDE) if time < LOOP_SLIDE else 1.0
	var a: Vector2 = _centre(mover, cell_size)
	var b: Vector2 = _centre(other, cell_size)
	var mover_piece: Vector2 = a.lerp(b, share)
	return {"hand": mover_piece, "mover_piece": mover_piece, "other_piece": b.lerp(a, share)}


## The cell the fingertip is inside.
static func fingertip_cell(hand_point: Vector2, cell_size: float) -> Vector2i:
	return Vector2i(floori(hand_point.x / cell_size), floori(hand_point.y / cell_size))


## Starts the loop: the hand on `mover` drags it onto `other`. `looks` is not used any more (no copies are drawn). `origin` = where the board's corner is in this node's parent (default: the same space).
func show_swap(mover: Vector2i, other: Vector2i, cell_size: float, looks: Dictionary = {}, origin: Vector2 = Vector2.ZERO) -> void:
	stop()
	_mover = mover
	_other = other
	_cell_px = cell_size
	_origin = origin
	_loop_time = 0.0
	modulate.a = 1.0
	visible = true
	_swapping = true
	set_process(true)
	_apply_loop()


## IR-167: the hand draws no picture copies any more.
func copies_visible() -> bool:
	return false


func _process(delta: float) -> void:
	if not _swapping:
		return
	_loop_time += delta
	_apply_loop()


func _apply_loop() -> void:
	var p: Dictionary = swap_preview(_mover, _other, _cell_px, _loop_time)
	position = _origin + (p.hand as Vector2)



## IR-253: seconds into the swap loop (0 when no swap loop runs), so a test can see the loop was not restarted.
func loop_time() -> float:
	return fposmod(_loop_time, loop_length()) if _swapping else 0.0


## The hand picture's rectangle in view pixels (the fingertip offset included).
func hand_view_rect() -> Rect2:
	if texture == null:
		return Rect2()
	return Rect2(global_position + offset, texture.get_size())
