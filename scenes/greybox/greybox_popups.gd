# The grey box's pop-ups, built from the UI kit and centred in the view over a dark see-through layer: win,
# continue offer, retry, booster choice (level 16+) and pause (stories: GreyboxStoryView). Also the Peach Toss pop-up, which
# sits next to the tapped cell with no dark layer. It only builds and shows them; greybox.gd fills in the text
# and connects the buttons. No X close buttons (owner, 19 Dec). Check: F5 the greybox scene, run out of moves
# (press 1 then Retry) and tap pause.
class_name GreyboxPopups
extends Control

const PANEL_WIDTH: float = 820.0
const PRE_ITEMS: Array[String] = ["rocket", "crane", "firecracker"]
const PRE_LOOKS: Dictionary = {"rocket": "rocket_row", "crane": "crane", "firecracker": "firecracker"}
const PRE_TILE: float = 190.0
const LINE_BUTTON: float = 120.0

var _dim: ColorRect
var _panel: PanelContainer
var _pages: Dictionary = {}   # pop-up name -> its VBoxContainer inside the panel

# win
var win_coins: HBoxContainer
var win_rockets: Label
var win_milestone: Label
var win_hero: TextureRect
var win_title: Label
var win_line: Label
var win_quip: Label
var win_streak: Label
var next_button: Button
var play_again_button: Button
var win_home_button: Button
# continue offer
var offer_price: HBoxContainer
var offer_held: HBoxContainer
var offer_warning: Label
var offer_buy_label: Label
var offer_count: Label
var accept_button: Button
var decline_button: Button
var offer_quip: Label
# retry
var retry_title: Label
var retry_lives: Label
var retry_text: Label
var retry_countdown: Label
var retry_hero: TextureRect
var retry_quip: Label
var retry_held: HBoxContainer
var retry_button: Button
var buy_lives_button: Button
var check_again_button: Button
var retry_home_button: Button
# life refill offer (IR-107): shown when Play or Next is pressed at 0 lives
var refill_lives: Label
var refill_held: HBoxContainer
var refill_message: Label
var refill_buy_button: Button
var refill_wait_button: Button
# booster choice
var pre_held: HBoxContainer
var pre_tiles: Dictionary = {}    # item -> {"button", "tick", "price"}
var pre_total: HBoxContainer
var pre_message: Label
var pre_start_button: Button
var pre_back_button: Button
# pause
var restart_button: Button
var life_line: Label
var resume_button: Button
var quit_button: Button
# Peach Toss line pop-up
var line_popup: PanelContainer
var line_buttons: Dictionary = {}   # line -> Button


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_line_popup()
	_dim = ColorRect.new()
	_dim.color = Color(0.03, 0.02, 0.05, 0.55)
	_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dim.mouse_filter = Control.MOUSE_FILTER_STOP   # nothing under a pop-up can be tapped
	_dim.visible = false
	add_child(_dim)
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	_panel = PanelContainer.new()
	_panel.theme_type_variation = "KitPanel"
	_panel.custom_minimum_size = Vector2(PANEL_WIDTH, 0)
	_panel.visible = false
	center.add_child(_panel)
	_build_win()
	_build_offer()
	_build_retry()
	_build_refill()
	_build_pre()
	_build_pause()


## Shows the pop-up `name` ("win", "offer", "retry", "refill", "pre", "pause"), or hides them all with "" (or an unknown name).
func show_page(page: String) -> void:
	for key in _pages:
		(_pages[key] as Control).visible = key == page
	_panel.visible = _pages.has(page)
	_dim.visible = _pages.has(page)


func current_page() -> String:
	for key in _pages:
		if (_pages[key] as Control).visible and _panel.visible:
			return key
	return ""


func _page(page: String) -> VBoxContainer:
	var box: VBoxContainer = VBoxContainer.new()
	box.name = page.capitalize()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 22)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.visible = false
	_panel.add_child(box)
	_pages[page] = box
	return box


func _centred(c: Control) -> Control:
	c.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	return c


func _wrap(l: Label) -> Label:
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(PANEL_WIDTH - 160, 0)
	return l


## A "You have [coin] N" row; the number is the row's "Value" label.
func _held_row() -> HBoxContainer:
	var row: HBoxContainer = UiKit.coin_row("0", UiKit.FONT_BODY, "")
	var caption: Label = UiKit.label("You have", UiKit.FONT_BODY)
	row.add_child(caption)
	row.move_child(caption, 0)
	return row


static func set_row_value(row: HBoxContainer, text: String) -> void:
	(row.get_node("Value") as Label).text = text


# ---------------------------------------------------------------- the pop-ups

