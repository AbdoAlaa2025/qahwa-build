class_name UpdatePanel
extends PanelBase
## نافذة التحديث: بتقول إيه الجديد، بتنزّل، وبتتحقق، وبعدها بتسلّم الملف لأندرويد.
## Update panel: release notes, download with progress, sha check, then install.

var info: Dictionary = {}
var status_label: Label = null
var progress: ProgressBar = null
var action_button: Button = null
var later_button: Button = null
var hint_label: Label = null
var downloaded_path: String = ""

func setup_update(data: Dictionary) -> void:
	info = data
	title_key = "update_available"

func _ready() -> void:
	super._ready()
	Updater.download_progress.connect(_on_progress)
	Updater.download_failed.connect(_on_failed)
	Updater.download_finished.connect(_on_finished)

func build_content() -> void:
	var version_name := String(info.get("version_name", ""))
	var size_kb := int(info.get("size", 0)) / 1024
	content.add_child(UITheme.label(L.t("update_version", {"value": L.num(version_name)}), 24, UITheme.COL_GOLD))
	content.add_child(UITheme.label(L.t("update_size", {"value": L.t("seconds_value", {"value": L.num(size_kb)})}), 18, UITheme.COL_MUTED))

	content.add_child(UITheme.spacer(8))
	content.add_child(UITheme.label(L.t("update_notes"), 22, UITheme.COL_GOLD))
	var notes := String(info.get("notes_" + L.locale, info.get("notes_ar", "")))
	content.add_child(UITheme.label(notes, 19, UITheme.COL_CREAM, true))

	content.add_child(UITheme.spacer(12))
	progress = ProgressBar.new()
	progress.custom_minimum_size = Vector2(0, 18)
	progress.max_value = 100.0
	progress.value = 0.0
	progress.show_percentage = false
	content.add_child(progress)

	status_label = UITheme.label("", 18, UITheme.COL_MUTED, true)
	content.add_child(status_label)

	action_button = UITheme.button(L.t("update_now"), 66, 23)
	action_button.pressed.connect(_on_action)
	content.add_child(action_button)

	later_button = UITheme.button(L.t("update_later"), 60, 21)
	later_button.pressed.connect(close)
	content.add_child(later_button)

	hint_label = UITheme.label(L.t("update_install_hint"), 17, UITheme.COL_MUTED, true)
	content.add_child(hint_label)

func _on_action() -> void:
	if not downloaded_path.is_empty():
		_install()
		return
	status_label.text = L.t("update_downloading")
	action_button.disabled = true
	Updater.download_update()

func _on_progress(ratio: float) -> void:
	if progress != null:
		progress.value = ratio * 100.0

func _on_failed(reason: String) -> void:
	if status_label == null:
		return
	status_label.text = L.t("update_failed") if reason != "sha_mismatch" else L.t("update_sha_failed")
	status_label.add_theme_color_override("font_color", UITheme.COL_RED)
	if action_button != null:
		action_button.disabled = false
		action_button.text = L.t("update_retry")

func _on_finished(path: String, verified: bool) -> void:
	downloaded_path = path if verified else ""
	if status_label == null:
		return
	if verified:
		status_label.text = L.t("update_verify") + " ✓"
		status_label.add_theme_color_override("font_color", UITheme.COL_GREEN)
		action_button.disabled = false
		action_button.text = L.t("update_now")
		_install()
	else:
		_on_failed("sha_mismatch")

func _install() -> void:
	if AndroidBridge.is_available() and not AndroidBridge.can_install_packages():
		AndroidBridge.open_install_settings()
		if status_label != null:
			status_label.text = L.t("update_install_unavailable")
		return
	if Updater.install_downloaded():
		if status_label != null:
			status_label.text = L.t("update_ready")
			status_label.add_theme_color_override("font_color", UITheme.COL_GREEN)
	else:
		if status_label != null:
			status_label.text = L.t("update_install_unavailable")
			status_label.add_theme_color_override("font_color", UITheme.COL_RED)
