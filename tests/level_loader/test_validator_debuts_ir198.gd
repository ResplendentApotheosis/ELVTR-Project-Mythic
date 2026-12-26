# GUT tests for IR-198 (level order v2, owner decision 25 Dec 2026, GDD row 175): a level may use an obstacle only from its debut level.
# The new table: bramble OB02 1, moss OB03 4, goo OB10 7, paper-screen lantern OB08 10, harvest cart OB05 13, mummified creature OB07 17,
# fallen pillar OB06 19, water gourd OB17 and healing dew OB04 31, hatchling OB11 34, frozen idol OB12 41 (soul fragment 26, IR-70).
# Unit tests of the validator on synthetic level data: NO file under levels/ is read (step 3 reworks those). A debut error starts "IR-198".
# Contract: tests/API_CONTRACT.md 52.2. Check: run res://tests/level_loader/test_validator_debuts_ir198.gd.
extends "res://tests/level_loader/level_loader_test_base.gd"

const BoosterApi := preload("res://tests/helpers/booster_api.gd")

const DEBUTS: Dictionary = {"OB02": 1, "OB03": 4, "OB10": 7, "OB08": 10, "OB05": 13, "OB07": 17, "OB06": 19, "OB04": 31, "OB11": 34, "OB12": 41}
const SPECIAL_LEVELS: Array = [2, 3, 5, 6, 8, 12, 16]   # Rocket 2, Firecracker 3, Crane 5, Orb 6, Rocket + Rocket 8, Rocket + Firecracker 12, any two specials 16
const BOOSTER_IDS: Array = ["hoof_tap", "tail_slam", "peach_toss", "feather_fan"]


func _gourd(x: int = 4, y: int = 4) -> Dictionary:
	return {"type": GourdIds.id(), "x": x, "y": y}


func test_IR198_T1_the_debut_table_has_these_levels() -> void:
	var table: Dictionary = LevelValidator.DEBUT
	for id in DEBUTS:
		assert_eq(int(table.get(id, -1)), int(DEBUTS[id]), "%s debuts at level %d" % [id, DEBUTS[id]])
	assert_eq(int(table.get(GourdIds.id(), -1)), 31, "the water gourd debuts at 31")


func test_IR198_T2_the_validator_accepts_exactly_11_obstacle_ids() -> void:
	assert_eq(LevelValidator.DEBUT.size(), 11, "OB02, OB03, OB04, OB05, OB06, OB07, OB08, OB10, OB11, OB12, OB17")


func test_IR198_T1_moss_level_3_rejected_level_4_valid() -> void:
	var moss: Dictionary = {"type": "OB03", "x": 5, "y": 7, "hp": 1}
	expect_rejected(LF.valid_with(3, moss), "IR-198", "moss at 3")
	expect_valid(LF.valid_with(4, moss), "moss at 4")


func test_IR198_T1_goo_level_6_rejected_level_7_valid() -> void:
	var goo: Array = LF.with_char(LF.rows(9, 9, "."), 0, 8, "1")
	expect_rejected(LF.valid(6, {"underlay": goo}), "IR-198", "goo at 6")
	expect_valid(LF.valid(7, {"underlay": goo}), "goo at 7")


func test_IR198_T1_paper_screen_lantern_level_9_rejected_level_10_valid() -> void:
	var lantern: Dictionary = {"type": "OB08", "x": 4, "y": 2, "hp": 2, "color": "red"}
	expect_rejected(LF.valid_with(9, lantern), "IR-198", "a lantern at 9")
	expect_valid(LF.valid_with(10, lantern), "a lantern at 10")


func test_IR198_T1_harvest_cart_level_12_rejected_level_13_valid() -> void:
	var cart: Dictionary = {"type": "OB05", "x": 3, "y": 3, "w": 2, "h": 2, "needs": {"red": 2}}
	expect_rejected(LF.valid_with(12, cart), "IR-198", "a cart at 12")
	expect_valid(LF.valid_with(13, cart), "a cart at 13")


func test_IR198_T1_mummified_creature_level_16_rejected_level_17_valid() -> void:
	var creature: Dictionary = {"type": "OB07", "x": 5, "y": 7, "hp": 1}
	expect_rejected(LF.valid_with(16, creature), "IR-198", "a creature at 16")
	expect_valid(LF.valid_with(17, creature), "a creature at 17")


