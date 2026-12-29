# Prints the visible controls (name, position, size, text) of the landing page and each page opened from it, for a phone-shaped view.
# A headless run draws no pixels, so this is the "picture" of the layout. Run: godot --headless --path . -s res://tools/screens/dump_screens.gd -- 390x844
# Check: the landing page lists PlayButton and BottomRow with four buttons, and no line is outside the view.
extends SceneTree

const SIZES: Dictionary = {"390x844": Vector2(1080, 2338), "360x800": Vector2(1080, 2400), "820x1180": Vector2(1334, 1920)}


func _initialize() -> void:
	var key: String = "390x844"
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() > 0 and SIZES.has(args[0]):
		key = args[0]
	var path: String = "user://zf_dump_save.json"
	var s: SaveService = SaveService.new(path, func() -> int: return int(Time.get_unix_time_from_system()))
	s.debug_set({"seen_beats": [1, 7, 15], "next_level": 7, "lives": 4, "coins": 420, "fragments_rat": 3})
	var scene: Control = (load("res://scenes/greybox/greybox.tscn") as PackedScene).instantiate() as Control
	scene.set("save_path", path)
	root.add_child(scene)
	await process_frame
	scene.set("save", SaveService.new(path, Callable(scene, "_now")))
	scene.call("set_view_size", SIZES[key])
	scene.call("show_home")
	await process_frame
	await process_frame
	print("=== home (%s, view %s)" % [key, SIZES[key]])
	_dump(scene.get("home_view") as Control)
	for name in ["journal", "guardians", "how_to_play", "settings", "credits", "ai_use"]:
		if name in ["credits", "ai_use"]:
			scene.call("show_screen", "settings")
		scene.call("show_screen", name)
		await process_frame
		await process_frame
		print("=== %s" % name)
		_dump(scene.get("screens") as Control)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	quit()


func _dump(node: Node, depth: int = 0) -> void:
	for c in node.get_children():
		if c is Control and (c as Control).is_visible_in_tree():
			var ctl: Control = c
			var text: String = ""
			if c is Label or c is BaseButton:
				text = String(c.get("text"))
			if text != "" or c is BaseButton or depth < 3:
				print("%s%s  pos=%s size=%s %s" % ["  ".repeat(depth), c.name, ctl.global_position.round(), ctl.size.round(), text.replace("\n", " / ")])
		_dump(c, depth + 1)
