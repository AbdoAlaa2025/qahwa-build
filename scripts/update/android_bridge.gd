class_name AndroidBridge
extends RefCounted
## جسر أندرويد: بينادي كلاس Java عادي اتجمع مع البناء (مش بلجن Godot).
## الجسر بيسيب كل حاجة ترجع "unavailable" على الديسكتوب أو لو الكلاس مش موجود.

const CLASS_NAME := "com.aladdinadv.qahwetmasryeen.installer.Installer"
## كلاس اشعار التحديث في الخلفية (بيتظبط مرة واحدة اول ما اللعبة تفتح)
const NOTIFIER_CLASS := "com.aladdinadv.qahwetmasryeen.updater.UpdateNotifier"

static func _wrapped() -> Variant:
	if OS.get_name() != "Android":
		return null
	if not ClassDB.class_exists("JavaClassWrapper"):
		return null
	return JavaClassWrapper.wrap(CLASS_NAME)

static func is_available() -> bool:
	return _wrapped() != null

static func can_install_packages() -> bool:
	var k: Variant = _wrapped()
	if k == null:
		return false
	return bool(k.canInstall())

static func open_install_settings() -> bool:
	var k: Variant = _wrapped()
	if k == null:
		return false
	return bool(k.openPermission())

static func install_apk(absolute_path: String) -> bool:
	var k: Variant = _wrapped()
	if k == null:
		return false
	return bool(k.install(absolute_path))

## بيظبط فحص التحديث في الخلفية كل 6 ساعات. بيتنادى مرة واحدة عند فتح اللعبة.
static func schedule_update_check() -> bool:
	if OS.get_name() != "Android":
		return false
	if not ClassDB.class_exists("JavaClassWrapper"):
		return false
	var k: Variant = JavaClassWrapper.wrap(NOTIFIER_CLASS)
	if k == null:
		return false
	k.install()
	return true

const NOTIF_PERM := "android.permission.POST_NOTIFICATIONS"

## إذن الإشعارات (أندرويد 13+): من غيره مفيش إشعار تحديث خالص.
## بنطلبه، وبعد لحظة بنشوف النتيجة؛ ولو مرفوض بنقول للاعب مرة واحدة بس.
static func ensure_notification_permission(host: Node) -> void:
	if OS.get_name() != "Android":
		return
	if NOTIF_PERM in OS.get_granted_permissions():
		return
	OS.request_permissions()
	await host.get_tree().create_timer(1.5).timeout
	if NOTIF_PERM in OS.get_granted_permissions():
		return
	if bool(GameState.settings.get("notif_warned", false)):
		return
	GameState.settings["notif_warned"] = true
	SaveManager.save_game()
	EventBus.notify.emit(L.t("notify_off_hint"), "warn")
