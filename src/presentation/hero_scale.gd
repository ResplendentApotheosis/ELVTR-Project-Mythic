# The one hero picture scale for every screen (IR-346): story, tutorial, pop-ups and landing page all read HERO_PICTURE_SCALE.
# It is applied to the whole 512 px picture, never to the visible part. Looks only; no nodes.
# Check: run tests/greybox/test_hero_scale_ir346.gd in GUT.
class_name HeroScale
extends RefCounted

## TRIAL (IR-368, owner trial 31 Dec 2026): screen pixels per picture pixel of the 512 px canvas in the 1080 x 1920 design view.
const HERO_PICTURE_SCALE: float = 1.05
## Each screen draws the heroes at this share of HERO_PICTURE_SCALE (pop-up and landing are PROVISIONAL, OQ-386 a). Landing 0.6: four heroes must fit one row (IR-376, OQ-394 c).
const SCREEN_FACTOR: Dictionary = {"story": 1.0, "tutorial": 1.0, "popup": 1.0, "landing": 0.6}
## The Proboscis Monkey is drawn this many times a hero.
const MONKEY_RATIO: float = 1.4
const CANVAS: float = 512.0
const DESIGN_VIEW: Vector2 = Vector2(1080.0, 1920.0)


## The shrink for a view smaller than the design view (the story's formula).
static func view_factor(view: Vector2) -> float:
	return clampf(minf(view.x / DESIGN_VIEW.x, view.y / DESIGN_VIEW.y), 0.1, 1.0)


## The drawn scale of a hero on `screen` ("story", "tutorial", "popup", "landing"), without the view factor.
static func screen_scale(screen: String, monkey: bool = false) -> float:
	return HERO_PICTURE_SCALE * float(SCREEN_FACTOR.get(screen, 1.0)) * (MONKEY_RATIO if monkey else 1.0)


## The side of the square a hero picture takes on `screen` in `view` (512 px canvas x scale x view factor).
static func square_side(screen: String, view: Vector2) -> float:
	return CANVAS * screen_scale(screen) * view_factor(view)
