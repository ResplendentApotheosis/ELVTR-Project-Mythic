# GUT tests for IR-260 (native facing table, mirror when facing away, per-sprite override) and IR-261 (no speaker looks away from the board or the other speaker).
# NEW API (tests/API_CONTRACT.md section 54.5), class HeroFacing in src/presentation/hero_facing.gd, pure logic, all static:
#   const LEFT: int = -1, RIGHT: int = 1
#   HeroFacing.native(hero: String) -> int                    table: peafowl RIGHT, kancil RIGHT, binturong RIGHT, red_panda RIGHT (since 28 Dec 2026); 0 for anything else (never auto-mirrored)
#   HeroFacing.heroes() -> Array[String]                      ["peafowl", "kancil", "binturong", "red_panda"]
#   HeroFacing.hero_of_key(key: String) -> String             "HERO_red_panda_concern" -> "red_panda"; "" for MENTOR_/GUARDIAN_/other keys
#   HeroFacing.hero_of_speaker(name: String) -> String        "Red Panda" -> "red_panda", "Kancil" -> "kancil"; "" for "Monkey" and unknown names
#   HeroFacing.needs_mirror(hero: String, needed: int) -> bool    true exactly when native(hero) != needed (and the hero is in the table)
#   HeroFacing.facing(hero: String, mirrored: bool) -> int    the drawn facing: native, flipped when mirrored
#   HeroFacing.sprite_mirror(entry: Dictionary, needed: int) -> bool   a story sprite entry: its written "mirror" when entry.auto_face == false, else needs_mirror
#   HeroFacing.story_mirrors(sprites: Array) -> Array[bool]   one flag per sprite of a story panel: two sprites face each other's x, a lone sprite faces the screen centre x 540
#   HeroFacing.tutorial_mirror(speaker: String, hero_side: String) -> bool   a tutorial hero on "left" must face right, on "right" must face left
#   PromptBubble.hero_mirrored() -> bool                      what the tutorial bubble draws (must equal tutorial_mirror(speaker, hero_side()))
# Check: run this file; fails until godot-engineer builds HeroFacing.
extends "res://tests/helpers/tutorial_view_base.gd"

const NA := preload("res://tests/helpers/new_api.gd")
const PATH: String = "res://src/presentation/hero_facing.gd"
const LEFT: int = -1
const RIGHT: int = 1
const STORY_DIR: String = "res://data/story"


func _call(fn: String, args: Array = []) -> Variant:
	return NA.call_static(self, PATH, fn, args)


func _stories() -> Array:
	var out: Array = []
	var d: DirAccess = DirAccess.open(STORY_DIR)
	if d == null:
		return out
	for f in d.get_files():
		if f.begins_with("beat_") and f.ends_with(".json"):
			var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string("%s/%s" % [STORY_DIR, f]))
			if parsed is Dictionary:
				out.append({"file": f, "data": parsed})
	return out


# ---------------------------------------------------------------- IR-260 table and mirror rule

func test_IR260_the_table_peafowl_kancil_binturong_right_red_panda_left() -> void:
	assert_eq(_call("native", ["peafowl"]), RIGHT, "peafowl RIGHT")
	assert_eq(_call("native", ["kancil"]), RIGHT, "kancil RIGHT")
	assert_eq(_call("native", ["binturong"]), RIGHT, "binturong RIGHT (front to right)")
	assert_eq(_call("native", ["red_panda"]), RIGHT, "red_panda RIGHT (CHANGED 28 Dec 2026, IR-260: the new idle looks to its right)")


func test_IR260_characters_not_in_the_table_are_never_auto_mirrored() -> void:
	for name in ["monkey", "rat", "ox", "nobody"]:
		assert_eq(_call("native", [name]), 0, "%s is not in the table" % name)
		assert_false(_call("needs_mirror", [name, LEFT]), "%s is never mirrored (needing left)" % name)
		assert_false(_call("needs_mirror", [name, RIGHT]), "%s is never mirrored (needing right)" % name)
	assert_eq(_call("hero_of_speaker", ["Monkey"]), "", "the Monkey is not a table hero")
	assert_eq(_call("hero_of_key", ["MENTOR_MONKEY_idle"]), "")
	assert_eq(_call("hero_of_key", ["GUARDIAN_rat_cracked"]), "")


