# Test helper for IR-331 (widened 30 Dec 2026), IR-170, IR-142, OQ-382: plays one move on a REAL GreyboxBoardView and AnimationQueue and records, every rendered frame,
# (a) every bright full-cell ColorRect/"flash"-pooled node inside the view (a flash), (b) the colour state of every special picture (modulate, self_modulate, material),
# (c) the effect nodes (FireFx kinds) and the picture states (orb_glow). Special cells come from the board BEFORE the move. No sound, no save file.
# Check: used by tests/presentation/test_no_flash_view_ir331.gd.
extends RefCounted

const SPECIAL_KINDS: Array[String] = ["rocket_row", "rocket_col", "firecracker", "orb", "crane"]
const BRIGHT: float = 0.6   # a flash rect has every colour channel at or above this
const MIN_ALPHA: float = 0.03


## [label, token of the special X]. Rocket is a row Rocket (YELLOW), Firecracker, Orb, Crane.
const SPECIALS: Array = [["Rocket", "Y-"], ["Firecracker", "YF"], ["Jade Orb", "O"], ["Paper Crane", "YC"]]


## The four cases for one special token: {"tokens", "move", "x": the special's cell}. touched = a row Rocket at (2,4) fires over X at (6,4); swapped = X at (3,4) swapped with the
## plain piece at (4,4); blast = a Firecracker at (4,4) is tapped and X sits at (5,4) in its 3x3; fire = X at (4,4) is tapped.
static func case_of(case_name: String, token: String) -> Dictionary:
	match case_name:
		"touched":
			return {"tokens": {"R-": [[2, 4]], token: [[6, 4]]}, "move": "tap", "a": Vector2i(2, 4), "x": Vector2i(6, 4)}
		"swapped":
			return {"tokens": {token: [[3, 4]]}, "move": "swap", "a": Vector2i(3, 4), "b": Vector2i(4, 4), "x": Vector2i(3, 4)}
		"blast":
			return {"tokens": {"RF": [[4, 4]], token: [[5, 4]]}, "move": "tap", "a": Vector2i(4, 4), "x": Vector2i(5, 4)}
		_:
			return {"tokens": {token: [[4, 4]]}, "move": "tap", "a": Vector2i(4, 4), "x": Vector2i(4, 4)}


const CASES: Array[String] = ["touched", "swapped", "blast", "fire"]


static func move_of(c: Dictionary) -> Callable:
	if String(c.move) == "swap":
		return func(bd: BoardModel) -> Array[BoardEvent]: return MatchResolver.swap(bd, c.a, c.b)
	return func(bd: BoardModel) -> Array[BoardEvent]: return MatchResolver.tap(bd, c.a)


## Cells whose piece is a special in the grid BEFORE the move.
static func special_cells(before: Dictionary) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for c in before:
		if SPECIAL_KINDS.has(String(before[c].get("kind", ""))):
			out.append(c)
	return out


static func _flash_rects(view: Node, cell_size: float) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var stack: Array[Node] = [view]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for ch in n.get_children():
			stack.append(ch)
		var ci: CanvasItem = n as CanvasItem
		if ci == null or not ci.is_visible_in_tree():
			continue
		var pooled_flash: bool = n.has_meta("pool_kind") and String(n.get_meta("pool_kind")) == "flash"
		var rect_node: ColorRect = n as ColorRect
		if rect_node == null and not pooled_flash:
			continue
		if rect_node == null:
			continue
		var col: Color = rect_node.color
		var alpha: float = col.a * rect_node.modulate.a * rect_node.self_modulate.a
		if alpha < MIN_ALPHA or minf(col.r, minf(col.g, col.b)) < BRIGHT:
			continue
		var gr: Rect2 = rect_node.get_global_rect()
		var origin: Vector2 = (view as Node2D).global_position if view is Node2D else Vector2.ZERO
		out.append({"rect": Rect2(gr.position - origin, gr.size), "alpha": alpha, "pooled": pooled_flash})
	return out


static func _tile_state(t: GreyboxPieceTile) -> Dictionary:
	return {"kind": String(t.look.get("kind", "")), "modulate": t.modulate, "self_modulate": t.self_modulate, "material": t.material != null, "glow": t.glow}


## Plays `move` on `board` and returns {"frames": [{"t", "flashes": [...], "tiles": [...], "fx": [kind...], "pics", "balls"]}, "events", "before", "steps", "board", "cell_size"}.
static func record(test: GutTest, board: BoardModel, move: Callable, limit: float = 6.0) -> Dictionary:
	var view: GreyboxBoardView = GreyboxBoardView.new()
	test.add_child_autofree(view)
	view.setup(board)
	var q: AnimationQueue = AnimationQueue.new()
	q.stage = view
	test.add_child_autofree(q)
	var old_fps: int = Engine.max_fps
	Engine.max_fps = 60
	var before: Dictionary = BoardSnapshot.piece_grid(board)
	var events: Array[BoardEvent] = move.call(board)
	var steps: Array[Dictionary] = AnimationSteps.build(events, before, board)
	var frames: Array[Dictionary] = []
	var t0: int = Time.get_ticks_usec()
	q.play(events, before, board)
	var last_t: float = -1.0
	while true:
		var t: float = float(Time.get_ticks_usec() - t0) / 1000000.0
		if t != last_t:
			frames.append(_frame(view, t))
			last_t = t
		if not q.is_playing() or t > limit:
			break
		await test.get_tree().process_frame
	Engine.max_fps = old_fps
	return {"frames": frames, "events": events, "before": before, "steps": steps, "board": board, "cell_size": float(view.cell_size)}


static func _frame(view: GreyboxBoardView, t: float) -> Dictionary:
	var tiles: Array[Dictionary] = []
	var pics: Array[Dictionary] = view.picture_states()
	for p in pics:
		var node: Object = instance_from_id(int(p.id))
		if node is GreyboxPieceTile and SPECIAL_KINDS.has(String(p.kind)):
			tiles.append(_tile_state(node as GreyboxPieceTile))
	var fx: Array[String] = []
	var layer: Variant = view.get("_fx_layer")
	if layer is Node:
		for n in (layer as Node).get_children():
			if n is FireFx and (n as CanvasItem).visible:
				fx.append(String((n as FireFx).kind))
	return {"t": t, "flashes": _flash_rects(view, float(view.cell_size)), "tiles": tiles, "fx": fx, "pics": pics, "balls": view.ball_states()}


## Problems found in the recorded frames, as strings: a bright rect over the centre of a special cell, or a special picture whose colour left plain white or has a material.
static func problems(rec: Dictionary, cells: Array[Vector2i]) -> Array[String]:
	var out: Array[String] = []
	var cs: float = float(rec.cell_size)
	for f in rec.frames:
		for fl in f.flashes:
			for c in cells:
				var centre: Vector2 = (Vector2(c) + Vector2(0.5, 0.5)) * cs
				if (fl.rect as Rect2).has_point(centre):
					out.append("t=%.2f: a bright flash rectangle covers special cell %s" % [f.t, c])
		for ts in f.tiles:
			var m: Color = ts.modulate
			var sm: Color = ts.self_modulate
			if absf(m.r - 1.0) > 0.01 or absf(m.g - 1.0) > 0.01 or absf(m.b - 1.0) > 0.01 or absf(sm.r - 1.0) > 0.01 or absf(sm.g - 1.0) > 0.01 or absf(sm.b - 1.0) > 0.01 or bool(ts.material):
				out.append("t=%.2f: a %s picture has modulate %s / self_modulate %s / material %s" % [f.t, ts.kind, m, sm, ts.material])
	return out
