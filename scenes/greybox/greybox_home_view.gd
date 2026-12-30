# The landing page (IR-306, option B): coins and a hearts pill with the next-life timer on top, the two-line title, a large Kancil, the hero's
# welcome box with "Chapter N", a big "Play Level N" button and a bottom row Journal / Guardians / How to play / Settings.
# It only shows what LandingModel and HomeScreen say and sends signals back; greybox.gd does the rest. No sound switches, no counts, no reset here.
# PROVISIONAL (AI, 28 Dec 2026): the layout follows handoffs/playtest-2026-12-28.md section 9; Kancil's idle sprite stands in for the final picture.
# Check: F5 the greybox scene: it opens on this page; tests/screens/test_landing_ir306.gd.
class_name GreyboxHomeView
extends Control

signal play_pressed
signal second_passed   # once a second while visible; the scene refreshes the timer
signal screen_requested(screen: String)   # a bottom-row button: "journal", "guardians", "how_to_play" or "settings"

const EDGE: float = 24.0              # gap to the view's edge (plus any safe area)
const MAX_WIDTH: float = 1000.0       # widest content column, so an iPad does not stretch it
const BOTTOM_GAP: float = 48.0
const WASH: Color = Color(1.0, 0.96, 0.86, 0.32)   # light wash over the picture so text reads
const SCREENS: Array[String] = ["journal", "guardians", "how_to_play", "settings"]
const BUTTON_NAMES: Array[String] = ["JournalButton", "GuardiansButton", "HowToPlayButton", "SettingsButton"]

var play_button: Button
var _picture: TextureRect
var _hero: TextureRect   # IR-346: the big hero, drawn at HeroScale.HERO_PICTURE_SCALE x the landing factor
var _picture_key: String = ""
var _margin: MarginContainer
var _column: VBoxContainer
var _coins: Label
var _lives: Label
var _badge: PanelContainer
var _message: Label
var _chapter: Label
var _bottom_row: HBoxContainer
var _safe_top: float = 0.0
var _safe_bottom: float = 0.0
var _welcome: PromptBubble = null      # IR-127: the hero's line on the home page
var _welcome_hand: TutorialHand = null # the hand on Play (first visit only)
var _welcome_kind: String = ""         # "first_visit", "welcome_back" or "no_lives"


func _ready() -> void:
	name = "HomeView"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP   # nothing under the home screen can be tapped
	_picture = TextureRect.new()
	_picture.name = "HomePicture"
	_picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_picture)
	var wash: ColorRect = ColorRect.new()
	wash.name = "Wash"
	wash.color = WASH
	wash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	wash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(wash)
	_margin = MarginContainer.new()
	_margin.name = "Margin"
	_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_margin)
	_column = VBoxContainer.new()
	_column.name = "Column"
	_column.add_theme_constant_override("separation", 18)
	_column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_margin.add_child(_column)
	_build_top_row()
	var title: Label = UiKit.label("Zodiac\nForest", 112, "RedLabel")
	title.name = "TitleLabel"
	_column.add_child(title)
	var hero: TextureRect = TextureRect.new()   # placeholder: Kancil's idle sprite until the landing art exists
	hero.name = "HeroPicture"
	hero.texture = CharacterArt.texture("HERO_kancil_idle")
	hero.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	hero.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hero.size_flags_horizontal = Control.SIZE_SHRINK_CENTER   # IR-346: drawn at its own size, never stretched to fill the space
	hero.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hero.custom_minimum_size = Vector2.ONE * HeroScale.square_side("landing", Vector2(1080.0, 1920.0))
	hero.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hero = hero
	var slot: CenterContainer = CenterContainer.new()   # takes the free height and keeps the hero in the middle of it
	slot.name = "HeroSlot"
	slot.size_flags_vertical = Control.SIZE_EXPAND_FILL
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.add_child(hero)
	_column.add_child(slot)
	_message = UiKit.label("", UiKit.FONT_BODY, "RedLabel")
	_message.name = "MessageLabel"
	_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_message.visible = false
	_column.add_child(_message)
	_chapter = UiKit.label("Chapter 1", UiKit.FONT_BODY, "RedLabel")
	_chapter.name = "ChapterLabel"
	_column.add_child(_chapter)
	play_button = UiKit.button("Play", false, Vector2(720, 170))
	play_button.name = "PlayButton"
	play_button.add_theme_font_size_override("font_size", 68)
	play_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	play_button.pressed.connect(func() -> void: play_pressed.emit())
	_column.add_child(play_button)
	_build_bottom_row()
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


## The text above Play (e.g. "This level couldn't be loaded"); "" hides it.
func set_message(text: String) -> void:
	_message.text = text
	_message.visible = text != ""


## Shows the home screen with the save's values and the hero's welcome line (IR-127); the message is cleared.
func show_home(save: SaveService, mark_welcome: bool = true) -> void:
	visible = true
	set_message("")
	refresh(save)
	show_welcome(save, mark_welcome)   # IR-127


