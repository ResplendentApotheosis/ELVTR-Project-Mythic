# Where things go in a full-screen story scene (level 25, owner decision 20 Dec 2026): each character sprite is
# drawn 1.3x, its feet 95 px above the dialogue box, its "x" measured on the 1080-wide design and moved so it
# keeps its place relative to the screen centre on any screen shape. Pure maths, no nodes.
# Check: run tests/story/test_story_scene_beat25.gd; in the grey box win level 25 and watch the scene.
class_name StoryScene
extends RefCounted

const SPRITE_SCALE: float = 1.3       # sprites are drawn 1.3x their 512 px canvas
const FEET_ABOVE_BOX: float = 95.0    # the feet line sits this far above the box's top edge
const CANVAS: float = 512.0           # hero / mentor pictures are 512 x 512
const BASELINE: float = 494.0         # where the feet are in that canvas (from its top)


## The on-screen rectangle of a sprite whose centre is at design x `x` (0-1080), for view `view` and box `box`.
static func sprite_rect(x: float, view: Vector2, box: Rect2) -> Rect2:
	var side: float = CANVAS * SPRITE_SCALE
	var centre_x: float = view.x / 2.0 + (x - UiLayout.DESIGN_SIZE.x / 2.0)
	var feet_y: float = box.position.y - FEET_ABOVE_BOX
	return Rect2(Vector2(centre_x - side / 2.0, feet_y - BASELINE * SPRITE_SCALE), Vector2(side, side))
