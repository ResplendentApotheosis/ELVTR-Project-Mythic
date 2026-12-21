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
var _pieces_layer: Node2D
var _overlay_layer: Node2D
var _fx_layer: Node2D
var _ghosts: Dictionary = {}       # cell -> GreyboxPieceTile of a lifted special waiting to fire
var _ghost_layer: Node2D
var _target_marker: Control = null # the Crane's target while it is in the air
var _flyer: FireFx = null          # the Crane in the air
var _glow_time: float = 0.0        # seconds the view has run, for the fragment glow pulse
var _opened_gourds: Dictionary = {}   # cell -> true: gourds opened this move, no longer drawn (cleared on sync)
var _finale_flyers: Array = []     # win finale: the Rocket pictures flying in, one per leftover move
var finale_origin: Vector2 = Vector2.ZERO   # where those Rockets fly in from (board pixels), set by the screen


func _ready() -> void:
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


## Every frame, each Rocket icon is turned to face the way it should from where it is now (IR-106), so it
## flips when it falls or moves. Looks only; uses the level's declared width and height.
## It also makes every soul fragment's glow pulse slowly (looks only; the logic never animates).
func _process(delta: float) -> void:
	if board == null:
		return
	for t in _tiles.values():
		face_rocket(t as GreyboxPieceTile)
	for g in _ghosts.values():
		face_rocket(g as GreyboxPieceTile)
	_pulse_fragments(delta)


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
	if tile.is_moving():
		return
	var cell: Vector2i = Vector2i(floori(tile.position.x / cell_size), floori(tile.position.y / cell_size))
	tile.set_facing(RocketFacing.shown_facing(kind, tile.facing, cell, board.width, board.height))


## Marks `tile` as moving until tween `tw` ends. Only the newest tween of a tile clears the mark, so an older
## tween ending early cannot make a still-moving tile look at rest.
func _track_move(tile: GreyboxPieceTile, tw: Tween) -> void:
	tile.set_moving(true)
	tile.move_tween = tw
	tw.finished.connect(_end_move.bind(tile, tw))


func _end_move(tile: GreyboxPieceTile, tw: Tween) -> void:
	if is_instance_valid(tile) and tile.move_tween == tw:
		tile.move_tween = null
		tile.set_moving(false)
		face_rocket(tile)


## Shows a new board from scratch (start or retry).
func setup(new_board: BoardModel) -> void:
	board = new_board
	selected = NO_CELL
	for t in _tiles.values():
		(t as Node).queue_free()
	_tiles.clear()
	sync_to_board()


## Shows no board at all (e.g. while another level's story card plays before its board is built).
func clear() -> void:
	_clear_waiting_effects()
	for t in _tiles.values():
		(t as Node).queue_free()
	_tiles.clear()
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


## Makes the picture match the real board, with no animation.
func sync_to_board() -> void:
	if board == null:
		return
	_clear_waiting_effects()
	var wanted: Dictionary = BoardSnapshot.piece_grid(board)
	for cell in _tiles.keys():
		if not wanted.has(cell):
			_remove_tile(cell)
	for cell in wanted:
		var look: Dictionary = wanted[cell]
		if _tiles.has(cell):
			var t: GreyboxPieceTile = _tiles[cell]
			t.position = _center(cell)
			t.move_tween = null   # snapped: at rest, whatever tween was still running
			t.set_moving(false)
			t.scale = Vector2.ONE
			t.modulate = Color.WHITE
			if t.look != look:
				t.set_look(look)
		else:
			_add_tile(cell, look)
	_obstacles = BoardSnapshot.obstacle_grid(board)
	_opened_gourds.clear()
	queue_redraw()
	_overlay_layer.queue_redraw()


# ---------------------------------------------------------------- playing steps (called by AnimationQueue)

