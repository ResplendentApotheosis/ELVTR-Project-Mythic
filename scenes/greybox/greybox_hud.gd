# The in-level HUD built from the UI kit: the one-line top bar (pause button, Level, Moves and coin plates, placed
# by UiLayout.top_bar), a row of up to 4 goal slots under it (count plate, tick when done), and the bottom strip
# (the message toast and the four hero booster buttons with price badges). It only shows what greybox.gd tells it
# and sends button presses back as signals. Check: F5 the greybox scene; resize the window to iPad and
# tall-phone shapes: the bar stays on one line at the top, the boosters at the bottom.
class_name GreyboxHud
extends Control

signal pause_pressed
signal booster_pressed(booster: String)
signal strips_moved   # the top strip or the booster row changed place or size (the board band follows them)

const EDGE: float = 24.0             # gap between the strips and the view's edge (plus any safe area)
const BAR_FONT: int = 40             # the biggest text size of the top bar; one size for all its plates
const BAR_FONT_MIN: int = 28
## PROVISIONAL (AI, 20 Dec): the widest texts each plate must fit, used to pick the one bar text size.
const BAR_WIDEST: Dictionary = {"level": "Level 50", "moves": "Moves 99", "coins": "999999"}
const SLOT_SIZE: float = 150.0       # owner, 19 Dec: a little smaller than the mock-up's 170 so nothing touches the frame
const COUNT_PLATE: Vector2 = Vector2(136, 58)
const BOOSTER_SIZE: Vector2 = Vector2(235, 180)
const BOOSTER_ICON: float = 104.0    # never below 48 px (handoff section 9)
const BADGE_SIZE: Vector2 = Vector2(200, 64)
const MAX_GOALS: int = 4
const PLATE_PAD: float = 26.0        # the plate's own left/right padding (UiKit PlatePanel)
const MOVES_GAP: int = 10            # between "Moves" and its number
const COIN_GAP: int = 10             # between the coin picture and the balance
## PROVISIONAL (AI, 20 Dec): the armed booster's soft gold glow, and how grey a locked booster is.
const GLOW_COLOR: Color = Color(1.0, 0.82, 0.3, 0.75)
const LOCKED_TINT: Color = Color(0.66, 0.66, 0.66)

## Booster order on the bar (the order they unlock). Their names come from UiKit.booster_label.
const BOOSTERS: Array[String] = ["hoof_tap", "tail_slam", "peach_toss", "feather_fan"]

var _top: VBoxContainer
var _bar: Control
var _bottom: VBoxContainer
var _booster_row: HBoxContainer         # the four booster buttons (the board sits between the goals and this)
var _pause: TextureButton
var _level_plate: PanelContainer
var _moves_plate: PanelContainer
var _coin_plate: PanelContainer
var _level_label: Label
var _moves_word: Label
var _moves_value: Label
var _coin_icon: TextureRect
var _coin_value: Label
var _slots: Array[Dictionary] = []      # one per goal slot: {"root", "icon", "count", "tick"}
var _boosters: Dictionary = {}          # booster -> {"button", "glow", "icon", "lock", "badge_text", "coin"}
var _prompt: Label                      # IR-119: "Use your Hoof Tap!" while the forced tutorial step is pending
var _pulse_time: float = 0.0
var _pulsing: Array[String] = []        # boosters whose glow pulses
var _toast: PanelContainer
var _toast_label: Label
var _armed_box: StyleBoxTexture = null   # the cream button's pressed look, made once


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_top()
	_build_bottom()
	set_safe_margins(0.0, 0.0)


## Keeps the strips clear of a notch or gesture bar: `top` and `bottom` are in view pixels.
func set_safe_margins(top: float, bottom: float) -> void:
	_top.offset_top = EDGE + top
	_bottom.offset_bottom = -(EDGE + bottom)


# ---------------------------------------------------------------- top bar and goals

