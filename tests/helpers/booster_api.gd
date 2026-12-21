# Test helper for IR-116 to IR-120 (hero boosters: stored uses, tutorial step, unlock level as data). Every call goes
# through load()/call(), so a missing class or method fails ONE test with a clear message instead of a parse error.
# Check: used by the booster tests in tests/save_service, tests/greybox and tests/boosters.
extends RefCounted

const META: String = "res://src/game/meta_rules.gd"
const NewApi = preload("res://tests/helpers/new_api.gd")


## MetaRules.booster_unlock_level(id): the one data value (IR-116). -1 and a failed test when the API is missing.
static func lv(t: GutTest, id: String) -> int:
	var v: Variant = NewApi.call_static(t, META, "booster_unlock_level", [id])
	return -1 if v == null else int(v)


## Test seam: sets one unlock level (and reset_levels() puts the table back). Assumed API, see API_CONTRACT.md section 38.
static func set_lv(t: GutTest, id: String, level: int) -> void:
	NewApi.call_static(t, META, "debug_set_booster_unlock_level", [id, level])


static func reset_levels() -> void:
	if NewApi.has_fn(META, "debug_reset_booster_unlock_levels"):
		NewApi.script(META).call("debug_reset_booster_unlock_levels")


static func _need(t: GutTest, o: Object, fn: String) -> bool:
	if o == null or not o.has_method(fn):
		t.fail_test("missing API: %s() (see tests/API_CONTRACT.md, section 'IR-116 to IR-120')" % fn)
		return false
	return true


## SaveService.booster_uses(id) -> int (-1 and a failed test when missing).
static func stored(t: GutTest, save: Object, id: String) -> int:
	return int(save.call("booster_uses", id)) if _need(t, save, "booster_uses") else -1


static func done(t: GutTest, save: Object, id: String) -> bool:
	return bool(save.call("is_booster_tutorial_done", id)) if _need(t, save, "is_booster_tutorial_done") else false


## LevelSession.booster_tutorial_pending() -> String ("" when nothing is pending).
static func pending(t: GutTest, session: Object) -> String:
	return String(session.call("booster_tutorial_pending")) if _need(t, session, "booster_tutorial_pending") else "<missing>"


## The button's stored count from hero_booster_state (key "stored"; "free" is gone).
static func btn_stored(t: GutTest, session: Object, id: String) -> int:
	var st: Dictionary = session.call("hero_booster_state", id)
	if not st.has("stored"):
		t.fail_test("hero_booster_state(%s) has no 'stored' key: %s" % [id, str(st)])
		return -1
	return int(st["stored"])


static func mark_done(t: GutTest, save: Object, id: String) -> void:
	if _need(t, save, "mark_booster_tutorial_done"):
		save.call("mark_booster_tutorial_done", id)


static func grant(t: GutTest, save: Object, id: String) -> void:
	if _need(t, save, "grant_booster"):
		save.call("grant_booster", id)


static func spend(t: GutTest, save: Object, id: String) -> bool:
	return bool(save.call("spend_booster_use", id)) if _need(t, save, "spend_booster_use") else false
