# Keeps at most ONE tween per node and property (IR-165): the board view claims every position, scale, rotation and colour tween here,
# and claiming a busy property ends the old tween first, so two tweens never fight over the same value.
# Check: run the GUT suite on res://tests/presentation (test_smooth_ir165.gd).
class_name MotionRegistry
extends RefCounted

static var _tweens: Dictionary = {}   # "<node id>:<property>" -> Tween
static var _peak: int = 0


static func _key(node: Object, property: StringName) -> String:
	return "%d:%s" % [node.get_instance_id(), String(property)]


## Registers `tween` for (node, property). The tween that was registered before is killed.
static func claim(node: Object, property: StringName, tween: Tween) -> void:
	var key: String = _key(node, property)
	var old: Variant = _tweens.get(key)
	if old != null and old != tween and (old as Tween).is_valid():
		(old as Tween).kill()
	_tweens[key] = tween
	if _tweens.size() > 256:
		_prune()
	_peak = maxi(_peak, max_active_now())


## Live tweens registered for (node, property): 0 or 1.
static func active_count(node: Object, property: StringName) -> int:
	var t: Variant = _tweens.get(_key(node, property))
	return 1 if t != null and (t as Tween).is_valid() else 0


## The largest active_count over every node and property now.
static func max_active_now() -> int:
	var most: int = 0
	for key in _tweens:
		if (_tweens[key] as Tween).is_valid():
			most = 1
	return most


static func peak_active() -> int:
	return _peak


static func reset() -> void:
	_tweens.clear()
	_peak = 0


## Forgets finished tweens (keeps the table small).
static func _prune() -> void:
	for key in _tweens.keys():
		if not (_tweens[key] as Tween).is_valid():
			_tweens.erase(key)


## Ends every registered tween of `node` (a tile that is snapped to its cell, or removed, must not keep moving).
static func end_all(node: Object) -> void:
	var prefix: String = "%d:" % node.get_instance_id()
	for key in _tweens.keys():
		if String(key).begins_with(prefix):
			var t: Tween = _tweens[key]
			if t.is_valid():
				t.kill()
			_tweens.erase(key)


## Ends every registered tween of every node (Skip, or a new board).
static func end_everything() -> void:
	for key in _tweens.keys():
		var t: Tween = _tweens[key]
		if t.is_valid():
			t.kill()
	_tweens.clear()


## IR-176: how many registered tweens are alive right now (0 after Skip, a watchdog fire or a repair).
static func total_active() -> int:
	var n: int = 0
	for key in _tweens:
		if (_tweens[key] as Tween).is_valid():
			n += 1
	return n
