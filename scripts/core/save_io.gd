extends Node
## تصدير واستيراد الحفظ كملف واحد.
## على أندرويد: منتقي ملفات النظام عن طريق كلاس Java (مفيش صلاحيات تخزين، مفيش بلجن).
## على الديسكتوب: ملف في user://exports — للتجربة والاختبار بس.

signal export_done(ok: bool, message: String)
signal import_ready(ok: bool, text: String, note: String)

const JAVA := "com.aladdinadv.qahwetmasryeen.saveshare.SaveIO"
const EXPORT_DIR := "user://exports"
const POLL_SEC := 0.25
const TIMEOUT_SEC := 180.0

var busy: String = ""  # "" | "export" | "import"
var last_message: String = ""

var _timer: Timer
var _elapsed: float = 0.0

func _ready() -> void:
	_timer = Timer.new()
	_timer.name = "SaveIOPoll"
	_timer.wait_time = POLL_SEC
	_timer.one_shot = false
	_timer.autostart = false
	_timer.timeout.connect(_poll)
	add_child(_timer)

func is_android() -> bool:
	return OS.get_name() == "Android" and ClassDB.class_exists("JavaClassWrapper")

func _wrap() -> Variant:
	if not is_android():
		return null
	return JavaClassWrapper.wrap(JAVA)

## بيعمل ملف التصدير ويسلّمه للمكان اللي اللاعب يختاره.
func export_save() -> void:
	if busy != "":
		return
	last_message = ""
	var payload := SaveManager.build_payload()
	var text := JSON.stringify(payload, "\t")
	var fname := "qahwa-save-%s.json" % Time.get_datetime_string_from_system().replace(":", "-").replace(" ", "_")
	var k: Variant = _wrap()
	if k == null:
		_desktop_export(text, fname)
		return
	busy = "export"
	_elapsed = 0.0
	if not bool(k.exportSave(text, fname)):
		busy = ""
		last_message = String(k.lastError())
		export_done.emit(false, last_message)
		return
	_timer.start()

func _desktop_export(text: String, fname: String) -> void:
	DirAccess.make_dir_recursive_absolute(EXPORT_DIR)
	var path := EXPORT_DIR + "/" + fname
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		last_message = L.t("save_export_failed")
		export_done.emit(false, last_message)
		return
	f.store_string(text)
	f.flush()
	f.close()
	last_message = L.t("save_export_ok")
	export_done.emit(true, last_message)

## بيفتح منتقي الملفات للاستيراد.
func start_import() -> void:
	if busy != "":
		return
	last_message = ""
	var k: Variant = _wrap()
	if k == null:
		_desktop_import()
		return
	busy = "import"
	_elapsed = 0.0
	if not bool(k.startImport()):
		busy = ""
		last_message = String(k.lastError())
		import_ready.emit(false, "", "error")
		return
	_timer.start()

func _desktop_import() -> void:
	var dir := DirAccess.open(EXPORT_DIR)
	if dir == null:
		import_ready.emit(false, "", "no_file")
		return
	var newest := ""
	var newest_time := 0
	dir.list_dir_begin()
	var name := dir.get_next()
	while name != "":
		if not dir.current_is_dir() and name.to_lower().ends_with(".json"):
			var path := EXPORT_DIR + "/" + name
			var t := int(FileAccess.get_modified_time(path))
			if t >= newest_time:
				newest_time = t
				newest = path
		name = dir.get_next()
	dir.list_dir_end()
	if newest == "":
		import_ready.emit(false, "", "no_file")
		return
	import_ready.emit(true, FileAccess.get_file_as_string(newest), "")

func _poll() -> void:
	_elapsed += POLL_SEC
	if _elapsed >= TIMEOUT_SEC:
		_timer.stop()
		busy = ""
		import_ready.emit(false, "", "timeout")
		export_done.emit(false, L.t("save_export_failed"))
		return
	var k: Variant = _wrap()
	if k == null:
		_timer.stop()
		busy = ""
		return
	if busy == "export":
		var st := String(k.takeExportStatus())
		if st == "":
			return
		_timer.stop()
		busy = ""
		if st == "ok":
			last_message = L.t("save_export_ok")
			export_done.emit(true, last_message)
		elif st == "cancel":
			last_message = L.t("save_export_cancel")
			export_done.emit(false, last_message)
		else:
			last_message = L.t("save_export_failed")
			export_done.emit(false, last_message)
	elif busy == "import":
		var st2 := String(k.takeImportStatus())
		if st2 == "":
			return
		_timer.stop()
		busy = ""
		if st2 != "ok":
			import_ready.emit(false, "", "cancel" if st2 == "cancel" else "error")
			return
		var text := String(k.takeImportText())
		import_ready.emit(true, text, "")

## بيحلّل نص الملف ويرجّع تقرير: kind = ok/older/newer/corrupt/not_qahwa
func inspect(text: String) -> Dictionary:
	var out := {"kind": "corrupt", "version": 0, "gold": 0, "level": 1, "day": 1, "saved_at": ""}
	if text.strip_edges().is_empty():
		return out
	var json := JSON.new()
	if json.parse(text) != OK:
		return out
	if typeof(json.data) != TYPE_DICTIONARY:
		return out
	var d: Dictionary = json.data
	if String(d.get("game", "")) != "qahwet_el_masryeen":
		out["kind"] = "not_qahwa"
		return out
	var verdict := SaveManager.validate_dict(d)
	out["kind"] = verdict
	out["version"] = int(d.get("save_version", 0))
	out["gold"] = int(d.get("gold", 0))
	out["level"] = int(d.get("level", 1))
	out["day"] = int(d.get("day_number", 1))
	out["saved_at"] = String(d.get("saved_at", ""))
	return out
