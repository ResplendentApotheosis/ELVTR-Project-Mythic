# GUT tests for IR-226 (26 Dec 2026, owner announcement-pop instruction + art handoff section 31): using a hero booster first pops its own icon (assets/ui) over the board for about 0.3 s, then plays its four effect frames
# (assets/fx), and the board changes begin only at the effect's contact frame. The Tail Slam now gets a plan step too. No shake. OQ-309 (a), (c) ANSWERED: the icon sits over the target cell (the board centre for the Fan), announcement plus effect is outside the 0.4 s chain-step limit and the move stays within 3.0 s; (b) frame 4 hold and fade stays PROVISIONAL.
# NEW API (tests/API_CONTRACT.md section 56.4): AnimationSteps.build makes one step {"type": "booster", name, cell, duration, announce {picture, cell, at_board_centre, start, duration, from_scale, to_scale},
#   frames [4 x {key, start, duration, cell, scale, rotation}] (frames[3] also {fade}), contact (offset of the first board change)}; the steps after it start at step start + contact.
#   FxArt.KINDS holds hoof_1..4, tail_1..4, peach_1..4, fan_1..4, shockwave; FxCatalog.required_for_level(36) lists their pictures; the group "booster_fx" holds the announcement and frame nodes while they play.
# Check: run res://tests/presentation/test_booster_ir226.gd
extends GutTest

const R3 := preload("res://tests/helpers/round3.gd")
const R10 := preload("res://tests/helpers/round10.gd")
const P := preload("res://tests/helpers/p2p4.gd")
const PA := preload("res://tests/helpers/picture_api.gd")
const JM := preload("res://tests/helpers/juice_moves.gd")
const FRAME: float = 1.0 / 60.0
const EPS: float = 0.0005
const NAMES: Array[String] = ["hoof_tap", "tail_slam", "peach_toss", "feather_fan"]


func _build_for(name: String) -> Callable:
	if name == "feather_fan":
		return P.patterned_builder()
	return R3.builder({})


func _plan(name: String) -> Dictionary:
	var r: Dictionary = R3.check_events(self, _build_for(name), P.booster_move(name, Vector2i(4, 4), "row"), name)
	r["step"] = P.booster_step(r.steps)
	return r


# ---------------------------------------------------------------- 1
func test_IR226_T1_each_booster_makes_one_booster_step_with_its_icon_as_the_announcement() -> void:
	for name in NAMES:
		var r: Dictionary = _plan(name)
		var s: Dictionary = r.step
		assert_false(s.is_empty(), "%s: the plan holds a `booster` step (the Tail Slam had none before)" % name)
		if s.is_empty():
			continue
		assert_eq(P.steps_of(r.steps, "booster").size(), 1, "%s: exactly one booster step" % name)
		assert_eq(String(s.get("name", "")), name, "%s: the step names the booster" % name)
		assert_almost_eq(float(s._t), 0.0, EPS, "%s: it starts in the frame of the use" % name)
		var a: Dictionary = s.get("announce", {})
		assert_eq(String(a.get("picture", "")), P.ICON_DIR + String(P.ICONS[name]) + ".png", "%s: the announcement picture is the booster's own icon from assets/ui" % name)
		assert_true(ResourceLoader.exists(String(a.get("picture", ""))), "%s: and the file exists" % name)
		assert_false(a.has("text"), "%s: a picture, not text" % name)
		assert_almost_eq(float(a.get("from_scale", 0.0)), 0.5, 0.001, "%s: grows from 0.5x" % name)
		assert_almost_eq(float(a.get("to_scale", 0.0)), 1.0, 0.001, "%s: to 1.0x" % name)
		if name == "feather_fan":
			assert_true(bool(a.get("at_board_centre", false)), "the Fan has no target: its icon sits at the board centre")
		else:
			assert_eq(a.get("cell"), Vector2i(4, 4), "%s: the icon sits over the target cell" % name)
		var keys: Array = []
		for f in s.get("frames", []):
			keys.append(String(f.key))
		var base: String = String(P.FRAME_KEYS[name])
		assert_eq(keys, ["%s_1" % base, "%s_2" % base, "%s_3" % base, "%s_4" % base], "%s: the four frames in order" % name)


