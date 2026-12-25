# GUT tests for IR-173 (owner round 8 item 7, 23 Dec 2026): effects, tweens, timers, nodes and connections do not pile up over moves, levels, hint loops or a watchdog fire.
# Counters used (all real, none invented): effect nodes in the view's "Effects" layer, SceneTree.get_processed_tweens(), live tweens in MotionRegistry, the view's pending
# delayed calls (view._timers), signal connections on the view / queue / layers (outgoing) and on the view (incoming), Performance OBJECT_NODE_COUNT and OBJECT_ORPHAN_NODE_COUNT,
# and "non-board nodes" = all nodes minus the subtree of the pieces layer (the board pictures follow the board's contents).
# Orphans: the 20-level run plateaus at 87 from level 14 (FxPool idle nodes), so the test checks growth over the last 5 levels.
# The leak guard (case 4 of the owner's list) is test_IR173_twenty_fall_and_spawn_rounds_grow_nothing_and_free_move_tweens.
# Check: run the GUT suite on res://tests/presentation.
extends GutTest

const JM := preload("res://tests/helpers/juice_moves.gd")
const FAST: float = 5.0   # game time runs 5x (Engine.time_scale) and the queue's slow_motion is 1/5: tweens and waits shrink together, so the counts are the same as at real speed


class StallStage:
	extends Node
	var view: GreyboxBoardView = null
	var queue: AnimationQueue = null
	var played: int = 0
	func play_step(step: Dictionary) -> void:
		played += 1
		view.play_step(step)
		if played == 1:
			queue.slow_motion = 100.0
	func cancel_effects() -> void:
		view.cancel_effects()
	func sync_to_board() -> void:
		view.sync_to_board()


func _subtree(n: Node) -> int:
	var c: int = 1
	for ch in n.get_children():
		c += _subtree(ch)
	return c


func _connections(o: Object) -> int:
	var total: int = 0
	for sig in o.get_signal_list():
		total += o.get_signal_connection_list(sig.name).size()
	return total


func _live(list: Array) -> int:
	var n: int = 0
	for t in list:
		if t != null and (t as Tween).is_valid():
			n += 1
	return n


## All the counters for one view and its queue.
func _counts(view: GreyboxBoardView, q: AnimationQueue) -> Dictionary:
	var pieces: int = _subtree(view._pieces_layer)
	var conns: int = _connections(view) + _connections(q) + _connections(view._fx_layer) + _connections(view._pieces_layer) + _connections(view._overlay_layer)
	return {
		"effects": view._fx_layer.get_child_count(),
		"tweens": _live(get_tree().get_processed_tweens()),
		"motion": MotionRegistry.max_active_now(),
		"timers": _live(view._timers),
		"connections": conns,
		"incoming": _incoming_live(view),
		"non_board": int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)) - pieces,
		"pieces": pieces,
	}


func before_each() -> void:
	Engine.time_scale = FAST


func after_each() -> void:
	Engine.time_scale = 1.0


## 0.5 s of game time (debris and dust still fade for a moment after the plan ends, IR-133), then the counts are read.
func _settle() -> void:
	await get_tree().create_timer(0.5).timeout
	await get_tree().process_frame


func _scene(level: int, seed_value: int = 3) -> Dictionary:
	var att: LevelAttempt = LevelLoader.load_file(LevelLoader.level_path(level), {"seed": seed_value})
	var view: GreyboxBoardView = GreyboxBoardView.new()
	add_child_autofree(view)
	view.setup(att.board)
	var q: AnimationQueue = AnimationQueue.new()
	q.stage = view
	q.slow_motion = 1.0 / FAST
	add_child_autofree(q)
	return {"att": att, "view": view, "q": q, "rng": _rng(level + seed_value)}


func _rng(seed_value: int) -> RandomNumberGenerator:
	var r: RandomNumberGenerator = RandomNumberGenerator.new()
	r.seed = seed_value
	return r


