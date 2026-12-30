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
	if texture_filter != DebugSwitches.piece_filter():   # IR-360: PIECE_MIPMAPS (trilinear filtering; it shows on pictures imported with mipmaps)
		texture_filter = DebugSwitches.piece_filter()
	if glow:   # IR-219: the soft halo is the picture fx_orb_glow (neutral white), tinted here and pulsing
		var tex: Texture2D = glow_texture()
		var s: float = size * (1.55 + 0.08 * (0.5 + 0.5 * sin(glow_time * 18.0)))
		draw_texture_rect(tex, Rect2(Vector2(-s / 2.0, -s / 2.0), Vector2(s, s)), false, glow_tint())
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


## IR-219: the halo picture for this tile's size (fx_orb_glow, or its _128 file on a small board).
func glow_texture() -> Texture2D:
	return FxArt.texture_for_size(FxArt.kind_name(&"orb_glow"), size * 1.55)


## IR-219: the jade tint of the halo and how strongly it shows now (alpha above 0, pulsing with glow_time).
func glow_tint() -> Color:
	var beat: float = 0.5 + 0.5 * sin(glow_time * 18.0)
	return Color(0.55, 1.0, 0.8, 0.55 + 0.25 * beat)
