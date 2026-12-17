# Test helper: the water gourd's obstacle ID, read from the ONE constant in src/ (IR-103, IR-104; OQ-191).
# `src/obstacles/ob17_water_gourd.gd` must hold `const WATER_GOURD_ID: String = "OB17"`. Until that file exists the
# helper returns the working ID "OB17" so the tests still run and fail for the right reason.
# Check: any gourd test; renaming the constant must not break a test.
extends RefCounted

const SRC_PATH: String = "res://src/obstacles/ob17_water_gourd.gd"
const WORKING_ID: String = "OB17"


static func id() -> String:
	if ResourceLoader.exists(SRC_PATH):
		var script: Variant = load(SRC_PATH)
		if script != null:
			var constants: Dictionary = script.get_script_constant_map()
			if constants.has("WATER_GOURD_ID"):
				return String(constants["WATER_GOURD_ID"])
	return WORKING_ID


## True when the engineer has created the constant file (tests that need it can say so in their message).
static func exists() -> bool:
	return ResourceLoader.exists(SRC_PATH)
