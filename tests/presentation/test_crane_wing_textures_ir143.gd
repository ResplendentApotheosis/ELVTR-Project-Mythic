# GUT tests for IR-143 (playtest round 3, note E): a flying Crane shows two wing pictures ("crane_open" wings spread, "crane_closed"
# wings folded) alternating at 6 or more flaps a second on every flight, each picture shown at least 0.05 s. Presentation only.
# NEW API (tests/API_CONTRACT.md section 42.5):
#   every "crane_takeoff" fire step holds "wing_textures": ["crane_closed", "crane_open"] next to "flap_hz" (6.0 to 10.0)
#   AnimationSteps.wing_texture(step: Dictionary, t: float) -> String   the picture name t seconds after take-off:
#       "crane_open" at t = 0, then alternating each half cycle; "crane_closed" for every t >= the step's duration (the wings fold on landing)
#   AnimationSteps.without_flaps(steps) also removes "wing_textures"
#   PieceArt.wing_texture(name: String) -> Texture2D   the picture for "crane_closed" / "crane_open" (a file or drawn by code, OQ-238);
#       both exist and are not the same picture
# Check: run the GUT suite on res://tests/presentation.
extends GutTest

const R3 := preload("res://tests/helpers/round3.gd")
const JM := preload("res://tests/helpers/juice_moves.gd")
const NA := preload("res://tests/helpers/new_api.gd")
const EPS: float = 0.0005


func _tex(step: Dictionary, t: float) -> String:
	var v: Variant = NA.call_static(self, R3.AS_PATH, "wing_texture", [step, t])
	return String(v) if v != null else ""


func _step_of(id: String) -> Dictionary:
	var r: Dictionary = JM.run(id)
	var offs: Array[int] = JM.fire_indexes(r.steps, "crane_takeoff")
	return (r.steps[offs[0]] as Dictionary).duplicate() if not offs.is_empty() else {}


## Runs of one picture over the flight sampled every 5 ms: [[name, length_seconds], ...].
func _runs(step: Dictionary, dur: float) -> Array:
	var out: Array = []
	var n: int = int(dur / 0.005)
	for i in range(n):
		var name: String = _tex(step, float(i) * 0.005)
		if out.is_empty() or out.back()[0] != name:
			out.append([name, 0.005])
		else:
			out.back()[1] += 0.005
	return out


func test_IR143_the_shortest_flight_alternates_open_and_closed_at_least_two_full_cycles() -> void:
	if not R3.need(self, "wing_texture"):
		return
	var step: Dictionary = _step_of("crane")
	assert_false(step.is_empty())
	if step.is_empty():
		return
	assert_eq(step.get("wing_textures", []), ["crane_closed", "crane_open"], "the step names the two pictures")
	assert_between(float(step.get("flap_hz", 0.0)), 6.0 - EPS, 10.0 + EPS, "6 to 10 flaps a second keeps each picture at least 0.05 s")
	step["duration"] = 0.40
	assert_eq(_tex(step, 0.0), "crane_open", "open at take-off")
	var first_closed: float = -1.0
	for i in range(0, 81):
		if _tex(step, float(i) * 0.005) == "crane_closed":
			first_closed = float(i) * 0.005
			break
	assert_between(first_closed, 0.0, 0.065, "closed within about 0.0625 s (the 0.005 s sample grid can miss the exact boundary)")
	var runs: Array = _runs(step, 0.40)
	var opens: int = 0
	for run in runs:
		if run[0] == "crane_open":
			opens += 1
	assert_gte(opens, 3, "open, closed, open, closed, open: at least 2 full cycles in 0.40 s")
	for k in range(runs.size() - 1):
		assert_gte(float(runs[k][1]), 0.05 - EPS, "no picture is shown for less than 0.05 s (run %d)" % k)
	for run in runs:
		assert_true(run[0] == "crane_open" or run[0] == "crane_closed", "only the two names")


func test_IR143_the_crane_lands_with_closed_wings() -> void:
	if not R3.need(self, "wing_texture"):
		return
	var step: Dictionary = _step_of("crane")
	if step.is_empty():
		return
	assert_eq(_tex(step, float(step.duration)), "crane_closed", "the last picture is closed")
	assert_eq(_tex(step, float(step.duration) + 1.0), "crane_closed")


func test_IR143_four_flights_in_the_air_each_show_both_pictures_over_half_a_second() -> void:
	if not R3.need(self, "wing_texture"):
		return
	var tokens: Dictionary = {"O": [[4, 4]], "RC": [[5, 4]], "R": [[0, 0], [2, 1], [6, 1], [8, 2]]}
	var r: Dictionary = R3.check_events(self, R3.builder(tokens), R3.swap_move(Vector2i(4, 4), Vector2i(5, 4)), "orb + crane")
	var offs: Array[int] = R3.idx(r.steps, "fire", "crane_takeoff")
	assert_eq(offs.size(), 4)
	for i in offs:
		var step: Dictionary = r.steps[i]
		var open: int = 0
		var closed: int = 0
		var t: float = 0.0
		while t < minf(0.5, float(step.duration)):
			if _tex(step, t) == "crane_open":
				open += 1
			else:
				closed += 1
			t += 1.0 / 60.0
		assert_gte(open, 3, "the flyer shows crane_open at least 3 times")
		assert_gte(closed, 3, "and crane_closed at least 3 times")


