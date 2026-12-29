# GUT tests for IR-282 (owner playtest 27 Dec 2026, level 38 at 31:46: "after the player spent 300 coins, a long thin bar appears over the booster
# area with no visible button or text"): the "+5 moves" offer page is shown whole or not at all. In every frame, if the pop-up panel is visible the
# offer page is the visible page and each part (title, "+5 moves", price, held coins, Accept, Decline) is visible, non-empty and has a size.
# No new API: reads GreyboxScene.popups (GreyboxPopups) and its panel. Throwaway saves and level files only.
# Check: run res://tests/greybox/test_offer_whole_ir282.gd.
extends GutTest

const UF := preload("res://tests/helpers/ui_fixes.gd")

var _paths: Array = []


func after_each() -> void:
	UF.cleanup(_paths)
	_paths = []


## Level 38 file, 1 move, a goal the primed move never reaches, so the move ends the attempt's moves.
func _open_38(coins: int) -> Control:
	var o: Dictionary = await UF.open(self, 38, 1, UF.FAR, {"coins": coins})
	_paths.append_array(o.paths)
	return o.scene


## What is wrong with the pop-up panel right now (empty = whole or fully hidden).
func _problems(scene: Control) -> Array[String]:
	var out: Array[String] = []
	var popups: GreyboxPopups = scene.get("popups") as GreyboxPopups
	var panel: Control = popups.get("_panel") as Control
	var pages: Dictionary = popups.get("_pages")
	if not panel.visible:
		for key in pages:
			if (pages[key] as Control).visible:
				out.append("page %s is visible while the panel is hidden" % key)
		return out
	var page: Control = pages.get("offer") as Control
	if not page.visible:
		return out   # another page is up (not the offer)
	if panel.size.x <= 0.0 or panel.size.y <= 0.0:
		out.append("panel has no size")
	for node in page.find_children("*", "Label", true, false):
		var l: Label = node as Label
		if l.is_visible_in_tree() and l.text.strip_edges() == "":
			out.append("visible empty label %s" % l.name)
	for b in [popups.accept_button, popups.decline_button]:
		var btn: Button = b as Button
		if not btn.is_visible_in_tree():
			out.append("button %s hidden while the panel shows" % btn.text)
		elif btn.size.x <= 0.0 or btn.size.y <= 0.0 or btn.text.strip_edges() == "":
			out.append("button %s has no size or text" % btn.text)
	for needle in ["Out of moves!", "+5 moves"]:   # IR-315: the buy line reads "+5 moves for P coins"
		var found: bool = false
		for node in page.find_children("*", "Label", true, false):
			if (node as Label).is_visible_in_tree() and (node as Label).text.begins_with(needle):
				found = true
		if not found:
			out.append("label '%s' missing or hidden" % needle)
	if not popups.offer_price.is_visible_in_tree() or not popups.offer_held.is_visible_in_tree():
		out.append("price or coins-held row hidden")
	return out


func _watch_frames(scene: Control, frames: int, tag: String) -> void:
	for i in range(frames):
		assert_eq(_problems(scene), [] as Array[String], "%s, frame %d" % [tag, i])
		await get_tree().process_frame


func test_IR282_T1_level_38_second_offer_after_spending_300_coins_is_whole() -> void:
	var scene: Control = await _open_38(300)
	var session: LevelSession = scene.get("session")
	UF.swap(scene)
	await UF.settle(self, scene)
	assert_eq(session.state, LevelSession.OFFER, "precondition: the first offer (out of moves)")
	assert_eq(session.coins(), 300)
	await _watch_frames(scene, 20, "first offer")
	(scene.get("popups") as GreyboxPopups).accept_button.pressed.emit()
	await get_tree().process_frame
	assert_eq(session.coins(), 0, "300 coins spent")
	assert_eq(session.state, LevelSession.PLAYING)
	await _watch_frames(scene, 10, "after accepting")
	var board: BoardModel = session.board()
	board.moves = 1
	UF.prime(scene)
	UF.swap(scene)
	for i in range(40):
		assert_eq(_problems(scene), [] as Array[String], "second offer while it opens, frame %d" % i)
		await get_tree().process_frame
	await UF.settle(self, scene)
	assert_eq(session.state, LevelSession.OFFER, "the second run-out shows the offer again")
	assert_eq(scene.call("_current_page"), "offer")
	await _watch_frames(scene, 30, "second offer settled")
	var popups: GreyboxPopups = scene.get("popups") as GreyboxPopups
	assert_true(popups.accept_button.is_visible_in_tree() and popups.decline_button.is_visible_in_tree(), "both buttons are on screen")
	assert_true(popups.offer_warning.is_visible_in_tree() and popups.offer_warning.text != "", "with no coins left the warning line explains why (IR-37)")


