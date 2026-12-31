# Shared helpers for the main-page layout tests (IR-373 to IR-376, 31 Dec 2026): opens the REAL greybox scene on a throwaway save at 412x915 or 538x802
# and measures rects in PHONE px (virtual px divided by view width / phone width; OQ-399 (a)). Not a test file (no test_ prefix).
# Check: used by test_journal_ir373.gd, test_guardians_ir374.gd, test_how_to_play_ir375.gd, test_landing_heroes_ir376.gd.
extends "res://tests/helpers/screen_base.gd"

## name -> [view size of the scene (as screen_base PHONE_SIZES), phone width in px]
const PRIMARY: Dictionary = {
	"412x915": [Vector2(1080, 1080.0 * 915.0 / 412.0), 412.0],
	"538x802": [Vector2(1920.0 * 538.0 / 802.0, 1920), 538.0],
}
const TOL: float = 2.0   # phone px (OQ-399 (a), AI PROVISIONAL)

var scene: Control = null


func vp_of(size_name: String) -> Vector2:
	return (PRIMARY[size_name] as Array)[0]


## Phone px per virtual px: 1.0 virtual px is this many phone px.
func to_phone(size_name: String) -> float:
	var a: Array = PRIMARY[size_name]
	return float(a[1]) / (a[0] as Vector2).x


## Opens `screen_name` ("journal", "guardians", "how_to_play") at the size; returns the view node found by `view_class_name`.
func open_screen(screen_name: String, view_class_name: String, size_name: String, values: Dictionary = {}) -> Node:
	scene = await open_home(values, vp_of(size_name))
	if not scene.has_method("show_screen"):
		fail_test("missing API: GreyboxScene.show_screen")
		return null
	scene.call("show_screen", screen_name)
	await frames(4)
	var view: Node = scene.find_child(view_class_name, true, false)
	if view == null:
		fail_test("no %s after show_screen(%s)" % [view_class_name, screen_name])
	return view


func grect(n: Node) -> Rect2:
	return (n as Control).get_global_rect()


## `inner` inside `outer` with `slack` virtual px.
func inside(inner: Rect2, outer: Rect2, slack: float = 1.0) -> bool:
	return outer.grow(slack).encloses(inner)


## True when the text of `label` fits its rect (wrapped at its width when it wraps; one line otherwise).
func text_fits(label: Label) -> bool:
	if label.text == "" or label.size.x <= 0.0:
		return true
	var font: Font = label.get_theme_font("font")
	var fs: int = label.get_theme_font_size("font_size")
	var wrap: bool = label.autowrap_mode != TextServer.AUTOWRAP_OFF
	var need: Vector2 = font.get_multiline_string_size(label.text, label.horizontal_alignment, label.size.x if wrap else -1.0, fs)
	return need.x <= label.size.x + 1.0 and need.y <= label.size.y + 2.0


func labels_under(root: Node) -> Array[Label]:
	var out: Array[Label] = []
	for n in root.find_children("*", "Label", true, false):
		if (n as Label).is_visible_in_tree() and (n as Label).text != "":
			out.append(n as Label)
	return out


func children_named(root: Node, prefix: String) -> Array[Node]:
	var out: Array[Node] = []
	for n in root.find_children(prefix + "*", "", true, false):
		out.append(n)
	return out
