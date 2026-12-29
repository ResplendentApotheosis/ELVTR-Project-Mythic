# Plays a finished cart's roll in a real view and prints the CartFx nodes every frame (kind, centre x, wheel turn, age). Check: run with -s res://tools/timing/cart_probe.gd.
extends SceneTree

const BB := preload("res://tests/helpers/board_builder.gd")


func _initialize() -> void:
	var board: BoardModel = BB.blank(9, 9, 1)
	board.palette = BB.spread_palette()
	board.moves = 10
	BB.add_cart(board, 1, 3, {"R": 3})
	board.goals = ["OB05"]
	BB.put(board, "R", [[0, 5], [1, 5], [2, 6]])
	var view: GreyboxBoardView = GreyboxBoardView.new()
	root.add_child(view)
	await process_frame
	view.setup(board)
	var q: AnimationQueue = AnimationQueue.new()
	q.stage = view
	root.add_child(q)
	var before: Dictionary = BoardSnapshot.piece_grid(board)
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(2, 6), Vector2i(2, 5))
	q.play(events, before, board)
	var frames: int = 0
	while q.is_playing() and frames < 600:
		await process_frame
		frames += 1
		var todo: Array[Node] = [view]
		while not todo.is_empty():
			var n: Node = todo.pop_back()
			for c in n.get_children():
				todo.append(c)
			if n is CartFx:
				print("frame %d  %s  kind=%s x=%.1f wheel=%.2f time=%.3f queued=%s" % [frames, n.name, n.kind(), n.center_x(), n.wheel_rotation(), n._time, n.is_queued_for_deletion()])
	print("done after %d frames" % frames)
	quit()
