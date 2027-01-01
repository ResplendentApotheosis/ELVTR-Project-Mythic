# GUT tests for IR-359 (30 Dec 2026, OWNER DECISION in chat; CHANGES IR-286, IR-147, IR-145): the swap wobble AND the landing squash / dip / return are OFF by default, both toggle at run time from a debug panel,
# and with both off every swapped piece stops exactly on its cell and every landed piece is exactly at scale 1 with offset 0. The PLAN keeps its keys and numbers; the VIEW reads the switch.
# The two switches are `static var`s of AnimationSteps (settable by a test or the panel): SWAP_WOBBLE_ENABLED (spec name) and LANDING_JUICE_ENABLED (spec name, OQ-388 c).
# NEW API (tests/API_CONTRACT_c.md section C1): static var AnimationSteps.SWAP_WOBBLE_ENABLED / LANDING_JUICE_ENABLED (both false), JuiceCurves.view_swap_ease(t, overshoot), JuiceCurves.view_land_offset(t),
#   JuiceCurves.latch() / JuiceCurves.latched(), DebugPanel (scenes/greybox/debug_panel.gd). Pure functions only; no scene is played.
# Check: run this file with -gselect=test_juice_switches_ir359.
extends GutTest

const JM := preload("res://tests/helpers/juice_moves.gd")
const P := preload("res://tests/helpers/pace.gd")
const JS := preload("res://tests/helpers/juice_switch.gd")
const JC: GDScript = preload("res://src/presentation/juice_curves.gd")
const AS: String = "res://src/presentation/animation_steps.gd"
const FRAME: float = 1.0 / 60.0
const SWAP_NAME: String = "SWAP_WOBBLE_ENABLED"
const LAND_NAME: String = "LANDING_JUICE_ENABLED"


func after_each() -> void:
	JS.restore_juice()


func _set_both(on: bool) -> void:
	assert_true(JS.set_switch(AS, SWAP_NAME, on), "%s can be set at run time (a static var, not a const)" % SWAP_NAME)
	assert_true(JS.set_switch(AS, LAND_NAME, on), "%s can be set at run time (a static var, not a const)" % LAND_NAME)


func _first(steps: Array, type: String) -> Dictionary:
	for s in steps:
		if String(s.type) == type:
			return s
	return {}


func _need_view_api() -> bool:
	var ok: bool = _has("view_swap_ease") and _has("view_land_offset")
	if not ok:
		fail_test("missing API: JuiceCurves.view_swap_ease(t, overshoot) and JuiceCurves.view_land_offset(t) (tests/API_CONTRACT_c.md C1)")
	return ok


func test_IR359_1_default_build_swap_false_landing_true_in_v2() -> void:
	assert_ne(JS.get_switch(AS, SWAP_NAME), null, "%s exists in AnimationSteps" % SWAP_NAME)
	assert_ne(JS.get_switch(AS, LAND_NAME), null, "%s exists in AnimationSteps (missing API)" % LAND_NAME)
	assert_eq(JS.get_switch(AS, SWAP_NAME), false, "%s is false by default" % SWAP_NAME)
	assert_eq(JS.get_switch(AS, LAND_NAME), true, "%s is true by default on the v2 branch (v1: false)" % LAND_NAME)


func test_IR359_2_both_off_a_swap_never_passes_its_target_and_ends_exactly_on_it() -> void:
	if not _need_view_api():
		return
	_set_both(false)
	var sw: Dictionary = _first(JM.run("plain").steps, "swap")
	var inv: Dictionary = _first(JM.run("invalid").steps, "invalid_swap")
	for step in [sw, inv]:
		var d: float = float(step.duration)
		assert_gt(d, 0.1, "the step has a duration")
		var prev: float = -1.0
		var t: float = 0.0
		while t <= d + FRAME:
			var progress: float = float(JC.call("view_swap_ease", clampf(t / d, 0.0, 1.0), float(step.get("overshoot", 0.10))))
			assert_lte(progress, 1.0 + 0.5 / 64.0, "t=%.3f: progress %.4f never passes the target (0.5 px of a 64 px cell)" % [t, progress])
			assert_gte(progress, prev - 1e-9, "t=%.3f: no frame reverses direction (IR-293)" % t)
			prev = progress
			t += FRAME
		assert_eq(float(JC.call("view_swap_ease", 1.0, float(step.get("overshoot", 0.10)))), 1.0, "ends exactly on the cell")
		assert_gt(float(JC.call("view_swap_ease", 0.5, float(step.get("overshoot", 0.10)))), 0.5, "still a plain ease-out (IR-286)")


