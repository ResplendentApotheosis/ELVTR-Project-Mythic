# Reads and writes the save Dictionary as JSON with a "schema_version" (IR-78). Writes are atomic: the JSON goes
# to "<path>.tmp" first and is then renamed over the save, so a killed app never leaves a half-written file.
# Check: tests/save_service/test_save_roundtrip_ir78.gd.
class_name SaveFile
extends RefCounted

const SCHEMA_VERSION: int = 4   # 2 = stored hero booster uses and tutorial marks (IR-120); 3 = tutorial_seen (IR-125); 4 = settings (IR-174)
const DEFAULT_SETTINGS: Dictionary = {"pangolin_bubble": true, "music": true, "sfx": true, "vibration": true}   # IR-174, IR-307: player settings

const GUARD_OK_PREFIXES: Array[String] = ["user://zf_", "user://test_saves/"]   # IR-343: the only paths a guarded test may touch

static var _test_defaults: Dictionary = {}   # test seam: save fields merged over new_save() (IR-341)
static var _writes: int = 0                  # test seam: successful writes since start
static var _guard_on: bool = false           # IR-343: refuse non-throwaway paths (tests only)
static var _guard_bad: Array = []
static var last_read_migrated: bool = false   # true when the last read() found an older file (SaveService then writes it back)


## A brand-new player's save.
static func new_save() -> Dictionary:
	var fresh: Dictionary = _base_save()
	for key in _test_defaults:
		fresh[key] = _test_defaults[key]
	return fresh


## Test seam (IR-341): `values` are merged over the new-player save; {} clears. Not used in a shipped game.
static func set_test_defaults(values: Dictionary) -> void:
	_test_defaults = values.duplicate(true)


## Test seam: how many writes succeeded since start.
static func writes_done() -> int:
	return _writes


## IR-343: while on, read and write refuse any path outside user://zf_* and user://test_saves/ and record it.
static func set_test_guard(on: bool) -> void:
	_guard_on = on


static func guard_violations() -> Array:
	return _guard_bad.duplicate()


static func clear_guard_violations() -> void:
	_guard_bad.clear()


static func _guard_refuses(path: String) -> bool:
	if not _guard_on:
		return false
	for prefix in GUARD_OK_PREFIXES:
		if path.begins_with(prefix):
			return false
	_guard_bad.append(path)
	return true


static func _base_save() -> Dictionary:
	return {
		"schema_version": SCHEMA_VERSION,
		"level": 1,                      # the next level to play (1..50; 51 once level 50 is won)
		"coins": MetaRules.START_COINS,
		"lives": MetaRules.MAX_LIVES,
		"refill_started_at": 0,          # unix seconds; 0 = no refill countdown running
		"unlimited_until": 0,            # unix seconds; unlimited lives run while the clock is before this
		"streak": 0,
		"chest_waiting": false,
		"fragments": {"rat": 0, "ox": 0},
		"restored": [],
		"boosters_unlocked": [],         # written to the file as "boosters"
		"booster_uses": {},               # id -> stored count 0..3; no entry while locked (IR-120)
		"booster_tutorial_done": [],      # ids whose tutorial use was taken (IR-119)
		"settings": DEFAULT_SETTINGS.duplicate(),   # IR-174: {"pangolin_bubble": bool}
		"tutorial_seen": [],              # IR-125: the prompt ids already shown, e.g. "4.start", "home.first_visit"
		"pre_boosters_unlocked": false,
		"pre_owned": {"rocket": 0, "crane": 0, "firecracker": 0},   # owned counts (OQ-135); an old "pre_boosters" key is ignored (OQ-136 c)
		"tried_levels": [],              # levels with at least one attempt started (for "first try")
		"seen_beats": [],
		"attempt_log": [],
		"life_log": [],
		"open_attempt": {},              # {"level": int, "first_try": bool} while an attempt runs, else {}
	}


## Loads the save at `path`. Missing or unreadable = a new player. If only the temp file survived an
## interrupted write, it is used.
static func read(path: String) -> Dictionary:
	if _guard_refuses(path):
		return new_save()
	var raw: Variant = _parse(path)
	if raw == null:
		raw = _parse(path + ".tmp")
	if raw == null:
		return new_save()
	last_read_migrated = int((raw as Dictionary).get("schema_version", 1)) < SCHEMA_VERSION
	return _fill_in(migrate(raw as Dictionary))


