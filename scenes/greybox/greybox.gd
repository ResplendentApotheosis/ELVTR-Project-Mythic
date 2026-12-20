# Grey-box playable level: loads LEVEL_PATH with the real LevelLoader, lets you click/drag to swap or click a
# special to tap, plays the events with AnimationQueue, and shows moves, goals, coins, lives and the
# win / continue-offer / retry panels. All rules come from LevelSession -> the real modules.
# Debug builds only (DebugGate): "Play again", jump-to-level, a "moves next attempt" box (keys 1-9) and a
# "Level" box: press L (or click it), type 1-50, press Enter or Load to play res://levels/level_NNN.json.
# Hero booster buttons "Kancil: Hoof Tap" (IR-90), "Binturong: Tail Slam" (IR-97) and "Red Panda: Peach Toss"
# (IR-99): tap one, then tap a cell (Tail Slam hits the 3x3 block around it; Peach Toss opens a small pop-up of
# 4 lines through the cell, and picking one fires it); tap it again or off the board to cancel. One armed at a time.
# From level 16 the booster panel is the one pre-level pop-up, shown before Play (IR-95; owner decision, 5 Dec 2026, OQ-133 A / OQ-134).
# Story beats (IR-87, IR-98): 1 and 15 before the board, 17 and 20 right after Play, 25 after the win; tap = next panel, Skip = close.
# Check: press F5 in the editor (this is the main scene) and make a match; press L, type 11, press Enter, click Hoof Tap;
# press L, type 23, Enter, click Tail Slam ("free"), tap a cell; press L, type 29, Enter, click Peach Toss, tap a
# cell, hover and pick a line; press L, type 15, Enter: the story card shows first.
extends Control

## The level this scene starts with. The debug "Level" box (key L) switches to res://levels/level_NNN.json.
const LEVEL_PATH: String = "res://tests/level_loader/fixtures/level_fixture_012.json"
## A separate save file, so the grey box never touches the real player save.
const SAVE_PATH: String = "user://greybox_save.json"

@onready var board_view: GreyboxBoardView = $BoardView
@onready var background_art: TextureRect = $BackgroundArt
@onready var hud: VBoxContainer = $Hud
@onready var hud_backing: ColorRect = $HudBacking
@onready var queue: AnimationQueue = $AnimationQueue
@onready var level_label: Label = $Hud/LevelLabel
@onready var moves_label: Label = $Hud/MovesLabel
@onready var goals_label: Label = $Hud/GoalsLabel
@onready var wallet_label: Label = $Hud/WalletLabel
@onready var note_label: Label = $Hud/NoteLabel
@onready var win_panel: PanelContainer = $WinPanel
@onready var win_text: Label = $WinPanel/Box/Text
@onready var play_again_button: Button = $WinPanel/Box/PlayAgainButton
@onready var offer_panel: PanelContainer = $OfferPanel
@onready var offer_text: Label = $OfferPanel/Box/Text
@onready var offer_warning: Label = $OfferPanel/Box/Warning
@onready var accept_button: Button = $OfferPanel/Box/AcceptButton
@onready var decline_button: Button = $OfferPanel/Box/DeclineButton
@onready var retry_panel: PanelContainer = $RetryPanel
@onready var retry_text: Label = $RetryPanel/Box/Text
@onready var retry_button: Button = $RetryPanel/Box/RetryButton
@onready var buy_lives_button: Button = $RetryPanel/Box/BuyLivesButton
@onready var check_again_button: Button = $RetryPanel/Box/CheckAgainButton
@onready var pre_panel: PanelContainer = $PrePanel
@onready var pre_message: Label = $PrePanel/Box/Message
@onready var pre_total: Label = $PrePanel/Box/Total
@onready var pre_start_button: Button = $PrePanel/Box/StartButton
@onready var pre_buttons: Dictionary = {
	"rocket": $PrePanel/Box/RocketButton,
	"crane": $PrePanel/Box/CraneButton,
	"firecracker": $PrePanel/Box/FirecrackerButton,
}
@onready var hoof_button: Button = $Hud/HoofRow/HoofButton
## One button and one status label per hero booster, in the order they unlock.
@onready var hero_buttons: Dictionary = {
	"hoof_tap": $Hud/HoofRow/HoofButton,
	"tail_slam": $Hud/TailRow/TailButton,
	"peach_toss": $Hud/DashRow/DashButton,
	"feather_fan": $Hud/FanRow/FanButton,
}
@onready var hero_status: Dictionary = {
	"hoof_tap": $Hud/HoofRow/HoofStatus,
	"tail_slam": $Hud/TailRow/TailStatus,
	"peach_toss": $Hud/DashRow/DashStatus,
	"feather_fan": $Hud/FanRow/FanStatus,
}
@onready var story_panel: PanelContainer = $StoryPanel
@onready var story_title: Label = $StoryPanel/Box/Title
@onready var story_text: Label = $StoryPanel/Box/Text
@onready var story_hint: Label = $StoryPanel/Box/Hint
@onready var story_skip_button: Button = $StoryPanel/Box/SkipButton
@onready var forget_story_button: Button = $DebugPanel/ForgetStoryButton
@onready var debug_panel: VBoxContainer = $DebugPanel
@onready var debug_moves_box: SpinBox = $DebugPanel/Row/MovesBox
@onready var debug_status: Label = $DebugPanel/Status
@onready var debug_level_box: SpinBox = $DebugPanel/LevelRow/LevelBox
@onready var debug_load_button: Button = $DebugPanel/LevelRow/LoadButton