func test_IR282_T2_the_offer_is_whole_in_every_frame_while_it_opens_and_closes() -> void:
	var scene: Control = await _open_38(1000)
	var popups: GreyboxPopups = scene.get("popups") as GreyboxPopups
	UF.swap(scene)
	for i in range(240):
		assert_eq(_problems(scene), [] as Array[String], "opening, frame %d" % i)
		await get_tree().process_frame
		if scene.call("_current_page") == "offer":
			break
	await _watch_frames(scene, 5, "open")
	popups.decline_button.pressed.emit()
	for i in range(10):
		assert_eq(_problems(scene), [] as Array[String], "closing, frame %d" % i)
		await get_tree().process_frame


func test_IR282_T3_closing_the_offer_hides_every_part_in_the_same_frame() -> void:
	for accept in [true, false]:
		var scene: Control = await _open_38(1000)
		var popups: GreyboxPopups = scene.get("popups") as GreyboxPopups
		UF.swap(scene)
		await UF.settle(self, scene)
		assert_eq(scene.call("_current_page"), "offer", "precondition (accept=%s)" % accept)
		var button: Button = popups.accept_button if accept else popups.decline_button
		button.pressed.emit()   # no frame awaited: the same frame
		if accept:
			assert_eq(scene.call("_current_page"), "", "accepted: no pop-up page")
		assert_false(popups.accept_button.is_visible_in_tree(), "accept=%s: Accept hidden at once" % accept)
		assert_false(popups.decline_button.is_visible_in_tree(), "accept=%s: Decline hidden at once" % accept)
		assert_false((popups.get("_panel") as Control).visible and (popups.get("_pages")["offer"] as Control).visible, "accept=%s: no offer panel left (no thin bar)" % accept)
		assert_eq(popups.current_page() == "offer", false)
		scene.queue_free()
		await get_tree().process_frame


func test_IR282_T4_a_booster_tap_while_the_offer_is_up_does_nothing_and_the_bar_is_under_the_pop_up() -> void:
	var scene: Control = await _open_38(1000)
	var session: LevelSession = scene.get("session")
	UF.swap(scene)
	await UF.settle(self, scene)
	assert_eq(session.state, LevelSession.OFFER, "precondition")
	(scene.get("hud") as GreyboxHud).booster_pressed.emit("hoof_tap")
	await get_tree().process_frame
	assert_eq(session.armed_hero_booster(), "", "nothing is armed while the offer is up")
	assert_eq(session.state, LevelSession.OFFER, "still the offer")
	var hud: Node = scene.get("hud") as Node
	var popups: Node = scene.get("popups") as Node
	assert_gt(popups.get_index(), hud.get_index(), "the pop-ups are drawn above the booster bar, never under it")


## Visible, wide and thin controls with no text, no icon and no visible child of their own near the booster bar: a "bare bar".
func _bare_bars(scene: Control) -> Array[String]:
	var out: Array[String] = []
	var hud: GreyboxHud = scene.get("hud") as GreyboxHud
	var zone: Rect2 = hud.bottom_strip_rect().grow(120.0)
	for n in scene.find_children("*", "Control", true, false):
		var c: Control = n as Control
		if not c.is_visible_in_tree() or c is Label or c is Button or c is TextureRect or c is Container and c.get_child_count() > 0:
			continue
		var r: Rect2 = c.get_global_rect()
		if r.size.x >= 300.0 and r.size.y > 0.0 and r.size.y <= 60.0 and zone.intersects(r) and not hud.is_ancestor_of(c):
			var has_content: bool = false
			for k in c.get_children():
				if k is Control and (k as Control).visible:
					has_content = true
			if not has_content:
				out.append("%s %s" % [c.get_path(), r])
	return out


func test_IR282_T5_real_level_38_with_its_prompt_up_has_no_bare_bar_in_the_offer_frames() -> void:
	var R9 := load("res://tests/helpers/round9.gd")
	var o: Dictionary = await R9.open_scene(self, 38, Vector2(1080, 1920), {"coins": 300})
	_paths.append(o.path)
	var scene: Control = o.scene
	var session: LevelSession = scene.get("session")
	var until: int = Time.get_ticks_msec() + 3000
	while not (scene.get("prompt_bubble") as Control).visible and Time.get_ticks_msec() < until:
		await get_tree().process_frame
	session.board().moves = 1
	UF.prime(scene)
	UF.swap(scene)
	var frames: int = 0
	while frames < 400:
		assert_eq(_bare_bars(scene), [] as Array[String], "frame %d: no bare bar" % frames)
		assert_eq(_problems(scene), [] as Array[String], "frame %d: the offer is whole or hidden" % frames)
		await get_tree().process_frame
		frames += 1
		if session.state == LevelSession.OFFER and not (scene.get("queue") as AnimationQueue).is_playing() and frames > 30:
			break
	assert_eq(session.state, LevelSession.OFFER, "precondition: the level-38 offer is up (the move did not win)")
