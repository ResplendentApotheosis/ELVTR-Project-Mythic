# Drawing of one piece on the board: a coloured shape, a special's symbol or a drop item, all drawn by
# ObstacleTheme (placeholder art today, final art later). Drawn around its own centre so it can scale in place.
# Rocket icons also carry a facing (up/down/left/right) that the board view refreshes from the tile's position.
# Check: F5 the greybox scene; every piece on the board is one of these.
class_name GreyboxPieceTile
extends Node2D

var look: Dictionary = {"kind": "plain", "color": "", "item": ""}
var size: float = 56.0
var facing: String = ""
var moving: bool = false          # true while a tween moves this tile; a moving Rocket keeps its facing (IR-106)
var move_tween: Tween = null      # the newest tween that moves this tile (set by the board view)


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
	ObstacleTheme.draw_piece(self, look, size, facing)