## The button caption of each hero booster (hero name: booster name, GDD "The four heroes").
const HERO_TITLES: Dictionary = {
	"hoof_tap": "Kancil: Hoof Tap",
	"tail_slam": "Binturong: Tail Slam",
	"peach_toss": "Red Panda: Peach Toss",
	"feather_fan": "Peafowl: Feather Fan",
}
## Short booster names for messages.
const HERO_NAMES: Dictionary = {"hoof_tap": "Hoof Tap", "tail_slam": "Tail Slam", "peach_toss": "Peach Toss", "feather_fan": "Feather Fan"}
## The Peach Toss pop-up's button captions, one per line value (IR-99). ASCII "\" and "/" because the
## built-in font has no arrow characters.
const LINE_TITLES: Dictionary = {
	"row": "Row",
	"col": "Column",
	"diag_down_right": "Diagonal \\",
	"diag_down_left": "Diagonal /",
}

var save: SaveService
var session: LevelSession
var input: BoardInput = null
var _note: String = ""
var _choosing: bool = false            # the start-of-level booster panel is open (IR-95)
var _choosing_retry: bool = false      # ... and the attempt it starts is a retry
var _pre_selected: Array = []          # the items switched on in the panel (the view keeps it; PreLevelChoice does not)
var _level_path: String = LEVEL_PATH   # the level file being played now
var _was_done: Dictionary = {}         # goal index -> true, goals that showed DONE before this move started
var _done_now: Dictionary = {}       # goal index -> true, for goals announced by goal_done during this move's animation
var _story: StoryPlayer = null         # the story beat on screen (null = none)
var _after_story: Callable = Callable()   # what to do when the story closes (e.g. build the board for level 1 / 15)
var _line_popup: PanelContainer = null # Peach Toss's 4-line pop-up, built in code (_build_line_popup)


