# Takes the owner's review pictures (IR-361): tutorial levels 1, 2, 3, 10, 12, 13, 26, 34, 38, a story scene, the landing page and a pop-up, at 412x915 and 538x802.
# Needs a real window (not --headless). Uses a throwaway save, never the player's. Writes PNGs into screenshots/ (ignored by git).
# Run: godot --path . -s res://tools/screens/screenshot_tool.gd   (optional: -- only=tutorial_level_01_412x915.png). With -- only=pages it takes the Journal, Guardians and How to play (3 tabs) pictures instead. Check: the names from output_names() appear in screenshots/.
extends SceneTree

const OUT_DIR: String = "res://screenshots/"
const SIZES: Array[Vector2i] = [Vector2i(412, 915), Vector2i(538, 802)]
const TUTORIAL_LEVELS: Array[int] = [1, 2, 3, 10, 12, 13, 26, 34, 38]
const SCENE: String = "res://scenes/greybox/greybox.tscn"
const LEVEL12_FIXTURE: String = "res://tests/greybox/fixtures/level_012_no_cart.json"
const STORY_BEAT: int = 7
const STORY_PANEL: int = 3   # beat 7 panel 3: Binturong and Kancil face to face
const PAGES: Array[String] = ["journal", "guardians", "how_specials", "how_combos", "how_boosters"]   # IR-373 to IR-375 review pictures; made only with: -- pages


## The design-view size for a window size: base 1080 x 1920, aspect expand (taller than 9:16 keeps width 1080; wider keeps height 1920).
static func view_for(size: Vector2i) -> Vector2:
	var aspect: float = float(size.x) / float(size.y)
	if aspect < 1080.0 / 1920.0:
		return Vector2(1080.0, 1080.0 / aspect)
	return Vector2(1920.0 * aspect, 1920.0)


static func size_text(size: Vector2i) -> String:
	return "%dx%d" % [size.x, size.y]


## Every file name this tool writes (24: 12 cases at two sizes).
static func output_names() -> Array[String]:
	var out: Array[String] = []
	for size in SIZES:
		for level in TUTORIAL_LEVELS:
			out.append("tutorial_level_%02d_%s.png" % [level, size_text(size)])
		out.append("story_beat_%03d_panel_%d_%s.png" % [STORY_BEAT, STORY_PANEL, size_text(size)])
		out.append("landing_%s.png" % size_text(size))
		out.append("popup_win_%s.png" % size_text(size))
	return out


func _initialize() -> void:
	var only: String = ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("only="):
			only = a.substr(5)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	var made: int = 0
	if only == "pages":   # the main pages: page_<name>_<w>x<h>.png (not part of output_names)
		for size in SIZES:
			for page in PAGES:
				made += int(await _shoot("page_%s_%s.png" % [page, size_text(size)], size, "page", 0))
		print("screenshot tool: wrote %d picture(s) into %s" % [made, ProjectSettings.globalize_path(OUT_DIR)])
		quit()
		return
	for size in SIZES:
		for level in TUTORIAL_LEVELS:
			var file: String = "tutorial_level_%02d_%s.png" % [level, size_text(size)]
			if only == "" or only == file:
				made += int(await _shoot(file, size, "tutorial", level))
		for kind in ["story", "landing", "popup"]:
			for n in output_names():
				if n.begins_with(kind) and n.ends_with("_%s.png" % size_text(size)) and (only == "" or only == n):
					made += int(await _shoot(n, size, kind, 0))
	print("screenshot tool: wrote %d picture(s) into %s" % [made, ProjectSettings.globalize_path(OUT_DIR)])
	quit()


## Builds the game in its own SubViewport of the design-view size, sets up `kind`, and saves one PNG. Returns true when the file was written.
func _shoot(file: String, size: Vector2i, kind: String, level: int) -> bool:
	var vp: Vector2 = view_for(size)
	var holder: SubViewport = SubViewport.new()
	holder.size = Vector2i(roundi(vp.x), roundi(vp.y))
	holder.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(holder)
	var scene: Control = (load(SCENE) as PackedScene).instantiate() as Control
	var path: String = "user://zf_screenshot_%d.json" % Time.get_ticks_usec()
	scene.set("save_path", path)
	holder.add_child(scene)
	await process_frame
	var beats: Array = []
	for i in range(1, 51):
		beats.append(i)
	var s: SaveService = SaveService.new(path, Callable(scene, "_now"))
	s.debug_set({"next_level": maxi(level, 1), "seen_beats": beats if kind != "story" else [], "tutorial_seen": [], "coins": 1000, "lives": 5})
	scene.set("save", s)
	var ok: bool = true
	if kind == "tutorial":
		var level_path: String = LEVEL12_FIXTURE if level == 12 else LevelLoader.level_path(level)
		if not FileAccess.file_exists(level_path):
			printerr("screenshot tool: level file missing: %s" % level_path)
			ok = false
		else:
			scene.set("session", LevelSession.new(level_path, s))
			scene.call("set_view_size", vp)
			scene.call("show_home")
			((scene.get("home_view") as Node).find_child("PlayButton", true, false) as Button).pressed.emit()
			await _frames(3)
			if bool(scene.get("_choosing")):
				scene.call("_on_pre_start")
			scene.call("set_view_size", vp)
			await _frames(45)
	else:
		scene.call("set_view_size", vp)
		scene.call("show_home")
		await _frames(3)
		if kind == "story":
			scene.call("_show_story", STORY_BEAT, Callable())
			for i in range(STORY_PANEL - 1):
				await _frames(3)
				scene.call("_on_story_tap")
			await _frames(10)
		elif kind == "popup":
			var level_path2: String = LevelLoader.level_path(1)
			scene.set("session", LevelSession.new(level_path2, s))
			scene.call("set_view_size", vp)
			((scene.get("home_view") as Node).find_child("PlayButton", true, false) as Button).pressed.emit()
			await _frames(5)
			var texts: Dictionary = ResultTexts.win(0, 0)
			var pops: Node = scene.get("popups") as Node
			(pops.get("win_quip") as Label).text = String(texts.quip)
			pops.call("show_page", "win")
			await _frames(10)
		elif kind == "page":
			await _show_page(scene, file)
		else:
			await _frames(10)
	if ok:
		var img: Image = holder.get_texture().get_image()
		ok = img != null and img.save_png(ProjectSettings.globalize_path(OUT_DIR + file)) == OK
	holder.queue_free()
	for f in [path, path + ".tmp", path + ".bak"]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	await process_frame
	return ok


func _frames(n: int) -> void:
	for i in range(n):
		await process_frame


## Opens the main page named in `file` ("page_journal_412x915.png", "page_how_combos_...") and waits for it to draw.
func _show_page(scene: Control, file: String) -> void:
	var page: String = file.trim_prefix("page_").get_slice("_4", 0).get_slice("_5", 0)
	var screen: String = "how_to_play" if page.begins_with("how_") else page
	scene.call("show_screen", screen)
	await _frames(4)
	if page.begins_with("how_"):
		var tab: String = {"how_specials": "SpecialsTab", "how_combos": "CombosTab", "how_boosters": "BoostersTab"}[page]
		((scene as Node).find_child(tab, true, false) as Button).pressed.emit()
	await _frames(6)