## One real, scripted move: the bot's choice, resolved at once, then played through the queue. Returns false when no move was possible.
func _move(s: Dictionary) -> bool:
	var att: LevelAttempt = s.att
	var move: Dictionary = LevelBot.choose_move(att, s.rng)
	if move.is_empty():
		return false
	var before: Dictionary = BoardSnapshot.piece_grid(att.board)
	var events: Array[BoardEvent] = []
	if move.has("from"):
		events = MatchResolver.swap(att.board, move.get("from", Vector2i.ZERO), move.get("to", Vector2i.ZERO))
	else:
		events = MatchResolver.tap(att.board, move.cell)
	if events.is_empty():
		return false
	var q: AnimationQueue = s.q
	q.play(events, before, att.board)
	var t0: int = Time.get_ticks_msec()
	while q.is_playing() and Time.get_ticks_msec() - t0 < 6000:
		await get_tree().process_frame
	await _settle()
	return true


func _same(now: Dictionary, base: Dictionary, keys: Array, label: String) -> void:
	for k in keys:
		assert_eq(now[k], base[k], "%s: %s is back at the baseline (%s vs %s)" % [label, k, now[k], base[k]])


# ---------------------------------------------------------------- 1, 2. a scripted run of 60 moves

func test_IR173_after_every_settled_move_of_a_60_move_run_the_counts_equal_the_baseline() -> void:
	var s: Dictionary = _scene(1)
	var view: GreyboxBoardView = s.view
	var q: AnimationQueue = s.q
	await _settle()
	var base: Dictionary = _counts(view, q)
	assert_eq(base.effects, 0, "baseline: no effect nodes")
	var ran: int = 0
	var after10: int = -1
	var after60: int = -1
	for i in range(60):
		if not await _move(s):
			break
		ran += 1
		var now: Dictionary = _counts(view, q)
		_same(now, base, ["effects", "motion", "timers", "connections", "incoming", "non_board"], "move %d" % ran)
		assert_eq(now.tweens, base.tweens, "move %d: no tween left in the tree" % ran)
		assert_lt(_dead_tweens(), 200, "move %d: finished tweens held by the scene tree stay bounded" % ran)
		if ran == 10:
			after10 = int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)) - int(now.pieces)
		after60 = int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)) - int(now.pieces)
	assert_gte(ran, 20, "the scripted run made at least 20 real moves (%d)" % ran)
	if ran >= 10:
		assert_eq(after60, after10, "the node count (minus pictures) after the last move equals the one after move 10")
	assert_eq(q.watchdog_count, 0, "no watchdog fire in a normal run")


# ---------------------------------------------------------------- 4. the leak guard

