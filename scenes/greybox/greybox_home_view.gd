# The landing page (IR-306, option B): coins and a hearts pill with the next-life timer on top, the two-line title, the four friends in one row (IR-376), the hero's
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
const HERO_KEYS: Array[String] = ["binturong", "peafowl", "kancil", "red_panda"]   # IR-378: the draw order, back to front (Kancil over Binturong, Peafowl over Binturong, Red Panda over Kancil)
const MIRRORED: Array[String] = ["binturong", "peafowl"]   # these look left; the others look right
const CHEEK_GAP: float = 0.012   # Kancil-to-Binturong cheek gap as a share of the view width (IR-378 d: 0.37 to 2.2 percent)
const GROUND_RATIO: float = 0.57   # IR-388: the heroes' feet are this far down the view (on the path of the landing picture)
const KANCIL_SHIFT_FEET: float = 0.5   # IR-392 (amended 2 Jan 2027): Kancil moves this many Binturong feet (F) toward Binturong
const BINTURONG_SHIFT_FEET: float = 0.5   # ... and Binturong this many toward Kancil (total F)
const PHONES: Array[Vector2] = [Vector2(412, 915), Vector2(538, 802), Vector2(540, 960)]   # phone sizes the view aspect is matched against
const TAIL_ZONE: float = 0.30  # a neighbour may tuck behind the outer 30 percent of its hero's width on the tail side (IR-378 f)
const HEAD_BAND: float = 0.40   # the top 40 percent of a hero, where the cheek gap is measured

var play_button: Button
var _picture: TextureRect
var _hero_row: Control          # IR-376: the four heroes stand here, each drawn at HeroScale.square_side("landing", view)
var _heroes: Dictionary = {}       # key -> TextureRect
static var _used_rects: Dictionary = {}   # key -> the opaque part of its 512 px picture (Rect2i), read once
static var _row_edges: Dictionary = {}   # key -> [leftmost, rightmost opaque x of every canvas row]
var _original_centre_x: Dictionary = {}   # key -> centre x before the IR-392 shifts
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
	_build_heroes()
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
	_place_heroes()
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


# ---------------------------------------------------------------- the four heroes (IR-376)

## Four TextureRects in one parent; their child order is the draw order (Binturong, Red Panda, Peafowl, Kancil in front).
func _build_heroes() -> void:
	_hero_row = Control.new()
	_hero_row.name = "HeroRow"
	_hero_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_hero_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hero_row.resized.connect(_place_heroes)
	_hero_row.item_rect_changed.connect(_place_heroes)   # IR-388: the row moves when the text above changes
	for key in HERO_KEYS:
		var hero: TextureRect = TextureRect.new()
		hero.name = "LandingHero_%s" % key
		hero.texture = CharacterArt.texture("HERO_%s_idle" % key)
		hero.flip_h = MIRRORED.has(key)
		hero.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		hero.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		hero.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_hero_row.add_child(hero)
		_heroes[key] = hero
	_hero_row.custom_minimum_size.y = HeroScale.square_side("landing", Vector2(1080.0, 1920.0))
	_column.add_child(_hero_row)


## Where the opaque part of hero `key` is inside its square picture, in canvas px (mirrored heroes are flipped).
func _opaque(key: String) -> Rect2:
	_scan(key)
	var u: Rect2i = _used_rects[key]
	var left: float = float(u.position.x)
	if MIRRORED.has(key):
		left = HeroScale.CANVAS - float(u.end.x)
	return Rect2(left, float(u.position.y), float(u.size.x), float(u.size.y))


## Reads the picture once: its opaque rectangle and, for every canvas row, the leftmost and rightmost opaque pixel (as drawn, so flipped for mirrored heroes).
func _scan(key: String) -> void:
	if _used_rects.has(key):
		return
	var img: Image = (_heroes[key] as TextureRect).texture.get_image()
	if img.is_compressed():
		img.decompress()
	_used_rects[key] = img.get_used_rect()
	var lefts: PackedFloat32Array = PackedFloat32Array()
	var rights: PackedFloat32Array = PackedFloat32Array()
	for y in range(img.get_height()):
		var lo: int = -1
		var hi: int = -1
		for x in range(img.get_width()):
			if img.get_pixel(x, y).a > 0.5:
				if lo < 0:
					lo = x
				hi = x
		if lo < 0:
			lefts.append(INF)
			rights.append(-INF)
		elif MIRRORED.has(key):
			lefts.append(float(img.get_width() - 1 - hi))
			rights.append(float(img.get_width() - lo))
		else:
			lefts.append(float(lo))
			rights.append(float(hi + 1))
	_row_edges[key] = [lefts, rights]


