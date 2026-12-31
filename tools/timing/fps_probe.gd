# Experiment 4 of step 7: frame lengths with Engine.max_fps = 0 (native refresh) and 60. Opens a real window, runs 240 frames each, prints mean, longest and the spread (standard deviation) in ms.
# Run: --path . --resolution 540x960 -s res://tools/timing/fps_probe.gd. Check: two lines "cap off / on". On a 60 Hz screen the two should match; on 120 Hz the cap shows 16.7 ms frames.
extends SceneTree


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	print("screen refresh ", DisplayServer.screen_get_refresh_rate(), " Hz, vsync mode ", DisplayServer.window_get_vsync_mode())
	for on in [false, true]:
		DebugSwitches.FPS_CAP_60 = on
		DebugSwitches.apply_fps_cap()
		for i in range(30):
			await process_frame
		var gaps: Array[float] = []
		var last: int = Time.get_ticks_usec()
		for i in range(240):
			await process_frame
			var now: int = Time.get_ticks_usec()
			gaps.append(float(now - last) / 1000.0)
			last = now
		var mean: float = 0.0
		var worst: float = 0.0
		for g in gaps:
			mean += g
			worst = maxf(worst, g)
		mean /= gaps.size()
		var var_sum: float = 0.0
		for g in gaps:
			var_sum += (g - mean) * (g - mean)
		print("cap %s: mean %.2f ms, longest %.2f ms, spread %.2f ms" % ["on" if on else "off", mean, worst, sqrt(var_sum / gaps.size())])
	quit()
