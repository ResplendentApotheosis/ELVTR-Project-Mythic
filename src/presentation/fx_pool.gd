# Keeps effect nodes (streaks, dust, sparks, flashes, markers, flying Cranes) ready before a level starts and hands them out again and again,
# so nothing is made or loaded while a move plays (IR-165). prepare() fills the pool and warms every effect picture; release() takes a node back.
# Check: run the GUT suite on res://tests/presentation (test_smooth_ir165.gd, "twenty moves with every effect load nothing").
class_name FxPool
extends RefCounted

# How many of each kind are made up front. Kinds: "fire" (FireFx), "crane" (FireFx with its two pictures), "debris", "flash", "marker", "tile".
const SIZES: Dictionary = {"fire": 140, "crane": 24, "debris": 16, "flash": 130, "marker": 24, "tile": 24, "booster": 14}

static var runtime_loads: int = 0          # pictures loaded from disk while a playback was on
static var created_during_playback: int = 0   # effect nodes made while a playback was on (the pool was empty)
static var pool_misses: int = 0            # times acquire() found its pool empty during a playback
static var misses_by_kind: Dictionary = {}   # kind -> misses (for finding which pool is too small)
static var _playing: bool = false
static var _prepared: bool = false
static var _idle: Dictionary = {}          # kind -> Array of idle nodes (not in the scene tree)


static func is_playing() -> bool:
	return _playing


static func begin_playback() -> void:
	_playing = true


static func end_playback() -> void:
	_playing = false


static func reset_counters() -> void:
	runtime_loads = 0
	created_during_playback = 0
	pool_misses = 0
	misses_by_kind = {}


## Makes every effect and loads every effect picture. Safe to call again: it only tops the pools up.
static func prepare() -> void:
	var was_playing: bool = _playing
	_playing = false   # making things here is the point, not a miss
	FxArt.warm_up()
	FxCatalog.preload_icons()
	PieceArt.warm_up()
	CharacterArt.texture("PANGOLIN_freed")   # level 17: the freed pangolin and its ball are loaded now, not while the first one is freed (a one-off hitch of about 140 ms)
	CharacterArt.texture("PANGOLIN_BALL")
	for kind in SIZES:
		var list: Array = _idle_list(String(kind))
		_drop_dead(list)
		while list.size() < int(SIZES[kind]):
			var node: Node = _make(String(kind))
			node.set_meta("pool_idle", true)
			list.append(node)
	_prepared = true
	_playing = was_playing


static func is_prepared() -> bool:
	return _prepared


## A node of `kind` from the pool (a fresh one when the pool is empty; that is counted while a playback is on). Not yet in the tree.
static func acquire(kind: String) -> Node:
	var list: Array = _idle_list(kind)
	while not list.is_empty():
		var node: Variant = list.pop_back()
		if is_instance_valid(node):
			(node as Node).set_meta("pool_idle", false)
			return node as Node
	if _playing:
		created_during_playback += 1
		pool_misses += 1
		misses_by_kind[kind] = int(misses_by_kind.get(kind, 0)) + 1
	var fresh: Node = _make(kind)
	fresh.set_meta("pool_idle", false)
	return fresh


## Takes `node` back: out of the tree, its tweens ended, its state reset. A node that did not come from the pool is just freed.
static func release(node: Node) -> void:
	if node == null or not is_instance_valid(node):
		return
	if not node.has_meta("pool_kind"):
		node.queue_free()
		return
	if bool(node.get_meta("pool_idle", false)):
		return   # already back
	end_tweens(node)
	if node.get_parent() != null:
		node.get_parent().remove_child(node)
	_reset_common(node)
	if node.has_method("pool_reset"):
		node.call("pool_reset")
	node.set_meta("pool_idle", true)
	_idle_list(String(node.get_meta("pool_kind"))).append(node)


## What every pooled picture node goes back to: plain, visible, at the origin.
static func _reset_common(node: Node) -> void:
	if node is CanvasItem:
		(node as CanvasItem).modulate = Color.WHITE
		(node as CanvasItem).visible = true
		(node as CanvasItem).z_index = 0
	if node is Node2D:
		(node as Node2D).position = Vector2.ZERO
		(node as Node2D).scale = Vector2.ONE
		(node as Node2D).rotation = 0.0
		(node as Node2D).skew = 0.0
	if node is Control:
		(node as Control).position = Vector2.ZERO
		(node as Control).scale = Vector2.ONE
	if node is GreyboxPieceTile:
		var tile: GreyboxPieceTile = node as GreyboxPieceTile
		tile.set_override(null)
		tile.facing = ""
		tile.moving = false
		tile.move_tween = null
		tile.pulse = 0.5
		tile.glow = false


## Remembers a tween on `node` so release() can end it (a pooled node must never wake up with an old tween still running).
static func track(node: Node, tween: Tween) -> Tween:
	var list: Array = node.get_meta("pool_tweens", []) as Array
	list = list.filter(func(t: Variant) -> bool: return t != null and (t as Tween).is_valid())
	list.append(tween)
	node.set_meta("pool_tweens", list)
	return tween


static func end_tweens(node: Node) -> void:
	for t in (node.get_meta("pool_tweens", []) as Array):
		if t != null and (t as Tween).is_valid():
			(t as Tween).kill()
	node.set_meta("pool_tweens", [])


## Counts a picture load that happens while a playback is on (the loaders call this).
static func note_load() -> void:
	if _playing:
		runtime_loads += 1


static func _idle_list(kind: String) -> Array:
	if not _idle.has(kind):
		_idle[kind] = []
	return _idle[kind]


static func _drop_dead(list: Array) -> void:
	for i in range(list.size() - 1, -1, -1):
		if not is_instance_valid(list[i]):
			list.remove_at(i)


static func _make(kind: String) -> Node:
	var node: Node = null
	match kind:
		"fire":
			node = FireFx.new()
		"crane":
			node = FireFx.new_crane()
		"debris":
			node = DebrisFx.new()
		"flash":
			var r: ColorRect = ColorRect.new()
			r.mouse_filter = Control.MOUSE_FILTER_IGNORE
			node = r
		"booster":
			node = BoosterFx.new()
		"marker":
			var m: ReferenceRect = ReferenceRect.new()
			m.editor_only = false
			m.mouse_filter = Control.MOUSE_FILTER_IGNORE
			node = m
		_:
			node = GreyboxPieceTile.new()
	node.set_meta("pool_kind", kind)
	return node