func play_step(step: Dictionary) -> void:
	var d: float = float(step.get("duration", 0.0))
	match String(step.type):
		"swap":
			_play_swap(step.from, step.to, d)
		"invalid_swap":
			_play_bounce(step.from, step.to, d)
		"clear":
			var lifted: Array = step.get("lifted", [])
			for c in lifted:
				_lift(c)   # a set-off special stays drawn, glowing, until it fires
			for c in step.cells:
				if not lifted.has(c):
					_pop_away(c, d)
		"special":
			if step.has("finale_index"):
				_free_finale_flyer(int(step.finale_index))
			_remove_tile(step.cell)
			var t: GreyboxPieceTile = _add_tile(step.cell, step.look)
			t.scale = Vector2(0.3, 0.3)
			t.create_tween().tween_property(t, "scale", Vector2.ONE, d)
		"convert":
			_play_convert(step.cells, step.kinds, d)
		"finale_intro":
			_play_finale_intro(step.cells, step.kinds, step.flights, d)
		"fall":
			_play_fall(step.moves, d)
		"spawn":
			_play_spawn(step.pieces, d)
		"fire":
			_play_fire(step, d)
		"hit":
			BoardSnapshot.apply_step(_obstacles, step)
			_flash([step.cell], d)
			_redraw_all()
		"obstacle_cleared":
			BoardSnapshot.apply_step(_obstacles, step)
			_redraw_all()
		"light_up":
			_play_light_up(step)
		"ally_free":
			_play_ally_free(step)
		"dew_given":
			BoardSnapshot.apply_step(_obstacles, step)
			_redraw_all()
			_dew_splash(step.cell, d)
		"gourd_opened":
			_gourd_pulse(step.cell, d)
		"collect":
			_collect(step.cell, d)
		"shuffle":
			for p in step.pieces:
				_remove_tile(p.cell)
				var t: GreyboxPieceTile = _add_tile(p.cell, p.look)
				t.scale = Vector2(0.6, 0.6)
				t.create_tween().tween_property(t, "scale", Vector2.ONE, d)
		"sync":
			BoardSnapshot.apply_step(_obstacles, step, board)
			sync_to_board()
		_:
			pass   # "wait" and "outcome" draw nothing


## Redraws the floor and obstacle layers. Safe on a bare view that has no layers yet.
func _redraw_all() -> void:
	queue_redraw()
	if _overlay_layer != null:
		_overlay_layer.queue_redraw()


## IR-121: a lit lantern glows, sparkles and fades over its whole footprint, once. The view keeps a copy of the lantern's picture
## for the effect, then drops it from its obstacle copy at once (as the model did). Never blocks: the next step starts on its own.
func _play_light_up(step: Dictionary) -> void:
	var cell: Vector2i = step.cell
	var key: Variant = BoardSnapshot.content_key_at(_obstacles, cell)
	var content: Dictionary = {}
	var footprint: Rect2 = Rect2(Vector2(cell) * cell_size, Vector2(cell_size, cell_size))
	if key != null:
		content = (_obstacles.content[key] as Dictionary).duplicate()
		var rect: Rect2i = content.rect
		footprint = Rect2(Vector2(rect.position) * cell_size, Vector2(rect.size) * cell_size)
	BoardSnapshot.apply_step(_obstacles, step)
	_redraw_all()
	if _fx_layer == null:
		return
	var fx: LightUpFx = LightUpFx.new()
	_fx_layer.add_child(fx)
	fx.start(footprint, content, float(step.get("glow", 0.2)), float(step.get("sparkles", 0.2)), float(step.get("fade", 0.2)), int(step.get("sparkle_count", 5)))


## IR-122: the freed pangolin says its line, then rolls along its row off the nearer side of the board. It sits on the effects
## layer (above the board), so it can leave the board's edge.
func _play_ally_free(step: Dictionary) -> void:
	if _fx_layer == null:
		return
	var cell: Vector2i = step.cell
	var edge: float = -cell_size if String(step.get("roll_to", "left")) == "left" else board_pixel_size().x + cell_size
	var fx: AllyFx = AllyFx.new()
	_fx_layer.add_child(fx)
	fx.start(_center(cell), edge, cell_size, String(step.get("line", "")), float(step.get("bubble", 0.8)), float(step.get("roll_seconds", 0.9)))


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
			Rect2(-side / 2.0, -side / 2.0, side, side), false))
	_fx_layer.add_child(open)
	var tw: Tween = open.create_tween()
	tw.tween_property(open, "modulate:a", 0.0, ObstacleTheme.GOURD_OPEN_FADE)
	tw.tween_callback(open.queue_free)


func _play_fire(step: Dictionary, d: float) -> void:
	var fire_name: String = String(step.get("name", ""))
	var cell: Vector2i = step.get("cell", NO_CELL)
	match fire_name:
		"crane_target":
			_show_target(cell)   # stays until the Crane lands
			return
		"crane_takeoff":
			_release_ghost(cell)
			_fly_crane(step, d)
			return
		"crane_landing":
			_land_crane(cell, d)
			return
	_release_ghost(cell)   # a waiting special fires from where it sat
	_flash(step.cells, d)
	if fire_name == "rocket_fire":
		_rocket_streak(cell, step.cells, String(step.get("direction", "")), d)
	elif fire_name == "blast":
		FireFx.blast(_fx_layer, _center(cell), int(step.get("size", 3)), cell_size, d)
		_shake(d)


