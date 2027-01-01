# Grey-box playable level: loads LEVEL_PATH with the real LevelLoader, lets you click/drag to swap or click a
# special to tap, plays the events with AnimationQueue, and shows the UI kit HUD (GreyboxHud) and pop-ups
# (GreyboxPopups), and the combo word over the board (ComboCallout). All rules come from LevelSession -> the
# real modules. The layout follows UiLayout: portrait 1080 x 1920 design, the board centred between the goal row and the boosters, the HUD at the top and bottom edges.
# Hero boosters: tap one, then tap a cell (Peach Toss opens a pop-up of 4 lines). Pause: Resume, Quit (IR-38),
# sound and music. From level 16 the booster choice is the one pop-up before Play (IR-95). Story beats (IR-87)
# show in GreyboxStoryView. Debug builds only (DebugGate): F2 shows the debug panel; keys 1-9 set the moves of
# the next attempt; L picks a level (type 1-50, Enter); "Play again" on the win screen.
# The scene opens on the home screen (GreyboxHomeView, IR-107): Play starts the next level, and a win, quit or
# failed attempt returns to it. No attempt is open on the home screen.
# Check: press F5 (this is the main scene): the home screen shows; press Play and make a match; press L, type 2,
# Enter: the tutorial hand shows; tap pause, then Quit: you land on the home screen with one life fewer.
extends Control

## The level this scene starts with. The debug "Level" box (key L) switches to res://levels/level_NNN.json.
const LEVEL_PATH: String = "res://tests/level_loader/fixtures/level_fixture_012.json"
## A separate save file, so the grey box never touches the real player save.
const SAVE_PATH: String = "user://greybox_save.json"
## Upgrade milestones (owner decision, 26 Nov 2026): the win screen adds one line.
const MILESTONE_LEVELS: Array[int] = [20, 50]
## View pixels between the board's frame and the tutorial banner under it.
const BANNER_PAD: float = 8.0

@onready var board_view: Control = $BoardHost            # holds the board grid; shown and hidden as one (home screen vs level)
@onready var board_grid: GreyboxBoardView = $BoardHost/BoardView
@onready var background_art: TextureRect = $BackgroundArt
@onready var board_frame: NinePatchRect = $BoardFrame
@onready var queue: AnimationQueue = $AnimationQueue
@onready var hud: GreyboxHud = $Hud
@onready var popups: GreyboxPopups = $Popups
@onready var debug_panel: PanelContainer = $DebugPanel
@onready var debug_moves_box: SpinBox = $DebugPanel/Box/Row/MovesBox
@onready var debug_status: Label = $DebugPanel/Box/Status
@onready var debug_level_box: SpinBox = $DebugPanel/Box/LevelRow/LevelBox
@onready var debug_load_button: Button = $DebugPanel/Box/LevelRow/LoadButton
@onready var forget_story_button: Button = $DebugPanel/Box/ForgetStoryButton
@onready var reset_progress_button: Button = $DebugPanel/Box/ResetProgressButton


var save_path: String = SAVE_PATH     # a screenshot or test script may point this at a throwaway file before the scene starts
var save: SaveService
var session: LevelSession
var input: BoardInput = null
var hand: TutorialHand = null
var _note: String = ""
var _choosing: bool = false            # the start-of-level booster pop-up is open (IR-95)
var _choosing_retry: bool = false      # ... and the attempt it starts is a retry
var _pre_selected: Array = []          # the items switched on in the pop-up (the view keeps it; PreLevelChoice does not)
var _restart_choice: bool = false        # the booster pop-up was opened by Restart, so it has a Back button (IR-313)
var _level_path: String = LEVEL_PATH   # the level file being played now
var _was_done: Dictionary = {}         # goal index -> true, goals that showed DONE before this move started
var _done_now: Dictionary = {}         # goal index -> true, for goals announced by goal_done during this move's animation
var story_view: GreyboxStoryView = null   # the dialogue box and comic picture of a story beat (built in _ready)
var _story: StoryPlayer = null         # the story beat on screen (null = none)
var _after_story: Callable = Callable()   # what to do when the story closes (e.g. build the board for level 1 / 15)
var _paused: bool = false              # the pause pop-up is open
const FINAL_LEVEL: int = 50
const SEE_THE_ENDING: String = "Thank you, come back soon!"   # PROVISIONAL label (OQ-381 a)
var _celebrating: bool = false         # the level 50 celebration is playing (the result screen waits)
var _tally_t: float = -1.0              # IR-134: seconds the win screen coin count has run (-1 = not counting)
var skip_button: Button = null         # the win finale's Skip button (IR-109), built in _ready
var refill_lives_button: Button = null # debug panel: Refill lives (IR-113)
var crane_trace_label: Label = null    # debug panel: how the last carrying Crane picked its landing cell (IR-115)
var _trace_seen: int = 0               # how many Crane trace records were already shown
var idle: IdleHint = IdleHint.new()      # the 5 s idle clock for the hint hand (IR-110)
var _hint_cells: Array[Vector2i] = []  # the swap the hand points at (HintFinder, IR-111)
var _hint_dirty: bool = true           # the board changed: work the hint out again
const HINT_AFTER: float = 2.0   # the hint is worked out after this many calm seconds (the hand shows at 5)
var combo_callout: ComboCallout = null   # the "Great!" / "Amazing!" / "Legendary!" word over the board (built in _ready)
var home_view: GreyboxHomeView = null   # the home screen (built in _ready); shown at launch and after a win, quit or fail
var _refill_open: bool = false         # the life refill offer is open (Play or Next at 0 lives)
var _combo_key: String = ""            # the word the playing move earned ("" = none), shown when it finishes
var prompt_bubble: PromptBubble = null   # the hero's speech bubble: a tutorial prompt (IR-124) or the idle hint line (IR-126)
var prompt_hand: TutorialHand = null    # the hand a tutorial prompt points with (swap, tap or button)
var _demo_owner: TutorialHand = null   # IR-167: the hand whose swap loop the board view's demo goes with
var skip_link: Button = null            # IR-119: "Skip" while the booster tutorial step cannot be done
var _bubble_key: String = ""            # what the bubble shows now: a prompt id, "idle:N" or ""
var _band_state: bool = false   # booster_needed() as the last banner placement saw it; a change places the banner again
var prompt_arrow: Sprite2D = null        # IR-253: the kit's arrow picture of the tutorial pointer (the hand is prompt_hand)
var _ptr: Dictionary = {}                # what the tutorial pointer shows now: {"key", "kind", "cells", "button", "stage"}; {} = nothing
var _ptr_key: String = ""                # the key of the pointer that was applied, so the same pointer is not restarted
var _step_ptr: Dictionary = {}           # what the last pointing prompt points at; kept after its banner is dismissed (stage 2) until the player acts
var _acting: bool = false                # IR-250 stage 3: the player acted and the move is still playing
var _manual_banner: bool = false         # IR-263: a banner shown by show_tutorial_banner (narration), not by a due prompt
var _last_target: Dictionary = {}       # what the showing prompt points at, so a resize can place the bubble and hand again
var _allies_played: int = 0             # pangolins whose bubble and roll were already played this attempt (IR-122)
## PROVISIONAL (AI, 19 Dec): sound and music switches. There are no sounds yet: they only mute the "SFX" and
## "Music" audio buses if those exist, and are not saved. Wire them to the save when the sound library lands.
var _layout_queued: bool = false       # a _layout call is waiting for the end of the frame (_queue_layout)
var watchdog: MoveWatchdog = null     # IR-176: the outer safety net for the board (deadline, stall, off-cell audit)
var booster_nudge: Label = null           # IR-178: "Tap the Tail Slam first!" - ONE node, reused (built in _ready)
var _nudge_left: float = 0.0            # seconds the nudge still shows
var _nudge_booster: String = ""         # the booster the nudge hand points at ("" = no hand)
var screens: GreyboxScreens = null      # the Journal, Guardians, How to play, Settings, Credits and AI use pages (IR-306, built in _ready)


func _ready() -> void:
	theme = UiKit.theme()
	_style_debug_panel()
	DebugSwitches.apply_to(get_viewport())   # IR-360: the switches that live on the window (pixel snapping, fps cap) apply from the start
	save = SaveService.new(save_path, Callable(self, "_now"))
	AudioSwitches.apply(save)   # IR-308: the saved music and sound switches take effect before anything can play
	session = LevelSession.new(LEVEL_PATH, save)
	queue.stage = board_grid
	queue.finished.connect(_on_queue_finished)
	queue.goal_reached.connect(_on_goal_reached)
	queue.plan_ready.connect(_update_skip_button)
	_build_booster_nudge()
	board_grid.moves_shown.connect(func(moves: int) -> void: hud.set_moves(moves))   # IR-183
	watchdog = MoveWatchdog.new()
	watchdog.name = "MoveWatchdog"
	watchdog.view = board_grid
	watchdog.is_locked = Callable(self, "_input_locked")
	watchdog.note = func() -> String:
		var kinds: Array[String] = []
		for s in queue.current_plan:
			kinds.append(String(s.type) + (":" + String(s.name) if s.has("name") else ""))
		return " ".join(kinds)
	watchdog.repaired.connect(_on_view_repaired)
	add_child(watchdog)
	queue.plan_ready.connect(_arm_plan_deadline)
	$Background.color = ObstacleTheme.LEVEL_BACKGROUND   # owner decision, 20 Dec 2026: beige; the faint picture goes over it
	board_frame.texture = UiKit.scaled("UI_FRAME", UiKit.scale_of("UI_FRAME"))
	var m: Array = UiArt.NINE_SLICE["UI_FRAME"]
	var k: float = UiKit.scale_of("UI_FRAME")
	board_frame.patch_margin_left = roundi(float(m[0]) * k)
	board_frame.patch_margin_top = roundi(float(m[1]) * k)
	board_frame.patch_margin_right = roundi(float(m[2]) * k)
	board_frame.patch_margin_bottom = roundi(float(m[3]) * k)
	hand = TutorialHand.new()
	hand.name = "TutorialHand"
	board_grid.add_child(hand)
	hand.swap_stopped.connect(func() -> void: _end_demo_of(hand))
	hud.pause_pressed.connect(_on_pause)
	hud.booster_pressed.connect(_on_hero_button)
	_build_skip_button()
	_build_prompt_views()
	_build_debug_extras()
	_build_home_view()
	_build_story_view()
	_build_combo_callout()
	_connect_popups()
	debug_panel.visible = false   # F2 shows it (debug builds only)
	debug_moves_box.value_changed.connect(_on_debug_moves_changed)
	debug_load_button.pressed.connect(_on_debug_load)
	debug_level_box.get_line_edit().text_submitted.connect(_on_debug_level_submitted)
	forget_story_button.pressed.connect(_on_forget_story)
	reset_progress_button.pressed.connect(_on_reset_progress)
	resized.connect(_layout)
	hud.strips_moved.connect(_queue_layout)   # the HUD's containers settle a frame later; the board follows them
	_show_debug_moves()
	show_home()   # IR-107: the game opens on the home screen; no attempt starts until Play
	var plan: Dictionary = HomeScreen.launch_plan(save)   # IR-127: the level 1 comic plays at launch, before the home page
	if plan.comic:
		_show_story(int(plan.beat), Callable())
	_layout()


