# GUT tests for IR-179 (owner round 9 item 4, 23 Dec 2026; limits PROVISIONAL, OQ-267): no flicker. Pictures never go back and forth between frames while they move; each piece is one node,
# drawn once, filtered with mipmaps, with 2D pixel snapping off. PRESENTATION ONLY.
# Godot 4.7.2 keys, confirmed by a headless read: rendering/2d/snap/snap_2d_transforms_to_pixel (false), rendering/2d/snap/snap_2d_vertices_to_pixel (false),
# rendering/textures/canvas_textures/default_texture_filter (1 = Linear today; 2 = Linear Mipmap is the wanted value).
# NEW API (tests/API_CONTRACT.md section 48.4):
#   import flag mipmaps/generate=true on assets/board/{piece_*, special_*, item_soul_fragment, obstacle_ob11, crane_fly_*}.png.import
#   project default texture filter 2, or texture_filter = LINEAR_WITH_MIPMAPS on the piece tile or its layer (the test reads the effective value)
#   FlickerProbe (tools/timing/flicker_probe.gd, class_name FlickerProbe, all static): return_share(frames: Array) -> float (frames are Image; among pixels that change between frame n-1 and n,
#       the share whose colour is back at frame n+1 or n+2; summed over the run); report(per_move: Dictionary) -> {"worst": String, "worst_share": float, "ok": bool (every share <= 0.01)}
# Check: run res://tests/presentation/test_no_flicker_ir179.gd.
extends GutTest

const R9 := preload("res://tests/helpers/round9.gd")
const NA := preload("res://tests/helpers/new_api.gd")
const JM := preload("res://tests/helpers/juice_moves.gd")
const FP: String = "res://tools/timing/flicker_probe.gd"
const FRAME: float = 1.0 / 60.0
const PIECE_FILES: Array[String] = ["piece_r", "piece_y", "piece_b", "piece_g", "special_crane", "special_firecracker", "special_orb", "special_rocket_col", "special_rocket_row",
	"item_soul_fragment", "obstacle_ob11", "crane_fly_a", "crane_fly_b", "crane_fly_c", "crane_fly_hit"]


# ---------------------------------------------------------------- 1 settings
func test_IR179_T1_project_settings_snap_off_and_default_filter_is_linear_mipmap() -> void:
	for key in ["rendering/2d/snap/snap_2d_transforms_to_pixel", "rendering/2d/snap/snap_2d_vertices_to_pixel"]:
		assert_true(ProjectSettings.has_setting(key), "%s exists in this Godot build" % key)
		assert_false(bool(ProjectSettings.get_setting(key, false)), "%s is false" % key)
	assert_eq(int(ProjectSettings.get_setting("rendering/textures/canvas_textures/default_texture_filter", 1)), 2, "the default texture filter is Linear Mipmap (2)")


func _effective_filter(n: CanvasItem) -> int:
	var cur: Node = n
	while cur != null:
		if cur is CanvasItem and (cur as CanvasItem).texture_filter != CanvasItem.TEXTURE_FILTER_PARENT_NODE:
			return (cur as CanvasItem).texture_filter
		cur = cur.get_parent()
	match int(ProjectSettings.get_setting("rendering/textures/canvas_textures/default_texture_filter", 1)):
		0: return CanvasItem.TEXTURE_FILTER_NEAREST
		1: return CanvasItem.TEXTURE_FILTER_LINEAR
		2: return CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		_: return CanvasItem.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS


func test_IR179_T1b_a_piece_node_in_the_running_board_reports_linear_with_mipmaps() -> void:
	var att: LevelAttempt = LevelLoader.load_file(LevelLoader.level_path(20), {"seed": 3})
	var view: GreyboxBoardView = GreyboxBoardView.new()
	add_child_autofree(view)
	view.setup(att.board)
	await get_tree().process_frame
	var checked: int = 0
	for cell in view._tiles:
		var f: int = _effective_filter(view._tiles[cell])
		assert_eq(f, CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS, "%s: effective filter is linear with mipmaps (got %d)" % [cell, f])
		checked += 1
		if checked >= 12:
			break
	assert_gt(checked, 0)


