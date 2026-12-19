extends Node
## SaveManager — حفظ محلي آمن: كتابة ذرّية + نسخة احتياطية + فحص إصدار.
## Local, atomic, versioned save. No server, no network, ever.

const SAVE_PATH := "user://savegame.json"
const BACKUP_PATH := "user://savegame.bak.json"
const TMP_PATH := "user://savegame.tmp.json"
const BEFORE_DELETE_PATH := "user://savegame.before-delete.json"
const BEFORE_IMPORT_PATH := "user://savegame.before-import.json"

var last_error: String = ""
var last_load_note: String = "none"
var autosave_timer: Timer

func _ready() -> void:
	autosave_timer = Timer.new()
	autosave_timer.name = "AutosaveTimer"
	autosave_timer.wait_time = float(Data.config.get("autosave_interval_sec", 30))
	autosave_timer.one_shot = false
	autosave_timer.autostart = false
	autosave_timer.timeout.connect(_on_autosave)
	add_child(autosave_timer)

func start_autosave() -> void:
	if autosave_timer and not autosave_timer.is_stopped():
		return
	autosave_timer.start()

func stop_autosave() -> void:
	if autosave_timer:
		autosave_timer.stop()

func _on_autosave() -> void:
	if GameState.started:
		save_game()

func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH) or FileAccess.file_exists(BACKUP_PATH)

func build_payload() -> Dictionary:
	var payload := GameState.to_dict()
	payload["saved_at"] = Time.get_datetime_string_from_system()
	payload["game"] = "qahwet_el_masryeen"
	payload["app_version"] = str(ProjectSettings.get_setting("application/config/version", ""))
	return payload

func save_game() -> bool:
	last_error = ""
	var payload := build_payload()
	var text := JSON.stringify(payload, "\t")
	if not _write_text(TMP_PATH, text):
		return false
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.copy_absolute(SAVE_PATH, BACKUP_PATH)
	var err := DirAccess.rename_absolute(TMP_PATH, SAVE_PATH)
	if err != OK:
		last_error = "rename_failed:%d" % err
		push_error("SaveManager: rename failed (%d)" % err)
		return false
	EventBus.game_saved.emit(SAVE_PATH)
	return true

## ترجع true لو في حفظ اتحمّل. last_load_note بيقول إيه اللي حصل.
func load_game() -> bool:
	last_error = ""
	last_load_note = "none"
	if not FileAccess.file_exists(SAVE_PATH) and not FileAccess.file_exists(BACKUP_PATH):
		last_load_note = "no_save"
		return false
	var primary := _read_dict(SAVE_PATH)
	if _validate(primary):
		GameState.apply_dict(_migrate(primary))
		last_load_note = "ok"
		_after_load()
		return true
	var backup := _read_dict(BACKUP_PATH)
	if _validate(backup):
		GameState.apply_dict(_migrate(backup))
		last_load_note = "backup"
		_after_load()
		return true
	last_load_note = "corrupt"
	last_error = "corrupt_save"
	return false

func _after_load() -> void:
	L.set_locale(String(GameState.settings.get("locale", "ar")))
	Audio.set_sfx_volume(float(GameState.settings.get("sfx", 0.9)))
	Audio.set_music_volume(float(GameState.settings.get("music", 0.7)))
	Missions.reset_daily_if_needed()
	Missions.update_all()
	EventBus.game_loaded.emit(SAVE_PATH)

func delete_save() -> void:
	# نسخة أمان قبل المسح — المسح مالوش رجعة غير بالملف ده
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.copy_absolute(SAVE_PATH, BEFORE_DELETE_PATH)
	for path in [SAVE_PATH, BACKUP_PATH, TMP_PATH]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	last_load_note = "deleted"

func new_game() -> void:
	GameState.reset_new_game()
	Missions.update_all()

func _write_text(path: String, text: String) -> bool:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		last_error = "open_failed:%s" % path
		push_error("SaveManager: cannot open %s for writing" % path)
		return false
	f.store_string(text)
	f.flush()
	f.close()
	return true

func _read_dict(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var raw := FileAccess.get_file_as_string(path)
	if raw.strip_edges().is_empty():
		return {}
	var json := JSON.new()
	if json.parse(raw) != OK:
		return {}
	if typeof(json.data) != TYPE_DICTIONARY:
		return {}
	return json.data as Dictionary

func _validate(d: Dictionary) -> bool:
	if d.is_empty():
		return false
	if not d.has("gold") or not d.has("placed") or not d.has("level"):
		return false
	var version := int(d.get("save_version", 0))
	if version <= 0 or version > GameState.SAVE_VERSION:
		return false
	return true

## فحص ملف حفظ جاي من برّه: "ok" / "older" / "newer" / "corrupt"
func validate_dict(d: Dictionary) -> String:
	if d.is_empty():
		return "corrupt"
	if not d.has("gold") or not d.has("placed") or not d.has("level"):
		return "corrupt"
	var version := int(d.get("save_version", 0))
	if version <= 0:
		return "corrupt"
	if version > GameState.SAVE_VERSION:
		return "newer"
	if version < GameState.SAVE_VERSION:
		return "older"
	return "ok"

## استيراد حفظ من نص: بياخد نسخة أمان من الحفظ الحالي الأول، وبعدين يطبّق.
## بيرجّع "" لو نجح، أو سبب الفشل.
func import_from_text(text: String) -> String:
	last_error = ""
	var d := _read_dict_from_text(text)
	if d.is_empty():
		last_error = "corrupt_import"
		return "corrupt"
	var verdict := validate_dict(d)
	if verdict == "corrupt" or verdict == "newer":
		last_error = "import_" + verdict
		return verdict
	# نسخة أمان داخلية قبل أي كتابة فوق الحفظ الحالي
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.copy_absolute(SAVE_PATH, BEFORE_IMPORT_PATH)
	GameState.apply_dict(_migrate(d))
	_after_load()
	if not save_game():
		last_error = "import_save_failed"
		return "save_failed"
	return ""

func _read_dict_from_text(text: String) -> Dictionary:
	if text.strip_edges().is_empty():
		return {}
	var json := JSON.new()
	if json.parse(text) != OK:
		return {}
	if typeof(json.data) != TYPE_DICTIONARY:
		return {}
	return json.data as Dictionary

## ترقية ملف حفظ قديم لشكل أحدث. Phase 0 عندها إصدار واحد بس.
func _migrate(d: Dictionary) -> Dictionary:
	var out := d
	if not out.has("settings"):
		out["settings"] = {"locale": "ar", "music": 0.7, "sfx": 0.9}
	if not out.has("mission_state"):
		out["mission_state"] = {}
	return out
