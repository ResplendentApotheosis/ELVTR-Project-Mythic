# The in-level HUD built from the UI kit: the top strip (pause button, Level and Moves plates, up to 4 goal slots
# with a count plate and a tick when done) anchored to the top of the view, and the bottom strip (the message
# toast and the four hero booster buttons with price badges) anchored to the bottom. It only shows what greybox.gd
# tells it and sends button presses back as signals. Check: F5 the greybox scene; resize the window to iPad and
# tall-phone shapes: the strips stay at the top and bottom edges.
class_name GreyboxHud
extends Control

signal pause_pressed
signal booster_pressed(booster: String)

const EDGE: float = 24.0             # gap between the strips and the view's edge (plus any safe area)
const PAUSE_SIZE: float = 130.0
const PLATE_SIZE: Vector2 = Vector2(330, 120)
const SLOT_SIZE: float = 150.0       # owner, 19 Dec: a little smaller than the mock-up's 170 so nothing touches the frame
const COUNT_PLATE: Vector2 = Vector2(136, 58)
const BOOSTER_SIZE: Vector2 = Vector2(235, 180)
const BOOSTER_ICON: float = 104.0    # never below 48 px (handoff section 9)
const BADGE_SIZE: Vector2 = Vector2(200, 64)
const MAX_GOALS: int = 4

## Booster order on the bar (the order they unlock) and the short hero name under each icon.
const BOOSTERS: Array[String] = ["hoof_tap", "tail_slam", "peach_toss", "feather_fan"]
const HERO_SHORT: Dictionary = {"hoof_tap": "Kancil", "tail_slam": "Binturong", "peach_toss": "Red Panda", "feather_fan": "Peafowl"}

var _top: VBoxContainer
var _bottom: VBoxContainer
var _pause: TextureButton
var _level_label: Label
var _moves_value: Label
var _slots: Array[Dictionary] = []      # one per goal slot: {"root", "icon", "count", "tick"}
var _boosters: Dictionary = {}          # booster -> {"button", "glow", "icon", "lock", "badge_text", "coin"}
var _toast: PanelContainer
var _toast_label: Label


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


# ---------------------------------------------------------------- top strip

func _build_top() -> void:
	_top = VBoxContainer.new()
	_top.name = "TopStrip"
	_top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_top.add_theme_constant_override("separation", 16)
	_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_top)
	# row 1: pause on the left, Level and Moves plates centred
	var row: Control = Control.new()
	row.custom_minimum_size = Vector2(0, PAUSE_SIZE)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top.add_child(row)
	_pause = TextureButton.new()
	_pause.name = "PauseButton"
	_pause.texture_normal = UiKit.icon("UI_PAUSE", PAUSE_SIZE)
	_pause.ignore_texture_size = true
	_pause.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	_pause.position = Vector2(EDGE + 6, 0)
	_pause.size = Vector2(PAUSE_SIZE, PAUSE_SIZE)
	_pause.focus_mode = Control.FOCUS_NONE
	_pause.pressed.connect(func() -> void: pause_pressed.emit())
	row.add_child(_pause)
	var plates: HBoxContainer = HBoxContainer.new()
	plates.add_theme_constant_override("separation", 24)
	plates.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plates.set_anchors_preset(Control.PRESET_CENTER_TOP)
	plates.grow_horizontal = Control.GROW_DIRECTION_BOTH
	plates.offset_left = -(PLATE_SIZE.x + 12)
	plates.offset_right = PLATE_SIZE.x + 12
	plates.offset_top = (PAUSE_SIZE - PLATE_SIZE.y) / 2.0
	row.add_child(plates)
	var level_plate: PanelContainer = _plate(PLATE_SIZE)
	_level_label = UiKit.label("Level", UiKit.FONT_BUTTON)
	level_plate.add_child(_level_label)
	plates.add_child(level_plate)
	var moves_plate: PanelContainer = _plate(PLATE_SIZE)
	var moves_row: HBoxContainer = HBoxContainer.new()
	moves_row.alignment = BoxContainer.ALIGNMENT_CENTER
	moves_row.add_theme_constant_override("separation", 14)
	moves_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	moves_row.add_child(UiKit.label("Moves", UiKit.FONT_BODY))
	_moves_value = UiKit.label("0", UiKit.FONT_TITLE, "NumberLabel")
	moves_row.add_child(_moves_value)
	moves_plate.add_child(moves_row)
	plates.add_child(moves_plate)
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
		(slot.icon as GoalIcon).show_goal(String(g.id), bool(g.fragment))
		(slot.count as Label).text = "%d / %d" % [int(g.shown), int(g.total)]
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
	row.name = "Boosters"
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 18)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bottom.add_child(row)
	for booster in BOOSTERS:
		row.add_child(_booster_cell(booster))


## One booster: a red kit button holding the booster icon (its ring is part of the picture) and the hero's name,
## a gold glow behind it shown while armed, a lock over the icon while locked, and a price badge underneath.
func _booster_cell(booster: String) -> Control:
	var cell: Control = Control.new()
	cell.name = booster
	cell.custom_minimum_size = Vector2(BOOSTER_SIZE.x, BOOSTER_SIZE.y + BADGE_SIZE.y - 16)
	cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var glow: Panel = Panel.new()
	var gold: StyleBoxFlat = StyleBoxFlat.new()
	gold.bg_color = Color(1.0, 0.84, 0.25, 0.95)
	gold.set_corner_radius_all(48)
	gold.shadow_color = Color(1.0, 0.85, 0.3, 0.8)
	gold.shadow_size = 26
	glow.add_theme_stylebox_override("panel", gold)
	glow.position = Vector2(-8, -8)
	glow.size = BOOSTER_SIZE + Vector2(16, 12)
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glow.visible = false
	cell.add_child(glow)
	var button: Button = Button.new()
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
	box.add_child(UiKit.label(HERO_SHORT[booster], UiKit.FONT_SMALL, "RedLabel"))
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


## How one booster looks. `view`: {"unlocked", "armed", "enabled", "badge", "coin"}: badge is the badge text
## ("100", "Free", "Lv 11", "Tap a cell"), coin says whether the coin picture shows next to it.
func set_booster(booster: String, view: Dictionary) -> void:
	var b: Dictionary = _boosters[booster]
	var button: Button = b.button
	var armed: bool = bool(view.get("armed", false))
	button.disabled = not bool(view.get("enabled", false))
	button.modulate = Color(1.15, 1.05, 0.75) if armed else Color.WHITE
	(b.glow as Panel).visible = armed
	(b.lock as TextureRect).visible = not bool(view.get("unlocked", false))
	(b.icon as TextureRect).modulate = Color(1, 1, 1, 0.6) if not bool(view.get("unlocked", false)) else Color.WHITE
	(b.badge_text as Label).text = String(view.get("badge", ""))
	(b.coin as Control).visible = bool(view.get("coin", false))


## The message line: a small plate just above the booster row, hidden when empty.
func set_note(text: String) -> void:
	_toast_label.text = text
	_toast.visible = text != ""


## The view rectangle the top strip uses (for checking it clears the board frame).
func top_strip_rect() -> Rect2:
	return _top.get_global_rect()


func bottom_strip_rect() -> Rect2:
	return _bottom.get_global_rect()