func _ready() -> void:
	save = SaveService.new(SAVE_PATH, Callable(self, "_now"))
	session = LevelSession.new(LEVEL_PATH, save)
	queue.stage = board_view
	queue.finished.connect(_on_queue_finished)
	$Background.color = ObstacleTheme.BACKGROUND   # plain forest green; the placeholder skin lives in src/theme/
	hud.item_rect_changed.connect(_fit_hud_backing)
	_fit_hud_backing()
	hoof_button.icon = ObstacleTheme.hoof_icon()
	hoof_button.expand_icon = false
	for booster in hero_buttons:
		(hero_buttons[booster] as Button).pressed.connect(_on_hero_button.bind(booster))
	story_panel.gui_input.connect(_on_story_input)
	story_skip_button.pressed.connect(_on_story_skip)
	forget_story_button.pressed.connect(_on_forget_story)
	queue.goal_reached.connect(_on_goal_reached)
	play_again_button.pressed.connect(_on_play_again)
	accept_button.pressed.connect(_on_accept)
	decline_button.pressed.connect(_on_decline)
	retry_button.pressed.connect(_on_retry)
	buy_lives_button.pressed.connect(_on_buy_lives)
	check_again_button.pressed.connect(_refresh)
	buy_lives_button.text = "Buy all 5 lives (%d coins)" % MetaRules.BUY_LIVES_PRICE
	# Debug-only controls are hidden (and do nothing) in a release build.
	play_again_button.visible = session.debug_enabled
	debug_panel.visible = session.debug_enabled
	debug_moves_box.value_changed.connect(_on_debug_moves_changed)
	debug_load_button.pressed.connect(_on_debug_load)
	debug_level_box.get_line_edit().text_submitted.connect(_on_debug_level_submitted)
	for pre_name in pre_buttons:
		(pre_buttons[pre_name] as Button).pressed.connect(_on_pre_toggle.bind(pre_name))
	pre_start_button.pressed.connect(_on_pre_start)
	_build_line_popup()
	_show_debug_moves()
	_start_fresh()


## The save's clock: unix seconds (SaveService never reads the system clock itself).
func _now() -> int:
	return int(Time.get_unix_time_from_system())


func _start_fresh() -> void:
	_dev_make_level_playable()
	_begin_attempt(false)


## DEBUG BUILDS ONLY: SaveService only starts the next level in order (IR-79), and a won level can't be
## played again. So that this test level can always be played, the grey-box save is moved to it through
## LevelSession's debug shortcut. With the debug gate off (a release build) this does nothing.
func _dev_make_level_playable() -> void:
	var data: Variant = LevelLoader.read_level_file(_level_path)
	if not data is Dictionary:
		return
	var id: int = LevelLoader.as_int((data as Dictionary).get("id"), 0)
	if save.next_level() != id:
		session.debug_jump_to_level(id)


## Shows the level's background picture behind the board, scaled to cover the window (the TextureRect's
## "keep aspect covered" mode, centred). Provisional (AI, waits on the owner): always the decayed picture while
## playing. With no picture, the plain Background colour shows instead.
func _show_background() -> void:
	background_art.texture = CharacterArt.texture(CharacterArt.background_key(_level_number(), false))


## Keeps the dark backing just behind the HUD column, a little larger, so the text reads over the picture.
func _fit_hud_backing() -> void:
	hud_backing.position = hud.position - Vector2(12, 12)
	hud_backing.size = hud.size + Vector2(24, 24)


func _show_board() -> void:
	var board: BoardModel = session.board()
	if board == null:
		return
	board_view.setup(board)
	_show_background()
	input = BoardInput.new(board.width, board.height, board_view.cell_size)


# ---------------------------------------------------------------- input