func _build_win() -> void:
	var box: VBoxContainer = _page("win")
	win_title = UiKit.label("Level won!", 0, "TitleLabel")
	box.add_child(win_title)
	win_line = UiKit.label("", UiKit.FONT_BODY, "NumberLabel")   # "Level won +N", from ResultTexts
	box.add_child(win_line)
	# Provisional (AI, 19 Dec): Kancil's cheer pose until the owner picks a hero per level or chapter.
	win_hero = TextureRect.new()
	win_hero.texture = CharacterArt.texture("HERO_kancil_cheer")
	win_hero.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	win_hero.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	win_hero.custom_minimum_size = Vector2.ONE * HeroScale.square_side("popup", Vector2(1080.0, 1920.0))   # IR-346: set_view_size keeps it at the one hero scale
	win_hero.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(win_hero)
	win_coins = UiKit.coin_row("+0", UiKit.FONT_TITLE)
	box.add_child(win_coins)
	win_quip = _wrap(UiKit.label("", UiKit.FONT_SMALL))
	box.add_child(win_quip)
	win_streak = UiKit.label("", UiKit.FONT_SMALL, "NumberLabel")
	box.add_child(win_streak)
	win_milestone = UiKit.label("Milestone reached!", UiKit.FONT_BODY, "NumberLabel")   # placeholder text
	box.add_child(win_milestone)
	next_button = UiKit.button("Next level")   # text set from ResultTexts
	box.add_child(_centred(next_button))
	win_rockets = UiKit.label("", UiKit.FONT_SMALL)   # the small coin breakdown under the button (IR-314)
	box.add_child(win_rockets)
	win_home_button = UiKit.button("Home", true)   # IR-107: back to the home screen
	box.add_child(_centred(win_home_button))
	play_again_button = UiKit.button("Play again (debug)", true)
	box.add_child(_centred(play_again_button))


func _build_offer() -> void:
	var box: VBoxContainer = _page("offer")
	box.add_child(UiKit.label("Out of moves", 0, "TitleLabel"))
	offer_quip = _wrap(UiKit.label("", UiKit.FONT_SMALL))
	box.add_child(offer_quip)
	offer_buy_label = UiKit.label("", 60, "NumberLabel")   # the buy line, from ResultTexts
	box.add_child(offer_buy_label)
	offer_count = UiKit.label("", UiKit.FONT_SMALL)
	box.add_child(offer_count)
	offer_price = UiKit.coin_row("0", UiKit.FONT_TITLE)
	box.add_child(offer_price)
	offer_held = _held_row()
	box.add_child(offer_held)
	offer_warning = _wrap(UiKit.label("", UiKit.FONT_SMALL, "NumberLabel"))
	box.add_child(offer_warning)
	accept_button = UiKit.button("Buy")
	box.add_child(_centred(accept_button))
	decline_button = UiKit.button("Give up", true)
	box.add_child(_centred(decline_button))


func _build_retry() -> void:
	var box: VBoxContainer = _page("retry")
	retry_title = UiKit.label("Level failed", 0, "TitleLabel")
	box.add_child(retry_title)
	retry_hero = TextureRect.new()
	retry_hero.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	retry_hero.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	retry_hero.custom_minimum_size = Vector2(0, 300)
	retry_hero.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(retry_hero)
	retry_quip = _wrap(UiKit.label("", UiKit.FONT_SMALL))
	box.add_child(retry_quip)
	var lives_row: HBoxContainer = HBoxContainer.new()
	lives_row.alignment = BoxContainer.ALIGNMENT_CENTER
	lives_row.add_theme_constant_override("separation", 14)
	lives_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lives_row.add_child(UiKit.picture("UI_HEART", 84))
	retry_lives = UiKit.label("Lives: 5", UiKit.FONT_TITLE)
	lives_row.add_child(retry_lives)
	box.add_child(lives_row)
	retry_text = _wrap(UiKit.label("", UiKit.FONT_BODY))
	box.add_child(retry_text)
	retry_held = _held_row()
	box.add_child(retry_held)
	retry_button = UiKit.button(String(ResultTexts.fail_labels().try_again_text))
	box.add_child(_centred(retry_button))
	buy_lives_button = UiKit.button(String(ResultTexts.fail_labels().refill_text), false, Vector2(700, 120))
	buy_lives_button.icon = UiKit.icon("UI_COIN", 64)
	buy_lives_button.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	box.add_child(_centred(buy_lives_button))
	check_again_button = UiKit.button("Check lives again", true, Vector2(560, 120))
	retry_countdown = UiKit.label("", UiKit.FONT_BODY, "NumberLabel")
	box.add_child(retry_countdown)
	box.add_child(_centred(check_again_button))
	retry_home_button = UiKit.button(String(ResultTexts.fail_labels().home_text), true)   # IR-107: waiting at 0 lives means going home
	box.add_child(_centred(retry_home_button))