func _build_top() -> void:
	_top = VBoxContainer.new()
	_top.name = "TopStrip"
	_top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_top.add_theme_constant_override("separation", 16)
	_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_top)
	_top.item_rect_changed.connect(func() -> void: strips_moved.emit())
	# row 1: the bar. Its pieces are placed by hand from UiLayout.top_bar whenever the width changes.
	_bar = Control.new()
	_bar.name = "TopBar"
	_bar.custom_minimum_size = Vector2(0, UiLayout.BAR_HEIGHT)
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top.add_child(_bar)
	_pause = TextureButton.new()
	_pause.name = "PauseButton"
	_pause.texture_normal = UiKit.icon("UI_PAUSE", UiLayout.BAR_HEIGHT)
	_pause.ignore_texture_size = true
	_pause.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	_pause.focus_mode = Control.FOCUS_NONE
	_pause.pressed.connect(func() -> void: pause_pressed.emit())
	_bar.add_child(_pause)
	_level_plate = _plate(Vector2.ZERO)
	_level_plate.name = "LevelPlate"
	_level_label = UiKit.label("Level", BAR_FONT)
	_level_plate.add_child(_level_label)
	_bar.add_child(_level_plate)
	_moves_plate = _plate(Vector2.ZERO)
	_moves_plate.name = "MovesPlate"
	var moves_row: HBoxContainer = HBoxContainer.new()
	moves_row.alignment = BoxContainer.ALIGNMENT_CENTER
	moves_row.add_theme_constant_override("separation", MOVES_GAP)
	moves_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_moves_word = UiKit.label("Moves", BAR_FONT)
	moves_row.add_child(_moves_word)
	_moves_value = UiKit.label("0", BAR_FONT, "NumberLabel")   # only the number is red
	moves_row.add_child(_moves_value)
	_moves_plate.add_child(moves_row)
	_bar.add_child(_moves_plate)
	_coin_plate = _plate(Vector2.ZERO)
	_coin_plate.name = "CoinPlate"
	var coin_row: HBoxContainer = HBoxContainer.new()
	coin_row.add_theme_constant_override("separation", COIN_GAP)
	coin_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_coin_icon = UiKit.picture("UI_COIN", BAR_FONT * 1.3)
	coin_row.add_child(_coin_icon)
	_coin_value = UiKit.label("0", BAR_FONT)
	_coin_value.size_flags_horizontal = Control.SIZE_EXPAND_FILL   # the balance is centred in the room right of the coin
	coin_row.add_child(_coin_value)
	_coin_plate.add_child(coin_row)
	_bar.add_child(_coin_plate)
	_bar.resized.connect(_place_bar)   # connected once every piece exists
	# row 2: goal slots, centred
	var goals: HBoxContainer = HBoxContainer.new()
	goals.name = "Goals"
	goals.alignment = BoxContainer.ALIGNMENT_CENTER
	goals.add_theme_constant_override("separation", 28)
	goals.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top.add_child(goals)
	for i in range(MAX_GOALS):
		var slot: Dictionary = _goal_slot()
		goals.add_child(slot.root)
		_slots.append(slot)


## Puts the pause button and the three plates where UiLayout.top_bar says, with one text size that fits them all.
func _place_bar() -> void:
	var rects: Dictionary = UiLayout.top_bar(_bar.size.x)
	_set_rect(_pause, rects["pause"])
	_set_rect(_level_plate, rects["level"])
	_set_rect(_moves_plate, rects["moves"])
	_set_rect(_coin_plate, rects["coins"])
	var font_size: int = _bar_font_size(rects)
	for l in [_level_label, _moves_word, _moves_value, _coin_value]:
		(l as Label).add_theme_font_size_override("font_size", font_size)
	var coin_px: float = roundf(font_size * 1.3)
	_coin_icon.texture = UiKit.icon("UI_COIN", coin_px)
	_coin_icon.custom_minimum_size = Vector2(coin_px, coin_px)


func _set_rect(c: Control, r: Rect2) -> void:
	c.custom_minimum_size = r.size
	c.position = r.position
	c.size = r.size


