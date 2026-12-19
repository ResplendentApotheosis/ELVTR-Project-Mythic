# GUT tests for the project's screen setup: 1080 x 1920 portrait, scaled with canvas_items, extra room allowed (expand).
# Check: run the GUT suite. Needs the display settings in project.godot (godot-engineer).
extends GutTest


func test_viewport_is_1080_by_1920() -> void:
	assert_eq(int(ProjectSettings.get_setting("display/window/size/viewport_width")), 1080)
	assert_eq(int(ProjectSettings.get_setting("display/window/size/viewport_height")), 1920)


func test_stretch_mode_is_canvas_items() -> void:
	assert_eq(String(ProjectSettings.get_setting("display/window/stretch/mode")), "canvas_items")


func test_stretch_aspect_is_expand() -> void:
	assert_eq(String(ProjectSettings.get_setting("display/window/stretch/aspect")), "expand")


func test_orientation_is_portrait() -> void:
	assert_eq(int(ProjectSettings.get_setting("display/window/handheld/orientation")), 1)
