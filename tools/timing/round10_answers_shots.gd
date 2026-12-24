# Saves real-screen pictures (throwaway save, never the real one) for the round 10 answers: "tail23" = the level 23 tutorial prompt,
# "peach29" = the level 29 prompts and the pop-up with its four arrows (step 1, 2 and 3), "crane11" = a Crane flight on level 11.
# Usage: "$GODOT_BIN" --path . --resolution 540x960 -s res://tools/timing/round10_answers_shots.gd -- tail23|peach29|crane11 [tag]
# Check: prints "DONE" and writes screenshots/2026-12-24/r10a_<name>_<tag>.png (also prints the prompt text and the pop-up rectangle).
extends SceneTree

const SAVE: String = "user://zf_round10_answers.json"
var _scene: Control = null
var _name: String = "tail23"
var _tag: String = "540x960"


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() > 0:
		_name = args[0]
	if args.size() > 1:
		_tag = args[1]
	_run()


func _frames(n: int) -> void:
	for i in range(n):
		await process_frame


func _shot(label: String) -> void:
	var img: Image = root.get_texture().get_image()
	var out: String = ProjectSettings.globalize_path("res://screenshots/2026-12-24/r10a_%s_%s_%s.png" % [_name, label, _tag])
	DirAccess.make_dir_recursive_absolute(out.get_base_dir())
	img.save_png(out)
	print("saved ", out, " size ", img.get_size())


func _open(level: int, earlier: Array) -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	_scene = (load("res://scenes/greybox/greybox.tscn") as PackedScene).instantiate() as Control
	_scene.set("save_path", SAVE)
	root.add_child(_scene)
	await _frames(6)
	var beats: Array = []
	for i in range(1, 61):
		beats.append(i)
	(_scene.get("save") as SaveService).cancel_attempt()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	var save: SaveService = SaveService.new(SAVE, Callable(_scene, "_now"))
	var uses: Dictionary = {}
	for b in earlier:
		uses[b] = 2
	save.debug_set({"next_level": level, "coins": 1000, "lives": 5, "seen_beats": beats, "hero_unlocked": earlier, "booster_uses": uses,
		"booster_tutorial_done": earlier, "tutorial_seen": []})
	_scene.set("save", save)
	_scene.call("_open_level", "res://levels/level_%03d.json" % level, false)
	await _frames(40)
	var guard: int = 0
	while _scene.get("_story") != null and guard < 6:
		_scene.call("_on_story_skip")
		guard += 1
		await _frames(10)
	if bool(_scene.get("_choosing")):
		_scene.set("_pre_selected", [])
		_scene.call("_on_pre_start")
	await _frames(40)


func _run() -> void:
	match _name:
		"tail23":
			await _open(23, ["hoof_tap"])
			var session: LevelSession = _scene.get("session")
			print("prompt showing: ", session.tutorial_prompt_showing().get("text", "<none>"))
			await _frames(30)
			_shot("prompt")
		"peach29":
			await _open(29, ["hoof_tap", "tail_slam"])
			var session: LevelSession = _scene.get("session")
			await _frames(30)
			print("step 1: ", session.tutorial_prompt_showing().get("text", "<none>"))
			_shot("step1")
			session.dismiss_tutorial_prompt()   # a touch on the button dismisses the bubble
			session.arm_hero_booster("peach_toss")
			await _frames(30)
			print("step 2: ", session.tutorial_prompt_showing().get("text", "<none>"))
			_shot("step2")
			session.use_hero_booster(Vector2i(4, 4))
			_scene.call("_show_line_popup")
			await _frames(30)
			print("step 3: ", session.tutorial_prompt_showing().get("text", "<none>"))
			var popup: Control = (_scene.get("popups") as Object).get("line_popup") as Control
			print("pop-up rect ", popup.get_global_rect(), " view ", (_scene.get("size") as Vector2))
			_shot("step3")
		"crane11":
			await _open(11, ["hoof_tap"])
			var session: LevelSession = _scene.get("session")
			var board: BoardModel = session.board()
			board.auto_shuffle = false
			board.set_piece(4, 6, "crane", "R")
			(_scene.get("board_grid") as GreyboxBoardView).sync_to_board()
			await _frames(10)
			_shot("0")
			var queue: AnimationQueue = _scene.get("queue")
			_scene.call("_do", {"action": "tap", "cell": Vector2i(4, 6)})
			var n: int = 0
			while n < 150:
				await process_frame
				n += 1
				if n % 8 == 0 and n / 8 <= 9:
					_shot(str(n / 8))
				if not queue.is_playing() and n > 8:
					break
			print("crane flight frames ", n)
	print("DONE")
	quit(0)
