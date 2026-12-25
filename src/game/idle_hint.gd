# The idle-hint clock (IR-110, IR-135): after 5 s with no move or touch the pointer hand shows, with no words. Driven by
# tick(delta), so a test can use a fake clock. The scene calls the setters; it never runs rules. Check: GUT suite, res://tests/game (test_idle_hint_ir110.gd, test_idle_hint_ir135.gd).
class_name IdleHint
extends RefCounted

const IDLE_SECONDS: float = 5.0

var _idle: float = 0.0
var _playing: bool = false
var _blocked: bool = false
var _available: bool = true
var _showing: bool = false
var _shown_count: int = 0
var _prompt_showing: bool = false   # a tutorial bubble is on screen: the hand follows IR-110 either way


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


func set_prompt_showing(v: bool) -> void:
	_prompt_showing = v


func tick(delta: float) -> void:
	if _playing and not _blocked:
		_idle += delta
	_refresh()


func touch() -> void:
	_idle = 0.0
	_refresh()


func move_made() -> void:
	touch()


## Seconds of calm so far (the scene works the hint out a little before it is due, never in the frame a move ends).
func idle_seconds() -> float:
	return _idle


func is_showing() -> bool:
	return _showing


func shown_count() -> int:
	return _shown_count


func _refresh() -> void:
	var should: bool = _playing and not _blocked and _available and _idle >= IDLE_SECONDS
	if should and not _showing:
		_shown_count += 1
	_showing = should