## The biggest size (BAR_FONT down to BAR_FONT_MIN) at which the widest text of every plate fits inside it.
func _bar_font_size(rects: Dictionary) -> int:
	var font: Font = UiKit.font()
	var s: int = BAR_FONT
	while s > BAR_FONT_MIN:
		var fits: bool = true
		for k in BAR_WIDEST:
			var room: float = (rects[k] as Rect2).size.x - 2.0 * PLATE_PAD
			var need: float = font.get_string_size(String(BAR_WIDEST[k]), HORIZONTAL_ALIGNMENT_LEFT, -1, s).x
			if k == "moves":
				need += MOVES_GAP
			elif k == "coins":
				need += COIN_GAP + s * 1.3
			if need > room:
				fits = false
		if fits:
			break
		s -= 2
	return s


func _plate(min_size: Vector2) -> PanelContainer:
	var p: PanelContainer = PanelContainer.new()
	p.theme_type_variation = "PlatePanel"
	p.custom_minimum_size = min_size
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


## One goal slot: the round slot picture, the goal's board art in its cream centre, a count plate overlapping the
## slot's bottom edge, and a tick at its top-right shown when the goal is done.
func _goal_slot() -> Dictionary:
	var root: Control = Control.new()
	root.custom_minimum_size = Vector2(SLOT_SIZE, SLOT_SIZE + COUNT_PLATE.y - 18)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var slot: TextureRect = UiKit.picture("UI_SLOT", SLOT_SIZE)
	slot.size = Vector2(SLOT_SIZE, SLOT_SIZE)
	root.add_child(slot)
	var icon: GoalIcon = GoalIcon.new()
	var inner: float = SLOT_SIZE * 0.56   # the slot's cream centre is about 69% of the picture; leave a margin
	icon.position = Vector2(SLOT_SIZE - inner, SLOT_SIZE - inner) / 2.0
	icon.size = Vector2(inner, inner)
	root.add_child(icon)
	var plate: PanelContainer = _plate(COUNT_PLATE)
	plate.position = Vector2((SLOT_SIZE - COUNT_PLATE.x) / 2.0, SLOT_SIZE - 18)
	plate.size = COUNT_PLATE
	var count: Label = UiKit.label("0 / 0", UiKit.FONT_SMALL)
	plate.add_child(count)
	root.add_child(plate)
	var tick: TextureRect = UiKit.picture("UI_TICK", 64)
	tick.position = Vector2(SLOT_SIZE - 56, -6)
	tick.size = Vector2(64, 64)
	tick.visible = false
	root.add_child(tick)
	return {"root": root, "icon": icon, "count": count, "tick": tick, "plate": plate}


func set_level(level: int) -> void:
	_level_label.text = "Level %d" % level


func set_moves(moves: int) -> void:
	_moves_value.text = str(moves)


## The live coin balance on the right of the bar.
func set_coins(coins: int) -> void:
	_coin_value.text = str(coins)


## `rows`: one per goal, {"id", "fragment", "shown", "total", "done"} (shown/done from GoalHud). Extra slots hide.
func set_goals(rows: Array[Dictionary]) -> void:
	for i in range(_slots.size()):
		var slot: Dictionary = _slots[i]
		var root: Control = slot.root
		if i >= rows.size():
			root.visible = false
			continue
		var g: Dictionary = rows[i]
		root.visible = true
		(slot.icon as GoalIcon).show_goal(String(g.id), bool(g.fragment), String(g.get("lantern_color", "")))
		var text: String = GoalHud.progress_text(String(g.id), int(g.shown), int(g.total))   # IR-122: "3 / 24 freed" for pangolins
		var label: Label = slot.count
		label.text = text
		var long_text: bool = text.length() > 8
		label.add_theme_font_size_override("font_size", UiKit.FONT_SMALL - 4 if long_text else UiKit.FONT_SMALL)
		var plate: PanelContainer = slot.plate
		var text_w: float = UiKit.font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.FONT_SMALL - 4 if long_text else UiKit.FONT_SMALL).x
		plate.size.x = maxf(COUNT_PLATE.x, text_w + 2.0 * PLATE_PAD)   # the plate grows for words, centred on the slot
		plate.position.x = (SLOT_SIZE - plate.size.x) / 2.0
		(slot.tick as TextureRect).visible = bool(g.done)


