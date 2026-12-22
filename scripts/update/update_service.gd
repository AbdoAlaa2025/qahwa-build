extends Node
## Updater — التحديث داخل اللعبة. بيسكت تمامًا لو مفيش نت أو مفيش مانيفست.
## In-app self-updater: checks a version manifest, downloads the APK, verifies
## its sha256, and hands it to the Android installer. Never blocks play, never
## shows anything when offline or when no manifest URL is configured.

signal update_found(info: Dictionary)
signal download_progress(ratio: float)
signal download_failed(reason: String)
signal download_finished(path: String, verified: bool)

const CONFIG_PATH := "res://data/update_config.json"
const STATE_PATH := "user://update_state.json"

var config: Dictionary = {}
var manifest: Dictionary = {}
var manifest_url: String = ""
var last_error: String = ""
var state: Dictionary = {"version_code": 0, "path": "", "sha256": ""}
var _http: HTTPRequest = null
var _download_http: HTTPRequest = null
var _busy: bool = false

func _ready() -> void:
	config = _read_json(CONFIG_PATH)
	manifest_url = String(config.get("manifest_url", ""))
	state = _read_json(STATE_PATH)
	_http = HTTPRequest.new()
	_http.name = "ManifestRequest"
	_http.timeout = float(config.get("check_timeout_sec", 10))
	_http.request_completed.connect(_on_manifest_completed)
	add_child(_http)
	_download_http = HTTPRequest.new()
	_download_http.name = "DownloadRequest"
	_download_http.timeout = 0.0
	_download_http.request_completed.connect(_on_download_completed)
	add_child(_download_http)

func is_enabled() -> bool:
	return bool(config.get("enabled", false)) and not manifest_url.is_empty()

func current_version_code() -> int:
	return int(ProjectSettings.get_setting("application/config/version_code", 1))

func current_version_name() -> String:
	return String(ProjectSettings.get_setting("application/config/version", "0.1.0"))

## يرجع true لو في إصدار أحدث على السيرفر. صامت تمامًا عند أي فشل شبكة.
func check_for_update() -> bool:
	if not is_enabled() or _busy:
		return false
	_busy = true
	last_error = ""
	var err := _http.request(manifest_url)
	if err != OK:
		_busy = false
		last_error = "request_start_failed"
		return false
	return true

func _on_manifest_completed(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	_busy = false
	if result != HTTPRequest.RESULT_SUCCESS or response_code != 200:
		# أوفلاين أو سيرفر مش متاح: نسكت خالص
		last_error = "network"
		return
	var parsed: Variant = JSON.parse_string(body.get_string_from_utf8())
	if typeof(parsed) != TYPE_DICTIONARY:
		last_error = "bad_manifest"
		return
	var info: Dictionary = parsed
	if not _manifest_valid(info):
		last_error = "incomplete_manifest"
		return
	if int(info.get("version_code", 0)) <= current_version_code():
		last_error = ""
		return
	manifest = info
	_discard_stale(int(info.get("version_code", 0)))
	update_found.emit(info)

func _manifest_valid(info: Dictionary) -> bool:
	for key in ["version_code", "version_name", "apk_url", "sha256", "size"]:
		if not info.has(key):
			return false
	if String(info.get("apk_url", "")).is_empty():
		return false
	if String(info.get("sha256", "")).length() != 64:
		return false
	return true

func release_notes() -> String:
	if manifest.is_empty():
		return ""
	var key := "notes_" + L.locale
	if manifest.has(key):
		return String(manifest[key])
	return String(manifest.get("notes_ar", ""))

func download_path() -> String:
	var dir := String(config.get("download_dir", "user://updates"))
	var code := int(manifest.get("version_code", 0))
	return "%s/qahwa-%d.apk" % [dir, code]

func download_update() -> bool:
	if manifest.is_empty():
		return false
	DirAccess.make_dir_recursive_absolute(String(config.get("download_dir", "user://updates")))
	var target := download_path()
	if FileAccess.file_exists(target):
		DirAccess.remove_absolute(target)
	_download_http.download_file = target
	var err := _download_http.request(String(manifest.get("apk_url", "")))
	if err != OK:
		last_error = "download_start_failed"
		download_failed.emit(last_error)
		return false
	return true

func _process(_delta: float) -> void:
	if _download_http != null and _download_http.get_downloaded_bytes() > 0:
		var total := int(manifest.get("size", 0))
		if total > 0:
			download_progress.emit(clampf(float(_download_http.get_downloaded_bytes()) / float(total), 0.0, 1.0))

func _on_download_completed(result: int, response_code: int, _headers: PackedStringArray, _body: PackedByteArray) -> void:
	var target := download_path()
	if result != HTTPRequest.RESULT_SUCCESS or response_code != 200:
		last_error = "download_failed"
		_safe_delete(target)
		download_failed.emit(last_error)
		return
	if not FileAccess.file_exists(target):
		last_error = "download_missing"
		download_failed.emit(last_error)
		return
	var expected := String(manifest.get("sha256", "")).to_lower()
	var actual := sha256_of_file(target)
	if actual != expected:
		last_error = "sha_mismatch"
		_safe_delete(target)
		download_failed.emit(last_error)
		return
	state = {"version_code": int(manifest.get("version_code", 0)), "path": target, "sha256": actual}
	_write_state()
	download_finished.emit(target, true)

## حساب sha256 للملف بالتدريج (بدون تحميله كله في الرام).
func sha256_of_file(path: String) -> String:
	if not FileAccess.file_exists(path):
		return ""
	var ctx := HashingContext.new()
	if ctx.start(HashingContext.HASH_SHA256) != OK:
		return ""
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return ""
	while not f.eof_reached():
		var chunk := f.get_buffer(65536)
		if chunk.size() == 0:
			break
		ctx.update(chunk)
	f.close()
	var digest := ctx.finish()
	var out := ""
	for byte in digest:
		out += "%02x" % int(byte)
	return out

func install_downloaded() -> bool:
	var target := String(state.get("path", ""))
	if target.is_empty() or not FileAccess.file_exists(target):
		print("install: FAILED no-file path=", target)
		return false
	var absolute := ProjectSettings.globalize_path(target)
	var ok := AndroidBridge.install_apk(absolute)
	# سطر الحسم: ده نفس المسار اللي زر «حدّث الآن» بينادي عليه
	print("install: ", "VIEW intent handed" if ok else "FAILED bridge-returned-false", " path=", absolute)
	return ok

## يمسح أي ملف تحديث قديم لما ينزل إصدار أحدث.
func _discard_stale(new_version_code: int) -> void:
	var dir := String(config.get("download_dir", "user://updates"))
	if not DirAccess.dir_exists_absolute(dir):
		return
	var d := DirAccess.open(dir)
	if d == null:
		return
	d.list_dir_begin()
	var file := d.get_next()
	while file != "":
		if file.ends_with(".apk") and not file.contains(str(new_version_code)):
			DirAccess.remove_absolute(dir + "/" + file)
		file = d.get_next()

func _safe_delete(path: String) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)

func _read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var raw := FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(raw)
	if typeof(parsed) != TYPE_DICTIONARY:
		return {}
	return parsed

func _write_state() -> void:
	var f := FileAccess.open(STATE_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(state))
		f.close()
