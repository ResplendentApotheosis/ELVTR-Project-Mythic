# The home screen (IR-107): the restored forest of the current area as the background, the game title, coins and lives
# at the top (with the countdown to the next life), the progress block, the five areas and a big Play button.
# It only shows what HomeScreen says and sends "play_pressed" and "second_passed" back; greybox.gd does the rest.
# PROVISIONAL (AI, 20 Dec 2026, OQ-210): the area names, the thumbnails and this whole layout; the real map comes later.
# Check: F5 the greybox scene: it opens on this screen; resize the window to tall-phone and iPad shapes.
class_name GreyboxHomeView
extends Control

signal play_pressed
signal second_passed   # once a second while visible; the scene refreshes the countdown
signal new_game_confirmed   # IR-138: debug builds only; the scene does the reset

const EDGE: float = 24.0              # gap to the view's edge (plus any safe area)
const MAX_WIDTH: float = 1000.0       # widest content column, so an iPad does not stretch it
const AREA_GAP: float = 14.0
const BOTTOM_GAP: float = 110.0       # space under the Play button
const WASH: Color = Color(1.0, 0.96, 0.86, 0.32)   # light wash over the picture so text reads
const GOLD: Color = Color("E8B230")
const GREY: Color = Color(0.55, 0.55, 0.55, 1.0)
const THUMB_PX: Vector2i = Vector2i(220, 391)      # thumbnails are made once at this size (smooth when shown small)

static var _thumbs: Dictionary = {}   # picture key -> small copy

var play_button: Button
var _picture: TextureRect
var _picture_key: String = ""
var _wash: ColorRect
var _margin: MarginContainer
var _column: VBoxContainer
var _title: Label
var _coins: Label
var _lives: Label
var _countdown: Label
var _badge: PanelContainer
var _message: Label
var _levels: Label
var _fragments: Label
var _guardians: Label
var _areas_row: HBoxContainer
var _areas: Array[Dictionary] = []   # per area: {"root", "thumb", "grey", "lock", "rim", "name", "progress"}
var _safe_top: float = 0.0
var _safe_bottom: float = 0.0
var _welcome: PromptBubble = null      # IR-127: the hero's line on the home page
var _welcome_hand: TutorialHand = null # the hand on Play (first visit only)
var _welcome_kind: String = ""         # "first_visit", "welcome_back" or "no_lives"
var _reset_row: HBoxContainer = null   # IR-138: "New game (reset)" + confirm + cancel (debug builds only; freed in release builds)


func _ready() -> void:
	name = "HomeView"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP   # nothing under the home screen can be tapped
	_picture = TextureRect.new()
	_picture.name = "HomePicture"
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_picture)
	_wash = ColorRect.new()
	_wash.name = "Wash"
	_wash.color = WASH
	_wash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_wash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_wash)
	_margin = MarginContainer.new()
	_margin.name = "Margin"
	_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_margin)
	_column = VBoxContainer.new()
	_column.name = "Column"
	_column.add_theme_constant_override("separation", 24)
	_column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_margin.add_child(_column)
	_build_top_row()
	_title = UiKit.label("Zodiac Forest", 124, "RedLabel")
	_title.name = "TitleLabel"
	_column.add_child(_title)
	_build_progress()
	_build_areas()
	var spacer: Control = Control.new()   # the picture shows through here
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_column.add_child(spacer)
	_message = UiKit.label("", UiKit.FONT_BODY, "RedLabel")
	_message.name = "MessageLabel"
	_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_message.visible = false
	_column.add_child(_message)
	play_button = UiKit.button("Play", false, Vector2(720, 170))
	play_button.name = "PlayButton"
	play_button.add_theme_font_size_override("font_size", 68)
	play_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	play_button.pressed.connect(func() -> void: play_pressed.emit())
	_column.add_child(play_button)
	var timer: Timer = Timer.new()
	timer.wait_time = 1.0
	timer.autostart = true
	timer.timeout.connect(func() -> void:
		if is_visible_in_tree():
			second_passed.emit())
	add_child(timer)
	_ensure_welcome()
	_welcome_hand = TutorialHand.new()
	_welcome_hand.name = "WelcomeHand"
	add_child(_welcome_hand)
	_welcome_hand.z_index = 4
	resized.connect(_layout)
	_layout()


