# One story line for the dialogue box (handoff section 18): splits `Name: "words"` into speaker and words
# (anything else is narration, speaker ""), picks the name ribbon's colour, places the ribbon and the text, and
# picks the text size that fits (fit_text_size). panel_line() uses a panel's own "speaker" field when it has one.
# Pure logic, no nodes. Check: run tests/story/test_story_line.gd and tests/story/test_story_lines_fit.gd.
class_name StoryLine
extends RefCounted

## Owner decisions, 20 Dec 2026: sizes are shares of the box, so every story box looks the same.
const TEXT_WIDTH: float = 740.0      # the words wrap at this width on the 940-wide box
const BOX_WIDTH: float = 940.0
const TEXT_TOP: float = 0.17         # the text area starts 17% down the box (just under the ribbon)...
const TEXT_BOTTOM: float = 0.90      # ...and ends 90% down it
const MAX_TEXT_SHARE: float = 0.046  # biggest text size = 4.6% of the box width (43 on 940)
const MIN_TEXT_SHARE: float = 0.034  # smallest text size = 3.4% of the box width (32 on 940)
const MAX_LINE_CHARS: int = 140      # a longer story page must be split into two pages
## How the words wrap: at spaces (and at line breaks in the text). The story view draws with the same flags.
const WRAP_FLAGS: int = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND
const RIBBON_SHARE: float = 0.38     # ribbon width = 38% of the box width
const RIBBON_PICTURE: Vector2 = Vector2(528, 183)   # ui_ribbon.png, used to keep the ribbon's shape
const RIBBON_INSET: float = 30.0   # from the box's left (or right) edge
const SKIP_ABOVE: float = 20.0     # the Skip button's bottom edge sits this far above the box's top edge

## PROVISIONAL (AI, 19 Dec): ribbon colours from the mock-up. Only the green ribbon is a real picture; the
## others are hue-shifted in the engine. WHITE = the picture as it is (green).
const RIBBON_TINTS: Dictionary = {
	"Peafowl": Color.WHITE,
	"Monkey": Color.WHITE,
	"Proboscis Monkey": Color.WHITE,
	"Binturong": Color("3A78C8"),   # blue
	"Kancil": Color("D8962A"),      # gold
	"Red Panda": Color("C8402E"),   # red
	"Pangolin": Color("D98A1F"),       # warm amber (20 Dec 2026)
	"Creep Wraith": Color("5A2A78"),   # dark purple
	"Stone Golem": Color("6E6258"),    # grey brown
	"Rat": Color("D9B27A"),            # warm sand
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


## Where the name ribbon goes: 38% of the box wide (shape kept), centred on the box's top edge, 30 px in from
## its left (or right, for a speaker on the right) edge.
static func ribbon_rect(box: Rect2, right_side: bool) -> Rect2:
	var w: float = box.size.x * RIBBON_SHARE
	var size: Vector2 = Vector2(w, w * RIBBON_PICTURE.y / RIBBON_PICTURE.x)
	var x: float = box.end.x - RIBBON_INSET - size.x if right_side else box.position.x + RIBBON_INSET
	return Rect2(Vector2(x, box.position.y - size.y / 2.0), size)


## Where the Skip button goes (owner decision 20 Dec 2026, second round): above the box, its bottom edge
## SKIP_ABOVE px over the box's top edge, at the corner opposite the ribbon, RIBBON_INSET px in from that corner.
## `right_side_ribbon` true = the ribbon is on the right, so Skip sits on the left.
static func skip_rect(box: Rect2, size: Vector2, right_side_ribbon: bool) -> Rect2:
	var x: float = box.position.x + RIBBON_INSET if right_side_ribbon else box.end.x - RIBBON_INSET - size.x
	return Rect2(Vector2(x, box.position.y - SKIP_ABOVE - size.y), size)


## The width the words wrap at on the 940-wide box.
static func text_width() -> float:
	return TEXT_WIDTH


## Where the words go inside `box`: from 17% to 90% down it, 740/940 of its width, centred sideways.
static func text_rect(box: Rect2) -> Rect2:
	var w: float = box.size.x * TEXT_WIDTH / BOX_WIDTH
	var top: float = box.position.y + box.size.y * TEXT_TOP
	var h: float = box.size.y * (TEXT_BOTTOM - TEXT_TOP)
	return Rect2(Vector2(box.position.x + (box.size.x - w) / 2.0, top), Vector2(w, h))


## The biggest text size for a box `box_width` wide (43 for 940).
static func max_text_size(box_width: float) -> int:
	return roundi(box_width * MAX_TEXT_SHARE)


## The smallest text size for a box `box_width` wide (32 for 940).
static func min_text_size(box_width: float) -> int:
	return roundi(box_width * MIN_TEXT_SHARE)


## How much room `words` take at `font_size`, wrapped to `width` exactly the way the story view draws them.
static func text_size(words: String, width: float, font_size: int) -> Vector2:
	return UiKit.font().get_multiline_string_size(words, HORIZONTAL_ALIGNMENT_CENTER, width, font_size, -1, WRAP_FLAGS)


## The text size the words are drawn at in `box`: the biggest size (max_text_size down to min_text_size, in 1 px
## steps) whose wrapped words fit text_rect(box). 0 = they don't fit even at the smallest size (split the page).
static func fit_text_size(words: String, box: Rect2) -> int:
	var area: Rect2 = text_rect(box)
	var s: int = max_text_size(box.size.x)
	while s >= min_text_size(box.size.x):
		var need: Vector2 = text_size(words, area.size.x, s)
		if need.y <= area.size.y and need.x <= area.size.x + 0.5:
			return s
		s -= 1
	return 0


## True when a story panel says "side": "right" (the ribbon then sits on the box's top-right corner).
static func is_right_side(panel: Dictionary) -> bool:
	return String(panel.get("side", "")) == "right"