func test_IR173_twenty_fall_and_spawn_rounds_grow_nothing_and_free_move_tweens() -> void:
	var board: BoardModel = JM.board_for("cascade")
	var view: GreyboxBoardView = GreyboxBoardView.new()
	add_child_autofree(view)
	var q: AnimationQueue = AnimationQueue.new()
	q.stage = view
	q.slow_motion = 1.0 / FAST
	add_child_autofree(q)
	var refs: Array = []
	var objects_after_warmup: int = -1
	var refs_at_warmup: int = 0
	for round in range(22):
		var b: BoardModel = JM.board_for("cascade")
		view.setup(b)
		await get_tree().process_frame
		var r: Dictionary = JM.play("cascade", b)
		var has_fall: bool = false
		for st in r.steps:
			if st.type == "fall" or st.type == "spawn":
				has_fall = true
		assert_true(has_fall, "round %d has a fall or spawn step" % round)
		if round >= 2:
			for cell in view._tiles:
				var tile: GreyboxPieceTile = view._tiles[cell]
				if tile.move_tween != null:
					refs.append(weakref(tile.move_tween))
		q.play_steps(r.steps)
		# collect the move tweens that the plan makes, as they are made
		var t0: int = Time.get_ticks_msec()
		while q.is_playing() and Time.get_ticks_msec() - t0 < 5000:
			for cell in view._tiles:
				var tile2: GreyboxPieceTile = view._tiles[cell]
				if tile2.move_tween != null:
					refs.append(weakref(tile2.move_tween))
			await get_tree().process_frame
		await _settle()
		if round == 1:
			objects_after_warmup = int(Performance.get_monitor(Performance.OBJECT_COUNT))
			refs_at_warmup = refs.size()
	# the test's own WeakRef objects are not the game's growth
	var growth: int = int(Performance.get_monitor(Performance.OBJECT_COUNT)) - objects_after_warmup - (refs.size() - refs_at_warmup)
	assert_lt(growth, 100, "20 more rounds add fewer than 100 objects (added %d, not counting the test's own weak references)" % growth)
	assert_gt(refs.size(), 20, "precondition: the rounds made move tweens (%d seen)" % refs.size())
	for cell in view._tiles:
		var t: GreyboxPieceTile = view._tiles[cell]
		assert_null(t.move_tween, "tile %s holds no move tween at rest" % cell)
		assert_false(t.is_moving(), "tile %s is not marked moving" % cell)
	MotionRegistry.reset()   # the registry's own last-tween-per-property table is the only legal holder
	await _settle()
	var alive: int = 0
	for w in refs:
		if (w as WeakRef).get_ref() != null:
			alive += 1
	assert_eq(alive, 0, "every move tween of every round was freed (%d of %d still alive)" % [alive, refs.size()])


# ---------------------------------------------------------------- 5. hint loops (IR-167 demo)

func test_IR173_twenty_hint_loops_leave_the_counts_at_the_baseline() -> void:
	var s: Dictionary = _scene(1)
	var view: GreyboxBoardView = s.view
	if not view.has_method("start_swap_demo"):
		pending("GreyboxBoardView.start_swap_demo does not exist yet (IR-167 is being built by another engineer); this test runs the 20 loops once it does")
		return
	var q: AnimationQueue = s.q
	var att: LevelAttempt = s.att
	var hint: Dictionary = HintFinder.find(att.board, att.level)
	var cells: Array = hint.get("cells", [])
	assert_eq(cells.size(), 2, "precondition: a swap hint")
	await _settle()
	var base: Dictionary = _counts(view, q)
	for i in range(20):
		view.start_swap_demo(cells[0], cells[1])
		for f in range(30):
			view.swap_demo_tick(1.0 / 60.0)
		view.stop_swap_demo()
		await _settle()
		_same(_counts(view, q), base, ["effects", "motion", "timers", "connections", "incoming", "non_board", "pieces", "tweens"], "hint loop %d" % i)


# ---------------------------------------------------------------- 3, 4. levels in a row

func test_IR173_ten_levels_in_a_row_start_from_the_same_baseline() -> void:
	var first: Dictionary = {}
	var orphan_log: Array[int] = []
	for level in range(1, 21):
		await _settle()
		var nodes: int = int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
		var tweens: int = _live(get_tree().get_processed_tweens())
		var orphans: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
		if first.is_empty():
			first = {"nodes": nodes, "tweens": tweens}
		else:
			assert_eq(nodes, first.nodes, "before level %d the node count equals that of level 1" % level)
			assert_eq(tweens, first.tweens, "before level %d no tween is left over" % level)
		orphan_log.append(orphans)
		var view: GreyboxBoardView = GreyboxBoardView.new()
		var q: AnimationQueue = AnimationQueue.new()
		q.stage = view
		q.slow_motion = 1.0 / FAST
		add_child(view)
		add_child(q)
		var att: LevelAttempt = LevelLoader.load_file(LevelLoader.level_path(level), {"seed": level})
		view.setup(att.board)
		var s: Dictionary = {"att": att, "view": view, "q": q, "rng": _rng(level)}
		for m in range(4):
			if not await _move(s):
				break
		MotionRegistry.reset()
		view.free()
		q.free()
		await _settle()
	# Orphans are the FxPool's idle effect nodes (kept out of the tree on purpose, filled lazily): they may rise while the pool fills, never past its size, never at the end.
	assert_lte(orphan_log[19] - orphan_log[0], FxPool.SIZES.values().reduce(func(a: int, b: int) -> int: return a + b, 0) + 100, "orphans added over the run (other tests leave their own before level 1) stay within the pool size: %s" % [orphan_log])
	assert_lte(orphan_log[19] - orphan_log[14], 8, "the orphan count has plateaued (growth over the last 5 of 20 levels at most 8): %s" % [orphan_log])


