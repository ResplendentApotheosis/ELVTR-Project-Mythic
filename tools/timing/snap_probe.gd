# Experiment 2 of step 7: how much a 50 px piece picture changes between frames while it slides 0.25 px at a time, with the viewport pixel-snap settings off and on, at a given window width.
# Run (a window opens): --path . --resolution 412x892 -s res://tools/timing/snap_probe.gd   and again with --resolution 538x1000. Check: two lines "snap off / on: ...".
# Smaller "change per step" and more "steps with no change" mean the picture jumps whole pixels (less shimmer, more stepping); a big number means it shimmers.
extends SceneTree

class Canvas extends Node2D:
	var tex: Texture2D
	var x: float = 100.0
	func _draw() -> void:
		draw_texture_rect(tex, Rect2(x, 100.0, 50.0, 50.0), false)

var _canvas: Canvas


func _initialize() -> void:
	_canvas = Canvas.new()
	root.add_child(_canvas)
	_run.call_deferred()


func _run() -> void:
	print("window ", root.size, " content scale ", root.content_scale_size, " factor ", root.get_final_transform().get_scale())
	for on in [false, true]:
		DebugSwitches.VIEWPORT_PIXEL_SNAP = on
		DebugSwitches.apply_to(root)
		var changes: Array[float] = []
		_canvas.tex = ObstacleTheme.art_texture("R")
		var prev: Image = null
		for i in range(0, 25):
			_canvas.x = 100.0 + 0.25 * float(i)
			_canvas.queue_redraw()
			await process_frame
			await process_frame
			var img: Image = root.get_texture().get_image()
			if prev != null:
				var sum: float = 0.0
				for y in range(20, 120):
					for xx in range(20, 120):
						sum += absf(img.get_pixel(xx, y).get_luminance() - prev.get_pixel(xx, y).get_luminance())
				changes.append(sum)
			prev = img
		var still: int = 0
		var total: float = 0.0
		for c in changes:
			total += c
			if c < 0.01:
				still += 1
		print("snap %s: total change %.1f over %d steps, %d steps with no change" % ["on" if on else "off", total, changes.size(), still])
	quit()
