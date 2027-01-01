# The debug panel (IR-359, IR-360): one tick box per debug switch (the two juice switches and the four drawing switches), flipped at run time.
# It only sets the static variables; it never reads or writes the save file. Shown in debug builds only (available()). Check: run tests/presentation/test_juice_switches_ir359.gd.
class_name DebugPanel
extends VBoxContainer

## switch name -> [label shown to the owner, the script that holds the static var]
const ROWS: Array = [
	["SWAP_WOBBLE_ENABLED", "Wobble (test)"],
	["LANDING_JUICE_ENABLED", "Landing squash (test)"],
	["LANDING_V2", "Landing v2 squash and fall (test)"],
	["COSMETIC_KEYS_ENABLED", "Tilt and crouch (test)"],
	["INPUT_EARLY_ENABLED", "Input right after landing (test)"],
	["PIECE_MIPMAPS", "Smooth piece pictures (test)"],
	["PIECE_PIXEL_SNAP", "Snap pieces to pixels (test)"],
	["VIEWPORT_PIXEL_SNAP", "Snap drawing to screen pixels (test)"],
	["LANDING_SETTLE_GUARD", "Landing guard (test)"],
	["LOG_SHIVERS", "Log shivers (test)"],
	["FPS_CAP_60", "Cap at 60 fps (test)"],
]


## True in debug builds only (OQ-388 d).
static func available() -> bool:
	return OS.is_debug_build()


func switch_names() -> Array[String]:
	var out: Array[String] = []
	for r in ROWS:
		out.append(String((r as Array)[0]))
	return out


func label_of(switch_name: String) -> String:
	for r in ROWS:
		if String((r as Array)[0]) == switch_name:
			return String((r as Array)[1])
	return switch_name


func is_on(switch_name: String) -> bool:
	match switch_name:
		"SWAP_WOBBLE_ENABLED": return AnimationSteps.SWAP_WOBBLE_ENABLED
		"LANDING_JUICE_ENABLED": return AnimationSteps.LANDING_JUICE_ENABLED
		"LANDING_V2": return JuiceCurves.LANDING_V2
		"COSMETIC_KEYS_ENABLED": return AnimationSteps.COSMETIC_KEYS_ENABLED
		"INPUT_EARLY_ENABLED": return AnimationSteps.INPUT_EARLY_ENABLED
		"PIECE_MIPMAPS": return DebugSwitches.PIECE_MIPMAPS
		"PIECE_PIXEL_SNAP": return DebugSwitches.PIECE_PIXEL_SNAP
		"VIEWPORT_PIXEL_SNAP": return DebugSwitches.VIEWPORT_PIXEL_SNAP
		"LANDING_SETTLE_GUARD": return DebugSwitches.LANDING_SETTLE_GUARD
		"LOG_SHIVERS": return DebugSwitches.LOG_SHIVERS
		"FPS_CAP_60": return DebugSwitches.FPS_CAP_60
	return false


func set_switch(switch_name: String, on: bool) -> void:
	match switch_name:
		"SWAP_WOBBLE_ENABLED": AnimationSteps.SWAP_WOBBLE_ENABLED = on
		"LANDING_JUICE_ENABLED": AnimationSteps.LANDING_JUICE_ENABLED = on
		"LANDING_V2": JuiceCurves.LANDING_V2 = on
		"COSMETIC_KEYS_ENABLED": AnimationSteps.COSMETIC_KEYS_ENABLED = on
		"INPUT_EARLY_ENABLED": AnimationSteps.INPUT_EARLY_ENABLED = on
		"PIECE_MIPMAPS": DebugSwitches.PIECE_MIPMAPS = on
		"PIECE_PIXEL_SNAP": DebugSwitches.PIECE_PIXEL_SNAP = on
		"VIEWPORT_PIXEL_SNAP": DebugSwitches.VIEWPORT_PIXEL_SNAP = on
		"LANDING_SETTLE_GUARD": DebugSwitches.LANDING_SETTLE_GUARD = on
		"LOG_SHIVERS":
			DebugSwitches.LOG_SHIVERS = on
			ShiverLog.reset()
		"FPS_CAP_60":
			DebugSwitches.FPS_CAP_60 = on
			DebugSwitches.apply_fps_cap()
	if is_inside_tree():
		DebugSwitches.apply_to(get_viewport())
	DebugSwitches.version += 1


## Builds one CheckBox per switch (each press calls set_switch). Used by the Settings screen.
func build_rows() -> void:
	for n in switch_names():
		var box: CheckBox = CheckBox.new()
		box.text = label_of(n)
		box.button_pressed = is_on(n)
		var name_copy: String = n
		box.toggled.connect(func(on: bool) -> void: set_switch(name_copy, on))
		add_child(box)
