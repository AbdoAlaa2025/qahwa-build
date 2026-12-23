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

func _init() -> void:
	center_sheet = true
	overlay_alpha = 0.88

func setup_update(data: Dictionary) -> void:
	info = data
	title_key = "update_available"

func _ready() -> void:
	super._ready()
	# نافذة التحديث بتحكي «الجديد» — لازم تشيل ٣–٤ سطور من غير ما اللاعب يحتاج يسحب
	if scroll != null:
		scroll.custom_minimum_size = Vector2(0, 330)
	# نافذة التحديث بتظهر جوه شاشة البداية، فهي بثيم ٢٠٢٧ (بني القهوة) مش النعناعي
	if title_label != null:
		title_label.add_theme_color_override("font_color", UITheme.C27_INK)
	for n in find_children("*", "Button", true, false):
		var b := n as Button
		if b != null and b.text == L.t("close"):
			UITheme.ghost_2027(b)
	Updater.download_progress.connect(_on_progress)
	Updater.download_failed.connect(_on_failed)
	Updater.download_finished.connect(_on_finished)
	# تشخيص: موضع زر «حدّث الآن» على الشاشة — عشان اختبار المحاكي يدوس عليه
	# بالاحداثيات الحقيقية (جودوت بترسم بنفسها، فـuiautomator مش شايف الزراير)
	_report_layout.call_deferred()

func _report_layout() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	if action_button != null:
		var r := action_button.get_global_rect()
		print("UPDATE_UI now=%d,%d,%d,%d" % [int(r.position.x), int(r.position.y), int(r.size.x), int(r.size.y)])
	if later_button != null:
		var r2 := later_button.get_global_rect()
		print("UPDATE_UI later=%d,%d,%d,%d" % [int(r2.position.x), int(r2.position.y), int(r2.size.x), int(r2.size.y)])

func build_content() -> void:
	var version_name := String(info.get("version_name", ""))
	var size_mb: int = int(round(float(int(info.get("size", 0))) / 1048576.0))
	var version_label_text := L.t("update_version", {"value": L.num(version_name)})
	content.add_child(UITheme.label(version_label_text, 24, UITheme.C27_INK))
	print("UPDATE_UI version_label=%s" % version_label_text)
	content.add_child(UITheme.label(L.t("update_size", {"value": L.t("mb_value", {"value": L.num(size_mb)})}), 18, UITheme.COL_MUTED))

	content.add_child(UITheme.label(L.t("update_notes"), 22, UITheme.C27_INK))
	var notes := String(info.get("notes_" + L.locale, info.get("notes_ar", "")))
	# لو الفيد بيبدأ القايمة بسطر فيه رقم النسخة بس، نشيله — النسخة مكتوبة فوق أصلاً
	var note_lines := notes.split("\n", false)
	if not note_lines.is_empty() and _latin_digits(note_lines[0].strip_edges()) == version_name:
		note_lines.remove_at(0)
		notes = "\n".join(note_lines)
	# قايمة نقط، فالقراءة من اليمين — مش نص في النص
	var notes_label := UITheme.label(notes, 18, UITheme.COL_CREAM, true)
	notes_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	content.add_child(notes_label)

	content.add_child(UITheme.spacer(12))
	progress = ProgressBar.new()
	progress.custom_minimum_size = Vector2(0, 18)
	progress.max_value = 100.0
	progress.value = 0.0
	progress.show_percentage = false
	content.add_child(progress)

	status_label = UITheme.label("", 18, UITheme.COL_MUTED, true)
	content.add_child(status_label)

	action_button = UITheme.primary_2027(UITheme.button(L.t("update_now"), 66, 23))
	action_button.pressed.connect(_on_action)
	footer.add_child(action_button)

	later_button = UITheme.ghost_2027(UITheme.button(L.t("update_later"), 60, 21))
	later_button.pressed.connect(close)
	footer.add_child(later_button)

	hint_label = UITheme.label(L.t("update_install_hint"), 17, UITheme.COL_MUTED, true)
	footer.add_child(hint_label)

## أي تحديث أكبر من كده بنسأل قبله: واي فاي ولا بيانات؟ (الحجم بالبايت)
const BIG_DOWNLOAD_BYTES := 20 * 1024 * 1024

func _on_action() -> void:
	print("UPDATE_TAP action")
	if not downloaded_path.is_empty():
		_install()
		return
	# تحديث كبير: نسأل عن الشبكة قبل ما نبدأ التنزيل
	if int(info.get("size", 0)) >= BIG_DOWNLOAD_BYTES:
		_ask_about_data()
		return
	_start_download()

## سؤال الشبكة: اللعبة مش بتقدر تعرف نوع الشبكة من غير صلاحية إضافية،
## فبنسأل اللاعب صريح — والزرار الافتراضي هو «استنى الواي فاي».
func _ask_about_data() -> void:
	var mb := int(info.get("size", 0)) / (1024 * 1024)
	var dialog := ConfirmationDialog.new()
	dialog.title = L.t("update_big_title")
	dialog.dialog_text = L.t("update_big_body", {"value": L.num(mb)})
	dialog.ok_button_text = L.t("update_download_now")
	dialog.cancel_button_text = L.t("update_wait_wifi")
	dialog.add_theme_stylebox_override("panel", UITheme.box(UITheme.C27_PANEL, 18, 2, UITheme.C27_BORDER))
	dialog.add_theme_stylebox_override("embedded_border", UITheme.box(UITheme.C27_PANEL, 18, 2, UITheme.C27_BORDER))
	dialog.get_label().add_theme_color_override("font_color", UITheme.C27_INK)
	dialog.get_label().add_theme_font_size_override("font_size", 20)
	dialog.add_theme_color_override("title_color", UITheme.C27_INK)
	dialog.add_theme_font_size_override("title_font_size", 20)
	dialog.min_size = Vector2i(620, 0)
	dialog.borderless = true
	UITheme.primary_2027(dialog.get_ok_button())
	dialog.get_cancel_button().add_theme_stylebox_override("normal", UITheme.box(UITheme.C27_PANEL, 12, 2, UITheme.C27_BORDER))
	dialog.get_cancel_button().add_theme_color_override("font_color", UITheme.C27_INK)
	dialog.confirmed.connect(_start_download)
	add_child(dialog)
	dialog.popup_centered()

func _start_download() -> void:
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
	status_label.add_theme_color_override("font_color", UITheme.COL_TEXT_DANGER)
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

## لما اللاعب يرجع من شاشة «تثبيت من مصادر غير معروفة» ويكون فعّل الصلاحية،
## منستناهوش يضغط تاني — نكمّل التثبيت لوحده مرة واحدة.
var _retried_install := false

func _notification(what: int) -> void:
	if what != NOTIFICATION_APPLICATION_FOCUS_IN:
		return
	if _retried_install or downloaded_path == "":
		return
	if not AndroidBridge.is_available() or not AndroidBridge.can_install_packages():
		return
	_retried_install = true
	print("install: permission granted on return — retrying")
	_install()

func _install() -> void:
	print("install: begin downloaded=", downloaded_path)
	if AndroidBridge.is_available() and not AndroidBridge.can_install_packages():
		print("install: FAILED permission-off")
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
			status_label.add_theme_color_override("font_color", UITheme.COL_TEXT_DANGER)

func _latin_digits(s: String) -> String:
	var out := ""
	for ch in s:
		var i := "٠١٢٣٤٥٦٧٨٩".find(ch)
		out += str(i) if i >= 0 else ch
	return out
