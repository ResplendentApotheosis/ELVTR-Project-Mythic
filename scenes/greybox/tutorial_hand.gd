# The tutorial hand (UI_HAND, about 120 px): points its fingertip at the first hint cell and slides toward the
# second, again and again, until stop() is called (the player's first move). Looks only; provisional look.
# Check: F5 the greybox scene, press L, type 2, Enter: the hand slides between the two hint cells; make a move.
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
