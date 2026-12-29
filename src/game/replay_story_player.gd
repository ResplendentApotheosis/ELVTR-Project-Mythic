# A StoryPlayer for replays (Journal, Settings): plays the same panels but never marks a beat seen and always allows Skip (IR-310, IR-307).
# It only overrides the two small functions of StoryPlayer that touch the save; nothing else changes.
# Check: run tests/screens/test_journal_ir310.gd with -gselect=test_journal_ir310.
class_name ReplayStoryPlayer
extends StoryPlayer


func _close() -> void:
	_open = false


func skip_available() -> bool:
	return true