## The refill offer (IR-81, IR-107): buy all lives back, or wait.
func _build_refill() -> void:
	var box: VBoxContainer = _page("refill")
	box.add_child(UiKit.label("No lives left", 0, "TitleLabel"))
	var lives_row: HBoxContainer = HBoxContainer.new()
	lives_row.alignment = BoxContainer.ALIGNMENT_CENTER
	lives_row.add_theme_constant_override("separation", 14)
	lives_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lives_row.add_child(UiKit.picture("UI_HEART", 84))
	refill_lives = UiKit.label("0 / 5", UiKit.FONT_TITLE)
	lives_row.add_child(refill_lives)
	box.add_child(lives_row)
	box.add_child(_wrap(UiKit.label("Wait for a life to come back, or buy all 5.", UiKit.FONT_BODY)))
	refill_held = _held_row()
	box.add_child(refill_held)
	refill_message = _wrap(UiKit.label("", UiKit.FONT_SMALL, "NumberLabel"))
	box.add_child(refill_message)
	refill_buy_button = UiKit.button(String(ResultTexts.fail_labels().refill_text), false, Vector2(700, 120))
	box.add_child(_centred(refill_buy_button))
	refill_wait_button = UiKit.button("Wait", true)
	box.add_child(_centred(refill_wait_button))


func _build_pre() -> void:
	var box: VBoxContainer = _page("pre")
	box.add_child(UiKit.label("Start with a booster?", UiKit.FONT_BUTTON + 6, ""))
	pre_held = _held_row()
	box.add_child(pre_held)
	var row: HBoxContainer = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 26)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(row)
	for item in PRE_ITEMS:
		row.add_child(_pre_tile(item))
	pre_total = UiKit.coin_row("Total 0", UiKit.FONT_BODY)
	box.add_child(pre_total)
	pre_message = _wrap(UiKit.label("", UiKit.FONT_SMALL, "NumberLabel"))
	box.add_child(pre_message)
	pre_start_button = UiKit.button("Start")
	box.add_child(_centred(pre_start_button))
	pre_back_button = UiKit.button("Back", true)   # shown only when Restart opened the choice (IR-313)
	pre_back_button.name = "PreBackButton"
	box.add_child(_centred(pre_back_button))


## One pre-level item: a cream tile with the special's board picture (a tick over it when on) and its price under it.
func _pre_tile(item: String) -> Control:
	var col: VBoxContainer = VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var b: Button = UiKit.button("", true, Vector2(PRE_TILE, PRE_TILE))
	b.toggle_mode = true
	var look: Dictionary = {"kind": PRE_LOOKS[item], "color": "", "item": ""}
	var art: Control = Control.new()
	art.set_anchors_preset(Control.PRESET_FULL_RECT)
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.draw.connect(func() -> void:
		art.draw_set_transform(art.size / 2.0 - Vector2(0, 6))
		ObstacleTheme.draw_piece(art, look, minf(art.size.x, art.size.y) * 0.7, "right")
		art.draw_set_transform(Vector2.ZERO))
	b.add_child(art)
	var tick: TextureRect = UiKit.picture("UI_TICK", 76)
	tick.position = Vector2(PRE_TILE - 70, -14)
	tick.size = Vector2(76, 76)
	tick.visible = false
	b.add_child(tick)
	col.add_child(b)
	var price: HBoxContainer = UiKit.coin_row("", UiKit.FONT_SMALL)
	col.add_child(price)
	pre_tiles[item] = {"button": b, "tick": tick, "price": price}
	return col


func _build_pause() -> void:
	var box: VBoxContainer = _page("pause")
	box.add_child(UiKit.label("Paused", 0, "TitleLabel"))
	resume_button = UiKit.button("Resume", false)   # IR-313: no sound, music or vibration control here (they live in Settings)
	resume_button.name = "ResumeButton"
	box.add_child(_centred(resume_button))
	restart_button = UiKit.button("Restart level", true)
	restart_button.name = "RestartButton"
	box.add_child(_centred(restart_button))
	quit_button = UiKit.button("Quit level", true)
	quit_button.name = "QuitButton"
	box.add_child(_centred(quit_button))
	life_line = _wrap(UiKit.label("Quitting or restarting uses up a life.", UiKit.FONT_SMALL, "NumberLabel"))
	life_line.name = "LifeLine"
	box.add_child(life_line)


# ---------------------------------------------------------------- Peach Toss line pop-up (IR-99)

