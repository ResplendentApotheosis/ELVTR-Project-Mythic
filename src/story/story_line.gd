# One story line for the dialogue box (handoff section 18): splits `Name: "words"` into speaker and words
# (anything else is narration, speaker ""), picks the name ribbon's colour, and places the ribbon and the text.
# panel_line() uses a panel's own "speaker" field when it has one. Pure logic, no nodes. Check: run tests/story/test_story_line.gd.
class_name StoryLine
extends RefCounted

const TEXT_SIZE: int = 46          # font size of the words, in design pixels
const TEXT_WIDTH: float = 740.0    # the words wrap at this width
const RIBBON_WIDTH: float = 300.0
const RIBBON_PICTURE: Vector2 = Vector2(528, 183)   # ui_ribbon.png, used to keep the ribbon's shape
const RIBBON_INSET: float = 30.0   # from the box's left (or right) edge

## PROVISIONAL (AI, 19 Dec): ribbon colours from the mock-up. Only the green ribbon is a real picture; the
## others are hue-shifted in the engine. WHITE = the picture as it is (green).
const RIBBON_TINTS: Dictionary = {
	"Peafowl": Color.WHITE,
	"Monkey": Color.WHITE,
	"Proboscis Monkey": Color.WHITE,
	"Binturong": Color("3A78C8"),   # blue
	"Kancil": Color("D8962A"),      # gold
	"Red Panda": Color("C8402E"),   # red
}

static var _quote: RegEx = null


## {"speaker": "Red Panda", "words": "..."} for `Red Panda, already running: "..."`. A line that is not
## `Name: "words"` is narration: {"speaker": "", "words": <the whole text>}.
static func parse(text: String) -> Dictionary:
	if _quote == null:
		_quote = RegEx.new()
		_quote.compile("^\\s*([^:\"]+?)\\s*:\\s*\"(.*)\"\\s*$")
	var m: RegExMatch = _quote.search(text)
	if m == null:
		return {"speaker": "", "words": text}
	var speaker: String = m.get_string(1).split(",")[0].strip_edges()   # drop a stage direction after a comma
	return {"speaker": speaker, "words": m.get_string(2)}


## The speaker and words of one story panel. A panel with a "speaker" field (story scenes, e.g. level 25) uses
## it and its "text" as they are; otherwise the text is split by parse().
static func panel_line(panel: Dictionary) -> Dictionary:
	var text: String = String(panel.get("text", ""))
	var speaker: String = String(panel.get("speaker", "")).strip_edges()
	if speaker != "":
		return {"speaker": speaker, "words": text}
	return parse(text)


## The colour the green ribbon is shifted to for `speaker` (WHITE = no change, also for unknown speakers).
static func ribbon_tint(speaker: String) -> Color:
	return RIBBON_TINTS.get(speaker, Color.WHITE) as Color


## Where the name ribbon goes: 300 px wide, centred on the box's top edge, 30 px in from its left
## (or right, for a speaker on the right) edge.
static func ribbon_rect(box: Rect2, right_side: bool) -> Rect2:
	var size: Vector2 = Vector2(RIBBON_WIDTH, RIBBON_WIDTH * RIBBON_PICTURE.y / RIBBON_PICTURE.x)
	var x: float = box.end.x - RIBBON_INSET - size.x if right_side else box.position.x + RIBBON_INSET
	return Rect2(Vector2(x, box.position.y - size.y / 2.0), size)


## The width the words wrap at.
static func text_width() -> float:
	return TEXT_WIDTH


## True when a story panel says "side": "right" (the ribbon then sits on the box's top-right corner).
static func is_right_side(panel: Dictionary) -> bool:
	return String(panel.get("side", "")) == "right"