## A bright Rocket head leaves the Rocket's cell toward both ends of its line (the step's cells) and crosses it
## end to end within the step.
func _rocket_streak(cell: Vector2i, line: Array, direction: String, d: float) -> void:
	var vertical: bool = direction == "column"
	var low: Vector2i = cell
	var high: Vector2i = cell
	for c in line:
		var v: Vector2i = c
		if (v.y if vertical else v.x) < (low.y if vertical else low.x):
			low = v
		if (v.y if vertical else v.x) > (high.y if vertical else high.x):
			high = v
	FireFx.rocket(_fx_layer, _center(cell), _center(low), _center(high), vertical, cell_size, d)


## Moves the piece at `cell` out of the normal tiles into the "waiting" layer and makes it glow.
func _lift(cell: Vector2i) -> void:
	if not _tiles.has(cell):
		return
	var t: GreyboxPieceTile = _tiles[cell]
	_tiles.erase(cell)
	_release_ghost(cell)
	t.reparent(_ghost_layer)
	_ghosts[cell] = t
	var tw: Tween = t.create_tween().set_loops()
	tw.tween_property(t, "modulate", Color(1.8, 1.8, 1.8), 0.2)
	tw.tween_property(t, "modulate", Color.WHITE, 0.2)


func _release_ghost(cell: Vector2i) -> void:
	if _ghosts.has(cell):
		(_ghosts[cell] as Node).queue_free()
		_ghosts.erase(cell)


func _clear_waiting_effects() -> void:
	for t in _ghosts.values():
		(t as Node).queue_free()
	_ghosts.clear()
	if _target_marker != null:
		_target_marker.queue_free()
		_target_marker = null
	_free_flyer()
	_free_finale_flyers()


func _show_target(cell: Vector2i) -> void:
	if cell == NO_CELL:
		return
	if _target_marker != null:
		_target_marker.queue_free()
	var m: ReferenceRect = ReferenceRect.new()
	m.editor_only = false
	m.border_color = Color(1.0, 0.9, 0.2)
	m.border_width = 4.0
	m.size = Vector2(cell_size, cell_size)
	m.position = Vector2(cell) * cell_size
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fx_layer.add_child(m)
	_target_marker = m
	var tw: Tween = m.create_tween().set_loops()
	tw.tween_property(m, "modulate:a", 0.3, 0.15)
	tw.tween_property(m, "modulate:a", 1.0, 0.15)


## The Crane leaves its cell and flies along the step's path in an arc, with a trail and (if it carries one) its
## Rocket or Firecracker riding on it. It lands on the next step.
func _fly_crane(step: Dictionary, d: float) -> void:
	var from: Vector2i = step.get("from", step.get("cell", NO_CELL))
	var target: Vector2i = step.get("to", step.get("target", NO_CELL))
	_remove_tile(from)
	_free_flyer()
	if target == NO_CELL:
		return
	var points: Array[Vector2] = []
	for c in step.get("path", [from, target]):
		points.append(_center(c))
	var carried_look: Dictionary = {}
	match String(step.get("carried", "none")):
		"rocket":
			carried_look = {"kind": "rocket_col", "color": "", "item": ""}
		"firecracker":
			carried_look = {"kind": "firecracker", "color": "", "item": ""}
	_flyer = FireFx.crane(_fx_layer, points, String(step.get("color", "")), carried_look, cell_size, d)
	if _flyer.carried != null and String(carried_look.kind) == "rocket_col":
		_flyer.carried.set_facing("up")


func _land_crane(target: Vector2i, d: float) -> void:
	if _target_marker != null:
		_target_marker.queue_free()
		_target_marker = null
	if _flyer != null:
		var f: FireFx = _flyer
		_flyer = null
		f.progress = 1.0
		f.land(d)
	if target != NO_CELL:
		_flash([target], d)
		FireFx.ring(_fx_layer, _center(target), cell_size, maxf(d, 0.25))


func _free_flyer() -> void:
	if _flyer != null and is_instance_valid(_flyer):
		_flyer.queue_free()
	_flyer = null


