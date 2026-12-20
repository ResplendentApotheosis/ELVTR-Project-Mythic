# The level 50 celebration: confetti falling and sparkles twinkling over the whole view for about 2.5 seconds,
# all drawn in code. Presentation only: no sound, no game rule. Emits `finished` when it ends and frees itself.
# PROVISIONAL (AI, 20 Dec 2026): placeholder; the real effect pictures come in a later PR.
# Check: F5 the greybox scene, win level 50 (F2 debug panel to jump there), close its story scene.
class_name Celebration
extends Control

signal finished

const DURATION: float = 2.5
const CONFETTI: int = 90
const SPARKLES: int = 24
const COLOURS: Array[Color] = [Color("E0483C"), Color("F2B33D"), Color("4FA860"), Color("3A78C8"), Color("E27BB0")]

var _time: float = 0.0
var _confetti: Array[Dictionary] = []   # x, delay, speed, size, spin, colour (shares of the view where it says)
var _sparkles: Array[Dictionary] = []   # x, y (shares), start, size


## `rng` is the seeded generator everything random goes through.
func start(rng: RandomNumberGenerator) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP   # swallow taps while it plays
	for i in CONFETTI:
		_confetti.append({"x": rng.randf(), "delay": rng.randf_range(0.0, 0.8), "speed": rng.randf_range(0.7, 1.2),
			"size": rng.randf_range(0.012, 0.024), "spin": rng.randf_range(-6.0, 6.0),
			"colour": COLOURS[rng.randi_range(0, COLOURS.size() - 1)]})
	for i in SPARKLES:
		_sparkles.append({"x": rng.randf(), "y": rng.randf_range(0.1, 0.8), "start": rng.randf_range(0.0, DURATION - 0.6),
			"size": rng.randf_range(0.02, 0.045)})
	set_process(true)


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()
	if _time >= DURATION:
		set_process(false)
		finished.emit()
		queue_free()


func _draw() -> void:
	var view: Vector2 = size
	var fade: float = clampf((DURATION - _time) / 0.5, 0.0, 1.0)   # everything fades over the last half second
	for c in _confetti:
		var t: float = _time - float(c.delay)
		if t < 0.0:
			continue
		var p: Vector2 = Vector2(float(c.x) * view.x + sin(t * 3.0 + float(c.x) * 9.0) * view.x * 0.03,
			-0.05 * view.y + t * float(c.speed) * view.y * 0.55)
		var w: float = float(c.size) * view.x
		var col: Color = c.colour
		col.a = fade
		draw_set_transform(p, t * float(c.spin), Vector2.ONE)
		draw_rect(Rect2(-w / 2.0, -w / 4.0, w, w / 2.0), col)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for s in _sparkles:
		var t: float = _time - float(s.start)
		if t < 0.0 or t > 0.6:
			continue
		var grow: float = sin(t / 0.6 * PI)   # 0 -> 1 -> 0
		var r: float = float(s.size) * view.x * grow
		var c: Vector2 = Vector2(float(s.x) * view.x, float(s.y) * view.y)
		var col: Color = Color(1.0, 0.95, 0.6, fade)
		draw_line(c - Vector2(r, 0), c + Vector2(r, 0), col, 4.0)
		draw_line(c - Vector2(0, r), c + Vector2(0, r), col, 4.0)
		draw_line(c - Vector2(r, r) * 0.5, c + Vector2(r, r) * 0.5, col, 2.0)
		draw_line(c - Vector2(r, -r) * 0.5, c + Vector2(r, -r) * 0.5, col, 2.0)
