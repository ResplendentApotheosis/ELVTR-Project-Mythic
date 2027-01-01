# Board view: draws the floor and the obstacles (underlay = under the piece, content = blocker, overlay = over the
# piece) and one GreyboxPieceTile per piece, all through ObstacleTheme, and plays AnimationQueue steps with short
# tweens. It only shows things: every rule comes from the logic, and the final "sync" step makes the picture match.
# Check: F5 the greybox scene; make matches and watch pieces swap, pop, fall and drop in.
class_name GreyboxBoardView
extends Node2D

const NO_CELL: Vector2i = Vector2i(-1, -1)
const SELECT_COLOR: Color = Color(1.0, 1.0, 0.3)
const FLASH_COLOR: Color = Color(1.0, 1.0, 1.0, 0.7)
const HIGHLIGHT_COLOR: Color = Color(1.0, 0.9, 0.3, 0.35)

@export var cell_size: float = UiLayout.CELL_SIZE   # set by the screen layout (set_cell_size)

var board: BoardModel = null
var selected: Vector2i = NO_CELL
var highlighted: Array[Vector2i] = []   # cells tinted to preview a booster (Peach Toss's line under the pointer)
var _tiles: Dictionary = {}        # cell -> GreyboxPieceTile
var _obstacles: Dictionary = {}    # BoardSnapshot.obstacle_grid copy, updated by hit steps
var _fade_layer: Node2D            # IR-223: pictures that are popping, gliding or collected; drawn under every live piece
var _pieces_layer: Node2D
var _overlay_layer: Node2D
var _fx_layer: Node2D
var _roll_layer: Node2D   # the finished cart's roll (IR-243 (iv)): lives on after the move, freed by itself, by skip, abort, setup
var _ghosts: Dictionary = {}       # cell -> GreyboxPieceTile of a lifted special waiting to fire
var _ghost_layer: Node2D
var _markers: Array = []            # the Crane targets shown while Cranes are in the air (first in, first landed)
var _flyers: Array = []             # the Cranes in the air, in take-off order
var _landing_fx: Array = []          # IR-218: Cranes that have landed and are popping away (their picture is still on screen)
var _glow_time: float = 0.0        # seconds the view has run, for the fragment glow pulse
var _opened_gourds: Dictionary = {}   # cell -> true: gourds opened this move, no longer drawn (cleared on sync)
var _fades: Array[Dictionary] = []   # IR-225: running obstacle cross-fades {rec, start (real seconds)}
var _lantern_fades: Dictionary = {}   # IR-272: lantern cell -> {from, to, start (real seconds), pop}: lantern pictures cross-fading (drawn as one picture per layer)
var _shake_home: Vector2 = Vector2.ZERO   # where the view rests while a shake moves it
var _shake_tween: Tween = null
var _gate: ShakeGate = ShakeGate.new()   # IR-166: one shake at a time, only for the finale and Orb + Orb
var _timers: Array = []              # delayed calls this view started (ended on sync and Skip)
var _carriers: Dictionary = {}       # cell -> FireFx of a Crane that landed carrying an item (IR-163)
var _converted: Dictionary = {}      # cell -> true: a converted special waits there and pulses
var _hidden_under: Dictionary = {}   # cell -> tile that fell onto a cell where a special still waits (hidden until it is released)
var _edge_tiles: Dictionary = {}     # "row:3" / "column:5" -> finale Rocket picture waiting outside the board edge
var _bubble_label: Label = null        # IR-174: the ONE speech bubble for the first freed pangolin, made once and reused
var _bubble_left: float = 0.0          # seconds the bubble still shows
var _demo_running: bool = false           # IR-167: a swap demo slides the two REAL pictures of these cells
var _demo_time: float = 0.0
var _demo_cells: Array[Vector2i] = []
var _demo_nodes: Array[GreyboxPieceTile] = []
var _demo_z: int = 0
var _warm_nodes: Array = []             # the nearly invisible pictures warm_draw made; released after WARM_FRAMES frames
var _warm_frames: int = 0
const WARM_LIFE: float = 0.03
const WARM_FRAMES: int = 3
signal moves_shown(moves: int)   # IR-183: the finale tells the screen what the moves counter reads now

var level_id: int = 0                      # set by the screen; only used in log lines (IR-176, IR-177)
var _dying: Array = []                 # pictures that are popping or collecting: they are freed when their tween ends, or when the effects are cancelled (IR-177)
var _cart_wobble: Dictionary = {}           # IR-214: cart top-left cell -> {"slots", "time", "duration", "px"}: tied pieces wobble while a tap shakes them


func _ready() -> void:
	_fade_layer = Node2D.new()
	_fade_layer.name = "Fading"
	add_child(_fade_layer)
	_pieces_layer = Node2D.new()
	_pieces_layer.name = "Pieces"
	add_child(_pieces_layer)
	_ghost_layer = Node2D.new()
	_ghost_layer.name = "WaitingSpecials"
	add_child(_ghost_layer)
	_overlay_layer = Node2D.new()
	_overlay_layer.name = "Overlays"
	add_child(_overlay_layer)
	_overlay_layer.draw.connect(_draw_overlays)
	_fx_layer = Node2D.new()
	_fx_layer.name = "Effects"
	add_child(_fx_layer)
	_roll_layer = Node2D.new()   # IR-243 (iv): the finished cart rolls here, above the board and apart from the piece nodes, so a new move never disturbs it
	_roll_layer.name = "CartRolls"
	_roll_layer.z_index = 7
	add_child(_roll_layer)
	tree_exiting.connect(_hand_back_effects)
	_make_bubble_label()


## Every frame, each Rocket icon is turned to face the way it should from where it is now (IR-106), so it
## flips when it falls or moves. Looks only; uses the level's declared width and height.
## It also makes every soul fragment's glow pulse slowly and lets resting specials breathe (IR-166).
func _process(delta: float) -> void:
	if not _warm_nodes.is_empty():
		_warm_frames += 1
		if _warm_frames >= WARM_FRAMES:
			for n in _warm_nodes:
				if is_instance_valid(n):
					FxPool.release(n as Node)
			_warm_nodes = []
			_warm_frames = 0
	_follow_debug_switches()
	if DebugSwitches.LOG_SHIVERS and board != null:   # IR-360: the shiver log (user://shiver_log.txt)
		var seen: Array = _tiles.values() + _ghosts.values()
		for dying in _dying:
			if is_instance_valid(dying) and dying is GreyboxPieceTile:
				seen.append(dying)
		ShiverLog.sample(seen, cell_size, Engine.get_process_frames())
	if board == null:
		return
	for t in _tiles.values():
		face_rocket(t as GreyboxPieceTile)
	for g in _ghosts.values():
		face_rocket(g as GreyboxPieceTile)
	_run_fades()
	_hide_over_voids()   # IR-372
	_pulse_fragments(delta)
	_run_cart_wobble(delta)
	_idle_pulse()
	_shake_armed()
	_run_bubble(delta)
	swap_demo_tick(delta)
	wiggle_tick(delta)


var _switch_version: int = -1   # the DebugSwitches.version this view last applied

## Debug switches (IR-360) can be ticked while playing: when one changed, the board layer and every piece are redrawn with the new texture filter and pictures.
func _follow_debug_switches() -> void:
	if _switch_version == DebugSwitches.version:
		return
	_switch_version = DebugSwitches.version
	texture_filter = DebugSwitches.piece_filter()
	for t in _tiles.values():
		(t as GreyboxPieceTile).queue_redraw()
	for g in _ghosts.values():
		(g as GreyboxPieceTile).queue_redraw()
	_redraw_all()


## IR-166: a special lying still breathes between 100% and 103% (a slow, smooth wave); every other picture on a still board stays
## exactly as it is. A picture that a tween is moving or scaling is left alone.
func _idle_pulse() -> void:
	var pulse: Dictionary = AnimationSteps.IDLE_PULSE
	var share: float = 0.5 - 0.5 * cos(TAU * _glow_time / float(pulse.period))
	var s: float = 1.0 + (float(pulse.max_scale) - 1.0) * share
	for t in _tiles.values():
		var tile: GreyboxPieceTile = t as GreyboxPieceTile
		if tile.is_moving() or MotionRegistry.active_count(tile, &"scale") > 0:
			continue
		if BoardModel.SPECIAL_KINDS.has(String(tile.look.get("kind", ""))):
			if tile.has_meta("pulse_from"):   # IR-187: a new special is quiet for 0.5 s, then its pulse starts from scale 1.0
				var since: float = _glow_time - float(tile.get_meta("pulse_from"))
				if since < 0.0:
					tile.scale = Vector2.ONE
					continue
				var own: float = 1.0 + (float(pulse.max_scale) - 1.0) * (0.5 - 0.5 * cos(TAU * since / float(pulse.period)))
				tile.scale = Vector2(own, own)
				continue
			tile.scale = Vector2(s, s)
	for cell in _converted:
		var g: Variant = _ghosts.get(cell)
		if g != null and MotionRegistry.active_count(g, &"scale") == 0:
			var own: float = s
			if (g as Node).has_meta("pulse_from"):   # IR-187: starts 0.5 s after its landing, from scale 1.0
				var since: float = _glow_time - float((g as Node).get_meta("pulse_from"))
				own = 1.0 if since < 0.0 else 1.0 + (float(pulse.max_scale) - 1.0) * (0.5 - 0.5 * cos(TAU * since / float(pulse.period)))
			(g as GreyboxPieceTile).scale = Vector2(own, own)


## IR-219: the armed Orbs' halo pulses and shakes a little (a small turn); looks only, every frame.
func _shake_armed() -> void:
	for group in [_tiles.values(), _ghosts.values()]:
		for t in group:
			var tile: GreyboxPieceTile = t as GreyboxPieceTile
			if tile.glow:
				tile.glow_time = _glow_time
				tile.rotation = sin(_glow_time * 46.0) * 0.045
				tile.queue_redraw()


## One entry per picture on the board for the tests and the probes (tests/API_CONTRACT.md section 55.3): {id, kind, color, cell (cell units from the node's place),
## layer ("standing" | "waiting" | "moving" | "flying" | "fading"), scale, alpha, state ("orb_glow" | "plain"), z, hidden, visible}.
func picture_states() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var under: Array = _hidden_under.values()
	for cell in _tiles:
		var t: GreyboxPieceTile = _tiles[cell]
		out.append(_picture_state(t, "moving" if t.is_moving() else "standing", under.has(t)))
	for cell in _ghosts:
		var g: GreyboxPieceTile = _ghosts[cell]
		out.append(_picture_state(g, "waiting", false))
	for t in _dying:
		if is_instance_valid(t) and t is GreyboxPieceTile:
			out.append(_picture_state(t as GreyboxPieceTile, "fading" if t.get_parent() == _fade_layer else "standing", false))   # a piece waiting for its turn to pop is still a standing live picture
	for f in _flyers:
		if is_instance_valid(f) and (f as FireFx).flyer != null:
			out.append(_picture_state((f as FireFx).flyer, "flying", false))
			if (f as FireFx).carried != null and (f as FireFx).carried.visible:
				out.append(_picture_state((f as FireFx).carried, "flying", false))
	_landing_fx = _landing_fx.filter(func(f: Variant) -> bool: return is_instance_valid(f) and (f as Node).is_inside_tree())
	for f in _landing_fx:
		out.append(_picture_state((f as FireFx).flyer, "fading", false))
	return out


func _picture_state(t: GreyboxPieceTile, layer: String, hidden: bool) -> Dictionary:
	var pos: Vector2 = t.position
	if t.get_parent() is FireFx:
		pos += (t.get_parent() as Node2D).position   # a flying Crane: its place inside its effect
	return {"id": t.get_instance_id(), "kind": String(t.look.get("kind", "")), "color": String(t.look.get("color", "")), "item": String(t.look.get("item", "")),
		"cell": pos / cell_size - Vector2(0.5, 0.5), "layer": layer, "scale": t.scale.x, "alpha": t.modulate.a, "state": "orb_glow" if t.glow else "plain",
		"z": t.z_index, "hidden": hidden or not t.visible, "visible": t.visible and t.is_inside_tree(),
		"on_fade_layer": _fade_layer != null and t.get_parent() == _fade_layer, "draw_order": _draw_order(t),   # IR-223
		"glow_texture": t.glow_texture().resource_path if t.glow else "", "glow_tint": t.glow_tint() if t.glow else Color(0.0, 0.0, 0.0, 0.0)}   # IR-219 (8)


## Every live Jade Orb ball (IR-139, IR-219): {id, from, to (cells), visible (false until its delay is over), progress 0..1}. A landed ball is gone from the list.
func ball_states() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if _fx_layer == null:
		return out
	for n in _fx_layer.get_children():
		var fx: FireFx = n as FireFx
		if fx == null or fx.kind != "ball" or fx.path_px.size() < 2 or fx.is_queued_for_deletion():
			continue
		var first: Vector2 = fx.path_px[0] / cell_size - Vector2(0.5, 0.5)
		var last: Vector2 = fx.path_px[fx.path_px.size() - 1] / cell_size - Vector2(0.5, 0.5)
		out.append({"id": fx.get_instance_id(), "from": Vector2i(roundi(first.x), roundi(first.y)), "to": Vector2i(roundi(last.x), roundi(last.y)),
			"visible": fx.visible, "progress": fx.progress})
	return out


## One entry per picture on the board (the tests step _process and look at these): where it is from its cell centre, its scale, its turn and its colour.
func still_sample() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for cell in _tiles:
		var t: GreyboxPieceTile = _tiles[cell]
		out.append({"cell": cell, "kind": String(t.look.get("kind", "")), "offset": t.position - _center(cell), "scale": t.scale,
			"rotation": t.rotation, "color": t.modulate})
	return out



## Moves the fragment glow on: fragment drop tiles get the new pulse, and the blocker layer is redrawn only
## while a cocoon on it still holds a fragment.
func _pulse_fragments(delta: float) -> void:
	_glow_time += delta
	var pulse: float = ObstacleTheme.fragment_pulse(_glow_time)
	for t in _tiles.values():
		var tile: GreyboxPieceTile = t as GreyboxPieceTile
		if String(tile.look.get("item", "")) == "fragment":
			tile.pulse = pulse
			tile.queue_redraw()
	if _obstacles.has("content"):
		for key in _obstacles.content:
			if bool((_obstacles.content[key] as Dictionary).get("fragment", false)):
				queue_redraw()
				return


## Turns a resting Rocket tile to its facing (IR-106). A moving tile keeps the facing it has; other kinds are ignored.
func face_rocket(tile: GreyboxPieceTile) -> void:
	var kind: String = String(tile.look.get("kind", ""))
	if kind != "rocket_row" and kind != "rocket_col":
		return
	if tile.is_moving() or board == null:   # no board: the view was cleared while this tween ran (a level changed)
		return
	var cell: Vector2i = Vector2i(floori(tile.position.x / cell_size), floori(tile.position.y / cell_size))
	tile.set_facing(RocketFacing.shown_facing(kind, tile.facing, cell, board.width, board.height))


## IR-360: the ONE place that claims a node's position for a tween (the older tween ends, MotionRegistry) and numbers the claim. A callback that was started by an older
## claim can ask `_write` to write only while its number is still the newest (the landing guard). The claim also records the writer's name (the calling function) for the shiver log.
func _claim_position(node: Node2D, tw: Tween) -> void:
	MotionRegistry.claim(node, &"position", tw)
	node.set_meta(&"move_gen", int(node.get_meta(&"move_gen", 0)) + 1)
	if DebugSwitches.LOG_SHIVERS:
		var stack: Array = get_stack()
		var who: String = "tween"
		for k in range(1, stack.size()):
			var fn: String = String((stack[k] as Dictionary).get("function", ""))
			if fn != "_claim_position" and fn != "_track_move":
				who = fn
				break
		node.set_meta(&"tween_writer", who)


## IR-360: the ONE place a callback (not a tween property) writes a piece's position. `writer` names the code for the shiver log. `gen` (0 = none) is the claim number the caller
## started under; with LANDING_SETTLE_GUARD on, a callback whose claim is no longer the newest writes nothing (a stale settle or fall can never move a piece a newer move owns).
func _write(tile: Node2D, pos: Vector2, writer: String, gen: int = 0) -> void:
	if gen != 0 and int(tile.get_meta(&"move_gen", 0)) != gen:   # a callback of an OLDER claim: stale
		if DebugSwitches.LOG_SHIVERS:
			ShiverLog.note_blocked(writer)
		if DebugSwitches.LANDING_SETTLE_GUARD:
			return
	tile.position = pos
	if DebugSwitches.LOG_SHIVERS:
		ShiverLog.note_write(tile, writer)


## Marks `tile` as moving until tween `tw` ends. Only the newest tween of a tile clears the mark, so an older
## tween ending early cannot make a still-moving tile look at rest. The tween owns the tile's position (IR-165: one tween per property).
func _track_move(tile: GreyboxPieceTile, tw: Tween) -> void:
	if tile.has_meta("landing_target"):   # a new motion takes over a piece that is still landing (its old tween ends): back to full size at once
		tile.remove_meta("landing_target")
		tile.scale = Vector2.ONE
	_claim_position(tile, tw)
	tile.set_moving(true)
	tile.move_tween = tw
	tw.finished.connect(_end_move.bind(tile, tw.get_instance_id()))   # the id, not the tween: a tween bound to its own signal could never be freed (a leak)



func _end_move(tile: GreyboxPieceTile, tween_id: int) -> void:
	if is_instance_valid(tile) and tile.move_tween != null and tile.move_tween.get_instance_id() == tween_id:
		tile.move_tween = null
		tile.set_moving(false)
		face_rocket(tile)


