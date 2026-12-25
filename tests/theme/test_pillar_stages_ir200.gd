# GUT tests for IR-200 (25 Dec 2026, art wiring step 1; the 1- and 2-hp cases PROVISIONAL, OQ-283): a fallen pillar (OB06) is drawn
# fresh while hp == hp_start, cracked after the first hit, crumbling at 1 hp left; nine picture keys; the model keeps hp_start.
# NEW API (tests/API_CONTRACT.md section 51): ObstacleTheme.pillar_stage(hp, hp_start) -> String; ObstacleTheme.pillar_plan(rect, hp, hp_start = -1);
#   ObstacleTheme.content_keys(content, rect) -> Array[String]; BoardContent.hp_start; the nine TEXTURES keys.
# Check: run res://tests/theme/test_pillar_stages_ir200.gd.
extends GutTest

const NA := preload("res://tests/helpers/new_api.gd")
const AF := preload("res://tests/helpers/art_files.gd")
const BB := preload("res://tests/helpers/board_builder.gd")
const OT: String = "res://src/theme/obstacle_theme.gd"
const TALL: Rect2 = Rect2(0, 0, 64, 256)

var _saved: Dictionary = {}


func before_each() -> void:
	_saved = ObstacleTheme.textures.duplicate()
	ObstacleTheme.textures = ObstacleTheme.TEXTURES.duplicate()


func after_each() -> void:
	ObstacleTheme.textures = _saved.duplicate()


func _stage(hp: int, hp_start: int) -> String:
	if not NA.has_fn(OT, "pillar_stage"):
		fail_test("missing API: ObstacleTheme.pillar_stage(hp, hp_start) -> String (tests/API_CONTRACT.md section 51)")
		return ""
	return String(NA.script(OT).call("pillar_stage", hp, hp_start))


func _keys(plan: Array) -> Array:
	var out: Array = []
	for b in plan:
		out.append(String(b["key"]))
	return out


func _plan(rect: Rect2, hp: int, hp_start: int) -> Array:
	var info: Dictionary = {}
	for m in NA.script(OT).get_script_method_list():
		if String(m.name) == "pillar_plan":
			info = m
	if info.is_empty() or (info.args as Array).size() < 3:
		fail_test("missing API: ObstacleTheme.pillar_plan(rect, hp, hp_start = -1) (tests/API_CONTRACT.md section 51)")
		return []
	return NA.script(OT).call("pillar_plan", rect, hp, hp_start) as Array


func test_IR200_T1_pillar_stage_table() -> void:
	var table: Array = [[4, 4, "fresh"], [3, 4, "cracked"], [2, 4, "cracked"], [1, 4, "crumbling"], [3, 3, "fresh"], [2, 3, "cracked"],
		[1, 3, "crumbling"], [2, 2, "fresh"], [1, 2, "crumbling"], [1, 1, "fresh"]]
	for row in table:
		assert_eq(_stage(int(row[0]), int(row[1])), String(row[2]), "hp %d of %d" % [row[0], row[1]])


func test_IR200_T2_the_nine_keys_exist_with_256_files() -> void:
	for part in ["cap", "mid", "base"]:
		AF.check_key(self, "OB06_" + part, "res://assets/board/obstacle_ob06_%s.png" % part)
		for stage in ["cracked", "crumbling"]:
			AF.check_key(self, "OB06_%s_%s" % [part, stage], "res://assets/board/obstacle_ob06_%s_%s.png" % [part, stage])


func test_IR200_T2b_every_new_key_has_art_loaded() -> void:
	for part in ["cap", "mid", "base"]:
		for stage in ["cracked", "crumbling"]:
			assert_true(ObstacleTheme.has_art("OB06_%s_%s" % [part, stage]), "has_art OB06_%s_%s (run --import once so the new files are imported)" % [part, stage])


func test_IR200_T3_plan_follows_the_hits_of_a_hp_3_pillar() -> void:
	assert_eq(_keys(_plan(TALL, 3, 3)), ["OB06_cap", "OB06_mid", "OB06_base"])
	assert_eq(_keys(_plan(TALL, 2, 3)), ["OB06_cap_cracked", "OB06_base_cracked"])
	assert_eq(_keys(_plan(TALL, 1, 3)), ["OB06_cap_crumbling"])


func test_IR200_T3b_a_hp_4_pillar_is_cracked_at_3_and_2_crumbling_at_1() -> void:
	assert_eq(_keys(_plan(TALL, 4, 4)), ["OB06_cap", "OB06_mid", "OB06_mid", "OB06_base"])
	assert_eq(_keys(_plan(TALL, 3, 4)), ["OB06_cap_cracked", "OB06_mid_cracked", "OB06_base_cracked"])
	assert_eq(_keys(_plan(TALL, 2, 4)), ["OB06_cap_cracked", "OB06_base_cracked"])
	assert_eq(_keys(_plan(TALL, 1, 4)), ["OB06_cap_crumbling"])


