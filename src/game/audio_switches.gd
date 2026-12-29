# The three player switches (IR-307, IR-308): music, sound effects, vibration. Music and SFX are two audio buses; vibration is a flag.
# Values live in the save's settings ("music", "sfx", "vibration"; default on). Only the Settings screen changes them.
# Check: run tests/screens/test_settings_audio_ir307_308.gd with -gselect=test_settings_audio_ir307_308.
class_name AudioSwitches
extends RefCounted

const KEYS: Array[String] = ["music", "sfx", "vibration"]
const BUSES: Dictionary = {"music": "Music", "sfx": "SFX"}


## Makes the Music and SFX buses if missing, then mutes each one as the save says. Call once at start, before any sound.
static func apply(save: SaveService) -> void:
	for key in BUSES:
		var bus: String = String(BUSES[key])
		if AudioServer.get_bus_index(bus) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
		AudioServer.set_bus_mute(AudioServer.get_bus_index(bus), not bool(save.setting(key)))


## Saves one switch ("music", "sfx" or "vibration") and applies it.
static func set_switch(save: SaveService, which: String, on: bool) -> void:
	if not KEYS.has(which):
		return
	save.set_setting(which, on)
	apply(save)


## A short buzz; does nothing (false) when vibration is off.
static func haptic(save: SaveService, ms: int = 40) -> bool:
	if not bool(save.setting("vibration")):
		return false
	Input.vibrate_handheld(ms)
	return true
