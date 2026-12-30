# Holds the six full-screen pages opened from the landing page (Journal, Guardians, How to play, Settings, Credits, AI use) and shows one at a time.
# Back from Credits and AI use returns to Settings; from the others it closes the pages and the scene shows the landing page again. Writes nothing to the save.
# Check: tests/screens/test_screen_reach_ir317.gd; in the game press Journal, Guardians, How to play or Settings on the landing page.
class_name GreyboxScreens
extends Control

signal closed                       # the last page was left: the landing page shows again
signal replay_requested(beat: int)  # play this beat as a replay (Journal rows, and 1 from Settings)
signal new_game_confirmed

const PARENTS: Dictionary = {"credits": "settings", "ai_use": "settings"}

var save_getter: Callable = Callable()   # returns the scene's current SaveService (the scene may swap it, so it is read at each open)
var _views: Dictionary = {}              # screen name -> its view
var _current: String = ""


func _ready() -> void:
	name = "Screens"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_add("journal", JournalView.new())
	_add("guardians", GuardiansView.new())
	_add("how_to_play", HowToPlayView.new())
	var settings: SettingsView = SettingsView.new()
	_add("settings", settings)
	_add("credits", TextScreenView.new("CreditsView", "res://data/ui/credits.json", "CreditsText"))
	_add("ai_use", TextScreenView.new("AiUseView", "res://data/ui/ai_use.json", "AiUseText"))
	(_views.journal as JournalView).replay_requested.connect(func(beat: int) -> void: replay_requested.emit(beat))
	settings.replay_opening_requested.connect(func() -> void: replay_requested.emit(1))
	settings.credits_requested.connect(open.bind("credits"))
	settings.ai_use_requested.connect(open.bind("ai_use"))
	settings.start_over_confirmed.connect(func() -> void: new_game_confirmed.emit())
	visible = false


func _add(screen: String, view: ScreenView) -> void:
	view.visible = false
	view.back_pressed.connect(_back.bind(screen))
	add_child(view)
	_views[screen] = view


## Shows page `screen` (hides any other). An unknown name does nothing.
func open(screen: String) -> void:
	if not _views.has(screen):
		return
	for key in _views:
		(_views[key] as Control).visible = key == screen
	_current = screen
	visible = true
	if save_getter.is_valid():
		(_views[screen] as ScreenView).refresh(save_getter.call() as SaveService)


## IR-342: hides or disables Start over while a level is in play.
func set_level_playing(playing: bool) -> void:
	(_views.settings as SettingsView).set_level_playing(playing)


## IR-342: closes the Start over box without resetting (a rotation).
func keep_progress() -> void:
	(_views.settings as SettingsView).close_start_over()


## Hides every page without telling the scene (used when the scene goes home or into a level by itself).
func close_all() -> void:
	for key in _views:
		(_views[key] as Control).visible = false
	_current = ""
	visible = false


## The open page's name, or "" when none.
func current() -> String:
	return _current


func is_open() -> bool:
	return _current != ""


func _back(screen: String) -> void:
	if PARENTS.has(screen):
		open(String(PARENTS[screen]))
		return
	close_all()
	closed.emit()