func _unhandled_input(event: InputEvent) -> void:
	if _debug_key(event):
		get_viewport().set_input_as_handled()
		return
	if _story != null:
		return   # the story card is on top: the board waits
	if _hero_click(event):
		get_viewport().set_input_as_handled()
		return
	if not _can_play():
		return
	if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var button: InputEventMouseButton = event
		var local: Vector2 = board_view.to_local(button.position)
		if button.pressed:
			input.press(local)
		else:
			_do(input.release(local, session.board()))
	elif event is InputEventMouseMotion and ((event as InputEventMouseMotion).button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
		_do(input.move(board_view.to_local((event as InputEventMouseMotion).position)))


## While a hero booster is armed, the next left click is the cell to hit: a cell uses it, anything else cancels it.
func _hero_click(event: InputEvent) -> bool:
	if session.armed_hero_booster() == "" or not event is InputEventMouseButton:
		return false
	var click: InputEventMouseButton = event
	if click.button_index != MOUSE_BUTTON_LEFT:
		return false
	if click.pressed:
		var board: BoardModel = session.board()
		var cell: Vector2i = BoardInput.NO_CELL
		if board != null:
			cell = BoardInput.pixel_to_cell(board_view.to_local(click.position), board_view.cell_size, board.width, board.height)
		if cell == BoardInput.NO_CELL:
			if session.line_choice_cell() != LevelSession.NO_CELL:
				_note = "Peach Toss cancelled"
			else:
				_note = ""
			session.cancel_hero_booster()
		else:
			_use_hero_booster(cell)
		_refresh()
	return true   # the press and its release are both used up


func _use_hero_booster(cell: Vector2i) -> void:
	var booster: String = session.armed_hero_booster()
	var before: Dictionary = BoardSnapshot.piece_grid(session.board())
	var result: Dictionary = session.use_hero_booster(cell)
	if bool(result.get("ok", false)):
		_play(result.events, before)
	elif String(result.get("reason", "")) == "line_choice":
		_note = "Pick a line for Peach Toss (tap anywhere else to cancel)"
	else:
		_note = _refusal_text(booster, String(result.get("reason", "")))


# ---------------------------------------------------------------- Peach Toss line pop-up (IR-99)
# A small panel of 4 buttons next to the tapped cell. A button calls LevelSession.pick_line; a click anywhere
# else reaches _hero_click, which sends it to the session as a cancel (default (b)). Hovering a button tints
# the cells that line would hit (BoosterService.peach_line_cells, the same list the booster uses).

func _build_line_popup() -> void:
	_line_popup = PanelContainer.new()
	_line_popup.name = "LinePopup"
	_line_popup.visible = false
	var box: VBoxContainer = VBoxContainer.new()
	_line_popup.add_child(box)
	for line in BoosterService.PEACH_LINES:
		var b: Button = Button.new()
		b.text = LINE_TITLES[line]
		b.pressed.connect(_on_pick_line.bind(line))
		b.mouse_entered.connect(_on_line_hover.bind(line))
		b.mouse_exited.connect(_on_line_hover.bind(""))
		box.add_child(b)
	add_child(_line_popup)


## Shows the pop-up next to the session's open cell (right of it, or left near the right edge); hides it otherwise.
func _show_line_popup() -> void:
	var cell: Vector2i = session.line_choice_cell()
	var open: bool = cell != LevelSession.NO_CELL and _story == null and session.board() != null
	if not open:
		if _line_popup.visible:
			board_view.set_highlight([] as Array[Vector2i])
			board_view.set_selected(GreyboxBoardView.NO_CELL)
		_line_popup.visible = false
		return
	var size_px: Vector2 = _line_popup.get_combined_minimum_size()
	var cell_px: float = board_view.cell_size
	var pos: Vector2 = board_view.position + Vector2(cell.x + 1, cell.y) * cell_px
	if pos.x + size_px.x > board_view.position.x + board_view.board_pixel_size().x:
		pos.x = board_view.position.x + cell.x * cell_px - size_px.x
	pos.y = minf(pos.y, board_view.position.y + board_view.board_pixel_size().y - size_px.y)
	_line_popup.position = pos
	_line_popup.size = size_px
	_line_popup.visible = true
	board_view.set_selected(cell)


func _on_line_hover(line: String) -> void:
	var cell: Vector2i = session.line_choice_cell()
	if line == "" or cell == LevelSession.NO_CELL:
		board_view.set_highlight([] as Array[Vector2i])
		return
	board_view.set_highlight(BoosterService.peach_line_cells(session.board(), cell, line))


func _on_pick_line(line: String) -> void:
	var before: Dictionary = BoardSnapshot.piece_grid(session.board())
	var result: Dictionary = session.pick_line(line)
	board_view.set_highlight([] as Array[Vector2i])
	board_view.set_selected(GreyboxBoardView.NO_CELL)
	if bool(result.get("ok", false)):
		_play(result.events, before)
	else:
		_note = _refusal_text("peach_toss", String(result.get("reason", "")))
	_refresh()


## What the player reads when a hero booster is refused (IR-90, IR-97).
func _refusal_text(booster: String, reason: String) -> String:
	var booster_name: String = HERO_NAMES.get(booster, "The booster")
	match reason:
		"not_enough_coins":
			var again: String = "Pick a line" if booster == "peach_toss" else "Tap a cell"
			return "Not enough coins (%s costs %d). %s to try again, or the button to cancel." % [booster_name, LevelSession.hero_price(booster), again]
		"line_choice_cancelled":
			return "%s cancelled" % booster_name
		"non_playable_cell":
			return "That is not a cell: %s cancelled" % booster_name
		"busy":
			return "Wait for the move to finish"
		"not_armed":
			return "Tap the %s button first" % booster_name
	return "%s can't be used now" % booster_name


## Feather Fan: one tap is the use (IR-101); no arming.
func _use_feather_fan() -> void:
	var before: Dictionary = BoardSnapshot.piece_grid(session.board())
	var result: Dictionary = session.use_feather_fan()
	if bool(result.get("ok", false)):
		_play(result.events, before)
	elif String(result.get("reason", "")) == "no_arrangement":
		_note = "No shuffle can give a possible move"
	elif String(result.get("reason", "")) == "not_enough_coins":
		_note = "Not enough coins (Feather Fan costs %d)" % LevelSession.hero_price("feather_fan")
	else:
		_note = "Feather Fan can't be used now"
	_refresh()


## A hero booster button: tap to arm (this disarms the other one), tap again to cancel.
func _on_hero_button(booster: String) -> void:
	_note = ""
	if booster == "feather_fan":
		_use_feather_fan()
		return
	if session.armed_hero_booster() == booster:
		session.cancel_hero_booster()
	elif not session.arm_hero_booster(booster):
		_note = "%s can't be used now" % HERO_NAMES[booster]
	_refresh()


func _show_hero_buttons() -> void:
	for booster in hero_buttons:
		var button: Button = hero_buttons[booster]
		var status: Label = hero_status[booster]
		var st: Dictionary = session.hero_booster_state(booster)
		var armed: bool = bool(st.armed)
		button.text = HERO_TITLES[booster]
		button.disabled = (not bool(st.usable) and not armed) or _story != null
		button.modulate = Color(1.0, 0.9, 0.3) if armed else Color.WHITE
		if not bool(st.unlocked):
			status.text = "Locked until level %d is started" % int(MetaRules.HERO_BOOSTERS[booster].level)
		elif armed and session.line_choice_cell() != LevelSession.NO_CELL:
			status.text = "pick a line"
		elif armed:
			status.text = "tap a cell"
		elif bool(st.free):   # owner decision, 5 Dec 2026: one free use in the booster's own level, never a count
			status.text = "free"
		else:
			status.text = "%d coins" % int(st.price)


func _can_play() -> bool:
	return input != null and session.state == LevelSession.PLAYING and not queue.is_playing() and _story == null


func _do(intent: Dictionary) -> void:
	match String(intent.get("action", "none")):
		"select":
			board_view.set_selected(intent.cell)
		"deselect":
			board_view.set_selected(GreyboxBoardView.NO_CELL)
		"swap":
			board_view.set_selected(GreyboxBoardView.NO_CELL)
			var before: Dictionary = BoardSnapshot.piece_grid(session.board())
			_play(session.swap(intent.from, intent.to), before)
		"tap":
			board_view.set_selected(GreyboxBoardView.NO_CELL)
			var before_tap: Dictionary = BoardSnapshot.piece_grid(session.board())
			_play(session.tap(intent.cell), before_tap)


## What the note label shows after a start or retry that didn't work: the player's message if there is one
## (IR-88: "This level couldn't be loaded"), else the technical reason.
func _session_message() -> String:
	return session.notice if session.notice != "" else session.last_error


## The logic has already resolved the move; now the queue plays it. The HUD updates when it finishes.
func _play(events: Array[BoardEvent], before: Dictionary) -> void:
	if events.is_empty():
		return
	_note = ""
	_done_now.clear()
	_hide_panels()
	session.set_busy(true)   # no button or cell taps until the animation is done
	queue.play(events, before, session.board())
	_refresh()   # coins, goal marks and free uses show at once


# ---------------------------------------------------------------- start-of-level booster choice (IR-95)
# Owner decision, 5 Dec 2026, OQ-133 A (every item is tappable, a refused switch-on shows a message, nothing is
# preselected) and OQ-134 (the booster choice is the one pop-up before Play): a plain panel with three toggles, a total line and a Start button.
# The logic is PreLevelChoice.

## Starts (or retries) the attempt. Levels 1 and 15 first show their story card (IR-87); from level 16 it
## first opens the booster panel and waits for a pick.
func _begin_attempt(is_retry: bool) -> void:
	var beat: int = session.play_story_beat("before_board")
	if beat > 0:
		_show_story(beat, _begin_attempt.bind(is_retry))
		return
	var level: int = _level_number()
	if PreLevelChoice.is_offered(level):
		_choosing = true
		_choosing_retry = is_retry
		pre_message.text = ""
		_pre_selected = PreLevelChoice.preselected(save, level)
		_show_pre_labels(level)
		_show_board()
		_refresh()
		return
	_choosing = false
	_start_with([], is_retry)


## The level number even before the first start (the session only learns it when it starts).
func _level_number() -> int:
	if session.level_id() > 0:
		return session.level_id()
	var data: Variant = LevelLoader.read_level_file(_level_path)
	if data is Dictionary:
		return LevelLoader.as_int((data as Dictionary).get("id"), 0)
	return 0


func _show_pre_labels(level: int) -> void:
	var titles: Dictionary = {"rocket": "Rocket", "crane": "Crane", "firecracker": "Firecracker"}
	var total: int = 0
	for o in PreLevelChoice.options(save, level, _pre_selected):
		var button: Button = pre_buttons[o.name]
		var mark: String = "[x] " if bool(o.selected) else "[ ] "
		button.text = "%s%s (%s)" % [mark, titles[o.name], o.price_label]
		button.set_pressed_no_signal(bool(o.selected))
		total = int(o.total)
	pre_total.text = "Total: %d coins" % total


func _on_pre_toggle(pre_name: String) -> void:
	var result: Dictionary = PreLevelChoice.toggle(save, _level_number(), _pre_selected, pre_name)
	_pre_selected = result.selected
	pre_message.text = String(result.message)   # empty unless a switch-on was refused
	_show_pre_labels(_level_number())


func _on_pre_start() -> void:
	_choosing = false
	_start_with(_pre_selected, _choosing_retry)


func _start_with(pre_boosters: Array, is_retry: bool) -> void:
	var options: Dictionary = {"pre_boosters": pre_boosters}
	var started: bool = session.retry(options) if is_retry else session.start(options)
	_note = "" if started else _session_message()
	_show_board()
	_refresh()
	# Levels 17, 20 (and the later mid-chapter beats): the card plays right after Play, on the board (IR-87).
	var beat: int = session.play_story_beat("after_play")
	if beat > 0:
		_show_story(beat, Callable())


# ---------------------------------------------------------------- story beats (IR-87, IR-98)
# A plain panel with the beat's text. A tap on the panel shows the next panel; Skip closes it at once.
# LevelSession.play_story_beat has already marked the beat seen; StoryPlayer marks it again on close (harmless).

## Shows beat `level`; `then` runs when it closes (an empty Callable = just go back to the board).
func _show_story(level: int, then: Callable) -> void:
	_story = StoryPlayer.new(level, save)
	_after_story = then
	if not _story.is_open():   # no data file: nothing to show, carry on
		_close_story()
		return
	_hide_panels()
	_show_story_panel()
	_refresh()


func _show_story_panel() -> void:
	story_title.text = "Story: level %d (%s)" % [_story.level(), _story.delivered_as()]
	story_text.text = _story.current_text()
	var last: bool = _story.current_index() == _story.panel_count() - 1
	story_hint.text = "%d / %d    Tap the card to %s" % [_story.current_index() + 1, _story.panel_count(), "close" if last else "continue"]
	story_panel.visible = true


func _on_story_input(event: InputEvent) -> void:
	if _story == null or not event is InputEventMouseButton:
		return
	var click: InputEventMouseButton = event
	if click.button_index != MOUSE_BUTTON_LEFT or not click.pressed:
		return
	_story.tap()
	if _story.is_open():
		_show_story_panel()
	else:
		_close_story()


func _on_story_skip() -> void:
	if _story == null:
		return
	_story.skip()
	_close_story()


func _close_story() -> void:
	_story = null
	story_panel.visible = false
	var then: Callable = _after_story
	_after_story = Callable()
	if then.is_valid():
		then.call()
	else:
		_refresh()


## DEBUG BUILDS ONLY: forget which story beats were seen, so they play again.
func _on_forget_story() -> void:
	save.debug_set({"seen_beats": []})
	_note = "Story beats will play again"
	_refresh()


# ---------------------------------------------------------------- buttons

func _on_accept() -> void:
	if session.accept_offer():
		_note = "+5 moves"
	_refresh()


func _on_decline() -> void:
	session.decline_offer()
	_refresh()


func _on_retry() -> void:
	_begin_attempt(true)


func _on_buy_lives() -> void:
	var result: Dictionary = session.buy_lives()
	_note = "Lives refilled" if bool(result.get("ok", false)) else String(result.get("message", ""))
	_refresh()


## DEBUG BUILDS ONLY (the button is hidden otherwise): moves the save back to this level and starts it again.
func _on_play_again() -> void:
	_note = ""
	if not session.debug_play_again():
		_note = _session_message()
	_show_board()
	_refresh()


# ---------------------------------------------------------------- debug moves (debug builds only)

## Keys 1-9 set "moves next attempt"; L puts the cursor in the "Level" box. True if the key was used.
## Does nothing with the debug gate off. While a text box has the cursor, L is ignored (it is typing).
func _debug_key(event: InputEvent) -> bool:
	if not session.debug_enabled or not event is InputEventKey:
		return false
	var key: InputEventKey = event
	if not key.pressed or key.echo:
		return false
	if key.keycode == KEY_L:
		if get_viewport().gui_get_focus_owner() is LineEdit:
			return false
		var box: LineEdit = debug_level_box.get_line_edit()
		box.grab_focus()
		box.select_all()
		return true
	if key.keycode < KEY_1 or key.keycode > KEY_9:
		return false
	debug_moves_box.value = key.keycode - KEY_0   # this also calls _on_debug_moves_changed
	return true


# ---------------------------------------------------------------- debug level switch (debug builds only)

## Enter in the "Level" box. The SpinBox reads the typed text first, then we load.
func _on_debug_level_submitted(_text: String) -> void:
	debug_level_box.apply()
	_on_debug_load()


## Load button: plays res://levels/level_NNN.json. A missing file leaves the current level as it is.
func _on_debug_load() -> void:
	debug_level_box.get_line_edit().release_focus()   # so keys 1-9 and L work again
	if not session.debug_enabled:
		return
	if queue.is_playing():
		_note = "wait for the move to finish, then load"
		_refresh()
		return
	var n: int = int(debug_level_box.value)
	var path: String = LevelLoader.level_path(n)
	if not FileAccess.file_exists(path):
		_note = "levels/level_%03d.json not found" % n
		_refresh()
		return
	# An open attempt is cancelled with no penalty (IR-88's cancel, used here as a debug shortcut only).
	if session.state == LevelSession.PLAYING or session.state == LevelSession.OFFER:
		save.cancel_attempt()
	var next: LevelSession = LevelSession.new(path, save)
	next.set_debug_moves(session.debug_moves)
	session = next
	_level_path = path
	session.debug_jump_to_level(n)
	_hide_panels()
	_note = ""
	_begin_attempt(false)


func _on_debug_moves_changed(value: float) -> void:
	session.set_debug_moves(int(value))
	_show_debug_moves()


func _show_debug_moves() -> void:
	if session.debug_moves > 0:
		debug_status.text = "Debug moves: %d (next attempt)" % session.debug_moves
	else:
		debug_status.text = "Debug moves: off (the level file's moves)"


# ---------------------------------------------------------------- HUD and panels

## A goal reached its count while the cascades are still playing: show it as done at once (IR-56).
func _on_goal_reached(step: Dictionary) -> void:
	_done_now[int(step.goal)] = true
	_show_goals()


func _show_goals() -> void:
	var lines: Array[String] = ["Goals:"]
	var rows: Array[Dictionary] = session.goal_rows()
	for i in range(rows.size()):
		var g: Dictionary = rows[i]
		var goal_name: String = String(g.id) + (" (fragment)" if bool(g.fragment) else "")
		var total: int = int(g.total)
		var in_model: bool = int(g.done) >= total
		var playing: bool = queue.is_playing()
		var was_done: bool = _was_done.has(i)
		var now: bool = _done_now.has(i)
		# The model is already at the end of the move, but DONE may only show when the goal_done step is reached.
		var done: int = GoalHud.shown_progress(int(g.done), total, in_model, playing, was_done, now)
		var is_done: bool = GoalHud.is_done_shown(int(g.done), total, in_model, playing, was_done, now)
		if GoalHud.next_was_done(was_done, in_model, playing):
			_was_done[i] = true
		else:
			_was_done.erase(i)
		lines.append("  %s  %d / %d%s" % [goal_name, done, total, "  DONE" if is_done else ""])
	goals_label.text = "\n".join(lines)


func _on_queue_finished() -> void:
	session.set_busy(false)
	_refresh()
	# Levels 25 and 50: the poster plays after the win finale, before the win result screen (IR-87).
	var beat: int = session.play_story_beat("after_win")
	if beat > 0:
		_show_story(beat, Callable())


func _refresh() -> void:
	_show_hero_buttons()
	_show_line_popup()
	level_label.text = "Level %d   (grey box)" % session.level_id()
	moves_label.text = "Moves left: %d" % session.moves_left()
	_show_goals()
	wallet_label.text = "Coins: %d     Lives: %d" % [session.coins(), session.lives()]
	note_label.text = _note
	if queue.is_playing() or _story != null:
		_hide_panels()
		return
	win_panel.visible = session.state == LevelSession.WON
	offer_panel.visible = session.state == LevelSession.OFFER
	retry_panel.visible = session.state == LevelSession.RETRY and not _choosing
	pre_panel.visible = _choosing
	if win_panel.visible:
		win_text.text = "Level won!\n+%d coins (%d finale Rockets)" % [session.win_coins, session.finale_rockets]
	if offer_panel.visible:
		offer_text.text = "Out of moves.\nContinue: +5 moves for %d coins" % session.offer_price()
		offer_warning.text = session.offer_message()
		accept_button.disabled = not session.can_accept_offer()
	if retry_panel.visible:
		_refresh_retry_panel()
	if input != null and session.state != LevelSession.PLAYING:
		input.cancel()
		board_view.set_selected(GreyboxBoardView.NO_CELL)


func _refresh_retry_panel() -> void:
	var choices: Array = session.retry_choices()
	retry_button.visible = choices.has("retry")
	buy_lives_button.visible = choices.has("buy_lives")
	check_again_button.visible = choices.has("wait")
	if choices.has("retry"):
		retry_text.text = "Level failed.\nLives: %d" % session.lives()
	else:
		retry_text.text = "No lives left.\nWait for a life to come back, or buy all 5."


func _hide_panels() -> void:
	pre_panel.visible = false
	win_panel.visible = false
	offer_panel.visible = false
	retry_panel.visible = false
