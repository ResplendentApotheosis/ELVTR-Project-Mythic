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