func set_pause_enabled(enabled: bool) -> void:
	_pause.disabled = not enabled
	_pause.modulate = Color.WHITE if enabled else Color(1, 1, 1, 0.55)


# ---------------------------------------------------------------- bottom strip

func _build_bottom() -> void:
	_bottom = VBoxContainer.new()
	_bottom.name = "BottomStrip"
	_bottom.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_bottom.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_bottom.add_theme_constant_override("separation", 14)
	_bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bottom)
	_prompt = UiKit.label("", UiKit.FONT_SMALL)
	_prompt.name = "TutorialPrompt"
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.visible = false
	_bottom.add_child(_prompt)
	_toast = _plate(Vector2(0, 76))
	_toast.name = "Toast"
	_toast.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_toast_label = UiKit.label("", UiKit.FONT_SMALL)
	_toast_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_toast_label.custom_minimum_size = Vector2(820, 0)
	_toast.add_child(_toast_label)
	_toast.visible = false
	_bottom.add_child(_toast)
	var row: HBoxContainer = HBoxContainer.new()
	_booster_row = row
	row.item_rect_changed.connect(func() -> void: strips_moved.emit())
	row.name = "Boosters"
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 18)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bottom.add_child(row)
	for booster in BOOSTERS:
		row.add_child(_booster_cell(booster))


## One booster (owner decision, 20 Dec 2026): a cream kit button holding the booster icon (its ring is part of
## the picture) and the booster's name in brown, a soft gold glow behind it while armed (the button then shows its
## pressed picture), a lock over the icon while locked (the button greyed out), and a price badge underneath.
func _booster_cell(booster: String) -> Control:
	var cell: Control = Control.new()
	cell.name = booster
	cell.custom_minimum_size = Vector2(BOOSTER_SIZE.x, BOOSTER_SIZE.y + BADGE_SIZE.y - 16)
	cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var glow: Panel = Panel.new()
	glow.add_theme_stylebox_override("panel", _glow_box())
	glow.position = Vector2(-10, -10)   # wider than the button, so the gold shows around its edge (it was hidden behind it)
	glow.size = BOOSTER_SIZE + Vector2(20, 20)
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glow.visible = false
	cell.add_child(glow)
	var button: Button = Button.new()
	button.theme_type_variation = "CreamButton"
	button.size = BOOSTER_SIZE
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(func() -> void: booster_pressed.emit(booster))
	cell.add_child(button)
	var box: VBoxContainer = VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.offset_top = 14
	box.offset_bottom = -26
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 0)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(box)
	var icon: TextureRect = UiKit.picture("booster_" + booster, BOOSTER_ICON)
	if icon.texture == null and booster == "hoof_tap":
		icon.texture = ObstacleTheme.hoof_icon()   # placeholder if the PNG is missing
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(icon)
	var lock: TextureRect = UiKit.picture("UI_LOCK", 64)
	lock.position = Vector2((BOOSTER_ICON - 64) / 2.0, (BOOSTER_ICON - 64) / 2.0)
	lock.size = Vector2(64, 64)
	icon.add_child(lock)
	var booster_name: Label = UiKit.label(UiKit.booster_label(booster), UiKit.FONT_SMALL)
	booster_name.name = "BoosterName"
	box.add_child(booster_name)
	var badge: PanelContainer = PanelContainer.new()
	badge.theme_type_variation = "BadgePanel"
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.position = Vector2((BOOSTER_SIZE.x - BADGE_SIZE.x) / 2.0, BOOSTER_SIZE.y - 16)
	badge.size = BADGE_SIZE
	badge.custom_minimum_size = BADGE_SIZE
	var badge_row: HBoxContainer = UiKit.coin_row("", UiKit.FONT_SMALL, "RedLabel")
	badge.add_child(badge_row)
	cell.add_child(badge)
	_boosters[booster] = {
		"button": button, "glow": glow, "icon": icon, "lock": lock,
		"badge_text": badge_row.get_node("Value"), "coin": badge_row.get_child(0),
	}
	return cell