## Keeps the content clear of a notch or gesture bar (view pixels).
func set_safe_margins(top: float, bottom: float) -> void:
	_safe_top = top
	_safe_bottom = bottom
	_layout()


## The text under the title area above Play (e.g. "This level couldn't be loaded"); "" hides it.
func set_message(text: String) -> void:
	_message.text = text
	_message.visible = text != ""


## Shows the home screen with the save's values and the hero's welcome line (IR-127); the message is cleared.
func show_home(save: SaveService, mark_welcome: bool = true) -> void:
	visible = true
	set_message("")
	refresh(save)
	show_welcome(save, mark_welcome)   # IR-127
	_show_confirm(false)


## Fills every label from the save (reads only, via HomeScreen).
func refresh(save: SaveService) -> void:
	_coins.text = str(HomeScreen.coins(save))
	_lives.text = "%d / %d" % [HomeScreen.lives(save), MetaRules.MAX_LIVES]
	_countdown.visible = HomeScreen.show_countdown(save)
	if _countdown.visible:
		var left: int = HomeScreen.lives_countdown(save)
		_countdown.text = "Next life in %02d:%02d" % [left / 60, left % 60]
	_badge.visible = HomeScreen.show_unlimited_badge(save)
	_levels.text = "%d / %d" % [HomeScreen.levels_won(save), MetaRules.LAST_LEVEL]
	_fragments.text = "%d / %d" % [HomeScreen.fragments(save), MetaRules.RAT_FRAGMENTS_NEEDED]
	var guardians: Array = HomeScreen.guardians_restored(save)
	_guardians.text = "%s restored" % String(guardians[0]).capitalize() if not guardians.is_empty() else "None yet"
	var target: Dictionary = HomeScreen.play_target(save)
	var level: int = int(target.level)
	if String(target.reason) == "finished":
		play_button.text = "All levels won!"
		play_button.disabled = true
	else:
		play_button.text = "Play Level %d" % level
		play_button.disabled = false
	var areas: Array[Dictionary] = HomeScreen.areas(save)
	var current_key: String = CharacterArt.background_key(clampi(save.next_level(), 1, MetaRules.LAST_LEVEL), true)
	for i in range(areas.size()):
		_show_area(_areas[i], areas[i])
	_set_picture(current_key)
	_follow_lives(save)


# ---------------------------------------------------------------- building

func _plate(min_size: Vector2) -> PanelContainer:
	var p: PanelContainer = PanelContainer.new()
	p.theme_type_variation = "PlatePanel"
	p.custom_minimum_size = min_size
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


func _build_top_row() -> void:
	var row: HBoxContainer = HBoxContainer.new()
	row.name = "TopRow"
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_column.add_child(row)
	var coin_plate: PanelContainer = _plate(Vector2(300, 100))
	coin_plate.name = "CoinPlate"
	coin_plate.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var coin_box: HBoxContainer = HBoxContainer.new()
	coin_box.alignment = BoxContainer.ALIGNMENT_CENTER
	coin_box.add_theme_constant_override("separation", 12)
	coin_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coin_box.add_child(UiKit.picture("UI_COIN", 56))
	_coins = UiKit.label("0", 44)
	_coins.name = "CoinsLabel"
	coin_box.add_child(_coins)
	coin_plate.add_child(coin_box)
	row.add_child(coin_plate)
	var gap: Control = Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(gap)
	var right: VBoxContainer = VBoxContainer.new()
	right.add_theme_constant_override("separation", 8)
	right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(right)
	var lives_plate: PanelContainer = _plate(Vector2(300, 100))
	lives_plate.name = "LivesPlate"
	lives_plate.size_flags_horizontal = Control.SIZE_SHRINK_END
	var lives_box: HBoxContainer = HBoxContainer.new()
	lives_box.alignment = BoxContainer.ALIGNMENT_CENTER
	lives_box.add_theme_constant_override("separation", 12)
	lives_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lives_box.add_child(UiKit.picture("UI_HEART", 60))
	_lives = UiKit.label("5 / 5", 44)
	_lives.name = "LivesLabel"
	lives_box.add_child(_lives)
	lives_plate.add_child(lives_box)
	right.add_child(lives_plate)
	_countdown = UiKit.label("", UiKit.FONT_SMALL + 4, "RedLabel")
	_countdown.name = "CountdownLabel"
	_countdown.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_countdown.size_flags_horizontal = Control.SIZE_SHRINK_END
	_countdown.visible = false
	right.add_child(_countdown)
	_badge = PanelContainer.new()
	_badge.name = "UnlimitedBadge"
	_badge.theme_type_variation = "BadgePanel"
	_badge.size_flags_horizontal = Control.SIZE_SHRINK_END
	_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_badge.add_child(UiKit.label("Unlimited lives", UiKit.FONT_SMALL, "RedLabel"))
	_badge.visible = false
	right.add_child(_badge)


