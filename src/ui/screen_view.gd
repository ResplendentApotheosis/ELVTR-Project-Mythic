# Base of the full-screen pages opened from the landing page (Journal, Guardians, How to play, Settings, Credits, AI use):
# a cream backdrop, a title, a scrolling content column and a BackButton. Children fill `content` and override refresh().
# Check: open any page from the landing page (tests/screens/test_screen_reach_ir317.gd) and press Back.
class_name ScreenView
extends Control

signal back_pressed

const CREAM_BG: Color = Color("F3E3BF")
const SIDE: int = 48

var content: VBoxContainer
var back_button: Button
var _title: Label


func _init(view_name: String, title: String) -> void:
	name = view_name
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP   # nothing under a page can be tapped
	var bg: ColorRect = ColorRect.new()
	bg.name = "Backdrop"
	bg.color = CREAM_BG
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, SIDE)
	margin.add_theme_constant_override("margin_top", 60)
	margin.add_theme_constant_override("margin_bottom", 48)
	add_child(margin)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 24)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(column)
	_title = UiKit.label(title, 0, "TitleLabel")
	_title.name = "TitleLabel"
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_title)
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.name = "Scroll"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(scroll)
	content = VBoxContainer.new()
	content.name = "Content"
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 20)
	scroll.add_child(content)
	back_button = UiKit.button("Back", true, Vector2(420, 110))
	back_button.name = "BackButton"
	back_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	back_button.pressed.connect(func() -> void: back_pressed.emit())
	column.add_child(back_button)


## Called each time the page opens; `save` is the scene's current save. Override to fill the page.
func refresh(_save: SaveService) -> void:
	pass


## A wrapping body Label that fills the column width.
static func body(text: String, size: int = UiKit.FONT_SMALL) -> Label:
	var l: Label = UiKit.label(text, size)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


## Frees every child of `box` now (so a refreshed page never holds two copies).
static func clear(box: Node) -> void:
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()


## IR-373 to IR-375: the owner gives sizes in PHONE px (14 px padding, 52 px pictures). This is how many layout px one phone px is.
## PROVISIONAL (OQ-399 a): the code cannot know the phone, so this is a straight line fitted to the two test phones
## (412 x 915 = 2.62, 538 x 802 = 2.39). A real phone window will replace it later.
static func unit(view: Vector2) -> float:
	if view.y <= 0.0:
		return 2.5
	return clampf(2.621 - 1.026 * (view.x / view.y - 0.4495), 2.0, 3.2)


## `phone_px` phone px in layout px for this page.
func px(phone_px: float) -> float:
	var view: Vector2 = size if size.x > 0.0 else get_viewport_rect().size
	return phone_px * ScreenView.unit(view)


## A banner row of the main pages: the plate picture with the Journal padding (14 px left, 12 px right, top and bottom).
## Returns the panel; its content row is `ScreenView.banner_row(panel)`.
func banner(node_name: String) -> PanelContainer:
	var panel: PanelContainer = PanelContainer.new()
	panel.name = node_name
	panel.theme_type_variation = "PlatePanel"
	panel.add_theme_stylebox_override("panel", UiKit.box("UI_PLATE"))   # the plate picture without the theme's own padding
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pad: MarginContainer = MarginContainer.new()
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.add_theme_constant_override("margin_left", roundi(px(14)))
	pad.add_theme_constant_override("margin_right", roundi(px(12)))
	pad.add_theme_constant_override("margin_top", roundi(px(12)))
	pad.add_theme_constant_override("margin_bottom", roundi(px(12)))
	panel.add_child(pad)
	var row: HBoxContainer = HBoxContainer.new()
	row.name = "Inner"
	row.add_theme_constant_override("separation", roundi(px(12)))
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.add_child(row)
	return panel


static func banner_row(panel: Control) -> HBoxContainer:
	return panel.get_child(0).get_child(0) as HBoxContainer