func _build_line_popup() -> void:
	line_popup = PanelContainer.new()
	line_popup.name = "LinePopup"
	line_popup.add_theme_stylebox_override("panel", UiKit.box("UI_PANEL", Vector2(36, 36)))
	line_popup.visible = false
	var grid: GridContainer = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	line_popup.add_child(grid)
	for line in BoosterService.PEACH_LINES:   # the arrow for each line: UiArt.arrow_key (section 19)
		var b: Button = UiKit.button("", true, Vector2(LINE_BUTTON, LINE_BUTTON))
		b.icon = UiKit.icon(UiArt.arrow_key(line), 84)
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.add_theme_constant_override("icon_max_width", 84)
		b.tooltip_text = line
		grid.add_child(b)
		line_buttons[line] = b
	add_child(line_popup)


# ---------------------------------------------------------------- where the Peach Toss pop-up sits (IR-194 rule 8)

## The level screen whose layout the pop-up rect reads (set by greybox.gd every layout). Without a matching screen the rect
## falls back to a plain centred 9 x 9 board.
static var layout_owner: Object = null


## The pop-up's outer box for a tap on `cell` on a view of `screen_size`: right of the cell (left near the board's right edge), moved to
## the nearest spot that is on screen, off the booster buttons and the prompt band and clear of all four arrows. Same arguments, same Rect2.
static func peach_toss_popup_rect(cell: Vector2i, screen_size: Vector2) -> Rect2:
	var screen: Rect2 = Rect2(Vector2.ZERO, screen_size)
	var owner_ok: bool = layout_owner != null and is_instance_valid(layout_owner) and (layout_owner as Control).size.is_equal_approx(screen_size) \
			and (layout_owner.get("session") as LevelSession) != null and (layout_owner.get("session") as LevelSession).board() != null
	var popup_size: Vector2 = Vector2(LINE_BUTTON * 2.0 + 10.0 + 72.0, LINE_BUTTON * 2.0 + 10.0 + 72.0)
	var origin: Vector2
	var cs: float
	var board: BoardModel
	var blockers: Array[Rect2] = []
	var soft: Array[Rect2] = []
	if owner_ok:
		var grid: Node2D = layout_owner.get("board_grid") as Node2D
		cs = float(grid.get("cell_size"))
		origin = grid.global_position
		board = (layout_owner.get("session") as LevelSession).board()
		var line_popup: Control = (layout_owner.get("popups") as GreyboxPopups).line_popup
		popup_size = line_popup.get_combined_minimum_size()
		var hud: GreyboxHud = layout_owner.get("hud") as GreyboxHud
		var frame: Rect2 = (layout_owner.get("board_frame") as Control).get_global_rect()
		var top: float = hud.booster_bar_top()
		soft.append(Rect2(0.0, 0.0, screen_size.x, hud.goal_row_bottom()))   # keep the top bar and goal row visible if there is room
		if top > frame.end.y:
			blockers.append(Rect2(0.0, frame.end.y, screen_size.x, top - frame.end.y))   # the prompt band
		for b in ["hoof_tap", "tail_slam", "peach_toss", "feather_fan"]:
			var r: Rect2 = hud.booster_rect(b)
			if r.size.x > 0.0 and r.size.y > 0.0:
				blockers.append(r)
	else:
		var rect: Rect2 = UiLayout.board_rect(screen_size, UiLayout.BOARD_CELLS, UiLayout.BOARD_CELLS)
		origin = rect.position
		cs = rect.size.x / float(UiLayout.BOARD_CELLS)
		board = BoardModel.new(UiLayout.BOARD_CELLS, UiLayout.BOARD_CELLS)
	var board_px: Vector2 = Vector2(board.width, board.height) * cs
	# The default spot (the old one): right of the cell, or left of it near the right edge, centred on the cell's row.
	var pos: Vector2 = origin + Vector2(cell.x + 1, cell.y) * cs
	if pos.x + popup_size.x > origin.x + board_px.x:
		pos.x = origin.x + cell.x * cs - popup_size.x
	pos.y = clampf(pos.y - (popup_size.y - cs) / 2.0, origin.y, origin.y + board_px.y - popup_size.y)
	var shapes: Array[PackedVector2Array] = PeachPopupSpot.arrows(board, cell, origin, cs)
	return PeachPopupSpot.choose(Rect2(pos, popup_size), screen, blockers, shapes, soft)


## IR-346: the win hero is drawn at the one hero picture scale x the pop-up factor, shrunk like the story for a small view (512 px canvas, never the visible part).
func set_view_size(view: Vector2) -> void:
	if win_hero != null:
		win_hero.custom_minimum_size = Vector2.ONE * HeroScale.square_side("popup", view)
