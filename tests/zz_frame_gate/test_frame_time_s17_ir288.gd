# GUT tests for row S17 of IR-292 (level 35 @ 17 moves left, "the board looked stunned for 1 to 2 seconds") and the frame-time side of rows S13 and S14 (level 31 @ 20 and @ 18): on the built scene no gap of
# 130 ms or more between two drawn frames while pieces move (IR-246), and no stretch over 0.05 s plus 3 frames where nothing on the board moved (IR-288 (1)). Same harness as test_frame_time_ir246.gd
# (tests/helpers/frame_gate.gd); lives in zz_frame_gate so it runs last (dead tweens). A measurement of the build in a headless run (OQ-325 (c)). Check: run res://tests/zz_frame_gate/test_frame_time_s17_ir288.gd.
extends GutTest

const FG := preload("res://tests/helpers/frame_gate.gd")


func after_each() -> void:
	MotionRegistry.end_everything()
	for i in range(8):
		await get_tree().process_frame


func _row(id: String, level: int, left: int) -> void:
	var p: Dictionary = FG.prepare_play(level, left, "cascade")
	assert_false(p.is_empty(), "%s: L%d @%d could not be prepared (IR-292 test 2: nearest scripted position needed)" % [id, level, left])
	if p.is_empty():
		return
	var r: Dictionary = await FG.play(self, p.session, p.move)
	print("FRAMEGATE %s L%d @%d max %.1f ms in step '%s', frames %d, judder %d" % [id, level, left, float(r.max) * 1000.0, String(r.what), (r.frames as Array).size(), int(r.judder)])
	assert_lt(float(r.max), FG.LIMIT, "%s: longest gap while pieces move %.0f ms in step '%s' (limit 130 ms, IR-246)" % [id, float(r.max) * 1000.0, r.what])
	# no stretch of frames longer than 0.05 s + 3 frames in which nothing changed while the plan still plays (IR-288 (1)); "moving" is set by the harness per frame
	var still: float = 0.0
	var worst: float = 0.0
	var prev_t: float = -1.0
	var frames: Array = r.frames
	for f in frames:
		if prev_t >= 0.0:
			if bool(f.get("moving", false)):
				still = 0.0
			else:
				still += float(f.t) - prev_t
				worst = maxf(worst, still)
		prev_t = float(f.t)
	assert_lte(worst, 0.05 + 3.0 / 60.0, "%s: the board stood still for %.3f s with the move still playing (IR-288 (1))" % [id, worst])


func test_IR292_S17_level_35_at_17_the_board_is_never_stunned() -> void:
	await _row("S17", 35, 17)


func test_IR292_S13_level_31_at_20_the_scene_never_freezes() -> void:
	await _row("S13", 31, 20)


func test_IR292_S14_level_31_at_18_the_scene_never_freezes() -> void:
	await _row("S14", 31, 18)
