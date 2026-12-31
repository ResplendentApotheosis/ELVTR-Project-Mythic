# The How to play page (IR-312, IR-375): three tabs (Specials, Combos, Boosters). Every text comes from HowToPlayModel (data/ui/how_to_play.json).
# Every row is a banner with a fixed-width IconSlot on the left and a RowText block that starts at the same x in all rows.
# The rows are built when the page opens (and again if the screen changes size), because their sizes are in phone px.
# Check: tests/screens/test_how_to_play_ir312.gd and test_how_to_play_ir375.gd.
class_name HowToPlayView
extends ScreenView

const ICON: float = 52.0   # phone px: a special's picture, a combo picture, a booster icon (IR-375)
const PLUS: float = 22.0

var _tabs: Array[Button] = []
var _pages: Array[VBoxContainer] = []
var _built_unit: float = 0.0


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
	resized.connect(_rebuild_if_needed)
	_open_tab(0)


func refresh(_save: SaveService) -> void:
	_rebuild()
	_open_tab(0)


func _rebuild_if_needed() -> void:
	if size.x > 0.0 and not is_equal_approx(ScreenView.unit(size), _built_unit):
		_rebuild()


func _rebuild() -> void:
	_built_unit = ScreenView.unit(size if size.x > 0.0 else get_viewport_rect().size)
	for page in _pages:
		ScreenView.clear(page)
	_fill_specials(_pages[0])
	_fill_combos(_pages[1])
	_fill_boosters(_pages[2])


func _open_tab(index: int) -> void:
	for i in range(_pages.size()):
		_pages[i].visible = i == index
		_tabs[i].set_pressed_no_signal(i == index)


## One banner row: `icon` (any Control) in an IconSlot of width `slot_w`, then RowText (a red title and a body line),
## then `price` (a Control, optional) at the right edge.
func _entry(index: int, head: String, text: String, icon: Control, slot_w: float, price: Control = null) -> Control:
	var panel: PanelContainer = banner("Row_%d" % index)
	var row: HBoxContainer = ScreenView.banner_row(panel)
	var slot: HBoxContainer = HBoxContainer.new()
	slot.name = "IconSlot"
	slot.custom_minimum_size = Vector2(slot_w, 0)
	slot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slot.add_theme_constant_override("separation", 0)
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if icon != null:
		slot.add_child(icon)
	row.add_child(slot)
	var col: VBoxContainer = VBoxContainer.new()
	col.name = "RowText"
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var title: Label = ScreenView.body(head, UiKit.FONT_BODY)
	title.add_theme_color_override("font_color", UiKit.NUMBER_RED)
	col.add_child(title)
	if text != "":
		col.add_child(ScreenView.body(text))
	row.add_child(col)
	if price != null:
		price.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(price)
	return panel


func _fill_specials(page: VBoxContainer) -> void:
	page.add_child(_note("SpecialsIntro", HowToPlayModel.specials_intro()))
	var i: int = 0
	for s in HowToPlayModel.specials():
		var d: Dictionary = s
		page.add_child(_entry(i, String(d.name), "%s. %s" % [d.make, d.text], _shape_picture(String(d.picture)), px(ICON)))
		i += 1
	page.add_child(_note("SpecialsFooter", HowToPlayModel.specials_footer()))


func _fill_combos(page: VBoxContainer) -> void:
	page.add_child(_note("CombosIntro", HowToPlayModel.combos_intro()))
	var i: int = 0
	for c in HowToPlayModel.combos():
		var d: Dictionary = c
		var keys: Array = d.get("pictures", [])
		var pair: HBoxContainer = HBoxContainer.new()   # the slot's content: picture, "+", picture
		pair.add_theme_constant_override("separation", 0)
		pair.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pair.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		pair.add_child(_combo_picture("ComboPic_0", String(keys[0])))
		pair.add_child(_plus())
		pair.add_child(_combo_picture("ComboPic_1", String(keys[1])))
		var slot_w: float = px(ICON) * 2.0 + px(PLUS)
		page.add_child(_entry(i, String(d.name), String(d.text), pair, slot_w))
		i += 1


