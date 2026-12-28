# Prints the staged events of a 3-Rocket finale (what FinaleStages makes of the logic's list). Check: prints each event type with its cells.
extends SceneTree

const BB := preload("res://tests/helpers/board_builder.gd")


func _initialize() -> void:
	var b: BoardModel = BB.blank(9, 9, 1)
	b.palette = BB.spread_palette()
	b.moves = 3
	var before: Dictionary = BoardSnapshot.piece_grid(b)
	var ev: Array[BoardEvent] = MatchResolver.fire_finale(b, ["rocket_row", "rocket_row", "rocket_row"], [Vector2i(4, 6), Vector2i(4, 4), Vector2i(4, 2)])
	print("real:")
	for e in ev:
		print("  ", e.type, " ", e.cell, " n=", e.cells.size(), " ", str(e.data).substr(0, 60))
	var out: Array[BoardEvent] = FinaleStages.stage(ev, before, 9, 9)
	print("staged:")
	for e in out:
		print("  ", e.type, " ", e.cell, " n=", e.cells.size(), " ", str(e.data).substr(0, 60))
	quit()