func test_IR198_T1_fallen_pillar_level_18_rejected_level_19_valid() -> void:
	var pillar: Dictionary = {"type": "OB06", "x": 5, "y": 0, "w": 1, "h": 2, "hp": 3}
	expect_rejected(LF.valid_with(18, pillar), "IR-198", "a pillar at 18")
	expect_valid(LF.valid_with(19, pillar), "a pillar at 19")


func test_IR198_T1_water_gourd_and_dew_level_30_rejected_level_31_valid() -> void:
	expect_rejected(LF.valid_with(30, _gourd(6, 3)), "IR-198", "a gourd object at 30")
	expect_rejected(LF.valid(30, {"goals": [{"obstacle": "OB04", "count": 81}]}), "IR-198", "an OB04 goal at 30")
	expect_valid(LF.dew_level(31), "a dew level at 31", 31)


func test_IR198_T1_hatchling_spawn_level_33_rejected_level_34_valid() -> void:
	var spawn: Dictionary = {"drop_items": {"type": "OB11", "total": 1, "max_on_board": 1, "exit_columns": [2, 6]}, "generators": null}
	expect_rejected(LF.valid(33, {"spawn": spawn}), "IR-198", "OB11 at 33")
	expect_valid(LF.valid(34, {"spawn": spawn, "goals": [{"obstacle": "OB11", "count": 1}], "objects": []}), "OB11 at 34")


func test_IR198_T1_frozen_idol_level_40_rejected_level_41_valid() -> void:
	var idol: Dictionary = {"type": "OB12", "x": 5, "y": 5, "hp": 2}
	expect_rejected(LF.valid_with(40, idol), "IR-198", "OB12 at 40")
	expect_valid(LF.valid_with(41, idol), "OB12 at 41")


func test_IR198_T4_a_dew_goal_at_level_30_is_rejected_by_ir_198_not_by_ir_104() -> void:
	var e: Variant = errors_of(LF.dew_level(30), 30)
	if e == null:
		return
	assert_gt(LF.count_ir(e, "IR-198"), 0, "an IR-198 error, got %s" % [e])
	assert_eq(LF.count_ir(e, "IR-104"), 0, "the dew level itself satisfies IR-104 (gourd, pinned special, count), got %s" % [e])



func test_IR198_T5_no_obstacle_debut_shares_a_level_with_a_special_or_booster() -> void:
	var debut_levels: Dictionary = {}
	for id in LevelValidator.DEBUT:
		debut_levels[int(LevelValidator.DEBUT[id])] = true
	debut_levels[int(GoalTracker.FRAGMENT_LEVELS[0])] = true   # the first soul fragment (26)
	var special_levels: Dictionary = {}
	for l in SPECIAL_LEVELS:
		special_levels[int(l)] = true
	for b in BOOSTER_IDS:
		special_levels[BoosterApi.lv(self, String(b))] = true
	assert_eq(debut_levels.keys().size(), 11, "11 distinct debut levels: 1, 4, 7, 10, 13, 17, 19, 26, 31, 34, 41, got %s" % [debut_levels.keys()])
	var shared: Array = []
	for l in debut_levels:
		if special_levels.has(l):
			shared.append(l)
	assert_eq(shared, [], "no level is both an obstacle debut and a special or booster level (GDD row 175)")


# ---------------------------------------------------------------- the real files (activated 26 Dec 2026, step 3)
# Every levels/level_001..040.json passes the debut rule (IR-198) and the cart rules (IR-207, IR-216). One test per level so a failure
# names the file. EXPECTED to fail until the level designers finish the level order v2 rework.

func _file_errors(id: int) -> Array:
	var path: String = "res://levels/level_%03d.json" % id
	if not FileAccess.file_exists(path):
		fail_test("level file missing: " + path)
		return []
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not (d is Dictionary):
		fail_test("not a JSON object: " + path)
		return []
	var out: Array = []
	for e in LevelValidator.validate(d as Dictionary, id):
		var s: String = String(e)
		if s.begins_with("IR-198") or s.begins_with("IR-207") or s.begins_with("IR-216"):
			out.append(s)
	return out


func test_IR198_T3_real_level_files_001_to_040_pass_the_debut_and_cart_rules() -> void:
	for id in range(1, 41):
		assert_eq(_file_errors(id), [], "level %d: IR-198 / IR-207 / IR-216 errors" % id)