## Lays the four heroes in a row on one ground line, left to right Red Panda, Kancil, Binturong, Peafowl (IR-378).
## Kancil and Binturong keep a small cheek gap; Red Panda tucks behind Kancil's tail side and Peafowl behind Binturong's tail side (the outer 30 percent of their width).
func _place_heroes() -> void:
	if _hero_row == null or _hero_row.size.x <= 0.0:
		return
	var side: float = HeroScale.square_side("landing", size)
	var s: float = side / HeroScale.CANVAS
	for key in HERO_KEYS:
		(_heroes[key] as TextureRect).size = Vector2(side, side)
		_scan(key)
	var rect: Dictionary = {}   # key -> opaque rect in screen px, relative to the picture's own top-left
	for key in HERO_KEYS:
		var o: Rect2 = _opaque(key)
		rect[key] = Rect2(o.position * s, o.size * s)
	# cheek gap: the smallest horizontal distance inside the head band, rows matched by their height above the feet
	var k: Rect2i = _used_rects["kancil"]
	var b: Rect2i = _used_rects["binturong"]
	var k_edges: Array = _row_edges["kancil"]
	var b_edges: Array = _row_edges["binturong"]
	# rows are matched by their height above the feet ("up"); the head band is the top 40 percent of each hero
	var k_band: Vector2i = Vector2i(k.size.y - int(float(k.size.y) * HEAD_BAND), k.size.y)   # up-range of Kancil's head band
	var b_band: Vector2i = Vector2i(b.size.y - int(float(b.size.y) * HEAD_BAND), b.size.y)
	var tightest: float = INF   # smallest (Binturong's left edge - Kancil's right edge) with both pictures' left sides at x = 0, in canvas px
	for up in range(maxi(k_band.x, b_band.x), mini(k_band.y, b_band.y)):
		var kr: float = (k_edges[1] as PackedFloat32Array)[k.end.y - 1 - up]
		var bl: float = (b_edges[0] as PackedFloat32Array)[b.end.y - 1 - up]
		if kr > -INF and bl < INF:
			tightest = minf(tightest, bl - kr)
	var gap: float = size.x * CHEEK_GAP
	var old_kancil_x: float = 0.0   # where Kancil stood before IR-392; Binturong, Red Panda and Peafowl are still placed from here
	var binturong_x: float = old_kancil_x + gap - tightest * s
	var br_rect: Rect2 = rect.binturong
	var x: Dictionary = {"kancil": old_kancil_x, "binturong": binturong_x}
	# the ORIGINAL IR-378 layout: Red Panda's right edge reaches into Kancil's tail zone, Peafowl's left edge into Binturong's tail zone
	x["red_panda"] = _panda_x(old_kancil_x, rect.kancil, s)
	x["peafowl"] = binturong_x + br_rect.end.x - TAIL_ZONE * br_rect.size.x - (rect.peafowl as Rect2).position.x
	var lo: float = INF
	var hi: float = -INF
	for key in HERO_KEYS:
		lo = minf(lo, float(x[key]) + (rect[key] as Rect2).position.x)
		hi = maxf(hi, float(x[key]) + (rect[key] as Rect2).end.x)
	var shift: float = (_hero_row.size.x - (hi - lo)) / 2.0 - lo   # centre the opaque part
	# IR-388: the feet stand on the grass path: GROUND_RATIO x the view height, whatever the column above does
	var feet: float = GROUND_RATIO * size.y - (_hero_row.global_position.y - global_position.y)
	_original_centre_x.clear()
	for key in HERO_KEYS:
		_original_centre_x[key] = _hero_row.global_position.x + float(x[key]) + shift + (rect[key] as Rect2).get_center().x
	# IR-392: only Kancil and Binturong move, each half a Binturong foot toward the other; Red Panda and Peafowl stay (he may now cover the fan)
	var f: float = _foot_drawn(s)
	x["kancil"] = float(x["kancil"]) + KANCIL_SHIFT_FEET * f
	x["binturong"] = float(x["binturong"]) - BINTURONG_SHIFT_FEET * f
	for key in HERO_KEYS:
		(_heroes[key] as TextureRect).position = Vector2(float(x[key]) + shift, feet - (rect[key] as Rect2).end.y)