# ---------------------------------------------------------------- 2 imports
func test_IR179_T2_every_piece_special_fragment_and_drop_item_picture_imports_with_mipmaps() -> void:
	var off: Array[String] = []
	var printed: Array[String] = []
	for name in PIECE_FILES:
		var path: String = "res://assets/board/%s.png.import" % name
		assert_true(FileAccess.file_exists(path), "%s exists" % path)
		if not FileAccess.file_exists(path):
			continue
		var text: String = FileAccess.get_file_as_string(path)
		var on: bool = text.contains("mipmaps/generate=true")
		printed.append("%s: %s" % [name, on])
		if not on:
			off.append(name)
	gut.p("import mipmap flags: " + ", ".join(printed))
	assert_eq(off, [] as Array[String], "pictures whose import has mipmaps/generate=false")


# ---------------------------------------------------------------- 3 one node per piece
func test_IR179_T3_one_picture_node_per_object_no_ghost_under_a_moving_piece() -> void:
	var s: Dictionary = R9.bot_scene(self, 20, 4, 1.0)
	var view: GreyboxBoardView = s.view
	var att: LevelAttempt = s.att
	var playable: int = 0
	for y in range(att.board.height):
		for x in range(att.board.width):
			if att.board.is_playable(x, y):
				playable += 1
	var worst_count: int = 0
	var coincide: int = 0
	for n in range(2):
		var move: Dictionary = LevelBot.choose_move(att, s.rng)
		if move.is_empty():
			break
		var before: Dictionary = BoardSnapshot.piece_grid(att.board)
		var events: Array[BoardEvent] = MatchResolver.swap(att.board, move.from, move.to) if move.has("from") else MatchResolver.tap(att.board, move.cell)
		if events.is_empty():
			continue
		var q: AnimationQueue = s.q
		q.play(events, before, att.board)
		var t0: int = Time.get_ticks_msec()
		while q.is_playing() and Time.get_ticks_msec() - t0 < 8000:
			await get_tree().process_frame
			var pics: Array[Node2D] = R9.pictures(view)
			worst_count = maxi(worst_count, pics.size())
			for i in range(pics.size()):
				for j in range(i + 1, pics.size()):
					if pics[i].visible and pics[j].visible and pics[i].position.distance_to(pics[j].position) < 0.5 and pics[i].scale.x > 0.5 and pics[j].scale.x > 0.5:
						coincide += 1
	assert_lte(worst_count, playable, "never more piece nodes than playable cells (no ghost copy): max %d of %d" % [worst_count, playable])
	assert_eq(coincide, 0, "no two visible pictures ever sit on the same spot (frames with a pair: %d)" % coincide)
	assert_eq(R9.pictures(view).size(), R9.occupied(att.board), "settled: one node per object")


# ---------------------------------------------------------------- 4 one tween, no _process writer, monotonic
func test_IR179_T4_a_plain_fall_a_spawn_and_a_clear_move_in_one_direction_and_the_slide_has_one_designed_overshoot() -> void:
	var worst_fall: float = 0.0
	var last: float = 0.0
	var t: float = 0.0
	while t <= 1.0:
		var p: float = AnimationSteps.fall_ease(t)
		assert_gte(p, last - 0.0001, "t=%.3f: the fall never goes back" % t)
		last = p
		t += FRAME
	last = 0.0
	t = 0.0
	while t <= 0.5:
		var sc: float = AnimationSteps.spawn_scale(t)
		assert_gte(sc, last - 0.0001, "t=%.3f: the spawn only grows" % t)
		last = sc
		t += FRAME
	var peak_at: float = 0.0
	var peak: float = 0.0
	var share: float = 0.0
	while share <= 1.0:
		var v: float = AnimationSteps.pop_scale(share)
		if v > peak:
			peak = v
			peak_at = share
		share += 0.01
	last = peak
	share = peak_at
	while share <= 1.0:   # IR-146: one swell, then the clear only shrinks (one direction change)
		var sh: float = AnimationSteps.pop_scale(share)
		assert_lte(sh, last + 0.0001, "share=%.2f: after its swell the clear only shrinks" % share)
		last = sh
		share += 0.01
	# swap slide: up to the overshoot, then down to 1.0, ONE direction change (IR-145 / IR-165 (3); spec question sent to rules-keeper)
	var changes: int = 0
	var prev: float = 0.0
	var dir: int = 0
	t = 0.0
	while t <= 1.0:
		var e: float = AnimationSteps.swap_ease(t)
		var d: int = 1 if e > prev + 0.00001 else (-1 if e < prev - 0.00001 else 0)
		if d != 0 and dir != 0 and d != dir:
			changes += 1
		if d != 0:
			dir = d
		prev = e
		t += FRAME / 4.0
	assert_lte(changes, 1, "the slide reverses at most once (its designed overshoot)")
	assert_almost_eq(prev, 1.0, 0.001, "and ends on the target")