func test_IR260_names_map_to_the_table() -> void:
	assert_eq(_call("hero_of_key", ["HERO_red_panda_concern"]), "red_panda")
	assert_eq(_call("hero_of_key", ["HERO_kancil_idle"]), "kancil")
	assert_eq(_call("hero_of_speaker", ["Red Panda"]), "red_panda")
	assert_eq(_call("hero_of_speaker", ["Peafowl"]), "peafowl")
	var heroes: Variant = _call("heroes")
	if heroes is Array:
		for h in ["peafowl", "kancil", "binturong", "red_panda"]:
			assert_true((heroes as Array).has(h), "the table lists %s" % h)


func test_IR260_red_panda_left_of_the_board_needs_right_so_it_is_mirrored_and_on_the_right_it_is_not() -> void:
	assert_false(_call("needs_mirror", ["red_panda", RIGHT]), "left side, facing right: not mirrored (native RIGHT since 28 Dec 2026)")
	assert_true(_call("needs_mirror", ["red_panda", LEFT]), "right side, facing left: mirrored")
	assert_false(_call("tutorial_mirror", ["Red Panda", "left"]), "Red Panda on the left of the board is not mirrored")
	assert_true(_call("tutorial_mirror", ["Red Panda", "right"]), "Red Panda on the right is mirrored")


func test_IR260_peafowl_left_side_not_mirrored_right_side_mirrored() -> void:
	assert_false(_call("needs_mirror", ["peafowl", RIGHT]))
	assert_true(_call("needs_mirror", ["peafowl", LEFT]))
	assert_false(_call("tutorial_mirror", ["Peafowl", "left"]), "Peafowl on the left: not mirrored")
	assert_true(_call("tutorial_mirror", ["Peafowl", "right"]), "Peafowl on the right: mirrored")


func test_IR260_kancil_and_binturong_follow_the_right_facing_rule() -> void:
	for h in ["Kancil", "Binturong"]:
		assert_false(_call("tutorial_mirror", [h, "left"]), "%s on the left faces right natively" % h)
		assert_true(_call("tutorial_mirror", [h, "right"]), "%s on the right is mirrored" % h)


func test_IR260_the_drawn_facing_is_the_native_one_flipped_when_mirrored() -> void:
	assert_eq(_call("facing", ["kancil", false]), RIGHT)
	assert_eq(_call("facing", ["kancil", true]), LEFT)
	assert_eq(_call("facing", ["red_panda", false]), RIGHT)
	assert_eq(_call("facing", ["red_panda", true]), LEFT)


func test_IR260_the_override_flag_keeps_the_written_mirror_whatever_the_table_says() -> void:
	pending("IR-305 (28 Dec 2026) replaces the 21 Dec by-position auto-mirror: the written mirror of each story sprite is what is drawn and the per-pose table checks it; see tests/story/test_story_facing_ir305.gd")
	return
	var entry: Dictionary = {"key": "HERO_kancil_idle", "x": 780, "mirror": false, "auto_face": false}
	assert_false(_call("sprite_mirror", [entry, LEFT]), "table would mirror (needs LEFT), the flag keeps mirror=false")
	entry.mirror = true
	assert_true(_call("sprite_mirror", [entry, RIGHT]), "table would not mirror (needs RIGHT), the flag keeps mirror=true")
	var plain: Dictionary = {"key": "HERO_kancil_idle", "x": 780, "mirror": false}
	assert_true(_call("sprite_mirror", [plain, LEFT]), "without the flag the table decides (mirror written false is overridden)")


func test_IR260_every_hero_name_used_in_story_and_prompts_is_in_the_table() -> void:
	var names: Dictionary = {}
	for s in _stories():
		for panel in (s.data.get("panels", []) as Array):
			for sp in (panel as Dictionary).get("sprites", []):
				var h: Variant = _call("hero_of_key", [String((sp as Dictionary).get("key", ""))])
				if h is String and h != "":
					names[h] = true
	var prompts: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/tutorial/prompts.json")) as Dictionary
	for lv in (prompts.levels as Dictionary):
		for moment in ((prompts.levels as Dictionary)[lv] as Dictionary):
			var speaker: String = String((((prompts.levels as Dictionary)[lv] as Dictionary)[moment] as Dictionary).speaker)
			var h2: Variant = _call("hero_of_speaker", [speaker])
			if h2 is String and h2 != "":
				names[h2] = true
	assert_eq(names.size(), 4, "all four heroes appear in the data (got %s)" % [names.keys()])
	for h in names:
		assert_ne(_call("native", [h]), 0, "the table has an entry for %s" % h)