func _connect_popups() -> void:
	popups.next_button.pressed.connect(_on_next_level)
	popups.win_home_button.pressed.connect(show_home)
	popups.retry_home_button.pressed.connect(show_home)
	popups.refill_buy_button.pressed.connect(_on_refill_buy)
	popups.refill_wait_button.pressed.connect(show_home)
	popups.play_again_button.pressed.connect(_on_play_again)
	popups.accept_button.pressed.connect(_on_accept)
	popups.decline_button.pressed.connect(_on_decline)
	popups.retry_button.pressed.connect(_on_retry)
	popups.buy_lives_button.pressed.connect(_on_buy_lives)
	popups.check_again_button.pressed.connect(_refresh)
	for pre_name in popups.pre_tiles:
		((popups.pre_tiles[pre_name] as Dictionary).button as Button).pressed.connect(_on_pre_toggle.bind(pre_name))
	popups.pre_start_button.pressed.connect(_on_pre_start)
	popups.pre_back_button.pressed.connect(_on_pre_back)
	story_view.tapped.connect(_on_story_tap)
	story_view.skip_pressed.connect(_on_story_skip)
	popups.resume_button.pressed.connect(_on_resume)
	popups.quit_button.pressed.connect(_on_quit)
	popups.restart_button.pressed.connect(_on_restart)
	for line in popups.line_buttons:
		var b: Button = popups.line_buttons[line]
		b.pressed.connect(_on_pick_line.bind(line))
		b.mouse_entered.connect(_on_line_hover.bind(line))
		b.mouse_exited.connect(_on_line_hover.bind(""))


## The save's clock: unix seconds (SaveService never reads the system clock itself).
func _now() -> int:
	return int(Time.get_unix_time_from_system())


# ---------------------------------------------------------------- layout (UiLayout)

## Places the background, board and frame for the current view size, and keeps the HUD clear of a notch.
## Runs at start, on every resize and whenever a new board is shown.
func _layout() -> void:
	GreyboxPopups.layout_owner = self   # IR-194 (8): the pop-up rect reads this screen's layout
	if board_grid == null:
		return
	var view: Vector2 = size
	if view.x <= 0.0 or view.y <= 0.0:
		return
	var tex: Texture2D = background_art.texture
	if tex != null:
		var cover: Rect2 = UiLayout.cover_rect(tex.get_size(), view)
		background_art.position = cover.position
		background_art.size = cover.size
	var board: BoardModel = session.board() if session != null else null
	var w: int = board.width if board != null else UiLayout.BOARD_CELLS
	var h: int = board.height if board != null else UiLayout.BOARD_CELLS
	# owner decision 20 Dec 2026 (second round): the board is centred up-down between the goal row and the boosters
	var rect: Rect2 = UiLayout.board_rect_between(view, hud.goal_row_bottom(), hud.booster_bar_top(), w, h)
	board_grid.position = rect.position
	board_grid.set_cell_size(rect.size.x / float(w))
	var frame: Rect2 = rect.grow(UiLayout.FRAME_THICKNESS)
	board_frame.position = frame.position
	board_frame.size = frame.size
	board_frame.visible = board != null and (home_view == null or not _landing_up()) and BoardFrame.is_full(BoardFrame.rows_of(board))   # IR-184: a shaped board draws its own outline
	_place_skip_button(frame)
	if board != null and (input == null or not is_equal_approx(input.cell_size, board_grid.cell_size)):
		input = BoardInput.new(board.width, board.height, board_grid.cell_size)   # touches map to the new cells
		input.pull_mode = true   # IR-155: a drag is decided when the finger lifts
	var safe: Vector2 = _safe_margins()
	hud.set_safe_margins(safe.x, safe.y)
	if story_view != null:
		story_view.set_safe_top(safe.x)
	if home_view != null:
		home_view.set_safe_margins(safe.x, safe.y)
	_show_line_popup()
	_ptr_key = ""   # the cells moved or resized: the pointer is put on them again
	if prompt_bubble != null and prompt_bubble.visible:
		_place_prompt_bubble(_last_target)   # the banner and hero follow; the board itself never moves for them (IR-256)


## IR-161: sizes the scene to `vp`, runs the layout and re-places a showing prompt (a test's way to resize the window).
func set_view_size(vp: Vector2) -> void:
	set_anchors_preset(Control.PRESET_TOP_LEFT, true)   # fixed anchors, so setting the size does not print a warning
	size = vp
	if popups != null:
		popups.set_view_size(vp)   # IR-346: the pop-up hero follows the one hero scale
	if screens != null:
		screens.keep_progress()   # IR-342: a rotation closes the Start over box as "Keep my progress"
	_layout()


## IR-161: the board's cell size as a share of the normal one (1.0 = full size; smaller on a narrow or short screen).
func board_scale() -> float:
	return board_grid.cell_size / UiLayout.CELL_SIZE


## IR-161 (relaxed 22 Dec 2026): must a booster be tapped right now? Then the booster row stays clear of the banner.
## True while: the IR-119 forced booster step is pending (levels 11, 23, 29, 36), the showing prompt points at a booster
## button, a hero booster is armed, or the Peach Toss line pop-up is open. Otherwise the banner may cover the row.
func booster_needed() -> bool:
	if session == null or session.board() == null or (home_view != null and _landing_up()):
		return false
	if session.booster_tutorial_pending() != "" or session.armed_hero_booster() != "":
		return true
	if session.line_choice_cell() != LevelSession.NO_CELL:
		return true
	var target: Variant = session.tutorial_prompt_showing().get("target", {})
	return target is Dictionary and String((target as Dictionary).get("kind", "")) == "button"


## IR-300 (29 Dec 2026): a touch on a booster button hides the banner and presses the button. A touch on banner pixels over no cell does nothing (the banner
## takes no touch; only its own Skip button does). No move is spent by the touch.
func tap_view_point(p: Vector2) -> void:
	for booster in GreyboxHud.BOOSTERS:
		var r: Rect2 = hud.booster_rect(booster)
		if r.size.x > 0.0 and r.has_point(p):
			_hide_prompt_now()
			_on_hero_button(booster)
			return