## One caption on the left and a value on the right, inside the progress panel.
func _progress_row(box: VBoxContainer, caption: String, value_name: String) -> Label:
	var row: HBoxContainer = HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var c: Label = UiKit.label(caption, UiKit.FONT_BODY)
	c.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(c)
	var v: Label = UiKit.label("", UiKit.FONT_BODY, "NumberLabel")
	v.name = value_name
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(v)
	box.add_child(row)
	return v


func _build_progress() -> void:
	var panel: PanelContainer = PanelContainer.new()
	panel.name = "ProgressPanel"
	panel.theme_type_variation = "KitPanel"
	panel.add_theme_stylebox_override("panel", UiKit.box("UI_PANEL", Vector2(34, 18)))
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(box)
	_levels = _progress_row(box, "Levels won", "LevelsLabel")
	_fragments = _progress_row(box, "Soul fragments", "FragmentsLabel")
	_guardians = _progress_row(box, "Guardians", "GuardiansLabel")
	_column.add_child(panel)


func _build_areas() -> void:
	_areas_row = HBoxContainer.new()
	_areas_row.name = "AreasRow"
	_areas_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_areas_row.add_theme_constant_override("separation", int(AREA_GAP))
	_areas_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_column.add_child(_areas_row)
	for k in range(1, HomeScreen.AREA_COUNT + 1):
		var root: VBoxContainer = VBoxContainer.new()
		root.name = "Area%d" % k
		root.add_theme_constant_override("separation", 4)
		root.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var tile: Control = Control.new()
		tile.name = "Tile"
		tile.clip_contents = true
		tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(tile)
		var thumb: TextureRect = TextureRect.new()
		thumb.name = "Thumbnail"
		thumb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		thumb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		thumb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		thumb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tile.add_child(thumb)
		var grey: ColorRect = ColorRect.new()
		grey.name = "LockedTile"
		grey.color = Color(0.62, 0.6, 0.58, 1.0)
		grey.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		grey.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tile.add_child(grey)
		var lock: TextureRect = UiKit.picture("UI_LOCK", 80)
		lock.name = "Lock"
		lock.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		lock.grow_horizontal = Control.GROW_DIRECTION_BOTH
		lock.grow_vertical = Control.GROW_DIRECTION_BOTH
		tile.add_child(lock)
		var rim: Panel = Panel.new()
		rim.name = "Rim"
		rim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		rim.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tile.add_child(rim)
		var name_label: Label = UiKit.label("", 28, "RedLabel")
		name_label.name = "NameLabel"
		name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		root.add_child(name_label)
		var progress: Label = UiKit.label("", 32, "RedLabel")
		progress.name = "ProgressLabel"
		root.add_child(progress)
		_areas_row.add_child(root)
		_areas.append({"root": root, "tile": tile, "thumb": thumb, "grey": grey, "lock": lock, "rim": rim, "name": name_label, "progress": progress})


# ---------------------------------------------------------------- showing

