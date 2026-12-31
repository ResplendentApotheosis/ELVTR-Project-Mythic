# Compares a piece picture drawn at 50 px with and without mipmaps (experiment 1 of step 7): it draws the picture sliding 0.25 px at a time in a real window and prints
# how much the picture changes between neighbouring frames (a smaller number = less shimmer), plus the texture sizes and mipmap counts.
# Run (a window opens, throwaway): -s res://tools/timing/mip_probe.gd --path . --resolution 540x960. Check: two lines "mipmaps off / on: shimmer ...".
extends SceneTree

class Canvas extends Node2D:
	var tex: Texture2D
	var x: float = 100.0
	func _draw() -> void:
		draw_texture_rect(tex, Rect2(x, 100.0, 50.0, 50.0), false)

var _canvas: Canvas
var _sv: SubViewport


func _initialize() -> void:
	_sv = SubViewport.new()
	_sv.size = Vector2i(300, 300)
	_sv.transparent_bg = false
	_sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_sv)
	_canvas = Canvas.new()
	_sv.add_child(_canvas)
	_run.call_deferred()


func _run() -> void:
	for key in ["R", "Y", "B", "G", "crane", "orb"]:
		var src: Texture2D = ObstacleTheme.art_texture(key)
		print("%s source %s, mipmaps %s" % [key, str(src.get_size()), str(src.get_image().has_mipmaps())])
	for on in [false, true]:
		DebugSwitches.PIECE_MIPMAPS = on
		MipTextures.clear()
		var total: float = 0.0
		for key in ["R", "Y", "B", "G"]:
			total += await _shimmer(key)
		print("mipmaps %s: shimmer %.1f (sum of changes between frames, 4 pieces)" % ["on" if on else "off", total])
	quit()


func _shimmer(key: String) -> float:
	_canvas.tex = ObstacleTheme.art_texture(key)
	_canvas.texture_filter = DebugSwitches.piece_filter()
	var prev: Image = null
	var sum: float = 0.0
	for i in range(0, 17):
		_canvas.x = 100.0 + 0.25 * float(i)
		_canvas.queue_redraw()
		await process_frame
		await process_frame
		var img: Image = _sv.get_texture().get_image()
		if prev != null:
			# the picture moved 0.25 px: compare the NEW frame with the old one shifted nothing; a smooth picture changes the same small amount each step
			for y in range(100, 150):
				for xx in range(98, 154):
					sum += absf(img.get_pixel(xx, y).get_luminance() - prev.get_pixel(xx, y).get_luminance())
		prev = img
	return sum
