# Where things go in a full-screen story scene (level 25; owner decisions 20 Dec 2026, second round): sprite
# centres (24% / 76% on a phone, 19% / 81% on an iPad, the middle for one sprite), one shared sprite scale from
# each picture's visible (non-see-through) part, feet 5% of the view height above the box, and the comic nudge.
# Pure maths, no nodes. Check: run tests/story/test_story_scene_sprites.gd; in the grey box win level 25.
class_name StoryScene
extends RefCounted

const CANVAS: float = 512.0           # hero / mentor pictures are 512 x 512
const BASELINE: float = 494.0         # where the feet are in that canvas (from its top); kept for reference
const PHONE_PAIR: Array[float] = [0.24, 0.76]   # two sprites: centres as shares of the view width (phone)
const IPAD_PAIR: Array[float] = [0.19, 0.81]    # ... and on an iPad-shaped view
const PHONE_HEIGHT: float = 0.30      # tallest visible sprite = 30% of the view height (phone)
const IPAD_HEIGHT: float = 0.34       # ... 34% on an iPad-shaped view
const WIDTH_SHARE: float = 0.36       # widest visible sprite = 36% of the view width (the Monkey is exempt)
const MIN_GAP_SHARE: float = 0.10     # two sprites: at least 10% of the view width between their visible parts
const FEET_SHARE: float = 0.05        # feet (bottom of the visible part) sit 5% of the view height above the box
const MONKEY_PREFIX: String = "MENTOR_MONKEY_"   # the Monkey is scaled by height only
const HEIGHT_ONLY: Array[String] = ["PANGOLIN_freed"]   # also scaled by height only (a wide picture, drawn at the normal height)

static var _visible: Dictionary = {}  # key -> Rect2i, each picture measured once


## The picture for a story sprite key: CharacterArt first (heroes, villains, guardians, PANGOLIN_freed...), then the
## board pictures of ObstacleTheme (e.g. FRAGMENT). null when the key is unknown.
static func sprite_texture(key: String) -> Texture2D:
	var tex: Texture2D = CharacterArt.texture(key)
	if tex == null:
		tex = ObstacleTheme.art_texture(key)
	return tex


## A sprite entry's own size factor: its "scale" field, 1.0 when it has none.
static func sprite_scale_factor(sprite: Dictionary) -> float:
	return float(sprite.get("scale", 1.0))


## Only the level 50 scene is followed by the celebration (owner decision 20 Dec 2026).
static func celebration_after(level: int) -> bool:
	return level == 50


## True on an iPad-shaped view (wider than 2:3); 9:16 and taller phones are false.
static func is_wide(view: Vector2) -> bool:
	return view.y > 0.0 and view.x / view.y > 2.0 / 3.0


## The x centres of two sprites, left then right.
static func pair_centres(view: Vector2) -> Array[float]:
	var shares: Array[float] = IPAD_PAIR if is_wide(view) else PHONE_PAIR
	return [view.x * shares[0], view.x * shares[1]]


## The x centre of a sprite that stands alone.
static func single_centre(view: Vector2) -> float:
	return view.x / 2.0


static func max_sprite_height(view: Vector2) -> float:
	return view.y * (IPAD_HEIGHT if is_wide(view) else PHONE_HEIGHT)


static func max_sprite_width(view: Vector2) -> float:
	return view.x * WIDTH_SHARE


## The visible (non-see-through) part of picture `key`, in picture pixels (Image.get_used_rect), measured once.
## Rect2i() when the picture is missing.
static func visible_rect(key: String) -> Rect2i:
	if _visible.has(key):
		return _visible[key] as Rect2i
	var r: Rect2i = Rect2i()
	var tex: Texture2D = sprite_texture(key)
	if tex != null:
		var img: Image = tex.get_image()
		if img != null:
			if img.is_compressed():
				img.decompress()
			r = img.get_used_rect()
	_visible[key] = r
	return r


## One scale shared by every sprite of a page: the smallest of each sprite's own scale (visible height up to
## max_sprite_height, and visible width up to max_sprite_width except for the Monkey). With two sprites the scale is
## made smaller, if needed, so their visible parts stay at least 10% of the view width apart.
static func sprite_scale(keys: Array[String], view: Vector2) -> float:
	var s: float = INF
	for key in keys:
		var r: Rect2i = visible_rect(key)
		if r.size.x <= 0 or r.size.y <= 0:
			continue
		var own: float = max_sprite_height(view) / float(r.size.y)
		if not key.begins_with(MONKEY_PREFIX) and not HEIGHT_ONLY.has(key):
			own = minf(own, max_sprite_width(view) / float(r.size.x))
		s = minf(s, own)
	if s == INF:
		return 1.0
	if keys.size() == 2:
		var centres: Array[float] = pair_centres(view)
		var widths: float = float(visible_rect(keys[0]).size.x + visible_rect(keys[1]).size.x)
		var room: float = (centres[1] - centres[0]) - view.x * MIN_GAP_SHARE   # what the two half-widths may use
		if widths > 0.0 and widths * s / 2.0 > room:
			s = maxf(room, 0.0) * 2.0 / widths
	return s