func test_IR179_T4b_no_process_function_writes_a_tween_owned_property_of_a_piece() -> void:
	for file in ["greybox_board_view.gd", "piece_tile.gd"]:
		var lines: PackedStringArray = FileAccess.get_file_as_string("res://scenes/greybox/" + file).split("\n")
		var in_process: bool = false
		for i in range(lines.size()):
			var l: String = lines[i]
			if l.begins_with("func "):
				in_process = l.begins_with("func _process(") or l.begins_with("func _physics_process(")
				continue
			if in_process:
				var code: String = l.split("#")[0]
				for prop in [".position =", ".position +=", ".scale =", ".modulate =", ".rotation ="]:
					assert_false(code.contains(prop), "%s:%d writes %s inside _process" % [file, i + 1, prop])
	var src: String = FileAccess.get_file_as_string("res://scenes/greybox/greybox_board_view.gd")
	assert_true(src.contains("func _idle_pulse") and src.contains("MotionRegistry.active_count(tile, &\"scale\")"), "the idle pulse leaves a tweened picture alone")


func test_IR179_T4c_one_tween_per_property_on_the_real_view_during_an_orb_rocket_move() -> void:
	MotionRegistry.reset()
	var board: BoardModel = JM.board_for("orb_rocket")
	var view: GreyboxBoardView = GreyboxBoardView.new()
	add_child_autofree(view)
	view.setup(board)
	var q: AnimationQueue = AnimationQueue.new()
	q.stage = view
	add_child_autofree(q)
	var before: Dictionary = BoardSnapshot.piece_grid(board)
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(4, 4), Vector2i(5, 4))
	q.play(events, before, board)
	var worst: int = 0
	var t0: int = Time.get_ticks_msec()
	while q.is_playing() and Time.get_ticks_msec() - t0 < 9000:
		await get_tree().process_frame
		worst = maxi(worst, MotionRegistry.max_active_now())
		for cell in view._tiles:
			for prop in [&"position", &"scale", &"rotation", &"modulate"]:
				assert_lte(MotionRegistry.active_count(view._tiles[cell], prop), 1, "%s %s" % [cell, prop])
	assert_lte(worst, 1)
	assert_gte(MotionRegistry.peak_active(), 1, "tweens did run")


