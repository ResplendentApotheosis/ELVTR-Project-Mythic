# Draws the cart roll-off at fixed times (real window) and saves one picture per time plus a joined strip under screenshots/cart_roll/.
# Usage: "$GODOT_BIN" --path . --resolution 540x960 -s res://tools/timing/cart_roll_strip.gd
# Check: prints "STRIP DONE"; open screenshots/cart_roll/strip.png and look at the spokes.
extends SceneTree

const TIMES: Array[float] = [0.0, 0.2, 0.34, 0.45, 0.55, 0.65, 0.75, 0.85]


func _initialize() -> void:
	var _w: Texture2D = load(CartView.WHEEL_TEXTURE)
	var _d: Texture2D = load(CartView.DUST_TEXTURE)
	print("TEX ", _w.get_size(), " ", _d.get_size())
	var bg: ColorRect = ColorRect.new()
	bg.color = Color(0.25, 0.4, 0.25)
	bg.size = Vector2(1080, 1920)
	root.add_child(bg)
	var fx_root: Node2D = Node2D.new()
	root.add_child(fx_root)
	var board: Rect2 = Rect2(0, 200, 1080, 1080)
	var foot: Rect2 = Rect2(120, 600, 256, 256)
	var fx: CartFx = CartFx.roll_off(fx_root, foot, board, "right", 128.0, CartView.ROLL_SECONDS)
	fx.set_process(false)
	DirAccess.make_dir_recursive_absolute("res://screenshots/cart_roll")
	var tiles: Array[Image] = []
	var zooms: Array[Image] = []
	for t in TIMES:
		fx._time = t
		fx.queue_redraw()
		await process_frame
		await process_frame
		var img: Image = root.get_texture().get_image()
		print(img.get_size(), " ", root.size)
		img = img.get_region(Rect2i(0, 250, mini(540, img.get_width()), 220))
		img.save_png("res://screenshots/cart_roll/t_%03d.png" % int(t * 100.0))
		tiles.append(img)
		var wc: Vector2 = (CartView.wheel_poses(foot, board, "right", t)[0].center as Vector2) * 0.5
		var zoom: Image = root.get_texture().get_image().get_region(Rect2i(int(wc.x) - 30, int(wc.y) - 40, 60, 80))
		zoom.resize(240, 320, Image.INTERPOLATE_NEAREST)
		zooms.append(zoom)
		print("t=%.2f wheel_rot=%.3f" % [t, float(CartView.roll_frame(foot, board, "right", t).wheel_rotation)])
	var strip: Image = Image.create(540 * 2, 220 * 4, false, Image.FORMAT_RGBA8)
	for i in range(tiles.size()):
		strip.blit_rect(tiles[i], Rect2i(0, 0, 540, 220), Vector2i((i % 2) * 540, (i / 2) * 220))
	strip.save_png("res://screenshots/cart_roll/strip.png")
	var zs: Image = Image.create(240 * 8, 320, false, Image.FORMAT_RGBA8)
	for i in range(zooms.size()):
		zs.blit_rect(zooms[i], Rect2i(0, 0, 240, 320), Vector2i(i * 240, 0))
	zs.save_png("res://screenshots/cart_roll/wheel_zoom.png")
	print("STRIP DONE")
	quit(0)
