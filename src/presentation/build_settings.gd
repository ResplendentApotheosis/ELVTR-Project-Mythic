# BuildSettings (IR-390): the juice and pace settings this build ships, printed first by the hang report and at start-up.
# Check: run tests/presentation/test_baseline_ir390.gd (-gselect=test_baseline_ir390).
class_name BuildSettings
extends RefCounted


static func report_lines() -> PackedStringArray:
	return PackedStringArray([
		"build settings (IR-390):",
		"  pace factor: %.2f" % AnimationSteps.PACE_FACTOR,
		"  early input: %s" % str(AnimationSteps.INPUT_EARLY_ENABLED).to_lower(),
		"  swap wobble: %s" % str(AnimationSteps.SWAP_WOBBLE_ENABLED).to_lower(),
		"  landing squash: %s (landing v2 %s, squash %.2f over %.2f s)" % [str(AnimationSteps.LANDING_JUICE_ENABLED).to_lower(), str(JuiceCurves.LANDING_V2).to_lower(), AnimationSteps.SQUASH_SCALE, AnimationSteps.SQUASH_TIME],
		"  hero scale: %.3f" % HeroScale.HERO_PICTURE_SCALE,
		"  landing factor: %.2f" % float(HeroScale.SCREEN_FACTOR["landing"]),
		"  fall of 1 cell: %.2f s; empty-cell target 0.29 s, gate 0.50 s" % AnimationSteps.FALL_BASE,
	])