## The soft gold glow behind an armed booster: a see-through gold body with a wide gold blur around it.
func _glow_box() -> StyleBoxFlat:
	var gold: StyleBoxFlat = StyleBoxFlat.new()
	gold.bg_color = GLOW_COLOR
	gold.set_corner_radius_all(40)
	gold.shadow_color = GLOW_COLOR
	gold.shadow_size = 34
	return gold


## How one booster looks. `view`: {"unlocked", "armed", "enabled", "badge", "coin"}: badge is the badge text
## ("100", "Free", "Lv 11", "Tap a cell"), coin says whether the coin picture shows next to it.
func set_booster(booster: String, view: Dictionary) -> void:
	var b: Dictionary = _boosters[booster]
	var button: Button = b.button
	var armed: bool = bool(view.get("armed", false))
	var unlocked: bool = bool(view.get("unlocked", false))
	button.disabled = not bool(view.get("enabled", false))
	_show_pressed(button, armed)
	button.modulate = Color.WHITE if unlocked else LOCKED_TINT
	var pulse: bool = bool(view.get("pulse", false))
	(b.glow as Panel).visible = armed or pulse
	if pulse and not _pulsing.has(booster):
		_pulsing.append(booster)
	elif not pulse:
		_pulsing.erase(booster)
		(b.glow as Panel).modulate.a = 1.0
	(b.lock as TextureRect).visible = not unlocked
	(b.badge_text as Label).text = String(view.get("badge", ""))
	(b.coin as Control).visible = bool(view.get("coin", false))


## The armed booster keeps the cream button's pressed picture (in every state); otherwise the theme's look.
func _show_pressed(button: Button, on: bool) -> void:
	if on and _armed_box == null:
		_armed_box = UiKit.pressed_box("UI_BTN_CREAM_PRESSED", "UI_BTN_CREAM", Vector2(36, 18))   # UiKit's button padding
	for state in ["normal", "hover", "disabled"]:
		if on and _armed_box != null:
			button.add_theme_stylebox_override(state, _armed_box)
		else:
			button.remove_theme_stylebox_override(state)


## The message line: a small plate just above the booster row, hidden when empty.
func set_note(text: String) -> void:
	_toast_label.text = text
	_toast.visible = text != ""


## The view rectangle the top strip uses (for checking it clears the board frame).
func top_strip_rect() -> Rect2:
	return _top.get_global_rect()


func bottom_strip_rect() -> Rect2:
	return _bottom.get_global_rect()


## The y of the bottom of the goal row (the top strip's bottom edge), in view pixels.
func goal_row_bottom() -> float:
	return _top.get_global_rect().end.y


## The y of the top of the booster bar, in view pixels (the toast above it is left out, so the board does not
## move when a message shows).
func booster_bar_top() -> float:
	return _booster_row.get_global_rect().position.y


## IR-119: a short plain line near the booster buttons while a tutorial step is pending ("" hides it).
## PROVISIONAL words; the final ones come from handoffs/tutorial-and-welcome-scripts.md.
func set_prompt(text: String) -> void:
	_prompt.text = text
	_prompt.visible = text != ""


## Pulses the glow of the booster the tutorial wants used.
func _process(delta: float) -> void:
	if _pulsing.is_empty():
		return
	_pulse_time += delta
	var alpha: float = 0.55 + 0.45 * sin(_pulse_time * 5.0)
	for booster in _pulsing:
		((_boosters[booster] as Dictionary).glow as Panel).modulate.a = alpha


## The moves plate's rectangle in view pixels: the win finale's Rockets fly in from here (IR-109).
func moves_counter_rect() -> Rect2:
	return _moves_plate.get_global_rect()


## A hero booster button's rectangle in view pixels (the tutorial hand points at it, IR-124).
func booster_rect(booster: String) -> Rect2:
	if not _boosters.has(booster):
		return Rect2()
	return ((_boosters[booster] as Dictionary).button as Control).get_global_rect()