func test_IR143_every_kind_of_flight_flaps_with_both_pictures() -> void:
	if not R3.need(self, "wing_texture"):
		return
	var cases: Array = []
	cases.append(["tap", R3.builder({"RC": [[4, 4]]}), R3.tap_move(Vector2i(4, 4))])
	cases.append(["crane + firecracker", R3.builder({"RC": [[4, 4]], "RF": [[5, 4]]}), R3.swap_move(Vector2i(4, 4), Vector2i(5, 4))])
	cases.append(["crane + rocket", R3.builder({"RC": [[4, 4]], "R|": [[5, 4]]}), R3.swap_move(Vector2i(4, 4), Vector2i(5, 4))])
	cases.append(["crane + crane", R3.builder({"RC": [[4, 4], [5, 4]]}), R3.swap_move(Vector2i(4, 4), Vector2i(5, 4))])
	cases.append(["bumped", R3.builder({"RC": [[1, 4], [2, 4]], "Y": [[3, 4]], "BC": [[4, 4]]}), R3.swap_move(Vector2i(4, 4), Vector2i(3, 4))])
	for c in cases:
		var r: Dictionary = R3.check_events(self, c[1], c[2], String(c[0]))
		var offs: Array[int] = R3.idx(r.steps, "fire", "crane_takeoff")
		assert_false(offs.is_empty(), "%s: a flight" % c[0])
		for i in offs:
			var step: Dictionary = r.steps[i]
			var seen: Dictionary = {}
			var t: float = 0.0
			while t < float(step.duration):
				seen[_tex(step, t)] = true
				t += 1.0 / 60.0
			assert_true(seen.has("crane_open") and seen.has("crane_closed"), "%s: both pictures are shown (%s)" % [c[0], seen.keys()])


func test_IR143_removing_the_flap_fields_changes_nothing_else() -> void:
	for id in ["crane", "crane_crane", "orb_crane"]:
		var r: Dictionary = JM.run(id)
		var stripped: Variant = NA.call_static(self, R3.AS_PATH, "without_flaps", [r.steps])
		if stripped == null:
			return
		for i in range(r.steps.size()):
			var plain: Dictionary = (r.steps[i] as Dictionary).duplicate(true)
			plain.erase("flap_hz")
			plain.erase("wing_textures")
			assert_eq(plain, (stripped as Array)[i], "%s step %d: only the flap fields differ" % [id, i])
		JM.assert_events_unchanged(self, id)


func test_IR143_both_wing_pictures_exist_and_differ() -> void:
	var path: String = "res://src/theme/piece_art.gd"
	var closed: Variant = NA.call_static(self, path, "wing_texture", ["crane_closed"])
	var open: Variant = NA.call_static(self, path, "wing_texture", ["crane_open"])
	assert_true(closed is Texture2D, "crane_closed exists")
	assert_true(open is Texture2D, "crane_open exists (the art, or drawn by code under OQ-238 Option B)")
	if closed is Texture2D and open is Texture2D:
		var a: Image = (closed as Texture2D).get_image()
		var b: Image = (open as Texture2D).get_image()
		var same: bool = a != null and b != null and a.get_size() == b.get_size() and a.get_data() == b.get_data()
		assert_false(same, "the two pictures are not the same picture")


## Owner round 5 (22 Dec 2026): the real files assets/board/crane_fly_a.png, _b.png, _c.png now exist; frames 0..3 are a, b, c, b (repeating)
## and the code-drawn pair is no longer used for them.
func test_IR143_flight_pictures_cycle_a_b_c_b_from_the_real_files() -> void:
	var path: String = "res://src/theme/piece_art.gd"
	var files: Array = []
	for key in ["a", "b", "c"]:
		files.append("res://assets/board/crane_fly_%s.png" % key)
	var present: bool = true
	for f in files:
		if not ResourceLoader.exists(f):
			present = false
	assert_true(present, "the three art files are imported (run godot --headless --import once)")
	var frames: Array = []
	for i in range(8):
		var t: Variant = NA.call_static(self, path, "fly_texture", [i])
		assert_true(t is Texture2D, "frame %d has a picture" % i)
		frames.append(t)
	if frames.any(func(t: Variant) -> bool: return not (t is Texture2D)):
		return
	var data: Array = []
	for t in frames:
		var img: Image = (t as Texture2D).get_image()
		data.append(img.get_data() if img != null else PackedByteArray())
	assert_eq(data[4], data[0], "the cycle repeats every 4 frames")
	assert_eq(data[5], data[1])
	assert_eq(data[3], data[1], "a, b, c, b: frame 3 is frame 1")
	if present:
		var order: Array = [0, 1, 2, 1]
		for i in range(4):
			var want: Image = (load(files[order[i]]) as Texture2D).get_image()
			assert_eq(data[i], want.get_data(), "frame %d is crane_fly_%s.png" % [i, "abc"[order[i]]])
		for i in range(4):
			var code_drawn: Variant = NA.call_static(self, path, "wing_texture", ["crane_open" if i % 2 == 0 else "crane_closed"])
			if code_drawn is Texture2D:
				assert_ne(data[i], (code_drawn as Texture2D).get_image().get_data(), "frame %d is not the code-drawn fallback" % i)
	# the plan's picture name is always one the view can draw
	var step: Dictionary = _step_of("crane")
	if not step.is_empty() and NA.has_fn(R3.AS_PATH, "wing_texture"):
		var name: String = _tex(step, 0.0)
		assert_true(["crane_open", "crane_closed", "crane_fly_a", "crane_fly_b", "crane_fly_c"].has(name), "the plan names a known picture: %s" % name)