# ---------------------------------------------------------------- 2
func test_IR226_T2_announcement_is_about_0_3_s_then_the_frames_start_at_once() -> void:
	for name in NAMES:
		var r: Dictionary = _plan(name)
		var s: Dictionary = r.step
		if s.is_empty():
			fail_test("%s: no booster step" % name)
			continue
		var a: Dictionary = s.announce
		var d: float = float(a.duration)
		assert_between(d, 0.25 - EPS, 0.35 + EPS, "%s: announcement %.3f s (0.25 to 0.35 s)" % [name, d])
		var f0: Dictionary = s.frames[0]
		var gap: float = float(f0.start) - (float(a.start) + d)
		assert_between(gap, -EPS, 0.05 + EPS, "%s: frame 1 starts at most 0.05 s after the icon has shrunk away (gap %.3f)" % [name, gap])
		for k in range(3):
			var end: float = float(s.frames[k].start) + float(s.frames[k].duration)
			assert_lte(float(s.frames[k + 1].start), end + EPS, "%s: frame %d follows frame %d with no gap" % [name, k + 2, k + 1])
		assert_lte(JM.longest_idle(r.steps), 0.05 + EPS, "%s: nothing sits still for more than 0.05 s (the icon, then the frames, always move)" % name)
		assert_lte(float(s.duration), 1.0, "%s: the named booster moment is about 0.7 s (got %.3f)" % [name, float(s.duration)])


func test_IR226_PROVISIONAL_OQ309b_T2_frames_1_to_3_are_about_0_05_s_and_frame_4_holds_0_10_to_0_15_s_then_fades_at_most_0_1_s() -> void:
	for name in ["hoof_tap", "tail_slam", "peach_toss"]:
		var s: Dictionary = _plan(name).step
		if s.is_empty():
			fail_test("%s: no booster step" % name)
			continue
		for k in range(3):
			if name == "peach_toss" and k > 0:
				continue   # peach_2 flies for the whole 0.35 s travel and peach_3 sits inside it for at most two frames (IR-229): only peach_1 (the wind-up) is about 0.05 s
			assert_between(float(s.frames[k].duration), 0.04, 0.06, "%s: frame %d about 0.05 s" % [name, k + 1])
		assert_between(float(s.frames[3].duration), 0.10 - EPS, 0.15 + EPS, "%s: frame 4 held 0.10 to 0.15 s" % name)
		assert_lte(float(s.frames[3].get("fade", 0.0)), 0.1 + EPS, "%s: then a fade of at most 0.1 s" % name)
		assert_gt(float(s.frames[3].get("fade", 0.0)), 0.0, "%s: there is a fade-out" % name)


func test_IR226_T2_no_cell_of_the_board_changes_before_the_effect_s_contact_frame() -> void:
	for name in NAMES:
		var r: Dictionary = _plan(name)
		var s: Dictionary = r.step
		if s.is_empty():
			fail_test("%s: no booster step" % name)
			continue
		var contact: float = float(s._t) + float(s.get("contact", -1.0))
		assert_gte(float(s.get("contact", -1.0)), float(s.announce.duration) - EPS, "%s: contact is after the announcement" % name)
		var base: Dictionary = PA.board_at(r.steps, 0.0, r.before)
		var t: float = 0.0
		var changed: float = -1.0
		while t < contact - 0.01:
			if PA.board_at(r.steps, t, r.before) != base:
				changed = t
				break
			t += 1.0 / 120.0
		assert_eq(changed, -1.0, "%s: the board is unchanged until the contact frame at %.3f s (changed at %.3f)" % [name, contact, changed])


# ---------------------------------------------------------------- 3
func test_IR226_T3_no_shake_and_at_most_3_s_for_each_booster() -> void:
	for name in NAMES:
		var r: Dictionary = _plan(name)
		assert_eq(P.steps_of(r.steps, "shake").size(), 0, "%s: no shake step" % name)
		assert_lte(PA.plan_end(r.steps), 3.0, "%s: the plan is at most 3.0 s" % name)


