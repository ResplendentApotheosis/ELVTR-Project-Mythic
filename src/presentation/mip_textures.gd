# Mipmapped copies of picture textures, made at run time (the import files under assets/ are never touched). A 256-512 px picture drawn at about 50 px
# shimmers when it moves; a copy with mipmaps drawn with a trilinear filter does not. Used when DebugSwitches.PIECE_MIPMAPS is on (experiment, step 7 item 1).
# Check: run tests/presentation/test_shiver_tool_ir360.gd, or tools/timing/mip_probe.gd (prints sizes and mipmap counts).
class_name MipTextures
extends RefCounted

static var _copies: Dictionary = {}   # source texture instance id -> {"src": Texture2D, "copy": Texture2D}
static var made: int = 0               # how many copies were built (for the probe)


## `tex` itself when the switch is off or the picture cannot be copied; else its cached copy with mipmaps.
static func for_texture(tex: Texture2D) -> Texture2D:
	if tex == null or not DebugSwitches.PIECE_MIPMAPS:
		return tex
	var id: int = tex.get_instance_id()
	var hit: Variant = _copies.get(id)
	if hit != null and (hit as Dictionary).src == tex:
		return (hit as Dictionary).copy as Texture2D
	var copy: Texture2D = _make(tex)
	_copies[id] = {"src": tex, "copy": copy}
	return copy


static func _make(tex: Texture2D) -> Texture2D:
	var img: Image = tex.get_image()
	if img == null or img.is_empty():
		return tex
	img = img.duplicate() as Image   # never change the image the engine holds
	if img.is_compressed():
		if img.decompress() != OK:
			return tex
	if img.get_width() < 2 or img.get_height() < 2:
		return tex
	if not img.has_mipmaps():
		img.generate_mipmaps()
	made += 1
	return ImageTexture.create_from_image(img)


static func clear() -> void:
	_copies.clear()
	made = 0
