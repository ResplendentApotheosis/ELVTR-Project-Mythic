# Prints every converted-special fire (from_slot) of a combo plan: slot, visible_from, start, so the waiting-slot hold can be checked. Usage: -s res://tools/timing/slot_free_probe.gd -- orb_firecracker
# Check: prints one line per fire.
extends SceneTree

const JM := preload("res://tests/helpers/juice_moves.gd")


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var r: Dictionary = JM.run(args[0] if not args.is_empty() else "orb_firecracker")
	var st: Array[float] = AnimationSteps.start_times(r.steps)
	for i in range(r.steps.size()):
		var s: Dictionary = r.steps[i]
		if String(s.type) == "fire" and bool(s.get("from_slot", false)):
			print("FIRE %d %s cell %s from %s vis %.3f start %.3f" % [i, s.name, str(s.get("cell")), str(s.get("from")), float(s.get("visible_from", 0.0)), st[i]])
	quit()
