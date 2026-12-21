# GUT tests for IR-135 (RETIRES IR-126): every hint shows only the pointer. No hero bubble, no hero picture, no words on the idle hint,
# the teaching-swap hint or the tap hint. Tutorial prompts (IR-123, IR-124) are not hints and still show their bubble.
# API (tests/API_CONTRACT.md section 41.1): IdleHint no longer picks or exposes a line. `current_line()` is removed, or if kept it
# always returns {}. `set_level`, `set_prompts_path`, `set_prompt_showing` may stay or go. The clock itself is IR-110, unchanged.
# Scene part: GreyboxScene.prompt_bubble stays hidden (and has no speaker) while only the idle hint hand shows.
# Check: run the GUT suite on res://tests/game and res://tests/greybox.
extends GutTest

const NA := preload("res://tests/helpers/new_api.gd")
const TA := preload("res://tests/helpers/tutorial_api.gd")
const BoardBuilder := preload("res://tests/helpers/board_builder.gd")
const PATH: String = "res://src/game/idle_hint.gd"
const SCENE: String = "res://scenes/greybox/greybox.tscn"
const REAL_SAVE: String = "user://greybox_save.json"

var _scratch: Array[String] = []
var _backup: Dictionary = {}


func before_all() -> void:
	for suffix in ["", ".tmp", ".bak"]:
		var f: String = REAL_SAVE + suffix
		if FileAccess.file_exists(f):
			_backup[f] = FileAccess.get_file_as_bytes(f)


func after_all() -> void:
	for suffix in ["", ".tmp", ".bak"]:
		var f: String = REAL_SAVE + suffix
		if _backup.has(f):
			var h: FileAccess = FileAccess.open(f, FileAccess.WRITE)
			h.store_buffer(_backup[f])
			h.close()
		elif FileAccess.file_exists(f):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(f))


func after_each() -> void:
	for p in _scratch:
		for f in [p, p + ".tmp", p + ".bak"]:
			if FileAccess.file_exists(f):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	_scratch = []


func _hint() -> Object:
	var h: Object = NA.make(self, PATH)
	if h != null:
		h.call("set_playing", true)
	return h


func _source(path: String) -> String:
	var f: FileAccess = FileAccess.open(path, FileAccess.READ)
	if f == null:
		fail_test("cannot read " + path)
		return ""
	return f.get_as_text()


# ---------------------------------------------------------------- the clock still shows the hand (IR-110), without a line

func test_IR135_four_showings_show_the_hand_and_never_a_line() -> void:
	var h: Object = _hint()
	if h == null:
		return
	for n in range(4):
		h.call("tick", 5.0)
		assert_true(bool(h.call("is_showing")), "showing %d: the hand shows at 5 s" % n)
		if h.has_method("current_line"):
			assert_eq(h.call("current_line"), {}, "showing %d: no hero line" % n)
		h.call("touch")


func test_IR135_the_5_second_clock_and_reset_are_unchanged() -> void:
	var h: Object = _hint()
	if h == null:
		return
	h.call("tick", 4.9)
	assert_false(bool(h.call("is_showing")))
	h.call("tick", 0.1)
	assert_true(bool(h.call("is_showing")))
	h.call("move_made")
	assert_false(bool(h.call("is_showing")), "a move hides it at once")
	h.call("tick", 4.9)
	assert_false(bool(h.call("is_showing")))


func test_IR135_a_tutorial_prompt_on_screen_is_not_a_hint_the_hand_still_follows_ir110() -> void:
	var h: Object = _hint()
	if h == null:
		return
	if h.has_method("set_prompt_showing"):
		h.call("set_prompt_showing", true)
	h.call("tick", 5.0)
	assert_true(bool(h.call("is_showing")), "the hand follows IR-110 as before")
	if h.has_method("current_line"):
		assert_eq(h.call("current_line"), {})


# ---------------------------------------------------------------- no code path shows the idle_hints strings

func test_IR135_the_idle_hints_stay_in_the_data_file_unchanged() -> void:
	assert_eq(TutorialPrompts.idle_hints(), TA.IDLE as Array, "data/tutorial/prompts.json still holds the three lines")
	assert_eq(TutorialPrompts.check_file(TutorialPrompts.PATH), [] as Array[String], "IR-123 build-time checks still pass")


func test_IR135_the_hint_clock_does_not_read_the_idle_hints() -> void:
	var src: String = _source(PATH)
	assert_false(src.contains("idle_hints"), "IdleHint must not read idle_hints")
	assert_false(src.contains("TutorialPrompts"), "IdleHint must not read the prompts file at all")


