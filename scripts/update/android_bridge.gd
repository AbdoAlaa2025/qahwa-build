class_name AndroidBridge
extends RefCounted
## جسر أندرويد: بينادي كلاس Java عادي اتجمع مع البناء (مش بلجن Godot).
## الجسر بيسيب كل حاجة ترجع "unavailable" على الديسكتوب أو لو الكلاس مش موجود.

const CLASS_NAME := "com.aladdinadv.qahwetmasryeen.installer.Installer"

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
