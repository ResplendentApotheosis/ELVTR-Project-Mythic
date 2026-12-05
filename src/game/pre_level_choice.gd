# The level-start choice (IR-95, IR-83): from level 16, three independent on/off items: rocket, crane, firecracker.
# Pure logic: it never changes the save (the attempt start charges). The grey-box panel is a thin view; the view keeps the selection.
# Owner decision, 5 Dec 2026, OQ-133 A (all tappable, nothing preselected), OQ-134 (booster choice is the one pop-up before Play) and OQ-136 (messages and limits).
# Check: tests/game/test_pre_level_choice_ir95.gd and tests/greybox/test_level_session_pre_level_ir95.gd.
class_name PreLevelChoice
extends RefCounted

## Owner decision, 5 Dec 2026, OQ-136 d: exact text when a switch-on would take the total over the coins held.
const MESSAGE_TEMPLATE: String = "you have less than %d coins"


static func is_offered(level: int) -> bool:
	return level >= MetaRules.PRE_BOOSTER_LEVEL


static func options(save: SaveService, level: int, selected: Array = []) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not is_offered(level):
		return out
	var total: int = _total(save, selected)
	for item in MetaRules.PRE_ITEMS:
		var owned: int = save.pre_owned(item)
		var price: int = _price(save, item)
		var on: bool = selected.has(item)
		out.append({
			"name": item,
			"owned": owned,
			"price": price,
			"price_label": "Free" if owned >= 1 else "%d coins" % price,
			"selected": on,
			"refused": not on and total + price > save.coins(),
			"tappable": true,   # owner decision, 5 Dec 2026, OQ-133 A: never greyed out
			"total": total,
		})
	return out


## Flips one item on or off. Only checks; the save is not touched.
static func toggle(save: SaveService, level: int, selected: Array, name: String) -> Dictionary:
	if not is_offered(level) or not MetaRules.PRE_ITEMS.has(name):
		return _result(save, selected, false, "")
	var now_on: Array = selected.duplicate()
	if now_on.has(name):
		now_on.erase(name)
		return _result(save, now_on, true, "")
	var reached: int = _total(save, selected) + _price(save, name)
	if reached > save.coins():
		return _result(save, selected, false, MESSAGE_TEMPLATE % reached)
	now_on.append(name)
	return _result(save, now_on, true, "")


## Owner decision, 5 Dec 2026, OQ-133 A: nothing is preselected, on every open and every retry.
static func preselected(_save: SaveService, _level: int) -> Array:
	return []


## 0 when the item is owned, else the price.
static func _price(save: SaveService, item: String) -> int:
	return 0 if save.pre_owned(item) >= 1 else MetaRules.PRE_BOOSTER_PRICE


static func _total(save: SaveService, selected: Array) -> int:
	var total: int = 0
	for item in MetaRules.PRE_ITEMS:
		if selected.has(item):
			total += _price(save, item)
	return total


static func _result(save: SaveService, selected: Array, ok: bool, message: String) -> Dictionary:
	var ordered: Array = []
	for item in MetaRules.PRE_ITEMS:   # always rocket, crane, firecracker
		if selected.has(item):
			ordered.append(item)
	return {"ok": ok, "selected": ordered, "pre_boosters": ordered.duplicate(), "total": _total(save, ordered), "message": message}
