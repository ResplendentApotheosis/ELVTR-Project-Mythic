# Helper for IR-359 / IR-360: reads and sets a debug switch BY NAME on a script, whether it is still a const or already a static var (Script.get / Script.set), and restores the default afterwards.
# Contract: tests/API_CONTRACT_c.md. Check: used by tests/presentation/test_juice_switches_ir359.gd and test_shiver_tool_ir360.gd.
extends RefCounted

const AS_PATH: String = "res://src/presentation/animation_steps.gd"
const DS_PATH: String = "res://src/presentation/debug_switches.gd"


static func get_switch(path: String, name: String) -> Variant:
	if not ResourceLoader.exists(path):
		return null
	var s: GDScript = load(path) as GDScript
	return s.get(name) if s != null else null


## Sets the switch and returns true when the read-back equals the value (false for a const: it cannot be set).
static func set_switch(path: String, name: String, value: bool) -> bool:
	if not ResourceLoader.exists(path):
		return false
	var s: GDScript = load(path) as GDScript
	if s == null:
		return false
	s.set(name, value)
	return s.get(name) == value


## Puts both juice switches back to the spec default (false); errors are ignored (a const stays as it is).
static func restore_juice() -> void:
	JuiceCurves.LANDING_V2 = true
	set_switch(AS_PATH, "SWAP_WOBBLE_ENABLED", false)
	set_switch(AS_PATH, "LANDING_JUICE_ENABLED", true)   # v2-1: the branch default is ON (v1: false)
	JuiceCurves.latch()
