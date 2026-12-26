# Drawing of one piece on the board (shape, special or drop item), all drawn by ObstacleTheme, around its own
# centre so it can scale in place. Rocket icons carry a facing (up/down/left/right) that the board view refreshes
# from the tile's position; a soul fragment drop item glows with a pulse the board view sets each frame.
# Check: F5 the greybox scene; every piece on the board is one of these.
class_name GreyboxPieceTile
extends Node2D

var look: Dictionary = {"kind": "plain", "color": "", "item": ""}
var size: float = 56.0
var facing: String = ""
var moving: bool = false          # true while a tween moves this tile; a moving Rocket keeps its facing (IR-106)
var move_tween: Tween = null      # the newest tween that moves this tile (set by the board view)
var pulse: float = 0.5            # fragment glow strength 0..1, set every frame by the board view (looks only)
var glow: bool = false             # IR-219: an armed Jade Orb (it will fire) shows a soft halo; the state name is "orb_glow" (picture_states)
var glow_time: float = 0.0         # seconds, set every frame by the board view while glow is on (the halo pulses)


func set_moving(value: bool) -> void:
	moving = value


func is_moving() -> bool:
	return moving


func set_look(new_look: Dictionary) -> void:
	look = new_look.duplicate()
	queue_redraw()


## Sets which way a Rocket icon points; redraws only when it changed.
func set_facing(new_facing: String) -> void:
	if new_facing == facing:
		return
	facing = new_facing
	queue_redraw()


func _draw() -> void:
	if glow:   # PLACEHOLDER (no fx_orb_glow picture yet): two tinted circles, a soft jade halo that pulses
		var beat: float = 0.5 + 0.5 * sin(glow_time * 18.0)
		draw_circle(Vector2.ZERO, size * (0.66 + 0.06 * beat), Color(0.45, 1.0, 0.75, 0.16 + 0.10 * beat))
		draw_circle(Vector2.ZERO, size * (0.50 + 0.04 * beat), Color(0.75, 1.0, 0.9, 0.26 + 0.12 * beat))
	if override_texture != null:
		draw_texture_rect(override_texture, Rect2(Vector2(-size / 2.0, -size / 2.0), PieceArt.fit_rect(override_texture, size).size), false)
		return
	ObstacleTheme.draw_piece(self, look, size, facing, pulse)


## A picture drawn instead of the piece (a flying Crane's wing picture). Null = draw the piece as usual.
var override_texture: Texture2D = null


func set_override(tex: Texture2D) -> void:
	if tex != override_texture:
		override_texture = tex
		queue_redraw()


## Switches the armed halo on or off (IR-219). Redraws only when it changes.
func set_glow(on: bool) -> void:
	if on == glow:
		return
	glow = on
	queue_redraw()
