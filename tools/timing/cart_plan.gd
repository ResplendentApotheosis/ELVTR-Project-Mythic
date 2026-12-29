# Prints the plan of the IR-297 test move (cart at column 1). Check: run with -s res://tools/timing/cart_plan.gd; see the cart_roll_off line and the still time.
extends SceneTree

const BB := preload("res://tests/helpers/board_builder.gd")


func _initialize() -> void:
	var board: BoardModel = BB.blank(9, 9, 1)
	board.palette = BB.spread_palette()
	board.moves = 10
	BB.add_cart(board, 1, 3, {"R": 3})
	board.goals = ["OB05"]
	BB.put(board, "R", [[0, 5], [1, 5], [2, 6]])
	var before: Dictionary = BoardSnapshot.piece_grid(board)
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(2, 6), Vector2i(2, 5))
	var steps: Array[Dictionary] = AnimationSteps.build(events, before, board)
	var st: Array[float] = AnimationSteps.start_times(steps)
	for i in range(steps.size()):
		print("#%d %s %.3f-%.3f" % [i, steps[i].type, st[i], st[i] + float(steps[i].get("duration", 0.0))])
	print("still %.3f total %.3f" % [AnimationSteps.still_time(steps), AnimationSteps.total_duration(steps)])
	quit()