## Migration hook: turns an older save into the current schema.
## Version 2 (IR-120): adds the stored booster uses and tutorial marks, worked out once from the old unlocked list and next level.
static func migrate(data: Dictionary) -> Dictionary:
	var version: int = int(data.get("schema_version", 1))
	# the unlocked list: the file key is "boosters" (an Array; the oldest saves held a Dictionary of counts, which are dropped);
	# "boosters_unlocked" is the in-memory name and is read too
	var unlocked: Array = []
	var raw_list: Array = []
	if data.get("boosters_unlocked") is Array:
		raw_list.append_array(data.boosters_unlocked as Array)
	var from_file: Variant = data.get("boosters")
	if from_file is Array:
		raw_list.append_array(from_file as Array)
	elif from_file is Dictionary:
		for id in (from_file as Dictionary):
			if int((from_file as Dictionary)[id]) > 0:
				raw_list.append(id)
	for name in raw_list:
		# OQ-199: the booster "bamboo_dash" was renamed "peach_toss"; old saves keep their unlock
		var fixed: Variant = "peach_toss" if name == "bamboo_dash" else name
		if not unlocked.has(fixed):
			unlocked.append(fixed)
	if version < 2:
		var next_level: int = int(data.get("level", 1))
		var uses: Dictionary = {}
		var done: Array = []
		for id in MetaRules.HERO_BOOSTERS:
			var unlock_level: int = MetaRules.booster_unlock_level(id)
			var passed: bool = next_level > unlock_level
			if not unlocked.has(id) and not passed:
				continue   # not reached: no entry
			if not unlocked.has(id):
				unlocked.append(id)
			uses[id] = 2 if passed else MetaRules.STORED_USES_ON_UNLOCK
			if passed:
				done.append(id)
		data.booster_uses = uses
		data.booster_tutorial_done = done
	if version < 3 or not (data.get("tutorial_seen") is Array):   # a save with no list at all is an old save
		data.tutorial_seen = _seen_for_old_save(int(data.get("level", 1)))
	elif data.get("tutorial_seen") is Array:
		data.tutorial_seen = _known_ids(data.tutorial_seen as Array)
	if version < 4 or not (data.get("settings") is Dictionary):
		data.settings = DEFAULT_SETTINGS.duplicate()   # IR-174: older saves get the defaults once
	data.erase("boosters")
	data.boosters_unlocked = unlocked
	data.schema_version = maxi(version, SCHEMA_VERSION)
	return data


## Writes `data` to `path` atomically (temp file, then rename). Returns true on success.
static func write(path: String, data: Dictionary) -> bool:
	if _guard_refuses(path):
		return false
	var tmp: String = path + ".tmp"
	var f: FileAccess = FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_error("SaveFile: cannot write %s" % tmp)
		return false
	var out: Dictionary = data.duplicate()   # the file calls the unlocked list "boosters" (IR-120)
	out["boosters"] = out.get("boosters_unlocked", [])
	out.erase("boosters_unlocked")
	f.store_string(JSON.stringify(out, "\t"))
	f.close()
	var from: String = ProjectSettings.globalize_path(tmp)
	var to: String = ProjectSettings.globalize_path(path)
	if DirAccess.rename_absolute(from, to) == OK:
		_writes += 1
		return true
	# some platforms refuse to rename over an existing file: remove it first (read() falls back to .tmp)
	DirAccess.remove_absolute(to)
	if DirAccess.rename_absolute(from, to) != OK:
		push_error("SaveFile: cannot rename %s to %s" % [tmp, path])
		return false
	_writes += 1
	return true


static func _parse(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	var f: FileAccess = FileAccess.open(path, FileAccess.READ)
	if f == null:
		return null
	# JSON.new().parse() reports a bad file through its return code, without the engine error that
	# JSON.parse_string() prints (an invalid save is normal here: it means "start a new player")
	var json: JSON = JSON.new()
	if json.parse(f.get_as_text()) != OK:
		return null
	var parsed: Variant = json.data
	if not (parsed is Dictionary):
		return null
	return parsed


## Starts from a new save and copies in every known field whose type matches; JSON numbers come back as
## floats, so whole numbers are turned back into ints.
static func _fill_in(raw: Dictionary) -> Dictionary:
	var data: Dictionary = new_save()
	for key in data:
		if raw.has(key):
			var value: Variant = _ints(raw[key])
			if typeof(value) == typeof(data[key]):
				data[key] = value
	return data


static func _ints(value: Variant) -> Variant:
	if value is float and is_equal_approx(value, roundf(value)):
		return int(value)
	if value is Array:
		var out: Array = []
		for v in value:
			out.append(_ints(v))
		return out
	if value is Dictionary:
		var out_d: Dictionary = {}
		for k in value:
			out_d[k] = _ints(value[k])
		return out_d
	return value


## IR-125: an older save has already seen every prompt of the levels below its next level, and the home hint once it has played.
static func _seen_for_old_save(next_level: int) -> Array:
	var out: Array = []
	var ids: Array[String] = TutorialPrompts.valid_ids()
	for id in ids:
		if id == TutorialPrompts.HOME_FIRST_VISIT_ID:
			continue
		if int(id.split(".")[0]) < next_level:
			out.append(id)
	if next_level > 1:
		out.append(TutorialPrompts.HOME_FIRST_VISIT_ID)
	return out


## IR-125: ids the game never writes are ignored on load (no duplicates either).
static func _known_ids(raw: Array) -> Array:
	var valid: Array[String] = TutorialPrompts.valid_ids()
	var out: Array = []
	for id in raw:
		if id is String and (valid.is_empty() or valid.has(id)) and not out.has(id):
			out.append(id)
	return out
