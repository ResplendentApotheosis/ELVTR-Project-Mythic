# The Guardians page (IR-311, IR-374): the Rat as a large card (statue picture, "3 of 8 soul fragments", "5 more to wake the Rat", eight pips),
# a "Waiting to be woken" line, then the other 11 guardians as statue cards, three per row, each "n of 12". The page scrolls; Back stays fixed.
# Check: tests/screens/test_guardians_ir311.gd and test_guardians_ir374.gd.
class_name GuardiansView
extends ScreenView

const PIP: float = 44.0
const GAP: int = 16                 # between cards
const CARD_PAD: float = 24.0        # the card picture's padding, both sides
const STATUE_HEIGHT: float = 1.0  # the statue box is this many times as tall as the card is wide

var _count: Label
var _more: Label
var _pips: HBoxContainer
var _grid: GridContainer
var _save: SaveService
var _built_width: float = 0.0


func _init() -> void:
	super("GuardiansView", "Guardians")
	var card: PanelContainer = PanelContainer.new()
	card.name = "RatCard"
	card.theme_type_variation = "KitPanel"
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(box)
	var statue: TextureRect = TextureRect.new()
	statue.name = "RatStatue"
	statue.texture = CharacterArt.texture("GUARDIAN_rat_statue")   # more colour with each fragment: art for the stages comes later
	statue.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	statue.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	statue.custom_minimum_size = Vector2(0, 480)
	statue.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(statue)
	_count = UiKit.label("", UiKit.FONT_BODY)
	_count.name = "CountLabel"
	box.add_child(_count)
	_more = UiKit.label("", UiKit.FONT_SMALL, "NumberLabel")
	_more.name = "MoreLabel"
	box.add_child(_more)
	_pips = HBoxContainer.new()
	_pips.name = "PipRow"
	_pips.alignment = BoxContainer.ALIGNMENT_CENTER
	_pips.add_theme_constant_override("separation", 12)
	_pips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(_pips)
	content.add_child(card)
	var waiting: Label = UiKit.label("Waiting to be woken", UiKit.FONT_SMALL, "NumberLabel")
	waiting.name = "WaitingLabel"
	content.add_child(waiting)
	_grid = GridContainer.new()
	_grid.name = "CardGrid"
	_grid.columns = 3
	_grid.add_theme_constant_override("h_separation", GAP)
	_grid.add_theme_constant_override("v_separation", GAP)
	_grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(_grid)
	resized.connect(func() -> void:
		if _save != null and not is_equal_approx(size.x, _built_width):
			_fill_cards())


func refresh(save: SaveService) -> void:
	var card: Dictionary = GuardiansModel.card(save)
	_count.text = String(card.count_line)
	_more.text = String(card.more_line)
	ScreenView.clear(_pips)
	for on in card.pips:
		var pip: Panel = Panel.new()
		pip.custom_minimum_size = Vector2(PIP, PIP)
		pip.set_meta("filled", bool(on))
		pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var look: StyleBoxFlat = StyleBoxFlat.new()
		look.bg_color = Color("E8B230") if bool(on) else Color(0, 0, 0, 0.12)
		look.set_corner_radius_all(int(PIP / 2.0))
		look.set_border_width_all(4)
		look.border_color = UiKit.BROWN
		pip.add_theme_stylebox_override("panel", look)
		_pips.add_child(pip)
	_save = save
	_fill_cards()


## One statue card: the picture, the name under it and "n of 12".
func _card(c: Dictionary) -> Control:
	var card: PanelContainer = PanelContainer.new()
	card.name = "GuardianCard_%s" % c.key
	card.theme_type_variation = "PlatePanel"
	card.add_theme_stylebox_override("panel", UiKit.box("UI_PLATE", Vector2(12, 30)))   # room under the last line
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(box)
	var statue: TextureRect = TextureRect.new()
	statue.name = "GuardianStatue"
	statue.texture = CharacterArt.texture("GUARDIAN_%s_statue" % c.key)
	statue.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	statue.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	statue.mouse_filter = Control.MOUSE_FILTER_IGNORE
	statue.custom_minimum_size = Vector2(0, _card_width() * STATUE_HEIGHT)
	box.add_child(statue)
	var nm: Label = UiKit.label(String(c.name), UiKit.FONT_SMALL)
	nm.name = "GuardianName"
	box.add_child(nm)
	var count: Label = UiKit.label(String(c.count_line), UiKit.FONT_SMALL - 4, "NumberLabel")
	count.name = "GuardianCount"
	box.add_child(count)
	return card


## The width of one card: three share the column between the page's side margins.
func _card_width() -> float:
	var view_w: float = size.x if size.x > 0.0 else get_viewport_rect().size.x
	return (view_w - 2.0 * ScreenView.SIDE - 2.0 * GAP) / 3.0 - CARD_PAD


func _fill_cards() -> void:
	_built_width = size.x
	ScreenView.clear(_grid)
	for c in GuardiansModel.other_cards(_save):
		_grid.add_child(_card(c))
