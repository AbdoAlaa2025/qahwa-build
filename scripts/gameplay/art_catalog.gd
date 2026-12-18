class_name ArtCatalog
extends RefCounted
## مرساة كل صورة بتتقرأ من manifest المولّد مع الرسومات.
## Every sprite anchor comes from assets/art/manifest.json, so art can be
## replaced without touching gameplay code.

const MANIFEST_PATH := "res://assets/art/manifest.json"
const PREFIX := "res://assets/art/"

static var _items: Dictionary = {}

static func _ensure() -> void:
	if not _items.is_empty():
		return
	var raw := FileAccess.get_file_as_string(MANIFEST_PATH)
	var parsed: Variant = JSON.parse_string(raw)
	if typeof(parsed) == TYPE_DICTIONARY:
		_items = (parsed as Dictionary).get("items", {})

static func entry(texture_path: String) -> Dictionary:
	_ensure()
	return _items.get(texture_path.trim_prefix(PREFIX), {})

static func base_offset(texture_path: String) -> Vector2:
	var e := entry(texture_path)
	if e.is_empty():
		return Vector2(-64, -64)
	return Vector2(-float(e.get("base_x", 64)), -float(e.get("base_y", 64)))

static func size(texture_path: String) -> Vector2:
	var e := entry(texture_path)
	if e.is_empty():
		return Vector2(128, 128)
	return Vector2(float(e.get("w", 128)), float(e.get("h", 128)))