func test_IR200_T3c_a_pillar_is_never_drawn_half_in_one_stage() -> void:
	for hp_start in [1, 2, 3, 4]:
		for hp in range(1, hp_start + 1):
			var stages: Dictionary = {}
			for k in _keys(_plan(TALL, hp, hp_start)):
				stages[String(k).trim_prefix("OB06_cap").trim_prefix("OB06_mid").trim_prefix("OB06_base")] = true
			assert_eq(stages.size(), 1, "one stage only for hp %d of %d: %s" % [hp, hp_start, stages.keys()])


func test_IR200_T3d_sideways_pillar_uses_the_same_stage_pictures_turned() -> void:
	var plan: Array = _plan(Rect2(0, 0, 256, 64), 2, 3)
	assert_eq(_keys(plan), ["OB06_cap_cracked", "OB06_base_cracked"])
	for b in plan:
		assert_true(bool(b["rotate"]), "sideways blocks are turned")


func test_IR200_T3e_old_two_argument_plan_is_the_fresh_one() -> void:
	assert_eq(_keys(ObstacleTheme.pillar_plan(TALL, 3)), ["OB06_cap", "OB06_mid", "OB06_base"], "hp_start left out = hp = fresh")


func test_IR200_T3f_a_missing_stage_picture_makes_the_whole_pillar_a_placeholder() -> void:
	ObstacleTheme.textures.erase("OB06_base_cracked")
	assert_true(_plan(TALL, 2, 3).is_empty(), "cracked needs cap and base: one missing = empty plan, never half drawn")
	assert_false(_plan(TALL, 3, 3).is_empty(), "the fresh stage is unaffected")


func test_IR200_T4_content_keys_are_what_the_view_draws() -> void:
	if not NA.has_fn(OT, "content_keys"):
		fail_test("missing API: ObstacleTheme.content_keys(content: Dictionary, rect: Rect2) -> Array[String] (tests/API_CONTRACT.md section 51)")
		return
	var s: Script = NA.script(OT)
	var c: Dictionary = {"id": "OB06", "hp": 3, "hp_start": 3}
	assert_eq(s.call("content_keys", c, TALL), ["OB06_cap", "OB06_mid", "OB06_base"])
	c.hp = 2
	assert_eq(s.call("content_keys", c, TALL), ["OB06_cap_cracked", "OB06_base_cracked"])
	c.hp = 1
	assert_eq(s.call("content_keys", c, TALL), ["OB06_cap_crumbling"])
	assert_eq(s.call("content_keys", {"id": "OB06", "hp": 2}, TALL), ["OB06_cap", "OB06_base"], "no hp_start in the dictionary: treated as hp (fresh)")


func test_IR200_T5_board_content_keeps_its_starting_hp() -> void:
	var c: BoardContent = BoardContent.new("OB06", 3, Rect2i(4, 0, 1, 4))
	assert_true("hp_start" in c, "BoardContent has hp_start (tests/API_CONTRACT.md section 51)")
	if not ("hp_start" in c):
		return
	assert_eq(c.get("hp_start"), 3)
	c.hp = 1
	assert_eq(c.get("hp_start"), 3, "a hit never changes hp_start")


func test_IR200_T5b_a_copy_of_a_damaged_board_keeps_hp_start_and_a_retry_rebuilds_it_fresh() -> void:
	var board: BoardModel = BB.blank()
	board.add_content("OB06", 4, 0, 3, 1, 4)
	board.get_content(4, 0).hp = 1
	var copy: BoardModel = board.copy()
	var c: BoardContent = copy.get_content(4, 0)
	assert_eq(c.hp, 1)
	assert_eq(c.get("hp_start"), 3, "copy() must keep hp_start (not reset it to the damaged hp)")
	var fresh: BoardModel = BB.blank()
	fresh.add_content("OB06", 4, 0, 3, 1, 4)
	assert_eq(fresh.get_content(4, 0).get("hp_start"), 3)
	assert_eq(fresh.get_content(4, 0).hp, fresh.get_content(4, 0).get("hp_start"), "a rebuilt level starts fresh (hp == hp_start)")


func test_IR200_T5c_the_snapshot_carries_hp_start() -> void:
	var board: BoardModel = BB.blank()
	board.add_content("OB06", 4, 0, 3, 1, 4)
	board.get_content(4, 0).hp = 2
	var entry: Dictionary = BoardSnapshot.obstacle_grid(board).content[Vector2i(4, 0)]
	assert_true(entry.has("hp_start"), "content entry has hp_start")
	assert_eq(entry.get("hp_start"), 3)
	assert_eq(entry.hp, 2)


func test_IR200_T5d_a_new_pillar_starts_fresh() -> void:
	var board: BoardModel = BB.blank()
	board.add_content("OB06", 4, 0, 4, 1, 4)
	var c: BoardContent = board.get_content(4, 0)
	assert_eq(c.get("hp_start"), c.hp)
