# Test helper for playtest round 10 (IR-187 to IR-195; API_CONTRACT.md section 49): plays ONE move through a real board view and queue and records every
# rendered frame (each piece picture: position, scale, visible), so a test can measure what is on the SCREEN and not only what the plan says.
# Also small plan queries. A missing function fails ONE test with a clear message.
# Check: used by tests/presentation/test_*_ir187, _ir188, _ir189 and tests/boosters/test_peach_toss_preview_ir194.gd.
extends RefCounted

const R3 := preload("res://tests/helpers/round3.gd")
const GROUP: String = "piece_pictures"
const DYING_GROUP: String = "dying_pictures"   # IR-223: pictures that are dying (a pop, a glide, a collection) sit here, not in piece_pictures
const FRAME: float = 1.0 / 60.0


## A real board view and queue on `board` (not yet played). Returns {"board", "view", "q"}.
static func scene_on(test: GutTest, board: BoardModel) -> Dictionary:
	var view: GreyboxBoardView = GreyboxBoardView.new()
	test.add_child_autofree(view)
	view.setup(board)
	var q: AnimationQueue = AnimationQueue.new()
	q.stage = view
	test.add_child_autofree(q)
	return {"board": board, "view": view, "q": q}


## Resolves `move` on the board, plays the events through the queue and records every frame until it finishes (or `limit` seconds).
## Returns {"frames": Array of {"t": float, "pics": Dictionary id -> {"pos", "scale", "kind", "cell_hint"}}, "events", "before", "steps_total": float}.
## The caller must have `Engine.max_fps` at a sane value; this helper sets 60 and puts the old value back.
static func play_recorded(test: GutTest, s: Dictionary, move: Callable, limit: float = 6.0) -> Dictionary:
	var board: BoardModel = s.board
	var view: GreyboxBoardView = s.view
	var q: AnimationQueue = s.q
	var old_fps: int = Engine.max_fps
	Engine.max_fps = 60
	var before: Dictionary = BoardSnapshot.piece_grid(board)
	var events: Array[BoardEvent] = move.call(board)
	var frames: Array[Dictionary] = []
	var t0: int = Time.get_ticks_usec()
	q.play(events, before, board)
	var last_t: float = -1.0
	while true:
		var t: float = float(Time.get_ticks_usec() - t0) / 1000000.0
		if t != last_t:
			frames.append({"t": t, "pics": _snapshot(view), "dying": _snapshot(view, DYING_GROUP)})   # "dying": the fade layer (IR-223), group dying_pictures; "pics" are LIVE pictures only
			last_t = t
		if not q.is_playing() or t > limit:
			break
		await test.get_tree().process_frame
	Engine.max_fps = old_fps
	return {"frames": frames, "events": events, "before": before}


static func _snapshot(view: GreyboxBoardView, group: String = GROUP) -> Dictionary:
	var out: Dictionary = {}
	for n in view.get_tree().get_nodes_in_group(group):
		if not view.is_ancestor_of(n) or n.is_queued_for_deletion():
			continue
		var node: Node2D = n as Node2D
		if node == null:
			continue
		var look: Dictionary = {}
		if "look" in node:
			look = node.get("look") as Dictionary
		out[node.get_instance_id()] = {"pos": node.position, "scale": node.scale.x, "visible": node.is_visible_in_tree(), "kind": String(look.get("kind", "")),
			"color": String(look.get("color", "")), "z": node.z_index, "index": node.get_index(), "node": node, "tweens": MotionRegistry.active_count(node, &"position"), "alpha": node.modulate.a}
	return out


## True when some visible picture of the frame covers the centre of `cell` (its box, scaled, contains the centre).
static func covered(frame: Dictionary, view: GreyboxBoardView, cell: Vector2i) -> bool:
	var c: Vector2 = BoardInput.cell_center(cell, view.cell_size)
	var half: float = view.cell_size * 0.5
	for id in frame.pics:
		var p: Dictionary = frame.pics[id]
		if not bool(p.visible) or float(p.scale) < 0.2:
			continue
		var d: Vector2 = (p.pos as Vector2) - c
		var h: float = half * float(p.scale)
		if absf(d.x) <= h and absf(d.y) <= h:
			return true
	return false


## For one cell: the longest time it is uncovered between a covered frame and the next covered frame. Cells that are never covered again are skipped (returns -1).
static func longest_empty(frames: Array, view: GreyboxBoardView, cell: Vector2i) -> float:
	var worst: float = -1.0
	var gone_at: float = -1.0
	for f in frames:
		var has: bool = covered(f, view, cell)
		if not has and gone_at < 0.0:
			gone_at = float(f.t)
		elif has and gone_at >= 0.0:
			worst = maxf(worst, float(f.t) - gone_at)
			gone_at = -1.0
	return worst


## Plan index of the first step of `type` (or -1).
static func first_of(steps: Array, type: String) -> int:
	for i in range(steps.size()):
		if String(steps[i].type) == type:
			return i
	return -1


## The cell a special_created event names, or (-1, -1).
static func made_cell(events: Array) -> Vector2i:
	for e in events:
		if e.type == "special_created" and not bool(e.data.get("finale", false)):
			return e.cell
	return Vector2i(-1, -1)


## Boards that make each kind of special with one swap. Returns {"build": Callable, "move": Callable, "kind": String}.
static func making(kind: String) -> Dictionary:
	match kind:
		"rocket":   # 4 in a row on row 6, the swapped-in piece lands on (2,6)
			return {"build": R3.builder({"R": [[0, 6], [1, 6], [3, 6], [2, 5]]}), "move": R3.swap_move(Vector2i(2, 5), Vector2i(2, 6)), "kind": "rocket_col"}
		"firecracker":   # L: row 6 (2,3,4) and column 2 (4,5,6)
			return {"build": R3.builder({"R": [[1, 6], [3, 6], [4, 6], [2, 4], [2, 5]]}), "move": R3.swap_move(Vector2i(1, 6), Vector2i(2, 6)), "kind": "firecracker"}
		"crane":   # 2x2 on (2,5) (3,5) (2,6) (3,6)
			return {"build": R3.builder({"R": [[2, 5], [3, 5], [2, 6], [3, 7]]}), "move": R3.swap_move(Vector2i(3, 7), Vector2i(3, 6)), "kind": "crane"}
		"orb":   # 5 in a row on row 6
			return {"build": R3.builder({"R": [[0, 6], [1, 6], [3, 6], [4, 6], [2, 5]]}), "move": R3.swap_move(Vector2i(2, 5), Vector2i(2, 6)), "kind": "orb"}
	return {}