func _show_area(parts: Dictionary, area: Dictionary) -> void:
	var visited: bool = bool(area.visited)
	(parts.name as Label).text = String(area.name)
	(parts.progress as Label).text = "%d / %d" % [int(area.won), HomeScreen.LEVELS_PER_AREA] if visited else ""
	(parts.root as Control).modulate = Color.WHITE if visited else Color(1, 1, 1, 0.75)
	(parts.grey as Control).visible = not visited
	(parts.lock as Control).visible = not visited
	(parts.thumb as TextureRect).texture = _thumbnail(String(area.thumbnail_key)) if visited else null
	var rim: StyleBoxFlat = StyleBoxFlat.new()
	rim.bg_color = Color(0, 0, 0, 0)
	rim.set_border_width_all(9 if bool(area.current) else 3)
	rim.border_color = GOLD if bool(area.current) else (UiKit.BROWN if visited else GREY)
	(parts.rim as Panel).add_theme_stylebox_override("panel", rim)


## A small smooth copy of a background picture (made once per picture).
func _thumbnail(key: String) -> Texture2D:
	if _thumbs.has(key):
		return _thumbs[key] as Texture2D
	var tex: Texture2D = CharacterArt.texture(key)
	if tex == null:
		return null
	var img: Image = tex.get_image()
	if img == null:
		return tex
	img = img.duplicate() as Image
	if img.is_compressed():
		img.decompress()
	img.resize(THUMB_PX.x, THUMB_PX.y, Image.INTERPOLATE_LANCZOS)
	img.generate_mipmaps()
	var out: ImageTexture = ImageTexture.create_from_image(img)
	_thumbs[key] = out
	return out


func _set_picture(key: String) -> void:
	if key != _picture_key:
		_picture_key = key
		_picture.texture = CharacterArt.texture(key)
	_layout()


## Sizes the picture to cover the view, the content column to MAX_WIDTH, and the area tiles to fit the row.
func _layout() -> void:
	if _picture == null or size.x <= 0.0 or size.y <= 0.0:
		return
	if _picture.texture != null:
		var cover: Rect2 = UiLayout.cover_rect(_picture.texture.get_size(), size)
		_picture.position = cover.position
		_picture.size = cover.size
	var content: float = minf(size.x - 2.0 * EDGE, MAX_WIDTH)
	var side: int = roundi((size.x - content) / 2.0)
	_margin.add_theme_constant_override("margin_left", side)
	_margin.add_theme_constant_override("margin_right", side)
	_margin.add_theme_constant_override("margin_top", roundi(EDGE + _safe_top))
	_margin.add_theme_constant_override("margin_bottom", roundi(BOTTOM_GAP + _safe_bottom))
	var tile: float = floorf((content - AREA_GAP * float(HomeScreen.AREA_COUNT - 1)) / float(HomeScreen.AREA_COUNT))
	for parts in _areas:
		(parts.tile as Control).custom_minimum_size = Vector2(tile, tile * 1.1)
		(parts.name as Label).custom_minimum_size = Vector2(tile, 0)
		(parts.progress as Label).custom_minimum_size = Vector2(tile, 0)
	_message.custom_minimum_size = Vector2(content, 0)
	_place_welcome.call_deferred()


# ---------------------------------------------------------------- welcome page (IR-127)

## The hero's line on the home page: first visit (with a hand on Play), welcome back, or out of lives. `mark` is false to look
## without marking the first visit as seen. The line is chosen once per visit; refresh() only swaps to or from "no_lives".
func show_welcome(save: SaveService, mark: bool = true) -> void:
	var page: Dictionary = HomeScreen.welcome(save, "", mark)
	_show_welcome_kind(String(page.kind), String(page.speaker), String(page.text))


func _show_welcome_kind(kind: String, speaker: String, text: String) -> void:
	_welcome_kind = kind
	_ensure_welcome()
	_welcome.show_line(speaker, text)
	_place_welcome.call_deferred()