## Shows a new board from scratch (start or retry).
func setup(new_board: BoardModel) -> void:
	_wiggle_cells = []   # the old pictures are freed below
	_wiggle_time = 0.0
	_demo_running = false   # the old pictures are freed below; nothing to put back
	hide_line_preview()
	board = new_board
	_make_bubble_label()
	selected = NO_CELL
	free_cart_rolls()   # IR-297 (7): a leftover roll never survives into a new attempt
	_free_every_picture()
	sync_to_board()


## Shows no board at all (e.g. while another level's story card plays before its board is built).
func clear() -> void:
	_wiggle_cells = []
	_wiggle_time = 0.0
	_demo_running = false
	_bubble_left = 0.0
	if _bubble_label != null:
		_bubble_label.visible = false
	_clear_waiting_effects()
	_free_every_picture()
	board = null
	selected = NO_CELL
	highlighted = []
	_redraw_all()


## Changes the cell size (the screen layout picks it, UiLayout.board_rect) and rebuilds the tiles at that size.
func set_cell_size(new_size: float) -> void:
	if is_equal_approx(new_size, cell_size):
		return
	cell_size = new_size
	if board != null:
		setup(board)


func set_selected(cell: Vector2i) -> void:
	selected = cell
	_overlay_layer.queue_redraw()


## Tints `cells` (an empty list clears the tint). Used to preview a Peach Toss line before it is picked.
func set_highlight(cells: Array[Vector2i]) -> void:
	highlighted = cells
	_overlay_layer.queue_redraw()


func board_pixel_size() -> Vector2:
	if board == null:
		return Vector2.ZERO
	return Vector2(board.width, board.height) * cell_size


## Makes the picture match the real board, with no animation. Every tween and delayed call still running is ended first (IR-165).
func sync_to_board(keep_landing: bool = false) -> void:
	if board == null:
		return
	_special_memo.clear()
	stop_wiggle()
	stop_swap_demo()
	_kill_pending()
	_clear_waiting_effects()
	_free_dying()
	var wanted: Dictionary = BoardSnapshot.piece_grid(board)
	for cell in _tiles.keys():
		if not wanted.has(cell):
			_remove_tile(cell)
	for cell in wanted:
		var look: Dictionary = wanted[cell]
		if _tiles.has(cell):
			var t: GreyboxPieceTile = _tiles[cell]
			if keep_landing and t.has_meta("landing_target") and t.move_tween != null and t.move_tween.is_valid() and t.look == look and t.position.distance_to(_center(cell)) < cell_size * 0.15:   # (a piece still far from its cell is snapped: a landing squash is a small offset only)
				continue   # the plan's last "sync" never cuts a landing squash short: that piece is already on its cell and finishes by itself (a 3 px snap and a scale jump on every landed piece at once)
			if t.has_meta("landing_target"):
				t.remove_meta("landing_target")
			MotionRegistry.end_all(t)
			if t.move_tween != null and t.move_tween.is_valid():
				t.move_tween.kill()
			_write(t, _center(cell), "sync_to_board")
			t.move_tween = null   # snapped: at rest, whatever tween was still running
			t.set_moving(false)
			t.scale = Vector2.ONE
			t.rotation = 0.0
			t.visible = true
			t.modulate = Color.WHITE
			t.set_override(null)
			if t.look != look:
				t.set_look(look)
		else:
			_add_tile(cell, look)
	_obstacles = BoardSnapshot.obstacle_grid(board)
	_fades.clear()
	_lantern_fades.clear()
	_opened_gourds.clear()
	queue_redraw()
	_overlay_layer.queue_redraw()


## IR-165: draws every kind of special, every Crane wing picture and every effect once, almost invisible and for a moment, when a level
## starts. The graphics card then has each picture before the first real move, so no first-use hitch is left for a move to pay.
func warm_draw() -> void:
	if _fx_layer == null or board == null or not is_inside_tree():
		return
	var spot: Vector2 = Vector2(cell_size, cell_size) * 0.5
	var made: Array = []
	var step: Vector2 = Vector2(cell_size * 0.3, 0.0)
	var looks: Array = ["rocket_row", "rocket_col", "firecracker", "crane", "orb"]
	var textures: Array = [null, null, null, null, null, PieceArt.hit_texture(), PieceArt.wing_texture("crane_closed"), PieceArt.fly_texture(0), PieceArt.fly_texture(1), PieceArt.fly_texture(2)]
	for k in range(textures.size()):
		var t: GreyboxPieceTile = GreyboxPieceTile.new()
		t.size = cell_size - 6.0
		t.set_look({"kind": looks[mini(k, looks.size() - 1)], "color": "", "item": ""})
		if textures[k] != null:
			t.set_override(textures[k])
		t.position = spot + step * float(k)
		t.modulate.a = 0.02
		_fx_layer.add_child(t)
		made.append(t)
	var fx: Array = [
		FireFx.rocket(_fx_layer, spot, spot, spot + Vector2(cell_size, 0.0), false, cell_size, WARM_LIFE),
		FireFx.blast(_fx_layer, spot, 3, cell_size, WARM_LIFE),
		FireFx.ring(_fx_layer, spot, cell_size, WARM_LIFE),
		FireFx.dust(_fx_layer, spot, cell_size, WARM_LIFE),
		FireFx.wave(_fx_layer, spot, cell_size, WARM_LIFE, 2),
		FireFx.ball(_fx_layer, [spot, spot + Vector2(cell_size, 0.0)] as Array[Vector2], 0.0, WARM_LIFE, cell_size),
	]
	var carried: FireFx = FireFx.crane(_fx_layer, [spot, spot + Vector2(cell_size, 0.0)] as Array[Vector2], "", {"kind": "firecracker", "color": "", "item": ""}, cell_size, WARM_LIFE)
	carried.progress = 0.5
	fx.append(carried)
	for e in fx:
		(e as CanvasItem).modulate.a = 0.02
	var chunks: Array = []
	for source in ["", "OB02", "OB06", "OB04", "OB17"]:
		chunks.append({"origin": spot / cell_size, "velocity": Vector2(0.1, -0.1), "gravity": 1.0, "delay": 0.0, "life": WARM_LIFE, "source": source})
	var debris: DebrisFx = DebrisFx.start(_fx_layer, chunks, cell_size)
	debris.modulate.a = 0.02
	_warm_nodes = made + fx + [debris]   # released after a few frames (see _process): one drawn frame is enough to pay the first-use cost


## Skip (IR-109): ends every effect and tween at once, so nothing keeps playing after the board is shown as it ends.
func cancel_effects() -> void:
	free_cart_rolls()   # IR-297: Skip and the snap remove the cart at once
	_fades.clear()
	_lantern_fades.clear()
	_redraw_all()
	_kill_pending()
	_clear_waiting_effects()
	_free_dying()
	if _fx_layer != null:
		for n in _fx_layer.get_children():
			FxPool.release(n)
	MotionRegistry.end_everything()


## Ends the delayed calls and the shake this view started.
func _kill_pending() -> void:
	for tw in _timers:
		if tw != null and (tw as Tween).is_valid():
			(tw as Tween).kill()
	_timers.clear()
	_stop_swaying()


## Runs `call` after `seconds` of game time. Ended by sync_to_board and Skip.
func _after(seconds: float, call: Callable) -> void:
	_timers = _timers.filter(func(t: Variant) -> bool: return t != null and (t as Tween).is_valid())
	var tw: Tween = create_tween()
	_timers.append(tw)
	tw.tween_interval(seconds)
	tw.tween_callback(call)


## When the board leaves the screen its effects go back to the pool instead of being freed with it.
func _hand_back_effects() -> void:
	_kill_pending()
	_clear_waiting_effects()
	if _fx_layer != null:
		for n in _fx_layer.get_children():
			if n.has_meta("pool_kind"):
				FxPool.release(n)



# ---------------------------------------------------------------- the swap demo (IR-167)
# The hint's swap is shown by sliding the two REAL pictures: no copy, nothing drawn under them. The loop is 1.15 s: a 0.35 s slide
# (the swap's own ease), then 0.8 s holding the result, then both snap home in one frame and it starts again. The model is never touched.

const DEMO_SLIDE: float = 0.35
const DEMO_LOOP: float = 1.15


## Takes the two pictures standing on `a` and `b` and starts the loop. Does nothing when either cell is empty.
func start_swap_demo(a: Vector2i, b: Vector2i) -> void:
	stop_swap_demo()
	var ta: Variant = _tiles.get(a)
	var tb: Variant = _tiles.get(b)
	if ta == null or tb == null or a == b:
		return
	_demo_cells = [a, b]
	_demo_nodes = [ta as GreyboxPieceTile, tb as GreyboxPieceTile]
	_demo_z = (ta as GreyboxPieceTile).z_index
	for n in _demo_nodes:
		MotionRegistry.end_all(n)
		n.set_moving(true)   # a Rocket keeps its facing and the resting pulse leaves it alone
		n.z_index = _demo_z + 1   # the two pieces slide over the others
	_demo_time = 0.0
	_demo_running = true
	_place_demo()


func swap_demo_running() -> bool:
	return _demo_running


## Seconds into the current loop (0 to 1.15).
func swap_demo_time() -> float:
	return _demo_time


func swap_demo_tick(delta: float) -> void:
	if not _demo_running:
		return
	_demo_time += delta
	if _demo_time >= DEMO_LOOP:
		_demo_time = 0.0   # the reset: both pictures are home in this same frame
	_place_demo()


## Both pictures to their own cell centres in this frame: scale 1, rotation 0, no tween. Safe to call when no demo runs.
func stop_swap_demo() -> void:
	if not _demo_running:
		return
	_demo_running = false
	_demo_time = 0.0
	for k in range(_demo_nodes.size()):
		var n: GreyboxPieceTile = _demo_nodes[k]
		if is_instance_valid(n):
			n.position = _center(_demo_cells[k])
			n.scale = Vector2.ONE
			n.rotation = 0.0
			n.z_index = _demo_z
			n.set_moving(false)
	_demo_nodes.clear()
	_demo_cells.clear()


func _place_demo() -> void:
	var share: float = AnimationSteps.swap_ease(_demo_time / DEMO_SLIDE) if _demo_time < DEMO_SLIDE else 1.0
	var ca: Vector2 = _center(_demo_cells[0])
	var cb: Vector2 = _center(_demo_cells[1])
	if is_instance_valid(_demo_nodes[0]):
		_demo_nodes[0].position = ca.lerp(cb, share)
	if is_instance_valid(_demo_nodes[1]):
		_demo_nodes[1].position = cb.lerp(ca, share)


# ---------------------------------------------------------------- the idle hint wiggle (IR-257)
# The hint is a small shake of the hint move's pieces, in place: no piece changes cell and no copy is drawn. It runs in short bursts
# until stop_wiggle() puts every picture back exactly. Looks only; the model is never touched.

const WIGGLE_BURST: float = 0.7    # seconds of shaking, then a rest
const WIGGLE_LOOP: float = 1.5
const WIGGLE_TURN: float = 0.14    # radians, the most a picture turns
const WIGGLE_SHIFT: float = 0.05   # share of a cell the picture slides sideways (far under half a cell)
const WIGGLE_BEATS: float = 3.0    # shakes per burst

var _wiggle_cells: Array[Vector2i] = []
var _wiggle_time: float = 0.0


## Starts the wiggle on these cells (one cell for a tap hint). The same cells again leave the running wiggle alone.
func start_wiggle(cells: Array[Vector2i]) -> void:
	var wanted: Array[Vector2i] = []
	for c in cells:
		if not wanted.has(c) and _tiles.has(c):
			wanted.append(c)
	if wanted == _wiggle_cells:
		return
	stop_wiggle()
	_wiggle_cells = wanted
	_wiggle_time = 0.0


## The cells that wiggle now ([] when none).
func wiggle_cells() -> Array[Vector2i]:
	return _wiggle_cells


func wiggle_tick(delta: float) -> void:
	if _wiggle_cells.is_empty():
		return
	_wiggle_time = fposmod(_wiggle_time + delta, WIGGLE_LOOP)
	var phase: float = 0.0
	if _wiggle_time < WIGGLE_BURST:
		var share: float = _wiggle_time / WIGGLE_BURST
		phase = sin(TAU * WIGGLE_BEATS * share) * sin(PI * share)   # a shake that grows and fades
	for c in _wiggle_cells:
		var tile: GreyboxPieceTile = _tiles.get(c) as GreyboxPieceTile
		if tile == null or tile.is_moving():
			continue
		_write(tile, _center(c) + Vector2(phase * WIGGLE_SHIFT * cell_size, 0.0), "wiggle")
		tile.rotation = phase * WIGGLE_TURN


## Every wiggling picture goes back to its cell's rest place and angle in this frame. Safe to call when nothing wiggles.
func stop_wiggle() -> void:
	for c in _wiggle_cells:
		var tile: GreyboxPieceTile = _tiles.get(c) as GreyboxPieceTile
		if tile != null and is_instance_valid(tile) and not tile.is_moving():
			_write(tile, _center(c), "wiggle")
			tile.rotation = 0.0
	_wiggle_cells = []
	_wiggle_time = 0.0


## How many piece pictures the view holds (never changes during a demo: no copy, no extra node).
func piece_picture_count() -> int:
	return _tiles.size()


## The picture node standing on the cell (null when none).
func cell_picture(cell: Vector2i) -> Node2D:
	return _tiles.get(cell) as Node2D


## The visible piece pictures whose centre is inside the cell's square (a sliding piece counts where it is).
func board_pictures_at(cell: Vector2i) -> Array:
	var square: Rect2 = Rect2(Vector2(cell) * cell_size, Vector2(cell_size, cell_size))
	var out: Array = []
	for t in _tiles.values():
		var tile: GreyboxPieceTile = t as GreyboxPieceTile
		if tile.visible and square.has_point(tile.position):
			out.append(tile)
	return out


# ---------------------------------------------------------------- playing steps (called by AnimationQueue)

## IR-359: the queue calls this at the start of each move; the two juice switches are read once here, so a tick during a move changes the next move.
var _move_began_ms: int = 0   # IR-385: when the move started, to know how late a step began

func begin_move() -> void:
	_move_began_ms = Time.get_ticks_msec()
	JuiceCurves.latch()
	JuiceCurves.latch_cosmetic()


func play_step(step: Dictionary) -> void:
	var d: float = float(step.get("duration", 0.0))
	match String(step.type):
		"swap":
			stop_swap_demo()   # IR-167 (5): the pictures snap home first, then the real swap plays from rest
			_play_swap(step.from, step.to, d, JuiceCurves.view_swap_ease_name(), step.get("lift", []), step.get("arm", []))
		"invalid_swap":
			stop_swap_demo()
			_play_bounce(step.from, step.to, d, JuiceCurves.view_swap_ease_name())
		"clear":
			var lifted: Array = step.get("lifted", [])
			var delays: Array = step.get("delays", [])
			for c in lifted:
				_lift(c)   # a set-off special stays drawn, glowing, until it fires
			for k in range(step.cells.size()):
				var c: Vector2i = step.cells[k]
				if step.has("glide_to") and not lifted.has(c):   # IR-187: no pop; the other pieces glide into the new special's cell
					if (step.get("glide_cells", []) as Array).has(c):
						_glide_away(c, step.glide_to, d, step.get("glide_fade", {}))
					else:
						_remove_tile(c)
				elif not lifted.has(c) and not bool(step.get("skip_pop", false)):
					_pop_away(c, float(step.get("pop", d)), float(delays[k]) if k < delays.size() else 0.0)
		"wave":
			_play_wave(step)
		"orb_blast":
			_play_orb_blast(step)
		"squash":
			pass   # IR-147: the landing squash is part of each piece's fall now (_drop)
		"debris":
			_play_debris(step.particles)
		"special":
			_play_special(step, d)
		"spark":
			FireFx.glow(_fx_layer, _center(step.cell), cell_size, d)   # IR-187: fx_spark, once, a brief glow
		"shake":
			_play_shake(step)
		"convert":
			_play_convert(step)
		"pop_in":
			pass   # drawn by the convert step; this step only spans the time (IR-140)
		"fall":
			_play_fall(step.moves, float(step.get("fall_time", d)), step.get("column_delays", {}), String(step.get("ease", "in")), step.get("land", {}), step.get("no_land", []), step.get("move_delays", {}), step.get("move_times", {}), step.get("move_carry", {}), _step_late(step), step.get("move_leads", {}))
		"spawn":
			_play_spawn(step, float(step.get("fall_time", d)), _step_late(step))
		"spin":
			_play_spin(step)
		"orb_whirl":
			_play_orb_whirl(step)
		"special_bounce":
			_bounce_tile(step)
		"crane_react":
			_react_crane(step)
		"crane_knock":
			_knock_crane(step)
		"crane_thud":
			_thud(step)
		"fire":
			_play_fire(step, d)
		"hit":
			if String(step.get("id", "")) == "OB08" and String(step.get("layer", "")) == "content":
				_lantern_hit(step)   # IR-272: a lantern's pictures cross-fade; a hit that its light-up takes over leaves the copy alone
			else:
				_start_fade(step)
				BoardSnapshot.apply_step(_obstacles, step)
			_flash([step.cell], d)
			_redraw_all()
			if step.has("burst"):
				_rock_burst((step.burst as Dictionary).cells)   # IR-201: one burst per hit
		"obstacle_cleared":
			BoardSnapshot.apply_step(_obstacles, step)
			_redraw_all()
			if step.has("collapse"):
				_play_collapse(step)   # IR-201
		"light_up":
			_play_light_up(step)
		"cart_free":
			_play_cart_free(step)
		"cart_roll_off":
			_play_cart_roll_off(step)
		"cart_shake":
			_start_cart_wobble(step)
		"ally_free":
			_play_ally_free(step)
		"dew_given":
			BoardSnapshot.apply_step(_obstacles, step)
			_redraw_all()
			_dew_splash(step.cell, d)
		"gourd_opened":
			if step.has("burst"):
				_water_burst(step.burst.cell, float(step.burst.duration))   # IR-203
			_gourd_pulse(step.cell, d)
		"collect":
			_collect(step.cell, d)
		"booster":
			_play_booster(step)
		"shuffle":
			var row_delays: Dictionary = step.get("row_delays", {})   # IR-230: each row changes when the Fan's sweep front passes it
			var grow_time: float = 0.15 if not row_delays.is_empty() else d
			for p in step.pieces:
				var wait: float = float(row_delays.get(int(p.cell.y), 0.0))
				if wait > 0.0:
					_after(wait, _show_shuffled.bind(p.cell, p.look, grow_time))
				else:
					_show_shuffled(p.cell, p.look, grow_time)
		"sync":
			var running: Array[Dictionary] = []   # IR-225: a cross-fade still running when the plan ends finishes on its own
			running.assign(_fades)
			var running_lanterns: Dictionary = _lantern_fades.duplicate()
			BoardSnapshot.apply_step(_obstacles, step, board)
			sync_to_board(true)
			_fades.assign(running)
			_lantern_fades = running_lanterns
			if step.has("moves"):
				moves_shown.emit(int(step.moves))
		_:
			pass   # "wait" and "outcome" draw nothing


