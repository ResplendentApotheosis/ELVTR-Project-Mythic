# GUT tests for IR-197 (NEW 24 Dec 2026, owner round 10 answer on the 140 ms hitch at an Orb + Rocket spawn on level 17): every effect picture (assets/fx) that a level's specials, combinations, boosters,
# obstacle hits and finale can show is loaded into the cache BEFORE the board accepts the first input, so no `load()` of an assets/fx path happens during play and no frame stalls on a first use.
# NEW API (tests/API_CONTRACT.md section 50.2):
#   FxCatalog (src/presentation/fx_catalog.gd, class_name FxCatalog, all static):
#     required_for_level(level_id: int) -> Array[String]    picture NAMES without folder or size (for example "fx_orb_ball"); both sizes of each are loaded; the set of IR-197 (1); deterministic, no random draw
#     preload_for_level(level_id: int) -> void              loads the whole set into the FxArt cache (idempotent; called during the level load, behind the level intro, before the first input; also on a retry)
#   FxArt: static func is_cached(name: String) -> bool      true when the picture's file(s) are in the cache;   static func clear_cache() -> void   (a test hook: empties the cache)
#          static func cached_names() -> Array[String]      names (without folder or size) with a cached picture
#   The existing FxPool.runtime_loads (loads while a playback is on) is the owner's "counter that wraps the loading function": it reads 0 over the scripted run.
# The timing half of IR-197 test 3 (the first Orb + Rocket spawn within 10 ms of the second) is NOT asserted here: wall-clock frame times in a headless run are too noisy; its deterministic form is
#   "no load during the first spawn" (tests 2 and 3 below). The owner's 140 ms is the failing reading and shows in tools/timing (IR-190).
# Check: run res://tests/presentation/test_fx_preload_ir197.gd.
extends GutTest

const R3 := preload("res://tests/helpers/round3.gd")
const R8 := preload("res://tests/helpers/round8.gd")
const R9 := preload("res://tests/helpers/round9.gd")
const R10 := preload("res://tests/helpers/round10.gd")
const JM := preload("res://tests/helpers/juice_moves.gd")
const CATALOG: String = "res://src/presentation/fx_catalog.gd"
const ART: String = "res://src/presentation/fx_art.gd"
const LEVEL1_FORBIDDEN: Array[String] = ["fx_orb_ball", "fx_orb_glitter", "fx_firecracker_burst", "fx_rocket_flame", "fx_wing_swish"]
const LEVEL17_NEEDS: Array[String] = ["fx_orb_ball", "fx_rocket_flame", "fx_firecracker_burst", "fx_spark", "fx_dust_puff", "fx_wing_swish"]


func _need() -> bool:
	if not ResourceLoader.exists(CATALOG):
		fail_test("missing API: FxCatalog (src/presentation/fx_catalog.gd, tests/API_CONTRACT.md section 50.2)")
		return false
	var script: Script = load(CATALOG) as Script
	for fn in ["required_for_level", "preload_for_level"]:
		if not script.has_script_method(fn):
			fail_test("missing API: FxCatalog.%s" % fn)
			return false
	var art: Script = load(ART) as Script
	for fn in ["is_cached", "clear_cache", "cached_names"]:
		if not art.has_script_method(fn):
			fail_test("missing API: FxArt.%s" % fn)
			return false
	return true


func _required(level: int) -> Array:
	return (load(CATALOG) as Script).call("required_for_level", level)


func _names(a: Array) -> Array[String]:
	var out: Array[String] = []
	for n in a:
		out.append(String(n))
	return out


# ---------------------------------------------------------------- 1 the set and the cache at the start of the level

func test_IR197_T1_level_17_set_holds_the_orb_ball_the_rocket_line_and_the_firecracker_blast() -> void:
	if not _need():
		return
	var set17: Array[String] = _names(_required(17))
	for n in LEVEL17_NEEDS:
		assert_true(set17.has(n), "required_for_level(17) holds %s" % n)
	assert_eq(set17, _names(_required(17)), "deterministic: the same call gives the same set")
	var cached_before: int = (load(ART) as Script).call("cached_names").size()
	assert_gte(cached_before, 0)


func test_IR197_T1b_after_the_preload_every_required_picture_is_in_the_cache_before_any_move() -> void:
	if not _need():
		return
	(load(ART) as Script).call("clear_cache")
	(load(CATALOG) as Script).call("preload_for_level", 17)
	for n in _names(_required(17)):
		assert_true(bool((load(ART) as Script).call("is_cached", n)), "%s is cached after the level 17 preload" % n)


func test_IR197_T1c_the_built_scene_has_every_picture_cached_when_the_board_first_accepts_input() -> void:
	if not _need():
		return
	(load(ART) as Script).call("clear_cache")
	var made: Dictionary = await R9.open_scene(self, 17)
	var scene: Control = made.scene
	var session: LevelSession = scene.get("session")
	assert_not_null(session)
	for n in _names(_required(17)):
		assert_true(bool((load(ART) as Script).call("is_cached", n)), "%s is cached by the time the level screen is up (no first-use loading)" % n)
	R9.cleanup(made.path)


# ---------------------------------------------------------------- 2 and 3 a scripted run loads nothing

func _scripted_moves() -> Array[String]:
	return ["orb_rocket", "orb_firecracker", "orb_crane", "crane_crane", "rocket_firecracker", "orb_rocket", "finale"]