## IR-263: the welcome bubble exists only while the home page is up, so a level screen holds ONE PromptBubble (its own banner).
func _ensure_welcome() -> void:
	if _welcome != null and is_instance_valid(_welcome):
		return
	_welcome = PromptBubble.new()
	_welcome.name = "WelcomeBubble"
	add_child(_welcome)

## Sizes and places the bubble above the Play button and the hand on it (after the column has settled).
func _place_welcome() -> void:
	if _welcome_hand != null and not is_visible_in_tree():
		_welcome_hand.stop()   # the level is showing: no home pointer behind it (IR-149)
		return
	if _welcome == null or not _welcome.visible or play_button == null:
		return
	var play: Rect2 = play_button.get_global_rect()
	_welcome.set_viewport_size(size)   # IR-150
	_welcome.place(size.x, size.x / 2.0, play.position.y - _welcome.total_height() - 48.0)
	if _welcome_kind == "first_visit":
		_welcome_hand.tap(play.get_center() + Vector2(120, 10) - global_position)
	else:
		_welcome_hand.stop()


## While the home page is open the line follows the lives: 0 lives shows the out-of-lives line, and back to a welcome when they return.
func _follow_lives(save: SaveService) -> void:
	if _welcome == null or _welcome_kind == "":
		return
	var out: bool = save.lives() <= 0 and not save.unlimited_lives_active()
	if out and _welcome_kind != "no_lives":
		var line: Dictionary = TutorialPrompts.home_line("no_lives")
		_show_welcome_kind("no_lives", String(line.get("speaker", "")), String(line.get("text", "")))
	elif not out and _welcome_kind == "no_lives":
		var back: Dictionary = TutorialPrompts.home_line("welcome_back")
		_show_welcome_kind("welcome_back", String(back.get("speaker", "")), String(back.get("text", "")))


func welcome_kind() -> String:
	return _welcome_kind


func welcome_hand_visible() -> bool:
	return _welcome_hand != null and _welcome_hand.visible


# ---------------------------------------------------------------- New game (reset), debug builds only (IR-138)

## Builds the small reset row under Play in a debug build; in a release build the nodes are freed, not hidden.
func set_debug(is_debug: bool) -> void:
	var want: bool = HomeScreen.reset_button_visible(is_debug)
	if not want:
		if _reset_row != null:
			_reset_row.free()
			_reset_row = null
		return
	if _reset_row != null:
		return
	_reset_row = HBoxContainer.new()
	_reset_row.name = "NewGameRow"
	_reset_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_reset_row.add_theme_constant_override("separation", 16)
	_reset_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var reset: Button = _small_button("New game (reset)", "NewGameResetButton")
	reset.pressed.connect(func() -> void: _show_confirm(true))
	var confirm: Button = _small_button("Yes, reset", "NewGameConfirmButton")
	confirm.pressed.connect(func() -> void:
		_show_confirm(false)
		new_game_confirmed.emit())
	var cancel: Button = _small_button("Cancel", "NewGameCancelButton")
	cancel.pressed.connect(func() -> void: _show_confirm(false))
	_reset_row.add_child(reset)
	_reset_row.add_child(confirm)
	_reset_row.add_child(cancel)
	_column.add_child(_reset_row)
	_show_confirm(false)


func _small_button(text: String, node_name: String) -> Button:
	var b: Button = UiKit.button(text, false, Vector2(300, 80))
	b.name = node_name
	b.add_theme_font_size_override("font_size", 32)
	return b


func _show_confirm(on: bool) -> void:
	if _reset_row == null:
		return
	(_reset_row.get_node("NewGameConfirmButton") as Control).visible = on
	(_reset_row.get_node("NewGameCancelButton") as Control).visible = on


## The home screen is leaving: its pointer hand stops, so only one hand is ever visible (the level's, IR-149).
func stop_welcome_hand() -> void:
	if _welcome_hand != null:
		_welcome_hand.stop()
	if _welcome != null and is_instance_valid(_welcome):   # IR-263: the level screen holds one PromptBubble only
		remove_child(_welcome)
		_welcome.queue_free()
		_welcome = null
