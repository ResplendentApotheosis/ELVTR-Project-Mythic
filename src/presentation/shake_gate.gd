# Decides whether the screen may shake (IR-166): only the win finale and Jade Orb + Jade Orb, and only one shake at a time.
# A second request while one runs is refused, so shakes never stack. Pure numbers, no nodes.
# Check: run the GUT suite on res://tests/presentation (test_calm_board_ir166.gd).
class_name ShakeGate
extends RefCounted

const ALLOWED: Array[String] = ["finale", "orb_orb"]

var _until: float = -1.0


## True (and the shake starts) only for an allowed source and only when no shake runs at `now`.
func request(source: String, now: float, duration: float) -> bool:
	if not ALLOWED.has(source) or is_running(now):
		return false
	_until = now + duration
	return true


func is_running(now: float) -> bool:
	return now < _until