func test_IR359_2b_both_off_a_landed_piece_is_at_scale_one_and_offset_zero_in_every_frame() -> void:
	if not _need_view_api():
		return
	_set_both(false)
	JC.call("latch")
	var land_total: float = float(AnimationSteps.LAND.squash_time) + float(AnimationSteps.LAND.return_time) + float(AnimationSteps.LAND.settle_time)
	var t: float = 0.0
	while t <= land_total + FRAME:
		var o: Dictionary = JC.call("view_land_offset", t)
		assert_eq(o.scale, Vector2.ONE, "t=%.3f: scale exactly (1, 1)" % t)
		assert_eq(float(o.drop), 0.0, "t=%.3f: no dip" % t)
		t += FRAME
	# the plan still names the landing numbers and its end time (IR-359 (3): the settle is a hold)
	var fall: Dictionary = _first(JM.run("cascade").steps, "fall")
	assert_false(fall.is_empty(), "the cascade plan has a fall step")
	assert_eq((fall.get("land", {}) as Dictionary).get("squash"), AnimationSteps.land_dict().squash, "the plan keeps the squash numbers")
	assert_almost_eq(float((fall.get("land", {}) as Dictionary).get("settle_time", -1.0)), 0.12, 0.0001, "and the settle time")


func test_IR359_3_both_on_overshoot_squash_and_dip_are_as_before() -> void:
	if not _need_view_api():
		return
	JuiceCurves.LANDING_V2 = true
	_set_both(true)
	JC.call("latch")   # a move starts: the view reads the latched state (IR-359)
	var peak: float = 0.0
	for i in range(101):
		peak = maxf(peak, float(JC.call("view_swap_ease", float(i) / 100.0, 0.10)))
	assert_between(peak, 1.08, 1.12, "overshoot 8 to 12 percent (IR-145)")
	var o: Dictionary = JC.call("view_land_offset", JuiceCurves.SQUASH_TIME)
	assert_almost_eq((o.scale as Vector2).x, JuiceCurves.SQUASH_VEC.x, 0.0001, "squash x")
	assert_almost_eq((o.scale as Vector2).y, JuiceCurves.SQUASH_VEC.y, 0.0001, "squash y")
	var dip: float = 0.0
	var t: float = 0.0
	while t < JuiceCurves.SETTLE_TIME:
		dip = maxf(dip, float((JC.call("view_land_offset", t) as Dictionary).drop))
		t += 0.002
	assert_almost_eq(dip, JuiceCurves.DROP_PEAK, 0.002, "the dip is DROP_PEAK")
	for t2 in [0.0, 0.03, 0.06, 0.1, 0.2]:
		assert_eq(JC.call("view_land_offset", t2), JuiceCurves.land_offset(t2), "on: the view curve equals land_offset(%s)" % t2)


func test_IR359_3b_each_switch_is_independent() -> void:
	if not _need_view_api():
		return
	assert_true(JS.set_switch(AS, SWAP_NAME, true))
	assert_true(JS.set_switch(AS, LAND_NAME, false))
	JC.call("latch")
	assert_gt(float(JC.call("view_swap_ease", 0.8, 0.10)), 1.0, "wobble on, landing off: the swap overshoots")
	assert_eq(((JC.call("view_land_offset", 0.06) as Dictionary).scale as Vector2), Vector2.ONE, "and the landing is flat")
	assert_true(JS.set_switch(AS, SWAP_NAME, false))
	assert_true(JS.set_switch(AS, LAND_NAME, true))
	JC.call("latch")
	assert_lte(float(JC.call("view_swap_ease", 0.8, 0.10)), 1.0, "wobble off, landing on: no overshoot")
	assert_ne(((JC.call("view_land_offset", 0.06) as Dictionary).scale as Vector2), Vector2.ONE, "the landing squashes")


func test_IR359_4_the_same_seeded_move_gives_the_same_events_board_plan_and_duration_on_and_off() -> void:
	for id in ["plain", "cascade", "invalid", "rocket", "firecracker", "orb_orb", "crane"]:
		_set_both(true)
		var on: Dictionary = JM.run(id)
		_set_both(false)
		var off: Dictionary = JM.run(id)
		assert_eq(off.sig, on.sig, "%s: identical event lists" % id)
		assert_eq(BoardSnapshot.piece_grid(off.board), BoardSnapshot.piece_grid(on.board), "%s: identical final boards" % id)
		assert_eq(off.steps.size(), on.steps.size(), "%s: same plan length" % id)
		assert_almost_eq(JM.total(off.steps), JM.total(on.steps), FRAME, "%s: same plan duration within 1/60 s" % id)
		assert_eq(off.steps, on.steps, "%s: the plan dictionary has the same keys and numbers" % id)