## Jade Orb + special (IR-25): every piece in `cells` turns into its special kind at the same moment, with a quick pop.
func _play_convert(cells: Array, kinds: Array, d: float) -> void:
	for i in range(cells.size()):
		var cell: Vector2i = cells[i]
		var color: String = ""
		if _tiles.has(cell):
			color = String((_tiles[cell] as GreyboxPieceTile).look.get("color", ""))
		var look: Dictionary = {"kind": String(kinds[i]), "color": color, "item": ""}
		var t: GreyboxPieceTile
		if _tiles.has(cell):
			t = _tiles[cell]
			t.set_look(look)
		else:
			t = _add_tile(cell, look)
		face_rocket(t)
		t.scale = Vector2(0.6, 0.6)
		var tw: Tween = t.create_tween()
		tw.tween_property(t, "scale", Vector2(1.3, 1.3), d * 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(t, "scale", Vector2.ONE, d * 0.5)
		FireFx.ring(_fx_layer, _center(cell), cell_size, maxf(d, 0.2))


## Win finale: one Rocket picture per leftover move flies from the moves counter to its cell and waits there for
## its special. `flights` = when each takes off (seconds after the start); `d` = the intro's length.
func _play_finale_intro(cells: Array, kinds: Array, flights: Array, d: float) -> void:
	_free_finale_flyers()
	for k in range(cells.size()):
		var look: Dictionary = {"kind": String(kinds[k]), "color": "", "item": ""}
		var cell: Vector2i = cells[k]
		var f: GreyboxPieceTile = FireFx.flyer_to(_fx_layer, look, finale_origin, _center(cell), cell_size, float(flights[k]), maxf(d * 0.5, 0.3))
		face_rocket(f)
		_finale_flyers.append(f)


func _free_finale_flyer(index: int) -> void:
	if index >= 0 and index < _finale_flyers.size() and is_instance_valid(_finale_flyers[index]):
		(_finale_flyers[index] as Node).queue_free()


func _free_finale_flyers() -> void:
	for f in _finale_flyers:
		if is_instance_valid(f):
			(f as Node).queue_free()
	_finale_flyers.clear()


func _play_swap(a: Vector2i, b: Vector2i, d: float) -> void:
	var ta: Variant = _tiles.get(a)
	var tb: Variant = _tiles.get(b)
	_tiles.erase(a)
	_tiles.erase(b)
	if ta != null:
		_tiles[b] = ta
		_slide(ta, _center(b), d)
	if tb != null:
		_tiles[a] = tb
		_slide(tb, _center(a), d)


func _play_bounce(a: Vector2i, b: Vector2i, d: float) -> void:
	for pair in [[a, b], [b, a]]:
		var t: Variant = _tiles.get(pair[0])
		if t == null:
			continue
		var tile: GreyboxPieceTile = t
		var tw: Tween = tile.create_tween()
		_track_move(tile, tw)
		tw.tween_property(tile, "position", _center(pair[1]), d / 2.0)
		tw.tween_property(tile, "position", _center(pair[0]), d / 2.0)


func _play_fall(moves: Array, d: float) -> void:
	# Move the tiles in the dictionary one move at a time (like the board did), then slide each
	# tile once to where it ended up.
	var moved: Array[GreyboxPieceTile] = []
	for m in moves:
		var from: Vector2i = m["from"]
		var to: Vector2i = m["to"]
		if not _tiles.has(from):
			continue
		var tile: GreyboxPieceTile = _tiles[from]
		_tiles.erase(from)
		_remove_tile(to)   # something left behind there (e.g. a special lifted by a match)
		_tiles[to] = tile
		if not moved.has(tile):
			moved.append(tile)
	for cell in _tiles:
		var tile: GreyboxPieceTile = _tiles[cell]
		if moved.has(tile):
			_slide(tile, _center(cell), d)


func _play_spawn(pieces: Array, d: float) -> void:
	for p in pieces:
		var cell: Vector2i = p.cell
		_remove_tile(cell)
		var t: GreyboxPieceTile = _add_tile(cell, p.look)
		t.position = _center(cell) - Vector2(0, cell_size)
		t.modulate.a = 0.0
		var tw: Tween = t.create_tween().set_parallel(true)
		_track_move(t, tw)
		tw.tween_property(t, "position", _center(cell), d)
		tw.tween_property(t, "modulate:a", 1.0, d)


func _pop_away(cell: Vector2i, d: float) -> void:
	if not _tiles.has(cell):
		return
	var t: GreyboxPieceTile = _tiles[cell]
	_tiles.erase(cell)
	var tw: Tween = t.create_tween()
	tw.tween_property(t, "scale", Vector2(1.2, 1.2), d / 3.0)   # GDD: pop to 120%, gone in 0.12 s
	tw.tween_property(t, "scale", Vector2.ZERO, d * 2.0 / 3.0)
	tw.tween_callback(t.queue_free)


func _collect(cell: Vector2i, d: float) -> void:
	if not _tiles.has(cell):
		return
	var t: GreyboxPieceTile = _tiles[cell]
	_tiles.erase(cell)
	var tw: Tween = t.create_tween().set_parallel(true)
	tw.tween_property(t, "scale", Vector2(1.4, 1.4), d)
	tw.tween_property(t, "modulate:a", 0.0, d)
	tw.chain().tween_callback(t.queue_free)


func _flash(cells: Array, d: float) -> void:
	for c in cells:
		var r: ColorRect = ColorRect.new()
		r.color = FLASH_COLOR
		r.size = Vector2(cell_size, cell_size)
		r.position = Vector2(c.x, c.y) * cell_size
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_fx_layer.add_child(r)
		var tw: Tween = r.create_tween()
		tw.tween_property(r, "modulate:a", 0.0, d)
		tw.tween_callback(r.queue_free)


func _shake(d: float) -> void:
	var tw: Tween = create_tween()
	var home: Vector2 = position
	tw.tween_property(self, "position", home + Vector2(4, 0), d / 4.0)
	tw.tween_property(self, "position", home - Vector2(4, 0), d / 4.0)
	tw.tween_property(self, "position", home, d / 2.0)


func _slide(tile: GreyboxPieceTile, target: Vector2, d: float) -> void:
	var tw: Tween = tile.create_tween()
	_track_move(tile, tw)
	tw.tween_property(tile, "position", target, d).set_ease(Tween.EASE_OUT)


func _add_tile(cell: Vector2i, look: Dictionary) -> GreyboxPieceTile:
	var t: GreyboxPieceTile = GreyboxPieceTile.new()
	t.size = cell_size - 6.0
	t.set_look(look)
	t.position = _center(cell)
	_pieces_layer.add_child(t)
	_tiles[cell] = t
	face_rocket(t)   # first facing comes from the creation cell, so no default flash
	return t


func _remove_tile(cell: Vector2i) -> void:
	if _tiles.has(cell):
		(_tiles[cell] as Node).queue_free()
		_tiles.erase(cell)


func _center(cell: Vector2i) -> Vector2:
	return BoardInput.cell_center(cell, cell_size)


# ---------------------------------------------------------------- drawing

## Floor, underlays and content blockers (under the pieces). All looks come from ObstacleTheme.
func _draw() -> void:
	if board == null:
		return
	var font: Font = ThemeDB.fallback_font
	for y in range(board.height):
		for x in range(board.width):
			if board.is_playable(x, y):
				ObstacleTheme.draw_floor(self, _cell_rect(Vector2i(x, y)), x, y)
	for cell in _obstacles.underlay:
		var u: Dictionary = _obstacles.underlay[cell]
		ObstacleTheme.draw_underlay(self, _cell_rect(cell), String(u.id), int(u.hp))
	for key in _obstacles.content:
		var c: Dictionary = _obstacles.content[key]
		var rect: Rect2i = c.rect
		if _opened_gourds.has(rect.position):
			continue   # its open picture is fading out on the effects layer
		var r: Rect2 = Rect2(Vector2(rect.position) * cell_size, Vector2(rect.size) * cell_size).grow(-3.0)
		ObstacleTheme.draw_content(self, r, c, font, ObstacleTheme.fragment_pulse(_glow_time))


## Overlays (moss over a piece) and the selected cell, drawn above the pieces.
func _draw_overlays() -> void:
	if board == null:
		return
	var font: Font = ThemeDB.fallback_font
	for cell in _obstacles.overlay:
		var o: Dictionary = _obstacles.overlay[cell]
		ObstacleTheme.draw_overlay(_overlay_layer, _cell_rect(cell).grow(-2.0), String(o.id), int(o.hp), font)
	for key in _obstacles.content:   # IR-112: each lantern shrine's needs row, above the pieces
		var c: Dictionary = _obstacles.content[key]
		if String(c.id) == "OB05":
			var rect: Rect2i = c.rect
			var shrine: Rect2 = Rect2(Vector2(rect.position) * cell_size, Vector2(rect.size) * cell_size)
			ObstacleTheme.draw_shrine_row(_overlay_layer, c, shrine, cell_size, board_pixel_size().y, font)
	for cell in highlighted:
		_overlay_layer.draw_rect(_cell_rect(cell), HIGHLIGHT_COLOR, true)
	if selected != NO_CELL:
		_overlay_layer.draw_rect(_cell_rect(selected), SELECT_COLOR, false, 3.0)


func _cell_rect(cell: Vector2i) -> Rect2:
	return Rect2(Vector2(cell) * cell_size, Vector2(cell_size, cell_size))
