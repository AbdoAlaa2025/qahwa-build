extends Node
## بروفايل اللاعب المحلي: اسم + شكل كراكتر. أوفلاين بالكامل — مفيش حساب ولا سيرفر.
## Local player profile: a name and a character, stored on the device only.

const PATH := "user://profile.json"

## الكراكتيرات اللي اللاعب يختار منها — نفس أصول اللعبة، مفيش أصول زيادة.
const CHARACTERS := [
	{"id": "student", "name_key": "char_student", "sprite": "res://assets/art/customers/customer_student.png"},
	{"id": "teacher", "name_key": "char_teacher", "sprite": "res://assets/art/customers/customer_teacher.png"},
	{"id": "worker", "name_key": "char_worker", "sprite": "res://assets/art/customers/customer_worker.png"},
	{"id": "businessman", "name_key": "char_businessman", "sprite": "res://assets/art/customers/customer_businessman.png"},
	{"id": "sitta", "name_key": "char_sitta", "sprite": "res://assets/art/customers/customer_sitta.png"},
]

var player_name: String = ""
var character_id: String = ""

func _ready() -> void:
	load_profile()

func has_profile() -> bool:
	return not player_name.strip_edges().is_empty() and not character_id.is_empty()

func load_profile() -> void:
	player_name = ""
	character_id = ""
	if not FileAccess.file_exists(PATH):
		return
	var raw := FileAccess.get_file_as_string(PATH)
	if raw.is_empty():
		return
	var parsed: Variant = JSON.parse_string(raw)
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var d: Dictionary = parsed
	player_name = String(d.get("name", "")).strip_edges()
	character_id = String(d.get("character", ""))
	if not _valid_character(character_id):
		character_id = ""

func _valid_character(id: String) -> bool:
	for c in CHARACTERS:
		if String(c["id"]) == id:
			return true
	return false

## بيحفظ البروفايل. الاسم لازم يبقى فيه حرف واحد على الأقل.
func save_profile(new_name: String, new_character: String) -> bool:
	var clean := new_name.strip_edges()
	if clean.is_empty() or not _valid_character(new_character):
		return false
	player_name = clean
	character_id = new_character
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify({"name": player_name, "character": character_id}, "\t"))
	f.close()
	return true

func character_sprite() -> String:
	for c in CHARACTERS:
		if String(c["id"]) == character_id:
			return String(c["sprite"])
	return String(CHARACTERS[0]["sprite"])

func display_name() -> String:
	return player_name if not player_name.is_empty() else "لاعب"
