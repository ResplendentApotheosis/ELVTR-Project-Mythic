# Test helper for the art wiring tests (IR-200 to IR-205): reads a picture file's size straight from disk (no import
# needed) and checks a theme key. Pure logic, no scene.
# Check: used by tests/theme/test_*_ir20*.gd and tests/presentation/test_*_ir20*.gd.
extends RefCounted


## The pixel size of the picture at `path` (res://...), or Vector2i.ZERO when the file is missing or unreadable.
static func png_size(path: String) -> Vector2i:
	if not FileAccess.file_exists(path):
		return Vector2i.ZERO
	var img: Image = Image.load_from_file(ProjectSettings.globalize_path(path))
	if img == null or img.is_empty():
		return Vector2i.ZERO
	return Vector2i(img.get_width(), img.get_height())


## Asserts: `key` is in ObstacleTheme.TEXTURES, its file is `expected_path`, exists on disk and is 256x256.
static func check_key(t: GutTest, key: String, expected_path: String) -> void:
	t.assert_true(ObstacleTheme.TEXTURES.has(key), "TEXTURES has %s" % key)
	if not ObstacleTheme.TEXTURES.has(key):
		return
	t.assert_eq(String(ObstacleTheme.TEXTURES[key]), expected_path, "file of %s" % key)
	t.assert_true(FileAccess.file_exists(expected_path), "%s exists on disk" % expected_path)
	t.assert_eq(png_size(expected_path), Vector2i(256, 256), "%s is 256x256" % expected_path)
