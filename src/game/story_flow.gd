# The order of screens after Play and after a win (IR-234 to IR-239), as plain logic with an event list.
# After a win (IR-320 to IR-323): finale, "Level won!" popup (no scene), then the player taps "Next level" (level 50: "Thank you, come back soon!") and only then every due scene plays in beat order.
# Key scenes (7, 17, 25, 30) have no Skip and count as seen only when they end. An unseen scene of an earlier win replays at the next Play (OQ-367 c).
# Check: tests/story/test_story_flow_order_ir234.gd and test_story_flow_quit_ir238_239.gd.
class_name StoryFlow
extends RefCounted

var _save: SaveService
var _events: Array[String] = []
var _scene: StoryPlayer = null
var _then: String = ""          # what happens when the open scene closes: "play" (Play catch-up), or ""
var _level: int = 0             # the level being played (or just won)
var _won: bool = false          # win() ran and no new Play has started since
var _choice_open: bool = false


func _init(save: SaveService) -> void:
	_save = save


func events() -> Array[String]:
	return _events


func clear_events() -> void:
	_events.clear()


func scene() -> StoryPlayer:
	return _scene


func popup_title() -> String:
	return "Level won!" if _won else ""


func scene_skip_visible() -> bool:
	return _scene != null and _scene.skip_available()


func booster_choice_open() -> bool:
	return _choice_open


# ---------------------------------------------------------------- Play and Next level

## Play for the save's next level. A won but unseen key scene of an earlier level (level 25) plays first.
func press_play() -> bool:
	var level: int = _save.next_level()
	if _scene != null or not _save.can_start(level):
		return false
	_level = level
	_won = false
	_choice_open = false
	if _start_catch_up():
		return true
	_play_main()
	return true


## OQ-367 (c): the lowest unseen beat whose win is below the level about to be played opens first. True when one opened.
func _start_catch_up() -> bool:
	var beat: int = catch_up_beat(_save, _level)
	return beat > 0 and _start_scene(beat, "play")


## The lowest unseen beat (not the level 1 comic) whose win is below `level`, or 0.
static func catch_up_beat(save: SaveService, level: int) -> int:
	for beat in MetaRules.STORY_BEAT_LEVELS:
		if beat != 1 and int(MetaRules.STORY_AFTER_WIN_OF.get(beat, 999)) < level and save.should_play_story_beat(beat):
			return beat
	return 0


## Next level on the result screen: ignored while a scene is open.
func press_next_level() -> bool:
	if not next_level_enabled():
		return false
	_events.append("next_level_pressed")
	return press_play()


## IR-323: level 50 has no Next level; its popup carries "Thank you, come back soon!" while scene 50 is still to come.
func see_the_ending_available() -> bool:
	return _won and _level >= MetaRules.LAST_LEVEL and _scene == null and _save.should_play_story_beat(MetaRules.LAST_LEVEL)


## "Thank you, come back soon!" pressed: starts the level 50 scene; the celebration follows when it closes.
func press_see_the_ending() -> bool:
	if not see_the_ending_available():
		return false
	_events.append("see_the_ending_pressed")
	return _start_scene(MetaRules.LAST_LEVEL, "")


func next_level_available() -> bool:
	return not (_won and _level >= MetaRules.LAST_LEVEL)


func next_level_enabled() -> bool:
	return _scene == null and next_level_available()


func home_button_enabled() -> bool:
	return not (_scene != null and _scene.level() == MetaRules.LAST_LEVEL)


func press_home() -> void:
	_events.append("home_shown")


func confirm_booster_choice() -> bool:
	if not _choice_open:
		return false
	_choice_open = false
	return _show_board()


# ---------------------------------------------------------------- how a level ends

func win() -> void:
	_ensure_attempt()
	_save.end_attempt("win")
	_won = true
	_events.append("finale_done")
	_events.append("popup_shown")


func fail() -> void:
	_save.end_attempt("fail")
	_events.append("fail_screen_shown")


func quit_level() -> void:
	_save.end_attempt("quit")
	_scene = null   # dropped, never closed: a key beat stays unseen (IR-238)
	_choice_open = false


func cancel_level() -> void:
	_save.cancel_attempt()
	_scene = null
	_choice_open = false


# ---------------------------------------------------------------- scenes

func tap() -> void:
	if _scene != null:
		_scene.tap()
		_check_closed()


func skip() -> void:
	if _scene != null:
		_scene.skip()
		_check_closed()


## Opens beat `beat` from page 1. A non-key beat is marked seen now; a key one is marked when it ends.
func _start_scene(beat: int, then: String) -> bool:
	var player: StoryPlayer = StoryPlayer.new(beat, _save)
	if not player.is_open():
		return false
	_scene = player
	_then = then
	_events.append("scene_started:%d" % beat)
	if not player.is_key_first_view():
		_save.mark_story_beat_seen(beat)
	return true


func _check_closed() -> void:
	if _scene == null or _scene.is_open():
		return
	var beat: int = _scene.level()
	_scene = null
	_events.append("scene_closed:%d" % beat)
	if beat == MetaRules.LAST_LEVEL and StoryScene.celebration_after(beat):
		_events.append("celebration_shown")
	var then: String = _then
	_then = ""
	if then == "play":
		if not _start_catch_up():
			_play_main()


# ---------------------------------------------------------------- the steps of Play

func _play_main() -> void:
	_choice_step()


func _choice_step() -> void:
	if _level >= MetaRules.PRE_BOOSTER_LEVEL:
		_choice_open = true
		_events.append("booster_choice_shown:%d" % _level)
	else:
		_show_board()


func _show_board() -> bool:
	if not bool(_save.start_attempt(_level).get("ok", false)):
		return false
	_events.append("board_shown:%d" % _level)
	return true


## win() on a board that was never opened (a test shortcut): open the attempt without events.
func _ensure_attempt() -> void:
	if _level <= 0:
		_level = _save.next_level()
	_choice_open = false
	_save.start_attempt(_level)