## Redraws the floor and obstacle layers. Safe on a bare view that has no layers yet.
func _redraw_all() -> void:
	queue_redraw()
	if _overlay_layer != null:
		_overlay_layer.queue_redraw()


## IR-271/273: a lit lantern fades from its picture to `lit` over 0.12 s, then a copy of the lit picture floats up about one cell and fades out
## (LightUpFx). The model already removed the lantern, so the view drops it from its obstacle copy at once; the fade is drawn from `_lantern_fades`.
## Never blocks: the next step starts on its own.
func _play_light_up(step: Dictionary) -> void:
	var cell: Vector2i = step.cell
	var key: Variant = BoardSnapshot.content_key_at(_obstacles, cell)
	var footprint: Rect2 = Rect2(Vector2(cell) * cell_size, Vector2(cell_size, cell_size))
	if key != null:
		var content: Dictionary = _obstacles.content[key] as Dictionary
		var lit: String = ObstacleTheme.lantern_key(String(content.get("color", "")), "lit")
		var hp: int = int(content.get("hp", 0))
		if lit != "" and float(step.get("duration", 0.0)) > 0.0:
			_lantern_fades[key] = {"from": ObstacleTheme.lantern_picture(String(content.get("color", "")), hp + 1),
				"to": [{"key": lit, "alpha": 1.0}], "start": _now(), "pop": false}
		var rect: Rect2i = content.rect
		footprint = Rect2(Vector2(rect.position) * cell_size, Vector2(rect.size) * cell_size)
	BoardSnapshot.apply_step(_obstacles, step)
	_redraw_all()
	if _fx_layer == null or float(step.get("duration", 0.0)) <= 0.0 or not step.has("float"):
		return
	var fx: LightUpFx = LightUpFx.new()
	_fx_layer.add_child(fx)
	fx.start(ObstacleTheme.lantern_rect(footprint.grow(-3.0)), String(step.get("key", "")), step.float as Dictionary, cell_size)


## IR-272: a lantern hit. The old layers fade out and the new ones in over 0.12 s (the blend is two half-strength pictures); the cell pops to 1.08.
## A hit that the same move's light-up takes over (`lit_next`) leaves the copy as it is, so no `open` picture ever shows.
func _lantern_hit(step: Dictionary) -> void:
	if bool(step.get("lit_next", false)):
		return
	var key: Variant = BoardSnapshot.content_key_at(_obstacles, step.cell)
	if key == null:
		BoardSnapshot.apply_step(_obstacles, step)
		return
	var content: Dictionary = _obstacles.content[key] as Dictionary
	var from: Array[Dictionary] = _lantern_layers(content)
	BoardSnapshot.apply_step(_obstacles, step)
	var after: Variant = BoardSnapshot.content_key_at(_obstacles, step.cell)
	if after == null or float(step.get("duration", 0.0)) <= 0.0:
		_lantern_fades.erase(key)
		return
	var to: Array[Dictionary] = _lantern_layers(_obstacles.content[after] as Dictionary)
	if from == to:
		return
	_lantern_fades[after] = {"from": from, "to": to, "start": _now() + float(step.get("fade_delay", 0.0)), "pop": true}
	_redraw_all()


func _lantern_layers(content: Dictionary) -> Array[Dictionary]:
	var hp: int = int(content.get("hp", 1))
	return ObstacleTheme.lantern_picture(String(content.get("color", "")), hp + 1)


## Draws every running lantern cross-fade (a lit lantern is already gone from the copy, so this is what shows it).
func _draw_lantern_fades(canvas: CanvasItem) -> void:
	for cell in _lantern_fades:
		var fade: Dictionary = _lantern_fades[cell]
		var r: Rect2 = ObstacleTheme.lantern_rect(_cell_rect(cell).grow(-3.0))
		var pivot: Vector2 = r.get_center()
		for p in PictureTimeline.lantern_fade_shown(fade, _now()):
			ObstacleTheme.draw_faded(canvas, String(p.key), r, false, float(p.alpha), float(p.scale), pivot)


## IR-174: the pangolin's "Thank you!" bubble is ONE Label made once for the view and reused (text set, shown, hidden).
func _make_bubble_label() -> void:
	if _bubble_label != null:
		_bubble_left = 0.0
		_bubble_label.visible = false
		return
	_bubble_label = Label.new()
	_bubble_label.name = "PangolinBubble"
	_bubble_label.visible = false
	_bubble_label.z_index = 7
	_bubble_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bubble_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_bubble_label.add_theme_font_override("font", UiKit.font())
	_bubble_label.add_theme_color_override("font_color", UiKit.BROWN)
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(1.0, 0.96, 0.86, 0.96)
	style.border_color = UiKit.BROWN
	style.set_border_width_all(3)
	style.set_corner_radius_all(14)
	style.set_content_margin_all(8)
	_bubble_label.add_theme_stylebox_override("normal", style)
	add_child(_bubble_label)


func bubble_label() -> Label:
	return _bubble_label


## Counts the bubble down and hides it when its time is up.
func _run_bubble(delta: float) -> void:
	if _bubble_left > 0.0:
		_bubble_left -= delta
		if _bubble_left <= 0.0 and _bubble_label != null:
			_bubble_label.visible = false


func _show_bubble(cell: Vector2i, line: String, seconds: float) -> void:
	if _bubble_label == null:
		return
	_bubble_label.text = line
	_bubble_label.add_theme_font_size_override("font_size", int(maxf(cell_size * 0.3, 16.0)))
	var box: Vector2 = _bubble_label.get_combined_minimum_size()
	_bubble_label.size = box
	_bubble_label.position = _center(cell) - Vector2(box.x * 0.5, cell_size * 1.2)
	_bubble_label.visible = true
	_bubble_left = seconds


## IR-122: the freed pangolin says its line, then rolls along its row off the nearer side of the board. It sits on the effects
## layer (above the board), so it can leave the board's edge.
func _play_ally_free(step: Dictionary) -> void:
	if _fx_layer == null:
		return
	var cell: Vector2i = step.cell
	var edge: float = -cell_size if String(step.get("roll_to", "left")) == "left" else board_pixel_size().x + cell_size
	var fx: AllyFx = AllyFx.new()
	_fx_layer.add_child(fx)
	if bool(step.get("show_bubble", false)):
		_show_bubble(cell, String(step.get("line", "")), float(step.get("bubble", 0.8)))
	fx.start(_center(cell), edge, cell_size, float(step.get("bubble", 0.0)), float(step.get("roll_seconds", 0.9)))


## Placeholder dew splash: a dew drop on the cell pops up and fades. Not a moving tile.
func _dew_splash(cell: Vector2i, d: float) -> void:
	if _fx_layer == null:
		return
	var splash: Node2D = Node2D.new()
	splash.position = _center(cell)
	splash.draw.connect(func() -> void:
		var half: Vector2 = Vector2(cell_size, cell_size) * 0.5
		ObstacleTheme.draw_underlay(splash, Rect2(-half, half * 2.0), "OB04", 1))
	splash.scale = Vector2(0.6, 0.6)
	_fx_layer.add_child(splash)
	var tw: Tween = splash.create_tween().set_parallel(true)
	tw.tween_property(splash, "scale", Vector2(1.3, 1.3), d)
	tw.tween_property(splash, "modulate:a", 0.0, d)
	tw.chain().tween_callback(splash.queue_free)


## A water gourd opens. With the gourd art: the sealed picture stops being drawn at that cell and the open
## picture shows there, fading out over ObstacleTheme.GOURD_OPEN_FADE seconds (looks only; the obstacle copy is
## not touched, the "sync" step makes it match the board). Without the art: a brief white pulse (placeholder).
func _gourd_pulse(cell: Vector2i, d: float) -> void:
	if _fx_layer == null:
		return
	if not ObstacleTheme.has_art(ObstacleTheme.GOURD_OPEN_KEY):
		_flash([cell], d)
		return
	_opened_gourds[cell] = true
	queue_redraw()
	var open: Node2D = Node2D.new()
	open.position = _center(cell)
	open.draw.connect(func() -> void:
		var side: float = cell_size - 6.0   # the same size the blocker layer draws a one-cell obstacle
		open.draw_texture_rect(ObstacleTheme.art_texture(ObstacleTheme.GOURD_OPEN_KEY),
			ObstacleTheme.gourd_rect(Rect2(-side / 2.0 - 3.0, -side / 2.0 - 3.0, side + 6.0, side + 6.0), ObstacleTheme.GOURD_OPEN_KEY), false))   # IR-185: centred like the closed one
	_fx_layer.add_child(open)
	var tw: Tween = open.create_tween()
	tw.tween_property(open, "modulate:a", 0.0, ObstacleTheme.GOURD_OPEN_FADE)
	tw.tween_callback(open.queue_free)


func _play_fire(step: Dictionary, d: float) -> void:
	var fire_name: String = String(step.get("name", ""))
	var cell: Vector2i = step.get("cell", NO_CELL)
	if cell != NO_CELL and fire_name != "crane_target":
		_special_memo[cell] = Time.get_ticks_msec()   # IR-331: the firing special never flashes, even when its picture is already gone
	if bool(step.get("set_off", false)) and _tiles.has(step.get("from", cell)) and not _ghosts.has(step.get("from", cell)):
		_lift(step.get("from", cell))   # IR-169: it fires at contact, before the pop that would lift it
	match fire_name:
		"crane_target":
			_show_target(cell)   # stays until the Crane lands
			return
		"crane_takeoff":
			var was_lifted: bool = _is_raised(cell)   # IR-218: the lifted copy is the Crane; the piece in the cell (a made Orb) is not
			_release_ghost(cell)
			_fly_crane(step, d, was_lifted)
			return
		"crane_landing":
			_land_crane(cell, d)
			return
	if step.has("carry_grow") and _carriers.has(cell):   # IR-163: the item the Crane brought grows to full size, then fires
		var carrier: Variant = _carriers[cell]
		_carriers.erase(cell)
		if is_instance_valid(carrier):
			(carrier as FireFx).grow_carried(float((step.carry_grow as Dictionary).time), float((step.carry_grow as Dictionary).to))
	if fire_name == "blast":
		_fire_blast(step, d, cell)
		return
	if fire_name == "orb_fire":   # IR-219: glow, pulse, one ball per target, no flash on all of them
		_fire_orb(step, d, cell)
		return
	if fire_name == "rocket_fire":
		_take_off_rocket(step, cell)
	_release_ghost(cell)   # a waiting special fires from where it sat
	if not bool(step.get("no_flash", false)):   # IR-170: a combo starts with its first motion, no flash
		_flash(step.cells, d)
	if fire_name == "rocket_fire":
		_rocket_streak(cell, step.cells, String(step.get("direction", "")), d, step.get("beam", {}))


