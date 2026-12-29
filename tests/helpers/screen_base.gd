# Base class for the item 8 screen tests (IR-306 to IR-317, 28 Dec 2026): a real greybox scene on a THROWAWAY save (never user://greybox_save.json), a fake-free
# scene clock (Callable(scene, "_now")) and small search helpers. Node names the tests look for are listed in tests/API_CONTRACT_b.md section C.
# Check: used by tests/screens/*.gd.
extends GutTest

const SCENE: String = "res://scenes/greybox/greybox.tscn"
const PHONE_SIZES: Dictionary = {   # 29 Dec 2026: 412x915 and 538x802 are the primary sizes (IR-306 test 5)
	"412x915": Vector2(1080, 1080.0 * 915.0 / 412.0), "538x802": Vector2(1920.0 * 538.0 / 802.0, 1920),
	"390x844": Vector2(1080, 1080.0 * 844.0 / 390.0), "360x800": Vector2(1080, 2400), "820x1180": Vector2(1920.0 * 820.0 / 1180.0, 1920),
}
const ALL_BEATS: Array = [1, 7, 15, 16, 17, 20, 25, 30, 35, 40, 45, 50]

var _scratch: Array[String] = []


func after_each() -> void:
	for p in _scratch:
		for f in [p, p + ".tmp", p + ".bak"]:
			if FileAccess.file_exists(f):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	_scratch = []
	for bus in ["Music", "SFX"]:   # a test that muted a bus must not leave it muted for the next one
		var i: int = AudioServer.get_bus_index(bus)
		if i >= 0:
			AudioServer.set_bus_mute(i, false)


func scratch_path(tag: String = "screen") -> String:
	var p: String = "user://zf_%s_%d_%d.json" % [tag, Time.get_ticks_usec(), _scratch.size()]
	_scratch.append(p)
	return p


## A throwaway SaveService with these values (a fresh clock is the scene's own when `scene` is given).
func make_save(values: Dictionary = {}, scene: Object = null) -> SaveService:
	var path: String = scratch_path("save")
	var clock: Callable = Callable(scene, "_now") if scene != null else (func() -> int: return 1700000000)
	var s: SaveService = SaveService.new(path, clock)
	if not values.is_empty():
		s.debug_set(values)
	return s


## The greybox scene showing the landing page for a save with `values` (beats seen by default so the comic does not open).
func open_home(values: Dictionary = {}, vp: Vector2 = Vector2(1080, 1920)) -> Control:
	var scene: Control = (load(SCENE) as PackedScene).instantiate() as Control
	var boot: String = scratch_path("boot")
	var data: Dictionary = {"seen_beats": ALL_BEATS.duplicate(), "next_level": 1, "coins": 500, "lives": 5}
	data.merge(values, true)
	SaveService.new(boot, func() -> int: return 1700000000).debug_set(data)
	scene.set("save_path", boot)   # before _ready, so the real save is never opened
	add_child_autofree(scene)
	var s: SaveService = SaveService.new(boot, Callable(scene, "_now"))
	scene.save = s
	scene.session = LevelSession.new(LevelLoader.level_path(maxi(s.next_level(), 1)), s)
	scene.call("set_view_size", vp)
	scene.call("show_home")
	await get_tree().process_frame
	await get_tree().process_frame
	return scene


func frames(n: int = 2) -> void:
	for i in range(n):
		await get_tree().process_frame


## The first node called `node_name` anywhere under `root`, or null (the test then fails with a clear message).
func find(root: Node, node_name: String) -> Node:
	var n: Node = root.find_child(node_name, true, false)
	if n == null:
		fail_test("no node named %s under %s (API_CONTRACT_b.md section C)" % [node_name, root.name])
	return n


func has_node_named(root: Node, node_name: String) -> bool:
	return root.find_child(node_name, true, false) != null


## Every Label and BaseButton text under `root`, visible or not.
func all_texts(root: Node) -> Array[String]:
	var out: Array[String] = []
	for n in root.find_children("*", "Control", true, false):
		if n is Label:
			out.append((n as Label).text)
		elif n is BaseButton and "text" in n:
			out.append(String(n.get("text")))
	return out


func press(button: Node) -> void:
	if button is BaseButton:
		(button as BaseButton).pressed.emit()
	else:
		fail_test("%s is not a button" % button)


func scene_has(scene: Object, fn: String) -> bool:
	if not scene.has_method(fn):
		fail_test("missing API: GreyboxScene.%s() (API_CONTRACT_b.md section C)" % fn)
		return false
	return true


func static_call(path: String, fn: String, args: Array = []) -> Variant:
	var s: Script = load(path) as Script if ResourceLoader.exists(path) else null
	if s == null:
		fail_test("missing class file %s (API_CONTRACT_b.md)" % path)
		return null
	var found: bool = false
	for m in s.get_script_method_list():
		if String(m.name) == fn:
			found = true
	if not found:
		fail_test("missing API: %s.%s (API_CONTRACT_b.md)" % [path.get_file(), fn])
		return null
	return s.callv(fn, args)


## A Variant that may be null (a missing API) read as a bool: false for anything but `true`.
func truthy(v: Variant) -> bool:
	return v is bool and v


## The text of a Label or button, or "" when the node is missing (so a missing node fails an assert, not a script error).
func text_of(n: Node) -> String:
	if n is Label:
		return (n as Label).text
	if n is BaseButton and "text" in n:
		return String(n.get("text"))
	return ""