func test_IR359_5_a_toggle_between_two_moves_counts_a_toggle_during_a_move_does_not() -> void:
	if not _need_view_api() or not _has("latch") or not _has("latched"):
		fail_test("missing API: JuiceCurves.latch() and JuiceCurves.latched() (tests/API_CONTRACT_c.md C1)")
		return
	_set_both(false)
	JC.call("latch")   # a move starts: the view latches the switches
	_set_both(true)             # the owner ticks the boxes DURING the move
	assert_eq(((JC.call("view_land_offset", 0.06) as Dictionary).scale as Vector2), Vector2.ONE, "this move still lands flat")
	assert_lte(float(JC.call("view_swap_ease", 0.8, 0.10)), 1.0, "and still swaps without overshoot")
	assert_eq(JC.call("latched"), {"swap_wobble": false, "landing_juice": false}, "latched() names the state the move uses")
	JC.call("latch")   # the next move starts
	assert_ne(((JC.call("view_land_offset", 0.06) as Dictionary).scale as Vector2), Vector2.ONE, "the next move uses the new state: squash")
	assert_gt(float(JC.call("view_swap_ease", 0.8, 0.10)), 1.0, "and the swap overshoots")
	assert_eq(JC.call("latched"), {"swap_wobble": true, "landing_juice": true})


func test_IR359_6_exactly_one_definition_of_each_switch_and_the_view_reads_them() -> void:
	for name in [SWAP_NAME, LAND_NAME]:
		var defs: Array[Dictionary] = P.grep(["res://src", "res://scenes"], "(?m)^\\s*(const|static var|var)\\s+%s\\b" % name)
		assert_eq(defs.size(), 1, "one definition of %s: %s" % [name, defs])
	var land_flags: Array[Dictionary] = P.grep(["res://src", "res://scenes"], "(?i)^\\s*(const|static var|var)\\s+\\w*(landing|squash|dip)\\w*(enabled|juice|on)\\b")
	assert_eq(land_flags.size(), 1, "no second flag for the landing juice: " + str(land_flags))
	var view: String = FileAccess.get_file_as_string("res://scenes/greybox/greybox_board_view.gd")
	assert_false(view.contains("JuiceCurves.land_offset("), "the board view does not call the raw land_offset (it reads view_land_offset)")
	assert_true(view.contains("view_land_offset"), "the board view reads JuiceCurves.view_land_offset")
	assert_true(view.contains("view_swap_ease") or view.contains(SWAP_NAME), "the board view reads the swap switch")
	assert_true(view.contains("JuiceCurves.latch("), "the board view latches the switches at the start of each move")


func test_IR359_7_the_debug_panel_flips_the_switches_and_saves_nothing() -> void:
	var path: String = "res://scenes/greybox/debug_panel.gd"
	if not FileAccess.file_exists(path):
		fail_test("missing API: DebugPanel (%s), see tests/API_CONTRACT_c.md C1" % path)
		return
	var panel: Control = (load(path) as GDScript).new() as Control
	add_child_autofree(panel)
	var names: Array = panel.call("switch_names")
	for n in [SWAP_NAME, LAND_NAME, "PIECE_MIPMAPS", "PIECE_PIXEL_SNAP", "LANDING_SETTLE_GUARD", "FPS_CAP_60"]:
		assert_true(names.has(n), "the panel has a tick box for %s" % n)
	assert_false(bool(panel.call("is_on", SWAP_NAME)), "boxes show the default (off)")
	panel.call("set_switch", SWAP_NAME, true)
	assert_true(bool(JS.get_switch(AS, SWAP_NAME)), "ticking the box sets AnimationSteps.%s" % SWAP_NAME)
	panel.call("set_switch", LAND_NAME, true)
	assert_true(bool(JS.get_switch(AS, LAND_NAME)))
	assert_true(bool(panel.call("is_on", LAND_NAME)))
	assert_eq(bool((load(path) as GDScript).call("available")), OS.is_debug_build(), "DebugPanel.available() is true in debug builds only (OQ-388 d)")
	var src: String = FileAccess.get_file_as_string(path)
	assert_false(src.contains("SaveService") or src.contains("user://"), "the panel's states are not saved to the player's save")


func _has(name: String) -> bool:
	return JC.get_script_method_list().any(func(m: Dictionary) -> bool: return m.name == name)


func test_IR359_v2_landing_off_returns_v1_numbers_in_the_view_curve() -> void:
	if not _need_view_api():
		return
	_set_both(true)
	JuiceCurves.LANDING_V2 = false
	JC.call("latch")
	var o: Dictionary = JC.call("view_land_offset", JuiceCurves.V1_SQUASH_TIME)
	assert_almost_eq((o.scale as Vector2).x, 1.12, 0.0001, "v1 squash x")
	assert_almost_eq((o.scale as Vector2).y, 0.88, 0.0001, "v1 squash y")
	var dip: float = 0.0
	var t: float = 0.0
	while t < JuiceCurves.SETTLE_TIME:
		dip = maxf(dip, float((JC.call("view_land_offset", t) as Dictionary).drop))
		t += 0.002
	assert_almost_eq(dip, 0.04, 0.002, "v1 dip 4 percent")
