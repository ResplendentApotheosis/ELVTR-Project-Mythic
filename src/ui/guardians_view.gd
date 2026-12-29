# The Guardians page (IR-311): the Rat as a large card (statue picture, "3 of 8 soul fragments", "5 more to wake the Rat", eight pips),
# and the other 11 guardians as locked chips that show their names (not tappable). Content from GuardiansModel.
# Check: tests/screens/test_guardians_ir311.gd.
class_name GuardiansView
extends ScreenView

const PIP: float = 44.0

var _count: Label
var _more: Label
var _pips: HBoxContainer
var _chips: HFlowContainer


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
	statue.custom_minimum_size = Vector2(0, 420)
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
	content.add_child(UiKit.label("Waiting to be woken", UiKit.FONT_SMALL, "NumberLabel"))
	_chips = HFlowContainer.new()
	_chips.name = "ChipRow"
	_chips.add_theme_constant_override("h_separation", 12)
	_chips.add_theme_constant_override("v_separation", 12)
	_chips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(_chips)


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
	ScreenView.clear(_chips)
	for n in GuardiansModel.locked_names():
		_chips.add_child(_chip(String(n)))


func _chip(guardian: String) -> Control:
	var chip: PanelContainer = PanelContainer.new()
	chip.name = "Chip_%s" % guardian
	chip.theme_type_variation = "PlatePanel"
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.modulate = Color(1, 1, 1, 0.8)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(UiKit.picture("UI_LOCK", 40))
	row.add_child(UiKit.label(guardian, UiKit.FONT_SMALL))
	chip.add_child(row)
	return chip
