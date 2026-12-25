# Lists which effect pictures (assets/fx) a level can show and loads them into the FxArt cache during the level load,
# before the board takes its first tap (IR-197), so no picture is loaded for the first time while a move plays.
# Check: run res://tests/presentation/test_fx_preload_ir197.gd.
class_name FxCatalog
extends RefCounted

# Debut levels of the specials (GDD): Rocket 2, Firecracker 3, Paper Crane 5, Jade Orb 6.
const BASE: Array[String] = ["fx_spark", "fx_dust_puff", "fx_break_dust", "fx_break_goo", "fx_break_rock", "fx_break_splinter"]


## Picture names (no folder, no size) the level can show: the base set, plus each special's pictures from its debut level.
## Level 17 holds everything an Orb + Rocket, Orb + Firecracker or Orb + Crane needs. No random draw.
static func required_for_level(level_id: int) -> Array[String]:
	var out: Array[String] = BASE.duplicate()
	if level_id >= 2:
		out.append("fx_rocket_flame")
	if level_id >= 3:
		out.append("fx_firecracker_burst")
	if level_id >= 5:
		out.append("fx_wing_swish")
	if level_id >= 6:
		out.append("fx_orb_ball")
	return out


## Loads both sizes of every required picture into the cache. Safe to call again (a cached picture is not loaded twice).
static func preload_for_level(level_id: int) -> void:
	for name in required_for_level(level_id):
		FxArt.load_both(name)
