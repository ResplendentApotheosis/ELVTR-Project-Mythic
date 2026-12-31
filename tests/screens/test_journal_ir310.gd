# CHANGED 31 Dec 2026 (IR-373): a locked row reads "Level N", not "Reach Level N". The layout rules are in test_journal_ir373.gd.
# GUT tests for IR-310 (28 Dec 2026): the Journal lists the opening story, then every story scene in level order grouped by chapter; a seen scene shows its name,
# its level and Replay; an unseen one shows "???" and "Reach Level N"; a replay plays the same panels and changes no progress.
# Logic: JournalModel (src/game/journal_model.gd): entries(save), replay_player(beat, save). Scene: JournalView with rows JournalRow_<beat> (tests/API_CONTRACT_b.md C3).
# OQ-372 defaults: (b) the list is exactly the beat files that exist and play (MetaRules.STORY_BEAT_LEVELS, so no level 4 row), (c) N = the beat's own number.
# Check: run this file with -gselect=test_journal_ir310.
extends "res://tests/helpers/screen_base.gd"

const JM: String = "res://src/game/journal_model.gd"


func _save(values: Dictionary) -> SaveService:
	return make_save(values)


func _entries(s: SaveService) -> Array:
	var v: Variant = static_call(JM, "entries", [s])
	return v if v is Array else []


func _entry(entries: Array, beat: int) -> Dictionary:
	for e in entries:
		if int((e as Dictionary).get("beat", 0)) == beat:
			return e
	return {}


func test_IR310_1_seen_scenes_show_replay_and_unseen_ones_show_question_marks() -> void:
	var entries: Array = _entries(_save({"seen_beats": [1, 7]}))
	var opening: Dictionary = _entry(entries, 1)
	assert_eq(String(opening.get("button", "")), "Replay", "the opening story can be replayed once seen")
	var seven: Dictionary = _entry(entries, 7)
	assert_eq(String(seven.get("button", "")), "Replay")
	assert_ne(String(seven.get("title", "")), "???", "a seen scene shows its name")
	assert_ne(String(seven.get("title", "")), "", "the name is not empty")
	assert_eq(int(seven.get("level", 0)), 7, "it shows the level it came from")
	var fifteen: Dictionary = _entry(entries, 15)
	assert_eq(String(fifteen.get("title", "")), "???")
	assert_eq(String(fifteen.get("button", "")), "Level 15", "IR-373: no Reach; the beat's own number")
	assert_eq(bool(fifteen.get("seen", true)), false)


func test_IR310_3_the_order_and_the_chapters() -> void:
	var entries: Array = _entries(_save({"seen_beats": [1]}))
	var beats: Array = []
	for e in entries:
		beats.append(int((e as Dictionary).get("beat", 0)))
	var want: Array = [1]
	for lv in MetaRules.STORY_BEAT_LEVELS:
		if lv != 1:
			want.append(lv)
	want.sort()
	assert_eq(beats, want, "the opening first, then every beat in level order (exactly the beats that play)")
	assert_eq(int(_entry(entries, 25).get("chapter", 0)), 1, "25 is in chapter 1")
	assert_eq(int(_entry(entries, 30).get("chapter", 0)), 2, "30 is in chapter 2")
	assert_eq(int(_entry(entries, 7).get("chapter", 0)), 1)
	assert_eq(int(_entry(entries, 50).get("chapter", 0)), 2)
	var last_chapter: int = 0
	for e in entries:
		var c: int = int((e as Dictionary).get("chapter", 0))
		assert_gte(c, last_chapter, "the list is grouped by chapter, never goes back")
		last_chapter = c


func test_IR310_4_a_new_save_shows_no_scene_name_before_it_is_seen() -> void:
	var entries: Array = _entries(_save({"seen_beats": []}))
	assert_gt(entries.size(), 5)
	for e in entries:
		var d: Dictionary = e
		if int(d.get("beat", 0)) == 1:
			continue
		assert_eq(String(d.get("title", "")), "???", "beat %s: unseen, no name" % d.get("beat"))
		assert_eq(String(d.get("button", "")), "Level %d" % int(d.get("beat", 0)))
	assert_ne(String(_entry(entries, 1).get("button", "x")), "Replay", "nothing can be replayed on a new save")


func test_IR310_2_replay_plays_the_same_panels_in_order_and_changes_no_progress() -> void:
	var s: SaveService = _save({"seen_beats": [1, 7], "next_level": 9, "coins": 321, "lives": 4, "streak": 2})
	var before: Dictionary = {"beats": s.seen_story_beats(), "coins": s.coins(), "lives": s.lives(), "level": s.next_level(), "streak": s.streak()}
	var p: Variant = static_call(JM, "replay_player", [7, s])
	if p == null:
		return
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/story/beat_007.json"))
	var want: Array = []
	for panel in data.panels:
		want.append(String((panel as Dictionary).text))
	var got: Array = []
	var guard: int = 0
	while p.is_open() and guard < 60:
		got.append(p.current_text())
		p.tap()
		guard += 1
	assert_eq(got, want, "the panels play in order")
	assert_eq(s.seen_story_beats(), before.beats, "no beat marked")
	assert_eq(s.coins(), before.coins)
	assert_eq(s.lives(), before.lives)
	assert_eq(s.next_level(), before.level)
	assert_eq(s.streak(), before.streak)
	var again: Variant = static_call(JM, "replay_player", [7, s])
	if again != null:
		assert_true(again.skip_available(), "a replay of a key scene shows Skip as any seen scene does (IR-236)")
		again.skip()
		assert_false(again.is_open())
		assert_eq(s.seen_story_beats(), before.beats, "Skip in a replay marks nothing either")


func test_IR310_scene_the_journal_screen_shows_the_rows() -> void:
	var scene: Control = await open_home({"seen_beats": [1, 7]})
	if not scene_has(scene, "show_screen"):
		return
	scene.call("show_screen", "journal")
	await frames(2)
	var view: Node = scene.find_child("JournalView", true, false)
	assert_not_null(view, "JournalView exists")
	if view == null:
		return
	var row7: Node = find(view, "JournalRow_7")
	var row15: Node = find(view, "JournalRow_15")
	if row7 != null:
		assert_true(all_texts(row7).has("Replay"), "scene 7 has a Replay button")
	if row15 != null:
		var texts: Array[String] = all_texts(row15)
		assert_true(texts.has("???"), "scene 15 shows ???")
		assert_true(texts.has("Level 15"), "and 'Level 15' (IR-373, no Reach)")
		assert_false(texts.has("Replay"), "and no Replay button")
	press(find(view, "BackButton"))
	await frames(2)
	assert_eq(String(scene.call("current_screen")), "home")