func _fill_boosters(page: VBoxContainer) -> void:
	page.add_child(_heading("BoostersPreHeading", HowToPlayModel.boosters_pre_heading()))
	page.add_child(_note("BoostersPreLevel", HowToPlayModel.boosters_pre_level()))
	var i: int = 0
	for item in HowToPlayModel.pre_level_items():
		var d: Dictionary = item
		page.add_child(_entry(i, String(d.name), "", _shape_picture(String(d.picture)), px(ICON), _price(int(d.price))))
		i += 1
	page.add_child(_heading("BoostersDuringHeading", HowToPlayModel.boosters_during_heading()))
	page.add_child(_note("BoostersDuringLine", HowToPlayModel.boosters_during_line()))
	for b in HowToPlayModel.boosters():
		var d: Dictionary = b
		var icon: TextureRect = TextureRect.new()
		icon.texture = UiArt.texture(String(d.icon))
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.custom_minimum_size = Vector2(px(ICON), px(ICON))
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		page.add_child(_entry(i, "%s (%s, level %d)" % [d.name, d.hero, int(d.level)], String(d.text), icon, px(ICON), _price(int(d.price))))
		i += 1


## A plain text line with a name the tests can find.
func _note(node_name: String, text: String) -> Label:
	var label: Label = ScreenView.body(text)
	label.name = node_name
	return label


## A small red section heading.
func _heading(node_name: String, text: String) -> Label:
	var label: Label = ScreenView.body(text, UiKit.FONT_SMALL)
	label.name = node_name
	label.add_theme_color_override("font_color", UiKit.NUMBER_RED)
	return label


## "[coin] 150": the coin picture and the number side by side.
func _price(coins: int) -> Control:
	var box: HBoxContainer = HBoxContainer.new()
	box.name = "Price"
	box.add_theme_constant_override("separation", 8)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var coin: TextureRect = TextureRect.new()
	coin.name = "PriceCoin"
	coin.texture = UiArt.texture("UI_COIN")
	coin.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	coin.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	coin.custom_minimum_size = Vector2(56, 56)
	coin.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	coin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(coin)
	var number: Label = UiKit.label(str(coins), UiKit.FONT_BODY, "NumberLabel")
	number.name = "PriceLabel"
	box.add_child(number)
	return box


## One combo picture: a square of ICON phone px showing the whole 256 px canvas (one scale for all, never fitted to the visible part).
## "special_group" is the three small specials side by side in one square.
func _combo_picture(node_name: String, art_key: String) -> Control:
	var side: float = px(ICON)
	if art_key == "special_group":
		var group: Control = Control.new()
		group.name = node_name
		group.set_meta("art_key", art_key)
		group.custom_minimum_size = Vector2(side, side)
		group.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		group.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var minis: Array[String] = ["special_rocket_row", "special_firecracker", "special_crane"]
		for n in range(3):
			var mini: TextureRect = _special_texture("ComboMini_%d" % n, minis[n], side / 3.0)
			mini.position = Vector2(side / 3.0 * n, side / 3.0)   # in the middle of the square's height
			group.add_child(mini)
		return group
	return _special_texture(node_name, art_key, side)


func _special_texture(node_name: String, art_key: String, side: float) -> TextureRect:
	var pic: TextureRect = TextureRect.new()
	pic.name = node_name
	pic.set_meta("art_key", art_key)
	pic.texture = ObstacleTheme.texture_for(art_key.trim_prefix("special_"))
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.custom_minimum_size = Vector2(side, side)
	pic.size = Vector2(side, side)
	pic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return pic


func _plus() -> TextureRect:
	var plus: TextureRect = TextureRect.new()
	plus.name = "ComboPlus"
	plus.texture = UiArt.texture("UI_PLUS")
	plus.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	plus.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	plus.custom_minimum_size = Vector2(px(PLUS), px(PLUS))
	plus.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	plus.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return plus


## The special's board picture, small.
func _shape_picture(kind: String) -> Control:
	var art: Control = Control.new()
	art.custom_minimum_size = Vector2(px(ICON), px(ICON))
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var look: Dictionary = {"kind": kind, "color": "", "item": ""}
	art.draw.connect(func() -> void:
		art.draw_set_transform(art.size / 2.0)
		ObstacleTheme.draw_piece(art, look, minf(art.size.x, art.size.y) * 0.9, "right")
		art.draw_set_transform(Vector2.ZERO))
	return art
