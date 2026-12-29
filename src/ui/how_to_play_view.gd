# The How to play page (IR-312): three tabs (Specials, Combos, Boosters). Every text comes from HowToPlayModel (data/ui/how_to_play.json).
# A special's small picture is the real piece drawn at a small size. Check: tests/screens/test_how_to_play_ir312.gd.
class_name HowToPlayView
extends ScreenView

var _tabs: Array[Button] = []
var _pages: Array[VBoxContainer] = []


func _init() -> void:
	super("HowToPlayView", "How to play")
	var bar: HBoxContainer = HBoxContainer.new()
	bar.name = "TabBar"
	bar.add_theme_constant_override("separation", 10)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(bar)
	var names: Array = HowToPlayModel.tabs()
	for i in range(names.size()):
		var tab: Button = UiKit.button(String(names[i]), true, Vector2(0, 100))
		tab.name = "%sTab" % names[i]
		tab.toggle_mode = true
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab.pressed.connect(_open_tab.bind(i))
		bar.add_child(tab)
		_tabs.append(tab)
		var page: VBoxContainer = VBoxContainer.new()
		page.name = "%sPage" % names[i]
		page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		page.add_theme_constant_override("separation", 18)
		content.add_child(page)
		_pages.append(page)
	_fill_specials(_pages[0])
	_fill_combos(_pages[1])
	_fill_boosters(_pages[2])
	_open_tab(0)


func refresh(_save: SaveService) -> void:
	_open_tab(0)


func _open_tab(index: int) -> void:
	for i in range(_pages.size()):
		_pages[i].visible = i == index
		_tabs[i].set_pressed_no_signal(i == index)


func _entry(head: String, text: String, side: Control = null) -> Control:
	var panel: PanelContainer = PanelContainer.new()
	panel.theme_type_variation = "PlatePanel"
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(row)
	if side != null:
		row.add_child(side)
	var col: VBoxContainer = VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var title: Label = ScreenView.body(head, UiKit.FONT_BODY)
	title.add_theme_color_override("font_color", UiKit.NUMBER_RED)
	col.add_child(title)
	col.add_child(ScreenView.body(text))
	row.add_child(col)
	return panel


func _fill_specials(page: VBoxContainer) -> void:
	for s in HowToPlayModel.specials():
		var d: Dictionary = s
		page.add_child(_entry("%s (%s)" % [d.name, d.shape], String(d.text), _shape_picture(String(d.picture))))


func _fill_combos(page: VBoxContainer) -> void:
	for c in HowToPlayModel.combos():
		page.add_child(_entry(String(c.name), String(c.text)))


func _fill_boosters(page: VBoxContainer) -> void:
	for b in HowToPlayModel.boosters():
		page.add_child(_entry("%s (level %d)" % [b.name, int(b.level)], String(b.text)))


## The special's board picture, small.
func _shape_picture(kind: String) -> Control:
	var art: Control = Control.new()
	art.custom_minimum_size = Vector2(130, 130)
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var look: Dictionary = {"kind": kind, "color": "", "item": ""}
	art.draw.connect(func() -> void:
		art.draw_set_transform(art.size / 2.0)
		ObstacleTheme.draw_piece(art, look, minf(art.size.x, art.size.y) * 0.9, "right")
		art.draw_set_transform(Vector2.ZERO))
	return art