# ---------------------------------------------------------------- 6. a watchdog fire

func test_IR173_a_watchdog_fire_on_a_real_board_view_leaves_the_counts_at_the_baseline() -> void:
	var s: Dictionary = _scene(1)
	var view: GreyboxBoardView = s.view
	var q: AnimationQueue = s.q
	var att: LevelAttempt = s.att
	var stage: StallStage = StallStage.new()
	stage.view = view
	stage.queue = q
	add_child_autofree(stage)
	q.stage = stage
	await _settle()
	var base: Dictionary = _counts(view, q)
	var move: Dictionary = LevelBot.choose_move(att, s.rng)
	var before: Dictionary = BoardSnapshot.piece_grid(att.board)
	var events: Array[BoardEvent] = []
	if move.has("from"):
		events = MatchResolver.swap(att.board, move.get("from", Vector2i.ZERO), move.get("to", Vector2i.ZERO))
	else:
		events = MatchResolver.tap(att.board, move.cell)
	assert_false(events.is_empty(), "precondition: a real move")
	q.play(events, before, att.board)
	var t0: int = Time.get_ticks_msec()
	while q.is_playing() and Time.get_ticks_msec() - t0 < 9000:
		await get_tree().process_frame
	await _settle()
	assert_eq(q.watchdog_count, 1, "the watchdog fired")
	assert_false(q.is_playing())
	var now: Dictionary = _counts(view, q)
	_same(now, base, ["effects", "motion", "timers", "connections", "incoming", "non_board"], "after the fire")
	assert_eq(now.tweens, base.tweens, "no tween is left after the fire")
	# the picture equals the logic board
	var wanted: Dictionary = BoardSnapshot.piece_grid(att.board)
	for cell in wanted:
		assert_true(view._tiles.has(cell), "a picture sits on %s" % cell)
		var tile: GreyboxPieceTile = view._tiles[cell]
		assert_lt(tile.position.distance_to(view._center(cell)), 0.01, "the picture on %s is at its cell" % cell)
		assert_eq(tile.scale, Vector2.ONE)
	assert_eq(view._tiles.size(), wanted.size(), "no extra picture")
	# a callback pending 1 s after the fire changes nothing
	var snapshot: Array = []
	for cell in view._tiles:
		snapshot.append([cell, (view._tiles[cell] as Node2D).position])
	await get_tree().create_timer(1.0).timeout
	for e in snapshot:
		assert_eq((view._tiles[e[0]] as Node2D).position, e[1], "nothing moved later on %s" % e[0])


## Connections into the view from a tween that is still alive (a finished tween's own connection goes with it).
func _incoming_live(view: Object) -> int:
	var n: int = 0
	for c in view.get_incoming_connections():
		var src: Object = (c.signal as Signal).get_object()
		if src is Tween and not (src as Tween).is_valid():
			continue
		n += 1
	return n


## Tweens that finished or were killed but are still held in the scene tree's list (not counted as live; kept below a bound so they cannot pile up).
func _dead_tweens() -> int:
	return get_tree().get_processed_tweens().size() - _live(get_tree().get_processed_tweens())