## IR-392 (H11): global x of the centre of the hero's opaque part in the original IR-378 layout (both shifts 0, same recentring and view size).
func landing_original_centre_x(key: String) -> float:
	return float(_original_centre_x.get(key, 0.0))


## IR-392: F, the width of Binturong's front foot, in PHONE px at the current view size (tests/API_CONTRACT_h.md H11).
## Method (OQ-412 d): the unbroken opaque run holding his lowest opaque pixel, read 3 phone px above the lowest opaque row, at drawn scale 0.819.
## Measured values (F, phone px): see the report; Kancil and Binturong each move half of it.
func binturong_foot_px() -> float:
	var side: float = HeroScale.square_side("landing", size)
	return _foot_drawn(side / HeroScale.CANVAS) * _phone_per_view_px()


## F in view px at drawn scale `s` (screen px per canvas px).
func _foot_drawn(s: float) -> float:
	var tex: Texture2D = CharacterArt.texture("HERO_binturong_idle")
	var img: Image = tex.get_image()
	if img.is_compressed():
		img.decompress()
	var w: int = img.get_width()
	var u: Rect2i = img.get_used_rect()
	var low: int = u.end.y - 1
	var row: int = clampi(low - roundi(3.0 / _phone_per_view_px() / s), 0, img.get_height() - 1)
	var mirrored: bool = MIRRORED.has("binturong")
	# the lowest pixel: the first opaque one from the left, in the drawn orientation, on the lowest row
	var col: int = -1
	for i in range(w):
		if img.get_pixel(w - 1 - i if mirrored else i, low).a > 0.5:
			col = i
			break
	var best: int = 0
	var best_dist: int = 1 << 30
	var i: int = 0
	while i < w:
		if img.get_pixel(w - 1 - i if mirrored else i, row).a > 0.5:
			var j: int = i
			while j < w and img.get_pixel(w - 1 - j if mirrored else j, row).a > 0.5:
				j += 1
			var dist: int = 0 if (col >= i and col < j) else mini(absi(col - i), absi(col - (j - 1)))
			if dist < best_dist:
				best_dist = dist
				best = j - i
			i = j
		else:
			i += 1
	return float(best) * s


## Phone px per view px. The view only knows its own size, so the phone width is taken from the known phone shapes (412x915, 538x802, 540x960) when
## the aspect matches, else from the window, else 540 wide.
func _phone_per_view_px() -> float:
	var aspect: float = size.x / maxf(size.y, 1.0)
	for p in PHONES:
		if absf(aspect - p.x / p.y) < 0.01:
			return p.x / size.x
	var win: float = float(get_window().size.x) if is_inside_tree() else 0.0
	return win / size.x if win > 0.0 and size.x > 0.0 else 540.0 / maxf(size.x, 1.0)


## Red Panda's left x: as far right as he can stand with no pixel over Kancil's head band, and over the rest of Kancil only inside Kancil's tail zone (the left 30 percent of his width).
func _panda_x(kancil_x: float, kancil_rect: Rect2, s: float) -> float:
	var k: Rect2i = _used_rects["kancil"]
	var p: Rect2i = _used_rects["red_panda"]
	var k_left: PackedFloat32Array = (_row_edges["kancil"] as Array)[0]
	var p_right: PackedFloat32Array = (_row_edges["red_panda"] as Array)[1]
	var tail_end: float = kancil_x + kancil_rect.position.x + TAIL_ZONE * kancil_rect.size.x
	var band_up: int = k.size.y - int(float(k.size.y) * HEAD_BAND) - 3   # a few rows more than the band, for safety
	var best: float = tail_end - (_opaque("red_panda").end.x * s)
	for up in range(mini(k.size.y, p.size.y)):
		var pr: float = p_right[p.end.y - 1 - up]
		if pr == -INF:
			continue
		if up >= band_up:
			var kl: float = k_left[k.end.y - 1 - up]
			if kl < INF:
				best = minf(best, kancil_x + kl * s - 1.0 - pr * s)
	return best
