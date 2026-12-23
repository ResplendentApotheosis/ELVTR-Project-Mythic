# Opens level 23 on the real screen (540 x 960 window, throwaway save), refuses one swap while the Tail Slam step is pending, and saves a picture of the nudge.
# Usage: "$GODOT_BIN" --path . --resolution 540x960 -s res://tools/timing/nudge_shot.gd     Check: prints "NUDGE text=Tap the Tail Slam first!" and "DONE"; the picture is screenshots/2026-12-23/r9_nudge_level23.png.
extends SceneTree

const R9 := preload("res://tests/helpers/round9.gd")
var _scene: Control = null
var _frame: int = 0


func _initialize() -> void:
	_scene = (load("res://scenes/greybox/greybox.tscn") as PackedScene).instantiate() as Control
	_scene.set("save_path", "user://zf_nudge_shot.json")
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://zf_nudge_shot.json"))
	root.add_child(_scene)
	process_frame.connect(_tick)


func _tick() -> void:
	_frame += 1
	if _frame == 3:
		var beats: Array = []
		for i in range(1, 51):
			beats.append(i)
		var data: Dictionary = {"next_level": 23, "seen_beats": beats, "tutorial_seen": [], "coins": 1000, "lives": 5}
		data.merge(R9.earlier_boosters(23), true)
		(_scene.get("save") as SaveService).debug_set(data)
		_scene.set("session", LevelSession.new(LevelLoader.level_path(23), _scene.get("save")))
		_scene.call("show_home")
		((_scene.get("home_view") as Node).find_child("PlayButton", true, false) as Button).pressed.emit()
	if _frame == 6 and bool(_scene.get("_choosing")):
		_scene.call("_on_pre_start")
	if _frame == 12:
		_scene.call("_do", {"action": "swap", "from": Vector2i(3, 3), "to": Vector2i(4, 3)})
	if _frame == 40:
		print("NUDGE text=", _scene.call("booster_nudge_text"), " left=", _scene.call("booster_nudge_left"))
		root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://screenshots/2026-12-23/r9_nudge_level23.png"))
		print("DONE")
		quit(0)
