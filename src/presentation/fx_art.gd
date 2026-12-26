# Loads the effect pictures in assets/fx/ (Orb ball, spark, dust puff, rocket flame, firecracker burst, wing swish, breaking
# pieces) and holds the small rules for using them. Looks only. A missing file gives a plain drawn shape, never null.
# Check: "$GODOT_BIN" --headless -s addons/gut/gut_cmdln.gd -gselect=test_fx_art_ir133_139_140_152 -gexit
class_name FxArt
extends RefCounted

const DIR: String = "res://assets/fx/"
const BURST_MIN_PX: float = 48.0   # the burst turns to mush below this
const SMALL_PX: float = 128.0      # under this size the _128 picture is used

const KINDS: Dictionary = {
	&"orb_ball": "fx_orb_ball", &"spark": "fx_spark", &"dust_puff": "fx_dust_puff",
	&"rocket_flame": "fx_rocket_flame", &"firecracker_burst": "fx_firecracker_burst", &"wing_swish": "fx_wing_swish",
	&"orb_glow": "fx_orb_glow", &"shockwave": "fx_shockwave",   # IR-219, IR-227: neutral white pictures, tinted in code
	&"hoof_1": "fx_hoof_1", &"hoof_2": "fx_hoof_2", &"hoof_3": "fx_hoof_3", &"hoof_4": "fx_hoof_4",   # IR-226 to IR-230: the four frames of each hero booster
	&"tail_1": "fx_tail_1", &"tail_2": "fx_tail_2", &"tail_3": "fx_tail_3", &"tail_4": "fx_tail_4",
	&"peach_1": "fx_peach_1", &"peach_2": "fx_peach_2", &"peach_3": "fx_peach_3", &"peach_4": "fx_peach_4",
	&"fan_1": "fx_fan_1", &"fan_2": "fx_fan_2", &"fan_3": "fx_fan_3", &"fan_4": "fx_fan_4",
}

# PROVISIONAL (AI, 22 Dec 2026): which breaking picture goes with which obstacle (the spec only says wood shards for a bramble).
const BREAKS: Dictionary = {
	"OB-06": "fx_break_rock", "OB-12": "fx_break_rock", "rock": "fx_break_rock", "stone": "fx_break_rock",
	"OB-03": "fx_break_goo", "OB-04": "fx_break_goo", "OB-10": "fx_break_goo", "goo": "fx_break_goo", "dew": "fx_break_goo", "moss": "fx_break_goo",
	"OB-17": "fx_break_dust", "OB-07": "fx_break_dust", "OB-05": "fx_break_dust", "gourd": "fx_break_dust", "mummy": "fx_break_dust", "shrine": "fx_break_dust",
	"OB-02": "fx_break_splinter", "OB-08": "fx_break_splinter", "crate": "fx_break_splinter", "bramble": "fx_break_splinter",
}

static var _cache: Dictionary = {}


## Loads every effect picture now (both sizes of each, and the breaking set), so nothing loads while a move plays (IR-165).
static func warm_up() -> void:
	for kind in KINDS:
		var name: String = String(KINDS[kind])
		_load(DIR + name + ".png")
		_load(DIR + name + "_128.png")
	for id in BREAKS:
		var name: String = String(BREAKS[id])
		_load(DIR + name + ".png")
		_load(DIR + name + "_128.png")


## Loads both sizes of one picture into the cache (IR-197).
static func load_both(name: String) -> void:
	_load(DIR + name + ".png")
	_load(DIR + name + "_128.png")


## True when the picture (either size) is in the cache.
static func is_cached(name: String) -> bool:
	return _cache.has(DIR + name + ".png") or _cache.has(DIR + name + "_128.png")


## Names (no folder, no size) of the cached pictures.
static func cached_names() -> Array[String]:
	var out: Array[String] = []
	for path in _cache:
		var n: String = String(path).get_file().get_basename()
		if n.ends_with("_128"):
			n = n.trim_suffix("_128")
		if not out.has(n):
			out.append(n)
	return out


## Test hook: empties the cache.
static func clear_cache() -> void:
	_cache.clear()


static func kind_name(kind: StringName) -> String:
	return String(KINDS.get(kind, "fx_spark"))


static func break_name(obstacle: String) -> String:
	var id: String = obstacle
	if id.length() == 4 and id.begins_with("OB"):   # the game writes "OB06", the table "OB-06"
		id = "OB-" + id.substr(2)
	return String(BREAKS.get(id, "fx_break_dust"))


static func is_fallback(name: String) -> bool:
	return not ResourceLoader.exists(DIR + name + ".png")


static func texture(name: String) -> Texture2D:
	return _load(DIR + name + ".png")


static func file_for_size(name: String, draw_px: float) -> String:
	return DIR + name + ("_128.png" if draw_px < SMALL_PX else ".png")


static func texture_for_size(name: String, draw_px: float) -> Texture2D:
	return _load(file_for_size(name, draw_px))


static func _load(path: String) -> Texture2D:
	if _cache.has(path):
		return _cache[path]
	FxPool.note_load()   # IR-165: counted when it happens while a move plays
	var tex: Texture2D = null
	if ResourceLoader.exists(path):
		tex = load(path) as Texture2D
	if tex == null:
		tex = _fallback_shape()
	_cache[path] = tex
	return tex


## A plain soft white disc, used only when a picture file is missing.
static func _fallback_shape() -> Texture2D:
	var img: Image = Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y in range(64):
		for x in range(64):
			var d: float = Vector2(x - 31.5, y - 31.5).length() / 32.0
			img.set_pixel(x, y, Color(1, 1, 1, clampf(1.0 - d, 0.0, 1.0)))
	return ImageTexture.create_from_image(img)


## The flame picture points DOWN, so a Rocket travelling down needs no turn.
static func flame_rotation(direction: Vector2) -> float:
	return Vector2(0, 1).angle_to(direction.normalized())


static func burst_draw_size(cell_px: float, footprint: int) -> float:
	return maxf(BURST_MIN_PX, cell_px * float(footprint))


## Brightens the cream swish so it glows.
static func swish_tint() -> Color:
	return Color(1.1, 1.08, 1.05)


## A darker strip laid under the swish: cream on the beige board is nearly invisible without it.
static func swish_backdrop() -> Color:
	return Color(0.30, 0.20, 0.10, 0.5)
