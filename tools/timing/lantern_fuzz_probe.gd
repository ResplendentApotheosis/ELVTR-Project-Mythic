# Lists level-10 fuzz moves that light a lantern: win flag, plan length, empty time, still time. Run: godot --headless --path . -s res://tools/timing/lantern_fuzz_probe.gd
extends SceneTree

const FP := preload("res://tests/helpers/fuzz_plan.gd")
const L := preload("res://tests/helpers/lantern_v2.gd")


func _init() -> void:
	for sd in [1, 2, 3]:
		for m in FP.run(10, sd, 40):
			if not L.light_up(m.steps).is_empty():
				print("seed %d move %d win %s total %.2f empty %.2f still2 %.2f" % [m.seed, m.move, m.win, m.m.total, m.m.empty, m.m.still2])
	quit()