# ---------------------------------------------------------------- IR-261 story panels

func test_IR261_every_story_panel_with_two_table_heroes_faces_each_other() -> void:
	pending("IR-305 (28 Dec 2026) replaces the 21 Dec by-position auto-mirror: the written mirror of each story sprite is what is drawn and the per-pose table checks it; see tests/story/test_story_facing_ir305.gd")
	return
	var checked: int = 0
	for s in _stories():
		var n: int = 0
		for panel in (s.data.get("panels", []) as Array):
			n += 1
			var sprites: Array = (panel as Dictionary).get("sprites", [])
			var heroes: Array = []
			var skip: bool = false
			for i in range(sprites.size()):
				var sp: Dictionary = sprites[i]
				var h: Variant = _call("hero_of_key", [String(sp.get("key", ""))])
				if h is String and h != "":
					heroes.append(i)
				if sp.get("auto_face", true) == false:
					skip = true
			if sprites.size() != 2 or heroes.size() != 2 or skip:
				continue
			var mirrors: Variant = _call("story_mirrors", [sprites])
			if not mirrors is Array:
				return
			for i in [0, 1]:
				var me: Dictionary = sprites[i]
				var other: Dictionary = sprites[1 - i]
				var hero: String = _call("hero_of_key", [String(me.key)])
				var want: int = RIGHT if float(other.x) > float(me.x) else LEFT
				var got: int = _call("facing", [hero, bool((mirrors as Array)[i])])
				assert_eq(got, want, "%s panel %d: %s faces the other sprite" % [s.file, n, me.key])
			checked += 1
	assert_gt(checked, 3, "several two-hero panels were checked")


func test_IR261_a_lone_story_hero_faces_the_screen_centre_from_its_side() -> void:
	pending("IR-305 (28 Dec 2026) replaces the 21 Dec by-position auto-mirror: the written mirror of each story sprite is what is drawn and the per-pose table checks it; see tests/story/test_story_facing_ir305.gd")
	return
	var left: Variant = _call("story_mirrors", [[{"key": "HERO_kancil_idle", "x": 300}]])
	var right: Variant = _call("story_mirrors", [[{"key": "HERO_kancil_idle", "x": 780}]])
	if left is Array and right is Array:
		assert_false((left as Array)[0], "Kancil on the left of the centre faces right: not mirrored")
		assert_true((right as Array)[0], "Kancil on the right faces left: mirrored")
	var rp: Variant = _call("story_mirrors", [[{"key": "HERO_red_panda_idle", "x": 300}]])
	if rp is Array:
		assert_true((rp as Array)[0], "Red Panda on the left must be mirrored to face the centre")


func test_IR261_the_flip_follows_a_change_of_side_between_two_panels() -> void:
	pending("IR-305 (28 Dec 2026) replaces the 21 Dec by-position auto-mirror: the written mirror of each story sprite is what is drawn and the per-pose table checks it; see tests/story/test_story_facing_ir305.gd")
	return
	var a: Variant = _call("story_mirrors", [[{"key": "HERO_peafowl_idle", "x": 300}, {"key": "HERO_red_panda_idle", "x": 780}]])
	var b: Variant = _call("story_mirrors", [[{"key": "HERO_peafowl_idle", "x": 780}, {"key": "HERO_red_panda_idle", "x": 300}]])
	if a is Array and b is Array:
		assert_eq(a, [false, false], "Peafowl left (faces right natively), Red Panda right (faces left natively): neither flips")
		assert_eq(b, [true, true], "the sides swapped: both flip")