## Live sample of every picture's y during one real move: a piece may go back up only inside its landing overshoot / swap overshoot (0.12 cell).
func test_IR179_T4d_no_picture_moves_back_and_forth_during_a_real_move() -> void:
	var s: Dictionary = R9.bot_scene(self, 20, 4, 1.0)
	var view: GreyboxBoardView = s.view
	var att: LevelAttempt = s.att
	var move: Dictionary = LevelBot.choose_move(att, s.rng)
	if move.is_empty():
		return
	var before: Dictionary = BoardSnapshot.piece_grid(att.board)
	var events: Array[BoardEvent] = MatchResolver.swap(att.board, move.from, move.to) if move.has("from") else MatchResolver.tap(att.board, move.cell)
	var q: AnimationQueue = s.q
	var tracks: Dictionary = {}   # node id -> Array of Vector2
	# IR-331: a special touched by a beam or blast bounces up to 0.25 cell plus a 0.05 cell overshoot (not a flicker): its start position gets that wider window.
	var bounce_cells: Dictionary = {}
	for st in AnimationSteps.build(events, before, att.board, 0):
		if String(st.type) == "special_bounce":
			bounce_cells[st.cell] = true
	var start_ids: Dictionary = {}   # node id -> true for the pictures that stand on a bounce cell at the start
	for bc in bounce_cells:
		if view._tiles.has(bc):
			start_ids[(view._tiles[bc] as Node).get_instance_id()] = true
	q.play(events, before, att.board)
	var t0: int = Time.get_ticks_msec()
	while q.is_playing() and Time.get_ticks_msec() - t0 < 8000:
		await get_tree().process_frame
		for p in R9.pictures(view):
			(tracks.get_or_add(p.get_instance_id(), []) as Array).append(p.position)
	assert_false(tracks.is_empty(), "the move was sampled")
	var tol: float = 0.12 * view.cell_size
	var bounce_tol: float = 0.31 * view.cell_size   # IR-331: 0.25 cell + 0.05 overshoot + a little slack
	var reversals: int = 0
	for id in tracks:
		var pts: Array = tracks[id]
		var final_p: Vector2 = pts[pts.size() - 1]
		# FIXED 29 Dec 2026 (test bug, found by test-engineer): the designed overshoot (IR-179 T4: 0.12 cell) of a SWAP slide happens at the swap's TARGET cell, not at the piece's final cell
		# (a swapped piece may fall again later). Whether the slide is seen mid-way depends on how long the first frames take: in a cold process the first frame is a long hitch that swallows the
		# whole slide (test passes), after other tests have warmed the caches it is sampled and its overshoot looked like a reversal. So a position where the piece RESTS (3 or more samples
		# within 0.5 px) counts like the final one: a turn within 0.12 cell of any resting position is the designed overshoot.
		var rests: Array[float] = [final_p.y]
		var tol_here: float = bounce_tol if start_ids.has(id) else tol
		if start_ids.has(id):
			rests.append((pts[0] as Vector2).y)   # the bounce leaves and returns to the cell it started on
		var still_run: int = 0
		for k in range(1, pts.size()):
			if absf((pts[k] as Vector2).y - (pts[k - 1] as Vector2).y) < 0.5:
				still_run += 1
				if still_run == 2:
					rests.append((pts[k] as Vector2).y)
			else:
				still_run = 0
		var last_dir_y: float = 0.0
		var pause_run: int = 0   # ROBUST 29 Dec 2026: a piece that stands still for 2 or more samples and then sets off again has rested; setting off is not a reversal of the move before the rest.
		for k in range(1, pts.size()):
			var dy: float = (pts[k] as Vector2).y - (pts[k - 1] as Vector2).y
			var near_rest: bool = false
			for ry in rests:
				if absf((pts[k] as Vector2).y - ry) <= tol_here:
					near_rest = true
			pause_run = pause_run + 1 if absf(dy) < 0.5 else 0
			if pause_run >= 2:
				last_dir_y = 0.0
			if absf(dy) < 0.5 or near_rest:
				continue
			if last_dir_y != 0.0 and signf(dy) != signf(last_dir_y) and absf((pts[k] as Vector2).x - final_p.x) < 0.5:
				reversals += 1
			last_dir_y = dy
	assert_eq(reversals, 0, "reversals outside the designed overshoot windows (swap and landing overshoot 0.12 cell, IR-331 special bounce 0.31 cell)")


# ---------------------------------------------------------------- 6 pixel measurement tool (pure function)
func _frames(draw: Callable, n: int) -> Array:
	var out: Array = []
	for i in range(n):
		var img: Image = Image.create(16, 4, false, Image.FORMAT_RGBA8)
		img.fill(Color.BLACK)
		draw.call(img, i)
		out.append(img)
	return out


func test_IR179_T6_the_pixel_probe_scores_smooth_motion_0_and_a_back_and_forth_picture_high() -> void:
	if not NA.has_fn(FP, "return_share"):
		fail_test("missing API: FlickerProbe.return_share (tests/API_CONTRACT.md section 48.4)")
		return
	var smooth: Array = _frames(func(img: Image, i: int) -> void:
		for x in range(3):
			img.set_pixel(i + x, 1, Color.WHITE), 12)
	var share_smooth: float = float(NA.script(FP).call("return_share", smooth))
	assert_almost_eq(share_smooth, 0.0, 0.001, "a square sliding one pixel per frame scores 0%")
	var nervous: Array = _frames(func(img: Image, i: int) -> void:
		var shift: int = 1 if (i % 2 == 1) else 0
		for x in range(3):
			img.set_pixel(4 + x + shift, 1, Color.WHITE), 12)
	var share_bad: float = float(NA.script(FP).call("return_share", nervous))
	assert_gt(share_bad, 0.5, "a picture that jumps back and forth every frame scores high (%.2f)" % share_bad)


func test_IR179_T6b_the_report_names_the_worst_move_and_checks_the_1_percent_target() -> void:
	if not NA.has_fn(FP, "report"):
		fail_test("missing API: FlickerProbe.report (tests/API_CONTRACT.md section 48.4)")
		return
	var r: Dictionary = NA.script(FP).call("report", {"plain": 0.0, "cascade": 0.12, "rocket": 0.005})
	assert_eq(r.get("worst", ""), "cascade")
	assert_almost_eq(float(r.get("worst_share", -1.0)), 0.12, 0.0001)
	assert_false(bool(r.get("ok", true)), "12% fails the 1.0% target")
	var ok: Dictionary = NA.script(FP).call("report", {"plain": 0.0, "rocket": 0.009})
	assert_true(bool(ok.get("ok", false)), "0.9% passes")