## IR-219: a Jade Orb fires. It glows (a tapped one from this frame, a swapped or set-off one since before), pulses for the step's first 0.15 s, then a ball leaves for each
## target (the pieces pop as their balls land, never a flash on all of them) and the Orb dissolves last, when the plan says (`dissolve_at`).
func _fire_orb(step: Dictionary, d: float, cell: Vector2i) -> void:
	var tile: Variant = _ghosts.get(cell)
	if tile == null:
		tile = _tiles.get(cell)
	if tile != null and is_instance_valid(tile):
		_arm(tile as GreyboxPieceTile)
		if d > 0.0 and MotionRegistry.active_count(tile, &"scale") == 0:
			var t: GreyboxPieceTile = tile
			var tw: Tween = t.create_tween()
			MotionRegistry.claim(t, &"scale", tw)
			tw.tween_property(t, "scale", Vector2.ONE * 1.18, d * 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			tw.tween_property(t, "scale", Vector2.ONE, d * 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_play_projectiles(step.get("projectiles", []))
	_after(float(step.get("dissolve_at", d)), func() -> void: _dissolve_orb(cell))


## A Firecracker blast. A converted one (IR-140) swells first and blasts when the swell ends (`swell` seconds AFTER this step starts);
## a tapped one blasts at once and its picture swells for the first half of the step, then is gone.
func _fire_blast(step: Dictionary, d: float, cell: Vector2i) -> void:
	var swell: float = float(step.get("swell", 0.0))
	var size: int = int(step.get("size", 3))
	if _ghosts.has(cell):
		_converted.erase(cell)
		_swell_ghost(cell, swell if swell > 0.0 else d * 0.5, AnimationSteps.SWELL_SCALE)
	if swell > 0.0:
		_after(swell, func() -> void:
			_release_ghost(cell)
			_flash(step.cells, maxf(d - swell, 0.1))
			FireFx.blast(_fx_layer, _center(cell), size, cell_size, maxf(d - swell, 0.1)))
		return
	_flash(step.cells, d)
	FireFx.blast(_fx_layer, _center(cell), size, cell_size, d)
	if _ghosts.has(cell):
		_after(d * 0.5, func() -> void: _release_ghost(cell))


## A Rocket fires: its standing picture becomes the travelling beam in this very frame (IR-164). A Rocket that waited outside the
## board edge (finale edge launch, IR-162) leaves the same way.
func _take_off_rocket(step: Dictionary, cell: Vector2i) -> void:
	if String(step.get("launch", "")) == "edge":
		var key: String = "%s:%d" % [String(step.get("direction", "row")), int(step.get("line", 0))]
		if _edge_tiles.has(key):
			if is_instance_valid(_edge_tiles[key]):
				(_edge_tiles[key] as Node).queue_free()
			_edge_tiles.erase(key)
		return
	if _ghosts.has(cell):
		return   # a lifted Rocket (IR-218) leaves with _release_ghost; the picture in the cell is another piece (a made special, IR-221)
	var tile: Variant = _tiles.get(cell)
	if tile != null and String((tile as GreyboxPieceTile).look.get("kind", "")).begins_with("rocket"):
		_remove_tile(cell)



## A bright Rocket head leaves the Rocket's cell toward both ends of its line (the step's cells) and crosses it
## end to end within the step.
func _rocket_streak(cell: Vector2i, line: Array, direction: String, d: float, beam: Dictionary = {}) -> void:
	var vertical: bool = direction == "column"
	var low: Vector2i = cell
	var high: Vector2i = cell
	for c in line:
		var v: Vector2i = c
		if (v.y if vertical else v.x) < (low.y if vertical else low.x):
			low = v
		if (v.y if vertical else v.x) > (high.y if vertical else high.x):
			high = v
	if not beam.is_empty():   # IR-133: the beam runs from board edge to board edge
		low = Vector2i.ZERO
		high = Vector2i.ZERO
		var edge_a: Vector2 = ((beam.from as Vector2) + Vector2(0.5, 0.5)) * cell_size
		var edge_b: Vector2 = ((beam.to as Vector2) + Vector2(0.5, 0.5)) * cell_size
		FireFx.rocket(_fx_layer, _center(cell), edge_a, edge_b, vertical, cell_size, d)
		return
	FireFx.rocket(_fx_layer, _center(cell), _center(low), _center(high), vertical, cell_size, d)


## Moves the piece at `cell` out of the normal tiles into the "waiting" layer. It holds still until it fires (IR-166).
func _lift(cell: Vector2i) -> void:
	if not _tiles.has(cell):
		return
	var t: GreyboxPieceTile = _tiles[cell]
	_tiles.erase(cell)
	_release_ghost(cell)
	MotionRegistry.end_all(t)
	t.set_moving(false)
	t.scale = Vector2.ONE
	t.reparent(_ghost_layer)
	_ghosts[cell] = t
	_arm(t)   # IR-219 (1): a set-off Orb glows from the contact frame



## IR-219 / IR-220: an Orb that will fire (or start a combo) shows its halo and a small shake until it goes. Looks only.
func _arm(tile: GreyboxPieceTile) -> void:
	if String(tile.look.get("kind", "")) == "orb":
		tile.set_glow(true)


## IR-218 / IR-221: a swapped special that fires later (a Crane, a Rocket, a Firecracker) stands as its lifted copy from the end of its slide:
## it rises half a cell above the cell the logic emptied, so a piece that falls into that cell stays seen (never hidden under it) and the special never
## vanishes. It is one of the waiting specials (`_ghosts`), so its take-off or fire frees it like any other.
func _lift_special(cell: Vector2i) -> void:
	if not _tiles.has(cell):
		return
	var t: GreyboxPieceTile = _tiles[cell]
	if not BoardModel.SPECIAL_KINDS.has(String(t.look.get("kind", ""))):
		return
	_lift(cell)
	if not DebugSwitches.LANDING_SETTLE_GUARD:   # IR-360: guard on = the lift rises from where the piece is now (the tween below is absolute in y), no snap
		_write(t, _center(cell), "lift_snap")
	t.set_meta("raised", true)
	if String(t.look.get("kind", "")) == "crane":
		t.set_override(PieceArt.fly_texture(0))   # wings open: it is about to fly
	var tw: Tween = t.create_tween()
	_claim_position(t, tw)
	tw.tween_property(t, "position:y", _center(cell).y - AnimationSteps.CRANE_LIFT_RISE * cell_size, AnimationSteps.CRANE_LIFT_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


## True when the waiting special on `cell` is a lifted copy (it hovers above its cell and hides nothing).
func _is_raised(cell: Vector2i) -> bool:
	return _ghosts.has(cell) and is_instance_valid(_ghosts[cell]) and (_ghosts[cell] as Node).has_meta("raised")


## IR-219 (6): the Orb on `cell` shrinks away (the pop curve, 0.12 s); nothing else happens to it.
func _dissolve_orb(cell: Vector2i) -> void:
	var tile: Variant = _ghosts.get(cell)
	if tile != null:
		_ghosts.erase(cell)
		_converted.erase(cell)
	elif _tiles.has(cell) and String((_tiles[cell] as GreyboxPieceTile).look.get("kind", "")) == "orb":
		tile = _tiles[cell]
		_tiles.erase(cell)
	if tile == null or not is_instance_valid(tile):
		return
	_pop_tile(tile as GreyboxPieceTile, AnimationSteps.CLEAR, 0.0)
	if _hidden_under.has(cell):
		var under: Variant = _hidden_under[cell]
		_hidden_under.erase(cell)
		if is_instance_valid(under):
			(under as GreyboxPieceTile).visible = true


func _release_ghost(cell: Vector2i) -> void:
	if _ghosts.has(cell):
		(_ghosts[cell] as Node).queue_free()
		_ghosts.erase(cell)
	_converted.erase(cell)
	if _hidden_under.has(cell):   # the piece that fell onto this cell while the special waited shows now
		var hidden: Variant = _hidden_under[cell]
		_hidden_under.erase(cell)
		if is_instance_valid(hidden):
			(hidden as GreyboxPieceTile).visible = true



func _clear_waiting_effects() -> void:
	for t in _ghosts.values():
		(t as Node).queue_free()
	_ghosts.clear()
	_converted.clear()
	_hidden_under.clear()
	for m in _markers:
		FxPool.release(m as Node)
	_markers.clear()
	_free_flyer()
	_landing_fx.clear()
	for c in _carriers.values():
		FxPool.release(c as Node)
	_carriers.clear()
	for e in _edge_tiles.values():
		if is_instance_valid(e):
			(e as Node).queue_free()
	_edge_tiles.clear()



func _show_target(cell: Vector2i) -> void:
	if cell == NO_CELL:
		return
	var m: ReferenceRect = FxPool.acquire("marker") as ReferenceRect
	m.border_color = Color(1.0, 0.9, 0.2)
	m.border_width = 4.0
	m.size = Vector2(cell_size, cell_size)
	m.position = Vector2(cell) * cell_size
	m.set_meta("cell", cell)
	_fx_layer.add_child(m)
	_markers.append(m)
	var tw: Tween = m.create_tween().set_loops()
	FxPool.track(m, tw)
	MotionRegistry.claim(m, &"modulate", tw)
	tw.tween_property(m, "modulate:a", 0.3, 0.15)
	tw.tween_property(m, "modulate:a", 1.0, 0.15)



## The Crane leaves its cell and flies along the step's smooth curve with a trail and (if it carries one) its
## Rocket or Firecracker riding small under it (IR-163). Several can be in the air together; each lands on its own landing step.
func _fly_crane(step: Dictionary, d: float, was_lifted: bool = false) -> void:
	var from: Vector2i = step.get("from", step.get("cell", NO_CELL))
	var target: Vector2i = step.get("to", step.get("target", NO_CELL))
	if not was_lifted:
		_remove_tile(step.get("from_view", from))   # in a combo the picture may not have played an earlier fall yet
	var picked: Vector2i = step.get("pick_up", NO_CELL)
	if picked != NO_CELL:   # IR-164: the carried item is gone from its cell from the take-off frame on
		_remove_tile(picked)
		_release_ghost(picked)
	if target == NO_CELL:
		return
	var points: Array[Vector2] = []
	var curve: Array = step.get("curve", [])
	if curve.size() >= 3:
		for p in curve:
			points.append((p as Vector2 + Vector2(0.5, 0.5)) * cell_size)
	else:
		for c in step.get("path", [from, target]):
			points.append(_center(c))
	var carried_look: Dictionary = {}
	var carried_kind: String = String(step.get("carried_kind", ""))
	if carried_kind != "":
		carried_look = {"kind": carried_kind, "color": "", "item": ""}
	else:
		match String(step.get("carried", "none")):
			"rocket":
				carried_look = {"kind": "rocket_col", "color": "", "item": ""}
			"firecracker":
				carried_look = {"kind": "firecracker", "color": "", "item": ""}
	var fx: FireFx = FireFx.crane(_fx_layer, points, String(step.get("color", "")), carried_look, cell_size, d)
	fx.trail_share = float(step.get("trail", 0.0)) / maxf(d, 0.01)
	fx.smooth = curve.size() >= 3
	_flyers.append(fx)
	if fx.carried != null and String(carried_look.kind) == "rocket_col":
		fx.carried.set_facing("up")



## IR-386 read-only hook for tests: where each Paper Crane that is in the air is drawn right now, in cell units of this view (centre of its picture / cell_size, so a piece on
## cell (x, y) reads (x + 0.5, y + 0.5)). One entry per flier, in take-off order; empty when nothing flies. A Crane that has landed is no longer listed. Changes nothing.
func flying_crane_positions() -> Array[Vector2]:
	var out: Array[Vector2] = []
	for f in _flyers:
		if is_instance_valid(f) and f.flyer != null and f.visible:
			out.append(_fx_layer.to_local(f.flyer.global_position) / cell_size)
	return out


func _land_crane(target: Vector2i, d: float) -> void:
	for k in range(_markers.size()):
		var m: Control = _markers[k]
		if is_instance_valid(m) and m.get_meta("cell", NO_CELL) == target:
			FxPool.release(m)
			_markers.remove_at(k)
			break
	if not _flyers.is_empty():
		var f: FireFx = _flyers.pop_front()
		if is_instance_valid(f):
			f.finish_flight()
			f.land(d)
			_landing_fx.append(f)   # its picture pops away for `d` seconds: still on screen (picture_states)
			if f.carried != null:
				_carriers[target] = f   # the item waits here until its fire step (IR-163)
	if target != NO_CELL:
		_flash([target], d)
		FireFx.ring(_fx_layer, _center(target), cell_size, maxf(d, 0.25))



func _free_flyer() -> void:
	for f in _flyers:
		FxPool.release(f as Node)
	_flyers.clear()



## IR-133: sparks and chunks fly from where something broke; they fall on their own and never hold up the game.
func _play_debris(particles: Array) -> void:
	if _fx_layer != null:
		DebrisFx.start(_fx_layer, particles, cell_size)


func _collect(cell: Vector2i, d: float) -> void:
	if not _tiles.has(cell):
		return
	var t: GreyboxPieceTile = _tiles[cell]
	_tiles.erase(cell)
	_dying.append(t)
	_to_fade_layer(t)
	var tw: Tween = t.create_tween().set_parallel(true)
	MotionRegistry.claim(t, &"scale", tw)
	MotionRegistry.claim(t, &"modulate", tw)
	tw.tween_property(t, "scale", Vector2(0.85, 0.85), d)   # IR-223: a collected piece is not popped up; it shrinks a little while it fades
	tw.tween_property(t, "modulate:a", 0.0, d)
	tw.chain().tween_callback(func() -> void: _finish_dying(t))



## IR-331 / IR-170: a special (Rocket, Firecracker, Orb, Crane) never flashes; it stays solid and reacts with a bounce or its own fire art.
var _special_memo: Dictionary = {}   # cell -> msec when a special stood or fired here; its picture may be gone before its flash would play


func _is_special_cell(c: Vector2i) -> bool:
	if _special_memo.has(c) and Time.get_ticks_msec() - int(_special_memo[c]) < 3000:   # remembered for one move (the 3 s cap)
		return true
	for src in [_tiles, _ghosts]:
		var t: Variant = (src as Dictionary).get(c)
		if t != null and is_instance_valid(t) and BoardModel.SPECIAL_KINDS.has(String((t as GreyboxPieceTile).look.get("kind", ""))):
			return true
	return false


func _flash(cells: Array, d: float) -> void:
	for c in cells:
		if _is_special_cell(c):
			continue
		var r: ColorRect = FxPool.acquire("flash") as ColorRect
		r.color = FLASH_COLOR
		r.size = Vector2(cell_size, cell_size)
		r.position = Vector2(c.x, c.y) * cell_size
		_fx_layer.add_child(r)
		var tw: Tween = r.create_tween()
		FxPool.track(r, tw)
		MotionRegistry.claim(r, &"modulate", tw)
		tw.tween_property(r, "modulate:a", 0.0, d)
		tw.tween_callback(func() -> void: FxPool.release(r))



func _add_tile(cell: Vector2i, look: Dictionary) -> GreyboxPieceTile:
	var t: GreyboxPieceTile = GreyboxPieceTile.new()
	t.add_to_group("piece_pictures")   # IR-177: the audit counts this group
	t.size = cell_size - 6.0
	t.set_look(look)
	t.position = _center(cell)
	_pieces_layer.add_child(t)
	_tiles[cell] = t
	if BoardModel.SPECIAL_KINDS.has(String(look.get("kind", ""))):
		_special_memo[cell] = Time.get_ticks_msec()
	face_rocket(t)   # first facing comes from the creation cell, so no default flash
	return t


func _remove_tile(cell: Vector2i) -> void:
	if _tiles.has(cell):
		MotionRegistry.end_all(_tiles[cell])
		(_tiles[cell] as Node).queue_free()
		_tiles.erase(cell)
	if _hidden_under.has(cell) and not is_instance_valid(_hidden_under[cell]):
		_hidden_under.erase(cell)



func _center(cell: Vector2i) -> Vector2:
	return DebugSwitches.snapped_position(BoardInput.cell_center(cell, cell_size))   # IR-360: PIECE_PIXEL_SNAP rounds the resting centre to a whole pixel


# ---------------------------------------------------------------- bounce and lightness (IR-139 to IR-154)
# Every curve below comes from the plan through AnimationSteps.tween_curve (back, quad_in, elastic), so the board view has no curve of its own.

func _play_swap(a: Vector2i, b: Vector2i, d: float, ease_name: String = "back", lift: Array = [], arm: Array = []) -> void:
	var ta: Variant = _tiles.get(a)
	var tb: Variant = _tiles.get(b)
	_tiles.erase(a)
	_tiles.erase(b)
	if ta != null:
		_tiles[b] = ta
		_slide(ta, _center(b), d, ease_name)
	if tb != null:
		_tiles[a] = tb
		_slide(tb, _center(a), d, ease_name)
	for c in arm:   # IR-219 (1) / IR-220 (1): a swapped Orb that will fire or start a combo glows from the first frame of the slide
		if _tiles.has(c):
			_arm(_tiles[c])
	for c in lift:   # IR-218: when the slide ends the swapped special becomes its lifted copy (the logic has emptied its cell)
		_after(d, func() -> void: _lift_special(c))


## A rejected swap: both pieces slide toward each other with the swap's curve and come back.
func _play_bounce(a: Vector2i, b: Vector2i, d: float, ease_name: String = "back") -> void:
	var curve: Dictionary = AnimationSteps.tween_curve(ease_name)
	for pair in [[a, b], [b, a]]:
		var t: Variant = _tiles.get(pair[0])
		if t == null:
			continue
		var tile: GreyboxPieceTile = t
		var tw: Tween = tile.create_tween()
		_track_move(tile, tw)
		tw.tween_property(tile, "position", _center(pair[1]), d / 2.0).set_trans(curve.trans).set_ease(curve.ease)
		tw.tween_property(tile, "position", _center(pair[0]), d / 2.0).set_trans(curve.trans).set_ease(curve.ease)


func _slide(tile: GreyboxPieceTile, target: Vector2, d: float, ease_name: String = "back") -> void:
	var curve: Dictionary = AnimationSteps.tween_curve(ease_name)
	var tw: Tween = tile.create_tween()
	_track_move(tile, tw)
	tw.tween_property(tile, "position", target, d).set_trans(curve.trans).set_ease(curve.ease)


func _play_fall(moves: Array, d: float, delays: Dictionary = {}, ease_name: String = "in", land: Dictionary = {}, no_land: Array = [], move_delays: Dictionary = {}, move_times: Dictionary = {}, move_carry: Dictionary = {}, late: float = 0.0, move_leads: Dictionary = {}) -> void:
	# Move the tiles in the dictionary one move at a time (like the board did), then slide each
	# tile once to where it ended up. A piece that only passes through a cell gets no landing squash (IR-166).
	# IR-336: a move with "legs" is ONE move along the whole path, with its own time (`move_times`).
	var moved: Array[GreyboxPieceTile] = []
	var path_of: Dictionary = {}   # final cell -> the path as positions
	for m in moves:
		var from: Vector2i = m["from"]
		var to: Vector2i = m["to"]
		if m.has("legs") and (m["legs"] as Array).size() > 2:
			var pts: Array = []
			for c in m["legs"]:
				pts.append(_center(c))
			path_of[to] = pts
		if not _tiles.has(from):
			continue
		var tile: GreyboxPieceTile = _tiles[from]
		_tiles.erase(from)
		_remove_tile(to)   # something left behind there (e.g. a special lifted by a match)
		_tiles[to] = tile
		if _ghosts.has(to) and not _is_raised(to):   # IR-164: a special still waits on that cell; the piece stays hidden until it is released (a lifted copy hovers above its cell and hides nothing, IR-218)
			tile.visible = false
			_hidden_under[to] = tile
		if not moved.has(tile):
			moved.append(tile)
	for cell in _tiles:
		var tile: GreyboxPieceTile = _tiles[cell]
		if moved.has(tile):
			var fall_time: float = float(move_times.get(cell, d))
			var fall_delay: float = float(move_delays.get(cell, delays.get(cell.x, 0.0)))
			var fall_land: Dictionary = {} if no_land.has(cell) else land
			var fall_carry: Dictionary = move_carry.get(cell, {})
			if not fall_carry.is_empty() and fall_delay > late + 0.001 and tile.move_tween != null:   # IR-385: the piece is still arriving (it falls a little slower to meet this start): its first part keeps the tile until then
				var due_ms: int = Time.get_ticks_msec() + int((fall_delay - late) * 1000.0)
				var fall_path: Array = path_of.get(cell, [])
				var fall_to: Vector2 = _center(cell)
				var leads_here: bool = move_leads.has(cell)
				var tile_ref: WeakRef = weakref(tile)   # a lambda that captures a freed tile errors before its body runs: hold it weakly
				_after(fall_delay - late, func() -> void:
					var live: Object = tile_ref.get_ref()
					if live != null:
						_drop(live as GreyboxPieceTile, fall_to, fall_time, 0.0, ease_name, fall_land, 0.0, false, fall_path, fall_carry, clampf(float(Time.get_ticks_msec() - due_ms) / 1000.0, 0.0, 1.0 / 30.0), leads_here))
				continue
			_drop(tile, _center(cell), fall_time, fall_delay, ease_name, fall_land, 0.0, false, path_of.get(cell, []), fall_carry, late, move_leads.has(cell))



## IR-130 / IR-147: a piece falls with acceleration (the plan's ease, after its column's small delay), then squashes and
## dips a little below its cell and settles. A fall still running on the same piece is replaced by the new one.
## `grow` > 0: a new piece also grows from `from_scale` to full size while it falls (IR-153). `reveal`: it is hidden until its delay is over.
func _path_position(points: Array, share: float) -> Vector2:
	var total: float = 0.0
	for k in range(1, points.size()):
		total += (points[k] as Vector2).distance_to(points[k - 1] as Vector2)
	var want: float = clampf(share, 0.0, 1.0) * total
	for k in range(1, points.size()):
		var a: Vector2 = points[k - 1]
		var b: Vector2 = points[k]
		var seg: float = a.distance_to(b)
		if want <= seg + 0.0001 or k == points.size() - 1:
			return a.lerp(b, clampf(want / maxf(seg, 0.0001), 0.0, 1.0))
		want -= seg
	return points[points.size() - 1]


func _drop(tile: GreyboxPieceTile, target: Vector2, d: float, delay: float, ease_name: String = "in", land: Dictionary = {}, grow: float = 0.0, reveal: bool = false, path: Array = [], carry: Dictionary = {}, late: float = 0.0, leads: bool = false) -> void:
	var curve: Dictionary = AnimationSteps.tween_curve(ease_name)
	var tw: Tween = tile.create_tween()
	_track_move(tile, tw)   # claims the position; the older tween of this tile ends
	if not land.is_empty() or grow > 0.0:
		MotionRegistry.claim(tile, &"scale", tw)
	# IR-224: the fall follows the real clock, like the pops (IR-188) and the queue that starts it. A long frame (the one that starts the move) would otherwise push
	# every fall ahead of its pop and a piece would cover its cell before the old picture has left. The tween is only the heartbeat; the callback finishes the piece itself.
	var began: int = Time.get_ticks_msec() - int(late * 1000.0)   # IR-385: a fall counts from its planned start (a step starts up to 2 frames late), so a joined fall meets the end of the one before it
	# IR-360 landing guard: this fall owns the tile from its claim number on. Guard off (the old way): the start is read now, when the call is made, even though the fall may only begin
	# after `delay`. Guard on: the start is read the moment the fall really begins, from where the piece is THEN (a settle or anything else may have moved it), and every write is
	# checked against the claim number, so a settle or fall of an older claim can never write over this one.
	var gen: int = int(tile.get_meta(&"move_gen", 0))
	var from_pos: Vector2 = tile.position
	var land_total: float = 0.0 if land.is_empty() else float(land.squash_time) + float(land.return_time)
	var state: Dictionary = {"shown": not reveal or delay <= 0.0, "dust": false, "begun": false, "from": from_pos, "last": from_pos}
	tw.tween_method(func(_beat: float) -> void:
		if not is_instance_valid(tile):
			return
		var el: float = float(Time.get_ticks_msec() - began) / 1000.0
		if not bool(state.shown) and el >= delay:
			state.shown = true
			if not _hidden_under.values().has(tile):
				tile.visible = true
		if el < delay:
			return
		if not bool(state.begun):
			state.begun = true
			if DebugSwitches.LANDING_SETTLE_GUARD:
				state.from = tile.position   # guard on: start from where the piece is now
				state.last = tile.position
		var fe: float = el - delay
		if fe < d:
			if not carry.is_empty():   # IR-385: the second part of one continuous fall: starts with the arrival speed, keeps speeding up
				var whole: float = float(carry.d)
				var along: float = clampf(FallJoin.distance(carry, fe, false) / maxf(whole, 0.0001), 0.0, 1.0)
				_write(tile, (target - Vector2(0.0, whole * cell_size)).lerp(target, along) if path.size() < 2 else _path_position(path, along), "fall", gen)
			elif ease_name == "in" or ease_name == "quad_in":
				_write(tile, (state.from as Vector2).lerp(target, JuiceCurves.fall_progress(fe / d)) if path.size() < 2 else _path_position(path, JuiceCurves.fall_progress(fe / d)), "fall", gen)
			else:
				_write(tile, Tween.interpolate_value(state.from as Vector2, target - (state.from as Vector2), fe, d, curve.trans, curve.ease), "fall", gen)
			if grow > 0.0:   # IR-153: 60% to 100% with no overshoot, while it falls
				tile.scale = Vector2.ONE * JuiceCurves.spawn_scale(minf(fe, grow))
			# IR-385: the last step of a fall that does not go on into a join is never a partial frame: when less than 70 percent of the step just made is left, the piece lands now
			var stepped: float = tile.position.distance_to(state.last as Vector2)
			var rest: float = tile.position.distance_to(target)
			state.last = tile.position
			if leads or stepped <= 0.0 or rest >= 0.7 * stepped:
				return
			fe = d
		_write(tile, target, "fall_end", gen)
		if grow > 0.0 and land.is_empty():
			tile.scale = Vector2.ONE * JuiceCurves.spawn_scale(grow)
		if not land.is_empty() and fe - d < land_total:
			tile.set_meta("landing_target", target)   # the landing runs by itself from here (see sync_to_board(true))
			if not bool(state.dust):
				state.dust = true   # a small dust puff where the piece lands
				if _fx_layer != null:
					FireFx.dust(_fx_layer, target + Vector2(0.0, cell_size * 0.2), cell_size * 0.55, 0.3)
			_land_piece(fe - d, tile, target, gen)
			return
		if not land.is_empty() and not bool(state.dust) and _fx_layer != null:
			FireFx.dust(_fx_layer, target + Vector2(0.0, cell_size * 0.2), cell_size * 0.55, 0.3)
		_write(tile, target, "fall_end", gen)
		if tile.has_meta("landing_target"):
			tile.remove_meta("landing_target")
		if not land.is_empty() or grow > 0.0:
			tile.scale = Vector2.ONE
		_end_move(tile, tw.get_instance_id())
		tw.kill(),
		0.0, 1.0, delay + d + land_total + 0.5)
	# The heartbeat ran out before the real-clock fall finished (a long hitch, or a test that runs the game clock faster than the wall clock): the piece must not stay part way or squashed.
	tw.tween_callback(func() -> void:
		if not is_instance_valid(tile) or int(tile.get_meta(&"move_gen", 0)) != gen:
			return
		_write(tile, target, "fall_timeout", gen)
		if tile.has_meta("landing_target"):
			tile.remove_meta("landing_target")
		if not land.is_empty() or grow > 0.0:
			tile.scale = Vector2.ONE)


func _land_piece(t: float, tile: GreyboxPieceTile, target: Vector2, gen: int = 0) -> void:
	if not is_instance_valid(tile):
		return
	var o: Dictionary = JuiceCurves.view_land_offset(t)
	tile.scale = o.scale
	_write(tile, target + Vector2(0.0, float(o.drop) * cell_size), "land_offset", gen)


func _play_spawn(step: Dictionary, d: float, late: float = 0.0) -> void:
	var rise: Dictionary = step.get("rise", {})
	var columns: Dictionary = step.get("column_delays", {})
	var delays: Dictionary = step.get("cell_delays", {})
	var ease_name: String = String(step.get("ease", "in"))
	var land: Dictionary = step.get("land", {})
	var no_land: Array = step.get("no_land", [])
	var grow: float = float(step.get("grow_time", 0.0))
	var from_scale: float = float(step.get("scale_from", 1.0))
	for p in step.pieces:
		var cell: Vector2i = p.cell
		var delay: float = float(delays.get(cell, columns.get(cell.x, 0.0)))
		if bool(p.get("held", false)):
			_hold_picture(cell, delay)   # IR-140: the picture of a cell under a waiting special stays back
			continue
		_remove_tile(cell)
		var t: GreyboxPieceTile = _add_tile(cell, p.look)
		var here: bool = (step.get("in_place", []) as Array).has(cell)   # IR-224: a piece that would wait for far cells to pop grows in its own cell instead of falling from above
		t.position = _center(cell) - (Vector2.ZERO if here else Vector2(0, cell_size * float(rise.get(cell.x, 1))))
		if p.has("start"):
			t.position = _center(p["start"])
		t.scale = Vector2.ONE * from_scale
		t.visible = delay <= 0.0
		if _ghosts.has(cell) and not _is_raised(cell):
			t.visible = false
			_hidden_under[cell] = t
		if here:
			var place: float = float(step.get("place_time", 0.2))
			_drop(t, _center(cell), place, delay, ease_name, {}, place, delay > 0.0, [], {}, late, bool(p.get("leads", false)))
			continue
		var own_path: Array = []
		if p.has("legs"):   # IR-336: a new piece that falls on in the same stage is one move along its whole path
			for lc in p["legs"]:
				own_path.append(_center(lc))
		_drop(t, _center(cell), float(p.get("time", d)), delay, ease_name, {} if no_land.has(cell) else land, grow, delay > 0.0, own_path, {}, late, bool(p.get("leads", false)))



## IR-140: the picture at `cell` stays hidden for `delay` seconds (a converted special still waits on that cell).
func _hold_picture(cell: Vector2i, delay: float) -> void:
	var tile: Variant = _tiles.get(cell)
	if tile == null or delay <= 0.0:
		return
	var t: GreyboxPieceTile = tile
	t.visible = false
	_after(delay, func() -> void:   # looks the piece up again: the old one may be gone by then
		var now_there: Variant = _tiles.get(cell)
		if now_there != null and not _hidden_under.values().has(now_there):
			(now_there as GreyboxPieceTile).visible = true)



## IR-187: a piece of a special-making match glides to the new special's cell in `d` seconds (one position tween, smooth, no overshoot), then it is gone.
func _glide_away(cell: Vector2i, to: Vector2i, d: float, fade: Dictionary = {}) -> void:
	if not _tiles.has(cell):
		return
	var t: GreyboxPieceTile = _tiles[cell]
	_tiles.erase(cell)
	MotionRegistry.end_all(t)
	t.set_moving(false)
	t.scale = Vector2.ONE
	_dying.append(t)
	_to_fade_layer(t)
	var tw: Tween = t.create_tween()
	_claim_position(t, tw)
	tw.tween_property(t, "position", _center(to), d).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if not fade.is_empty():   # IR-187 (3): over the last 0.05 s the glider shrinks to 0.6 and fades out, so nothing vanishes at full size
		var fade_tw: Tween = t.create_tween()
		MotionRegistry.claim(t, &"scale", fade_tw)
		fade_tw.set_parallel(true)
		fade_tw.tween_property(t, "scale", Vector2.ONE * float(fade.scale_to), float(fade.duration)).set_delay(float(fade.start))
		fade_tw.tween_property(t, "modulate:a", float(fade.alpha_to), float(fade.duration)).set_delay(float(fade.start))
	tw.tween_callback(func() -> void: _finish_dying(t))


## IR-146: dip to 92%, grow to 120%, shrink to nothing (the plan's scale keys), after `delay` seconds.
func _pop_away(cell: Vector2i, d: float, delay: float = 0.0) -> void:
	if not _tiles.has(cell):
		return
	var t: GreyboxPieceTile = _tiles[cell]
	_tiles.erase(cell)
	_pop_tile(t, d, delay, cell)


func _pop_tile(t: GreyboxPieceTile, d: float, delay: float, cell: Vector2i = NO_CELL) -> void:
	var start_scale: float = 1.0
	if cell != NO_CELL and t.move_tween != null and t.move_tween.is_valid() and t.position.distance_to(_center(cell)) < cell_size * 0.15:
		start_scale = t.scale.y   # cut short in its landing bounce: pop from the scale it has (IR-146)
		t.move_tween.kill()
		if not DebugSwitches.LANDING_SETTLE_GUARD:   # IR-360: guard on = the pop starts from where the piece is now, no snap
			_write(t, _center(cell), "pop_snap")
	_dying.append(t)
	if delay <= 0.0:
		_to_fade_layer(t)   # IR-223: a piece that still waits for its turn (delay) stays a live picture until its pop starts
	var tw: Tween = t.create_tween()
	MotionRegistry.claim(t, &"scale", tw)
	# IR-188: the pop follows the real clock, like the queue that starts the fall after it. A long first frame (the one that starts the move) would otherwise
	# push every pop ahead of its fall and leave the cell empty longer. The tween is only the heartbeat; it is a little longer than the pop so the clock always ends it.
	var began: int = Time.get_ticks_msec()
	tw.tween_method(func(_beat: float) -> void:
		if not is_instance_valid(t):
			return
		var share: float = clampf((float(Time.get_ticks_msec() - began) / 1000.0 - delay) / maxf(d, 0.001), 0.0, 1.0)
		if share > 0.0:
			_to_fade_layer(t)
			t.scale = Vector2.ONE * (JuiceCurves.pop_scale(share) if is_equal_approx(start_scale, 1.0) else JuiceCurves.pop_scale_from(start_scale, share))
		if share >= 1.0:
			_finish_dying(t),
		0.0, 1.0, delay + d + 0.3)
	tw.tween_callback(func() -> void: _finish_dying(t))



## IR-129 / IR-139: Jade Orb + Jade Orb. A ring of light runs out from the Orb, a ball flies to each piece and it pops when the ball lands.
func _play_wave(step: Dictionary) -> void:
	if bool(step.get("blast", false)):
		_play_blast_throw(step)
		return
	var cells: Array = step.cells
	var delays: Array = step.get("pop_delays", step.delays)
	var pop: float = float(step.pop)
	var farthest: int = 0
	var orbs: Array = step.get("orb_cells", [])
	for k in range(cells.size()):
		farthest = maxi(farthest, int(step.ring_of[k]))
		var cell: Vector2i = cells[k]
		if orbs.has(cell):   # IR-220 (2): the Orbs of the combo stay (glowing, lifted) and dissolve when the last pop starts
			_lift(cell)
			_after(float(step.get("orb_pop", 0.0)), func() -> void: _dissolve_orb(cell))
			continue
		if not _tiles.has(cell):
			continue
		var t: GreyboxPieceTile = _tiles[cell]
		_tiles.erase(cell)
		_pop_tile(t, pop, float(delays[k]))
	if _fx_layer != null:
		FireFx.wave(_fx_layer, _center(step.origin), cell_size, float(farthest + 1) * AnimationSteps.WAVE_RING, farthest + 1)
	_play_projectiles(step.get("projectiles", []))


## IR-349: Orb + Orb. Every piece of the board (the two Orbs too) is thrown away from the board centre, nearer pieces first, and fades; nothing of the old board stays on its cell.
## The two Orbs fly apart, fast. Each tile is a dying picture on the fade layer once it starts; the same curves as PictureTimeline (AnimationSteps.blast_offset / blast_alpha).
func _play_blast_throw(step: Dictionary) -> void:
	var cells: Array = step.cells
	var delays: Array = step.pop_delays
	var orbs: Array = step.get("orb_cells", [])
	var dirs: Dictionary = step.dirs
	for k in range(cells.size()):
		var cell: Vector2i = cells[k]
		var tile: Variant = null
		if _ghosts.has(cell):
			tile = _ghosts[cell]
			_ghosts.erase(cell)
			_converted.erase(cell)
			if _hidden_under.has(cell):
				var under: Variant = _hidden_under[cell]
				_hidden_under.erase(cell)
				if is_instance_valid(under):
					(under as GreyboxPieceTile).visible = true
		elif _tiles.has(cell):
			tile = _tiles[cell]
			_tiles.erase(cell)
		if tile == null or not is_instance_valid(tile):
			continue
		var is_orb: bool = orbs.has(cell)
		_throw_tile(tile as GreyboxPieceTile, dirs[cell], float(delays[k]), float(step.get("orb_throw", step.throw)) if is_orb else float(step.throw), float(step.get("orb_reach", 10.0)) if is_orb else float(step.reach))


## IR-349: one thrown piece. It follows the real clock (like _pop_tile), so a long first frame does not push the throw ahead of the refill that starts at the same time.
func _throw_tile(t: GreyboxPieceTile, dir: Vector2, delay: float, dur: float, reach: float) -> void:
	_dying.append(t)
	MotionRegistry.end_all(t)
	t.set_moving(false)
	var home: Vector2 = t.position
	if delay <= 0.0:
		_to_fade_layer(t)
	var tw: Tween = t.create_tween()
	_claim_position(t, tw)
	var began: int = Time.get_ticks_msec()
	tw.tween_method(func(_beat: float) -> void:
		if not is_instance_valid(t):
			return
		var share: float = clampf((float(Time.get_ticks_msec() - began) / 1000.0 - delay) / maxf(dur, 0.001), 0.0, 1.0)
		if share > 0.0:
			_to_fade_layer(t)
			_write(t, home + dir * AnimationSteps.blast_offset(share, reach) * cell_size, "_throw_tile")
			t.modulate.a = AnimationSteps.blast_alpha(share)
		if share >= 1.0:
			_finish_dying(t),
		0.0, 1.0, delay + dur + 0.3)
	tw.tween_callback(func() -> void: _finish_dying(t))


## IR-349: the shock ring of the Orb + Orb blast, from the board centre outward (the pieces are thrown by the wave step).
func _play_orb_blast(step: Dictionary) -> void:
	if _fx_layer == null:
		return
	var centre: Vector2 = (Vector2(step.centre) + Vector2(0.5, 0.5)) * cell_size
	var rings: int = 6
	FireFx.wave(_fx_layer, centre, cell_size, float(step.stagger) + 0.2, rings)
	_after(0.12, func() -> void:
		if _fx_layer != null:
			FireFx.wave(_fx_layer, centre, cell_size, float(step.stagger) + 0.1, rings))


## IR-139: a glowing ball from the Orb to each target.
func _play_projectiles(list: Array) -> void:
	if _fx_layer == null:
		return
	for p in list:
		var points: Array[Vector2] = []
		for c in (p.path as Array):
			points.append(((c as Vector2) + Vector2(0.5, 0.5)) * cell_size)
		FireFx.ball(_fx_layer, points, float(p.start), float(p.duration), cell_size)


## IR-140: Jade Orb + special (IR-25). Each piece waits where it is (taken out of the falling tiles), turns into its special when its
## own ball lands, pops in (0 -> 120% -> 100%) and stays there, pulsing gently, until it takes off (IR-166).
func _play_convert(step: Dictionary) -> void:
	_play_projectiles(step.get("projectiles", []))
	var cells: Array = step.cells
	var delays: Array = step.get("delays", [])
	for i in range(cells.size()):
		var cell: Vector2i = cells[i]
		var look: Dictionary = {"kind": String(step.kinds[i]), "color": "", "item": ""}
		var tile: GreyboxPieceTile = _lift_plain(cell)
		var delay: float = float(delays[i]) if i < delays.size() else 0.0
		var tw: Tween = tile.create_tween()
		MotionRegistry.claim(tile, &"scale", tw)
		tw.tween_interval(delay)
		tw.tween_callback(func() -> void:
			tile.set_look(look)
			face_rocket(tile)
			tile.scale = Vector2.ONE * AnimationSteps.GROW_FROM
			FireFx.ring(_fx_layer, _center(cell), cell_size, 0.3))
		tw.tween_callback(func() -> void: tile.set_meta("pulse_from", _glow_time + AnimationSteps.QUIET_TIME))   # IR-187: no pulse for 0.5 s after its landing
		tw.tween_method(func(x: float) -> void: tile.scale = Vector2.ONE * AnimationSteps.grow_scale(x), 0.0, AnimationSteps.GROW_TIME, AnimationSteps.GROW_TIME)   # IR-187: 0.4 to 1.0, one tween
		tw.tween_callback(func() -> void:
			if _ghosts.get(cell) == tile:
				_converted[cell] = true)



## Takes the piece at `cell` out of the falling tiles into the waiting layer, unchanged (a new plain piece when there is none).
func _lift_plain(cell: Vector2i) -> GreyboxPieceTile:
	if not _tiles.has(cell) and _ghosts.has(cell) and is_instance_valid(_ghosts[cell]):
		return _ghosts[cell] as GreyboxPieceTile   # IR-334: the clear step already lifted this piece: keep its real picture (it used to be replaced by a grey "?")
	if not _tiles.has(cell):
		push_warning("convert: no piece on %s to convert" % cell)
		_add_tile(cell, {"kind": "plain", "color": "R", "item": ""})
	var t: GreyboxPieceTile = _tiles[cell]
	_tiles.erase(cell)
	_release_ghost(cell)
	t.reparent(_ghost_layer)
	_ghosts[cell] = t
	return t


func _glow(t: GreyboxPieceTile) -> void:
	if is_instance_valid(t):
		t.modulate = Color.WHITE   # IR-166: no flicker; a waiting special only pulses its size (see _idle_pulse)



## A waiting special takes off: it swells and fades while the beam leaves.
func _launch_ghost(cell: Vector2i, d: float) -> void:
	if not _ghosts.has(cell):
		return
	var t: GreyboxPieceTile = _ghosts[cell]
	_ghosts.erase(cell)
	_converted.erase(cell)
	var tw: Tween = t.create_tween().set_parallel(true)
	MotionRegistry.claim(t, &"scale", tw)
	MotionRegistry.claim(t, &"modulate", tw)
	tw.tween_property(t, "scale", Vector2(1.4, 1.4), maxf(d, 0.1)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(t, "modulate:a", 0.0, maxf(d, 0.1))
	tw.chain().tween_callback(t.queue_free)



## A waiting Firecracker swells (IR-140) before its blast.
func _swell_ghost(cell: Vector2i, swell: float, to_scale: float) -> void:
	if _ghosts.has(cell):
		var t: GreyboxPieceTile = _ghosts[cell]
		var tw: Tween = t.create_tween()
		MotionRegistry.claim(t, &"scale", tw)
		tw.tween_property(t, "scale", Vector2.ONE * to_scale, swell).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)



## IR-141: Rocket + Firecracker. The special at `cell` spins one full turn (speeding up); then the lines run out from the centre.
func _play_spin(step: Dictionary) -> void:
	var cell: Vector2i = step.cell
	var d: float = float(step.duration)
	var tile: Variant = _tiles.get(cell)
	if tile != null:
		var t: GreyboxPieceTile = tile
		var spin: Tween = t.create_tween()
		MotionRegistry.claim(t, &"rotation", spin)
		spin.tween_method(func(share: float) -> void:
			if is_instance_valid(t):
				t.rotation = deg_to_rad(AnimationSteps.spin_angle(share)),
			0.0, 1.0, d)
	for beam in step.beams:
		var origin: Vector2 = ((beam.origin as Vector2) + Vector2(0.5, 0.5)) * cell_size
		var a: Vector2 = ((beam.ends[0] as Vector2) + Vector2(0.5, 0.5)) * cell_size
		var b: Vector2 = ((beam.ends[1] as Vector2) + Vector2(0.5, 0.5)) * cell_size
		var vertical: bool = String(beam.direction) == "column"
		var seconds: float = float(beam.duration)
		_after(float(beam.start), func() -> void: FireFx.rocket(_fx_layer, origin, a, b, vertical, cell_size, seconds))



func _tile_anywhere(cell: Vector2i) -> Variant:
	if _is_raised(cell):
		return _ghosts[cell]   # IR-218: the lifted Crane copy reacts, not the piece that fell into its cell
	if _tiles.has(cell):
		return _tiles[cell]
	return _ghosts.get(cell)


## IR-332: the two Orbs of an Orb + Orb circle the midpoint of their cells for three rounds (steady angle, glowing, nothing else moves). One tween per Orb, claimed on the position
## so Skip or a restart ends it; at the end each Orb stands exactly on its cell again.
func _play_orb_whirl(step: Dictionary) -> void:
	var cells: Array = step.cells
	var d: float = float(step.duration)
	var rounds: int = int(step.rounds)
	for k in range(2):
		var cell: Vector2i = cells[k]
		var tile: Variant = _tile_anywhere(cell)
		if tile == null:
			continue
		var t: GreyboxPieceTile = tile
		var from: Vector2i = cell
		var other: Vector2i = cells[1 - k]
		var home: Vector2 = t.position
		MotionRegistry.end_all(t)
		t.set_glow(true)
		var tw: Tween = t.create_tween()
		_claim_position(t, tw)
		tw.tween_method(func(share: float) -> void: _whirl_to(t, from, other, share, d, rounds), 0.0, 1.0, d)
		tw.tween_callback(func() -> void:
			if is_instance_valid(t):
				_write(t, home, "_play_orb_whirl"))


## IR-331: a touched special (Rocket, Firecracker, Orb, Crane) bounces away from the source like a real object: out `distance` of a cell in `out` s, back in `back` s with one
## small overshoot, then rests where it was. No flash, no tint. The tile's own position is the base, so a lifted Crane copy bounces from where it hovers.
func _bounce_tile(step: Dictionary) -> void:
	var tile: Variant = _tile_anywhere(step.cell)
	if tile == null:
		return
	var t: GreyboxPieceTile = tile
	if t.is_moving():
		return   # IR-176: a piece that is falling or sliding is never bounced (its tween would be killed and it would stop off its cell)
	var base: Vector2 = t.position
	var dir: Vector2 = Vector2(step.dir)
	var dist: float = float(step.distance) * cell_size
	var over: float = float(step.get("overshoot", 0.0)) * cell_size
	var out_t: float = float(step.out)
	var back_t: float = float(step.back)
	var tw: Tween = t.create_tween()
	_claim_position(t, tw)
	tw.tween_property(t, "position", base + dir * dist, out_t).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(t, "position", base - dir * over, back_t * 0.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(t, "position", base, back_t * 0.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if JuiceCurves.cosmetic_keys_on() and step.has("tilt_deg"):   # v2-3: tilt away from the blast, then upright again
		var tilt: float = deg_to_rad(float(step.tilt_deg))
		var rt: Tween = t.create_tween()
		MotionRegistry.claim(t, &"rotation", rt)
		rt.tween_property(t, "rotation", tilt, out_t).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		rt.tween_property(t, "rotation", 0.0, back_t).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)



## IR-151: a hit Crane hops 12 px (back ease), flaps once (wider, then back) and waits on its cell.
func _react_crane(step: Dictionary) -> void:
	var cell: Vector2i = step.cell
	var tile: Variant = _tile_anywhere(cell)
	if tile == null:
		return
	var t: GreyboxPieceTile = tile
	if t.is_moving():
		return   # IR-176: see _bounce_tile
	var hop: float = float(step.hop_time)
	var flap: float = float(step.flap_time)
	var keys: Array = step.flap_scale
	var tw: Tween = t.create_tween()
	MotionRegistry.claim(t, &"scale", tw)
	if JuiceCurves.cosmetic_keys_on() and step.has("impact_scale") and step.has("crouch_scale"):   # v2-3: squash at contact, ease to a crouch, then flap
		var imp: Array = step.impact_scale
		var cro: Array = step.crouch_scale
		tw.tween_property(t, "scale", Vector2(float(imp[0]), float(imp[1])), hop * 0.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tw.tween_property(t, "scale", Vector2(float(cro[0]), float(cro[1])), hop * 0.65).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tw.tween_property(t, "scale:y", 1.0, flap * 0.5)
		tw.parallel().tween_property(t, "scale:x", float(keys[1]), flap * 0.5)
	else:
		tw.tween_interval(hop)   # IR-331: the hop is now the bounce of the special_bounce step (position); this step only flaps
		tw.tween_property(t, "scale:x", float(keys[1]), flap * 0.5)
	tw.tween_property(t, "scale:x", float(keys[2]), flap * 0.5)
	# round 5: the wings-flung-wide picture shows for the hop and the flap, then the Crane is itself again
	t.set_override(PieceArt.hit_texture())
	tw.tween_callback(func() -> void: t.set_override(null))



## IR-144: the Crane bump as a Newton's cradle: step 0 lunges at the Crane it touches, the others hop up and away.
func _knock_crane(step: Dictionary) -> void:
	var cell: Vector2i = step.cell
	var tile: Variant = _tiles.get(cell)
	if tile == null:
		return
	var t: GreyboxPieceTile = tile
	var toward: Vector2 = Vector2(step.from_cell - cell) if int(step.step) == 0 else Vector2(cell - step.from_cell)
	var shift: Vector2 = toward.normalized() * float(step.shift) * cell_size + Vector2(0.0, -float(step.rise) * cell_size)
	var d: float = float(step.duration)
	var curve: Dictionary = AnimationSteps.tween_curve("back")
	var tw: Tween = t.create_tween()
	_claim_position(t, tw)
	tw.tween_property(t, "position", _center(cell) + shift, d * 0.5).set_trans(curve.trans).set_ease(curve.ease)
	tw.tween_property(t, "position", _center(cell), d * 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)



## IR-152 / IR-166: a landing Crane thuds: its four neighbours are pushed out 3 px and settle back with one overshoot (back ease), and
## dust puffs. The screen does NOT shake.
func _thud(step: Dictionary) -> void:
	var cell: Vector2i = step.cell
	var curve: Dictionary = AnimationSteps.tween_curve(String(step.get("ease", "elastic")))   # the plan says "back"
	var d: float = float(step.duration)
	var unit: float = cell_size / UiLayout.CELL_SIZE
	for n in step.neighbours:
		var tile: Variant = _tiles.get(n)
		if tile == null or (tile as GreyboxPieceTile).is_moving():
			continue
		var t: GreyboxPieceTile = tile
		var base: Vector2 = _center(n)
		var tw: Tween = t.create_tween()
		_claim_position(t, tw)
		tw.tween_property(t, "position", base + Vector2(n - cell) * float(step.push_px) * unit, d * 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(t, "position", base, d * 0.75).set_trans(curve.trans).set_ease(curve.ease)
	var dust: Dictionary = step.dust
	if _fx_layer != null:
		FireFx.dust(_fx_layer, _center(dust.cell), cell_size, float(dust.life))



## The whole board shakes `px` pixels for `d` seconds, one shake at a time (the gate in _play_shake sees to that).
func _shake(d: float, px: float = 3.0) -> void:
	_stop_swaying()
	_shake_home = position
	var tw: Tween = create_tween()
	_shake_tween = tw
	_claim_position(self, tw)
	tw.tween_property(self, "position", _shake_home + Vector2(px, 0), d / 4.0)
	tw.tween_property(self, "position", _shake_home - Vector2(px, 0), d / 4.0)
	tw.tween_property(self, "position", _shake_home, d / 2.0)
	tw.tween_callback(func() -> void: _shake_tween = null)


## Ends a running shake and puts the board back on its home position.
func _stop_swaying() -> void:
	if _shake_tween != null and _shake_tween.is_valid():
		_shake_tween.kill()
		position = _shake_home
	_shake_tween = null


## IR-166: a "shake" step (the win finale, Jade Orb + Jade Orb) asks the gate; a second shake while one runs is not started.
func _play_shake(step: Dictionary) -> void:
	var d: float = float(step.get("duration", 0.25))
	if _gate.request(String(step.get("source", "")), _glow_time, d):
		_shake(d, float(step.get("px", 3.0)) * cell_size / UiLayout.CELL_SIZE)


## IR-384: shows the leftover-move counts N ... 0 one after another (`ticks` = [{t: seconds after now, value}]); a timer is a Tween on this node, so an abort or Skip clears it (_kill_pending).
func _tick_counter(ticks: Array) -> void:
	for tk in ticks:
		var value: int = int(tk.value)
		var at: float = float(tk.t)
		if at <= 0.0:
			moves_shown.emit(value)
		else:
			_after(at, func() -> void: moves_shown.emit(value))


## A Rocket (or any special) the plan puts on the board. A finale Rocket pops in over the cell it empties in the same frame (IR-162).
## IR-384: the Moves counter of a finale ticks by the first appearance's "counter_ticks" (timers), every value on screen for 2 frames or more, not once per appearance.
func _play_special(step: Dictionary, d: float) -> void:
	if step.has("counter_ticks"):
		_tick_counter(step.counter_ticks as Array)
	if String(step.get("launch", "")) == "edge":
		_show_edge_special(step)
		if step.has("counter_after") and not bool(step.get("counter_by_ticks", false)):
			moves_shown.emit(int(step.counter_after))
		return
	var cell: Vector2i = step.cell
	_remove_tile(cell)
	var t: GreyboxPieceTile = _add_tile(cell, step.look)
	if step.has("counter_after"):
		if not bool(step.get("counter_by_ticks", false)):
			moves_shown.emit(int(step.counter_after))   # IR-183: the moves counter drops by one as each Rocket appears
		t.scale = Vector2.ONE   # it stands at once, full size: no flight, no pop-in, no bounce
		return
	if step.has("grow"):   # IR-187: 0.4 to 1.0 in 0.35 s with ONE tween; no pulse until 0.5 s after it appears
		t.scale = Vector2.ONE * AnimationSteps.grow_scale(0.0)
		t.set_meta("pulse_from", _glow_time + float(step.get("quiet_until", AnimationSteps.QUIET_TIME)))
		var grow: Tween = t.create_tween()
		MotionRegistry.claim(t, &"scale", grow)
		grow.tween_method(func(x: float) -> void:
			if is_instance_valid(t):
				t.scale = Vector2.ONE * AnimationSteps.grow_scale(x), 0.0, float((step.grow as Dictionary).duration), float((step.grow as Dictionary).duration))
		return
	t.scale = Vector2(0.3, 0.3)   # any other special made by a move still pops in (IR-140)
	var tw: Tween = t.create_tween()
	MotionRegistry.claim(t, &"scale", tw)
	tw.tween_property(t, "scale", Vector2.ONE, d).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## IR-162: a finale Rocket of an edge launch pops in OUTSIDE the board, beside its row or above its column, and replaces nothing.
func _show_edge_special(step: Dictionary) -> void:
	var key: String = "%s:%d" % [String(step.get("direction", "row")), int(step.get("line", 0))]
	if _edge_tiles.has(key) and is_instance_valid(_edge_tiles[key]):
		(_edge_tiles[key] as Node).queue_free()
	var t: GreyboxPieceTile = GreyboxPieceTile.new()
	t.add_to_group("piece_pictures")
	t.size = cell_size - 6.0
	t.set_look(step.look)
	t.position = ((step.pop_pos as Vector2) + Vector2(0.5, 0.5)) * cell_size
	t.set_facing("right" if String(step.get("direction", "row")) == "row" else "down")
	_pieces_layer.add_child(t)
	_edge_tiles[key] = t
	t.scale = Vector2.ONE   # IR-168: full size at once



# ---------------------------------------------------------------- drawing

## Floor, underlays and content blockers (under the pieces). All looks come from ObstacleTheme.
func _draw() -> void:
	if board == null:
		return
	var font: Font = ThemeDB.fallback_font
	_draw_frame_lines()
	for c in drawn_background_cells():   # IR-184: a background only under a playable cell
		ObstacleTheme.draw_floor(self, _cell_rect(c), c.x, c.y)
	for cell in _obstacles.underlay:
		var u: Dictionary = _obstacles.underlay[cell]
		var u_fade: Dictionary = _fade_of("underlay", cell)
		if u_fade.is_empty():
			ObstacleTheme.draw_underlay(self, _cell_rect(cell), String(u.id), int(u.hp))
		else:
			_draw_fade(self, u_fade, 0.0)
	for key in _obstacles.content:
		var c: Dictionary = _obstacles.content[key]
		var rect: Rect2i = c.rect
		if _opened_gourds.has(rect.position):
			continue   # its open picture is fading out on the effects layer
		var r: Rect2 = Rect2(Vector2(rect.position) * cell_size, Vector2(rect.size) * cell_size).grow(-3.0)
		if _cart_wobble.has(key):
			c = _shaken(c, _cart_wobble[key] as Dictionary)   # IR-214: a copy with each shaking piece's sideways push
		if _lantern_fades.has(key):
			continue   # drawn by _draw_lantern_fades below
		var c_fade: Dictionary = _fade_of("content", key)
		if c_fade.is_empty():
			ObstacleTheme.draw_content(self, r, c, font, ObstacleTheme.fragment_pulse(_glow_time))
		else:
			_draw_fade(self, c_fade, 3.0)
			if bool(c.get("fragment", false)) and ObstacleTheme.has_art(ObstacleTheme.fragment_key()):
				ObstacleTheme.draw_fragment_badge(self, r, ObstacleTheme.fragment_pulse(_glow_time))
	_draw_lantern_fades(self)



## Overlays (moss over a piece) and the selected cell, drawn above the pieces.
func _draw_overlays() -> void:
	if board == null:
		return
	var font: Font = ThemeDB.fallback_font
	for cell in _obstacles.overlay:
		var o: Dictionary = _obstacles.overlay[cell]
		var o_fade: Dictionary = _fade_of("overlay", cell)
		if o_fade.is_empty():
			ObstacleTheme.draw_overlay(_overlay_layer, _cell_rect(cell).grow(-2.0), String(o.id), int(o.hp), font)
		else:
			_draw_overlay_fade(o_fade, cell, o)
	for cell in _armed:   # IR-156: a special a lift now would bump glows
		_overlay_layer.draw_rect(_cell_rect(cell), Color(1.0, 0.85, 0.2, 0.35), true)
	for cell in highlighted:
		_overlay_layer.draw_rect(_cell_rect(cell), HIGHLIGHT_COLOR, true)
	if selected != NO_CELL:
		_overlay_layer.draw_rect(_cell_rect(selected), SELECT_COLOR, false, 3.0)


func _cell_rect(cell: Vector2i) -> Rect2:
	return Rect2(Vector2(cell) * cell_size, Vector2(cell_size, cell_size))


# ---------------------------------------------------------------- the pull (IR-156)
# While the finger is down and has moved, the piece is drawn stretched toward the neighbour like a rubber band, and the
# specials a lift now would bump glow. Looks only: TensionView and DragRules decide the numbers.

var _pull_tile: GreyboxPieceTile = null
var _pull_cell: Vector2i = NO_CELL
var _armed: Array[Vector2i] = []


## Called on every finger move: `delta` = finger now minus where it went down (pixels).
func pull_update(from: Vector2i, delta: Vector2) -> void:
	if board == null or not _tiles.has(from) or not board.has_item(from.x, from.y) or board.is_locked(from.x, from.y):
		return
	var r: Dictionary = DragRules.resolve(from, delta, cell_size)
	var to: Vector2i = r.to
	var tile: GreyboxPieceTile = _tiles[from]
	if _pull_tile != tile:
		pull_end(false)
		_pull_tile = tile
		_pull_cell = from
		tile.z_index = 1
		MotionRegistry.end_all(tile)
		if is_instance_valid(tile.move_tween):
			tile.move_tween.kill()
	var d: float = float(r.d)
	var axis: Vector2 = Vector2(to - from)
	_write(tile, _center(from) + axis * TensionView.stretch_offset(d) * cell_size, "tension")
	_set_armed(TensionView.armed_cells(board, from, to, d))


## The finger lifted. `snap_back`: the piece slides home in 0.2 s; otherwise the swap's own animation takes over from where it is.
func pull_end(snap_back: bool) -> void:
	_set_armed([] as Array[Vector2i])
	if _pull_tile == null:
		return
	var tile: GreyboxPieceTile = _pull_tile
	_pull_tile = null
	if not is_instance_valid(tile):
		return
	if snap_back:
		var tw: Tween = tile.create_tween()
		_track_move(tile, tw)
		tw.tween_property(tile, "position", _center(_pull_cell), 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.finished.connect(func() -> void:
			if is_instance_valid(tile):
				tile.z_index = 0)
	else:
		tile.z_index = 0


## The specials that glow now (a bump would set them off); the rest stop glowing.
func _set_armed(cells: Array[Vector2i]) -> void:
	for c in _armed:
		if not cells.has(c) and _tiles.has(c):
			(_tiles[c] as GreyboxPieceTile).modulate = Color.WHITE
	for c in cells:
		if _tiles.has(c) and not _is_special_cell(c):   # IR-331: a special is never tinted
			(_tiles[c] as GreyboxPieceTile).modulate = Color(1.6, 1.5, 0.9)
	_armed = cells
	_overlay_layer.queue_redraw()


# ---------------------------------------------------------------- the board's shape (IR-184)

## The frame lines of a board that is not a full rectangle: one short bar along each side of a playable cell that faces a void cell
## or the outside. A full board keeps the screen's nine-patch frame (the same outline), so nothing is drawn here for it.
const FRAME_BAR: float = 10.0

func drawn_frame_segments() -> Array:
	if board == null:
		return []
	return BoardFrame.frame_segments(BoardFrame.rows_of(board))


## The cells that get a floor picture (the playable ones).
func drawn_background_cells() -> Array[Vector2i]:
	if board == null:
		return [] as Array[Vector2i]
	return BoardFrame.background_cells(BoardFrame.rows_of(board))


func _draw_frame_lines() -> void:
	var rows: Array[String] = BoardFrame.rows_of(board)
	if BoardFrame.is_full(rows):
		return
	var w: float = FRAME_BAR
	for s in BoardFrame.frame_segments(rows):
		var r: Rect2 = _cell_rect(s.cell)
		var bar: Rect2
		match String(s.side):
			"top":
				bar = Rect2(r.position.x - w, r.position.y - w, r.size.x + 2.0 * w, w)
			"bottom":
				bar = Rect2(r.position.x - w, r.end.y, r.size.x + 2.0 * w, w)
			"left":
				bar = Rect2(r.position.x - w, r.position.y - w, w, r.size.y + 2.0 * w)
			_:
				bar = Rect2(r.end.x, r.position.y - w, w, r.size.y + 2.0 * w)
		draw_rect(bar, UiKit.BROWN, true)


# ---------------------------------------------------------------- the picture count (IR-177)

## A picture that was popping or collecting is gone: forget it and free it.
func _finish_dying(t: Node) -> void:
	_dying.erase(t)
	if is_instance_valid(t):
		t.queue_free()


## Frees every picture still popping or collecting (their tweens were killed by Skip, the watchdog or a new board).
func _free_dying() -> void:
	for t in _dying:
		if is_instance_valid(t):
			(t as Node).queue_free()
	_dying.clear()


## Empties the piece layers completely, orphans the table lost included (a level ends or restarts).
func _free_every_picture() -> void:
	_tiles.clear()
	_free_dying()
	for layer in [_fade_layer, _pieces_layer, _ghost_layer]:
		if layer == null:
			continue
		for child in layer.get_children():
			MotionRegistry.end_all(child)
			layer.remove_child(child)
			child.queue_free()
	_ghosts.clear()
	_converted.clear()
	_hidden_under.clear()
	_edge_tiles.clear()


## Every picture node of the group "piece_pictures" under this view, not counting the ones queued for deletion.
func picture_nodes() -> Array[Node2D]:
	var out: Array[Node2D] = []
	if not is_inside_tree():
		return out
	for n in get_tree().get_nodes_in_group("piece_pictures"):
		if is_ancestor_of(n) and not n.is_queued_for_deletion():
			out.append(n as Node2D)
	return out


func view_piece_picture_count() -> int:
	return picture_nodes().size()


## Instance ids of the pictures this view knows and owns: on its cells, waiting specials, edge Rockets, pictures popping out.
func owned_pictures() -> Dictionary:
	var out: Dictionary = {}
	for t in _tiles.values():
		if is_instance_valid(t):
			out[(t as Node).get_instance_id()] = true
	for t in _ghosts.values():
		if is_instance_valid(t):
			out[(t as Node).get_instance_id()] = true
	for t in _edge_tiles.values():
		if is_instance_valid(t):
			out[(t as Node).get_instance_id()] = true
	for t in _dying:
		if is_instance_valid(t):
			out[(t as Node).get_instance_id()] = true
	return out


## True when the cell's picture is a real node in the tree (not freed, not queued for deletion).
func has_live_picture(cell: Vector2i) -> bool:
	var t: Variant = _tiles.get(cell)
	return t != null and is_instance_valid(t) and not (t as Node).is_queued_for_deletion() and (t as Node).is_inside_tree()


## Puts a fresh picture on the cell (the old table entry, if any, goes).
func rebuild_picture(cell: Vector2i, look: Dictionary) -> void:
	if _tiles.has(cell):
		var old: Variant = _tiles[cell]
		_tiles.erase(cell)
		if is_instance_valid(old):
			(old as Node).queue_free()
	_add_tile(cell, look)


## IR-177: frees extra pictures and rebuilds missing ones (ViewAudit); the queue calls it after every move and after a watchdog fire.
func audit_pictures() -> Dictionary:
	return ViewAudit.run(self, level_id)


func is_pulling() -> bool:
	return _pull_tile != null


# ---------------------------------------------------------------- Peach Toss line preview (IR-194)
# When the Peach Toss pop-up opens, the 4 lines through the tapped cell are drawn as highlighted arrows. ONE node draws all four
# (made once, hidden when not needed, no node per line). The cells come from BoosterService.peach_line_cells, the same function the use calls.

const PREVIEW_COLORS: Dictionary = {   # PROVISIONAL (OQ-275): rose red and gold, as the Peach Toss arrows of the UI kit; one colour per line
	"row": Color("E0566A"), "col": Color("F2B84B"), "diag_down_right": Color("D8466A"), "diag_down_left": Color("E8A23A"),
}
const PREVIEW_BAND_ALPHA: float = 0.30
const PREVIEW_BRIGHT_ALPHA: float = 0.55

var _preview_node: Node2D = null
var _preview: Dictionary = {}   # {} = hidden, else line -> {"cells", "arrows", "bright"} plus "tapped" -> cell


## Draws the 4 lines through `cell` (the pop-up just opened over it).
func show_line_preview(cell: Vector2i) -> void:
	if board == null:
		return
	var data: Dictionary = {}
	for line in BoosterService.PEACH_LINES:
		var cells: Array[Vector2i] = BoosterService.peach_line_cells(board, cell, line)
		var ends: Array[Vector2i] = []
		if not cells.is_empty():
			ends = [cells[0], cells[cells.size() - 1]]
		data[line] = {"cells": cells, "arrows": ends, "bright": false}
	data["tapped"] = cell
	_preview = data
	if _preview_node == null:
		_preview_node = Node2D.new()
		_preview_node.name = "LinePreview"
		_preview_node.z_index = 20
		add_child(_preview_node)
		_preview_node.draw.connect(_draw_line_preview)
	_preview_node.visible = true
	_preview_node.queue_redraw()


## Takes the preview away in this call.
func hide_line_preview() -> void:
	_preview = {}
	if _preview_node != null:
		_preview_node.visible = false
		_preview_node.queue_redraw()


## {} while hidden; else line -> {"cells", "arrows": [first, last], "bright"} for each Peach Toss line, and "tapped" -> the tapped cell.
func line_preview() -> Dictionary:
	return _preview.duplicate(true)


## The pressed line's preview is brighter; "" clears.
func set_line_pressed(line: String) -> void:
	if _preview.is_empty():
		return
	for l in BoosterService.PEACH_LINES:
		if _preview.has(l):
			_preview[l]["bright"] = (l == line)
	if _preview_node != null:
		_preview_node.queue_redraw()


## How many nodes the preview owns now (0 while hidden).
func line_preview_node_count() -> int:
	return 1 if (not _preview.is_empty() and _preview_node != null) else 0


func _draw_line_preview() -> void:
	if _preview.is_empty():
		return
	for line in BoosterService.PEACH_LINES:
		var entry: Dictionary = _preview[line]
		var cells: Array = entry.cells
		if cells.is_empty():
			continue
		var color: Color = PREVIEW_COLORS[line]
		var bright: bool = bool(entry.bright)
		var band: Color = Color(color, PREVIEW_BRIGHT_ALPHA if bright else PREVIEW_BAND_ALPHA)
		var width: float = cell_size * (0.5 if bright else 0.38)
		var first: Vector2 = BoardInput.cell_center(cells[0], cell_size)
		var last: Vector2 = BoardInput.cell_center(cells[cells.size() - 1], cell_size)
		if cells.size() > 1:
			_preview_node.draw_line(first, last, band, width, true)
			var dir: Vector2 = (last - first).normalized()
			_draw_arrow_head(last, dir, color, bright)
			_draw_arrow_head(first, -dir, color, bright)
		else:
			_preview_node.draw_circle(first, cell_size * 0.22, band)   # a marked cell without a body
	var tapped: Vector2 = BoardInput.cell_center(_preview.tapped, cell_size)
	_preview_node.draw_arc(tapped, cell_size * 0.42, 0.0, TAU, 32, Color(1.0, 0.95, 0.6, 0.9), 3.0, true)


func _draw_arrow_head(base: Vector2, dir: Vector2, color: Color, bright: bool) -> void:
	var side: Vector2 = Vector2(-dir.y, dir.x)
	var half: float = cell_size * 0.26
	var tip: Vector2 = base + dir * (cell_size * 0.34)
	_preview_node.draw_colored_polygon(PackedVector2Array([tip, base + side * half, base - side * half]), Color(color, 0.95 if bright else 0.8))


# ---------------------------------------------------------------- pillar hits and collapse (IR-201), gourd burst (IR-203)

## IR-201: one burst of rock chunks (fx_break_rock) from the middle of a hit pillar's footprint.
func _rock_burst(cells: Array) -> void:
	if _fx_layer == null or cells.is_empty():
		return
	var middle: Vector2 = Vector2.ZERO
	for c in cells:
		middle += Vector2(c as Vector2i)
	middle /= float(cells.size())
	var chunks: Array[Dictionary] = AnimationSteps.chunk_particles(cells[0] as Vector2i, "OB06")
	for p in chunks:
		p["origin"] = middle
	DebrisFx.start(_fx_layer, chunks, cell_size)


## IR-201: the pillar's blocks (slices of its crumbling picture) break away one after another, top block first (the left block of a
## sideways pillar): each shakes loose, tips, drops a little and fades, with a puff of rock chunks. The model's cells are already empty.
func _play_collapse(step: Dictionary) -> void:
	if _fx_layer == null:
		return
	var rect: Rect2i = step.rect
	var pieces: Array = step.collapse
	var n: int = pieces.size()
	var tall: bool = rect.size.y >= rect.size.x
	var whole: Rect2 = Rect2(Vector2(rect.position) * cell_size, Vector2(rect.size) * cell_size).grow(-3.0)
	var texture: Texture2D = ObstacleTheme.art_texture("OB06_cap_crumbling")
	for i in range(n):
		var piece: Dictionary = pieces[i]
		var slice: Rect2
		var region: Rect2 = Rect2()
		if tall:
			slice = Rect2(whole.position.x, whole.position.y + whole.size.y / n * i, whole.size.x, whole.size.y / n)
		else:
			slice = Rect2(whole.position.x + whole.size.x / n * i, whole.position.y, whole.size.x / n, whole.size.y)
		if texture != null:
			var tw_px: float = texture.get_width()
			var th_px: float = texture.get_height()
			region = Rect2(0.0, th_px / n * i, tw_px, th_px / n)
		var node: Node2D = Node2D.new()
		node.position = slice.get_center()
		var turned: bool = not tall
		node.draw.connect(func() -> void:
			if texture == null:
				return
			if turned:
				node.draw_set_transform(Vector2.ZERO, -PI / 2.0)
				node.draw_texture_rect_region(texture, Rect2(-slice.size.y / 2.0, -slice.size.x / 2.0, slice.size.y, slice.size.x), region)
			else:
				node.draw_texture_rect_region(texture, Rect2(-slice.size.x / 2.0, -slice.size.y / 2.0, slice.size.x, slice.size.y), region))
		_fx_layer.add_child(node)
		var start: float = float(piece.start)
		var length: float = float(piece["end"]) - start
		var side: float = 1.0 if i % 2 == 0 else -1.0
		var tween: Tween = node.create_tween()
		tween.tween_interval(start)
		tween.tween_callback(_rock_burst.bind([Vector2i(rect.position.x + (0 if tall else i), rect.position.y + (i if tall else 0))]))
		tween.set_parallel(true)
		tween.tween_property(node, "position:y", node.position.y + cell_size * 0.8, length).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tween.tween_property(node, "position:x", node.position.x + side * cell_size * 0.2, length)
		tween.tween_property(node, "rotation", 0.6 * side, length).set_ease(Tween.EASE_IN)
		tween.tween_property(node, "scale", Vector2(0.75, 0.75), length)
		tween.tween_property(node, "modulate:a", 0.0, length * 0.5).set_delay(length * 0.5)   # solid while it breaks away, then gone
		tween.chain().tween_callback(node.queue_free)


## IR-203: the water burst of an opening gourd.
func _water_burst(cell: Vector2i, duration: float) -> void:
	if _fx_layer != null:
		WaterBurstFx.start(_fx_layer, _center(cell), cell_size, duration)


# ---------------------------------------------------------------- the harvest cart (IR-214)

## A tap on the screen at `cell`: when it lands on a cart that still holds a tied piece, the tied pieces wobble. Looks only (no move is spent).
func cart_tap(cell: Vector2i) -> void:
	var step: Dictionary = CartView.tap_step(_obstacles, cell)
	if not step.is_empty():
		_start_cart_wobble(step)


func _start_cart_wobble(step: Dictionary) -> void:
	_cart_wobble[step.cell] = {"slots": step.slots, "time": 0.0, "duration": float(step.duration), "px": float(step.px) * cell_size / 64.0}
	queue_redraw()


## Moves every running shake on by `delta` seconds; the blocker layer is redrawn while one runs.
func _run_cart_wobble(delta: float) -> void:
	if _cart_wobble.is_empty():
		return
	for key in _cart_wobble.keys():
		var s: Dictionary = _cart_wobble[key]
		s.time = float(s.time) + delta
		if float(s.time) >= float(s.duration):
			_cart_wobble.erase(key)
	queue_redraw()


## A copy of a cart's content with "shake" = {slot: pixels sideways} for the pieces that are wobbling now.
func _shaken(content: Dictionary, shake: Dictionary) -> Dictionary:
	var out: Dictionary = content.duplicate()
	var push: Dictionary = {}
	for slot in shake.slots as Array:
		push[int(slot)] = CartView.shake_offset(float(shake.time), float(shake.px), float(shake.duration)) * (1.0 if int(slot) % 2 == 0 else -1.0)
	out["shake"] = push
	return out


func _cart_footprint(step: Dictionary) -> Rect2:
	var rect: Rect2 = Rect2(Vector2(step.cell) * cell_size, Vector2(cell_size, cell_size))
	if step.has("cells"):
		for c in step.cells as Array:
			rect = rect.merge(_cell_rect(c))
	elif BoardSnapshot.content_key_at(_obstacles, step.cell) != null:
		var r: Rect2i = _obstacles.content[BoardSnapshot.content_key_at(_obstacles, step.cell)].rect
		rect = Rect2(Vector2(r.position) * cell_size, Vector2(r.size) * cell_size)
	else:
		rect = Rect2(Vector2(step.cell) * cell_size, Vector2(2, 2) * cell_size)
	return rect


## A freed piece: its compartment empties on the picture, the bar drops away and the piece flies up and out with a sparkle.
func _play_cart_free(step: Dictionary) -> void:
	var footprint: Rect2 = _cart_footprint({"cell": step.cell})
	BoardSnapshot.apply_step(_obstacles, step)
	_redraw_all()
	if _fx_layer == null:
		return
	var to: Vector2 = Vector2(footprint.get_center().x, -cell_size * 1.5)
	CartFx.free_piece(_roll_layer if _roll_layer != null else _fx_layer, footprint, int(step.slot), String(step.color), to, cell_size, float(step.get("duration", 0.5)))


## The finished cart: it leaves the picture and an effect copy rolls off to the nearer side.
func _play_cart_roll_off(step: Dictionary) -> void:
	var footprint: Rect2 = _cart_footprint(step)
	BoardSnapshot.apply_step(_obstacles, step)
	_redraw_all()
	if _fx_layer == null:
		return
	var board_rect: Rect2 = Rect2(Vector2.ZERO, board_pixel_size())
	CartFx.roll_off(_roll_layer if _roll_layer != null else _fx_layer, footprint, board_rect, String(step.get("roll_to", "left")), cell_size, float(step.get("duration", CartView.ROLL_SECONDS)))


# ---------------------------------------------------------------- the fade layer (IR-223)

## A picture that is popping, gliding into a made special or being collected moves to the fade layer (under every live piece) and leaves the group
## "piece_pictures" for "dying_pictures": a piece may fall into its cell at once and the dying picture never covers it. Looks only.
func _to_fade_layer(t: Node2D) -> void:
	if _fade_layer == null or not is_instance_valid(t):
		return
	if t.get_parent() != _fade_layer:
		t.reparent(_fade_layer)
	t.z_index = 0
	t.remove_from_group("piece_pictures")
	t.add_to_group("dying_pictures")


## How many pictures the fade layer holds (0 when no move is playing).
func fade_layer_count() -> int:
	if _fade_layer == null:
		return 0
	var n: int = 0
	for c in _fade_layer.get_children():
		if not c.is_queued_for_deletion():
			n += 1
	return n


## The draw order of a picture node: its z_index first, then where its layer sits among the view's layers (fade layer first), then its place in the layer.
func _draw_order(n: Node2D) -> int:
	var top: Node = n
	while top != null and top.get_parent() != self:
		top = top.get_parent()
	var layer_index: int = top.get_index() if top != null else 0
	return n.z_index * 100000 + layer_index * 1000 + mini(n.get_index(), 999)


# ---------------------------------------------------------------- obstacle cross-fade (IR-225)

func _now() -> float:
	return float(Time.get_ticks_msec()) / 1000.0


## A hit that changes an obstacle's picture: its old picture fades out while the new one fades in (0.12 s, the cell pops to 1.08). Called BEFORE the obstacle copy changes.
func _start_fade(step: Dictionary) -> void:
	var rec: Dictionary = ObstacleFade.record(_obstacles, step) if float(step.get("duration", 0.0)) > 0.0 else {}   # a step snapped by the 3 s cap (duration 0) changes at once
	var tag: String = "%s@%s" % [step.get("layer", ""), step.cell]
	for i in range(_fades.size() - 1, -1, -1):
		if "%s@%s" % [_fades[i].rec.layer, _fades[i].rec.cell] == tag:
			_fades.remove_at(i)
	if rec.is_empty():
		return
	_fades.append({"rec": rec, "start": _now() + float(step.get("fade_delay", 0.0))})
	_redraw_all()


## Ends finished fades and redraws while any runs.
func _run_fades() -> void:
	if _fades.is_empty() and _lantern_fades.is_empty():
		return
	var now: float = _now()
	for i in range(_fades.size() - 1, -1, -1):
		if now >= float(_fades[i].start) + ObstacleFade.length(_fades[i].rec) + 0.0001:
			_fades.remove_at(i)
	for cell in _lantern_fades.keys():
		if now >= float(_lantern_fades[cell].start) + ObstacleFade.DURATION + 0.0001:
			_lantern_fades.erase(cell)
	_redraw_all()


## The running fade of the obstacle `layer` at `cell` (its own cell), or {}.
func _fade_of(layer: String, cell: Vector2i) -> Dictionary:
	for f in _fades:
		if String(f.rec.layer) == layer and (f.rec.cell as Vector2i) == cell:
			return f
	return {}


## Draws what a running fade shows now onto `canvas` (cell units to pixels), shrunk by `inset` pixels as the normal obstacle drawing is.
func _draw_fade(canvas: CanvasItem, fade: Dictionary, inset: float) -> void:
	var pivot: Vector2 = (fade.rec.centre as Vector2) * cell_size
	for p in ObstacleFade.shown(fade.rec, _now(), float(fade.start)):
		var r: Rect2 = Rect2((p.rect as Rect2).position * cell_size, (p.rect as Rect2).size * cell_size).grow(-inset)
		ObstacleTheme.draw_faded(canvas, String(p.key), r, bool(p.turned), float(p.alpha), float(p.scale), pivot)


## IR-225: every obstacle picture on the board now, [{cell, key, alpha, scale, role}] (role "old" / "new" while a fade runs, else "only"). The tests read it.
func obstacle_pictures() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for layer in ["underlay", "content", "overlay"]:
		var group: Dictionary = _obstacles.get(layer, {})
		for key in group:
			if layer == "content" and _lantern_fades.has(key):
				for p in PictureTimeline.lantern_fade_shown(_lantern_fades[key], _now()):
					out.append({"cell": key, "key": p.key, "alpha": p.alpha, "scale": p.scale, "role": p.role})
				continue
			if layer == "content" and String(group[key].get("id", "")) == "OB08":
				for p in _lantern_layers(group[key]):
					out.append({"cell": key, "key": p.key, "alpha": p.alpha, "scale": 1.0, "role": "only"})
				continue
			var fade: Dictionary = _fade_of(layer, key)
			if not fade.is_empty():
				for p in ObstacleFade.shown(fade.rec, _now(), float(fade.start)):
					out.append({"cell": key, "key": p.key, "alpha": p.alpha, "scale": p.scale, "role": p.role})
				continue
			for p in ObstacleFade.pictures(layer, key, group[key]):
				out.append({"cell": key, "key": p.key, "alpha": 1.0, "scale": 1.0, "role": "only"})
	for cell in _lantern_fades:   # a lit lantern is gone from the copy but still fading
		if not _obstacles.content.has(cell):
			for p in PictureTimeline.lantern_fade_shown(_lantern_fades[cell], _now()):
				out.append({"cell": cell, "key": p.key, "alpha": p.alpha, "scale": p.scale, "role": p.role})
	return out


## Moss (OB03) cross-fading: its see-through wash changes with the layers left, so the wash eases from the old value to the new one while the frame pictures fade.
func _draw_overlay_fade(fade: Dictionary, cell: Vector2i, entry: Dictionary) -> void:
	if String(entry.id) == "OB03":
		var k: float = clampf((_now() - float(fade.start)) / ObstacleFade.DURATION, 0.0, 1.0)
		var wash: float = lerpf(ObstacleTheme.moss_wash_alpha(int(fade.rec.get("old_hp", entry.hp))), ObstacleTheme.moss_wash_alpha(int(entry.hp)), k)
		var rect: Rect2 = _cell_rect(cell).grow(-2.0)
		var box: StyleBoxFlat = StyleBoxFlat.new()
		box.bg_color = Color(ObstacleTheme.MOSS_WASH, wash)
		box.set_corner_radius_all(int(rect.size.x * 0.12))
		_overlay_layer.draw_style_box(box, rect.grow(-rect.size.x * ObstacleTheme.MOSS_WASH_INSET))
	_draw_fade(_overlay_layer, fade, 2.0)


# ---------------------------------------------------------------- hero booster effects (IR-226 to IR-230)

## A shuffled piece's new picture grows in from 0.6 (the Fan's sweep calls this row by row, IR-230).
func _show_shuffled(cell: Vector2i, look: Dictionary, grow_time: float) -> void:
	_remove_tile(cell)
	var t: GreyboxPieceTile = _add_tile(cell, look)
	t.scale = Vector2(0.6, 0.6)
	var grow: Tween = t.create_tween()
	MotionRegistry.claim(t, &"scale", grow)
	grow.tween_property(t, "scale", Vector2.ONE, grow_time)


func _booster_node(spec: Dictionary) -> void:
	var node: BoosterFx = FxPool.acquire("booster") as BoosterFx
	_fx_layer.add_child(node)
	node.play(spec)


## The booster step: the icon pops over the target (0.3 s), then the four pictures play where the plan says. Every picture is a pooled BoosterFx on the effects layer; Skip releases them.
func _play_booster(step: Dictionary) -> void:
	if _fx_layer == null or board == null:
		return
	var cs: float = cell_size
	var board_centre: Vector2 = Vector2(float(board.width), float(board.height)) * cs / 2.0
	var ann: Dictionary = step.announce
	var icon_centre: Vector2 = board_centre if bool(ann.at_board_centre) else _center(ann.cell)
	var icon: Texture2D = UiArt.texture("booster_" + String(step.name))
	var ann_end: float = float(ann.start) + float(ann.duration)
	if icon != null:
		_booster_node({"seq": [{"name": "icon", "tex": icon, "start": float(ann.start), "end": ann_end, "size": cs * 1.6, "centre": icon_centre}],
			"pop": {"from": float(ann.from_scale), "to": float(ann.to_scale), "grow": 0.16, "shrink": 0.08}, "end": ann_end})
	var frames: Array = step.frames
	var name: String = String(step.name)
	var peach: Dictionary = step.get("flight", {})
	var sweep: Dictionary = step.get("sweep", {})
	if name == "peach_toss" and not (peach.cells as Array).is_empty():
		_play_peach(step, peach)
	else:
		for k in range(frames.size()):
			var f: Dictionary = frames[k]
			var px: float = cs * float(f.get("size_cells", 1.0))
			var centre: Vector2 = _center(f.cell)
			var entry: Dictionary = {"name": String(f.key), "tex": FxArt.texture_for_size("fx_" + String(f.key), px), "start": float(f.start), "end": float(f.start) + float(f.duration), "size": px}
			if name == "hoof_tap":
				centre = Vector2(centre.x, (float(f.flat_top_row) - BoosterPlan.HOOF_CUT * float(f.size_cells) + float(f.size_cells) / 2.0) * cs)
				entry["top_fade"] = f.top_fade
			elif name == "feather_fan":
				centre = Vector2(board_centre.x, cs * 0.5)
			entry["centre"] = centre
			var spec: Dictionary = {"seq": [entry], "end": float(entry.end)}
			if name == "feather_fan" and k == 3:
				entry.erase("centre")
				spec["path"] = {"points": [Vector2(board_centre.x, cs * 0.5), Vector2(board_centre.x, (float(board.height) - 0.5) * cs)], "times": [float(sweep.start), float(sweep.start) + float(sweep.duration)]}
			if f.has("fade"):
				entry["end"] = float(entry.end) + float(f.fade)
				spec["end"] = float(entry.end)
				spec["fade"] = {"start": float(f.start) + float(f.duration), "duration": float(f.fade)}
			_booster_node(spec)
	var ring: Dictionary = step.get("shockwave", {})
	if not ring.is_empty():
		var tex: Texture2D = FxArt.texture_for_size("fx_shockwave", cs * float(ring.to_cells))
		_booster_node({"seq": [{"name": "shockwave", "tex": tex, "start": float(ring.start), "end": float(ring.start) + float(ring.duration), "size": cs, "centre": _center(ring.cell)}],
			"grow_size": {"from": float(ring.from_cells), "to": float(ring.to_cells), "alpha": true}, "tint": Color(1.0, 0.92, 0.7, 0.9), "end": float(ring.start) + float(ring.duration)})


## Peach Toss: ONE peach (IR-229): wound up on the first cell, smeared for two frames as it leaves, flying along the line at the Rocket beam's pace, and bursting on the last cell.
func _play_peach(step: Dictionary, flight: Dictionary) -> void:
	var cs: float = cell_size
	var frames: Array = step.frames
	var cells: Array = flight.cells
	var times: Array = flight.times
	var px: float = cs * float(frames[0].get("size_cells", 1.6))
	var points: Array[Vector2] = []
	for c in cells:
		points.append(_center(c))
	var launch: float = float(times[0])
	var landing: float = float(times[times.size() - 1])
	var smear_end: float = minf(launch + float(frames[2].duration), landing)
	var burst_end: float = landing + float(frames[3].duration)
	var seq: Array[Dictionary] = [
		{"name": "peach_1", "tex": FxArt.texture_for_size("fx_peach_1", px), "start": float(frames[0].start), "end": launch, "size": px, "centre": points[0]},
		{"name": "peach_3", "tex": FxArt.texture_for_size("fx_peach_3", px), "start": launch, "end": smear_end, "size": px},
		{"name": "peach_2", "tex": FxArt.texture_for_size("fx_peach_2", px), "start": smear_end, "end": maxf(landing, smear_end + 0.001), "size": px},
		{"name": "peach_4", "tex": FxArt.texture_for_size("fx_peach_4", px), "start": maxf(landing, smear_end + 0.001), "end": burst_end + float(frames[3].fade), "size": px, "centre": points[points.size() - 1]},
	]
	_booster_node({"seq": seq, "path": {"points": points, "times": times}, "rotation": float(flight.rotation),
		"fade": {"start": burst_end, "duration": float(frames[3].fade)}, "end": burst_end + float(frames[3].fade)})


## IR-243 (iv) / IR-297: frees every rolling-cart node (Skip, the 3 s snap, abort, setup). Looks only.
func free_cart_rolls() -> void:
	if _roll_layer == null:
		return
	for n in _roll_layer.get_children():
		n.queue_free()
		_roll_layer.remove_child(n)


## IR-243 (iv): the move is over (or the next one starts): the rolls go on by themselves as free effects (kind "free").
func release_cart_rolls() -> void:
	if _roll_layer == null:
		return
	for n in _roll_layer.get_children():
		if n is CartFx:
			(n as CartFx).let_go()


## IR-332: puts one whirling Orb where it is `share` of the way through the whirl.
func _whirl_to(t: GreyboxPieceTile, from: Vector2i, other: Vector2i, share: float, d: float, rounds: int) -> void:
	if is_instance_valid(t):
		_write(t, _center(Vector2i.ZERO) + AnimationSteps.whirl_pos(from, other, share * d, d, rounds) * cell_size, "_whirl_to")


# ---------------------------------------------------------------- IR-372: no piece picture is drawn with its centre over a non-playable cell
# A piece that the logic drops straight past a void (level 36's centre block) keeps its tween, its node and its arrival time; its picture is simply not drawn while its centre is over the void
# (the plan's PictureTimeline says the same with "visible": false). Effects (beams, Crane flights, balls, debris) live in the effects layer and are not touched (OQ-398 b).
var _void_board: BoardModel = null
var _void_cells: Dictionary = {}   # cell -> true, for the board above


func _hide_over_voids() -> void:
	if board == null:
		return
	if _void_board != board:
		_void_board = board
		_void_cells.clear()
		for y in range(board.height):
			for x in range(board.width):
				if not board.is_playable(x, y):
					_void_cells[Vector2i(x, y)] = true
	if _void_cells.is_empty():
		return
	for layer in [_pieces_layer, _ghost_layer]:
		for n in (layer as Node).get_children():
			var tile: GreyboxPieceTile = n as GreyboxPieceTile
			if tile == null or tile.is_queued_for_deletion():
				continue
			var over: bool = _void_cells.has(Vector2i(int(floor(tile.position.x / cell_size)), int(floor(tile.position.y / cell_size))))
			if over and tile.visible:
				tile.visible = false
				tile.set_meta("void_hidden", true)
			elif not over and tile.has_meta("void_hidden"):
				tile.remove_meta("void_hidden")
				tile.visible = true


## IR-385: how late (seconds, 0 to 2 frames) a step with a joined fall starts against its planned time; the joined fall counts from the planned moment.
func _step_late(step: Dictionary) -> float:
	if not step.has("plan_at"):
		return 0.0
	var late: float = float(Time.get_ticks_msec() - _move_began_ms) / 1000.0 - float(step.plan_at)
	return clampf(late, 0.0, 1.0 / 30.0)


## Length of a path of positions in cells.
func _path_cells(points: Array) -> float:
	var total: float = 0.0
	for k in range(1, points.size()):
		total += (points[k] as Vector2).distance_to(points[k - 1] as Vector2)
	return total / cell_size