## Where each sprite's whole picture (its canvas) is drawn, in the order of `keys`, drawn the normal way round:
## its visible part centred on its x centre (pair_centres, or single_centre for one sprite) with the bottom of
## the visible part 5% of the view height above `box`. A mirrored sprite uses mirrored_rect() on top of this.
static func page_sprite_rects(keys: Array[String], view: Vector2, box: Rect2) -> Array[Rect2]:
	var out: Array[Rect2] = []
	var s: float = sprite_scale(keys, view)
	var centres: Array[float] = pair_centres(view)
	var feet_y: float = box.position.y - FEET_SHARE * view.y
	for i in keys.size():
		var cx: float = centres[i] if keys.size() == 2 else single_centre(view)
		var tex: Texture2D = sprite_texture(keys[i])
		var canvas: Vector2 = Vector2(tex.get_size()) if tex != null else Vector2(CANVAS, CANVAS)
		var vis: Rect2i = visible_rect(keys[i])
		var vis_centre_x: float = (vis.position.x + vis.size.x / 2.0) * s
		var vis_bottom: float = float(vis.end.y) * s
		out.append(Rect2(Vector2(cx - vis_centre_x, feet_y - vis_bottom), canvas * s))
	return out


## Like page_sprite_rects, for sprite entries ({"key", "scale"?, ...}): the same shared scale and centres, but an
## entry with "scale" 0.5 is drawn half as tall, its feet on the same line and its visible part on the same centre.
static func page_sprites_rects(sprites: Array, view: Vector2, box: Rect2) -> Array[Rect2]:
	var keys: Array[String] = []
	for sp in sprites:
		keys.append(String((sp as Dictionary).get("key", "")))
	var rects: Array[Rect2] = page_sprite_rects(keys, view, box)
	var feet_y: float = box.position.y - FEET_SHARE * view.y
	for i in rects.size():
		var f: float = sprite_scale_factor(sprites[i] as Dictionary)
		if f == 1.0:
			continue
		var r: Rect2 = rects[i]
		var vis: Rect2i = visible_rect(keys[i])
		var full: float = r.size.x / float(maxi(sprite_texture(keys[i]).get_width(), 1))   # screen px per picture px
		var cx: float = r.position.x + (vis.position.x + vis.size.x / 2.0) * full           # the visible centre stays
		var k: float = full * f
		rects[i] = Rect2(Vector2(cx - (vis.position.x + vis.size.x / 2.0) * k, feet_y - float(vis.end.y) * k), r.size * f)
	return rects


## The canvas rect for drawing sprite `key` flipped sideways so its visible part lands where `rect` (from
## page_sprite_rects) puts it unflipped: flipping moves the visible part from x to (canvas width - x - w).
static func mirrored_rect(key: String, rect: Rect2) -> Rect2:
	var tex: Texture2D = sprite_texture(key)
	var vis: Rect2i = visible_rect(key)
	if tex == null or tex.get_width() <= 0:
		return rect
	var k: float = rect.size.x / float(tex.get_width())
	var shift: float = (2.0 * vis.position.x + vis.size.x - tex.get_width()) * k
	return Rect2(rect.position + Vector2(shift, 0.0), rect.size)


## Where a full-screen comic picture of size `image` goes on `view`. On an iPad-shaped view the picture is
## made 2 x `nudge_x` wider (shape kept) and moved `nudge_x` to the right, so it still covers the whole view;
## on 9:16 and taller phones the nudge is ignored (plain UiLayout.cover_rect).
## PROVISIONAL (AI, 20 Dec): nudge_x is in view pixels; the picture grows just enough that no gap opens.
static func comic_rect(image: Vector2, view: Vector2, nudge_x: float) -> Rect2:
	var plain: Rect2 = UiLayout.cover_rect(image, view)
	if not is_wide(view) or nudge_x == 0.0 or plain.size.x <= 0.0:
		return plain
	var n: float = absf(nudge_x)
	var k: float = (plain.size.x + 2.0 * n) / plain.size.x
	var size: Vector2 = plain.size * k
	var pos: Vector2 = (view - size) / 2.0 + Vector2(nudge_x, 0.0)
	return Rect2(pos, size)
