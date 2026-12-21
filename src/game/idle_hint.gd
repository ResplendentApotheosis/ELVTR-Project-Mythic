# The idle-hint clock (IR-110): after 5 s with no move or touch the hand shows. Driven by tick(delta), so a test can
# use a fake clock. The scene calls the setters; it never runs rules. Check: GUT suite, res://tests/game (test_idle_hint_ir110.gd).
class_name IdleHint
extends RefCounted

const IDLE_SECONDS: float = 5.0

var _idle: float = 0.0
var _playing: bool = false
var _blocked: bool = false
var _available: bool = true
var _showing: bool = false
var _shown_count: int = 0
var _level: int = 0                 # IR-126: which level's heroes speak (0 = unknown = Kancil)
var _prompts_path: String = ""      # "" = the shipped data/tutorial/prompts.json
var _prompt_showing: bool = false   # a tutorial bubble is on screen: the hand shows, the line does not
var _line: Dictionary = {}          # the line chosen when the hand last appeared


## false while a move resolves, the finale or the result runs. Going back to true restarts the clock at 0.
func set_playing(v: bool) -> void:
	if v and not _playing:
		_idle = 0.0
	_playing = v
	_refresh()


## true while a pop-up, story scene or armed booster is open. Going back to false restarts the clock at 0.
func set_blocked(v: bool) -> void:
	if not v and _blocked:
		_idle = 0.0
	_blocked = v
	_refresh()


## false when there is no legal swap to point at.
func set_hint_available(v: bool) -> void:
	_available = v
	_refresh()


func tick(delta: float) -> void:
	if _playing and not _blocked:
		_idle += delta
	_refresh()


func touch() -> void:
	_idle = 0.0
	_refresh()


func move_made() -> void:
	touch()


func is_showing() -> bool:
	return _showing


func shown_count() -> int:
	return _shown_count


func _refresh() -> void:
	var should: bool = _playing and not _blocked and _available and _idle >= IDLE_SECONDS
	if should and not _showing:
		_shown_count += 1
		_line = _pick_line(_shown_count - 1)
	_showing = should
	if not should:
		_line = {}


# ---------------------------------------------------------------- the hero's line (IR-126)

func set_level(level: int) -> void:
	_level = level


func set_prompts_path(path: String) -> void:
	_prompts_path = path


func set_prompt_showing(v: bool) -> void:
	_prompt_showing = v


## {"speaker", "text"} while the hand shows with a line, else {}. No line while a tutorial bubble is on screen.
func current_line() -> Dictionary:
	if not _showing or _prompt_showing:
		return {}
	return _line.duplicate()


## The n-th showing (from 0): the text is idle_hints[n mod 3]; the speaker rotates through the level's distinct speakers in file order.
func _pick_line(n: int) -> Dictionary:
	var texts: Array[String] = TutorialPrompts.idle_hints(_prompts_path)
	if texts.is_empty():
		return {}
	var speakers: Array[String] = []
	for m in TutorialPrompts.moments(_level, _prompts_path):
		var who: String = String(TutorialPrompts.prompt(_level, m, _prompts_path).get("speaker", ""))
		if who != "" and not speakers.has(who):
			speakers.append(who)
	var speaker: String = "Kancil" if speakers.is_empty() else speakers[n % speakers.size()]
	return {"speaker": speaker, "text": texts[n % texts.size()]}