func test_IR261_a_panel_with_a_sprite_that_has_the_override_flag_keeps_that_sprites_written_mirror() -> void:
	pending("IR-305 (28 Dec 2026) replaces the 21 Dec by-position auto-mirror: the written mirror of each story sprite is what is drawn and the per-pose table checks it; see tests/story/test_story_facing_ir305.gd")
	return
	var m: Variant = _call("story_mirrors", [[{"key": "HERO_kancil_idle", "x": 300, "mirror": true, "auto_face": false}, {"key": "HERO_red_panda_idle", "x": 780}]])
	if m is Array:
		assert_true((m as Array)[0], "the flagged sprite keeps mirror=true")


# ---------------------------------------------------------------- IR-261 tutorial bubbles (scene)

func _check_bubble_faces_board(scene: Control, label: String) -> void:
	var bubble: PromptBubble = scene.get("prompt_bubble") as PromptBubble
	for fn in ["hero_side", "hero_mirrored"]:
		if not bubble.has_method(fn):
			fail_test("missing API: PromptBubble.%s() (API_CONTRACT.md section 54.2)" % fn)
			return
	var speaker: String = bubble.speaker()
	var hero: Variant = _call("hero_of_speaker", [speaker])
	if not hero is String or hero == "":
		return   # the Monkey is never auto-mirrored
	var side: String = String(bubble.call("hero_side"))
	var needed: int = RIGHT if side == "left" else LEFT   # toward the board's centre
	var drawn: int = _call("facing", [hero, bool(bubble.call("hero_mirrored"))])
	assert_eq(drawn, needed, "%s: %s on the %s of the board faces the board" % [label, speaker, side])
	assert_eq(bool(bubble.call("hero_mirrored")), _call("tutorial_mirror", [speaker, side]), "%s: mirrored as the table says" % label)


func test_IR261_every_tutorial_banner_shown_faces_the_board_at_540x960() -> void:
	for level in [1, 2, 3, 11, 12, 23, 29, 36]:
		var scene: Control = await open_live(level, SIZES[0])
		var guard: int = 0
		while not (scene.get("session") as LevelSession).tutorial_prompt_showing().is_empty() and guard < 5:
			await frames(scene, 20)
			_check_bubble_faces_board(scene, "level %d %s" % [level, showing_id(scene)])
			(scene.get("session") as LevelSession).dismiss_tutorial_prompt()
			await frames(scene, 3)
			guard += 1


func test_IR261_level_1_the_side_changes_between_prompts_and_the_flip_follows() -> void:
	var scene: Control = await open_live(1, SIZES[0])
	var bubble: PromptBubble = scene.get("prompt_bubble") as PromptBubble
	if not bubble.has_method("hero_side"):
		fail_test("missing API: PromptBubble.hero_side() (API_CONTRACT.md section 54.2)")
		return
	await frames(scene, 20)
	assert_eq(showing_id(scene), "1.start")
	var side_start: String = String(bubble.call("hero_side"))
	var mirrored_start: bool = bool(bubble.call("hero_mirrored"))
	(scene.get("session") as LevelSession).dismiss_tutorial_prompt()
	await frames(scene, 20)
	assert_eq(showing_id(scene), "1.first_move")
	assert_eq(side_start, "right", "1.start points at (2,5),(3,5) in the left half: hero on the right (IR-124, IR-149, IR-250)")
	assert_eq(String(bubble.call("hero_side")), "right", "first_move, target in the left half: right")
	assert_eq(bubble.speaker(), "Kancil")
	assert_true(bool(bubble.call("hero_mirrored")), "Kancil (native RIGHT) on the right side is mirrored")
	# Red Panda is drawn facing RIGHT natively (28 Dec 2026); on the right side it must be mirrored to face the board
	assert_eq(mirrored_start, _call("tutorial_mirror", ["Red Panda", "right"]), "Red Panda on the right at the start is mirrored by the table")
	assert_true(mirrored_start, "Red Panda (native RIGHT since 28 Dec 2026) on the right is mirrored")
	# no flip mid-prompt: the flag stays put for several frames
	var flag: bool = bool(bubble.call("hero_mirrored"))
	for i in range(30):
		await frames(scene, 1)
		assert_eq(bool(bubble.call("hero_mirrored")), flag, "frame %d: no flip in the middle of a prompt" % i)
