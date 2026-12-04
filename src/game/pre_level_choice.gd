# The level-start choice (IR-95): from level 16, nothing, Rocket + Crane, or Firecracker (IR-83: 1 free each, then 150).
# Pure logic: it only reads the save and never changes it; the attempt start charges. The grey-box panel is a thin view.
# PROVISIONAL, waiting on OQ-133 (reading A: all options tappable, nothing preselected). OQ-134 (layout) is open.
# Check: tests/game/test_pre_level_choice_ir95.gd and tests/greybox/test_level_session_pre_level_ir95.gd.
class_name PreLevelChoice
extends RefCounted

const NAMES: Array[String] = ["none", "rocket_crane", "firecracker"]
## PROVISIONAL (OQ-133 A): exact text shown when a paid option can't be afforded. Built from the price, not typed twice.
const MESSAGE_TEMPLATE: String = "you have less than %d coins"


static func is_offered(level: int) -> bool:
	return level >= MetaRules.PRE_BOOSTER_LEVEL


static func options(save: SaveService, level: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not is_offered(level):
		return out
	for n in NAMES:
		out.append(_option(save, level, n))
	return out


static func pick(save: SaveService, level: int, name: String) -> Dictionary:
	if name == "none":
		return _result(true, "none", "")
	if not is_offered(level) or not NAMES.has(name):
		return _result(false, "none", "")
	if bool(_option(save, level, name).refused):
		# PROVISIONAL (OQ-133 A): a refused pick is a message on tap, not a greyed-out button.
		return _result(false, "none", MESSAGE_TEMPLATE % MetaRules.PRE_BOOSTER_PRICE)
	return _result(true, name, "")


## PROVISIONAL (OQ-133 A): nothing is preselected, on every open and every retry.
static func preselected(_save: SaveService, _level: int) -> String:
	return "none"


static func _option(save: SaveService, level: int, name: String) -> Dictionary:
	if name == "none":
		return {"name": "none", "free": true, "price": 0, "refused": false, "tappable": true, "price_label": ""}
	# Level 16 not started yet: the save has unlocked nothing, but the first start gives 1 free use (same as SaveService).
	var free_uses: int = save.pre_free_uses(name) if save.pre_boosters_unlocked() else MetaRules.PRE_BOOSTER_FREE
	var free: bool = free_uses > 0
	var price: int = 0 if free else MetaRules.PRE_BOOSTER_PRICE
	return {
		"name": name,
		"free": free,
		"price": price,
		"refused": not free and save.coins() < MetaRules.PRE_BOOSTER_PRICE,
		"tappable": true,   # PROVISIONAL (OQ-133 A): never greyed out
		"price_label": "Free" if free else "%d coins" % price,
	}


static func _result(ok: bool, selected: String, message: String) -> Dictionary:
	var boosters: Array = []
	if ok and selected != "none":
		boosters.append(selected)
	return {"ok": ok, "selected": selected, "pre_boosters": boosters, "message": message}