func test_IR226_T3_the_16_frame_pictures_the_shockwave_and_the_icons_are_loaded_before_move_1() -> void:
	var catalog: Script = P.NA.script("res://src/presentation/fx_catalog.gd")
	if catalog == null or not P.NA.has_fn("res://src/presentation/fx_catalog.gd", "required_for_level"):
		fail_test("missing API: FxCatalog.required_for_level")
		return
	var want: Array[String] = ["fx_shockwave"]
	for base in ["hoof", "tail", "peach", "fan"]:
		for k in range(1, 5):
			want.append("fx_%s_%d" % [base, k])
	var got: Array = catalog.call("required_for_level", 36)
	for n in want:
		assert_true(got.has(n), "required_for_level(36) holds %s" % n)
	for key in ["hoof_1", "hoof_4", "tail_1", "tail_4", "peach_1", "peach_4", "fan_1", "fan_4", "shockwave", "orb_glow"]:
		assert_true(FxArt.KINDS.has(StringName(key)), "FxArt.KINDS has %s" % key)
		assert_true(ResourceLoader.exists("res://assets/fx/fx_%s.png" % key) and ResourceLoader.exists("res://assets/fx/fx_%s_128.png" % key), "%s: both sizes exist" % key)
	FxArt.clear_cache()
	catalog.call("preload_for_level", 36)
	for n in want:
		assert_true(FxArt.is_cached(n), "%s is cached after the level's preload" % n)
	for icon in P.ICONS.values():
		assert_true(ResourceLoader.has_cached(P.ICON_DIR + String(icon) + ".png"), "the icon %s is loaded before move 1" % icon)


func test_IR226_T3_a_played_booster_loads_nothing_and_makes_no_effect_node_in_play() -> void:
	FxArt.clear_cache()
	(P.NA.script("res://src/presentation/fx_catalog.gd") as Script).call("preload_for_level", 36)
	FxPool.prepare()   # the level load makes the pool before the first input; a booster effect kind must be in FxPool.SIZES
	FxPool.reset_counters()
	FxPool.begin_playback()
	for name in NAMES:
		var board: BoardModel = _build_for(name).call()
		var s: Dictionary = R10.scene_on(self, board)
		var rec: Dictionary = await R10.play_recorded(self, s, P.booster_move(name, Vector2i(4, 4), "row"), 6.0)
		assert_gt((rec.frames as Array).size(), 0, "%s was played" % name)
		await get_tree().process_frame
		var left: int = get_tree().get_nodes_in_group("booster_fx").filter(func(n: Node) -> bool: return (s.view as Node).is_ancestor_of(n)).size()
		assert_eq(left, 0, "%s: the leak probe reads 0 (no effect picture left) after the move" % name)
	FxPool.end_playback()
	assert_eq(FxPool.runtime_loads, 0, "no picture was loaded while the boosters played")
	assert_eq(FxPool.created_during_playback, 0, "and no effect node was made (each is taken from the pool)")


# ---------------------------------------------------------------- 4
func test_IR226_T4_skip_0_1_s_into_the_announcement_shows_the_final_board_and_leaves_no_effect_picture() -> void:
	for name in NAMES:
		var board: BoardModel = _build_for(name).call()
		var s: Dictionary = R10.scene_on(self, board)
		var view: GreyboxBoardView = s.view
		var q: AnimationQueue = s.q
		var before: Dictionary = BoardSnapshot.piece_grid(board)
		var events: Array[BoardEvent] = P.booster_move(name, Vector2i(4, 4), "row").call(board)
		q.play(events, before, board)
		var t0: int = Time.get_ticks_usec()
		var seen: int = 0
		while float(Time.get_ticks_usec() - t0) / 1000000.0 < 0.1 and q.is_playing():
			await get_tree().process_frame
			seen = maxi(seen, get_tree().get_nodes_in_group("booster_fx").filter(func(n: Node) -> bool: return view.is_ancestor_of(n)).size())
		assert_gt(seen, 0, "%s: the announcement picture is on screen during the first 0.1 s" % name)
		q.skip()
		await get_tree().process_frame
		await get_tree().process_frame
		assert_false(q.is_playing(), "%s: Skip ends the move" % name)
		assert_eq(get_tree().get_nodes_in_group("booster_fx").filter(func(n: Node) -> bool: return view.is_ancestor_of(n)).size(), 0, "%s: no effect picture is left" % name)
		assert_eq(view.picture_states().filter(func(p: Dictionary) -> bool: return String(p.layer) == "standing").size(), BoardSnapshot.piece_grid(board).size(), "%s: the view shows the final board" % name)


# ---------------------------------------------------------------- 5
func test_IR226_T5_the_same_use_with_and_without_the_presentation_step_gives_identical_events() -> void:
	for name in NAMES:
		_plan(name)   # R3.check_events asserts: events, moves-neutral board, final sync equal a logic-only run
	pass_test("R3.check_events compared the events and the final board of each booster with a logic-only run")