func test_IR135_the_scene_does_not_show_an_idle_line() -> void:
	var src: String = _source("res://scenes/greybox/greybox.gd")
	assert_false(src.contains("idle.current_line"), "the scene must not ask the idle hint for a line")
	assert_false(src.contains("\"idle:%d\""), "no idle bubble key")


func test_IR135_no_other_source_shows_the_idle_hints() -> void:
	for path in ["res://scenes/greybox/greybox_home_view.gd", "res://scenes/greybox/prompt_bubble.gd", "res://src/game/hint_finder.gd"]:
		assert_false(_source(path).contains("idle_hints"), path)


# ---------------------------------------------------------------- the other hints: pointer only (IR-111)

func test_IR135_tap_hint_and_teaching_swap_carry_only_cells() -> void:
	var board: BoardModel = BoardBuilder.blank()
	board.palette = BoardBuilder.spread_palette()
	BoardBuilder.put(board, "R", [[0, 0], [1, 0], [2, 1]])
	var swap: Dictionary = HintFinder.find(board, {})
	assert_eq(swap.get("kind", ""), "swap")
	var tap_board: BoardModel = BoardBuilder.blank()
	tap_board.palette = BoardBuilder.spread_palette()
	BoardBuilder.put(tap_board, "RF", [[4, 4]])
	var tap: Dictionary = HintFinder.find(tap_board, {"tutorial": {"teach": "tap_special", "hint_cells": [[4, 4]]}})
	assert_eq(tap.get("kind", ""), "tap")
	for found in [swap, tap]:
		for k in found.keys():
			assert_true(["kind", "cells"].has(String(k)), "a hint carries only kind and cells, got key %s" % k)


# ---------------------------------------------------------------- the scene: hand only, no bubble

func _scene() -> Control:
	var scene: Control = (load(SCENE) as PackedScene).instantiate() as Control
	add_child_autofree(scene)
	return scene


func _play_level(scene: Control, level: int, seen: Array) -> void:
	var path: String = "user://zf_ir135_%d_%d.json" % [Time.get_ticks_usec(), _scratch.size()]
	_scratch.append(path)
	var s: SaveService = SaveService.new(path, Callable(scene, "_now"))
	s.debug_set({"next_level": level, "seen_beats": seen})
	scene.save = s
	scene.session = LevelSession.new(LevelLoader.level_path(level), s)
	scene.call("show_home")
	var play: Node = (scene.get("home_view") as Node).find_child("PlayButton", true, false)
	(play as Button).pressed.emit()


func test_IR135_scene_level_9_idle_hand_shows_with_no_bubble_at_every_showing() -> void:
	var scene: Control = _scene()
	_play_level(scene, 9, [1, 4])
	await get_tree().process_frame
	await get_tree().process_frame
	var bubble: PromptBubble = scene.get("prompt_bubble") as PromptBubble
	var idle: IdleHint = scene.get("idle") as IdleHint
	for n in range(4):
		idle.tick(5.0)
		scene.call("_process", 0.0)
		assert_true(idle.is_showing(), "showing %d: the hint hand shows" % n)
		assert_false(bubble.visible, "showing %d: no hero bubble" % n)
		assert_eq(bubble.speaker(), "", "showing %d: no hero" % n)
		idle.touch()
		scene.call("_process", 0.0)


func test_IR135_scene_level_3_prompt_still_shows_then_the_idle_hand_has_no_bubble() -> void:
	var scene: Control = _scene()
	_play_level(scene, 3, [1])
	await get_tree().process_frame
	await get_tree().process_frame
	var bubble: PromptBubble = scene.get("prompt_bubble") as PromptBubble
	var session: LevelSession = scene.get("session") as LevelSession
	assert_eq(String(session.tutorial_prompt_showing().get("id", "")), "3.start", "the 3.start prompt shows")
	assert_true(bubble.visible, "the prompt bubble is not a hint and still shows")
	assert_eq(bubble.speaker(), "Red Panda")
	session.dismiss_tutorial_prompt()
	await get_tree().process_frame
	var idle: IdleHint = scene.get("idle") as IdleHint
	idle.touch()
	idle.tick(5.0)
	scene.call("_process", 0.0)
	assert_true(idle.is_showing(), "the hand shows after 5 s idle")
	assert_false(bubble.visible, "no bubble on the hint")
	assert_eq(bubble.speaker(), "")
