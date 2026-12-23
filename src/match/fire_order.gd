# A special waiting to fire: its kind, colour and cell. `on_board` = it is still sitting in that
# cell (tapped or swapped); false = it already left the board (matched, lifted or converted).
# `set_off` = another special covered it (IR-41). Check: test_special_effects.gd IR-41 chain tests.
class_name FireOrder
extends RefCounted

var kind: String = ""
var color: String = ""
var cell: Vector2i = Vector2i(-1, -1)
var on_board: bool = false
var set_off: bool = false
var launch: String = ""   # finale Rockets only (IR-16): "cell" or "edge"; "" for every other order
var line: int = -1        # an edge launch: the row (row Rocket) or column (column Rocket) it flies along
var finale_index: int = 0   # finale Rockets only (IR-183): 1 to N in draw order; 0 for every other order


func _init(special_kind: String = "", special_color: String = "", at: Vector2i = Vector2i(-1, -1), still_on_board: bool = false) -> void:
	kind = special_kind
	color = special_color
	cell = at
	on_board = still_on_board