## Fills every label from the save (reads only).
func refresh(save: SaveService) -> void:
	_coins.text = str(HomeScreen.coins(save))
	_lives.text = LandingModel.pill_text(save)
	_badge.visible = HomeScreen.show_unlimited_badge(save)
	_chapter.text = LandingModel.chapter_text(save)
	play_button.text = LandingModel.play_text(save)
	play_button.disabled = not LandingModel.play_enabled(save)
	_set_picture(CharacterArt.background_key(clampi(save.next_level(), 1, MetaRules.LAST_LEVEL), true))
	_follow_lives(save)


# ---------------------------------------------------------------- building

## One pill: a small picture and a label that holds the whole text. Returns the label.
func _pill(row: HBoxContainer, plate_name: String, icon_key: String, label_name: String, min_width: float) -> Label:
	var plate: PanelContainer = PanelContainer.new()
	plate.name = plate_name
	plate.theme_type_variation = "PlatePanel"
	plate.custom_minimum_size = Vector2(min_width, 100)
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box: HBoxContainer = HBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 12)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(UiKit.picture(icon_key, 56))
	var label: Label = UiKit.label("", 44)
	label.name = label_name
	box.add_child(label)
	plate.add_child(box)
	row.add_child(plate)
	return label


func _build_top_row() -> void:
	var row: HBoxContainer = HBoxContainer.new()
	row.name = "TopRow"
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_column.add_child(row)
	_coins = _pill(row, "CoinPlate", "UI_COIN", "CoinsLabel", 260)
	var gap: Control = Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(gap)
	_lives = _pill(row, "LivesPlate", "UI_HEART", "LivesLabel", 380)
	_badge = PanelContainer.new()
	_badge.name = "UnlimitedBadge"
	_badge.theme_type_variation = "BadgePanel"
	_badge.size_flags_horizontal = Control.SIZE_SHRINK_END
	_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_badge.add_child(UiKit.label("Unlimited lives", UiKit.FONT_SMALL, "RedLabel"))
	_badge.visible = false
	_column.add_child(_badge)
	var retired: Label = Label.new()   # IR-306: the timer lives in the heart pill now; this stays hidden so older checks still find a node
	retired.name = "CountdownLabel"
	retired.visible = false
	_column.add_child(retired)


func _build_bottom_row() -> void:
	_bottom_row = HBoxContainer.new()
	_bottom_row.name = "BottomRow"
	_bottom_row.add_theme_constant_override("separation", 10)
	_bottom_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_column.add_child(_bottom_row)
	var texts: Array = LandingModel.bottom_buttons()
	for i in range(texts.size()):
		var b: Button = UiKit.button(String(texts[i]), true, Vector2(0, 110))
		b.name = BUTTON_NAMES[i]
		b.add_theme_font_size_override("font_size", 30)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func() -> void: screen_requested.emit(SCREENS[i]))
		_bottom_row.add_child(b)


# ---------------------------------------------------------------- showing

func _set_picture(key: String) -> void:
	if key != _picture_key:
		_picture_key = key
		_picture.texture = CharacterArt.texture(key)


## Sizes the content column to MAX_WIDTH and keeps it clear of notches.
func _layout() -> void:
	if _margin == null or size.x <= 0.0 or size.y <= 0.0:
		return
	var content: float = minf(size.x - 2.0 * EDGE, MAX_WIDTH)
	var side: int = roundi((size.x - content) / 2.0)
	_margin.add_theme_constant_override("margin_left", side)
	_margin.add_theme_constant_override("margin_right", side)
	_margin.add_theme_constant_override("margin_top", roundi(EDGE + _safe_top))
	_margin.add_theme_constant_override("margin_bottom", roundi(BOTTOM_GAP + _safe_bottom))
	_message.custom_minimum_size = Vector2(content, 0)
	_hero.custom_minimum_size = Vector2.ONE * HeroScale.square_side("landing", size)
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


## Puts the dialogue box just above the chapter line (over the lower part of the big hero) and the hand on Play.
func _place_welcome() -> void:
	if _welcome_hand != null and not is_visible_in_tree():
		_welcome_hand.stop()   # the level is showing: no home pointer behind it (IR-149)
		return
	if _welcome == null or not _welcome.visible or play_button == null:
		return
	_welcome.set_viewport_size(size)   # IR-150
	var portrait: Variant = _welcome.get("_portrait")   # the big hero picture stands in for the bubble's own small one
	if portrait is TextureRect:
		(portrait as TextureRect).visible = false
	var chapter_top: float = _chapter.get_global_rect().position.y - global_position.y
	_welcome.place(size.x, size.x / 2.0, maxf(chapter_top - _welcome.total_height() - 12.0, 0.0))
	if _welcome_kind == "first_visit":
		var play: Rect2 = play_button.get_global_rect()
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


## Puts the welcome box and hand back after the landing page was covered by a page.
func place_welcome() -> void:
	_place_welcome.call_deferred()


## The home screen is leaving: its pointer hand stops, so only one hand is ever visible (the level's, IR-149).
func stop_welcome_hand() -> void:
	if _welcome_hand != null:
		_welcome_hand.stop()
	if _welcome != null and is_instance_valid(_welcome):   # IR-263: the level screen holds one PromptBubble only
		remove_child(_welcome)
		_welcome.queue_free()
		_welcome = null
