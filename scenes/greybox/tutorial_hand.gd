# The tutorial hand (UI_HAND, about 120 px): show_swap() drags a piece onto its neighbour while two picture copies trade places (IR-149), point() slides its fingertip from one cell to another, tap() taps one spot, again and again,
# until stop() is called (the player's first move). Looks only; provisional look.
# Check: F5 the greybox scene, press L, type 2, Enter: the hand slides between the two hint cells; type 4: it taps the Rocket.
class_name TutorialHand
extends Sprite2D

const SIZE: float = 120.0
const TIP: Vector2 = Vector2(0.12, 0.05)   # where the fingertip is in the picture, as a share of its size
const SLIDE_SECONDS: float = 0.8
const PAUSE_SECONDS: float = 0.35

var _tween: Tween = null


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
	_free_copies()   # IR-149: the two picture copies go with the hand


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
# The hand drags the MOVER onto the other piece while two picture copies trade places, holds the result for a moment and starts again.
# The positions are written as pure statics (board pixels: cell (x, y) is the square at (x * cell_size, y * cell_size)).

const LOOP_SLIDE: float = 0.35   # its own demo speed, not the 0.12 s of a real swap
const LOOP_PAUSE: float = 0.8

var _copies: Array[GreyboxPieceTile] = []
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


## Starts the loop: the hand on `mover` drags it onto `other`. `looks` = {"mover": look, "other": look} for the two copies;
## `origin` = where the board's corner is in this node's parent (default: the same space).
func show_swap(mover: Vector2i, other: Vector2i, cell_size: float, looks: Dictionary = {}, origin: Vector2 = Vector2.ZERO) -> void:
	stop()
	_mover = mover
	_other = other
	_cell_px = cell_size
	_origin = origin
	_loop_time = 0.0
	var parent: Node = get_parent()
	for key in ["mover", "other"]:
		var copy: GreyboxPieceTile = GreyboxPieceTile.new()
		copy.size = cell_size - 6.0
		copy.set_look(looks.get(key, {"kind": "plain", "color": "?", "item": ""}))
		copy.z_index = z_index - 1
		if parent != null:
			parent.add_child(copy)
		_copies.append(copy)
	modulate.a = 1.0
	visible = true
	set_process(true)
	_apply_loop()


func copies_visible() -> bool:
	if _copies.size() != 2:
		return false
	for c in _copies:
		if not is_instance_valid(c) or not c.visible:
			return false
	return true


func _process(delta: float) -> void:
	if _copies.is_empty():
		return
	_loop_time += delta
	_apply_loop()


func _apply_loop() -> void:
	var p: Dictionary = swap_preview(_mover, _other, _cell_px, _loop_time)
	position = _origin + (p.hand as Vector2)
	if _copies.size() == 2:
		_copies[0].position = _origin + (p.mover_piece as Vector2)
		_copies[1].position = _origin + (p.other_piece as Vector2)


func _free_copies() -> void:
	for c in _copies:
		if is_instance_valid(c):
			c.queue_free()
	_copies.clear()
	set_process(false)