func _board_for(id: String) -> BoardModel:
	if id == "rocket_firecracker":
		var b: BoardModel = JM.board_for("rocket")
		b.set_piece(5, 4, "firecracker", "")
		return b
	if id == "finale":
		var f: BoardModel = JM.board_for("plain")
		f.moves = 10
		return f
	return JM.board_for(id)


func _run_move(id: String, b: BoardModel) -> Array[BoardEvent]:
	if id == "finale":
		return MatchResolver.fire_finale(b)
	return MatchResolver.swap(b, Vector2i(4, 4), Vector2i(5, 4))


func test_IR197_T2_a_scripted_run_of_every_combination_makes_no_load_of_an_effect_picture() -> void:
	if not _need():
		return
	(load(ART) as Script).call("clear_cache")
	(load(CATALOG) as Script).call("preload_for_level", 17)
	FxPool.reset_counters()
	var order: Array[String] = []
	FxPool.begin_playback()
	for id in _scripted_moves():
		var b: BoardModel = _board_for(id)
		var s: Dictionary = R10.scene_on(self, b)
		var r: Dictionary = await R10.play_recorded(self, s, func(bb: BoardModel) -> Array[BoardEvent]: return _run_move(id, bb), 8.0)
		order.append("%s:%d loads" % [id, FxPool.runtime_loads])
		assert_gt((r.frames as Array).size(), 0, "%s was played" % id)
	FxPool.end_playback()
	assert_eq(FxPool.runtime_loads, 0, "no assets/fx picture was loaded from the first input to the end (per move: %s)" % ", ".join(PackedStringArray(order)))
	assert_eq(FxPool.created_during_playback, 0, "and no effect node was made while moves played")


func test_IR197_T3_the_first_orb_rocket_spawn_loads_nothing_and_the_second_does_not_either() -> void:
	if not _need():
		return
	(load(ART) as Script).call("clear_cache")
	(load(CATALOG) as Script).call("preload_for_level", 17)
	FxPool.reset_counters()
	var loads: Array[int] = []
	for pass_no in range(2):
		FxPool.begin_playback()
		var b: BoardModel = JM.board_for("orb_rocket", 1 + pass_no)
		var s: Dictionary = R10.scene_on(self, b)
		await R10.play_recorded(self, s, func(bb: BoardModel) -> Array[BoardEvent]: return MatchResolver.swap(bb, Vector2i(4, 4), Vector2i(5, 4)), 8.0)
		FxPool.end_playback()
		loads.append(FxPool.runtime_loads)
	assert_eq(loads, [0, 0], "no first-use cost: the first spawn loaded nothing, as the second")


# ---------------------------------------------------------------- 4 retry, level 1, the cache never shrinks

func test_IR197_T4_level_1_loads_only_what_it_can_show_and_the_cache_never_shrinks() -> void:
	if not _need():
		return
	var one: Array[String] = _names(_required(1))
	for n in LEVEL1_FORBIDDEN:
		assert_false(one.has(n), "level 1 needs no %s (no special exists there)" % n)
	var seventeen: Array[String] = _names(_required(17))
	for n in one:
		assert_true(seventeen.has(n), "everything level 1 can show is also in level 17's set (%s)" % n)
	var art: Script = load(ART) as Script
	var cat: Script = load(CATALOG) as Script
	art.call("clear_cache")
	cat.call("preload_for_level", 1)
	var after_one: int = (art.call("cached_names") as Array).size()
	for n in LEVEL1_FORBIDDEN:
		assert_false(bool(art.call("is_cached", n)), "level 1's preload did not load %s" % n)
	cat.call("preload_for_level", 17)
	var after_17: int = (art.call("cached_names") as Array).size()
	assert_gte(after_17, after_one, "the cache count does not shrink")
	cat.call("preload_for_level", 17)   # a retry: the preload runs again or the cache is reused; either way everything is there
	assert_gte((art.call("cached_names") as Array).size(), after_17, "a retry keeps every picture")
	for n in seventeen:
		assert_true(bool(art.call("is_cached", n)), "%s is cached after the retry" % n)


# ---------------------------------------------------------------- 5 no logic change

func test_IR197_T5_events_board_and_random_state_equal_a_run_without_the_preload() -> void:
	if not _need():
		return
	var art: Script = load(ART) as Script
	var cat: Script = load(CATALOG) as Script
	art.call("clear_cache")
	var cold: BoardModel = JM.board_for("orb_rocket", 5)
	var e_cold: Array[BoardEvent] = MatchResolver.swap(cold, Vector2i(4, 4), Vector2i(5, 4))
	cat.call("preload_for_level", 17)
	var warm: BoardModel = JM.board_for("orb_rocket", 5)
	var h0: int = R8.model_hash(warm)
	cat.call("preload_for_level", 17)
	assert_eq(R8.model_hash(warm), h0, "the preload touches no board and draws no random number")
	var e_warm: Array[BoardEvent] = MatchResolver.swap(warm, Vector2i(4, 4), Vector2i(5, 4))
	assert_eq(JM.sig(e_cold), JM.sig(e_warm), "the event list is the same with and without the preload")
	assert_eq(R8.model_hash(cold), R8.model_hash(warm), "the board, goals and random state are the same")
