# Where things go in a full-screen story scene (IR-328): sprite centres (24% / 76% on a phone, 19% / 81% on an iPad, the middle for one sprite), one fixed scale for all heroes
# (the Monkey 1.4 times that, each villain, Pangolin and Guardian its own), feet 5% of the view height above the box, and the comic nudge.
# Pure maths, no nodes. Check: run tests/story/test_story_scale_ir328.gd and test_story_scene_sprites.gd; in the grey box play a story scene.
class_name StoryScene
extends RefCounted

const CANVAS: float = 512.0           # hero / mentor pictures are 512 x 512
const BASELINE: float = 494.0         # where the feet are in that canvas (from its top); kept for reference
const PHONE_PAIR: Array[float] = [0.24, 0.76]   # two sprites: centres as shares of the view width (phone)
const IPAD_PAIR: Array[float] = [0.19, 0.81]    # ... and on an iPad-shaped view
const PHONE_HEIGHT: float = 0.30      # tallest visible sprite = 30% of the view height (phone)
const IPAD_HEIGHT: float = 0.34       # ... 34% on an iPad-shaped view
const WIDTH_SHARE: float = 0.36       # widest visible sprite = 36% of the view width (the Monkey is exempt)
const FEET_SHARE: float = 0.05        # feet (bottom of the visible part) sit 5% of the view height above the box
const MONKEY_PREFIX: String = "MENTOR_MONKEY_"   # the Monkey is scaled by height only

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


## One fixed scale for every hero picture of every story page (IR-328), in screen pixels per picture pixel of the 512 px canvas (the visible part is NOT used).
## PROVISIONAL (AI, 29 Dec 2026): 0.85 makes the tallest hero pose 403 px and the widest 423 px in the 1080 x 1920 design view; the owner may change this one number.
const HERO_STORY_SCALE: float = HeroScale.HERO_PICTURE_SCALE
const MONKEY_STORY_RATIO: float = HeroScale.MONKEY_RATIO   # the Proboscis Monkey is drawn 1.4 times a hero (never above 1.5, IR-328)
const DESIGN_VIEW: Vector2 = Vector2(1080.0, 1920.0)
const EDGE_MARGIN_SHARE: float = 0.015  # a picture's visible part keeps this share of the view width clear of the left and right edge
## One fixed scale for each villain, Pangolin, Guardian and board picture used in a scene (screen px per picture px, design view); the same on every page and beat.
const STORY_SCALE_BY_KEY: Dictionary = {
	"VILLAIN_STONE_GOLEM": 1.15, "VILLAIN_CREEP_WRAITH": 1.15,
	"GUARDIAN_rat_cracked": 0.9, "GUARDIAN_rat_restored": 0.9,
	"PANGOLIN_freed": 1.4, "STORY_SLEEPING_PANGOLIN": 0.85,
	"FRAGMENT": 2.0,   # a 256 px picture; the scene entry's "scale": 0.5 makes it about the size of a fist held by the Monkey
}


## The drawn scale of picture `key` on a page: heroes HERO_STORY_SCALE, the Monkey 1.4 times that, a keyed picture its table entry. A view smaller than the design view scales all of them alike.
static func key_scale(key: String, view: Vector2) -> float:
	var shrink: float = clampf(minf(view.x / DESIGN_VIEW.x, view.y / DESIGN_VIEW.y), 0.1, 1.0)
	if STORY_SCALE_BY_KEY.has(key):
		return float(STORY_SCALE_BY_KEY[key]) * shrink
	if key.begins_with(MONKEY_PREFIX):
		return HERO_STORY_SCALE * MONKEY_STORY_RATIO * shrink
	return HERO_STORY_SCALE * shrink


## Where each sprite's whole picture (its canvas) is drawn, in the order of `keys`, drawn the normal way round:
## its own fixed scale, its visible part centred on its x centre (pair_centres, or single_centre for one sprite) but kept on screen,
## with the bottom of the visible part 5% of the view height above `box` (the feet of every character stand on that one line).
## A mirrored sprite uses mirrored_rect() on top of this.
static func page_sprite_rects(keys: Array[String], view: Vector2, box: Rect2) -> Array[Rect2]:
	var out: Array[Rect2] = []
	var centres: Array[float] = pair_centres(view)
	var feet_y: float = box.position.y - FEET_SHARE * view.y
	var margin: float = EDGE_MARGIN_SHARE * view.x
	for i in keys.size():
		var s: float = key_scale(keys[i], view)
		var cx: float = centres[i] if keys.size() == 2 else single_centre(view)
		var tex: Texture2D = sprite_texture(keys[i])
		var canvas: Vector2 = Vector2(tex.get_size()) if tex != null else Vector2(CANVAS, CANVAS)
		var vis: Rect2i = visible_rect(keys[i])
		var half: float = float(vis.size.x) * s / 2.0
		cx = clampf(cx, margin + half, maxf(view.x - margin - half, margin + half))   # a wide picture (the Monkey) moves in rather than being cut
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
