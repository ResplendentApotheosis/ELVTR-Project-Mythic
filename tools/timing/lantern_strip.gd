# Makes a frame strip PNG of a lantern hit / light-up from the plan (no window): one column per time step, the lantern cell drawn
# from PictureTimeline.obstacle_pictures_at plus the float above it. Run: godot --headless --path . -s res://tools/timing/lantern_strip.gd -- <hp> <colour> <match colour> <out.png>
extends SceneTree

const L := preload("res://tests/helpers/lantern_v2.gd")
const S: int = 96


func _init() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var r: Dictionary = L.play(L.board_with([[4, 4, int(a[0]), a[1]]]), a[2])
	var frames: Array[float] = []
	var t: float = 0.08
	while t < 0.72:
		frames.append(t)
		t += 0.04
	var img: Image = Image.create(S * frames.size(), S * 2, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.35, 0.3, 0.25, 1.0))
	for i in range(frames.size()):
		for p in PictureTimeline.obstacle_pictures_at(r.steps, frames[i], r.obstacles):
			if (p.cell as Vector2i) == Vector2i(4, 4) and String(p.key).begins_with("OB08"):
				_put(img, String(p.key), i * S, S, float(p.alpha), float(p.scale))
		for p in PictureTimeline.lantern_floats_at(r.steps, frames[i]):
			_put(img, String(p.key), i * S, S - int(float(p.rise_cells) * S), float(p.alpha), 1.0)
	img.save_png(ProjectSettings.globalize_path(a[3]))
	print("saved ", a[3], " frames ", frames)
	quit()


func _put(dst: Image, key: String, x: int, y: int, alpha: float, scale: float) -> void:
	var src: Image = Image.load_from_file(ProjectSettings.globalize_path(ObstacleTheme.TEXTURES[key]))
	var size: int = int(S * scale)
	src.resize(size, size)
	src.convert(Image.FORMAT_RGBA8)
	for py in range(size):
		for px in range(size):
			var c: Color = src.get_pixel(px, py)
			c.a *= alpha
			var dx: int = x + px - (size - S) / 2
			var dy: int = y + py - (size - S) / 2
			if dx < 0 or dy < 0 or dx >= dst.get_width() or dy >= dst.get_height():
				continue
			dst.set_pixel(dx, dy, dst.get_pixel(dx, dy).blend(c))
