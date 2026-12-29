# The landing page's texts (IR-306), as pure functions of a SaveService: the heart pill, the Play button, the chapter line, the bottom row.
# The scene (scenes/greybox/greybox_home_view.gd) only draws what this says.
# Check: run tests/screens/test_landing_ir306.gd with -gselect=test_landing_ir306.
class_name LandingModel
extends RefCounted


## "4 / 5 13:03" while lives are below 5 and no unlimited lives run; "5 / 5" (no timer) otherwise.
static func pill_text(save: SaveService) -> String:
	var text: String = "%d / %d" % [save.lives(), MetaRules.MAX_LIVES]
	if HomeScreen.show_countdown(save):
		var left: int = save.seconds_to_next_life()
		text += " %02d:%02d" % [left / 60, left % 60]
	return text


## "Play Level 7", or "All levels won" once level 50 is won (OQ-374 a).
static func play_text(save: SaveService) -> String:
	if save.next_level() > MetaRules.LAST_LEVEL:
		return "All levels won"
	return "Play Level %d" % save.next_level()


static func play_enabled(save: SaveService) -> bool:
	return save.next_level() <= MetaRules.LAST_LEVEL


## Levels 1 to 25 are chapter 1; 26 to 50 are chapter 2.
static func chapter_text(save: SaveService) -> String:
	return "Chapter 1" if save.next_level() <= 25 else "Chapter 2"


static func bottom_buttons() -> Array:
	return ["Journal", "Guardians", "How to play", "Settings"]