## IR-300 (OQ-380 e): true for a touch that lands on the banner over no board cell. Cells under the banner get the touch as usual; the Skip button takes its own.
func _touch_on_dead_banner(event: InputEvent) -> bool:
	if prompt_bubble == null or not prompt_bubble.visible:
		return false
	var p: Vector2 = Vector2(-1.0, -1.0)
	if event is InputEventMouseButton:
		p = (event as InputEventMouseButton).position
	elif event is InputEventScreenTouch:
		p = (event as InputEventScreenTouch).position
	elif event is InputEventMouseMotion and ((event as InputEventMouseMotion).button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
		p = (event as InputEventMouseMotion).position
	else:
		return false
	var banner: Rect2 = prompt_bubble.box_rect().merge(prompt_bubble.ribbon_rect())
	return banner.has_point(p) and not _board_rect().has_point(p)


## IR-300: the Skip button of the banner that shows now (the IR-119 Skip link on a forced booster step), or null when the banner has none.
func banner_skip_button() -> Button:
	if prompt_bubble != null and prompt_bubble.visible and skip_link != null and skip_link.visible:
		return skip_link
	return null


## Dismisses the showing prompt and hides the banner at once (not a frame later); the pointer stays until the player acts.
func _hide_prompt_now() -> void:
	session.dismiss_tutorial_prompt()
	prompt_bubble.hide_line()
	_manual_banner = false   # the pointer stays: the hero leaves, the pointer goes on (IR-250 stage 2)
	_bubble_key = ""
	_last_target = {}



## Runs _layout once at the end of this frame, however many times it is asked (the HUD strips can move
## several times while their containers sort themselves).
func _queue_layout() -> void:
	if _layout_queued:
		return
	_layout_queued = true
	(func() -> void:
		_layout_queued = false
		_layout()).call_deferred()


## Top and bottom safe-area margins (notch, gesture bar) in view pixels. Phones only: on a desktop the "safe
## area" is the work area (it leaves out the taskbar), which has nothing to do with the game window.
func _safe_margins() -> Vector2:
	if not OS.has_feature("mobile"):
		return Vector2.ZERO
	var safe: Rect2i = DisplayServer.get_display_safe_area()
	var screen: Vector2i = DisplayServer.screen_get_size()
	if safe.size.y <= 0 or screen.y <= 0:
		return Vector2.ZERO
	var k: float = size.y / float(screen.y)
	return Vector2(maxf(safe.position.y, 0.0) * k, maxf(screen.y - safe.end.y, 0.0) * k)


# ---------------------------------------------------------------- starting a level

## The home screen (IR-107): shows the save's coins, lives, progress and areas, and hides the board, HUD,
## pop-ups and story. It opens no attempt and writes nothing to the save. Also the way back after a win, a
## quit or a failed attempt, and what "Wait" and "Home" do.
func show_home(mark_welcome: bool = true) -> void:
	if skip_button != null:
		skip_button.visible = false   # IR-280
	_story = null
	_after_story = Callable()
	story_view.hide_story()
	_paused = false
	_choosing = false
	_refill_open = false
	_note = ""
	hand.stop()
	idle.touch()
	_combo_key = ""
	_clear_prompt_views()
	hand.stop()
	combo_callout.clear()
	board_view.visible = false
	board_frame.visible = false
	hud.visible = false
	background_art.visible = false
	popups.show_page("")
	if screens != null:
		screens.close_all()   # a page (Settings, Journal...) never stays up behind the landing page
	home_view.show_home(save, mark_welcome)
	_layout()


## What Play (and the win screen's Next) does: the next level through the usual path (the level 1 / 15 scene,
## the booster choice from level 16, or the board), the refill offer at 0 lives, nothing once level 50 is won.
## `path` "" = the next level's file; a path = that file is used for the level (tests, tools).
func play_next(path: String = "") -> void:
	var target: Dictionary = HomeScreen.play_target(save)
	if not bool(target.allowed):
		if String(target.reason) == "no_lives":
			_show_refill()
		return
	# IR-238, OQ-367 (c): an unseen scene of an earlier win plays first, from page 1, before anything else
	var missed: int = StoryFlow.catch_up_beat(save, int(target.level))
	if missed > 0 and StoryPlayer.new(missed, save).is_loaded():
		_show_story(missed, play_next.bind(path))
		return
	if path == "":
		path = LevelLoader.level_path(int(target.level))
	_open_level(path, false)


## Level screens on, home screen off (the board shows once a board is built).
func _enter_level() -> void:
	home_view.visible = false
	home_view.stop_welcome_hand()
	board_view.visible = true
	hud.visible = true
	background_art.visible = true


# ---------------------------------------------------------------- life refill offer (IR-81, IR-107)

func _show_refill() -> void:
	_refill_open = true
	popups.refill_message.text = ""
	popups.refill_lives.text = "%d / %d" % [save.lives(), MetaRules.MAX_LIVES]
	GreyboxPopups.set_row_value(popups.refill_held, str(save.coins()))
	_refresh()


func _on_refill_buy() -> void:
	var result: Dictionary = HomeScreen.buy_refill(save)
	if bool(result.get("ok", false)):
		show_home()   # five lives again: the player presses Play
	else:
		popups.refill_message.text = String(result.get("message", "Not enough coins"))


## IR-114: the beige Background colour (ObstacleTheme.LEVEL_BACKGROUND) with the world's picture over it, covering the
## view, at BackgroundChoice.STRENGTH (30%). The picture is the DECAYED one until the world is restored (all its
## levels won), so a level being played shows the decayed picture; a replay of a restored world shows the restored one.
## Holes in the board shape show this background too (the board view draws no floor there).
func _show_background() -> void:
	var choice: Dictionary = BackgroundChoice.for_level(_level_number(), save.next_level())
	background_art.texture = CharacterArt.texture(String(choice.key))
	background_art.modulate = Color(1, 1, 1, float(choice.strength))


func _show_board() -> void:
	var board: BoardModel = session.board()
	if board == null:
		return
	FxCatalog.preload_for_level(_level_number())   # IR-197: this level's effect pictures are loaded before the first tap
	FxPool.prepare()   # IR-165: every effect and effect picture is made before the first move, so nothing loads while a move plays
	board_grid.setup(board)
	board_grid.warm_draw.call_deferred()   # first-use hitches are paid here, not in the first move
	ObstacleTheme.cart_bars_texture.call_deferred()   # the cart's bars picture is built pixel by pixel on first use (about 195,000 pixels in GDScript): paid at level start, once per run, not when the first cart opens (unmeasured)
	board.debug_trace = session.debug_enabled   # IR-115: debug builds record how a Crane picks its landing cell
	_trace_seen = board.crane_trace.size()
	_show_background()
	input = null   # _layout makes a new one for this board's size
	_layout()


## Starts (or retries) the attempt. Levels 1 and 15 first show their story card (IR-87); from level 16 it
## first opens the booster pop-up and waits for a pick.
func _begin_attempt(is_retry: bool) -> void:
	_enter_level()
	_show_background()   # the picture shows even before the board exists (story card, booster choice)
	_layout()
	var level: int = _level_number()
	if PreLevelChoice.is_offered(level):
		_choosing = true
		_choosing_retry = is_retry
		_restart_choice = false
		popups.pre_message.text = ""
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


func _start_with(pre_boosters: Array, is_retry: bool) -> void:
	var options: Dictionary = {"pre_boosters": pre_boosters}
	var started: bool = session.retry(options) if is_retry else session.start(options)
	if not started and session.notice != "":
		# IR-88 / IR-107: the board could not be built: back to the home screen with the player's message
		show_home()
		home_view.set_message(session.notice)
		return
	_note = "" if started else _session_message()
	_allies_played = 0
	_clear_prompt_views()
	_was_done.clear()
	_done_now.clear()
	_hint_dirty = true
	_show_board()
	_refresh()


## Opens another level file as a new LevelSession. `debug_jump` moves the save to it first (debug only);
## without it this is a normal start (e.g. "Next level" after a win, when the save already points there).
func _open_level(path: String, debug_jump: bool) -> void:
	var next: LevelSession = LevelSession.new(path, save)
	next.set_debug_moves(session.debug_moves)
	session = next
	combo_callout.clear()   # no word left over from the last level
	_level_path = path
	if debug_jump:
		var data: Variant = LevelLoader.read_level_file(path)
		if data is Dictionary:
			session.debug_jump_to_level(LevelLoader.as_int((data as Dictionary).get("id"), 0))
	_note = ""
	_paused = false
	_hint_dirty = true
	_was_done.clear()
	board_grid.clear()   # the old level's board goes away at once
	input = null
	_begin_attempt(false)


# ---------------------------------------------------------------- input

func _unhandled_input(event: InputEvent) -> void:
	if _touch_on_dead_banner(event):
		get_viewport().set_input_as_handled()   # IR-300: banner pixels over no cell take no touch; the banner stays
		return
	if (event is InputEventMouseButton and (event as InputEventMouseButton).pressed) or event is InputEventScreenTouch \
			or (event is InputEventMouseMotion and ((event as InputEventMouseMotion).button_mask & MOUSE_BUTTON_MASK_LEFT) != 0):
		idle.touch()   # IR-110: any touch hides the hand and starts the 5 s again
		board_grid.stop_wiggle()   # IR-257: every tile is back in place in this frame
		_manual_banner = false
		session.dismiss_tutorial_prompt()   # IR-124: any touch dismisses a tutorial prompt (the touch still plays as usual)
	if _debug_key(event):
		get_viewport().set_input_as_handled()
		return
	if _story != null or _paused:
		return   # a pop-up is on top: the board waits
	if _hero_click(event):
		get_viewport().set_input_as_handled()
		return
	if not _can_play():
		_log_refused_tap(event)
		return
	if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var button: InputEventMouseButton = event
		var local: Vector2 = board_grid.to_local(button.position)
		if button.pressed:
			input.press(local)
		else:
			var intent: Dictionary = input.release(local, session.board())
			board_grid.pull_end(String(intent.get("action", "none")) != "swap")   # a swap plays on from the stretched piece; else it snaps back (0.2 s)
			if String(intent.get("action", "none")) == "deselect":   # IR-214: a click on a cart cell (it holds no piece) only wobbles its tied pieces
				board_grid.cart_tap(BoardInput.pixel_to_cell(local, board_grid.cell_size, session.board().width, session.board().height))
			_do(intent)
	elif event is InputEventMouseMotion and ((event as InputEventMouseMotion).button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
		_do(input.move(board_grid.to_local((event as InputEventMouseMotion).position)))
		if input.is_pulling():
			board_grid.pull_update(input.press_cell(), input.pull_delta())   # IR-156: the rubber-band look


## IR-389: a left click on the board while a move is still playing is logged to user://refused_taps.txt. It changes nothing.
func _log_refused_tap(event: InputEvent) -> void:
	var button: InputEventMouseButton = event as InputEventMouseButton
	if button == null or not button.pressed or button.button_index != MOUSE_BUTTON_LEFT:
		return
	if _landing_up() or session.state != LevelSession.PLAYING or not queue.is_playing():
		return
	var board: BoardModel = session.board()
	var local: Vector2 = board_grid.to_local(button.position)
	var cell: Vector2i = BoardInput.pixel_to_cell(local, board_grid.cell_size, board.width, board.height)
	if cell == BoardInput.NO_CELL:
		return
	var reason: String = "closed"
	for n in get_tree().get_nodes_in_group("piece_pictures"):   # a piece of that cell still tweening its position: the moving-tile guard (OQ-410)
		var node: Node2D = n as Node2D
		if node != null and board_grid.is_ancestor_of(node) and node.is_visible_in_tree() and MotionRegistry.active_count(node, &"position") > 0 \
				and BoardInput.pixel_to_cell(node.position, board_grid.cell_size, board.width, board.height) == cell:
			reason = "moving_tile"
			break
	var elapsed: float = float(Time.get_ticks_msec() - int(queue.get("_started_ms"))) / 1000.0
	RefusedTaps.log_tap(float(Time.get_ticks_msec()) / 1000.0, session.level_id(), session.moves_made(), cell, RefusedTaps.holding_step(queue.current_plan, elapsed), reason)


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
			cell = BoardInput.pixel_to_cell(board_grid.to_local(click.position), board_grid.cell_size, board.width, board.height)
		if cell == BoardInput.NO_CELL:
			if _stage4_pending():   # IR-254: a touch away from the target does nothing; Cancel is the button
				return true
			if session.line_choice_cell() != LevelSession.NO_CELL:
				_note = "%s cancelled" % UiKit.booster_label("peach_toss")
			else:
				_note = ""
			session.cancel_hero_booster()
		elif _stage4_pending() and (session.line_choice_cell() != LevelSession.NO_CELL or cell != session.tutorial_target_cell()):
			return true   # IR-254: only the pointed cell is accepted while the tutorial's second action waits
		else:
			_use_hero_booster(cell)
		_refresh()
	return true   # the press and its release are both used up


## IR-254: the booster of the tutorial step is armed and its second action (the cell, then for Peach Toss the line) is still to do.
func _stage4_pending() -> bool:
	var pending: String = session.booster_tutorial_pending()
	return pending != "" and session.armed_hero_booster() == pending and session.tutorial_target_cell() != LevelSession.NO_CELL


func _use_hero_booster(cell: Vector2i) -> void:
	var booster: String = session.armed_hero_booster()
	var before: Dictionary = BoardSnapshot.piece_grid(session.board())
	var result: Dictionary = session.use_hero_booster(cell)
	if bool(result.get("ok", false)):
		_clear_booster_nudge()
		_play(result.events, before, false)   # hero booster: no combo word
	elif String(result.get("reason", "")) == "line_choice":
		_note = "Pick a line for %s (tap anywhere else to cancel)" % UiKit.booster_label("peach_toss")
	else:
		_note = _refusal_text(booster, String(result.get("reason", "")))


func _can_play() -> bool:
	return not _landing_up() and input != null and session.state == LevelSession.PLAYING and not queue.is_playing() and _story == null and not _paused


func _do(intent: Dictionary) -> void:
	if session.booster_tutorial_pending() != "":
		# IR-119: only the booster button works until the tutorial use is taken. IR-178: a refused swap or tap says so.
		match String(intent.get("action", "none")):
			"swap":
				session.swap(intent.from, intent.to)
			"tap":
				session.tap(intent.cell)
		var refusal: Dictionary = session.last_refusal()
		if not refusal.is_empty():
			_show_booster_nudge(String(refusal.booster))
		return
	match String(intent.get("action", "none")):
		"select":
			board_grid.set_selected(intent.cell)
		"deselect":
			board_grid.set_selected(GreyboxBoardView.NO_CELL)
		"swap":
			board_grid.set_selected(GreyboxBoardView.NO_CELL)
			var before: Dictionary = BoardSnapshot.piece_grid(session.board())
			_play(session.swap(intent.from, intent.to, bool(intent.get("bump", false))), before)
		"tap":
			board_grid.set_selected(GreyboxBoardView.NO_CELL)
			var before_tap: Dictionary = BoardSnapshot.piece_grid(session.board())
			_play(session.tap(intent.cell), before_tap)


## What the toast shows after a start or retry that didn't work: the player's message if there is one
## (IR-88: "This level couldn't be loaded"), else the technical reason.
func _session_message() -> String:
	return session.notice if session.notice != "" else session.last_error


## The logic has already resolved the move; now the queue plays it. The HUD updates when it finishes.
## `combo_word`: false for hero boosters, whose events never show a combo word.
func _play(events: Array[BoardEvent], before: Dictionary, combo_word: bool = true) -> void:
	if events.is_empty():
		return
	# Only the highest word of the move, shown once its cascades have played (see _on_queue_finished).
	_combo_key = ComboCallout.word_key(ComboCallout.cascade_count(events)) if combo_word else ""
	_note = ""
	_done_now.clear()
	board_grid.stop_wiggle()   # before the queue moves any picture
	_acting = not _ptr.is_empty() or not _step_ptr.is_empty()   # IR-250 stage 3
	_step_ptr = {}
	idle.move_made()   # the hand goes away after a move and comes back after 5 s idle again
	_hint_dirty = true
	session.set_busy(true)   # no button or cell taps until the animation is done
	watchdog.move_no += 1
	watchdog.level_id = _level_number()
	board_grid.level_id = watchdog.level_id
	watchdog.begin_lock(6.0)   # IR-176: the plan is not known yet; the longest plan is 6 s (re-armed with the real plan in _arm_plan_deadline)

	queue.play(events, before, session.board(), _allies_played, bool(save.setting("pangolin_bubble")))
	_allies_played = session.allies_freed
	_update_skip_button()
	_show_crane_trace()
	_refresh()   # coins, goal marks and free uses show at once


# ---------------------------------------------------------------- Peach Toss line pop-up (IR-99)
# Four arrow buttons next to the tapped cell. A button calls LevelSession.pick_line; a click anywhere else reaches
# _hero_click, which sends it to the session as a cancel (default (b)). Hovering a button tints the cells that
# line would hit (BoosterService.peach_line_cells, the same list the booster uses).

## Shows the pop-up next to the session's open cell (right of it, or left near the right edge); hides it otherwise.
func _show_line_popup() -> void:
	if session == null or popups == null:
		return
	var line_popup: PanelContainer = popups.line_popup
	var cell: Vector2i = session.line_choice_cell()
	var open: bool = cell != LevelSession.NO_CELL and _story == null and session.board() != null and not _paused
	if not open:
		if line_popup.visible:
			board_grid.set_highlight([] as Array[Vector2i])
			board_grid.set_selected(GreyboxBoardView.NO_CELL)
		line_popup.visible = false
		board_grid.hide_line_preview()   # IR-194: the preview goes in the frame the pop-up closes
		return
	if board_grid.line_preview().get("tapped", GreyboxBoardView.NO_CELL) != cell:
		board_grid.show_line_preview(cell)   # IR-194: the 4 lines appear in the frame the pop-up opens
	var rect: Rect2 = GreyboxPopups.peach_toss_popup_rect(cell, size)   # IR-194 (8): never covers an arrow
	line_popup.size = rect.size
	line_popup.global_position = rect.position
	line_popup.visible = true
	board_grid.set_selected(cell)


func _on_line_hover(line: String) -> void:
	var cell: Vector2i = session.line_choice_cell()
	board_grid.set_line_pressed(line)   # IR-194: the line under the pointer is drawn brighter
	if line == "" or cell == LevelSession.NO_CELL:
		board_grid.set_highlight([] as Array[Vector2i])
		return
	board_grid.set_highlight(BoosterService.peach_line_cells(session.board(), cell, line))


func _on_pick_line(line: String) -> void:
	var before: Dictionary = BoardSnapshot.piece_grid(session.board())
	var result: Dictionary = session.pick_line(line)
	board_grid.set_highlight([] as Array[Vector2i])
	board_grid.set_selected(GreyboxBoardView.NO_CELL)
	if bool(result.get("ok", false)):
		board_grid.hide_line_preview()   # IR-194: gone in the frame of the pick
		_play(result.events, before, false)   # hero booster: no combo word
	else:
		_note = _refusal_text("peach_toss", String(result.get("reason", "")))
	_refresh()


# ---------------------------------------------------------------- hero boosters

## What the player reads when a hero booster is refused (IR-90, IR-97).
func _refusal_text(booster: String, reason: String) -> String:
	var booster_name: String = UiKit.booster_label(booster) if UiKit.booster_label(booster) != "" else "The booster"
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
		_play(result.events, before, false)   # hero booster: no combo word
	elif String(result.get("reason", "")) == "no_arrangement":
		_note = "No shuffle can give a possible move"
	elif String(result.get("reason", "")) == "not_enough_coins":
		_note = "Not enough coins (%s costs %d)" % [UiKit.booster_label("feather_fan"), LevelSession.hero_price("feather_fan")]
	else:
		_note = "%s can't be used now" % UiKit.booster_label("feather_fan")
	_refresh()


## A hero booster button: tap to arm (this disarms the other one), tap again to cancel.
func _on_hero_button(booster: String) -> void:
	_note = ""
	session.dismiss_tutorial_prompt()   # a tap on a button is a touch: the banner goes, the next prompt may take its place (IR-263)
	if booster == _nudge_booster:
		_clear_booster_nudge()   # IR-178: the button was tapped: no more text or hand
	if booster == "feather_fan":
		_use_feather_fan()
		return
	if session.armed_hero_booster() == booster:
		session.cancel_hero_booster()
	elif not session.arm_hero_booster(booster):
		_note = "%s can't be used now" % UiKit.booster_label(booster)
	_refresh()


func _show_hero_buttons() -> void:
	var pending: String = session.booster_tutorial_pending()
	# PROVISIONAL prompt words (the final ones come from handoffs/tutorial-and-welcome-scripts.md)
	hud.set_prompt("Use your %s!" % UiKit.booster_label(pending) if pending != "" else "")
	for booster in GreyboxHud.BOOSTERS:
		var st: Dictionary = session.hero_booster_state(booster)
		var armed: bool = bool(st.armed)
		var view: Dictionary = {
			"unlocked": bool(st.unlocked),
			"armed": armed,
			"enabled": (bool(st.usable) or armed) and _story == null and not _paused,
			"badge": str(int(st.price)),
			"coin": true,
		}
		if not bool(st.unlocked):
			view.badge = "Lv %d" % MetaRules.booster_unlock_level(booster)
			view.coin = false
		elif armed and session.line_choice_cell() != LevelSession.NO_CELL:
			view.badge = "Pick a line"
			view.coin = false
		elif armed:
			view.badge = "Tap a cell"
			view.coin = false
		elif int(st.stored) > 0:   # IR-118: the stored count while above 0, the price at 0
			view.badge = "x%d" % int(st.stored)
			view.coin = false
		view.pulse = pending == booster   # IR-119: the pending booster pulses
		hud.set_booster(booster, view)


# ---------------------------------------------------------------- start-of-level booster choice (IR-95)
# Owner decision, 5 Dec 2026, OQ-133 A (every item is tappable, a refused switch-on shows a message, nothing is
# preselected) and OQ-134 (the booster choice is the one pop-up before Play). The logic is PreLevelChoice.

func _show_pre_labels(level: int) -> void:
	var total: int = 0
	for o in PreLevelChoice.options(save, level, _pre_selected):
		var tile: Dictionary = popups.pre_tiles[o.name]
		var on: bool = bool(o.selected)
		(tile.button as Button).set_pressed_no_signal(on)
		(tile.tick as TextureRect).visible = on
		var price: HBoxContainer = tile.price
		var owned: bool = int(o.owned) >= 1
		GreyboxPopups.set_row_value(price, "Free" if owned else str(int(o.price)))
		price.get_child(0).visible = not owned   # the coin picture
		total = int(o.total)
	GreyboxPopups.set_row_value(popups.pre_total, "Total %d" % total)
	GreyboxPopups.set_row_value(popups.pre_held, str(save.coins()))
	popups.pre_back_button.visible = _restart_choice


func _on_pre_toggle(pre_name: String) -> void:
	var result: Dictionary = PreLevelChoice.toggle(save, _level_number(), _pre_selected, pre_name)
	_pre_selected = result.selected
	popups.pre_message.text = String(result.message)   # empty unless a switch-on was refused
	_show_pre_labels(_level_number())


func _on_pre_start() -> void:
	_choosing = false
	_restart_choice = false
	_start_with(_pre_selected, _choosing_retry)


## IR-313: Back on the Restart choice goes home. A Restart after a move already spent its life; one before any move used none and left the save as it was.
func _on_pre_back() -> void:
	_choosing = false
	_restart_choice = false
	show_home()


# ---------------------------------------------------------------- story beats (IR-87, IR-98)
# GreyboxStoryView: the dialogue box for every beat, over level 1's comic pictures or a light dark wash. A tap
# shows the next panel; Skip closes it at once. LevelSession.play_story_beat has already marked the beat seen.

## Makes the story view and puts it over the board, HUD and pop-ups (only the debug panel is above it).
func _build_story_view() -> void:
	story_view = GreyboxStoryView.new()
	story_view.name = "StoryView"
	add_child(story_view)
	move_child(story_view, debug_panel.get_index())


## Makes the home screen and puts it over the board and HUD, under the pop-ups (the refill offer shows over it).
func _build_home_view() -> void:
	home_view = GreyboxHomeView.new()
	home_view.name = "HomeView"
	add_child(home_view)
	move_child(home_view, popups.get_index())
	home_view.play_pressed.connect(play_next)
	home_view.second_passed.connect(func() -> void: home_view.refresh(save))
	home_view.screen_requested.connect(show_screen)
	screens = GreyboxScreens.new()   # IR-306: the pages the bottom row opens, just above the landing page and below the story view
	screens.save_getter = func() -> SaveService: return save
	add_child(screens)
	move_child(screens, popups.get_index())
	screens.closed.connect(_on_screens_closed)
	screens.replay_requested.connect(_show_replay)
	screens.new_game_confirmed.connect(_on_reset_progress)


## IR-317: opens one of "journal", "guardians", "how_to_play", "settings", "credits", "ai_use" over the landing page (the page needs no save write).
func show_screen(screen: String) -> void:
	if screens == null or home_view == null or (not home_view.visible and not screens.is_open()):
		return   # screens open from the landing page only, never mid-level (OQ-371 c)
	screens.set_level_playing(session.state == LevelSession.PLAYING)
	home_view.visible = false
	screens.open(screen)


## The page name now showing: "home" (the landing page), a page name, or "level" while a level is on screen.
func current_screen() -> String:
	if screens != null and screens.is_open():
		return screens.current()
	return "home" if home_view != null and home_view.visible else "level"


## True while the landing page or one of its pages is up (no level is on screen).
func _landing_up() -> bool:
	return home_view != null and (home_view.visible or (screens != null and screens.is_open()))


func _on_screens_closed() -> void:
	home_view.visible = true   # unchanged: nothing is refreshed or marked
	home_view.place_welcome()


## Plays a story beat again (Journal Replay, Settings Replay the opening story): the same panels, no progress changed, back to the page.
func _show_replay(beat: int) -> void:
	_story = JournalModel.replay_player(beat, save)
	_after_story = Callable()
	if not _story.is_open():
		_close_story()
		return
	_show_story_panel()
	_refresh()


## Makes the combo word layer: above the board and HUD, below the pop-ups, story and debug panel.
func _build_combo_callout() -> void:
	combo_callout = ComboCallout.new()
	combo_callout.name = "ComboCallout"
	combo_callout.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(combo_callout)
	move_child(combo_callout, popups.get_index())


## PROVISIONAL (AI, 20 Dec): the move's word shows once its animation ends (the steps don't say which event
## they came from, so the exact wave moment isn't known), and only if the level is still being played: a
## winning or failing move shows its result screen instead, and the win finale never counts.
func _show_combo_word() -> void:
	var key: String = _combo_key
	_combo_key = ""
	if key == "" or session.state != LevelSession.PLAYING or _story != null or _paused:
		return
	combo_callout.show_word(key, board_grid.position + board_grid.board_pixel_size() / 2.0)
	idle.touch()   # the word covers the board: the hand waits


## Shows beat `level`; `then` runs when it closes (an empty Callable = just go back to the board).
func _show_story(level: int, then: Callable) -> void:
	_story = StoryPlayer.new(level, save)
	_after_story = then
	if not _story.is_open():   # no data file: nothing to show, carry on
		_close_story()
		return
	_show_story_panel()
	_refresh()


func _show_story_panel() -> void:
	story_view.set_skip_visible(_story.skip_available())
	story_view.show_panel(_story.level(), _story.delivered_as(), _story.current_index(), _story.panel_count(),
		_story.current_panel(), _story.background_key())


func _on_story_tap() -> void:
	if _story == null:
		return
	_story.tap()
	if _story.is_open():
		_show_story_panel()
	else:
		_close_story()


func _on_story_skip() -> void:
	if _story == null or not _story.skip_available():   # IR-236: an unseen key scene has no Skip
		return
	_story.skip()
	_close_story()


func _close_story() -> void:
	_story = null
	story_view.hide_story()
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


## IR-138, IR-309: New game (reset), from Settings after the confirm box, in every build. The save becomes a new player's (tutorial marks and beats too), the home page
## shows, and the level 1 comic plays over it. After the comic the home page shows with the hand on Play; no attempt is open.
## The level 1 comic is marked seen when it ends (IR-309: a new player has no seen beats while it plays). Only this scene's own save object is written.
func _on_reset_progress() -> void:
	var result: Dictionary = HomeScreen.start_over(save, true, session.state == LevelSession.PLAYING)
	if not bool(result.ok):
		return
	_paused = false
	_note = ""
	_choosing = false
	_hint_dirty = true
	_combo_key = ""
	_was_done.clear()
	_done_now.clear()
	combo_callout.clear()
	board_grid.clear()
	input = null
	var next: LevelSession = LevelSession.new("res://levels/level_001.json", save)
	next.set_debug_moves(session.debug_moves)
	next.debug_enabled = session.debug_enabled
	session = next
	_level_path = "res://levels/level_001.json"
	show_home(false)   # the first-visit line is marked seen only when it shows after the comic
	if save.should_play_story_beat(1):   # the level 1 comic plays first; the player marks it seen when it ends
		_show_story(1, show_home)
	else:
		show_home()


# ---------------------------------------------------------------- pause (owner decision, 19 Dec)

func _on_pause() -> void:
	if session.state != LevelSession.PLAYING or queue.is_playing() or _story != null:
		return
	session.cancel_hero_booster()
	_paused = true
	_refresh()


func _on_resume() -> void:
	_paused = false
	_refresh()


## IR-38 / IR-107: quitting is a fail with no continue offer and no retry screen; the fail is applied at once
## and the player lands on the home screen.
func _on_quit() -> void:
	if session.quit():
		show_home()
		return
	_note = "Wait for the move to finish"
	_paused = false
	_refresh()


## IR-313: Restart level = a quit (one life lost, logged as a quit) and a new attempt with a new seed. At 0 lives after the loss
## no attempt starts and the player lands on the home page.
func _on_restart() -> void:
	if _story != null or queue.is_playing() or session.state != LevelSession.PLAYING:
		return
	_paused = false
	_note = ""
	_choosing = false
	if PreLevelChoice.is_offered(_level_number()):
		# IR-313 / OQ-371 (a2), OQ-380: from level 16 a restart opens the booster choice (nothing picked, nothing paid) with a Back button.
		# No move made: the attempt is cancelled and no life is used. A move made: it is a quit (life spent). The new attempt starts only on Start.
		if not session.cancel_unplayed() and not session.quit():
			_refresh()
			return
		if not save.can_start(_level_number()):
			show_home()   # 0 lives after the loss: no choice, no attempt
			return
		_choosing = true
		_choosing_retry = true
		_pre_selected = []
		_restart_choice = true
		popups.pre_message.text = ""
		_show_pre_labels(_level_number())
		_refresh()
		return
	if not session.restart({"pre_boosters": []}):   # below level 16: a new attempt at once
		if session.state == LevelSession.RETRY:
			show_home()   # 0 lives after the loss: no new attempt
		else:
			_refresh()
		return
	_allies_played = 0
	_clear_prompt_views()
	_was_done.clear()
	_done_now.clear()
	_hint_dirty = true
	_show_board()
	_refresh()


# ---------------------------------------------------------------- pop-up buttons

func _on_accept() -> void:
	if session.accept_offer():
		_note = "+5 moves"
	_refresh()


func _on_decline() -> void:
	session.decline_offer()
	_refresh()


func _on_retry() -> void:
	_note = ""
	_begin_attempt(true)


func _on_buy_lives() -> void:
	var result: Dictionary = session.buy_lives()
	_note = "Lives refilled" if bool(result.get("ok", false)) else String(result.get("message", ""))
	_refresh()


## Win screen: starts the next level by the same path as Play (the refill offer shows at 0 lives).
func _on_next_level() -> void:
	if _story != null:   # IR-234: Next level waits for the scene to close
		return
	if session.state == LevelSession.WON and session.story_beat_due("after_win") > 0:
		_play_win_scenes()   # IR-321: every due scene first (16 then 17), then play_next()
		return
	play_next()


## DEBUG BUILDS ONLY (the button is hidden otherwise): moves the save back to this level and starts it again.
func _on_play_again() -> void:
	_note = ""
	if not session.debug_play_again():
		_note = _session_message()
	_was_done.clear()
	_hint_dirty = true
	_allies_played = 0
	_show_board()
	_refresh()


# ---------------------------------------------------------------- debug (debug builds only)

## F2 shows or hides the debug panel; keys 1-9 set "moves next attempt"; L opens the panel with the cursor in
## the "Level" box. True if the key was used. Does nothing with the debug gate off. While a text box has the
## cursor, the keys are left to it (it is typing).
func _debug_key(event: InputEvent) -> bool:
	if not session.debug_enabled or not event is InputEventKey:
		return false
	var key: InputEventKey = event
	if not key.pressed or key.echo:
		return false
	if key.keycode == KEY_F2:
		debug_panel.visible = not debug_panel.visible
		return true
	if get_viewport().gui_get_focus_owner() is LineEdit:
		return false
	if key.keycode == KEY_L:
		debug_panel.visible = true
		var box: LineEdit = debug_level_box.get_line_edit()
		box.grab_focus()
		box.select_all()
		return true
	if key.keycode < KEY_1 or key.keycode > KEY_9:
		return false
	debug_moves_box.value = key.keycode - KEY_0   # this also calls _on_debug_moves_changed
	if not debug_panel.visible:
		_note = debug_status.text
		_refresh()
	return true


## A plain, smaller look for the debug panel (Godot's default controls on a dark box), so it does not look
## like part of the game.
func _style_debug_panel() -> void:
	var t: Theme = ThemeDB.get_default_theme().duplicate()
	t.default_font_size = 30
	for type in ["Label", "Button", "LineEdit", "SpinBox"]:
		t.set_font_size("font_size", type, 30)
	var dark: StyleBoxFlat = StyleBoxFlat.new()
	dark.bg_color = Color(0.04, 0.05, 0.08, 0.88)
	dark.set_corner_radius_all(12)
	dark.set_content_margin_all(18)
	t.set_stylebox("panel", "PanelContainer", dark)
	debug_panel.theme = t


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
	_open_level(path, true)


## For scripts (e.g. a screenshot helper): the same as typing `level` in the debug Level box.
func _debug_load_level(level: int) -> void:
	if not is_node_ready():   # called before the scene is set up: do it once it is
		ready.connect(_debug_load_level.bind(level), CONNECT_ONE_SHOT)
		return
	debug_level_box.value = level
	_on_debug_load()


func _on_debug_moves_changed(value: float) -> void:
	session.set_debug_moves(int(value))
	_show_debug_moves()


func _show_debug_moves() -> void:
	if session.debug_moves > 0:
		debug_status.text = "Debug moves: %d (next attempt)" % session.debug_moves
	else:
		debug_status.text = "Debug moves: off (the level file's moves)"


# ---------------------------------------------------------------- HUD and pop-ups

## A goal reached its count while the cascades are still playing: show it as done at once (IR-56).
func _on_goal_reached(step: Dictionary) -> void:
	_done_now[int(step.goal)] = true
	_show_goals()


func _show_goals() -> void:
	var shown: Array[Dictionary] = []
	var rows: Array[Dictionary] = session.goal_rows()
	var lantern_color: String = GoalIcon.first_lantern_color(session.attempt.level) if session.attempt != null else ""   # IR-204: a lantern goal icon has its colour
	for i in range(rows.size()):
		var g: Dictionary = rows[i]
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
		shown.append({"id": g.id, "fragment": g.fragment, "shown": done, "total": total, "done": is_done, "lantern_color": lantern_color})
	hud.set_goals(shown)


## IR-109 / IR-128 / IR-154: Skip shows from the start of a finale, a combo or any plan over 1.5 s (called when the plan is ready).
func _update_skip_button() -> void:
	if queue.is_playing():
		skip_button.visible = queue.finale_playing or AnimationSteps.needs_skip(queue.current_plan)


func _on_queue_finished() -> void:
	skip_button.visible = false
	session.set_busy(false)
	watchdog.end_lock()
	_refresh()
	_show_combo_word()
	# IR-320: nothing opens here. The Level won! pop-up shows (the refresh above) and waits for the Next level tap.


## IR-234: every scene due after this win (level 16: 16, then 17), one after the other, before "Next level" works.
func _play_win_scenes() -> void:
	var beat: int = session.play_story_beat("after_win")
	if beat > 0:
		_show_story(beat, _celebrate if StoryScene.celebration_after(beat) else _play_win_scenes)
	elif session.state == LevelSession.WON and _story == null and not _celebrating and session.level_id() < FINAL_LEVEL:
		play_next()   # the last scene closed: booster choice (level 16 on), then the board
	else:
		_refresh()


## Which pop-up is up now ("" = none): the story and pause cards first, nothing while a move plays.
func _current_page() -> String:
	if _refill_open:
		return "refill"
	if _landing_up():
		return "story" if _story != null else ""   # no level pop-up on home; the level 1 comic does play there (else it hid itself yet still blocked input)
	if _celebrating:
		return "celebrate"   # no pop-up while the confetti plays
	if _story != null:
		return "story"
	if _paused:
		return "pause"
	if queue.is_playing():
		return ""
	if session.state == LevelSession.WON:
		return "win"
	if session.state == LevelSession.OFFER:
		return "offer"
	if _choosing:
		return "pre"
	if session.state == LevelSession.RETRY:
		return "retry"
	return ""


func _refresh() -> void:
	if not _choosing and not _landing_up() and session.state == LevelSession.RETRY and _last_attempt_was_a_quit():
		show_home()   # a quit (even one made straight through the session) lands home, with no retry screen
		return
	_show_hero_buttons()
	_show_line_popup()
	hud.set_level(_level_number())
	hud.set_moves(0 if (session.state == LevelSession.WON and not queue.is_playing() and not queue.finale_playing) else session.moves_left())   # IR-184: the finale used the moves up, the counter reads 0 once it has played
	hud.set_coins(session.coins())
	_show_goals()
	var page: String = _current_page()
	hud.set_note(_note if page == "" else "")   # a pop-up shows its own message
	hud.set_pause_enabled(page == "" and session.state == LevelSession.PLAYING and not queue.is_playing())
	match page:
		"win":
			_fill_win()
		"offer":
			_fill_offer()
		"retry":
			_fill_retry()
		"pause":
			popups.life_line.visible = not (GoalTracker.FINALE_LEVELS.has(session.level_id()) or save.unlimited_lives_active())   # IR-313
	popups.show_page(page)   # "story" is not a pop-up: the story view shows it
	if page != "story":
		story_view.hide_story()
	_update_hand()
	if input != null and session.state != LevelSession.PLAYING:
		input.cancel()
		board_grid.set_selected(GreyboxBoardView.NO_CELL)


## True when the newest entry of the attempt log is a quit (IR-38).
func _last_attempt_was_a_quit() -> bool:
	var log: Array = save.attempt_log()
	return not log.is_empty() and bool((log[log.size() - 1] as Dictionary).get("quit", false))

## IR-110, IR-257: the idle hint. While the idle clock says so (5 s with no touch or move, nothing covering the board) the two tiles of the hint move wiggle in place;
## no hand, no arrow and no copy of a piece. It stops at once otherwise. Called every frame and after each refresh.
func _update_hand() -> void:
	if idle.is_showing():
		session.notify_hint_shown()   # IR-124: level 5's prompt waits for the first showing of the hint
	if idle.is_showing() and not _hint_cells.is_empty() and not prompt_hand.visible:   # a tutorial pointer is showing: one hint at a time
		var cells: Array[Vector2i] = []
		for c in _hint_cells:
			if not cells.has(c):
				cells.append(c)
		board_grid.start_wiggle(cells)
	else:
		board_grid.stop_wiggle()


## IR-167: the board view's swap demo goes with the hand that started it; when that hand stops, the pieces snap home.
func _end_demo_of(owner: TutorialHand) -> void:
	if _demo_owner == owner:
		_demo_owner = null
		board_grid.stop_swap_demo()


## IR-149: the pieces a swap hint shows: the MOVER (the piece that forms the taught match, which the hand drags), the other piece
## and a picture copy of each. {} when there is no board.
func _swap_hint_args(a: Vector2i, b: Vector2i) -> Dictionary:
	var board: BoardModel = session.board()
	if board == null:
		return {}
	var tutorial: Dictionary = session.attempt.tutorial if session.attempt != null else {}
	var mover: Vector2i = HintFinder.mover(board, a, b, {"tutorial": tutorial})
	var other: Vector2i = b if mover == a else a
	return {"mover": mover, "other": other, "looks": {"mover": BoardSnapshot.look_at(board, mover), "other": BoardSnapshot.look_at(board, other)}}


## Every frame: tells the idle clock what the screen is doing (IR-110) and moves it on. The hint cells (IR-111) are
## worked out when the board has changed and the player can move again.
func _process(delta: float) -> void:
	if session == null or home_view == null:
		return
	_update_prompt()
	if skip_button != null and skip_button.visible and not queue.is_playing():
		skip_button.visible = false   # IR-280: never on without a plan (abort_playback sends no finished)
	_run_tally(delta)
	_run_booster_nudge(delta)
	if input == null:
		return
	var in_level: bool = not _landing_up() and session.board() != null and session.state == LevelSession.PLAYING
	var calm: bool = in_level and not queue.is_playing() and not _celebrating
	idle.set_playing(calm)
	var covered: bool = _current_page() != "" or _story != null or _paused or _choosing or combo_callout.is_showing() \
		or session.armed_hero_booster() != "" or session.booster_tutorial_pending() != ""
	idle.set_blocked(covered)
	if calm and _hint_dirty and not covered and idle.idle_seconds() >= HINT_AFTER:   # not in the frame a move ends: it costs 25 to 40 ms (IR-165)
		_find_hint()
	idle.tick(delta)
	_update_hand()


## Asks HintFinder for the swap to point at: the level's teaching swap while it is still legal, else the best one.
func _find_hint() -> void:
	_hint_dirty = false
	var tutorial: Dictionary = session.attempt.tutorial if session.attempt != null else {}
	var found: Dictionary = HintFinder.find(session.board(), {"tutorial": tutorial})
	_hint_cells.assign(found.cells)
	if found.kind == "tap":
		_hint_cells = [found.cells[0], found.cells[0]] as Array[Vector2i]   # the hand rests on the one cell (the second pass draws a tap hint)
	idle.set_hint_available(_hint_cells.size() == 2)


func _fill_win() -> void:
	var level: int = session.level_id()
	if _tally_t < 0.0 and CoinTally.visible_for("win"):
		_tally_t = 0.0   # IR-134: the count starts when the win screen opens (the coins are already saved)
	GreyboxPopups.set_row_value(popups.win_coins, "+%d" % CoinTally.value_at(session.win_coins, maxf(_tally_t, 0.0)))
	var filled: int = MetaRules.STREAK_FOR_CHEST if save.chest_waiting() else save.streak()   # IR-314: the streak after this win
	var texts: Dictionary = ResultTexts.win(session.finale_rockets, maxi(filled - 1, 0))
	popups.win_line.text = String(texts.title)
	popups.win_line.visible = false   # the title above already says it; the coins row shows the number
	popups.win_rockets.text = String(texts.breakdown_line)
	popups.win_rockets.visible = String(texts.breakdown_line) != ""
	popups.win_quip.text = String(texts.quip)
	popups.win_hero.texture = CharacterArt.texture(String(texts.hero_key))
	popups.win_streak.text = "Win streak %d / %d%s" % [filled, int(texts.streak_total), "  Chest next!" if save.chest_waiting() else ""]
	popups.next_button.text = String(texts.button)
	popups.win_milestone.visible = MILESTONE_LEVELS.has(level)
	popups.next_button.visible = FileAccess.file_exists(LevelLoader.level_path(level + 1))
	if level == FINAL_LEVEL:   # IR-323: level 50 has no Next level; its button starts the scene and the celebration
		popups.next_button.text = SEE_THE_ENDING
		popups.next_button.visible = session.story_beat_due("after_win") > 0
	popups.play_again_button.visible = session.debug_enabled


func _fill_offer() -> void:
	var texts: Dictionary = ResultTexts.offer(session.offer_number(), session.coins())
	if texts.is_empty():
		return
	popups.offer_buy_label.text = String(texts.buy_text)
	popups.offer_quip.text = String(texts.quip)
	popups.accept_button.text = "%s, %s" % [texts.buy_text, texts.price_text]
	popups.offer_count.text = String(texts.count_line)
	GreyboxPopups.set_row_value(popups.offer_price, str(texts.price))
	GreyboxPopups.set_row_value(popups.offer_held, str(session.coins()))
	popups.offer_warning.text = String(texts.short_line)
	popups.offer_warning.visible = popups.offer_warning.text != ""
	popups.accept_button.disabled = not bool(texts.buy_enabled)
	popups.decline_button.text = String(texts.decline_text)


func _fill_retry() -> void:
	var choices: Array = session.retry_choices()
	popups.retry_button.visible = choices.has("retry")
	popups.buy_lives_button.visible = choices.has("buy_lives")
	popups.check_again_button.visible = choices.has("wait")
	popups.retry_held.visible = choices.has("buy_lives")
	GreyboxPopups.set_row_value(popups.retry_held, str(session.coins()))
	var texts: Dictionary = ResultTexts.fail(save)   # IR-316
	popups.retry_lives.text = String(texts.lives_line)
	popups.retry_title.text = String(texts.title)
	popups.retry_hero.texture = CharacterArt.texture(String(texts.hero_key))
	popups.retry_quip.text = String(texts.quip)
	popups.retry_countdown.text = "Next life in %s" % texts.countdown_text
	popups.retry_countdown.visible = bool(texts.no_lives)
	var lines: Array[String] = []
	if bool(texts.no_lives):
		lines.append("Wait for a life to come back, or buy them all.")
	if _note != "":
		lines.append(_note)
	popups.retry_text.text = "\n".join(lines)
	popups.retry_text.visible = not lines.is_empty()


## PROVISIONAL (AI, 20 Dec 2026): after the level 50 scene, confetti and sparkles for about 2.5 s, then the
## result screen. Drawn in code (Celebration); the real effect pictures come in a later PR. No sound.
func _celebrate() -> void:
	var fx: Celebration = Celebration.new()
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 50
	add_child(fx)
	move_child(fx, popups.get_index() + 1)   # above the board and HUD; the story view and debug panel stay above
	fx.start(rng)
	_celebrating = true
	fx.finished.connect(_on_celebration_done)
	_refresh()


func _on_celebration_done() -> void:
	_celebrating = false
	_refresh()


# ---------------------------------------------------------------- win finale Skip (IR-109) and debug extras (IR-113, IR-115)

## The Skip button: UiKit cream button under the board, shown from the start of a win finale; it jumps to the result.
func _build_skip_button() -> void:
	skip_button = UiKit.button("Skip", true, Vector2(240, 96))
	skip_button.name = "SkipButton"
	skip_button.visible = false
	add_child(skip_button)
	move_child(skip_button, popups.get_index())   # over the board and HUD, under the pop-ups
	skip_button.pressed.connect(_on_skip_finale)


func _on_skip_finale() -> void:
	queue.skip()


## Puts Skip centred right under the board frame (called from _layout).
func _place_skip_button(frame: Rect2) -> void:
	if skip_button == null:
		return
	var s: Vector2 = skip_button.get_combined_minimum_size()
	skip_button.size = s
	skip_button.position = Vector2(frame.get_center().x - s.x / 2.0, minf(frame.end.y + 6.0, size.y - s.y - 6.0))


## Debug-only extras in the debug panel: "Refill lives" and the last Crane trace line.
func _build_debug_extras() -> void:
	var box: VBoxContainer = $DebugPanel/Box
	refill_lives_button = Button.new()
	refill_lives_button.text = "Refill lives (debug)"
	refill_lives_button.pressed.connect(_on_debug_refill_lives)
	box.add_child(refill_lives_button)
	box.move_child(refill_lives_button, reset_progress_button.get_index() + 1)
	crane_trace_label = Label.new()
	crane_trace_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	crane_trace_label.custom_minimum_size = Vector2(700, 0)
	crane_trace_label.add_theme_color_override("font_color", Color(1.0, 0.9, 0.5))
	crane_trace_label.text = "Crane trace: none yet"
	box.add_child(crane_trace_label)
	box.move_child(crane_trace_label, refill_lives_button.get_index() + 1)


func _on_debug_refill_lives() -> void:
	if session.debug_refill_lives():
		_note = "Lives refilled (debug)"
		if home_view.visible:
			home_view.refresh(save)
		else:
			_refresh()


## IR-115 (debug only): prints each new Crane trace record and shows the latest in the debug panel.
func _show_crane_trace() -> void:
	var board: BoardModel = session.board()
	if board == null or not session.debug_enabled:
		return
	while _trace_seen < board.crane_trace.size():
		var line: String = CraneTraceText.line(board.crane_trace[_trace_seen])
		print(line)
		crane_trace_label.text = line
		_trace_seen += 1


# ---------------------------------------------------------------- tutorial prompts and idle line (IR-119, IR-123, IR-124, IR-126)
# LevelSession decides what shows and when (tutorial_prompt_due, tutorial_prompt_showing, dismiss_tutorial_prompt); this only draws it:
# PromptBubble (hero portrait, name ribbon, words) near the board, a TutorialHand on the target, and the booster tutorial's Skip link.

## Makes the bubble, the prompt hand and the Skip link; they sit over the board and HUD, under the pop-ups and story.
func _build_prompt_views() -> void:
	prompt_bubble = PromptBubble.new()
	prompt_bubble.name = "PromptBubble"
	add_child(prompt_bubble)
	move_child(prompt_bubble, popups.get_index())
	prompt_hand = TutorialHand.new()
	prompt_hand.name = "PromptHand"
	add_child(prompt_hand)
	prompt_hand.swap_stopped.connect(func() -> void: _end_demo_of(prompt_hand))
	prompt_hand.z_index = 4   # over the HUD (the hand may point at a booster button), under nothing that can be open at the same time
	move_child(prompt_hand, popups.get_index())
	prompt_arrow = Sprite2D.new()   # IR-253: the kit's own arrow picture; never drawn in code
	prompt_arrow.name = "PointerArrow"
	prompt_arrow.visible = false
	prompt_arrow.z_index = 3
	add_child(prompt_arrow)
	move_child(prompt_arrow, popups.get_index())
	skip_link = UiKit.button("Skip", true, Vector2(200, 92))
	skip_link.name = "SkipTutorialLink"
	skip_link.visible = false
	skip_link.pressed.connect(_on_skip_booster_tutorial)
	add_child(skip_link)
	move_child(skip_link, popups.get_index())


func _on_skip_booster_tutorial() -> void:
	if session.skip_booster_tutorial():
		_note = ""
	_refresh()


## Hides the bubble, the pointer and the Skip link (a new attempt, the home screen).
func _clear_prompt_views() -> void:
	if prompt_bubble == null:
		return
	_bubble_key = ""
	_last_target = {}
	_manual_banner = false
	_step_ptr = {}
	_acting = false
	prompt_bubble.hide_line()
	_stop_pointer()
	skip_link.visible = false


## The pointer goes away: the hand stops (and with it the board's swap demo) and the arrow hides.
func _stop_pointer() -> void:
	_ptr = {}
	_ptr_key = ""
	prompt_hand.stop()
	prompt_arrow.visible = false


## Every frame: shows the due tutorial prompt as the ONE banner (a new one replaces the old in the same frame, IR-263), keeps the pointer (IR-250), and hides both
## when a pop-up or story covers the board. IR-124: a prompt waits while a story, pop-up or move is up, and shows when the board next takes input.
func _update_prompt() -> void:
	if session == null or home_view == null or prompt_bubble == null:
		return
	if _landing_up() or session.board() == null:
		_clear_prompt_views()
		return
	var page: String = _current_page()
	session.set_story_scene_open(_story != null or _celebrating)
	session.set_popup_open(page != "" or _paused or _choosing)
	var covered: bool = page != "" or _story != null or _paused or _choosing or _celebrating
	var prompt: Dictionary = session.tutorial_prompt_showing()
	if prompt.is_empty() and input != null and not queue.is_playing() and not combo_callout.is_showing():
		prompt = session.show_tutorial_prompt()
	idle.set_prompt_showing(not prompt.is_empty())
	skip_link.visible = session.booster_tutorial_skippable() and not covered
	if skip_link.visible:
		var s: Vector2 = skip_link.get_combined_minimum_size()
		skip_link.size = s
		skip_link.position = Vector2(size.x - s.x - 24.0, hud.booster_bar_top() - s.y - 14.0)
		_move_skip_link_over_banner()
	var nudge_up: bool = booster_nudge != null and booster_nudge.visible   # IR-281: one banner at a time, the newest wins
	_apply_pointer(_desired_pointer(prompt, covered), covered)
	if covered or nudge_up or (prompt.is_empty() and not _manual_banner):
		prompt_bubble.hide_line()
		_bubble_key = ""
		_last_target = {}
		_manual_banner = false
		return
	if not prompt.is_empty():
		var key: String = String(prompt.id)
		if key != _bubble_key or not prompt_bubble.visible:   # a new prompt takes the one banner's place at once
			_manual_banner = false
			_bubble_key = key
			prompt_bubble.show_line(String(prompt.speaker), String(prompt.text))
			_place_prompt_bubble(prompt.target)
			return
	if booster_needed() != _band_state:
		_place_prompt_bubble(_last_target)   # the band above the booster row changed: only the banner moves, never the board


## IR-263: shows a banner (narration or a prompt) through the one banner node; a banner that shows is replaced in this call.
func show_tutorial_banner(speaker: String, text: String) -> void:
	session.dismiss_tutorial_prompt()
	_manual_banner = true
	_bubble_key = "banner"
	prompt_bubble.show_line(speaker, text)
	_place_prompt_bubble({"kind": "none", "cells": [], "button": ""})


# ---------------------------------------------------------------- the tutorial pointer and its stages (IR-250, IR-253, IR-254)

## What the pointer should show now: {} or {"key", "kind" ("swap"|"cell"|"button"|"line"), "cells", "button", "stage" (2 or 4)}.
## A pending booster step is read from the session each frame (so Cancel brings the pointer back to the button); other prompts leave `_step_ptr`
## behind when their banner is dismissed, and it stays until the player's first move.
func _desired_pointer(prompt: Dictionary, covered: bool) -> Dictionary:
	if covered or session.board() == null:
		return {}
	var pending: String = session.booster_tutorial_pending()
	if pending != "":
		if session.armed_hero_booster() == pending:   # stage 4: the second action
			if session.line_choice_cell() != LevelSession.NO_CELL:
				var row: Button = popups.line_buttons.get("row") as Button
				if row == null or not row.is_visible_in_tree() or row.get_global_rect().size.x <= 0.0:
					return {}
				return {"key": "line:%s" % row.get_global_rect(), "kind": "line", "cells": [session.line_choice_cell()], "button": "", "stage": 4}
			var cell: Vector2i = session.tutorial_target_cell()
			if cell == LevelSession.NO_CELL:
				return {}
			return {"key": "cell:%s%s" % [cell, _layout_sig()], "kind": "cell", "cells": [cell], "button": "", "stage": 4}
		var r: Rect2 = hud.booster_rect(pending)
		if r.size.x <= 0.0:
			return {}
		return {"key": "button:%s%s" % [pending, r], "kind": "button", "cells": [], "button": pending, "stage": 2}
	if not _step_ptr.is_empty() and session.moves_made() != int(_step_ptr.moves):
		_step_ptr = {}   # the player moved: stage 3
	if not prompt.is_empty():
		if String(prompt.moment).begins_with("after_"):
			return {}   # stage 5: the hero closes the step; no pointer shows (IR-250) and none stays after it
		var found: Dictionary = _pointer_of_target(prompt.target as Dictionary)
		if not found.is_empty():
			found.moves = session.moves_made()
			_step_ptr = found
	return _step_ptr


## The pointer a prompt target asks for ({} when it points at nothing).
func _pointer_of_target(target: Dictionary) -> Dictionary:
	var cells: Array = target.get("cells", [])
	match String(target.get("kind", "none")):
		"swap":
			if cells.size() == 2:
				return {"key": "swap:%s%s%s" % [cells[0], cells[1], _layout_sig()], "kind": "swap", "cells": cells.duplicate(), "button": "", "stage": 2}
		"tap", "cell", "needs_row":
			if not cells.is_empty():
				var cell: Vector2i = cells[cells.size() - 1] if String(target.kind) == "needs_row" else cells[0]
				return {"key": "cell:%s%s" % [cell, _layout_sig()], "kind": "cell", "cells": [cell], "button": "", "stage": 2}
		"button":
			var r: Rect2 = hud.booster_rect(String(target.get("button", "")))
			if r.size.x > 0.0:
				return {"key": "button:%s%s" % [target.button, r], "kind": "button", "cells": [], "button": String(target.button), "stage": 2}
	return {}


## Changes when the board moves or resizes, so the pointer is put on the cells again (and only then).
func _layout_sig() -> String:
	return "@%s/%s" % [board_grid.global_position, board_grid.cell_size]


## Puts the hand and arrow on `want` ({} = nothing). The same pointer is never restarted, so its swap loop goes on while the hero leaves (IR-253).
func _apply_pointer(want: Dictionary, covered: bool) -> void:
	if want.is_empty():
		_ptr = {}
		prompt_arrow.visible = false
		if _nudge_booster == "" or covered:   # IR-178: the nudge's hand on a booster button stays
			prompt_hand.stop()
			_ptr_key = ""
		return
	_ptr = want
	if String(want.key) == _ptr_key and prompt_hand.visible:
		return
	_ptr_key = String(want.key)
	prompt_arrow.visible = false
	var cells: Array = want.cells
	match String(want.kind):
		"swap":
			var swap: Dictionary = _swap_hint_args(cells[0], cells[1])   # IR-149: the hand drags the mover while the real pieces slide
			if swap.is_empty():
				prompt_hand.stop()
				return
			prompt_hand.show_swap(swap.mover, swap.other, board_grid.cell_size, swap.looks, board_grid.to_global(Vector2.ZERO))
			_demo_owner = prompt_hand
			board_grid.start_swap_demo(swap.mover, swap.other)   # IR-298: the hand and the swap loop only, no arrow picture
		"cell":
			prompt_hand.tap(_cell_point(cells[0]))
		"button":
			prompt_hand.tap(hud.booster_rect(String(want.button)).get_center())
		"line":
			var rect: Rect2 = (popups.line_buttons["row"] as Button).get_global_rect()
			_show_arrow(UiArt.arrow_key("row"), rect.get_center(), rect.size.x)
			prompt_hand.tap(rect.get_center())


var _arrow_key: String = ""


## IR-167, IR-298: true while the real pieces slide in the swap loop at a tutorial pointer.
func swap_demo_running() -> bool:
	return board_grid != null and board_grid.swap_demo_running()


## The kit's arrow picture centred on `centre` (view pixels), its long side `long_side` pixels.
func _show_arrow(key: String, centre: Vector2, long_side: float) -> void:
	var tex: Texture2D = UiArt.texture(key)
	if tex == null:
		return
	_arrow_key = key
	prompt_arrow.texture = tex
	var s: float = long_side / maxf(tex.get_size().x, tex.get_size().y)
	prompt_arrow.scale = Vector2(s, s)
	prompt_arrow.global_position = centre
	prompt_arrow.visible = true


## IR-250: 0 = no tutorial frame, 1 = hero and banner introduce, 2 = the pointer alone, 3 = the player's move is running, 4 = the second action's pointer
## (the banner of Peach Toss's "tap a piece" and "pick a line" lines counts here), 5 = the hero closes the step.
func tutorial_stage() -> int:
	if session == null or prompt_bubble == null:
		return 0
	if prompt_bubble.visible:
		var moment: String = String(session.tutorial_prompt_showing().get("moment", ""))
		if moment.begins_with("after_"):
			return 5
		if moment == "tap_piece" or moment == "pick_line":
			return 4
		return 1
	if prompt_hand.visible and not _ptr.is_empty():
		return int(_ptr.stage)
	if _acting and queue.is_playing():
		return 3
	return 0


## IR-253: what the pointer shows (view pixels). `instance_id` is the one pointer node (the hand), `loop_time` its seconds into the swap loop.
func pointer_info() -> Dictionary:
	var shows: bool = prompt_hand != null and prompt_hand.visible and not _ptr.is_empty()
	var arrow_shows: bool = shows and prompt_arrow.visible
	var arrow_rect: Rect2 = Rect2()
	if arrow_shows and prompt_arrow.texture != null:
		var sz: Vector2 = prompt_arrow.texture.get_size() * prompt_arrow.scale
		arrow_rect = Rect2(prompt_arrow.global_position - sz / 2.0, sz)
	var cells: Array[Vector2i] = []
	if shows:
		for c in _ptr.cells:
			cells.append(Vector2i(c))
	return {"visible": shows, "arrow_key": _arrow_key if arrow_shows else "", "arrow_rect": arrow_rect, "hand_rect": prompt_hand.hand_view_rect() if shows else Rect2(),
		"hand_key": "UI_HAND", "cells": cells, "instance_id": prompt_hand.get_instance_id(), "loop_time": prompt_hand.loop_time() if shows else 0.0}


## IR-253: the UiArt key of every texture a visible node of the tutorial layer holds (the hand and the kit arrow only; the banner is a PromptBubble).
func tutorial_layer_texture_keys() -> Array[String]:
	var out: Array[String] = []
	if prompt_hand != null and prompt_hand.visible:
		out.append("UI_HAND")
	if prompt_arrow != null and prompt_arrow.visible and _arrow_key != "":
		out.append(_arrow_key)
	return out


# ---------------------------------------------------------------- the banner's place (IR-251, IR-252, IR-256)

## The board's cells in view pixels.
func _board_rect() -> Rect2:
	var board: BoardModel = session.board()
	return Rect2(board_grid.to_global(Vector2.ZERO), Vector2(board.width, board.height) * board_grid.cell_size)


## One cell's rectangle in view pixels.
func _cell_rect(cell: Vector2i) -> Rect2:
	var cs: float = board_grid.cell_size
	return Rect2(_cell_point(cell) - Vector2(cs, cs) / 2.0, Vector2(cs, cs))


## IR-252: the x the hero keeps away from: the mean x of the target cells, a booster button at its own x; NAN when the target has no place.
func _target_x(target: Dictionary) -> float:
	var cells: Array = target.get("cells", [])
	var kind: String = String(target.get("kind", "none"))
	if kind == "button" or (kind == "button+cell" and cells.is_empty()):
		var r: Rect2 = hud.booster_rect(String(target.get("button", "")))
		return r.get_center().x if r.size.x > 0.0 else NAN
	if cells.is_empty():
		return NAN
	var sum: float = 0.0
	for c in cells:
		sum += _cell_point(c).x
	return sum / float(cells.size())


## IR-252: the hero stands on the side away from the target: a target in the right half puts it on the left, in the left half on the right;
## exactly on the centre line, or no target at all: left.
func _hero_side_for(target: Dictionary) -> String:
	var x: float = _target_x(target)
	if is_nan(x):
		return "left"
	var cx: float = _board_rect().get_center().x
	if absf(x - cx) < 0.5:
		return "left"
	return "right" if x < cx else "left"


## What the hero must not cover: the target cells, the booster button and the pointer's hand and arrow.
func _keep_clear(target: Dictionary) -> Array[Rect2]:
	var out: Array[Rect2] = []
	for c in target.get("cells", []):
		out.append(_cell_rect(c))
	var kind: String = String(target.get("kind", "none"))
	if kind == "button" or kind == "button+cell":
		var r: Rect2 = hud.booster_rect(String(target.get("button", "")))
		if r.size.x > 0.0:
			out.append(r)
	if not _ptr.is_empty():
		var hand_size: float = TutorialHand.SIZE
		var points: Array[Vector2] = []
		match String(_ptr.kind):
			"swap", "cell":
				if String(_ptr.kind) == "swap" and _ptr.cells.size() == 2:   # the hand drags from one cell to the other: the whole path (grown by half the hand) stays clear (IR-161)
					out.append(_cell_rect(_ptr.cells[0]).merge(_cell_rect(_ptr.cells[1])).grow(60.0))
				else:
					for c in _ptr.cells:
						points.append(_cell_point(c))
			"button":
				points.append(hud.booster_rect(String(_ptr.button)).get_center())
		for p in points:   # the fingertip is near the picture's top-left corner, the hand reaches right and down (and dips a little)
			out.append(Rect2(p - Vector2(0.15, 0.1) * hand_size, Vector2(hand_size * (1.0 + 0.15), hand_size * 1.3)))
		if prompt_arrow.visible and prompt_arrow.texture != null:
			var sz: Vector2 = prompt_arrow.texture.get_size() * prompt_arrow.scale
			out.append(Rect2(prompt_arrow.global_position - sz / 2.0, sz))
	if popups != null and popups.line_popup != null and popups.line_popup.is_visible_in_tree():   # IR-300: the Peach Toss pop-up and its line arrows
		out.append(popups.line_popup.get_global_rect())
		for line in popups.line_buttons:
			out.append((popups.line_buttons[line] as Control).get_global_rect())
	return out


## IR-369: the banner goes on TOP when the demo item is low and at the bottom when it is high; the hero stands on the opposite side. The demo item is the target cells and the pointer's cells,
## or (with no cells) the booster button that must be tapped. The banner never covers the move, the hand or that button: when the chosen place would, the other place is used if it is clear.
func _place_prompt_bubble(target: Dictionary) -> void:
	_last_target = target
	_band_state = booster_needed()
	var board: Rect2 = _board_rect()
	var bottom_y: float = size.y - _safe_margins().y - BANNER_PAD   # IR-326: the same bottom edge in every bottom banner
	var top_y: float = hud.goal_row_bottom() + BANNER_PAD            # IR-369, IR-161: the same top edge in every top banner, just under the goal counter and top bar
	prompt_bubble.set_viewport_size(size)
	var cells: Array[Vector2i] = []
	for c in target.get("cells", []):
		if not cells.has(Vector2i(c)):
			cells.append(Vector2i(c))
	for c in _ptr.get("cells", []):
		if not cells.has(Vector2i(c)):
			cells.append(Vector2i(c))
	var points: Array[Vector2] = []
	var kind: String = String(target.get("kind", "none"))
	if kind == "button" or kind == "button+cell":
		var r: Rect2 = hud.booster_rect(String(target.get("button", "")))
		if r.size.x > 0.0:
			points.append(r.get_center())
	var choice: Dictionary = TutorialBannerLayout.choose(board, session.board().height, session.board().width, cells, points)
	var side: String = String(choice.hero_side)
	if popups != null and popups.line_popup != null and popups.line_popup.is_visible_in_tree():
		side = _hero_side_for(target)   # Peach Toss pop-up: the hero keeps away from the tapped piece (IR-252); the pop-up is part of the demo item, so the mean column is not used (IR-369)
	var at_top: bool = String(choice.place) == "top"
	var clear: Array[Rect2] = _keep_clear(target)
	clear.append_array(_move_rects(target))
	prompt_bubble.place_tutorial(size, board, bottom_y, side, clear, [] as Array[Rect2], false)   # measure first, without any sliding
	var here: float = _overlap_area(prompt_bubble.banner_rect_at(size, top_y if at_top else bottom_y, at_top), clear)
	var there: float = _overlap_area(prompt_bubble.banner_rect_at(size, bottom_y if at_top else top_y, not at_top), clear)
	if here > 0.0 and there < here:
		at_top = not at_top
	prompt_bubble.place_tutorial(size, board, top_y if at_top else bottom_y, side, clear, clear, at_top)
	_move_skip_link_over_banner()


## The area of `rect` that lies over the rectangles of `list`.
func _overlap_area(rect: Rect2, list: Array[Rect2]) -> float:
	var total: float = 0.0
	for r in list:
		if r.size.x > 0.0 and r.intersects(rect):
			var o: Rect2 = r.intersection(rect)
			total += o.size.x * o.size.y + 1.0
	return total


## A board cell's centre in view pixels.
func _cell_point(cell: Vector2i) -> Vector2:
	return board_grid.to_global(BoardInput.cell_center(cell, board_grid.cell_size))


# ---------------------------------------------------------------- win screen coin count (IR-134)

## Moves the coin count on while the win screen is open; leaving the screen resets it.
func _run_tally(delta: float) -> void:
	if _current_page() != "win":
		_tally_t = -1.0
		return
	if _tally_t >= 0.0 and _tally_t < CoinTally.duration(session.win_coins):
		_tally_t += delta
		GreyboxPopups.set_row_value(popups.win_coins, "+%d" % CoinTally.value_at(session.win_coins, _tally_t))


## A tap while the coins count shows the final number at once and presses nothing.
func _input(event: InputEvent) -> void:
	if _tally_t < 0.0 or _tally_t >= CoinTally.duration(session.win_coins) or _current_page() != "win":
		return
	if (event is InputEventMouseButton and (event as InputEventMouseButton).pressed) or (event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed):
		_tally_t = CoinTally.duration(session.win_coins)
		GreyboxPopups.set_row_value(popups.win_coins, "+%d" % session.win_coins)
		get_viewport().set_input_as_handled()


# ---------------------------------------------------------------- the board's shape (IR-184)

## The frame sides the screen draws now (the same set BoardFrame gives for the loaded level).
func drawn_frame_segments() -> Array:
	return board_grid.drawn_frame_segments()


## How many cell backgrounds the screen draws (one per playable cell).
func drawn_background_count() -> int:
	return board_grid.drawn_background_cells().size()


# ---------------------------------------------------------------- the safety net (IR-176)

## True while input is locked and the queue is not playing anything: nothing can end this lock any more, so the watchdog may repair it.
func _input_locked() -> bool:
	return session != null and session.is_busy() and not queue.is_playing()


## The plan is known: the deadline of this move is its own length + 1.5 s.
func _arm_plan_deadline() -> void:
	if watchdog != null and queue.is_playing():
		watchdog.begin_lock(AnimationSteps.total_duration(queue.current_plan) * queue.slow_motion)


## The watchdog snapped the picture to the real board: input is free again and the screen shows the real state.
func _on_view_repaired(kind: String) -> void:
	if kind == "offcell":
		return
	queue.abort_playback()
	session.set_busy(false)
	watchdog.end_lock()
	_refresh()


# ---------------------------------------------------------------- the booster nudge (IR-178)
# While a booster's forced tutorial step is pending (levels 11, 23, 29, 36) a refused swap or tap shows "Tap the <booster> first!" for 2 s
# and a pointing hand on that booster's button, until the booster is armed or the step is cleared (use or Skip).

func _build_booster_nudge() -> void:
	booster_nudge = Label.new()
	booster_nudge.name = "BoosterNudge"
	booster_nudge.visible = false
	booster_nudge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	booster_nudge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	booster_nudge.add_theme_font_override("font", UiKit.font())
	booster_nudge.add_theme_font_size_override("font_size", 40)
	booster_nudge.add_theme_color_override("font_color", UiKit.BROWN)
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(1.0, 0.96, 0.86, 0.96)
	style.border_color = UiKit.BROWN
	style.set_border_width_all(3)
	style.set_corner_radius_all(14)
	style.set_content_margin_all(10)
	booster_nudge.add_theme_stylebox_override("normal", style)
	add_child(booster_nudge)
	move_child(booster_nudge, popups.get_index())


## The text the nudge shows now ("" when hidden).
func booster_nudge_text() -> String:
	return booster_nudge.text if booster_nudge != null and booster_nudge.visible else ""


## Seconds the nudge has left (2.0 right after a refusal).
func booster_nudge_left() -> float:
	return maxf(_nudge_left, 0.0)


func _show_booster_nudge(booster: String) -> void:
	booster_nudge.text = "Tap the %s first!" % UiKit.booster_label(booster)
	booster_nudge.visible = true
	prompt_bubble.hide_line()   # IR-281: the nudge replaces the bubble
	_bubble_key = ""
	_nudge_left = 2.0
	_nudge_booster = booster
	_place_booster_nudge()
	var r: Rect2 = hud.booster_rect(booster)
	if r.size.x > 0.0:
		prompt_hand.tap(r.get_center())


## Under the board frame, or above it when the booster row leaves no room; never over the board.
func _place_booster_nudge() -> void:
	var box: Vector2 = booster_nudge.get_combined_minimum_size()
	booster_nudge.size = box
	var frame_bottom: float = board_frame.position.y + board_frame.size.y
	var y: float = frame_bottom + 6.0
	if y + box.y > hud.booster_bar_top() - 4.0:
		y = board_frame.position.y - box.y - 6.0
	booster_nudge.position = Vector2((size.x - box.x) / 2.0, maxf(y, 0.0))


func _clear_booster_nudge() -> void:
	if booster_nudge != null:
		booster_nudge.visible = false
	_nudge_left = 0.0
	if _nudge_booster != "":
		_nudge_booster = ""
		prompt_hand.stop()


## Every frame: counts the 2 s down, and takes the nudge and its hand away when the step is over (the booster is armed, used or skipped).
func _run_booster_nudge(delta: float) -> void:
	if booster_nudge == null:
		return
	if _nudge_booster != "" and (session == null or session.booster_tutorial_pending() != _nudge_booster or session.armed_hero_booster() == _nudge_booster \
			or _landing_up() or session.board() == null):
		_clear_booster_nudge()
		return
	if _nudge_left > 0.0:
		_nudge_left -= delta
		if _nudge_left <= 0.0:
			booster_nudge.visible = false
		else:
			_place_booster_nudge()


## IR-326: the banner stands at the bottom and may cover the booster row, so the Skip link of a forced booster step sits just above the banner instead (it must stay pressable).
func _move_skip_link_over_banner() -> void:
	if skip_link == null or not skip_link.visible or prompt_bubble == null or not prompt_bubble.visible:
		return
	skip_link.position.y = prompt_bubble.position.y - skip_link.size.y - 6.0


## The cells of the demonstrated move in view pixels (target cells, pointer cells, the Peach Toss pop-up and its arrows): the banner never covers these (IR-326).
func _move_rects(target: Dictionary) -> Array[Rect2]:
	var out: Array[Rect2] = []
	for c in target.get("cells", []):
		out.append(_cell_rect(c))
	for c in _ptr.get("cells", []):
		out.append(_cell_rect(c))
	if popups != null and popups.line_popup != null and popups.line_popup.is_visible_in_tree():
		out.append(popups.line_popup.get_global_rect())
		for line in popups.line_buttons:
			out.append((popups.line_buttons[line] as Control).get_global_rect())
	return out
